import 'package:codecore/services/share/continue_leases.dart';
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

  test('a lease expires after 12 h', () {
    final a = leases.grant(paths: ['/a']);
    now = now.add(const Duration(hours: 11, minutes: 59));
    expect(leases.lookup(a.id, a.secret, 0).status, 200);
    now = now.add(const Duration(minutes: 2));
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.isEmpty, isTrue);
  });

  test('an expired lease is dropped by the count alone, and exactly 12 h is expired', () {
    leases.grant(paths: ['/a']);
    now = now.add(const Duration(hours: 12) - const Duration(milliseconds: 1));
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
    leases.revokeAll();
    expect(revoked, 3);
  });

  test('a new grant for the same peer replaces the old one', () {
    final a = leases.grant(paths: ['/a'], peerId: 'x');
    final b = leases.grant(paths: ['/b'], peerId: 'x');
    expect(leases.lookup(a.id, a.secret, 0).status, 403);
    expect(leases.lookup(b.id, b.secret, 0).path, '/b');
    expect(leases.active, 1);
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
}
