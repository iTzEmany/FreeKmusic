import 'package:codecore/data/settings/jam_secret_store.dart';
import 'package:codecore/providers/jam_gate_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/jam_request_list.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Hub extends ShareHubNotifier {
  _Hub(this._host);
  final JamHost _host;
  @override
  ShareHubState build() => const ShareHubState();
  @override
  JamHost? get jamHost => _host;
}

class _Jam extends JamController {
  _Jam(this._host);
  final JamHost _host;
  @override
  JamUiState build() => const JamUiState();
  @override
  Future<void> acceptRequest(JamRequest req) async => _host.accept(req.id);
  @override
  void decline(JamRequest req) => _host.decline(req.id);
}

void main() {
  testWidgets('the count follows arrival, answers and expiry; suspend and block decline', (t) async {
    final host = JamHost(deviceId: 'host', deviceName: 'PC', now: t.binding.clock.now);
    addTearDown(host.dispose);
    final c = ProviderContainer(overrides: [
      shareHubProvider.overrideWith(() => _Hub(host)),
      jamProvider.overrideWith(() => _Jam(host)),
      jamSecretStoreProvider.overrideWithValue(MemoryJamSecretStore()),
    ]);
    addTearDown(c.dispose);
    final sub = c.listen(jamRequestListProvider, (_, _) {});
    addTearDown(sub.close);
    JamRequestList list() => c.read(jamRequestListProvider);
    final actions = c.read(jamRequestListProvider.notifier);
    final gate = c.read(jamGateProvider);
    await gate.ready;

    JamRequest ask(String id, {bool friend = false}) =>
        host.admitRequest(id: id, name: id, remote: true, friend: friend).request!;
    expect(list().waiting, 0);
    final a = ask('a'), b = ask('b'), d = ask('d');
    final f = ask('f', friend: true);
    await t.pump();
    expect(list().waiting, 4);
    expect(list().requests.first, f);

    await actions.acceptAlways(f);
    actions.suspend(a, const Duration(minutes: 15));
    actions.block(b);
    await t.pump();
    expect(gate.isAlways('f'), isTrue);
    expect((a.status, b.status), (JamRequestStatus.declined, JamRequestStatus.declined));
    expect((gate.suspended.single.id, gate.blocked.single.id), ('a', 'b'));
    expect(list().waiting, 1);

    await t.pump(const Duration(seconds: 61));
    expect(list().waiting, 0);
    expect(list().requests, [d], reason: 'the expired one stays listed');

    final e = ask('e');
    await actions.accept(e);
    await t.pump();
    expect(list().waiting, 0);
    // A stranger is never remembered.
    final g = ask('g');
    await actions.acceptAlways(g);
    expect(gate.isAlways('g'), isFalse);
    actions.decline(ask('h'));
    await t.pump();
    expect(list().waiting, 0);
    host.dispose();
  });
}
