import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/output_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('codecore/audio');

  void mock(Future<Object?> Function(MethodCall) h) =>
      messenger.setMockMethodCallHandler(channel, h);

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  });

  test('parses outputs and tolerates bad entries', () async {
    mock((_) async => {
          'permission': true,
          'outputs': [
            {'name': 'Cassa', 'address': 'AA', 'deviceClass': 1048},
            {'address': 'BB'},
            {'name': 'x'},
            'junk',
          ],
        });
    final s = await fetchBluetoothOutputs();
    expect(s.permission, isTrue);
    expect(s.outputs.map((o) => o.address), ['AA', 'BB']);
    expect(s.outputs[0].deviceClass, 1048);
    expect(s.outputs[1].name, 'BB');
    expect(s.outputs[1].deviceClass, isNull);
  });

  test('ok: absent means true, false is kept, channel error is a failed read', () async {
    mock((_) async => {'permission': true, 'outputs': []});
    expect((await fetchBluetoothOutputs()).ok, isTrue);
    mock((_) async => {'permission': true, 'outputs': [], 'ok': false});
    expect((await fetchBluetoothOutputs()).ok, isFalse);
    mock((_) async => throw PlatformException(code: 'x'));
    expect((await fetchBluetoothOutputs()).ok, isFalse);
  });

  test('permission false and channel error give the empty snapshot', () async {
    mock((_) async => {'permission': false, 'outputs': []});
    expect((await fetchBluetoothOutputs()).permission, isFalse);
    mock((_) async => throw PlatformException(code: 'x'));
    final s = await fetchBluetoothOutputs();
    expect(s.permission, isFalse);
    expect(s.outputs, isEmpty);
    expect(await bluetoothPermission(), isFalse);
  });

  test('bluetoothOutputActive asks the exact method; error gives false', () async {
    String? method;
    mock((c) async {
      method = c.method;
      return true;
    });
    expect(await bluetoothOutputActive(), isTrue);
    expect(method, 'bluetoothOutputActive');
    mock((_) async => throw PlatformException(code: 'x'));
    expect(await bluetoothOutputActive(), isFalse);
  });

  test('non-Android never calls the channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    var called = false;
    mock((_) async {
      called = true;
      return null;
    });
    expect((await fetchBluetoothOutputs()).outputs, isEmpty);
    expect(await requestBluetoothPermission(), isFalse);
    expect(called, isFalse);
  });

  test('events reach the streams and outputRoute still works', () async {
    mock((c) async => c.method == 'outputRoute' ? 'speaker' : null);
    final routes = <bool>[];
    watchOutputRoute(routes.add);
    var changed = 0, seen = 0;
    final a = bluetoothChanged.listen((_) => changed++);
    final b = bluetoothOutputSeen.listen((_) => seen++);
    Future<void> push(String m, Object? args) => messenger.handlePlatformMessage(
        'codecore/audio', channel.codec.encodeMethodCall(MethodCall(m, args)), (_) {});
    await push('bluetoothChanged', null);
    await push('bluetoothOutputSeen', null);
    await push('outputRoute', 'headphones');
    await Future<void>.delayed(Duration.zero);
    expect([changed, seen], [1, 1]);
    expect(routes.last, isTrue);
    await a.cancel();
    await b.cancel();
  });

  Future<void> push(String m, Object? args) => messenger.handlePlatformMessage(
      'codecore/audio', channel.codec.encodeMethodCall(MethodCall(m, args)), (_) {});

  test('bluetoothConnected reaches the stream; a bad payload is ignored', () async {
    mock((_) async => null);
    watchOutputRoute((_) {}); // installs the inbound handler (global per binding)
    final got = <BluetoothOutput>[];
    final sub = bluetoothConnected.listen(got.add);
    await push('bluetoothConnected', {'address': 'AA', 'name': 'Cassa'});
    await push('bluetoothConnected', null);
    await push('bluetoothConnected', 'junk');
    await push('bluetoothConnected', {'name': 'no address'});
    await Future<void>.delayed(Duration.zero);
    expect(got.map((o) => [o.address, o.name]), [
      ['AA', 'Cassa'],
    ]);
    await sub.cancel();
  });

  test('bonded devices use their own method; setters send their payload', () async {
    final seen = <String, Object?>{};
    mock((c) async {
      seen[c.method] = c.arguments;
      return c.method == 'bluetoothBonded'
          ? {'permission': true, 'outputs': [{'name': 'Auto', 'address': 'CC'}]}
          : null;
    });
    expect((await fetchBondedBluetooth()).outputs.single.address, 'CC');
    await setResumeDevices(['AA', 'BB']);
    await setResumeBlocked(true);
    expect(seen['setResumeDevices'], ['AA', 'BB']);
    expect(seen['setResumeBlocked'], true);
    mock((_) async => throw PlatformException(code: 'x'));
    expect((await fetchBondedBluetooth()).ok, isFalse);
    await setResumeDevices(['x']); // never throws
  });

  test('companion calls: associations keep only strings, address is sent', () async {
    final seen = <String, Object?>{};
    mock((c) async {
      seen[c.method] = c.arguments;
      return switch (c.method) {
        'companionAssociations' => ['AA', 3, null, 'BB'],
        'companionAssociate' || 'companionDisassociate' => true,
        _ => null,
      };
    });
    expect(await companionAssociations(), {'AA', 'BB'});
    expect(await companionAssociate('AA'), isTrue);
    expect(await companionDisassociate('BB'), isTrue);
    expect(seen['companionAssociate'], 'AA');
    expect(seen['companionDisassociate'], 'BB');
  });

  test('resume setters and companion calls never touch the channel off Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    var called = false;
    mock((_) async {
      called = true;
      return true;
    });
    await setResumeDevices(['AA']);
    await setResumeBlocked(true);
    expect(await companionAssociations(), isEmpty);
    expect(await companionAssociate('AA'), isFalse);
    expect((await fetchBondedBluetooth()).outputs, isEmpty);
    expect(called, isFalse);
  });
}
