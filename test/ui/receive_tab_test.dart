import 'dart:async';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/services/share/received_meta.dart' show ReceivedCover;
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/services/scanner/library_scanner.dart';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart' show ShareController, lanClientProvider, shareControllerProvider;
import 'package:codecore/core/online/yt_types.dart' show DownloadProgress;
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/ui/screens/share/incoming_offer_tile.dart';
import 'package:codecore/ui/screens/share/receive_tab.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';
import '../support/temp_dir.dart';

class _Client extends LanClient {
  @override
  Future<RemoteInfo> hello(
    String host,
    int port, {
    CancelToken? cancel,
  }) async => const RemoteInfo('Remote');

  @override
  Future<List<RemoteTrack>> manifest(
    String host,
    int port,
    String pin, {
    CancelToken? cancel,
    int? tlsPort,
  }) async => const [
    RemoteTrack(id: 1, title: 'Song', sizeBytes: 1, durationMs: 1, ext: 'mp3'),
  ];

  @override
  Stream<DownloadProgress> download(
    String host,
    int port,
    String pin,
    RemoteTrack t,
    Directory outDir, {
    CancelToken? cancel,
  }) async* {
    throw const FileSystemException(
      'Creation failed',
      '/x',
      OSError('Operation not permitted', 1),
    );
  }
}

class _Scanner implements LibraryScanner {
  final done = Completer<void>();
  @override
  Stream<ScanProgress> scanFiles(Folder folder, List<String> paths) async* {
    await done.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Applied implements ShareController {
  @override
  Future<void> applyReceived(String path, TrackMeta? meta, {Future<ReceivedCover?> Function()? fetchCover}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Two songs; the connection and the first file wait for the test.
class _Gated extends LanClient {
  _Gated(this.dir);
  final Directory dir;
  final scanner = _Scanner();
  final fileGate = Completer<void>();
  Completer<void>? helloGate;
  bool wrongPin = false;
  int hellos = 0, downloads = 0;

  @override
  Future<RemoteInfo> hello(String host, int port, {CancelToken? cancel}) async {
    hellos++;
    await helloGate?.future;
    return const RemoteInfo('Remote');
  }

  @override
  Future<List<RemoteTrack>> manifest(String host, int port, String pin, {CancelToken? cancel, int? tlsPort}) async {
    if (wrongPin) throw const LanException(LanError.wrongPin);
    return const [
      RemoteTrack(id: 1, title: 'One', sizeBytes: 1, durationMs: 1, ext: 'mp3'),
      RemoteTrack(id: 2, title: 'Two', sizeBytes: 1, durationMs: 1, ext: 'mp3'),
    ];
  }

  @override
  Stream<DownloadProgress> download(String host, int port, String pin, RemoteTrack t, Directory outDir,
      {CancelToken? cancel}) async* {
    downloads++;
    if (t.id == 1) await fileGate.future;
    final file = File('${dir.path}/${t.id}.mp3')..writeAsBytesSync([0]);
    yield DownloadProgress(received: 1, total: 1, path: file.path);
  }
}

class _Settings extends SettingsNotifier {
  _Settings(this.dir);
  final String dir;
  @override
  AppSettings build() => AppSettings(downloadLocation: dir);
}

void main() {
  testWidgets(
    'receive tab: a disk error while downloading shows the failure and is not busy',
    (tester) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = tempDir();
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const Scaffold(body: ReceiveTab()),
        extraOverrides: [
          lanClientProvider.overrideWithValue(_Client()),
          settingsProvider.overrideWith(() => _Settings(dir.path)),
        ],
      );
      await tester.enterText(find.byType(TextField).first, '127.0.0.1:1234');
      await tester.tap(find.text('Connetti'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.textContaining('Scarica selezionati'));
      // receiveDir creates the folder and sweeps stale parts (real I/O) before the client runs: wait for the failure.
      await pumpUntil(
        tester,
        () => find.text('Trasferimento non riuscito. Controlla la connessione e riprova.').evaluate().isNotEmpty,
        timeout: const Duration(seconds: 20),
        reason: 'the failure is shown',
      );
      expect(find.text('Trasferimento non riuscito. Controlla la connessione e riprova.'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Connetti'))
            .onPressed,
        isNotNull,
      );
      await h.dispose(tester);
    },
  );

  Future<(Harness, _Gated, Directory)> gated(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = tempDir();
    final h = await Harness.create(tester);
    final client = _Gated(dir);
    await h.pump(
      tester,
      const Scaffold(body: ReceiveTab()),
      extraOverrides: [
        lanClientProvider.overrideWithValue(client),
        settingsProvider.overrideWith(() => _Settings(dir.path)),
        libraryScannerProvider.overrideWithValue(client.scanner),
        shareControllerProvider.overrideWithValue(_Applied()),
      ],
    );
    await tester.enterText(find.byType(TextField).first, '127.0.0.1:1234');
    return (h, client, dir);
  }

  testWidgets('connecting: said and shown, the button starts it once', (tester) async {
    final (h, client, _) = await gated(tester);
    client.helloGate = Completer<void>();
    final connect = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Connetti')).onPressed!;
    connect();
    connect();
    await tester.pump();
    expect(find.text('Mi collego…'), findsOneWidget);
    expect(find.text('Collegamento a 127.0.0.1 in corso.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(client.hellos, 1);
    client.helloGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('download: the counter, then «Salvo i brani», once; connecting again shows neither', (tester) async {
    final (h, client, _) = await gated(tester);
    await tester.tap(find.text('Connetti'));
    await tester.pumpAndSettle();
    final download = tester.widget<FilledButton>(find.ancestor(
        of: find.textContaining('Scarica selezionati'), matching: find.bySubtype<FilledButton>())).onPressed!;
    download();
    download();
    await pumpUntil(tester, () => client.downloads > 0, reason: 'the first file is asked');
    await tester.pump();
    expect(find.text('Brano 1 di 2'), findsOneWidget);
    client.fileGate.complete();
    await pumpUntil(tester, () => find.text('Salvo i brani…').evaluate().isNotEmpty, reason: 'saving');
    expect(find.textContaining('Brano '), findsNothing);
    expect(client.downloads, 2, reason: 'one run over the two files');
    client.scanner.done.complete();
    await pumpUntil(tester, () => find.text('Salvo i brani…').evaluate().isEmpty, reason: 'saved');
    client.helloGate = Completer<void>();
    await tester.tap(find.text('Connetti'));
    await tester.pump();
    expect(find.text('Salvo i brani…'), findsNothing);
    client.helloGate!.complete();
    await tester.pumpAndSettle();
    await h.dispose(tester);
  });

  testWidgets('a wrong PIN for another address leaves no list of the first', (tester) async {
    final (h, client, _) = await gated(tester);
    await tester.tap(find.text('Connetti'));
    await tester.pumpAndSettle();
    client.wrongPin = true;
    await tester.enterText(find.byType(TextField).first, '10.0.0.2:1');
    await tester.tap(find.text('Connetti'));
    await tester.pumpAndSettle();
    expect(find.text('PIN errato'), findsOneWidget);
    expect(find.text('Connesso a Remote'), findsNothing);
    expect(find.textContaining('Scarica selezionati'), findsNothing);
    await h.dispose(tester);
  });

  // F-1007: a lone big file sat at «Ricezione 0/1» with an empty bar until it ended.
  testWidgets('incoming offer: the bar moves with the file being received', (tester) async {
    final offer = IncomingOffer(
      offerId: 'o',
      fromId: 'p',
      fromName: 'Pc',
      fromHost: 'h',
      fromPort: 1,
      token: 't',
      items: const [OfferItem(id: 1, title: 'a', ext: 'mp3', sizeBytes: 1000)],
    )
      ..status = OfferStatus.accepted
      ..fileProgress = 0.5;
    offer.received = 0;
    final h = await Harness.create(tester);
    await h.pump(tester, Scaffold(body: IncomingOfferTile(offer: offer)));
    expect(find.text('Ricezione 0/1'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
    await h.dispose(tester);
  });
}
