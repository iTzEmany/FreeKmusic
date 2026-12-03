import 'package:codecore/services/share/move_keepalive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('codecore/share');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return null;
    });
  });

  test('start then stop reach the channel once each, doubles are no-ops', () async {
    final k = MoveKeepAlive(isAndroid: true);
    await k.start(title: 'T', text: 'X', disable: 'Off');
    await k.start();
    await k.stop();
    await k.stop();
    expect(calls.map((c) => c.method), ['startMove', 'stopMove']);
    expect((calls[0].arguments as Map)['text'], 'X');
    expect(k.active, false);
  });

  test('stop without start sends nothing; can start again after stop', () async {
    final k = MoveKeepAlive(isAndroid: true);
    await k.stop();
    expect(calls, isEmpty);
    await k.start();
    await k.stop();
    await k.start();
    expect(calls.map((c) => c.method), ['startMove', 'stopMove', 'startMove']);
  });

  test('no-op off Android', () async {
    final k = MoveKeepAlive(isAndroid: false);
    await k.start();
    await k.stop();
    expect(calls, isEmpty);
  });
}
