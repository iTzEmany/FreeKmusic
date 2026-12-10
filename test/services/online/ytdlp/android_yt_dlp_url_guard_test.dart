import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/ytdlp/android_yt_dlp_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/temp_dir.dart';

const _ch = MethodChannel('codecore/ytdlp');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (call) async {
      calls.add(call.method);
      return '{}';
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null));
  });

  const bad = '--exec=x';
  final entries = <String, Future<Object?> Function(AndroidYtDlpService)>{
    'listPlaylist': (s) => s.listPlaylist(bad),
    'albumTracks': (s) => s.albumTracks(bad),
  };
  for (final e in entries.entries) {
    test('${e.key} rejects an option-like url before the channel', () async {
      await expectLater(e.value(AndroidYtDlpService()), throwsA(isA<YtException>()));
      expect(calls, isEmpty);
    });
  }

  test('an already cancelled token never starts the native download', () async {
    final tok = CancelToken()..cancel();
    const r = YtResult(id: 'abc', title: 't', channel: 'c', duration: Duration(seconds: 1));
    await AndroidYtDlpService().download(r, tempDir(), cancel: tok).toList();
    expect(calls, isNot(contains('download')));
  });
}
