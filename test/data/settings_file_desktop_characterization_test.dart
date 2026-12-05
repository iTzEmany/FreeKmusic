import 'dart:convert';
import 'dart:io';

import 'package:codecore/data/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The desktop implementation of the plugin and its file: not direct dependencies, the test needs the real reader.
// ignore: depend_on_referenced_packages
import 'package:path_provider_linux/path_provider_linux.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_linux/shared_preferences_linux.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../support/settings_fixture.dart' show kNonDefaultSettings, loadPrefsFixture;

class _Dir extends PathProviderLinux {
  _Dir(this.path);
  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('prefs_desktop_');
    file = File('${dir.path}/shared_preferences.json');
    final linux = SharedPreferencesLinux()..pathProvider = _Dir(dir.path);
    SharedPreferencesStorePlatform.instance = linux;
    SharedPreferences.resetStatic();
  });

  tearDown(() {
    dir.deleteSync(recursive: true);
    SharedPreferences.setMockInitialValues({});
  });

  test('the file of the plugin holds `flutter.`-prefixed keys: the 1.9.0 fixture reads into the frozen AppSettings', () async {
    file.writeAsStringSync(jsonEncode({for (final e in loadPrefsFixture().entries) 'flutter.${e.key}': e.value}));
    final store = await SettingsStore.open();
    expect(store.readSettings().theme, kNonDefaultSettings.theme);
    expect(store.readSettings().smartMixOff, kNonDefaultSettings.smartMixOff);
    expect(store.readSettings().eqSpeaker.custom, [1.5, -2.0]);
  });

  // CHAR-DEFECT F-300: flips on purpose in phase 191 (our own settings file: temp + rename, `.bak` read when the file is broken)
  test('F-300: a truncated shared_preferences.json makes SharedPreferences.getInstance (and SettingsStore.open) throw', () async {
    final good = jsonEncode({for (final e in loadPrefsFixture().entries) 'flutter.${e.key}': e.value});
    file.writeAsStringSync(good.substring(0, good.length ~/ 2)); // a write cut by a crash or a full disk
    await expectLater(SharedPreferences.getInstance(), throwsA(isA<FormatException>()));
    SharedPreferences.resetStatic();
    await expectLater(SettingsStore.open(), throwsA(isA<FormatException>()));
  });

  // CHAR-DEFECT F-300: flips on purpose in phase 191 (a broken file no longer loses the settings or stops the start)
  test('F-300: an empty file reads as no settings, so the next write replaces everything that was there', () async {
    file.writeAsStringSync('');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  // CHAR-DEFECT F-300: flips on purpose in phase 191 (writes go to a temp file, then rename: no half-written file, no whole-file rewrite per key)
  test('F-300: every set rewrites the whole file in place', () async {
    file.writeAsStringSync(jsonEncode({'flutter.theme': 'oled'}));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accent', 'rosso');
    final onDisk = jsonDecode(file.readAsStringSync()) as Map;
    expect(onDisk, {'flutter.theme': 'oled', 'flutter.accent': 'rosso'});
    expect(dir.listSync().map((e) => e.path.split(Platform.pathSeparator).last), ['shared_preferences.json']);
  });
}
