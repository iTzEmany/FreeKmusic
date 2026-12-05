import 'dart:io';

import 'package:codecore/core/platform.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/folder_repository.dart';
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
import 'package:codecore/services/online/youtube_service.dart' show DownloadProgress;
import 'package:codecore/services/scanner/library_scanner.dart';
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// 181.7 step 2: `ShareHubNotifier.accept` as it is today. Complements
/// share_hub_receive_test.dart (disk error, Android 11+ publish, meta).
class _Client extends LanClient {
  _Client({this.failAccept = false, this.failId, this.cancelAtId, this.disk = false});
  final bool failAccept, disk;
  final int? failId, cancelAtId;
  final actions = <String>[];
  final fetched = <int>[];

  @override
  Future<void> offerAction(String host, int port, String offerId, String action, String token,
      {int? tlsPort, String? pin}) async {
    actions.add(action);
    if (failAccept && action == 'accept') throw const LanException(LanError.unreachable);
  }

  @override
  Stream<DownloadProgress> downloadOfferItem(
      String host, int port, String offerId, String token, OfferItem item, Directory outDir,
      {CancelToken? cancel}) async* {
    fetched.add(item.id);
    if (item.id == failId) {
      throw disk ? const FileSystemException('disk full', '/x') : const LanException(LanError.failed);
    }
    if (item.id == cancelAtId) cancel!.cancel();
    outDir.createSync(recursive: true);
    final f = File(p.join(outDir.path, '${item.baseName}.mp3'))..writeAsStringSync('a');
    yield DownloadProgress(received: 1, total: 1, path: f.path);
  }
}

class _Scanner implements LibraryScanner {
  _Scanner(this.db);
  final AppDatabase db;
  @override
  Stream<ScanProgress> scanFiles(Folder folder, List<String> paths) async* {
    for (final path in paths) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: path, title: 't', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    }
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

IncomingOffer _offer(int files, {String id = 'o1', List<StreamOffer> streams = const []}) => IncomingOffer(
      offerId: id,
      fromId: 'f',
      fromName: 'n',
      fromHost: '10.0.0.2',
      fromPort: 1,
      token: 'tok12345',
      items: [for (var i = 1; i <= files; i++) OfferItem(id: i, title: 'Song $i', sizeBytes: 1, ext: 'mp3')],
      streams: streams,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Directory root;
  late ProviderContainer c;
  const channel = MethodChannel('codecore/publish');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> boot(_Client client) async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    root = await Directory.systemTemp.createTemp('hubacc');
    addTearDown(() => root.delete(recursive: true));
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (_) async => root.path);
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      databaseProvider.overrideWithValue(db),
      folderRepositoryProvider.overrideWithValue(FolderRepository(db)),
      coversDirProvider.overrideWithValue(Directory(p.join(root.path, 'covers'))),
      trackRepositoryProvider.overrideWithValue(TrackRepository(db)),
      lanClientProvider.overrideWithValue(client),
      libraryScannerProvider.overrideWithValue(_Scanner(db)),
      mediaPublisherProvider.overrideWithValue(MediaPublisher(channel: channel)),
      downloadIndexProvider.overrideWith((ref) async => DownloadIndex(File('${root.path}/idx.json'))),
    ]);
    addTearDown(c.dispose);
  }

  tearDown(() {
    debugIsAndroidOverride = null;
    debugAndroidSdk = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  Future<int> rows() async => (await db.select(db.tracks).get()).length;

  test('success: every file fetched in order, the sender hears accept then done, a row per file', () async {
    final client = _Client();
    await boot(client);
    final o = _offer(2);
    await c.read(shareHubProvider.notifier).accept(o);
    expect((o.status, o.received), (OfferStatus.done, 2));
    expect(client.fetched, [1, 2]);
    expect(client.actions, ['accept', 'done']);
    expect(await rows(), 2);
    expect(c.read(shareHubProvider).error, isNull);
  });

  test('a disk error half way: files before it stay in the library, the offer fails, the sender still hears done', () async {
    final client = _Client(failId: 2, disk: true);
    await boot(client);
    final o = _offer(3);
    await c.read(shareHubProvider.notifier).accept(o);
    expect(o.status, OfferStatus.failed);
    expect(o.received, 1);
    expect(client.fetched, [1, 2], reason: 'the third is never asked for');
    expect(client.actions, ['accept', 'done']);
    expect(await rows(), 1);
    expect(c.read(shareHubProvider).error, LanError.failed);
  });

  test('a network error half way: same outcome here, but the sender is NOT told done (only the generic branch sends it)', () async {
    final client = _Client(failId: 2);
    await boot(client);
    final o = _offer(3);
    await c.read(shareHubProvider.notifier).accept(o);
    expect(o.status, OfferStatus.failed);
    expect(client.fetched, [1, 2]);
    expect(client.actions, ['accept'], reason: 'CHAR: a LanException skips the done call');
    expect(await rows(), 1);
  });

  test('the sender refuses the accept: failed with its error, nothing fetched, no done', () async {
    final client = _Client(failAccept: true);
    await boot(client);
    final o = _offer(1);
    await c.read(shareHubProvider.notifier).accept(o);
    expect(o.status, OfferStatus.failed);
    expect(client.fetched, isEmpty);
    expect(client.actions, ['accept']);
    expect(c.read(shareHubProvider).error, LanError.unreachable);
  });

  test('cancelled while receiving: the loop stops, no further file, and the offer is not «done»', () async {
    final client = _Client(cancelAtId: 2);
    await boot(client);
    final o = _offer(3);
    await c.read(shareHubProvider.notifier).accept(o);
    expect(client.fetched, [1, 2], reason: 'item 2 cancelled the token while it was being fetched; 3 is skipped');
    expect(o.status, OfferStatus.failed, reason: 'received (2) != items (3)');
    expect(client.actions, ['accept', 'done']);
  });

  test('a second accept of an answered offer does nothing; two at once both pass the pending check', () async {
    final client = _Client();
    await boot(client);
    final hub = c.read(shareHubProvider.notifier);
    final o = _offer(1);
    await hub.accept(o);
    await hub.accept(o);
    expect(client.actions, ['accept', 'done'], reason: 'status is no longer pending');

    final twin = _offer(1, id: 'o2');
    await Future.wait([hub.accept(twin), hub.accept(twin)]);
    expect(client.actions.where((a) => a == 'accept'), hasLength(3),
        reason: 'CHAR: the pending check is not atomic; today both calls ask the sender');
  });

  test('two offers with the same file name: both are received, the second overwrites in the folder (the fake does not rename)', () async {
    final client = _Client();
    await boot(client);
    final hub = c.read(shareHubProvider.notifier);
    await hub.accept(_offer(1, id: 'a'));
    await hub.accept(_offer(1, id: 'b'));
    expect(client.actions.where((a) => a == 'done'), hasLength(2));
    expect(await rows(), 1, reason: 'one file path: one row');
  });

  test('Android 11+: the file is received in the work folder and handed to MediaStore', () async {
    debugIsAndroidOverride = true;
    debugAndroidSdk = 30;
    final client = _Client();
    await boot(client);
    final published = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      published.add((call.arguments as Map)['path'] as String);
      return p.join(root.path, 'Music', 'FreeKmusic', 'Ricevuti', 'Song 1.mp3');
    });
    final o = _offer(1);
    await c.read(shareHubProvider.notifier).accept(o);
    expect(published, hasLength(1));
    expect(p.basename(p.dirname(published.single)), 'Ricevuti');
    expect(p.basename(p.dirname(p.dirname(published.single))), 'download-work');
    expect(o.status, OfferStatus.done);
  });
}
