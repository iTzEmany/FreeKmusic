import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show BooleanExpressionOperators, OrderingTerm, TableUpdateQuery, innerJoin;
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/app_log.dart';
import '../core/paths.dart' show appSupportDir;
import '../core/platform.dart' show isAndroid;
import '../data/db/app_database.dart';
import '../data/playlist_ref.dart';
import '../data/repositories/favorite_collections_repository.dart' show favoriteAlbumKey;
import '../data/settings/settings_store.dart' show AppSettings, OfflineList;
import '../services/daylist/daylist_builder.dart' show DaylistItem;
import '../services/online/ytdlp/download_queue.dart' show DownloadStatus;
import '../data/repositories/library_queries.dart' show LibraryQueries;
import '../data/repositories/offline_repository.dart';
import '../data/repositories/smart_playlist_repository.dart' show usesRemovedField;
import '../data/rules/rule_parser.dart' show parseRules;
import '../data/repositories/track_kinds.dart';
import '../services/memory/disk_space.dart';
import '../services/offline/offline_plan.dart';
import '../services/offline/offline_runner.dart';
import '../services/offline/offline_store.dart';
import '../services/shuffle_plus/radio_gate.dart';
import '../core/online/yt_types.dart';
import '../data/repositories/stream_key.dart';
import 'daylist_providers.dart';
import 'database_providers.dart';
import 'settings_providers.dart';
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'player_streams.dart' show isPlayingProvider;
import 'offline_ui_providers.dart' show offlineFetchingProvider, offlineWantedProvider;
import 'smart_playlist_providers.dart';
import 'youtube_providers.dart';

const _margin = 500 << 20;

/// Quiet time after a change of lists or settings before the plan is recomputed (D-790).
final offlineDebounceProvider = Provider<Duration>((_) => const Duration(seconds: 30));

/// Free bytes where the Offline area lives; null: unknown here. Overridden in tests.
final offlineFreeBytesProvider = Provider<Future<int?> Function(String dir)>(
  (_) => (dir) async => (await diskSpaceOf(dir))?.freeBytes,
);

final offlineRepositoryProvider = Provider<OfflineRepository>((ref) => OfflineRepository(ref.watch(databaseProvider)));

/// `<appSupportDir>/offline`; overridden in tests.
final offlineRootProvider = Provider<Future<Directory> Function()>(
  (_) => () async => Directory(p.join(await appSupportDir(), 'offline')),
);

final offlineStoreProvider = Provider<OfflineStore>(
  (ref) => OfflineStore(ref.watch(offlineRepositoryProvider), ref.watch(offlineRootProvider)),
);

/// Offline's own 429 pause: it must not pause the radio, nor be paused by it.
final offlineGateProvider = Provider<RadioGate>((_) => RadioGate());

bool _foreground(AppLifecycleState? s) =>
    s == null || (s != AppLifecycleState.paused && s != AppLifecycleState.hidden && s != AppLifecycleState.detached);

bool _isStreamRow(Track t) => t.kind == kStreamKind && t.path.startsWith('stream:');

OfflineCandidate? _candidate(Track t, int source, AppSettings s, Map<String, YtResult> out) {
  final key = keyOfStreamPath(t.path);
  if (key == null || !isStreamKey(key)) return null;
  out[key] = streamResultOfRow(key, t);
  return OfflineCandidate(streamKey: key, estBytes: _estimate(t.durationMs, s), source: source);
}

/// shortcut: bytes ≈ duration × the quality's bitrate (160 kbit/s when uncapped), not the real size; fine for a cap.
int _estimate(int ms, AppSettings s) {
  final kbps = s.downloadQuality.capKbps ?? 160;
  return ms <= 0 ? 5 << 20 : (ms / 1000 * kbps * 125).round();
}

/// The runner, wired to the settings, the network, the user's downloads and the lists. Read it to start it.
final offlineRunnerProvider = Provider<OfflineRunner>((ref) {
  final store = ref.watch(offlineStoreProvider);
  final repo = ref.watch(offlineRepositoryProvider);
  final db = ref.watch(databaseProvider);
  final probe = ref.watch(networkProbeProvider);
  final root = ref.watch(offlineRootProvider);
  AppSettings settings() => ref.read(settingsProvider);
  // Real size of a downloaded file that did not fit the cap: planned with it, so it is not fetched again this session.
  final known = <String, int>{};

  Future<({OfflinePlan plan, Map<String, YtResult> results, bool ready})> planNow() async {
    final s = settings();
    final results = <String, YtResult>{};
    List<OfflineCandidate> own(Iterable<Track> rows, int source) =>
        [for (final t in rows) ?_candidate(t, source, s, results)];
    var ready = true;

    final lists = s.offlineLists;
    final fav = !lists.contains(OfflineList.favorites)
        ? <OfflineCandidate>[]
        : own(await (db.select(db.tracks)..where((t) => t.kind.equals(kStreamKind) & t.isFavorite.equals(true))).get(), 0);

    final day = <OfflineCandidate>[];
    if (lists.contains(OfflineList.daylist)) {
      final d = ref.read(daylistProvider);
      ready = d.value != null && !d.isLoading; // error or off: not known, its files stay
      final index = await ref.read(downloadIndexProvider.future);
      for (final it in ref.read(daylistVisibleProvider)?.result.items ?? const <DaylistItem>[]) {
        final t = it.track;
        if (t != null) {
          if (_isStreamRow(t)) day.addAll(own([t], 1));
          continue;
        }
        final r = it.suggestion!.result;
        if (!isStreamKey(r.indexKey) || index.contains(r.id)) continue;
        results[r.indexKey] = r;
        day.add(OfflineCandidate(streamKey: r.indexKey, estBytes: _estimate(r.duration?.inMilliseconds ?? 0, s), source: 1));
      }
    }

    final recent = <OfflineCandidate>[];
    if (lists.contains(OfflineList.recent)) {
      final q = db.select(db.tracks).join([
        innerJoin(db.plays, db.plays.trackId.equalsExp(db.tracks.id)),
      ])
        ..where(db.tracks.kind.equals(kStreamKind))
        ..orderBy([OrderingTerm.desc(db.plays.playedAt)])
        ..limit(50);
      recent.addAll(own([for (final r in await q.get()) r.readTable(db.tracks)], 2));
    }

    final lists3 = <Track>[];
    for (final e in s.offlinePlaylists) {
      final id = int.tryParse(e.substring(e.indexOf(':') + 1));
      if (e.startsWith(PlaylistRef.playlistPrefix)) {
        final pid = await ref.read(playlistRepositoryProvider).idByUuid(e.substring(2));
        if (pid != null) lists3.addAll(await ref.read(playlistRepositoryProvider).watchTracks(pid).first);
      } else if (e.startsWith(PlaylistRef.albumPrefix)) {
        lists3.addAll(await LibraryQueries(db).watchAlbumTracks(e.substring(2)).first);
      } else if (e.startsWith(PlaylistRef.smartPrefix) && id != null) {
        final smart = await ref.read(smartPlaylistRepositoryProvider).get(id);
        if (smart == null) continue;
        if (usesRemovedField(parseRules(smart.rules))) {
          ready = false; // the rule changed meaning at the upgrade: not known, its files stay
          continue;
        }
        // Not smartTracksProvider: with its page closed nobody listens, and its future never completes.
        lists3.addAll(await ref.read(smartPlaylistRepositoryProvider).watchTracks(smart, randomSeed: sessionSeed).first);
      }
    }
    final play = own(lists3.where(_isStreamRow), 3);

    final dir = await root();
    final cap = s.offlineCapMb << 20;
    // The folder is made by the first file: measure its parent until then.
    final free = await ref.read(offlineFreeBytesProvider)(dir.existsSync() ? dir.path : dir.parent.path) ?? (1 << 50);
    final rows = await repo.all();
    final present = {for (final r in rows) r.streamKey: r.bytes};
    List<OfflineCandidate> real(List<OfflineCandidate> l) => [
      for (final c in l)
        known[c.streamKey] == null
            ? c
            : OfflineCandidate(streamKey: c.streamKey, estBytes: known[c.streamKey]!, source: c.source),
    ];
    // A song already downloaded into the library is never kept a second time in the area (F-1013).
    // Checked on disk: a library file deleted outside the app must not make the planner drop the only copy.
    final lib = await ref.read(downloadIndexProvider.future);
    final inLibrary = <String>{for (final k in results.keys) if (await lib.existingPathForKey(k) != null) k};
    final plan = planOffline(
      inLibrary: inLibrary,
      favorites: real(fav),
      daylist: real(day),
      recent: real(recent),
      playlists: real(play),
      present: present,
      capBytes: cap,
      freeBytes: free,
      marginBytes: _margin,
    );
    // A list not loaded yet must not make its files look unwanted.
    final wanted = {for (final c in [...fav, ...day, ...recent, ...play]) c.streamKey};
    for (final r in rows) {
      if (wanted.contains(r.streamKey) && !plan.keep.contains(r.streamKey)) known[r.streamKey] = r.bytes;
    }
    return (plan: plan, results: results, ready: ready);
  }

  Future<void> reconcilePlan(OfflinePlan plan) async {
    await store.reconcile(plan.keep);
    ref.read(offlineWantedProvider.notifier).set(plan.keep.length);
  }

  Future<OfflineJob?> next(Set<String> skip) async {
    final (:plan, :results, :ready) = await planNow();
    if (ready) await reconcilePlan(plan);
    for (final c in plan.toFetch) {
      final r = results[c.streamKey];
      if (r != null && !skip.contains(c.streamKey)) return (candidate: c, result: r);
    }
    return null;
  }

  var gone = false;
  final runner = OfflineRunner(
    store: store,
    root: root,
    download: (r, dir, cancel, o) => ref.read(youtubeServiceProvider).download(r, dir, cancel: cancel, options: o),
    next: next,
    network: probe.current,
    userBusy: () => ref.read(downloadsProvider).any((i) =>
        i.status == DownloadStatus.queued ||
        i.status == DownloadStatus.downloading ||
        i.status == DownloadStatus.waitingRetry),
    active: () =>
        // Android only: a computer window nobody sees is «hidden» too (D-1560), its downloads go on.
        settings().offlineAuto &&
            (!isAndroid || _foreground(WidgetsBinding.instance.lifecycleState) || ref.read(isPlayingProvider).value == true),
    options: () {
      final s = settings();
      return DownloadOptions(rateLimitKBps: s.downloadRateLimitKBps, format: s.downloadFormat, quality: s.downloadQuality);
    },
    gate: ref.read(offlineGateProvider),
    onFetching: (b) {
      if (!gone) ref.read(offlineFetchingProvider.notifier).set(b);
    },
  );

  void poke() => unawaited(runner.poke());

  // Unwanted files go whatever the network says (a heart removed in airplane mode); never under a download in flight.
  // shortcut: with auto off the area is kept as is (only «Svuota» empties it), as before.
  Future<void> tidy() async {
    if (!settings().offlineAuto || store.inFlight > 0) return;
    try {
      final p = await planNow();
      if (p.ready && settings().offlineAuto && store.inFlight == 0) await reconcilePlan(p.plan);
    } on Object catch (e, st) {
      AppLog.w('offline: cleanup failed', e, st);
    }
  }

  Timer? debounce;
  void later() {
    debounce?.cancel();
    debounce = Timer(ref.read(offlineDebounceProvider), () {
      unawaited(tidy());
      poke();
    });
  }

  ref.listen(settingsProvider.select((s) => [s.offlineAuto, s.offlineLists, s.offlineCapMb, s.offlinePlaylists].join('|')),
      (_, _) => settings().offlineAuto ? later() : poke());
  ref.listen(downloadsProvider.select((l) => l.any((i) => i.status == DownloadStatus.queued || i.status == DownloadStatus.downloading)),
      (_, _) => poke());
  ref.listen(isPlayingProvider, (_, _) => poke());
  // The daylist is built (and asks the radio) only while Offline wants it.
  ProviderSubscription<Object?>? daySub;
  void watchDaylist() {
    final s = settings();
    final want = s.offlineAuto && s.offlineLists.contains(OfflineList.daylist);
    if (want && daySub == null) {
      daySub = ref.listen(daylistProvider, (_, _) => later());
    } else if (!want) {
      daySub?.close();
      daySub = null;
    }
  }

  watchDaylist();
  ref.listen(settingsProvider.select((s) => s.offlineAuto && s.offlineLists.contains(OfflineList.daylist)), (_, _) => watchDaylist());
  final life = AppLifecycleListener(onStateChange: (_) => poke());
  final net = probe.changes.listen((_) => poke());
  final rows = db
      .tableUpdates(TableUpdateQuery.onAllTables([db.tracks, db.plays, db.playlistTracks, db.playlists, db.smartPlaylists]))
      .listen((_) => later());
  ref.onDispose(() {
    gone = true;
    debounce?.cancel();
    daySub?.close();
    life.dispose();
    unawaited(net.cancel());
    unawaited(rows.cancel());
    runner.dispose();
  });
  return runner;
});

/// Starts the runner with the app: drops what the area holds without a row or a file once, then first run.
final offlineStartProvider = Provider<void>((ref) {
  final store = ref.watch(offlineStoreProvider);
  final repo = ref.watch(offlineRepositoryProvider);
  final runner = ref.watch(offlineRunnerProvider);
  unawaited(() async {
    try {
      await store.reconcile({for (final r in await repo.all()) r.streamKey}, atStart: true);
    } on Object catch (e, st) {
      AppLog.w('offline: start-up cleanup failed', e, st);
    }
    unawaited(runner.poke());
  }());
});

/// «Scarica ora»: one run that ignores a metered network. The caller asks the user first.
final offlineDownloadNowProvider = Provider<Future<void> Function()>(
  (ref) => () => ref.read(offlineRunnerProvider).poke(force: true),
);

/// At start, drops the Offline marks whose playlist or album is gone (a delete that never ran, a restore, a sync).
/// Reads the open database, so a list not loaded in the UI yet is never taken for deleted. Marks of albums are
/// kept while the library has no track at all (first scan, a folder not read yet), and an album counts as
/// present with any row of its key, missing or ignored included (an unplugged drive is not a deleted album).
/// Never throws.
Future<void> pruneOrphanOfflineMarks(ProviderContainer c) async {
  try {
    final settings = c.read(settingsProvider.notifier);
    final marks = c.read(settingsProvider).offlinePlaylists;
    if (marks.isEmpty) return;
    final db = c.read(databaseProvider);
    final libraryHasTracks = (await (db.select(db.tracks)..limit(1)).get()).isNotEmpty;
    final gone = <String>{};
    for (final e in marks) {
      final value = e.length > 2 ? e.substring(2) : '';
      if (value.isEmpty) continue; // «p:», «a:», «s:» or a stray letter: not ours to judge, it stays
      final smartId = int.tryParse(value);
      final bool present;
      if (e.startsWith(PlaylistRef.playlistPrefix)) {
        present = await c.read(playlistRepositoryProvider).idByUuid(value) != null;
      } else if (e.startsWith(PlaylistRef.smartPrefix)) {
        present = smartId == null || await c.read(smartPlaylistRepositoryProvider).get(smartId) != null;
      } else if (e.startsWith(PlaylistRef.albumPrefix)) {
        present = !libraryHasTracks || await _albumExists(db, value);
      } else {
        present = true; // a mark of a kind this version does not know stays
      }
      if (!present) gone.add(e);
    }
    if (gone.isEmpty) return;
    AppLog.i('offline marks dropped: ${gone.length}');
    settings.update((s) => s.copyWith(offlinePlaylists: [for (final e in s.offlinePlaylists) if (!gone.contains(e)) e]));
  } on Object catch (e, st) {
    AppLog.w('offline marks prune failed', e, st);
  }
}

Future<bool> _albumExists(AppDatabase db, String albumKey) async {
  final canon = favoriteAlbumKey(albumKey);
  final q = db.select(db.tracks)..where((t) => t.albumKey.isIn([canon, 'stream|$canon']))..limit(1);
  return (await q.get()).isNotEmpty;
}
