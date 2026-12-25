// The list of waiting requests (252.1): order, cap, replacement, expiry, races.
// testWidgets for its fake time: the host's clock and timers both follow `pump`.
import 'package:codecore/data/settings/jam_secret_store.dart';
import 'package:codecore/services/jam/jam_gate.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  JamHost newHost(WidgetTester t, {JamGate? gate}) {
    final h = JamHost(deviceId: 'host', deviceName: 'PC', now: t.binding.clock.now, gate: gate);
    addTearDown(h.dispose);
    return h;
  }

  JamAdmission remote(JamHost h, String id, {bool friend = false}) =>
      h.admitRequest(id: id, name: id, remote: true, friend: friend);

  JamAdmission lan(JamHost h, String id, [String ip = '192.168.1.5']) =>
      h.admitRequest(id: id, name: id, port: 4000, token: 'reqtoken-123', ip: ip);

  List<String> ids(JamHost h) => [for (final r in h.pending) r.fromId];

  testWidgets('friends first, then by arrival; answering one leaves the others', (t) async {
    final h = newHost(t);
    final a = lan(h, 'a').request!;
    final b = remote(h, 'b').request!;
    remote(h, 'f', friend: true);
    expect(ids(h), ['f', 'a', 'b']);
    expect(h.accept(a.id), isNotNull);
    h.decline(b.id);
    expect(ids(h), ['f']);
    expect(h.memberIds, ['a']);
    expect(h.accept(a.id), isNull, reason: 'accepted twice');
    expect(h.accept(b.id), isNull, reason: 'declined');
  });

  testWidgets('the 9th stranger waits, a proven friend is still listed, muted ones do not count', (t) async {
    final gate = JamGate(MemoryJamSecretStore(), now: t.binding.clock.now);
    await gate.ready;
    gate.block('m', 'M');
    final h = newHost(t, gate: gate);
    expect(remote(h, 'm').status, JamAdmitStatus.accepted);
    for (var i = 0; i < jamMaxPendingRequests; i++) {
      expect(remote(h, 's$i').status, JamAdmitStatus.accepted);
    }
    expect(remote(h, 'ninth').status, JamAdmitStatus.tooMany);
    expect(lan(h, 'ninth').status, JamAdmitStatus.tooMany);
    expect(remote(h, 's0').status, JamAdmitStatus.tooMany, reason: 'unproven remote: the first stays');
    expect(remote(h, 'f', friend: true).status, JamAdmitStatus.accepted);
    expect(ids(h).first, 'f');
    expect(ids(h), isNot(contains('m')));
  });

  testWidgets('an impostor cannot replace somebody else, nor spend a friend\'s budget', (t) async {
    final gate = JamGate(MemoryJamSecretStore(), now: t.binding.clock.now);
    await gate.ready;
    final h = newHost(t, gate: gate);
    final mine = lan(h, 'a').request!;
    expect(lan(h, 'a', '192.168.1.66').status, JamAdmitStatus.tooMany, reason: 'other address');
    expect(mine.status, JamRequestStatus.pending);
    expect(remote(h, 'a').status, JamAdmitStatus.tooMany, reason: 'other transport, budget spent too');
    expect(remote(h, 'f').status, JamAdmitStatus.accepted);
    final first = h.pending.last;
    expect(remote(h, 'f').status, JamAdmitStatus.tooMany);
    expect(first.status, JamRequestStatus.pending);
    final friend = remote(h, 'f', friend: true);
    expect(friend.status, JamAdmitStatus.accepted);
    expect(ids(h), ['f', 'a']);
    await t.pump(const Duration(seconds: 61));
    expect(lan(h, 'f').status, JamAdmitStatus.accepted, reason: 'the friend expired: a new LAN one is free');
    expect(ids(h).first, 'a');
  });

  testWidgets('each request expires on its own: remote 60 s, LAN 5 min, gone at twice that', (t) async {
    final h = newHost(t);
    var changes = 0;
    final sub = h.changes.listen((_) => changes++);
    addTearDown(sub.cancel);
    final r = remote(h, 'r').request!;
    final l = lan(h, 'l').request!;
    await t.pump(const Duration(seconds: 59));
    expect(r.status, JamRequestStatus.pending);
    final before = changes;
    await t.pump(const Duration(seconds: 1));
    expect(r.status, JamRequestStatus.expired);
    expect(changes, before + 1);
    expect(ids(h), ['l', 'r'], reason: 'expired ones last');
    expect(h.accept(r.id), isNull);
    // No expire() call, no Jam, no bridge: it leaves by itself at twice its ttl.
    await t.pump(const Duration(seconds: 59));
    expect(ids(h), ['l', 'r']);
    await t.pump(const Duration(seconds: 1));
    expect(ids(h), ['l']);
    expect(changes, before + 2);
    await t.pump(const Duration(minutes: 3));
    expect(l.status, JamRequestStatus.expired);
    await t.pump(const Duration(minutes: 5));
    expect(h.requests, isEmpty);
  });

  testWidgets('a remote sender whose request expired can ask again, one card only', (t) async {
    final h = newHost(t);
    remote(h, 'a');
    await t.pump(const Duration(seconds: 61));
    expect(remote(h, 'a').status, JamAdmitStatus.accepted);
    expect(ids(h), ['a']);
    h.dispose();
  });

  testWidgets('the name shown is one clean line of at most 60 characters', (t) async {
    final h = newHost(t);
    final r = h.admitRequest(id: 'a', name: 'An\n\n\u202Ena${'x' * 80}', remote: true).request!;
    expect(r.fromName, 'Anna${'x' * 56}');
    h.dispose();
  });

  testWidgets('a flood of new ids: expired leftovers are trimmed to the cap', (t) async {
    final h = newHost(t);
    int expired() => h.requests.values.where((r) => r.status == JamRequestStatus.expired).length;
    for (var i = 0; i < jamMaxPendingRequests; i++) {
      lan(h, 'l$i');
    }
    await t.pump(jamRequestTtl + const Duration(seconds: 1));
    for (var i = 0; i < jamMaxPendingRequests; i++) {
      remote(h, 'r$i');
    }
    await t.pump(jamRemoteRequestTtl);
    expect(expired(), 2 * jamMaxPendingRequests);
    remote(h, 'next');
    expect(expired(), jamMaxPendingRequests);
    h.dispose();
  });

  testWidgets('answered requests are not trimmed: they stay until twice their ttl', (t) async {
    final h = newHost(t);
    for (var i = 0; i < 20; i++) {
      h.decline(remote(h, 'x$i').request!.id);
    }
    expect(h.requests, hasLength(20));
    await t.pump(jamRemoteRequestTtl * 2 + const Duration(seconds: 1));
    h.expire();
    expect(h.requests, isEmpty);
  });

  testWidgets('two accepts with one place left: the second stays waiting', (t) async {
    final h = newHost(t);
    for (var i = 0; i < 3; i++) {
      h.addMember(id: 'm$i', name: 'M', remote: true);
    }
    final a = remote(h, 'a').request!;
    final b = remote(h, 'b').request!;
    expect(h.accept(a.id), isNotNull);
    expect(h.accept(b.id), isNull);
    expect(b.status, JamRequestStatus.pending);
    h.decline(b.id);
  });

  testWidgets('an ended Jam accepts nobody; dispose with waiting requests leaves no timer', (t) async {
    final h = newHost(t)..open();
    final a = remote(h, 'a').request!;
    h.endSession();
    expect(h.accept(a.id), isNull);
    lan(h, 'b');
    // testWidgets fails on a timer still pending after the body.
    h.dispose();
  });

  testWidgets('«always»: only a proven friend skips the question, and it survives a restart', (t) async {
    final data = <String, String>{};
    final first = JamGate(MemoryJamSecretStore(data), now: t.binding.clock.now);
    await first.ready;
    first.alwaysAccept('f', 'F');
    final gate = JamGate(MemoryJamSecretStore(data), now: t.binding.clock.now);
    await gate.ready;
    final asked = <String>[], auto = <String>[];
    final h = newHost(t, gate: gate)
      ..onRequest = ((r) => asked.add(r.fromId))
      ..onAutoAccept = (r) {
        auto.add(r.fromId);
      };
    remote(h, 'f');
    expect(asked, ['f']);
    expect(auto, isEmpty, reason: 'the id alone is a stranger');
    remote(h, 'f', friend: true);
    expect(auto, ['f']);
    h.dispose();
  });

  testWidgets('blocking or suspending takes the friend off «always»; a broken store is empty', (t) async {
    final data = <String, String>{};
    final gate = JamGate(MemoryJamSecretStore(data), now: t.binding.clock.now);
    await gate.ready;
    gate
      ..alwaysAccept('a', 'A')
      ..alwaysAccept('b', 'B')
      ..block('a', 'A')
      ..suspend('b', 'B', const Duration(minutes: 1));
    expect(gate.always, isEmpty);
    gate.alwaysAccept('a', 'A');
    expect(gate.always, isEmpty, reason: 'muted');
    data[jamAlwaysKey] = 'not json';
    final broken = JamGate(MemoryJamSecretStore(data), now: t.binding.clock.now);
    await broken.ready;
    expect(broken.isAlways('a'), isFalse);
  });

  testWidgets('a new request drops the same id\'s expired card, whatever its address', (t) async {
    final h = newHost(t);
    lan(h, 'a');
    await t.pump(jamRequestTtl);
    expect(h.pending.single.status, JamRequestStatus.expired);
    final again = lan(h, 'a', '192.168.1.7').request!;
    expect(h.pending, [again]);
    h.dispose();
  });

  testWidgets('a blank name gets a fallback; line separators go; own id is refused', (t) async {
    final h = JamHost(deviceId: 'host', deviceName: 'PC', guestName: 'Ospite', now: t.binding.clock.now);
    addTearDown(h.dispose);
    for (final (i, blank) in ['   ', '\u202E\u200B', '\u2028', '\u061C\u200D'].indexed) {
      expect(h.admitRequest(id: 'n$i', name: blank, remote: true).request!.fromName, 'Ospite', reason: '$i');
    }
    expect(h.admitRequest(id: 'z', name: 'Anna\u2028Bea\u061C', remote: true).request!.fromName, 'Anna Bea');
    expect(remote(h, 'host').status, JamAdmitStatus.bad);
    h.dispose();
  });

  testWidgets('a forwarded invitation changes the list', (t) async {
    final h = newHost(t);
    final r = remote(h, 'a').request!;
    var changes = 0;
    addTearDown(h.changes.listen((_) => changes++).cancel); // never awaited: it would hang on fake time
    await t.pump();
    changes = 0;
    r.status = JamRequestStatus.accepted; // what the guest's invite does
    h.forwarded(r);
    await t.pump();
    expect(changes, 1);
    expect(h.pending, isEmpty);
    await t.pump(jamRemoteRequestTtl);
    expect(changes, 1, reason: 'its timer is gone');
    h.dispose();
  });
}
