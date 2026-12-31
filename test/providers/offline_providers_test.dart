import 'dart:ui' show AppLifecycleState;
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride;
import 'package:codecore/core/audio/queue_id.dart';
import 'dart:io';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/offline_lookup_provider.dart';
import 'package:codecore/providers/offline_providers.dart';
import 'package:codecore/providers/offline_ui_providers.dart';
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider, isPlayingProvider, onlineEntriesProvider, queueProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider, radioGateProvider;
import 'package:codecore/providers/stream_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart' show CodecoreAudioHandler;
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:codecore/data/repositories/stream_row_repository.dart';
import '../support/temp_dir.dart';


class _Net extends NetworkProbe {
  _Net(this.kind);
  NetworkKind kind;
  @override
  Future<NetworkKind> current() async => kind;
}

class _Settings extends SettingsNotifier {
  _Settings(this.s);
  final AppSettings s;
  @override
  AppSettings build() => s;
}

class _NoDownloads extends DownloadsNotifier {
  @override
  List<DownloadItem> build() => const [];
}

class _NoDaylist extends DaylistNotifier {
  @override
  Future<DaylistState?> build() async => null;
}

class _ErrDaylist extends DaylistNotifier {
  @override
  Future<DaylistState?> build() async => throw StateError('radio failed');
}

int daylistBuilds = 0;

class _CountDaylist extends DaylistNotifier {
  @override
  Future<DaylistState?> build() async {
    daylistBuilds++;
    return null;
  }
}

class _Handler implements CodecoreAudioHandler {
  @override
  Future<int?> Function(YtResult)? libraryIdOf;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// An entries registry whose synthetic track is gone (the entry is still there).
class _NoTrackEntries extends OnlineEntries {
  bool hidden = false;
  @override
  Track? trackOf(QueueId id) => hidden ? null : super.trackOf(id);
}

class _Yt implements YoutubeService {
  final seen = <DownloadOptions>[];
  int size = 2;
  @override
  Stream<DownloadProgress> download(YtResult r, Directory outDir, {CancelToken? cancel, DownloadOptions options = const DownloadOptions()}) async* {
    seen.add(options);
    outDir.createSync(recursive: true);
    yield DownloadProgress(path: (File(p.join(outDir.path, '${r.id}.m4a'))..writeAsBytesSync(List.filled(size, 1))).path);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const key = 'youtube:aaaaaaaaaaa';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Directory tmp;
  late _Yt yt;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tmp = tempDir();
    yt = _Yt();
    final id = await StreamRowRepository(db).ensureStreamRow(
        const YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'C', duration: Duration(minutes: 3)));
    await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(const TracksCompanion(isFavorite: Value(true)));
  });
  tearDown(() async {
    await db.close();
  });

  ProviderContainer make(_Net net, {Duration? debounce, bool auto = true, List<OfflineList> lists = const [OfflineList.favorites], List<String> marks = const [], DownloadIndex? index, int? capMb, dynamic daylist}) {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      offlineRootProvider.overrideWithValue(() async => Directory(p.join(tmp.path, 'offline'))),
      offlineFreeBytesProvider.overrideWithValue((_) async => null),
      if (debounce != null) offlineDebounceProvider.overrideWithValue(debounce),
      networkProbeProvider.overrideWithValue(net),
      youtubeServiceProvider.overrideWithValue(yt),
      downloadsProvider.overrideWith(_NoDownloads.new),
      downloadIndexProvider.overrideWith((_) async => index ?? DownloadIndex(File(p.join(tmp.path, 'idx.json')))),
      daylist ?? daylistProvider.overrideWith(_NoDaylist.new),
      isPlayingProvider.overrideWith((_) => Stream.value(false)),
      settingsProvider.overrideWith(() => _Settings(AppSettings(
            offlineAuto: auto,
            offlineLists: lists,
            offlinePlaylists: marks,
            offlineCapMb: capMb ?? 1024,
            downloadFormat: DownloadFormat.mp3High,
          ))),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('Linux wired (unmetered): a favourite is fetched with the format of the settings (R-338)', () async {
    final c = make(_Net(const NetworkKind()));
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor(key), isNotNull);
    expect(yt.seen.single.format, DownloadFormat.mp3High);
  });

  // D-1560: a computer window on another workspace is «hidden»; only Android's background stops Offline.
  for (final android in [false, true]) {
    test('hidden and paused on ${android ? 'Android: waits' : 'a computer: goes on'}', () async {
      debugIsAndroidOverride = android;
      final binding = TestWidgetsFlutterBinding.instance;
      addTearDown(() {
        debugIsAndroidOverride = null;
        binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      final c = make(_Net(const NetworkKind()));
      await c.read(offlineRunnerProvider).poke();
      expect(yt.seen.length, android ? 0 : 1);
    });
  }

  test('metered: stopped; Wi-Fi back: resumed (R-331); «Scarica ora» on metered: started (R-332)', () async {
    final net = _Net(const NetworkKind(metered: true));
    final c = make(net);
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen, isEmpty);
    await c.read(offlineDownloadNowProvider)();
    expect(await c.read(offlineStoreProvider).fileFor(key), isNotNull);
    await c.read(offlineStoreProvider).remove(key);
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen.length, 1);
    net.kind = const NetworkKind();
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen.length, 2);
  });

  Future<DownloadIndex> indexWith(String path) async {
    final i = DownloadIndex(File(p.join(tmp.path, 'idx.json')));
    await i.add('aaaaaaaaaaa', path);
    return i;
  }

  test('a track both downloaded in the library and wanted by Offline is not kept in the managed area (F-1013)', () async {
    final file = File(p.join(tmp.path, 'lib.m4a'))..writeAsBytesSync([1, 2]);
    final c = make(_Net(const NetworkKind()), index: await indexWith(file.path));
    await c.read(offlineStoreProvider).put(key, File(p.join(tmp.path, 'x.m4a.part'))..writeAsBytesSync([1]), source: 0);
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor(key), isNull, reason: 'the library copy is the one that stays');
    expect(yt.seen, isEmpty);
  });

  test('a library file deleted outside the app (index still lists it) never costs the only Offline copy (R2)', () async {
    final c = make(_Net(const NetworkKind()), index: await indexWith(p.join(tmp.path, 'gone.m4a')));
    await c.read(offlineStoreProvider).put(key, File(p.join(tmp.path, 'x.m4a.part'))..writeAsBytesSync([1]), source: 0);
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor(key), isNotNull);
  });

  Future<void> savedAlbumTrack(String id, String albumKey) async {
    final tid = await StreamRowRepository(db).ensureStreamRow(YtResult(id: id, title: id, channel: 'C', duration: const Duration(minutes: 3)));
    await (db.update(db.tracks)..where((t) => t.id.equals(tid))).write(TracksCompanion(albumKey: Value(albumKey), saved: const Value(true), isFavorite: const Value(false)));
  }

  test('an `a:<albumKey>` mark feeds the runner; a mark of a vanished album or an empty key is harmless', () async {
    await savedAlbumTrack('bbbbbbbbbbb', 'art|alb');
    final c = make(_Net(const NetworkKind()), lists: const [], marks: const ['a:art|alb', 'a:gone|album', 'a:', 'a:stream|art|alb']);
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor('youtube:bbbbbbbbbbb'), isNotNull);
    expect(yt.seen.length, 1, reason: 'the favourite is not in the lists, the album track is fetched once');
  });

  Future<String> taggedMark(String rules) async {
    await savedAlbumTrack('bbbbbbbbbbb', 'art|alb');
    // Stored as an older version wrote it: `create` would rewrite it.
    final id = await db.into(db.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Old', rules: rules, createdAt: 1));
    return 's:$id';
  }

  test('a marked smart playlist with a removed `tag:` rule keeps its offline copies', () async {
    final mark = await taggedMark('tag:gym');
    final c = make(_Net(const NetworkKind()), lists: const [], marks: [mark]);
    final store = c.read(offlineStoreProvider);
    await store.put('youtube:bbbbbbbbbbb', File(p.join(tmp.path, 'x.m4a.part'))..writeAsBytesSync([1]), source: 3);
    await c.read(offlineRunnerProvider).poke();
    expect(await store.fileFor('youtube:bbbbbbbbbbb'), isNotNull);
  });

  test('a marked smart playlist with `-tag:` queues nothing', () async {
    final mark = await taggedMark('-tag:gym');
    final c = make(_Net(const NetworkKind()), lists: const [], marks: [mark]);
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen, isEmpty);
  });

  test('a marked smart playlist is fetched with its page closed', () async {
    final mark = await taggedMark('-zzz');
    final c = make(_Net(const NetworkKind()), lists: const [], marks: [mark]);
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor('youtube:bbbbbbbbbbb'), isNotNull);
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('beside a removed `tag:` rule the other lists still download', () async {
    final mark = await taggedMark('-tag:gym');
    final c = make(_Net(const NetworkKind()), marks: [mark]);
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen.length, 1);
    expect(await c.read(offlineStoreProvider).fileFor(key), isNotNull);
  });

  test('offlineAuto off: nothing', () async {
    final c = make(_Net(const NetworkKind()), auto: false);
    await c.read(offlineRunnerProvider).poke();
    expect(yt.seen, isEmpty);
  });

  test('offline queue: a track with an Offline file counts as having a file', () async {
    final root = Directory(p.join(tmp.path, 'offline'));
    final online = OnlineEntries();
    final a = online.register(const YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'C', duration: null));
    final b = online.register(const YtResult(id: 'bbbbbbbbbbb', title: 'B', channel: 'C', duration: null));
    final cache = StreamCache(Directory(p.join(tmp.path, 'c')), freeSpace: () async => null);
    await cache.open();
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      offlineRootProvider.overrideWithValue(() async => root),
      networkProbeProvider.overrideWithValue(_Net(const NetworkKind(online: false))),
      streamCacheProvider.overrideWithValue(cache),
      onlineEntriesProvider.overrideWithValue(online),
      audioHandlerProvider.overrideWithValue(_Handler()),
      queueProvider.overrideWith((ref) => Stream.value([online.trackOf(a)!, online.trackOf(b)!])),
    ]);
    addTearDown(c.dispose);
    final part = File(p.join(tmp.path, 'x.m4a.part'))..writeAsBytesSync([1]);
    await c.read(offlineStoreProvider).put(key, part, source: 0);
    c.listen(networkOnlineProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await c.read(queueOfflineOutProvider.future), {b});
  });

  Future<ProviderContainer> offlineQueue(OnlineEntries online, StreamCache cache, List<Track> queue) async {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      networkProbeProvider.overrideWithValue(_Net(const NetworkKind(online: false))),
      streamCacheProvider.overrideWithValue(cache),
      offlineStoreLookupProvider.overrideWithValue(null),
      onlineEntriesProvider.overrideWithValue(online),
      audioHandlerProvider.overrideWithValue(_Handler()),
      queueProvider.overrideWith((ref) => Stream.value(queue)),
    ]);
    addTearDown(c.dispose);
    c.listen(networkOnlineProvider, (_, _) {});
    await c.read(networkOnlineProvider.future);
    return c;
  }

  Future<StreamCache> openCache() async {
    final cache = StreamCache(Directory(p.join(tmp.path, 'cq')), freeSpace: () async => null);
    await cache.open();
    return cache;
  }

  test('offline queue: a streamed row whose path has no cache key is never out', () async {
    final tid = await StreamRowRepository(db).ensureStreamRow(const YtResult(id: 'ccccccccccc', title: 'C', channel: 'C', duration: null));
    await (db.update(db.tracks)..where((t) => t.id.equals(tid))).write(const TracksCompanion(path: Value('no-key-here')));
    final row = await (db.select(db.tracks)..where((t) => t.id.equals(tid))).getSingle();
    final c = await offlineQueue(OnlineEntries(), await openCache(), [row]);
    expect(await c.read(queueOfflineOutProvider.future), isEmpty);
  });

  test('offline queue: an online entry with a cached file but no synthetic track is not out', () async {
    final online = _NoTrackEntries();
    final a = online.register(const YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'C', duration: null));
    final b = online.register(const YtResult(id: 'bbbbbbbbbbb', title: 'B', channel: 'C', duration: null));
    final cache = await openCache();
    await cache.put('youtube:aaaaaaaaaaa', File(p.join(tmp.path, 'q.m4a.part'))..writeAsBytesSync([1]));
    final queue = [online.trackOf(QueueId(a.value))!, online.trackOf(QueueId(b.value))!];
    online.hidden = true;
    final c = await offlineQueue(online, cache, queue);
    expect(await c.read(queueOfflineOutProvider.future), {b});
  });

  test('a file over the cap once downloaded is not fetched again in the session', () async {
    yt.size = 2 << 20;
    await (db.update(db.tracks)).write(const TracksCompanion(durationMs: Value(1000)));
    final c = make(_Net(const NetworkKind()), capMb: 1);
    final r = c.read(offlineRunnerProvider);
    for (var i = 0; i < 4; i++) {
      await r.poke();
    }
    expect(yt.seen.length, 1);
    expect(await c.read(offlineStoreProvider).fileFor(key), isNull);
  });

  test('a daylist in error keeps the files kept for it', () async {
    final c = make(_Net(const NetworkKind()),
        lists: const [OfflineList.favorites, OfflineList.daylist], daylist: daylistProvider.overrideWith(_ErrDaylist.new));
    final store = c.read(offlineStoreProvider);
    const other = 'youtube:bbbbbbbbbbb';
    await store.put(other, File(p.join(tmp.path, 'x.m4a.part'))..writeAsBytesSync([1, 2, 3]), source: 1);
    await c.read(offlineRunnerProvider).poke();
    expect(await store.fileFor(other), isNotNull);
  });

  test('the daylist is not built when Offline does not ask for it; Offline has its own gate', () async {
    daylistBuilds = 0;
    final c = make(_Net(const NetworkKind()), daylist: daylistProvider.overrideWith(_CountDaylist.new));
    await c.read(offlineRunnerProvider).poke();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(daylistBuilds, 0);
    expect(identical(c.read(offlineGateProvider), c.read(radioGateProvider)), isFalse);
  });

  test('a heart removed with no network still removes the file (cleanup does not wait for the network)', () async {
    final net = _Net(const NetworkKind());
    final c = make(net, debounce: const Duration(milliseconds: 10));
    await c.read(offlineRunnerProvider).poke();
    expect(await c.read(offlineStoreProvider).fileFor(key), isNotNull);
    net.kind = const NetworkKind(online: false);
    await (db.update(db.tracks)).write(const TracksCompanion(isFavorite: Value(false)));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(await c.read(offlineStoreProvider).fileFor(key), isNull);
  });

  test('the Offline download shows as an activity while it runs', () async {
    final c = make(_Net(const NetworkKind()));
    final seen = <bool>[];
    c.listen(offlineFetchingProvider, (_, v) => seen.add(v));
    await c.read(offlineRunnerProvider).poke();
    expect(seen, [true, false]);
  });
}
