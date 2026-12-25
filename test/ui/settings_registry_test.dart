import 'dart:io';

import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/chinese_dictionary_providers.dart' show cedictPathProvider;
import 'package:codecore/providers/jam_nearby_providers.dart' show jamBleAvailableProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheProvider;
import 'package:codecore/core/audio/audio_prefs.dart' show TransitionMode;
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/ui/screens/settings/jam_remote_settings.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart' show SettingsPageView, visibleSettingsPages;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

const _androidFull = SettingsContext(android: true, desktop: false, full: true);
const _desktopFull = SettingsContext(android: false, desktop: true, full: true);
const _androidLite = SettingsContext(android: true, desktop: false, full: false);
const _desktopLite = SettingsContext(android: false, desktop: true, full: false);

/// The three «Casuale+» notes (R5, R7, R8) are part of the R6 row; A13 (player bars) is newer than the table.
const _merged = {'R5', 'R7', 'R8'};
const _added = {'A13'};

List<SettingsEntry> _visible(SettingsContext ctx) => [
  for (final p in SettingsPage.values)
    for (final a in [null, ...SettingsAdvanced.values]) ...visibleEntries(p, a, ctx),
];

/// id -> AV number (0: not on an AV screen), from the table and the AV list of the plan.
Set<String> _tableIds() => {
  for (final m in RegExp(r'^\| ([A-Z]\d+) \|', multiLine: true)
      .allMatches(File('docs/refactor/giro-natale/impostazioni.md').readAsStringSync()))
    m.group(1)!,
};

bool _underSetting(Element e) {
  var found = false;
  e.visitAncestorElements((a) {
    final k = a.widget.key;
    found = k is ValueKey<String> && k.value.startsWith('setting-');
    return !found;
  });
  return found;
}

/// Every row under [root] belongs to an entry; returns the ids on screen.
Set<String> _checkRows(Finder root) {
  final rows = find.descendant(of: root, matching: find.byType(ListTile)).evaluate();
  expect(rows, isNotEmpty);
  for (final e in rows) {
    expect(_underSetting(e), isTrue, reason: '${(e.widget as ListTile).title}');
  }
  // The page builds the same widget as the entry under the same id.
  for (final e in find.byWidgetPredicate((w) => w is KeyedSubtree && w.key is ValueKey<String>).evaluate()) {
    final subtree = e.widget as KeyedSubtree;
    final id = (subtree.key! as ValueKey<String>).value;
    if (!id.startsWith('setting-') || subtree.child is Builder) continue;
    final entry = settingsEntries.singleWhere((x) => 'setting-${x.id}' == id);
    expect(subtree.child.runtimeType, entry.builder(e).runtimeType, reason: id);
  }
  return {
    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('setting-')).evaluate())
      (e.widget.key! as ValueKey<String>).value.substring('setting-'.length),
  };
}

void main() {
  test('ids are unique and are the ones of the table', () {
    final ids = settingsEntries.map((e) => e.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    final table = _tableIds();
    expect(table, hasLength(105));
    expect(ids.toSet(), table.difference(_merged).union(_added));
  });

  test('no «Altre opzioni» screen has more than 8 entries, and each belongs to its page', () {
    final counts = {
      for (final a in SettingsAdvanced.values) a: visibleEntries(a.page, a, _androidFull).length,
    };
    expect(counts.values, everyElement(lessThanOrEqualTo(8)));
    expect(counts.values.toList(), [8, 7, 7, 5, 4, 6, 3, 5, 8, 2]);
    for (final e in settingsEntries) {
      if (e.advanced != null) expect(e.advanced!.page, e.page, reason: e.id);
    }
  });

  test('counts by page, platform and flavour', () {
    expect({for (final p in SettingsPage.values) p: visibleEntries(p, null, _androidFull).length}, {
      SettingsPage.appearance: 5,
      SettingsPage.playback: 7,
      SettingsPage.library: 9,
      SettingsPage.daylist: 1,
      SettingsPage.online: 6,
      SettingsPage.network: 4,
      SettingsPage.backup: 6,
      SettingsPage.advanced: 8,
      SettingsPage.shortcuts: 0,
    });
    // 105 rows - 3 notes + 1 newer row.
    expect(settingsEntries, hasLength(103));
    expect(settingsEntries.where((e) => e.advanced == null), hasLength(48));
    // Android only: 11; desktop only: 2; YouTube only: 9.
    expect(settingsEntries.where((e) => e.platform == SettingsPlatform.android), hasLength(11));
    expect(settingsEntries.where((e) => e.platform == SettingsPlatform.desktop).map((e) => e.id), ['I1', 'S1']);
    expect(settingsEntries.where((e) => e.full), hasLength(9));
    expect(_visible(_androidFull), hasLength(101));
    expect(_visible(_desktopFull), hasLength(92));
    expect(_visible(_androidLite), hasLength(92));
    expect(_visible(_desktopLite), hasLength(83));
  });

  test('every entry has a title', () {
    final l = l10nFor('it');
    for (final e in settingsEntries) {
      expect(e.title(l), isNotEmpty, reason: e.id);
    }
  });

  for (final desktop in [false, true]) {
    testWidgets('every row on screen today belongs to an entry (${desktop ? 'desktop' : 'phone'})', (t) async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async => c.method == 'checkPermissionStatus' ? 1 : null);
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      debugIsDesktopOverride = desktop;
      debugIsAndroidOverride = !desktop;
      addTearDown(() {
        debugIsDesktopOverride = null;
        debugIsAndroidOverride = null;
      });
      t.view.physicalSize = Size(desktop ? 1280 : 400, 9000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final cedict = tempFile('cedict.gz').path;
      final seen = <String>{};
      for (final page in visibleSettingsPages) {
        final h = await Harness.create(t);
        await h.pump(t, Scaffold(body: SettingsPageView(page)), extraOverrides: [
          cedictPathProvider.overrideWith((_) => cedict),
          streamCacheProvider.overrideWithValue(StreamCache(tempDir('fkm_reg_cache_'))),
        ]);
        // The rows that only show with their switch on.
        ProviderScope.containerOf(t.element(find.byType(SettingsPageView)))
            .read(settingsProvider.notifier)
            .update((s) => s.copyWith(offlineAuto: true, transition: TransitionMode.crossfade));
        await t.pumpAndSettle();
        seen.addAll(_checkRows(find.byType(SettingsPageView)));
        await h.dispose(t);
      }
      expect(seen, containsAll(['A1', 'A2', 'R3', 'R4', 'L8', 'L9', 'L10', if (desktop) 'S1' else 'R15']));

      final h = await Harness.create(t);
      await h.pump(t, const JamRemoteSettings(), extraOverrides: [jamBleAvailableProvider.overrideWithValue(true)]);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('setting-N10')), findsOneWidget);
      expect(find.byKey(const ValueKey('setting-N11')), findsOneWidget);
      await h.dispose(t);
    });
  }
}
