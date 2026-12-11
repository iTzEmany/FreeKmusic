import 'dart:async';

import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/resume_on_connect.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

Duration ms(int n) => Duration(milliseconds: n);

void main() {
  late StreamController<BluetoothOutput> events;
  late int plays;
  var active = true, busy = false, ready = true;
  var chosen = {'AA'}, throwOnPlay = false;
  final start = DateTime(2026, 12, 11);

  // Fake time: the service's own clock follows the fake elapsed time, so no real wait happens.
  ResumeOnConnect make(FakeAsync async, {Duration timeout = const Duration(milliseconds: 40)}) {
    final clock = async.getClock(start);
    return ResumeOnConnect(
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
      now: clock.now,
    );
  }

  void connect(FakeAsync async, String a) {
    events.add(BluetoothOutput(name: 'x', address: a));
    async.elapse(ms(80));
  }

  void scenario(String name, void Function(FakeAsync async) body) => test(name, () {
        fakeAsync((async) {
          events = StreamController.broadcast();
          plays = 0;
          active = true;
          busy = false;
          ready = true;
          throwOnPlay = false;
          chosen = {'AA'};
          body(async);
        });
      });

  scenario('a chosen device connecting plays the restored queue (R-340)', (async) {
    final r = make(async);
    connect(async, 'AA');
    expect(plays, 1);
    r.dispose();
  });

  scenario('an address not chosen does nothing', (async) {
    final r = make(async);
    connect(async, 'ZZ');
    expect(plays, 0);
    r.dispose();
  });

  scenario('already playing or Jam on: no play (R-342)', (async) {
    final r = make(async);
    busy = true;
    connect(async, 'AA');
    expect(plays, 0);
    r.dispose();
  });

  scenario('an empty queue never restored: no play, bounded wait', (async) {
    final r = make(async);
    ready = false;
    connect(async, 'AA');
    expect(plays, 0);
    r.dispose();
  });

  scenario('the queue is restored after the event: plays', (async) {
    final r = make(async);
    ready = false;
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    async.elapse(ms(20));
    ready = true;
    async.elapse(ms(40));
    expect(plays, 1);
    r.dispose();
  });

  scenario('the user starts playing during the wait: no play', (async) {
    active = false;
    final r = make(async, timeout: ms(200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    async.elapse(ms(20));
    busy = true;
    active = true;
    async.elapse(ms(40));
    expect(plays, 0);
    r.dispose();
  });

  scenario('the device is un-chosen during the wait: no play', (async) {
    active = false;
    final r = make(async, timeout: ms(200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    async.elapse(ms(20));
    chosen = {};
    active = true;
    async.elapse(ms(40));
    expect(plays, 0);
    r.dispose();
  });

  scenario('a storm of events plays once (guard and cooldown)', (async) {
    final r = make(async);
    for (var i = 0; i < 5; i++) {
      events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    }
    async.elapse(ms(40));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    async.elapse(ms(40));
    expect(plays, 1);
    r.dispose();
  });

  scenario('a tap and a connection together play once', (async) {
    final r = make(async);
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    r.resumeNow();
    async.elapse(ms(40));
    expect(plays, 1);
    r.dispose();
  });

  scenario('play throwing is logged and the next event plays', (async) {
    final r = make(async);
    throwOnPlay = true;
    connect(async, 'AA');
    expect(plays, 0);
    throwOnPlay = false;
    connect(async, 'AA');
    expect(plays, 1);
    r.dispose();
  });

  scenario('dispose during the wait: neither path plays', (async) {
    active = false;
    ready = false;
    final r = make(async, timeout: ms(200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    final f = r.resumeNow();
    async.elapse(ms(20));
    r.dispose();
    active = true;
    ready = true;
    var done = false;
    f.then((_) => done = true);
    async.elapse(ms(40));
    expect(done, isTrue);
    expect(plays, 0);
  });

  scenario('the output never becomes Bluetooth within the timeout: no play', (async) {
    active = false;
    final r = make(async);
    connect(async, 'AA');
    expect(plays, 0);
    r.dispose();
  });

  scenario('the output becomes Bluetooth after a while: plays', (async) {
    active = false;
    final r = make(async, timeout: ms(200));
    events.add(const BluetoothOutput(name: 'x', address: 'AA'));
    async.elapse(ms(20));
    active = true;
    async.elapse(ms(60));
    expect(plays, 1);
    r.dispose();
  });

  scenario('the notification tap plays once the queue is back (R-341)', (async) {
    ready = false;
    final r = make(async);
    final f = r.resumeNow();
    async.elapse(ms(20));
    ready = true;
    var done = false;
    f.then((_) => done = true);
    async.elapse(ms(10));
    expect(done, isTrue);
    expect(plays, 1);
    r.dispose();
  });

  scenario('the tap with something playing: no play, even if it stops later', (async) {
    busy = true;
    final r = make(async);
    final f = r.resumeNow();
    async.elapse(ms(20));
    busy = false;
    var done = false;
    f.then((_) => done = true);
    async.elapse(ms(40));
    expect(done, isTrue);
    expect(plays, 0);
    r.dispose();
  });
}
