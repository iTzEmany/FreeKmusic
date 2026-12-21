import '../core/fire_and_log.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../core/online/yt_types.dart' show YtErrorKind, YtException;
import '../core/share/share_fragment.dart' show SharedRow;
import '../services/online/catalog/external_collection.dart';
import '../services/online/catalog/collection_matcher.dart' show CollectionMatcher;
import '../services/online/ytdlp/youtube_service.dart' show YoutubeService;
import 'database_providers.dart' show streamRowRepositoryProvider;
import 'online_collection_providers.dart' show SharedRef;
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'smart_search_providers.dart' show collectionMatcherProvider;
import 'youtube_providers.dart' show youtubeServiceProvider;

/// False in the lite build (no YouTube): shared pages show the list only. A provider so a test can flip it.
final sharedYoutubeProvider = Provider<bool>((ref) => kEnableYoutube);

/// Whether the video [id] is already a favourite streamed row of the library (a shared track page opens as «Salvato»).
final sharedTrackSavedProvider = FutureProvider.autoDispose.family<bool, String>((ref, id) async {
  final row = await ref.read(streamRowRepositoryProvider).streamRow('youtube:$id');
  return row?.isFavorite ?? false;
});

/// What a shared page knows of its rows: one [TrackMatch] each (pending until looked up), whether the network was
/// found down (lookups stop until `retry`), and the pending rows [failed] to be looked up for a passing reason (rate
/// limit, no or old yt-dlp, a slow answer): they are neither found nor missing, and can be asked again.
class SharedLookup {
  const SharedLookup(this.matches, {this.offline = false, this.failed = const {}});
  final List<TrackMatch> matches;
  final bool offline;
  final Set<int> failed;

  int get settled => matches.where((m) => m is! TrackPending).length;
  int get notFound => matches.whereType<TrackNotFound>().length;
}

/// The rows of a shared page, found lazily: a row asks for itself when it is shown (`want`), at most
/// [SharedLookupNotifier.maxActive] requests at a time; Play and Save ask for what they need (`resolve`, `resolveAll`).
/// A row with an id is looked up by it, the others by artist + title like an imported playlist (D-713); both go
/// through the shared YouTube Music budget (cooldown after a 429, request limiter). Nothing is saved here. Leaving the
/// page drops the provider: no new request starts and answers still coming are ignored.
final sharedLookupProvider = NotifierProvider.autoDispose.family<SharedLookupNotifier, SharedLookup, SharedRef>(
  SharedLookupNotifier.new,
);

class SharedLookupNotifier extends Notifier<SharedLookup> {
  SharedLookupNotifier(this.page);
  final SharedRef page;

  static const maxActive = 4;

  late final YoutubeService _yt;
  late final bool _youtube;
  final _queue = <int>[];
  final _waiting = <int, Completer<TrackMatch>>{};
  final _asked = <int>{};
  final _running = <int>{};
  Future<bool>? _probed;
  var _active = 0;
  var _gone = false;
  var _gen = 0; // bumped by `retry`: requests of an older one no longer count
  var _netFails = 0; // network failures in a row, with no answer between

  CollectionMatcher get _matcher => ref.read(collectionMatcherProvider(page));

  @override
  SharedLookup build() {
    _yt = ref.read(youtubeServiceProvider);
    _youtube = ref.read(sharedYoutubeProvider);
    ref.listen(collectionMatcherProvider(page), (_, _) {}); // keeps the page's matcher alive with this notifier
    ref.onDispose(() {
      _gone = true;
      _release();
    });
    fireAndLog(_preload(), 'shared lookup saved rows');
    return SharedLookup([for (final _ in page.fragment.rows) const TrackPending()]);
  }

  /// Every id row already saved in the library is that row at once (one local query, no request), so the page counts
  /// them before they are scrolled into view.
  Future<void> _preload() async {
    final keys = [for (final r in page.fragment.rows) if (r.id != null) 'youtube:${r.id}'];
    if (keys.isEmpty) return;
    try {
      final saved = await ref.read(streamRowRepositoryProvider).savedStreamRows(keys);
      if (_gone) return;
      for (var i = 0; i < state.matches.length; i++) {
        final own = saved['youtube:${page.fragment.rows[i].id}'];
        if (own != null && state.matches[i] is TrackPending) _settle(i, TrackReadyLibrary(own));
      }
    } on Object catch (e, st) {
      AppLog.w('shared page: saved rows not preloaded', e, st); // the rows then look themselves up as before
    }
  }

  void _release() {
    for (final c in _waiting.values) {
      if (!c.isCompleted) c.complete(const TrackPending());
    }
    _waiting.clear();
  }

  /// Row [i] is being asked now: it is no longer a failure to show.
  void _unfail(int i) {
    if (state.failed.contains(i)) state = SharedLookup(state.matches, offline: state.offline, failed: {...state.failed}..remove(i));
  }

  /// A row came into view: looks it up unless it is settled or already asked.
  void want(int i) {
    if (_gone || i < 0 || i >= state.matches.length || state.matches[i] is! TrackPending || !_asked.add(i)) return;
    _unfail(i);
    _queue.add(i);
    fireAndLog(_pump(), 'shared lookup pump');
  }

  /// The match of row [i] now, ahead of the others; stays pending when the network is down, the lookup fails, or the
  /// page is left. A row that failed before is asked again.
  Future<TrackMatch> resolve(int i) {
    if (_gone || i < 0 || i >= state.matches.length) return Future.value(const TrackPending());
    final m = state.matches[i];
    if (m is! TrackPending) return Future.value(m);
    if (state.offline || !_youtube) return Future.value(m);
    final c = _waiting.putIfAbsent(i, Completer<TrackMatch>.new);
    if (!_running.contains(i)) {
      _unfail(i);
      _queue.remove(i);
      _asked.add(i);
      _queue.insert(0, i);
      fireAndLog(_pump(), 'shared lookup pump');
    }
    return c.future;
  }

  /// Every row (Save needs them all).
  Future<void> resolveAll() async {
    await Future.wait([for (var i = 0; i < state.matches.length; i++) resolve(i)]);
  }

  /// «Riprova»: forgets the failures and the network verdict and starts again with the rows that are still pending;
  /// whatever the older requests answer later about a failure is ignored.
  void retry() {
    if (_gone) return;
    _gen++;
    _probed = null;
    _netFails = 0;
    _queue.clear();
    _asked.clear();
    _running.clear();
    _active = 0;
    _release();
    state = SharedLookup(state.matches);
  }

  /// Rows shown asked for themselves once; after [retry] they ask again.
  void wantAll(Iterable<int> rows) => rows.forEach(want);

  void _setOffline() {
    if (_gone || state.offline) return;
    state = SharedLookup(state.matches, offline: true);
    _queue.clear();
    _asked.clear();
    _release();
  }

  void _fail(int i) {
    if (state.matches[i] is! TrackPending) return; // a late answer already settled it
    _asked.remove(i);
    _waiting.remove(i)?.complete(const TrackPending());
    state = SharedLookup(state.matches, offline: state.offline, failed: {...state.failed, i});
  }

  Future<bool> _isOnline() async {
    try {
      return (await ref.read(networkProbeProvider).current()).online;
    } on Object catch (e, st) {
      AppLog.w('shared page: network probe failed', e, st);
      return true;
    }
  }

  Future<bool> _probe() async {
    final online = await _isOnline();
    if (!online) _setOffline();
    return online;
  }

  Future<void> _pump() async {
    if (_gone || !_youtube) return;
    if (!await (_probed ??= _probe()) || _gone) return;
    while (!_gone && !state.offline && _active < maxActive && _queue.isNotEmpty) {
      final i = _queue.removeAt(0);
      if (state.matches[i] is! TrackPending || !_running.add(i)) continue;
      _active++;
      fireAndLog(_run(i, _gen), 'shared lookup row');
    }
  }

  Future<void> _run(int i, int gen) async {
    try {
      final m = await _look(page.fragment.rows[i], i);
      if (_gone) return;
      if (m == null) {
        if (gen == _gen) _fail(i); // the matcher stopped while the page is still here
        return;
      }
      _netFails = 0;
      if (state.matches[i] is! TrackPending) return; // the preload or a resolve settled it while this answer was coming
      _settle(i, m);
    } on _Unchecked {
      if (!_gone && gen == _gen) _fail(i);
    } on _Suspect catch (s) {
      await _suspect(i, gen, s.network);
    } on Object catch (e, st) {
      // Never the row's words in the log: the link is hostile input and the title is the user's listening.
      AppLog.w('shared page: lookup of row $i failed', e, st);
      if (!_gone && gen == _gen) _fail(i);
    } finally {
      if (gen == _gen) {
        _running.remove(i);
        _active--;
      }
      fireAndLog(_pump(), 'shared lookup pump');
    }
  }

  /// A request failed like a dead network, or timed out. One slow row is not an offline page: ask the network again,
  /// and go offline only when it is down, or when 3 requests in a row (all of a short list) failed with a real network error.
  Future<void> _suspect(int i, int gen, bool network) async {
    if (_gone || gen != _gen) return;
    if (network) _netFails++; // a timeout or a cancel is not a network error: only the probe can call it offline
    final online = await _isOnline();
    if (_gone || gen != _gen) return;
    // Under 3 rows a count cannot tell a one-off from a dead network: all of them must fail (desktop's probe says online).
    final rows = page.fragment.rows.length;
    if (!online || _netFails >= (rows >= 3 ? 3 : rows)) {
      _setOffline();
    } else {
      _fail(i);
    }
  }

  void _settle(int i, TrackMatch m) {
    state = SharedLookup(List.of(state.matches)..[i] = m, offline: state.offline, failed: {...state.failed}..remove(i));
    _waiting.remove(i)?.complete(m);
  }

  /// The match of one row; throws [_Suspect] when the network may be down, [_Unchecked] for any other failure that a
  /// later try can mend. Only YouTube saying the video is gone, or finding nothing, is «not found».
  Future<TrackMatch?> _look(SharedRow row, int i) async {
    final id = row.id;
    if (id != null) {
      // A video already saved in the library is that row (its «In libreria»), with no request.
      final own = await ref.read(streamRowRepositoryProvider).streamRow('youtube:$id');
      if (own != null && own.saved) return TrackReadyLibrary(own);
      try {
        final r = await _matcher.budgeted(() => _yt.search('https://www.youtube.com/watch?v=$id'));
        return r.isEmpty ? const TrackNotFound() : TrackReadyOnline(r.first);
      } on TimeoutException {
        throw const _Suspect(network: false);
      } on YtException catch (e) {
        AppLog.w('shared page: row $i not looked up (${e.kind.name})');
        return switch (e.kind) {
          YtErrorKind.unavailable => const TrackNotFound(),
          YtErrorKind.network => throw _Suspect(network: !e.timedOut),
          _ => throw const _Unchecked(),
        };
      }
    }
    final track = ExternalTrack(title: row.title!, artists: [if (row.artist!.isNotEmpty) row.artist!], key: '$i');
    await for (final (_, m) in _matcher.match([track])) {
      if (m is TrackNotFound && m.transient) {
        if (m.timedOut) throw const _Suspect(network: false);
        throw m.kind == YtErrorKind.network ? const _Suspect() : const _Unchecked();
      }
      return m;
    }
    return null; // the matcher was cancelled
  }
}

class _Suspect implements Exception {
  const _Suspect({this.network = true});

  /// A real network error, not just a timeout.
  final bool network;
}

class _Unchecked implements Exception {
  const _Unchecked();
}
