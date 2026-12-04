import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart' show lanClientProvider;
import 'package:codecore/services/online/youtube_service.dart'
    show DownloadProgress;
import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/ui/screens/share/receive_tab.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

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
      final dir = Directory.systemTemp.createTempSync('recvtab');
      addTearDown(() => dir.deleteSync(recursive: true));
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
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Trasferimento non riuscito'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Connetti'))
            .onPressed,
        isNotNull,
      );
      await h.dispose(tester);
    },
  );
}
