import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart' show lanClientProvider;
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
