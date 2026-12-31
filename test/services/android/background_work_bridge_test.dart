import 'package:codecore/core/platform.dart';
import 'package:codecore/services/android/background_work_bridge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('codecore/background');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  Object? Function(MethodCall) answer = (_) => null;

  setUp(() {
    debugIsAndroidOverride = true;
    calls.clear();
    answer = (_) => null;
    messenger.setMockMethodCallHandler(_channel, (c) async {
      calls.add(c);
      return answer(c);
    });
  });

  tearDown(() {
    debugIsAndroidOverride = null;
    messenger.setMockMethodCallHandler(_channel, null);
  });

  Future<void> native(String method) => messenger.handlePlatformMessage(
      _channel.name, _channel.codec.encodeMethodCall(MethodCall(method)), (_) {});

  test('calls carry their arguments and the answers come back', () async {
    final bridge = BackgroundWorkBridge();
    addTearDown(bridge.dispose);
    answer = (c) => c.method == 'start' || c.method == 'jobPending' ? true : null;

    expect(await bridge.start('t', title: 'T', pauseLabel: 'P'), isTrue);
    await bridge.update('u', 1, 2);
    await bridge.stop();
    await bridge.notice('n', 3, 4, title: 't', pauseLabel: 'p');
    await bridge.scheduleChargeJob();
    await bridge.cancelChargeJob();
    expect(await bridge.jobPending(), isTrue);
    await bridge.jobDone(more: true);

    expect(calls.map((c) => c.method),
        ['start', 'update', 'stop', 'notice', 'scheduleChargeJob', 'cancelChargeJob', 'jobPending', 'jobDone']);
    expect(calls[0].arguments, {'text': 't', 'title': 'T', 'pause': 'P'});
    expect(calls[1].arguments, {'text': 'u', 'done': 1, 'total': 2, 'awake': true});
    expect(calls.last.arguments, {'more': true});
  });

  test('a refused or failing start is «not started»', () async {
    final bridge = BackgroundWorkBridge();
    addTearDown(bridge.dispose);
    answer = (_) => false;
    expect(await bridge.start('t'), isFalse);
    answer = (_) => throw PlatformException(code: 'x');
    expect(await bridge.start('t'), isFalse);
  });

  test('native events reach the stream', () async {
    final bridge = BackgroundWorkBridge();
    addTearDown(bridge.dispose);
    final seen = <BackgroundWorkEvent>[];
    final sub = bridge.events.listen(seen.add);
    addTearDown(sub.cancel);

    for (final e in BackgroundWorkEvent.values) {
      await native(e.name);
    }
    await native('unknown');
    await pumpEventQueue();

    expect(seen, BackgroundWorkEvent.values);
  });

  test('battery events are read', () async {
    const battery = EventChannel('codecore/battery');
    messenger.setMockStreamHandler(battery, MockStreamHandler.inline(
        onListen: (_, sink) => sink.success({'level': 49, 'charging': false})));
    addTearDown(() => messenger.setMockStreamHandler(battery, null));
    final bridge = BackgroundWorkBridge();
    addTearDown(bridge.dispose);
    expect(await bridge.battery.first, (level: 49, charging: false));
  });

  test('off Android nothing is called', () async {
    debugIsAndroidOverride = false;
    final bridge = BackgroundWorkBridge();
    addTearDown(bridge.dispose);
    expect(await bridge.start('t'), isFalse);
    await bridge.stop();
    expect(await bridge.jobPending(), isFalse);
    expect(await bridge.battery.isEmpty, isTrue);
    expect(calls, isEmpty);
  });
}
