import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/platform.dart';
import 'package:codecore/services/android/android_channels.dart';
import 'package:codecore/services/files/media_publisher.dart';
import 'package:codecore/services/share/move_keepalive.dart';
import 'package:codecore/services/share/share_notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void answer(String name, Future<Object?> Function(MethodCall) h) => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(MethodChannel(name), h);

  tearDown(() {
    debugAndroidSdk = null;
    debugIsAndroidOverride = null;
    for (final n in ['codecore/audio', 'codecore/share', 'codecore/publish']) {
      answer(n, (_) async => null);
    }
  });

  test('a PlatformException becomes AndroidChannelException with the Kotlin code', () async {
    answer('codecore/audio', (_) async => throw PlatformException(code: 'bad_args', message: 'offerId'));
    await expectLater(
      invokeAndroid<void>(const MethodChannel('codecore/audio'), 'x'),
      throwsA(isA<AndroidChannelException>().having((e) => e.code, 'code', 'bad_args')),
    );
  });

  test('publish on the publish channel throws the same type', () async {
    debugAndroidSdk = 33;
    debugIsAndroidOverride = true;
    answer('codecore/publish', (_) async => throw PlatformException(code: 'io'));
    await expectLater(
      MediaPublisher(channel: const MethodChannel('codecore/publish')).publish('/x/a.m4a'),
      throwsA(isA<AndroidChannelException>()),
    );
  });

  test('move keep-alive on the share channel swallows the typed error (logged)', () async {
    answer('codecore/share', (_) async => throw PlatformException(code: 'bad_args'));
    final k = MoveKeepAlive(isAndroid: true);
    await k.start();
    expect(k.active, isTrue);
  });

  test('AndroidShareNotifier.isForeground treats the typed channel error as «not in the foreground»', () async {
    answer('codecore/share', (_) async => throw PlatformException(code: 'bad_args'));
    debugIsAndroidOverride = true;
    expect(await AndroidShareNotifier().isForeground(), isTrue);
  });
}
