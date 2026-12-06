import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/settings/key_value_store.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('memory store keeps typed values, ignores a wrong type, removes and counts flushes', () async {
    final s = MemoryKeyValueStore({'a': 1});
    await s.setString('s', 'x');
    await s.setStringList('l', ['p', 'q']);
    expect(s.getInt('a'), 1);
    expect(s.getString('a'), isNull);
    expect(s.getString('s'), 'x');
    expect(s.getStringList('l'), ['p', 'q']);
    await s.remove('s');
    expect(s.get('s'), isNull);
    await s.flush();
    expect(s.flushes, 1);
  });

  test('SettingsStore works over the memory store', () async {
    final store = SettingsStore.withStore(MemoryKeyValueStore());
    await store.writeSettings(const AppSettings(theme: 'alba'));
    expect(store.readSettings().theme, 'alba');
  });

  test('SharedPreferences store reads what it wrote and flushes', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SharedPreferencesStore.open();
    await s.setBool('b', true);
    await s.flush();
    expect(s.getBool('b'), true);
  });
}
