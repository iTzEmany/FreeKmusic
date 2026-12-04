import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_prefs_fixture_test.dart' show kNonDefaultSettings, storedBy;

/// Keys `writeSettings` leaves for a full AppSettings (frozen: a new field must be added to kNonDefaultSettings and here).
const _writtenKeyCount = 79;

void main() {
  test('every non-default field is written, and read back equal', () async {
    final defaults = await storedBy(const AppSettings());
    final written = await storedBy(kNonDefaultSettings);

    expect(written.length, _writtenKeyCount);
    // Every key moved away from its default value: no field is left at default in kNonDefaultSettings.
    for (final e in written.entries) {
      expect(defaults[e.key], isNot(e.value), reason: '${e.key} is still at its default');
    }

    SharedPreferences.setMockInitialValues({for (final e in written.entries) e.key: e.value!});
    final read = (await SettingsStore.open()).readSettings();
    expect(await storedBy(read), written);

    // A few typed fields looked at directly, so the comparison above is not the only witness.
    expect(read.fontScale, 1.15);
    expect(read.smartMixOff, {2, 5});
    expect(read.playlistShuffles, {'1': 'plus', 'smart:2': 'shuffle'});
    expect(read.eqSpeaker.custom, [1.5, -2.0]);
    expect(read.libraryGrid, isTrue);
    expect(read.librarySortAscending, isTrue);
    expect(read.deviceName, 'Test device');
    expect(read.offlinePlaylists, ['s:3', 'p:abc']);
  });

  test('a second write of what was read changes nothing', () async {
    final written = await storedBy(kNonDefaultSettings);
    SharedPreferences.setMockInitialValues({for (final e in written.entries) e.key: e.value!});
    final store = await SettingsStore.open();
    await store.writeSettings(store.readSettings());
    final prefs = await SharedPreferences.getInstance();
    expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, written);
  });
}
