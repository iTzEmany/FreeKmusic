import 'dart:async';

import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/resume_on_connect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<BluetoothOutput> events;
  late int plays;
  var active = true, busy = false, ready = true;
  var chosen = {'AA'}, throwOnPlay = false;

  ResumeOnConnect make({Duration timeout = const Duration(milliseconds: 40)}) =>
      ResumeOnConnect(
        connected: events.stream,
        chosen: () => chosen,
        bluetoothActive: () async => active,
        busy: () => busy,
        queueReady: () => ready,
        play: () async {
          if (throwOnPlay) throw StateError('no audio focus');
          plays++;
        },
        timeout: timeout,
        launchTimeout: const Duration(milliseconds: 60),
        poll: const Duration(milliseconds: 5),
      );

  Future<void> connect(String a) async {
    events.add(BluetoothOutput(name: 'x', address: a));
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  setUp(() {
    events = StreamController.broadcast();
    plays = 0;
    active = true;
    busy = false;
    ready = true;
    throwOnPlay = false;
    chosen = {'AA'};
  });

  test('a chosen device connecting plays the restored queue (R-340)', () async {
    final r = make();
    await connect('AA');
    expect(plays, 1);
    r.dispose();
  });

  test('an address not chosen does nothing', () async {
    final r = make();
    await connect('ZZ');
    expect(plays, 0);
    r.dispose();
  });

  test('already playing or Jam on: no play (R-342)', () async {
    final r = make();
    busy = true;
    await connect('AA');
    expect(plays, 0);
    r.dispose();
  });

  test('an empty queue never restored: no play, bounded wait', () async {
    final r = make();
    ready = false;
    await connect('AA');
    expect(plays, 0);
    r.dispose();
  });

  test('the queue is restored after the event: plays', () async {
    final r = make();
    ready = false;
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    ready = true;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 1);
    r.dispose();
  });

  test('the user starts playing during the wait: no play', () async {
    active = false;
    final r = make(timeout: const Duration(milliseconds: 200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    busy = true;
    active = true;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 0);
    r.dispose();
  });

  test('the device is un-chosen during the wait: no play', () async {
    active = false;
    final r = make(timeout: const Duration(milliseconds: 200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    chosen = {};
    active = true;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 0);
    r.dispose();
  });

  test('a storm of events plays once (guard and cooldown)', () async {
    final r = make();
    for (var i = 0; i < 5; i++) {
      events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    }
    await Future<void>.delayed(const Duration(milliseconds: 40));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 1);
    r.dispose();
  });

  test('a tap and a connection together play once', () async {
    final r = make();
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await r.resumeNow();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 1);
    r.dispose();
  });

  test('play throwing is logged and the next event plays', () async {
    final r = make();
    throwOnPlay = true;
    await connect('AA');
    expect(plays, 0);
    throwOnPlay = false;
    await connect('AA');
    expect(plays, 1);
    r.dispose();
  });

  test('dispose during the wait: neither path plays', () async {
    active = false;
    ready = false;
    final r = make(timeout: const Duration(milliseconds: 200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    final f = r.resumeNow();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    r.dispose();
    active = true;
    ready = true;
    await f;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(plays, 0);
  });

  test(
    'the output never becomes Bluetooth within the timeout: no play',
    () async {
      active = false;
      final r = make();
      await connect('AA');
      expect(plays, 0);
      r.dispose();
    },
  );

  test('the output becomes Bluetooth after a while: plays', () async {
    active = false;
    final r = make(timeout: const Duration(milliseconds: 200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    active = true;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(plays, 1);
    r.dispose();
  });

  test('the notification tap plays once the queue is back (R-341)', () async {
    ready = false;
    final r = make();
    final f = r.resumeNow();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    ready = true;
    await f;
    expect(plays, 1);
    r.dispose();
  });

  test(
    'the tap with something playing: no play, even if it stops later',
    () async {
      busy = true;
      final r = make();
      final f = r.resumeNow();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      busy = false;
      await f;
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(plays, 0);
      r.dispose();
    },
  );
}
