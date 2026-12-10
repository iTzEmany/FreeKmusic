import 'package:codecore/services/share/continue_leases.dart';
import 'package:codecore/services/share/continue_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late ContinueLeases leases;
  setUp(() {
    now = DateTime.utc(2026, 12, 1);
    leases = ContinueLeases(now: () => now);
  });

  test('grant then lookup gives the path of track n; the secret is random', () {
    final a = leases.grant(paths: ['/a', null], peerId: 'x');
    final b = leases.grant(paths: ['/b'], peerId: 'y');
    expect(a.secret, isNot(b.secret));
    expect(leases.lookup(a.id, a.secret, 0).path, '/a');
    expect(leases.active, 2);
    expect(leases.isEmpty, isFalse);
  });

  test('wrong, empty or missing secret and unknown lease are denied; bad n is not found', () {
    final a = leases.grant(paths: ['/a', null]);
    expect(leases.lookup(a.id, 'x' * a.secret.length, 0).status, 403);
    expect(leases.lookup(a.id, '', 0).status, 403);
    expect(leases.lookup(a.id, null, 0).status, 403);
    expect(leases.lookup('zz', a.secret, 0).status, 403);
    expect(leases.lookup(a.id, a.secret, 1).status, 404);
    expect(leases.lookup(a.id, a.secret, 2).status, 404);
    expect(leases.lookup(a.id, a.secret, -1).status, 404);
  });

  test('a lease expires after its ttl', () {
    final a = leases.grant(paths: ['/a']);
    now = now.add(kContinueLeaseTtl - const Duration(minutes: 1));
    expect(leases.active, 1);
    now = now.add(const Duration(minutes: 2));
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.isEmpty, isTrue);
  });

  test('an expired lease is dropped by the count alone, and exactly the ttl is expired', () {
    leases.grant(paths: ['/a']);
    now = now.add(kContinueLeaseTtl - const Duration(milliseconds: 1));
    expect(leases.active, 1);
    now = now.add(const Duration(milliseconds: 1));
    expect(leases.isEmpty, isTrue); // no lookup needed
    expect(leases.active, 0);
  });

  test('peerOf, onGranted and onRevoked', () {
    var granted = 0, revoked = 0;
    leases.onGranted = () => granted++;
    leases.onRevoked = () => revoked++;
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    expect((leases.peerOf(a.id), leases.peerOf('nope'), granted), ('x', null, 1));
    leases.revoke(a.id);
    leases.revokePeer('x');
    leases.revokeAll(); // nothing left: no second and third notice (F-1311)
    expect(revoked, 1);
  });

  test('a new grant for the same peer replaces the old one', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    final b = leases.grant(paths: ['/b'], peerId: 'x');
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.lookup(b.id, b.secret, 0).path, '/b');
    expect(leases.active, 1);
  });

  test('a second grant for the same peer and paths reuses the live lease; the first URL stays valid', () {
    final a = leases.grant(paths: ['/a', null], peerId: 'x');
    now = now.add(const Duration(minutes: 25));
    final b = leases.grant(paths: ['/a', null], peerId: 'x');
    expect((b.id, b.secret), (a.id, a.secret));
    now = now.add(const Duration(minutes: 10)); // past the first expiry, the reuse restarted it
    expect(leases.lookup(a.id, a.secret, 0).status, 200);
    expect(leases.active, 1);
  });

  test('an expired lease or a shorter path list with the same prefix is not reused', () {
    final a = leases.grant(paths: ['/a', '/b'], peerId: 'x');
    expect(leases.grant(paths: ['/a'], peerId: 'x').id, isNot(a.id));
    final b = leases.grant(paths: ['/a'], peerId: 'x');
    now = now.add(const Duration(hours: 1));
    expect(leases.grant(paths: ['/a'], peerId: 'x').id, isNot(b.id));
  });

  test('reuse restarts the first-fetch window (a second tap must not lose the lease to revokeStale 1 s later)', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    now = now.add(const Duration(minutes: 1, seconds: 59));
    expect(leases.grant(paths: ['/a'], peerId: 'x').id, a.id);
    now = now.add(const Duration(seconds: 2));
    expect(leases.hasPending, isTrue);
    leases.revokeStale();
    expect(leases.lookup(a.id, a.secret, 0).status, 200);
    now = now.add(kContinueFirstFetch);
    leases.revokeStale(); // nobody ever fetched: gone
    expect(leases.active, 0);
  });

  test('a granted lease nobody fetched from holds the hub only for the first-fetch window', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    expect(leases.hasPending, isTrue);
    now = now.add(kContinueFirstFetch + const Duration(seconds: 1));
    expect(leases.hasPending, isFalse); // bounded: it cannot pin the hub for the whole ttl
    expect(leases.lookup(a.id, a.secret, 0).status, 200); // the lease itself is still good
    final b = leases.grant(paths: ['/b'], peerId: 'y');
    leases.served(b.id);
    expect(leases.hasPending, isFalse);
  });

  test('revoke, revokePeer and revokeAll', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    final b = leases.grant(paths: ['/b'], peerId: 'y');
    final c = leases.grant(paths: ['/c'], peerId: 'z');
    leases.revoke(a.id);
    leases.revokePeer('y');
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.lookup(b.id, b.secret, 0).status, 403);
    expect(leases.lookup(c.id, c.secret, 0).status, 200);
    leases.revokeAll();
    expect(leases.isEmpty, isTrue);
  });

  test('served counts and notifies', () {
    final seen = <String>[];
    leases.onServed = seen.add;
    leases.served('l');
    leases.served('l');
    expect(leases.servedCount, 2);
    expect(seen, ['l', 'l']);
  });

  test('F-1311 revoke, revokePeer and revokeAll notify only when they removed something', () {
    var revoked = 0;
    leases.onRevoked = () => revoked++;
    leases.revokeAll();
    leases.revoke('nope');
    leases.revokePeer('nobody');
    expect(revoked, 0);
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    leases.grant(paths: ['/b'], peerId: 'y');
    leases.revoke(a.id);
    leases.revokePeer('y');
    expect(revoked, 2);
    leases.grant(paths: ['/c'], peerId: 'z');
    leases.revokeAll();
    expect(revoked, 3);
  });

  test('F-1310 leases without a peer are reused for the same paths and replaced for others', () {
    final a = leases.grant(paths: ['/a']);
    final again = leases.grant(paths: ['/a']);
    expect(again.id, a.id);
    final other = leases.grant(paths: ['/b']);
    expect(leases.active, 1);
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.lookup(other.id, other.secret, 0).status, 200);
  });

  test('F-1309 the lease is short and each file served pushes it on: a lost release leaves it minutes, not 12 h', () {
    final a = leases.grant(paths: ['/a']);
    now = now.add(kContinueLeaseTtl - const Duration(minutes: 1));
    leases.served(a.id); // still being fetched from: alive for another ttl
    now = now.add(kContinueLeaseTtl - const Duration(minutes: 1));
    expect(leases.active, 1);
    now = now.add(const Duration(minutes: 2)); // nothing served for a whole ttl: gone
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
  });

  test('F-1309 every successful lookup pushes the lease on: a long track or a long pause is not a 403', () {
    final a = leases.grant(paths: ['/a']);
    for (var i = 0; i < 4; i++) {
      now = now.add(kContinueLeaseTtl - const Duration(minutes: 1)); // each seek / next file within the ttl
      expect(leases.lookup(a.id, a.secret, 0).status, 200);
    }
    now = now.add(kContinueLeaseTtl);
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
  });

  test('served on an expired lease does not revive it', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    now = now.add(kContinueLeaseTtl + const Duration(seconds: 1));
    leases.served(a.id);
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
  });
}
