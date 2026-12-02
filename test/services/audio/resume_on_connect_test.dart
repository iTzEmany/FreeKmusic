import 'dart:async';

import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/resume_on_connect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<BluetoothOutput> events;
  late int plays;
  var active = true, may = true;
  var chosen = {'AA'};

  ResumeOnConnect make({Duration timeout = const Duration(milliseconds: 40)}) =>
      ResumeOnConnect(
        connected: events.stream,
        chosen: () => chosen,
        bluetoothActive: () async => active,
        mayPlay: () => may,
        play: () async => plays++,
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
    may = true;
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

  test('already playing, Jam on or empty queue: no play (R-342)', () async {
    final r = make();
    may = false;
    await connect('AA');
    expect(plays, 0);
    r.dispose();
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
    may = false;
    final r = make();
    final f = r.resumeNow();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    may = true;
    await f;
    expect(plays, 1);
    r.dispose();
  });

  test(
    'the notification tap with something already playing: no play',
    () async {
      may = false;
      final r = make();
      await r.resumeNow();
      expect(plays, 0);
      r.dispose();
    },
  );
}
