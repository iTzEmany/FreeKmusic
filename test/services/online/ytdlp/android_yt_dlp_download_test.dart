import 'dart:async';
import 'dart:io';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/ytdlp/android_yt_dlp_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/temp_dir.dart';
import '../../../support/wait_until.dart';

const _ch = MethodChannel('codecore/ytdlp');
const _video = YtResult(id: 'abc', title: 't', channel: 'c', duration: Duration(seconds: 1));

/// Fake native side: `download` waits for [finish]; every call is recorded in [calls].
class _Native {
  final calls = <String>[];
  final args = <Map>[];
  final finish = Completer<String?>();
  final started = Completer<void>();

  _Native() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (call) {
      calls.add(call.method);
      args.add(call.arguments is Map ? call.arguments as Map : {});
      if (call.method == 'download') {
        started.complete();
        return finish.future;
      }
      // The real cancel of an unknown id is a no-op: only a job that started ends.
      if (call.method == 'cancel' && calls.contains('download')) {
        // The real job ends with an error once cancelled.
        if (!finish.isCompleted) finish.completeError(PlatformException(code: 'YTDLP', message: 'cancelled'));
      }
      return Future.value();
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null));
  }

  /// Sends a `progress` call the way the platform does; throws if the Dart handler failed.
  Future<void> progress(int percent, {String line = ''}) async {
    final reply = Completer<ByteData?>();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      _ch.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('progress', {'processId': 'dl-0', 'percent': percent, 'line': line}),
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
    expect(n.calls.where((c) => c == 'cancel'), hasLength(1));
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

  test('any native line keeps the stall timer alive, then silence stalls', () async {
    final n = _Native();
    final s = AndroidYtDlpService(stallTimeout: const Duration(milliseconds: 150));
    final errs = <Object>[];
    final sub = _download(s).listen((_) {}, onError: errs.add);
    await n.started.future;
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 80)); // fixed wait: events spaced under the stall timeout
      await n.progress(-1, line: '[ffmpeg] converting'); // silent phase: lines without a percent
    }
    expect(errs, isEmpty);
    await waitUntil(() => errs.isNotEmpty);
    expect(errs.single, isA<YtException>().having((e) => e.kind, 'kind', YtErrorKind.network));
    await sub.cancel();
  });

  test('cancel before the native start never starts the job', () async {
    final n = _Native();
    final sub = AndroidYtDlpService().download(_video, tempDir()).listen((_) {});
    await sub.cancel();
    await _settle();
    expect(n.calls, isNot(contains('download')));
  });

  test('consumer cancel then token cancel sends the native cancel once', () async {
    final n = _Native();
    final tok = CancelToken();
    final sub = AndroidYtDlpService().download(_video, tempDir(), cancel: tok).listen((_) {});
    await n.started.future;
    await sub.cancel();
    tok.cancel();
    await _settle();
    expect(n.calls.where((c) => c == 'cancel'), hasLength(1));
  });

  test('a stalled download leaves no partial file', () async {
    final n = _Native();
    final dir = tempDir();
    final s = AndroidYtDlpService(stallTimeout: const Duration(milliseconds: 50));
    final errs = <Object>[];
    s.download(_video, dir).listen((_) {}, onError: errs.add);
    await n.started.future;
    final stem = (n.args[n.calls.indexOf('download')]['stem']) as String;
    File('$stem.m4a').writeAsStringSync('half');
    await waitUntil(() => !File('$stem.m4a').existsSync()); // stall, native cancel, job ends, cleanup
  });

  test('a url that looks like an option never reaches the native side', () async {
    final n = _Native();
    const evil = YtResult(id: 'abc', title: 't', channel: 'c', duration: null, webpageUrl: '--exec=touch /tmp/pwned');
    await expectLater(_download2(evil), emitsError(isA<YtException>()));
    expect(n.calls, isNot(contains('download')));
  });
}

Stream<DownloadProgress> _download2(YtResult r) => AndroidYtDlpService().download(r, tempDir());
