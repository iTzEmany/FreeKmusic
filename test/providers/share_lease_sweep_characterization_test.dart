import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/share/share_notifier.dart';
import 'package:codecore/services/share/trusted_devices.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 181.7 step 2: the hub's lease sweep (a one-minute timer while a Continue
/// lease is live). The leases read the real clock (no injection in the hub),
/// so expiry itself is pinned in continue_leases_test.dart; here only the timer
/// lifecycle and what it drives. Under fakeAsync: no real waiting.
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
  late SettingsStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    store = SettingsStore(await SharedPreferences.getInstance());
  });

  void inHub(void Function(FakeAsync fa, ShareHubNotifier hub, _Service svc) body) {
    fakeAsync((fa) {
      final svc = _Service();
      final c = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(store),
        shareNotifierProvider.overrideWithValue(svc),
        trustedDevicesProvider.overrideWith(_Trusted.new),
      ]);
      final hub = c.read(shareHubProvider.notifier);
      body(fa, hub, svc);
      c.dispose();
      fa.flushMicrotasks();
    });
  }

  test('the first grant starts one periodic sweep; a second grant does not add another', () {
    inHub((fa, hub, _) {
      expect(fa.periodicTimerCount, 0);
      hub.leases.grant(paths: ['/a'], peerId: 'fp-b');
      expect(fa.periodicTimerCount, 1);
      hub.leases.grant(paths: ['/b'], peerId: 'fp-other');
      expect(fa.periodicTimerCount, 1);
    });
  });

  test('while a lease is live the minute ticks change nothing: the sweep keeps running, the service stays', () {
    inHub((fa, hub, svc) {
      final id = hub.leases.grant(paths: ['/a'], peerId: 'fp-b').id;
      hub.leases.served(id);
      fa.flushMicrotasks();
      expect(svc.log, hasLength(1));
      fa.elapse(const Duration(minutes: 5));
      expect(fa.periodicTimerCount, 1);
      expect(svc.log, hasLength(1), reason: 'no stop, no second start');
      expect(hub.leases.isEmpty, isFalse);
    });
  });

  test('revoking all but one keeps the sweep; revoking the last stops it and the notice', () {
    inHub((fa, hub, svc) {
      final a = hub.leases.grant(paths: ['/a'], peerId: 'fp-b').id;
      hub.leases.grant(paths: ['/b'], peerId: 'fp-other');
      hub.leases.served(a);
      fa.flushMicrotasks();
      hub.leases.revokePeer('fp-b');
      fa.flushMicrotasks();
      expect(fa.periodicTimerCount, 1);
      expect(svc.log.where((l) => l == 'stop'), isEmpty);
      hub.leases.revokePeer('fp-other');
      fa.flushMicrotasks();
      expect(fa.periodicTimerCount, 0);
      expect(svc.log.last, 'stop');
    });
  });

  test('a new grant after the sweep stopped starts it again', () {
    inHub((fa, hub, _) {
      hub.leases.grant(paths: ['/a'], peerId: 'fp-b');
      hub.leases.revokeAll();
      fa.flushMicrotasks();
      expect(fa.periodicTimerCount, 0);
      hub.leases.grant(paths: ['/a'], peerId: 'fp-b');
      expect(fa.periodicTimerCount, 1);
    });
  });

  test('disposing the hub cancels the sweep', () {
    fakeAsync((fa) {
      final c = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(store),
        shareNotifierProvider.overrideWithValue(_Service()),
        trustedDevicesProvider.overrideWith(_Trusted.new),
      ]);
      final hub = c.read(shareHubProvider.notifier);
      hub.leases.grant(paths: ['/a'], peerId: 'fp-b');
      expect(fa.periodicTimerCount, 1);
      c.dispose();
      fa.flushMicrotasks();
      expect(fa.periodicTimerCount, 0);
    });
  });
}
