import 'dart:io';

import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';
import 'package:flutter_test/flutter_test.dart';

const _androidFull = SettingsContext(android: true, desktop: false, full: true);
const _desktopFull = SettingsContext(android: false, desktop: true, full: true);
const _androidLite = SettingsContext(android: true, desktop: false, full: false);
const _desktopLite = SettingsContext(android: false, desktop: true, full: false);

/// The three «Casuale+» notes (R5, R7, R8) are part of the R6 row, O17 (format) is part of O14; A13 (player bars) L19 (Cestino, F-1742), O24 (genre sources, 273.6) and O26 (background completion, D-1556) are newer than the table.
const _merged = {'R5', 'R7', 'R8', 'O17'};
const _added = {'A13', 'L19', 'O24', 'O25', 'O26'};
/// O21 (genre and mood table) went with the moods (282.1).
const _gone = {'O21'};

List<SettingsEntry> _visible(SettingsContext ctx) => [
  for (final p in SettingsPage.values)
    for (final a in [null, ...SettingsAdvanced.values]) ...visibleEntries(p, a, ctx),
];

/// id -> AV number (0: not on an AV screen), from the table and the AV list of the plan.
Set<String> _tableIds() => {
  for (final m in RegExp(r'^\| ([A-Z]\d+) \|', multiLine: true)
      .allMatches(File('docs/storico/refactor/giro-natale/impostazioni.md').readAsStringSync()))
    m.group(1)!,
};

void main() {
  test('ids are unique and are the ones of the table', () {
    final ids = settingsEntries.map((e) => e.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    final table = _tableIds();
    expect(table, hasLength(105));
    expect(ids.toSet(), table.difference(_merged).difference(_gone).union(_added));
  });

  test('no «Altre opzioni» screen has more than 8 entries, and each belongs to its page', () {
    final counts = {
      for (final a in SettingsAdvanced.values) a: visibleEntries(a.page, a, _androidFull).length,
    };
    expect(counts.values, everyElement(lessThanOrEqualTo(8)));
    expect(counts.values.toList(), [6, 7, 7, 5, 4, 6, 3, 4, 8, 1]);
    for (final e in settingsEntries) {
      if (e.advanced != null) expect(e.advanced!.page, e.page, reason: e.id);
    }
  });

  test('counts by page, platform and flavour', () {
    expect({for (final p in SettingsPage.values) p: visibleEntries(p, null, _androidFull).length}, {
      SettingsPage.appearance: 7,
      SettingsPage.playback: 7,
      SettingsPage.library: 10,
      SettingsPage.daylist: 2,
      SettingsPage.online: 8,
      SettingsPage.network: 4,
      SettingsPage.backup: 6,
      SettingsPage.about: 8,
      SettingsPage.shortcuts: 0,
    });
    // 105 rows - 3 notes - O17 - O21 + 5 newer rows.
    expect(settingsEntries, hasLength(105));
    expect(settingsEntries.where((e) => e.advanced == null), hasLength(54));
    // Android only: 12; desktop only: 2; YouTube only: 8.
    expect(settingsEntries.where((e) => e.platform == SettingsPlatform.android), hasLength(12));
    expect(settingsEntries.where((e) => e.platform == SettingsPlatform.desktop).map((e) => e.id), ['I1', 'S1']);
    expect(settingsEntries.where((e) => e.full), hasLength(8));
    expect(_visible(_androidFull), hasLength(103));
    expect(_visible(_desktopFull), hasLength(93));
    expect(_visible(_androidLite), hasLength(95));
    expect(_visible(_desktopLite), hasLength(85));
  });

  test('every entry has a title', () {
    final l = l10nFor('it');
    for (final e in settingsEntries) {
      expect(e.title(l), isNotEmpty, reason: e.id);
    }
  });
}
