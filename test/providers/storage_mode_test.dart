import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // The one decision point of «Aggiungi» (D-853): the UI asks the adder, never `storageMode`.
  for (final mode in StorageMode.values) {
    test('LibraryAdder.streaming follows storageMode $mode', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SettingsStore(await SharedPreferences.getInstance());
      await store.writeSettings(store.readSettings().copyWith(storageMode: mode));
      final c = ProviderContainer(overrides: [settingsStoreProvider.overrideWithValue(store)]);
      addTearDown(c.dispose);
      expect(c.read(libraryAdderProvider).streaming, mode == StorageMode.stream);
    });
  }
}
