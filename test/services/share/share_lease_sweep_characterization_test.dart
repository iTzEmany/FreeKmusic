import 'package:codecore/services/share/lease_sweep.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// 206.1: LeaseSweep on its own (the hub-level behavior is pinned in test/providers).
void main() {
  late List<String> log;
  late bool mounted;
  late LeaseSweep sweep;

  void make() {
    log = [];
    mounted = true;
    sweep = LeaseSweep(
      mounted: () => mounted,
      nameOf: (fp) => 'name:$fp',
      noticeChanged: () => log.add('notice:${sweep.sharingWith}'),
      idle: () => log.add('idle'),
    );
  }

  test('a grant starts one periodic look; a second grant adds none', () {
    fakeAsync((fa) {
      make();
      expect(fa.periodicTimerCount, 0);
      sweep.leases.grant(paths: ['/a'], peerId: 'fp');
      sweep.leases.grant(paths: ['/b'], peerId: 'fp');
      expect(fa.periodicTimerCount, 1);
    });
  });

  test('the first served lease names the peer once; the notice goes with the last revoke, then idle', () {
    fakeAsync((fa) {
      make();
      final id = sweep.leases.grant(paths: ['/a'], peerId: 'fp').id;
      sweep.leases.served(id);
      sweep.leases.served(id);
      expect(log, ['notice:name:fp']);
      sweep.leases.revokeAll();
      expect(log, ['notice:name:fp', 'notice:null', 'idle']);
      expect(fa.periodicTimerCount, 0);
    });
  });

  test('reset revokes silently: no notice, no idle, timer off', () {
    fakeAsync((fa) {
      make();
      sweep.leases.served(sweep.leases.grant(paths: ['/a'], peerId: 'fp').id);
      log.clear();
      sweep.reset();
      expect(log, isEmpty);
      expect(sweep.sharingWith, isNull);
      expect(sweep.leases.isEmpty, isTrue);
      expect(fa.periodicTimerCount, 0);
    });
  });

  test('once the owner is gone no callback does anything', () {
    fakeAsync((fa) {
      make();
      mounted = false;
      sweep.leases.served(sweep.leases.grant(paths: ['/a'], peerId: 'fp').id);
      expect(fa.periodicTimerCount, 0);
      expect(sweep.sharingWith, isNull);
      expect(log, isEmpty);
    });
  });

  test('after reset the sweep still reacts to a later revoke', () {
    fakeAsync((fa) {
      make();
      sweep.leases.grant(paths: ['/a'], peerId: 'p');
      sweep.reset();
      log.clear();
      sweep.leases.revoke(sweep.leases.grant(paths: ['/b'], peerId: 'p').id);
      expect(log, ['idle']);
    });
  });

  test('revoking one of two leases is not idle and keeps the timer', () {
    fakeAsync((fa) {
      make();
      final a = sweep.leases.grant(paths: ['/a'], peerId: 'p').id;
      sweep.leases.grant(paths: ['/b'], peerId: 'q');
      sweep.leases.revoke(a);
      expect(log, isEmpty);
      expect(fa.periodicTimerCount, 1);
    });
  });

  test('the last revoke with nobody served sends no notice, only idle', () {
    fakeAsync((fa) {
      make();
      sweep.leases.revoke(sweep.leases.grant(paths: ['/a'], peerId: 'p').id);
      expect(log, ['idle']);
    });
  });
}
