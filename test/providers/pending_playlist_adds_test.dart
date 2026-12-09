import 'dart:async';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:codecore/providers/pending_playlist_adds.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:flutter_test/flutter_test.dart';

const _song = YtResult(id: 'v1', title: 'T', channel: 'C', duration: null);

DownloadItem _item(DownloadStatus status, {String? tag, String? path}) =>
    DownloadItem(id: 1, result: _song, status: status, tag: tag, path: path);

void main() {
  late StreamController<DownloadItem> settled;
  late List<String> added;
  late List<String> replaced;

  setUp(() {
    settled = StreamController<DownloadItem>.broadcast(sync: true);
    added = [];
    replaced = [];
    PendingPlaylistAdds(
      settled: settled.stream,
      trackIdForPath: (path) async => path == '/m/a.m4a' ? 42 : null,
      addTracks: (pl, ids) async => added.add('$pl:$ids'),
      replaceStream: (r, id) => replaced.add('${r.id}:$id'),
    );
  });

  test('a download that finished joins the playlist in its tag', () async {
    settled.add(_item(DownloadStatus.done, tag: addToPlaylistTag([7]), path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(added, ['7:[42]']);
  });

  test('a download with two playlists joins both', () async {
    settled.add(_item(DownloadStatus.done, tag: addToPlaylistTag([3, 7]), path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(added, ['3:[42]', '7:[42]']);
  });

  test('addto:5 parses to playlist 5; addto:, addto:x and foo add nothing', () async {
    expect(parseAddToPlaylistTag('addto:5'), [5]);
    expect(parseAddToPlaylistTag('addto:3,7'), [3, 7]);
    expect(addToPlaylistTag([3, 7]), 'addto:3,7');
    for (final t in ['addto:', 'addto:x', 'addto:3,x', 'foo', null]) {
      expect(parseAddToPlaylistTag(t), isEmpty, reason: '$t');
    }
    settled.add(_item(DownloadStatus.done, tag: 'addto:5', path: '/m/a.m4a'));
    for (final t in ['addto:', 'addto:x', 'foo']) {
      settled.add(_item(DownloadStatus.done, tag: t, path: '/m/a.m4a'));
    }
    await pumpEventQueue();
    expect(added, ['5:[42]']);
  });

  test('only positive decimal ids are valid, duplicates collapse', () {
    for (final t in ['addto:-1', 'addto: 3', 'addto:+5', 'addto:0x10', 'addto:0', 'addto:3,', 'addto:1.5']) {
      expect(parseAddToPlaylistTag(t), isEmpty, reason: t);
    }
    expect(parseAddToPlaylistTag('addto:3,3,7'), [3, 7]);
  });

  test('a playlist that fails does not block the others', () async {
    final got = <int>[];
    PendingPlaylistAdds(
      settled: settled.stream,
      trackIdForPath: (_) async => 42,
      addTracks: (pl, ids) async {
        if (pl == 3) throw StateError('locked');
        got.add(pl);
      },
    );
    settled.add(_item(DownloadStatus.done, tag: 'addto:3,7', path: '/m/b.m4a'));
    await pumpEventQueue();
    expect(got, [7]);
  });

  test('a failed download adds nothing', () async {
    settled.add(_item(DownloadStatus.failed, tag: addToPlaylistTag([7])));
    await pumpEventQueue();
    expect(added, isEmpty);
  });

  test('another tag, or none, adds nothing', () async {
    settled.add(_item(DownloadStatus.done, tag: 'import:1:2', path: '/m/a.m4a'));
    settled.add(_item(DownloadStatus.done, path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(added, isEmpty);
  });

  test('any finished download swaps the stream entries of that song for the library track', () async {
    settled.add(_item(DownloadStatus.done, path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(replaced, ['v1:42']);
    expect(added, isEmpty);
    settled.add(_item(DownloadStatus.done, tag: addToPlaylistTag([7]), path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(replaced, ['v1:42', 'v1:42']);
    expect(added, ['7:[42]']);
  });

  test('a failed download replaces nothing', () async {
    settled.add(_item(DownloadStatus.failed, path: '/m/a.m4a'));
    await pumpEventQueue();
    expect(replaced, isEmpty);
  });

  group('libraryAdder', () {
    late AppDatabase db;
    late SettingsStore store;
    late _Queue queue;
    late Directory dir;
    late DownloadIndex index;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = SettingsStore(await SharedPreferences.getInstance());
      db = AppDatabase(NativeDatabase.memory());
      queue = _Queue();
      dir = await Directory.systemTemp.createTemp('adder');
      index = DownloadIndex(File('${dir.path}/i.json'));
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });
    });

    Future<ProviderContainer> container(
      StorageMode mode, {
      StreamRowRepository Function(AppDatabase)? repo,
      PlaylistRepository Function(AppDatabase)? playlists,
    }) async {
      await store.writeSettings(store.readSettings().copyWith(storageMode: mode));
      final c = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        if (repo != null) streamRowRepositoryProvider.overrideWithValue(repo(db)),
        if (playlists != null) playlistRepositoryProvider.overrideWithValue(playlists(db)),
        settingsStoreProvider.overrideWithValue(store),
        downloadsProvider.overrideWith(() => queue),
        downloadIndexProvider.overrideWith((ref) async => index),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    Future<List<Track>> savedRows() async =>
        (await db.select(db.tracks).get()).where((t) => t.kind == 2 && t.saved).toList();

    test('streaming mode saves a row, starts no job and joins the playlist of an addto: tag at once', () async {
      final c = await container(StorageMode.stream);
      final pid = await c.read(playlistRepositoryProvider).create('P');
      expect(await c.read(libraryAdderProvider).add(_song, tag: addToPlaylistTag([pid])), isTrue);
      expect(queue.added, isEmpty);
      final rows = await savedRows();
      expect(rows, hasLength(1));
      expect((await c.read(playlistRepositoryProvider).watchTracks(pid).first).map((t) => t.id), [rows.single.id]);
    });

    test('device mode saves the row, then downloads it keeping the addto: tag (D-695)', () async {
      final c = await container(StorageMode.device);
      await c.read(libraryAdderProvider).add(_song, tag: addToPlaylistTag([1]));
      expect(queue.added, ['v1:addto:1']);
      expect(await savedRows(), hasLength(1));
      expect(await c.read(libraryAdderProvider).saveNow(_song), isNull, reason: 'device mode saves nothing before the download');
    });

    test('a song already downloaded makes no second row in streaming mode', () async {
      final file = File('${dir.path}/a.m4a')..writeAsStringSync('x');
      await index.add('v1', file.path);
      final c = await container(StorageMode.stream);
      await c.read(libraryAdderProvider).add(_song);
      expect(await savedRows(), isEmpty);
      expect(await c.read(libraryAdderProvider).saveNow(_song), isNull);
    });

    test('a saved song counts as «in libreria» and a second add changes nothing', () async {
      final c = await container(StorageMode.stream);
      final sub = c.listen(savedStreamKeysProvider, (_, _) {});
      addTearDown(sub.close);
      expect(c.read(inLibraryOfProvider)('v1', MediaSource.youtube), isFalse);
      expect(await c.read(libraryAdderProvider).add(_song), isTrue);
      await c.read(savedStreamKeysProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(inLibraryOfProvider)('v1', MediaSource.youtube), isTrue);
      expect(await c.read(libraryAdderProvider).add(_song), isTrue);
      expect(await savedRows(), hasLength(1));
      expect(queue.added, isEmpty);
    });

    test('alreadyThere: streaming counts a saved stream, device mode only a downloaded file', () async {
      for (final mode in StorageMode.values) {
        final c = await container(mode);
        c.listen(savedStreamKeysProvider, (_, _) {});
        await c.read(libraryAdderProvider).saveStreamNow(_song);
        await c.read(savedStreamKeysProvider.future);
        await Future<void>.delayed(Duration.zero);
        expect(c.read(libraryAdderProvider).alreadyThere('v1', MediaSource.youtube), mode == StorageMode.stream, reason: '$mode');
      }
      final file = File('${dir.path}/a.m4a')..writeAsStringSync('x');
      await index.add('v1', file.path);
      final c = await container(StorageMode.device);
      c.listen(downloadIndexProvider, (_, _) {});
      await c.read(downloadIndexProvider.future);
      expect(c.read(libraryAdderProvider).alreadyThere('v1', MediaSource.youtube), isTrue);
    });

    test('alreadyThere with the index still loading says no, whatever the mode', () async {
      final file = File('${dir.path}/a.m4a')..writeAsStringSync('x');
      await index.add('v1', file.path);
      for (final mode in StorageMode.values) {
        await store.writeSettings(store.readSettings().copyWith(storageMode: mode));
        final c = ProviderContainer(overrides: [
          databaseProvider.overrideWithValue(db),
          settingsStoreProvider.overrideWithValue(store),
          downloadIndexProvider.overrideWith((ref) => Completer<DownloadIndex>().future),
        ]);
        addTearDown(c.dispose);
        expect(c.read(libraryAdderProvider).alreadyThere('v1', MediaSource.youtube), isFalse, reason: '$mode');
      }
    });

    test('download saves the row first, but not when the file is already there', () async {
      var c = await container(StorageMode.device);
      await c.read(libraryAdderProvider).download(_song);
      expect(await savedRows(), hasLength(1));
      expect(queue.added, ['v1']);
      await db.delete(db.tracks).go();
      final file = File('${dir.path}/a.m4a')..writeAsStringSync('x');
      await index.add('v1', file.path);
      queue = _Queue();
      c = await container(StorageMode.device);
      await c.read(libraryAdderProvider).download(_song, tag: addToPlaylistTag([3]));
      expect(await savedRows(), isEmpty);
      expect(queue.added, ['v1:addto:3']);
    });

    test('add with a file already there goes through the download path with its tag; saved + playlist still joins it', () async {
      final file = File('${dir.path}/a.m4a')..writeAsStringSync('x');
      await index.add('v1', file.path);
      var c = await container(StorageMode.stream);
      await c.read(libraryAdderProvider).add(_song, tag: addToPlaylistTag([3]));
      expect(queue.added, ['v1:addto:3']);
      expect(await savedRows(), isEmpty);
      // A saved row and a playlist: the song still joins the playlist (no early «already there»).
      await File(file.path).delete();
      index = DownloadIndex(File('${dir.path}/i2.json'));
      queue = _Queue();
      c = await container(StorageMode.stream);
      final pid = await c.read(playlistRepositoryProvider).create('P');
      c.listen(savedStreamKeysProvider, (_, _) {});
      await c.read(libraryAdderProvider).add(_song);
      await c.read(savedStreamKeysProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(await c.read(libraryAdderProvider).add(_song, tag: addToPlaylistTag([pid])), isTrue);
      expect((await c.read(playlistRepositoryProvider).watchTracks(pid).first), hasLength(1));
      expect(await savedRows(), hasLength(1));
    });

    test('a failed save is reported (null), never turned into a download', () async {
      final c = await container(StorageMode.stream, repo: (db) => _FailingStreams(db));
      expect(await c.read(libraryAdderProvider).add(_song), isNull);
      expect(queue.added, isEmpty);
    });

    test('a failed put in the playlist is reported (null)', () async {
      final c = await container(StorageMode.stream, playlists: (db) => _FailingPlaylists(db));
      expect(await c.read(libraryAdderProvider).add(_song, tag: addToPlaylistTag([1])), isNull);
      expect(queue.added, isEmpty);
    });
  });
}

class _FailingStreams extends StreamRowRepository {
  _FailingStreams(super.db);
  @override
  Future<int?> saveStream(YtResult r) => throw StateError('disk full');
}

class _FailingPlaylists extends PlaylistRepository {
  _FailingPlaylists(super.db);
  @override
  Future<int> addStreamTracks(int playlistId, List<int> ids) => throw StateError('locked');
}

class _Queue extends DownloadsNotifier {
  final added = <String>[];
  @override
  List<DownloadItem> build() => const [];
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    added.add('${r.id}:${tag ?? ''}'.replaceAll(RegExp(r':$'), ''));
    return false;
  }
}
