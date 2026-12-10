import 'dart:async';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/ytdlp/android_yt_dlp_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/temp_dir.dart';

const _ch = MethodChannel('codecore/ytdlp');
const _video = YtResult(id: 'abc', title: 't', channel: 'c', duration: Duration(seconds: 1));

/// Fake native side: `download` waits for [finish]; every call is recorded in [calls].
class _Native {
  final calls = <String>[];
  final finish = Completer<String?>();
  final started = Completer<void>();

  _Native() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (call) {
      calls.add(call.method);
      if (call.method == 'download') {
        started.complete();
        return finish.future;
      }
      if (call.method == 'cancel') {
        // The real job ends with an error once cancelled.
        if (!finish.isCompleted) finish.completeError(PlatformException(code: 'YTDLP', message: 'cancelled'));
      }
      return Future.value();
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null));
  }

  /// Sends a `progress` call the way the platform does; throws if the Dart handler failed.
  Future<void> progress(int percent) async {
    final reply = Completer<ByteData?>();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      _ch.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('progress', {'processId': 'dl-0', 'percent': percent, 'line': ''}),
      ),
      reply.complete,
    );
    const StandardMethodCodec().decodeEnvelope((await reply.future)!);
  }
}

Stream<DownloadProgress> _download(AndroidYtDlpService s) {
  return s.download(_video, tempDir());
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a progress call after the job ended is ignored, not an error', () async {
    final n = _Native();
    final got = <DownloadProgress>[];
    final sub = _download(AndroidYtDlpService()).listen(got.add);
    await n.started.future;
    await n.progress(10);
    await _settle();
    sub.pause(); // the consumer is slow: its cleanup has not run when the job ends
    n.finish.complete('/tmp/x.m4a');
    await _settle();
    await n.progress(20); // throws when the closed controller is written to
    sub.resume();
    await _settle();
    await sub.cancel();
  });

  test('a consumer that stops listening cancels the native job', () async {
    final n = _Native();
    final sub = _download(AndroidYtDlpService()).listen((_) {});
    await n.started.future;
    await n.progress(10);
    await _settle();
    await sub.cancel();
    await _settle();
    expect(n.calls, contains('cancel'));
  });

  test('no progress for the stall timeout fails the download and cancels the job', () async {
    final n = _Native();
    final s = AndroidYtDlpService(stallTimeout: const Duration(milliseconds: 50));
    await expectLater(
      _download(s),
      emitsError(isA<YtException>().having((e) => e.kind, 'kind', YtErrorKind.network)),
    );
    expect(n.calls, contains('cancel'));
  });
}
