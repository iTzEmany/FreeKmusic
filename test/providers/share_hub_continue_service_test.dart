import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/share/share_notifier.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState();
}

class _Trusted extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([
        const TrustedDevice(id: 'b', name: 'Tablet', fingerprint: 'fp-b', pairedAt: 1, mine: true),
      ]);
}

class _Service extends NoopShareNotifier {
  final log = <String>[];

  @override
  Future<void> startService({required String title, required String text, required String disable}) async =>
      log.add('start:$title');

  @override
  Future<void> stopService() async => log.add('stop');
}

void main() {
  late ProviderContainer c;
  late _Service svc;
  late ShareHubNotifier hub;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    svc = _Service();
    c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      shareHubProvider.overrideWith(_Hub.new),
      shareNotifierProvider.overrideWithValue(svc),
      trustedDevicesProvider.overrideWith(_Trusted.new),
    ]);
    addTearDown(c.dispose);
    hub = c.read(shareHubProvider.notifier);
  });

  String grant() => hub.leases.grant(paths: ['/a.mp3'], peerId: 'fp-b').id;

  test('172.2 the service starts at the first file served, once, and stops when the lease is revoked', () async {
    final id = grant();
    await pumpEventQueue();
    expect(svc.log, isEmpty, reason: 'a lease nobody fetched from shows nothing');
    hub.leases.served(id);
    hub.leases.served(id);
    await pumpEventQueue();
    expect(svc.log, hasLength(1));
    expect(svc.log.single, startsWith('start:'));
    expect(svc.log.single, contains('Tablet'));
    hub.leases.revokeAll();
    await pumpEventQueue();
    expect(svc.log.last, 'stop');
  });

  test('it stays while another lease is live, and goes with the last one', () async {
    final a = grant();
    hub.leases.grant(paths: ['/b.mp3'], peerId: 'fp-other');
    hub.leases.served(a);
    await pumpEventQueue();
    hub.leases.revokePeer('fp-b');
    await pumpEventQueue();
    expect(svc.log, hasLength(1));
    hub.leases.revokePeer('fp-other');
    await pumpEventQueue();
    expect(svc.log.last, 'stop');
  });

  test('with receiving on, ending the sharing puts the receiving text back', () async {
    c.read(settingsProvider.notifier).update((s) => s.copyWith(receiveFromLan: true));
    final id = grant();
    hub.leases.served(id);
    await pumpEventQueue();
    svc.log.clear();
    hub.leases.revoke(id);
    await pumpEventQueue();
    expect(svc.log.single, startsWith('start:'));
    expect(svc.log.single, isNot(contains('Tablet')));
  });
}
