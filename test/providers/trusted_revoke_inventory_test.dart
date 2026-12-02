import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/device_inventory_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/backup/track_resolver.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('revoking a trusted device also forgets its inventory, only that device\'s', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final c = ProviderContainer(overrides: [
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      databaseProvider.overrideWithValue(db),
    ]);
    addTearDown(c.dispose);
    final repo = DeviceInventoryRepository(db);
    final resolver = TrackResolver(const [], const {});
    await repo.replace('a', 'A', const [], resolver);
    await repo.replace('b', 'B', const [], resolver);
    c.read(trustedDevicesProvider.notifier).add(
          const TrustedDevice(id: 'a', name: 'A', fingerprint: 'AAAA', pairedAt: 1, mine: true),
        );

    await c.read(trustedDevicesProvider.notifier).revokeAndForget('a');

    expect(c.read(trustedDevicesProvider).byId('a'), isNull);
    expect((await repo.watchDevices().first).map((d) => d.deviceId), ['b']);
  });
}
