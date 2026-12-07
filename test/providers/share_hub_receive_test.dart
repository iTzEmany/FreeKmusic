import 'dart:io';

import 'package:codecore/core/platform.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
import 'package:codecore/data/repositories/hidden_playlists.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart' show lanClientProvider;
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/download_index.dart';
import 'package:codecore/services/online/media_publisher.dart';
import 'package:codecore/services/online/youtube_service.dart'
    show DownloadProgress;
import 'package:codecore/services/scanner/library_scanner.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/track_meta.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class _Client extends LanClient {
  _Client({this.fail = false, this.failId, this.steps, this.watch});
  final bool fail;

  /// Percent steps (of 100) to report before the file; [watch] is read after each one is handled.
  final List<int>? steps;
  final double Function()? watch;
  final seen = <double>[];
  final int? failId;
  final actions = <String>[];
  Directory? outDir;

  @override
  Future<void> offerAction(
    String host,
    int port,
    String offerId,
    String action,
    String token, {
    int? tlsPort,
    String? pin,
  }) async {
    actions.add(action);
  }

  @override
  Stream<DownloadProgress> downloadOfferItem(
    String host,
    int port,
    String offerId,
    String token,
    OfferItem item,
    Directory outDir, {
    CancelToken? cancel,
  }) async* {
    this.outDir = outDir;
    for (final pct in steps ?? const <int>[]) {
      yield DownloadProgress(received: pct, total: 100);
      seen.add(watch!());
    }
    if (fail || item.id == failId) {
        throw const FileSystemException(
        'Creation failed',
        '/x',
        OSError('Operation not permitted', 1),
      );
    }
    outDir.createSync(recursive: true);
    final f = File(p.join(outDir.path, '${item.baseName}.mp3'))
      ..writeAsStringSync('a');
    yield DownloadProgress(received: 1, total: 1, path: f.path);
  }
}

class _Scanner implements LibraryScanner {
  _Scanner(this.db);
  final AppDatabase db;
  @override
  Stream<ScanProgress> scanFiles(Folder folder, List<String> paths) async* {
    for (final path in paths) {
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: path,
              title: 't',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
    }
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

IncomingOffer _offer() => IncomingOffer(
  offerId: 'o1',
  fromId: 'f',
  fromName: 'n',
  fromHost: '10.0.0.2',
  fromPort: 1,
  token: 'tok12345',
  items: const [
    OfferItem(
      id: 1,
      title: 'Song 1',
      sizeBytes: 1,
      ext: 'mp3',
      meta: TrackMeta(title: 'Meta Title'),
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Directory root;
  late ProviderContainer c;
  const channel = MethodChannel('codecore/publish');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> boot(_Client client, {Object? publishError}) async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    root = await Directory.systemTemp.createTemp('hubrecv');
    addTearDown(() => root.delete(recursive: true));
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => root.path,
    );
    c = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(
          SettingsStore(await SharedPreferences.getInstance()),
        ),
        databaseProvider.overrideWithValue(db),
        folderRepositoryProvider.overrideWithValue(FolderRepository(db)),
        coversDirProvider.overrideWithValue(
          Directory(p.join(root.path, 'covers')),
        ),
        trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
        lanClientProvider.overrideWithValue(client),
        libraryScannerProvider.overrideWithValue(_Scanner(db)),
        mediaPublisherProvider.overrideWithValue(
          MediaPublisher(channel: channel),
        ),
        downloadIndexProvider.overrideWith(
          (ref) async => DownloadIndex(File('${root.path}/idx.json')),
        ),
      ],
    );
    addTearDown(c.dispose);
  }

  tearDown(() {
    debugIsAndroidOverride = null;
    debugAndroidSdk = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('a disk error while receiving ends the offer failed, with an error, and tells the sender done', () async {
    final client = _Client(fail: true);
    await boot(client);
    final o = _offer();
    await c.read(shareHubProvider.notifier).accept(o);
    expect(o.status, OfferStatus.failed);
    expect(c.read(shareHubProvider).error, LanError.failed);
    expect(client.actions, ['accept', 'done']);
  });

  test('file progress is republished in 2% steps and reset after the file', () async {
    late IncomingOffer o;
    final client = _Client(steps: [1, 3, 4, 6], watch: () => o.fileProgress);
    await boot(client);
    o = _offer();
    await c.read(shareHubProvider.notifier).accept(o);
    expect(client.seen, [0, 0.03, 0.03, 0.06]);
    expect(o.fileProgress, 0);
    expect(o.status, OfferStatus.done);
  });

  test('file progress is reset when the file fails halfway', () async {
    late IncomingOffer o;
    final client = _Client(steps: [60], watch: () => o.fileProgress, fail: true);
    await boot(client);
    o = _offer();
    await c.read(shareHubProvider.notifier).accept(o);
    expect(client.seen, [0.6]);
    expect((o.status, o.fileProgress), (OfferStatus.failed, 0));
  });

  test('Android 11+: received in download-work/Ricevuti, published, the row is the published path and the work copy is gone', () async {
    debugIsAndroidOverride = true;
    debugAndroidSdk = 30;
    final client = _Client();
    await boot(client);
    final finalPath = p.join(
      root.path,
      'Music',
      'FreeKmusic',
      'Ricevuti',
      'Song 1.mp3',
    );
    final published = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map;
      published.add(args['path'] as String);
      expect(args['subdir'], 'Ricevuti');
      return finalPath;
    });
    final o = _offer();
    await c.read(shareHubProvider.notifier).accept(o);
    final work = p.join((await downloadWorkDir()).path, 'Ricevuti');
    expect(client.outDir!.path, work);
    expect(published, [p.join(work, 'Song 1.mp3')]);
    expect(File(published.single).existsSync(), isFalse);
    expect(
      (await TrackRepository(db).byPath(finalPath))!.title,
      'Meta Title',
    ); // the meta lands on the published row
    expect((o.status, o.received), (OfferStatus.done, 1));
    expect(client.actions, ['accept', 'done']);
  });

  test(
    'Android 11+: a refused publish drops the work copy and fails the offer',
    () async {
      debugIsAndroidOverride = true;
      debugAndroidSdk = 30;
      final client = _Client();
      await boot(client);
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'denied'),
      );
      final o = _offer();
      await c.read(shareHubProvider.notifier).accept(o);
      expect(o.status, OfferStatus.failed);
      expect(
        File(p.join(client.outDir!.path, 'Song 1.mp3')).existsSync(),
        isFalse,
      );
      expect(client.actions, ['accept', 'done']);
    },
  );

  test('below Android 11 and on desktop: the public folder is used and nothing is published', () async {
    await boot(_Client());
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls++;
      return null;
    });
    final pub = p.join(root.path, 'pub');
    expect((await receiveDir(pub)).path, p.join(pub, 'Ricevuti'));
    debugIsAndroidOverride = true;
    debugAndroidSdk = 29;
    expect((await receiveDir(pub)).path, p.join(pub, 'Ricevuti'));
    expect(await publishReceived(c.read, '/x/a.mp3'), '/x/a.mp3');
    expect(calls, 0);
  });

  test('Android 11+: item 1 published, item 2 fails: item 1 keeps its row and meta, the offer fails, no playlist', () async {
    debugIsAndroidOverride = true;
    debugAndroidSdk = 30;
    final client = _Client(failId: 2);
    await boot(client);
    final finalPath = p.join(root.path, 'Music', 'Song 1.mp3');
    messenger.setMockMethodCallHandler(channel, (call) async => finalPath);
    final o = IncomingOffer(
      offerId: 'o1',
      fromId: 'f',
      fromName: 'n',
      fromHost: '10.0.0.2',
      fromPort: 1,
      token: 'tok12345',
      items: const [
        OfferItem(
          id: 1,
          title: 'Song 1',
          sizeBytes: 1,
          ext: 'mp3',
          meta: TrackMeta(title: 'Meta Title'),
        ),
        OfferItem(id: 2, title: 'Song 2', sizeBytes: 1, ext: 'mp3'),
      ],
      playlist: const OfferPlaylist(
        key: 'k',
        name: 'Mix',
        part: 1,
        parts: 1,
        order: [(item: 1, stream: null), (item: 2, stream: null)],
      ),
    );
    await c.read(shareHubProvider.notifier).accept(o);
    expect(o.status, OfferStatus.failed);
    expect((await TrackRepository(db).byPath(finalPath))!.title, 'Meta Title');
    expect(await db.visiblePlaylists(), isEmpty);
    expect(client.actions, ['accept', 'done']);
  });

  test('a stream-only offer creates no Ricevuti folder (not even a relative one in the working directory)', () async {
    final client = _Client();
    await boot(client);
    final o = IncomingOffer(
      offerId: 'o1',
      fromId: 'f',
      fromName: 'n',
      fromHost: '10.0.0.2',
      fromPort: 1,
      token: 'tok12345',
      items: const [],
      streams: const [StreamOffer(key: 'youtube:abcdefghijk', title: 'Live')],
    );
    final rel = Directory('Ricevuti');
    final had = rel.existsSync();
    await c.read(shareHubProvider.notifier).accept(o);
    expect(client.outDir, isNull);
    expect(rel.existsSync(), had);
  });

  test('a failed first sweep of the receive folder is retried by the next receive', () async {
    await boot(_Client());
    final pub = p.join(root.path, 'pubretry');
    File(pub).writeAsStringSync('a file where the folder should go'); // create(recursive) fails
    await expectLater(receiveDir(pub), throwsA(isA<FileSystemException>()));
    File(pub).deleteSync();
    expect((await receiveDir(pub)).existsSync(), isTrue);
  });
}
