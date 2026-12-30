import 'dart:async';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/share/share_fragment.dart';
import 'package:codecore/data/library/track_matcher.dart' show MatchThresholds;
import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/data/repositories/stream_row_repository.dart' show StreamRowRepository;
import 'package:codecore/providers/database_providers.dart' show databaseProvider, streamRowRepositoryProvider;
import 'package:codecore/providers/online_collection_providers.dart' show SharedRef;
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/smart_search_providers.dart' show collectionMatcherProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/services/online/catalog/external_collection.dart' show TrackPending, TrackReadyLibrary;
import 'package:codecore/services/online/net/request_budget.dart' show WindowLimiter;
import 'package:codecore/services/online/net/source_cooldown.dart';
import 'package:codecore/services/online/ytdlp/yt_dlp_process_service.dart' show ytExceptionFromStderr;
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Yt implements YoutubeService {
  Object? error;
  @override
  Future<List<YtResult>> search(String query) async => throw error!;
  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async => throw error!;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeTrack implements Track {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _NoRows implements StreamRowRepository {
  @override
  Future<Track?> streamRow(String key) async => null;
  @override
  Future<Map<String, Track>> savedStreamRows(List<String> keys) async => {};
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Net extends NetworkProbe {
  _Net() : super(android: false);
  @override
  Future<NetworkKind> current() async => const NetworkKind(online: true);
}


SharedFragment _search(int n) => SharedFragment(SharedKind.playlist, 'L', [
      for (var i = 0; i < n; i++) SharedRow.search('Artist $i', 'Title $i'),
    ]);

void main() {
  late _Yt yt;

  final matcherOverride = collectionMatcherProvider.overrideWith((ref, p) {
    final m = CollectionMatcher(
      youtube: ref.read(youtubeServiceProvider),
      cooldown: SourceCooldown(),
      limiter: WindowLimiter(perMinute: 100),
      library: () => null,
      trackById: (_) async => null,
      thresholds: () => const MatchThresholds(),
      gap: Duration.zero,
    );
    ref.onDispose(m.cancel);
    return m;
  });

  /// Looks up every row of [f] with every request failing with [error]; the probe says online (as on desktop).
  Future<SharedLookup> run(SharedFragment f, Object error) async {
    yt = _Yt()..error = error;
    final page = SharedRef(f);
    final c = ProviderContainer(overrides: [
      youtubeServiceProvider.overrideWithValue(yt),
      networkProbeProvider.overrideWithValue(_Net()),
      sharedYoutubeProvider.overrideWithValue(true),
      matcherOverride,
      streamRowRepositoryProvider.overrideWithValue(_NoRows()),
    ]);
    addTearDown(c.dispose);
    c.listen(sharedLookupProvider(page), (_, _) {});
    c.read(sharedLookupProvider(page).notifier).wantAll([for (var i = 0; i < f.rows.length; i++) i]);
    await pumpEventQueue(times: 500);
    return c.read(sharedLookupProvider(page));
  }

  test('search rows failing for lack of yt-dlp are to check again, never «offline»', () async {
    for (final kind in [YtErrorKind.toolMissing, YtErrorKind.toolOutdated, YtErrorKind.changed]) {
      final l = await run(_search(3), YtException(kind));
      expect(l.offline, isFalse, reason: '$kind');
      expect(l.failed, {0, 1, 2}, reason: '$kind');
    }
  });

  test('search rows failing like a dead network: offline, as id rows', () async {
    expect((await run(_search(3), const YtException(YtErrorKind.network))).offline, isTrue);
  });

  test('timeouts and cancels (the first yt-dlp search can take minutes) never make the page offline', () async {
    const ours = YtException(YtErrorKind.network, 'timed out', true);
    final id = SharedFragment(SharedKind.playlist, 'L', [for (var i = 0; i < 4; i++) SharedRow.id('abcdefghij$i')]);
    for (final e in <Object>[TimeoutException('slow'), ours, ytExceptionFromStderr(r'YoutubeDL$CanceledException')]) {
      for (final f in [_search(4), id, _search(1)]) {
        final l = await run(f, e);
        expect(l.offline, isFalse, reason: '$e');
        expect(l.failed.length, f.rows.length, reason: '$e');
      }
    }
  });

  test('reopening the page asks again: the offline verdict does not outlive it', () async {
    final page = SharedRef(_search(3));
    yt = _Yt()..error = const YtException(YtErrorKind.network);
    final c = ProviderContainer(overrides: [
      youtubeServiceProvider.overrideWithValue(yt),
      networkProbeProvider.overrideWithValue(_Net()),
      sharedYoutubeProvider.overrideWithValue(true),
      matcherOverride,
      streamRowRepositoryProvider.overrideWithValue(_NoRows()),
    ]);
    addTearDown(c.dispose);
    var sub = c.listen(sharedLookupProvider(page), (_, _) {});
    c.read(sharedLookupProvider(page).notifier).wantAll([0, 1, 2]);
    await pumpEventQueue(times: 500);
    expect(c.read(sharedLookupProvider(page)).offline, isTrue);
    sub.close();
    await pumpEventQueue();
    sub = c.listen(sharedLookupProvider(page), (_, _) {});
    expect(c.read(sharedLookupProvider(page)).offline, isFalse);
  });

  test('a short list: timeouts leave the rows to check again, not offline', () async {
    for (final n in [1, 2]) {
      final l = await run(_search(n), TimeoutException('slow'));
      expect(l.offline, isFalse, reason: '$n rows');
      expect(l.failed.length, n);
    }
  });

  test('a short list whose requests fail like a dead network goes offline although the probe says online', () async {
    expect((await run(const SharedFragment(SharedKind.track, 'T', [SharedRow.id('abcdefghijk')]), const YtException(YtErrorKind.network))).offline, isTrue);
    expect((await run(_search(2), const YtException(YtErrorKind.network))).offline, isTrue);
  });

  test('Riprova while a row is in flight: the old answer settles it, the new request timing out leaves it settled', () async {
    final pending = <Completer<List<YtResult>>>[];
    final page = SharedRef(const SharedFragment(SharedKind.playlist, 'L', [SharedRow.id('abcdefghijk')]));
    final c = ProviderContainer(overrides: [
      youtubeServiceProvider.overrideWithValue(_Held(pending)),
      networkProbeProvider.overrideWithValue(_Net()),
      sharedYoutubeProvider.overrideWithValue(true),
      matcherOverride,
      streamRowRepositoryProvider.overrideWithValue(_NoRows()),
    ]);
    addTearDown(c.dispose);
    c.listen(sharedLookupProvider(page), (_, _) {});
    final n = c.read(sharedLookupProvider(page).notifier)..want(0);
    await pumpEventQueue(times: 100);
    expect(pending.length, 1);
    n.retry();
    n.want(0);
    await pumpEventQueue(times: 100);
    expect(pending.length, 2);
    pending[0].complete(const []);
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(page)).matches[0], isNot(isA<TrackPending>()));
    pending[1].completeError(TimeoutException('slow'));
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(page)).failed, isEmpty);
  });

  /// A one-id page whose saved-rows query is [rows]; the online lookup is held in [pending].
  ProviderContainer preloadPage(SharedRef page, StreamRowRepository rows, List<Completer<List<YtResult>>> pending) {
    final c = ProviderContainer(overrides: [
      youtubeServiceProvider.overrideWithValue(_Held(pending)),
      networkProbeProvider.overrideWithValue(_Net()),
      sharedYoutubeProvider.overrideWithValue(true),
      matcherOverride,
      streamRowRepositoryProvider.overrideWithValue(rows),
    ]);
    addTearDown(c.dispose);
    c.listen(sharedLookupProvider(page), (_, _) {});
    return c;
  }

  final onePage = SharedRef(const SharedFragment(SharedKind.playlist, 'L', [SharedRow.id('abcdefghijk')]));

  test('a saved id row is the library row at once, with no request', () async {
    final pending = <Completer<List<YtResult>>>[];
    final c = preloadPage(onePage, _Saved({'youtube:abcdefghijk': _FakeTrack()}), pending);
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(onePage)).matches[0], isA<TrackReadyLibrary>());
    expect(pending, isEmpty);
  });

  test('a preload that fails leaves the rows to look themselves up', () async {
    final pending = <Completer<List<YtResult>>>[];
    final c = preloadPage(onePage, _Saved(null), pending);
    c.read(sharedLookupProvider(onePage).notifier).want(0);
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(onePage)).matches[0], isA<TrackPending>());
    expect(pending.length, 1);
  });

  test('leaving the page during the preload is safe', () async {
    final gate = Completer<Map<String, Track>>();
    final c = preloadPage(onePage, _Saved(null, gate: gate), []);
    c.dispose();
    gate.complete({'youtube:abcdefghijk': _FakeTrack()});
    await pumpEventQueue(times: 100);
  });

  test('a row settled as library while its online lookup is in flight stays library', () async {
    final pending = <Completer<List<YtResult>>>[];
    final gate = Completer<Map<String, Track>>();
    final c = preloadPage(onePage, _Saved(null, gate: gate), pending);
    c.read(sharedLookupProvider(onePage).notifier).want(0);
    await pumpEventQueue(times: 100);
    expect(pending.length, 1);
    gate.complete({'youtube:abcdefghijk': _FakeTrack()});
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(onePage)).matches[0], isA<TrackReadyLibrary>());
    pending[0].complete(const []);
    await pumpEventQueue(times: 100);
    expect(c.read(sharedLookupProvider(onePage)).matches[0], isA<TrackReadyLibrary>());
  });

  test('lite build: resolve() answers at once and leaves nothing waiting', () async {
    final page = SharedRef(_search(1));
    var opened = false;
    final c = ProviderContainer(overrides: [
      youtubeServiceProvider.overrideWithValue(_Yt()),
      networkProbeProvider.overrideWithValue(_Net()),
      sharedYoutubeProvider.overrideWithValue(false),
      streamRowRepositoryProvider.overrideWithValue(_NoRows()), // the saved-rows preload must not open the real database
      matcherOverride,
      // Without it the page's real matcher opened the production database, whose open ran on after the test ended.
      databaseProvider.overrideWith((ref) {
        opened = true;
        throw StateError('the real database');
      }),
    ]);
    addTearDown(c.dispose);
    c.listen(sharedLookupProvider(page), (_, _) {});
    expect(await c.read(sharedLookupProvider(page).notifier).resolve(0), isA<TrackPending>());
    expect(opened, isFalse);
  });
}

/// Saved rows [rows] (null: the query throws), answered when [gate] completes if given.
class _Saved extends _NoRows {
  _Saved(this.rows, {this.gate});
  final Map<String, Track>? rows;
  final Completer<Map<String, Track>>? gate;
  @override
  Future<Map<String, Track>> savedStreamRows(List<String> keys) async {
    if (gate != null) return gate!.future;
    return rows ?? (throw StateError('db'));
  }
}

class _Held extends _Yt {
  _Held(this.q);
  final List<Completer<List<YtResult>>> q;
  Future<List<YtResult>> _hold() {
    final c = Completer<List<YtResult>>();
    q.add(c);
    return c.future;
  }

  @override
  Future<List<YtResult>> search(String query) => _hold();
  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) => _hold();
}
