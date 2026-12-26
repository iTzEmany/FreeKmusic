// F-1627: «Qualità dei download» is a reading of the stored pair `downloadFormat` + `downloadQuality`.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/online/download_choice.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/sync/settings_sync.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:codecore/services/backup/backup_service.dart' show applySettingsJson;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/settings_fixture.dart';

const _o = DownloadFormat.original, _a = DownloadFormat.m4a, _h = DownloadFormat.mp3High, _l = DownloadFormat.mp3Low;
const _high = AudioQuality.high, _med = AudioQuality.medium, _low = AudioQuality.low;

/// The table of task 256.5: quality x format gives the choice shown.
const _table = <(AudioQuality, DownloadFormat, DownloadChoice)>[
  (_high, _o, DownloadChoice.original),
  (_high, _a, DownloadChoice.m4a),
  (_high, _h, DownloadChoice.mp3High),
  (_high, _l, DownloadChoice.mp3Light),
  (_med, _o, DownloadChoice.original),
  (_med, _a, DownloadChoice.m4a),
  (_med, _h, DownloadChoice.mp3Light),
  (_med, _l, DownloadChoice.mp3Light),
  (_low, _o, DownloadChoice.saveSpace),
  (_low, _a, DownloadChoice.m4a),
  (_low, _h, DownloadChoice.mp3Light),
  (_low, _l, DownloadChoice.mp3Light),
];

DownloadChoice _shown(AppSettings s) => DownloadChoice.of(s.downloadFormat, s.downloadQuality);

Future<(SharedPreferences, SettingsStore)> _open(Map<String, Object> data) async {
  SharedPreferences.setMockInitialValues(data);
  final store = await SettingsStore.open();
  return (await SharedPreferences.getInstance(), store);
}

(Object?, Object?) _raw(SharedPreferences p) => (p.get('downloadFormat'), p.get('downloadQuality'));

void main() {
  test('each of the 12 stored pairs shows the choice of the table', () {
    expect({for (final (q, f, _) in _table) (f, q)}, hasLength(12));
    for (final (q, f, c) in _table) {
      expect(DownloadChoice.of(f, q), c, reason: '$q x $f');
    }
  });

  test('a pick writes the pair of its row and reads back as itself', () {
    expect({for (final c in DownloadChoice.values) c: (c.format, c.quality)}, {
      DownloadChoice.original: (_o, _high),
      DownloadChoice.m4a: (_a, _high),
      DownloadChoice.mp3High: (_h, _high),
      DownloadChoice.mp3Light: (_l, _high),
      DownloadChoice.saveSpace: (_o, _low),
    });
    for (final c in DownloadChoice.values) {
      expect(DownloadChoice.of(c.format, c.quality), c);
    }
  });

  test('a stored «≈» pair is not rewritten by saving something else', () async {
    final (prefs, store) = await _open({'downloadFormat': 'mp3High', 'downloadQuality': 'medium'});
    await store.writeSettings(store.readSettings().copyWith(theme: 'oled'));
    expect(_raw(prefs), ('mp3High', 'medium'));
  });

  for (final (format, quality) in [('flac', 'low'), ('mp3Low', 'studio'), ('flac', 'studio')]) {
    test('unknown stored values ($format, $quality) read as Originale, stay stored, and a pick replaces both', () async {
      final (prefs, store) = await _open({'downloadFormat': format, 'downloadQuality': quality});
      expect(_shown(store.readSettings()), DownloadChoice.original);
      await store.writeSettings(store.readSettings().copyWith(theme: 'oled'));
      expect(_raw(prefs), (format, quality));
      final m = DownloadChoice.m4a;
      await store.writeSettings(store.readSettings().copyWith(downloadFormat: m.format, downloadQuality: m.quality));
      expect(_raw(prefs), ('m4a', 'high'));
      expect(_shown(store.readSettings()), m);
    });
  }

  test('the 1.9.0 preferences read the same (desktop and Android), the pair untouched', () async {
    for (final android in [false, true]) {
      final fixture = loadPrefsFixture(android: android);
      final (prefs, store) = await _open({
        for (final e in fixture.entries) e.key.replaceFirst('flutter.', ''): e.value,
      });
      final s = store.readSettings();
      expect((s.downloadFormat, s.downloadQuality), (_l, _low), reason: 'android: $android');
      expect(_shown(s), DownloadChoice.mp3Light);
      await store.writeSettings(s);
      expect(_raw(prefs), ('mp3Low', 'low'));
    }
  });

  test('the 1.9.0 sync payload shows M4A', () {
    final sent = jsonDecode(File('test/fixtures/wire/1.9.0/sync/settings_1_9_0.json').readAsStringSync())
        as Map<String, dynamic>;
    final got = applySettings(
      const AppSettings(downloadFormat: _o, downloadQuality: _low),
      planSettings(syncedSettings(const AppSettings(downloadFormat: _o, downloadQuality: _low)), sent.cast()),
    );
    expect(_shown(got), DownloadChoice.m4a);
  });

  test('an old backup restores its pair as it was', () async {
    final (prefs, store) = await _open({});
    await applySettingsJson(prefs, {
      'downloadFormat': {'t': 'string', 'v': 'mp3High'},
      'downloadQuality': {'t': 'string', 'v': 'medium'},
    });
    expect(_shown(store.readSettings()), DownloadChoice.mp3Light);
    expect(_raw(prefs), ('mp3High', 'medium'));
  });

  testWidgets('picking Originale over an unknown pair stores it; saving something else does not', (t) async {
    final h = await Harness.create(t);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('downloadFormat', 'flac');
    await prefs.setString('downloadQuality', 'low');
    await h.pump(t, const Scaffold(body: DownloadChoiceTile()));
    final settings = ProviderScope.containerOf(t.element(find.byType(DownloadChoiceTile))).read(settingsProvider.notifier);
    settings.update((s) => s.copyWith(theme: 'oled'));
    await settings.flush();
    expect(_raw(prefs), ('flac', 'low'));
    await t.tap(find.byType(ListTile));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ListTile, 'Originale').last);
    await t.pumpAndSettle();
    await settings.flush();
    expect(_raw(prefs), ('original', 'high'));
    await h.dispose(t);
  });

  test('a backup with the format and no quality (1.3.0-1.6.2) takes the default quality, not the local one', () async {
    final (prefs, store) = await _open({'downloadFormat': 'original', 'downloadQuality': 'low'});
    await applySettingsJson(prefs, {
      'downloadFormat': {'t': 'string', 'v': 'mp3High'},
    });
    expect(_shown(store.readSettings()), DownloadChoice.mp3High);
  });

  test('a backup with neither download key keeps the stored low quality', () async {
    final (prefs, store) = await _open({'downloadFormat': 'original', 'downloadQuality': 'low'});
    await applySettingsJson(prefs, {
      'theme': {'t': 'string', 'v': 'oled'},
    });
    expect(_raw(prefs), ('original', 'low'));
    expect(_shown(store.readSettings()), DownloadChoice.saveSpace);
  });

  test('a device sending an old pair: it arrives as sent, unless it reads as the same choice', () {
    const mine = AppSettings();
    for (final (q, f, c) in _table) {
      final theirs = AppSettings(downloadFormat: f, downloadQuality: q);
      final got = applySettings(mine, planSettings(syncedSettings(mine), syncedSettings(theirs)));
      final same = c == _shown(mine);
      expect((got.downloadFormat, got.downloadQuality), same ? (mine.downloadFormat, mine.downloadQuality) : (f, q));
      expect(_shown(got), c);
    }
  });
}
