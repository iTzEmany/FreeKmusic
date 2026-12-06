import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/json_file_store.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/settings_fixture.dart' show kNonDefaultSettings, loadPrefsFixture;

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('prefs_desktop_');
    file = File('${dir.path}/shared_preferences.json');
    SharedPreferences.resetStatic();
  });

  tearDown(() {
    desktopSettingsFile = null;
    dir.deleteSync(recursive: true);
    SharedPreferences.setMockInitialValues({});
  });

  test('the file of the plugin holds `flutter.`-prefixed keys: the 1.9.0 fixture reads into the frozen AppSettings', () async {
    file.writeAsStringSync(jsonEncode({for (final e in loadPrefsFixture().entries) 'flutter.${e.key}': e.value}));
    installDesktopSettingsFile(await JsonFileStore.open(dir));
    final store = await SettingsStore.open();
    expect(store.readSettings().theme, kNonDefaultSettings.theme);
    expect(store.readSettings().smartMixOff, kNonDefaultSettings.smartMixOff);
    expect(store.readSettings().eqSpeaker.custom, [1.5, -2.0]);
  });

  // F-300 flipped in phase 191: our own settings file; the plugin's file is read once as text and never touched.
  test('F-300: a truncated shared_preferences.json no longer stops SettingsStore.open: defaults, a notice, the file left alone', () async {
    final good = jsonEncode({for (final e in loadPrefsFixture().entries) 'flutter.${e.key}': e.value});
    final cut = good.substring(0, good.length ~/ 2); // a write cut by a crash or a full disk
    file.writeAsStringSync(cut);
    final json = await JsonFileStore.open(dir);
    installDesktopSettingsFile(json);
    expect(json.notice, 'settings_reset');
    final store = await SettingsStore.open();
    expect(store.readSettings().theme, const AppSettings().theme);
    expect(file.readAsStringSync(), cut);
  });

  test('F-300: an empty plugin file is a broken one: the next write goes to settings.json, the plugin file stays', () async {
    file.writeAsStringSync('');
    final json = await JsonFileStore.open(dir);
    installDesktopSettingsFile(json);
    expect(json.notice, 'settings_reset');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accent', 'rosso');
    await json.flush();
    expect(file.readAsStringSync(), '');
    expect((jsonDecode(File('${dir.path}/settings.json').readAsStringSync()) as Map)['values'], {'accent': 'rosso'});
  });

  test('F-300: sets go to settings.json by temp + rename (grouped), the plugin file is not rewritten', () async {
    final before = jsonEncode({'flutter.theme': 'oled'});
    file.writeAsStringSync(before);
    final json = await JsonFileStore.open(dir);
    installDesktopSettingsFile(json);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme'), 'oled'); // migrated
    await prefs.setString('accent', 'rosso');
    await json.flush();
    final onDisk = jsonDecode(File('${dir.path}/settings.json').readAsStringSync()) as Map;
    expect(onDisk['values'], {'theme': 'oled', 'accent': 'rosso'});
    expect(onDisk['migratedFrom'], 'shared_preferences.json');
    expect(file.readAsStringSync(), before);
    expect(dir.listSync().map((e) => e.path.split(Platform.pathSeparator).last).toSet(), {'shared_preferences.json', 'settings.json'});
  });
}
