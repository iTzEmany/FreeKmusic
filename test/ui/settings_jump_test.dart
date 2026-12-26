import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/providers/permission_providers.dart';
import 'package:codecore/ui/screens/settings/settings_jump.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/settings_search.dart';

Finder _setting(String id) => find.byKey(ValueKey('setting-$id'));

/// Whether the row of [id] has the tint behind it.
bool _lit(WidgetTester t, Finder child) =>
    t.widget<Material>(find.ancestor(of: child, matching: find.byType(Material)).first).color!.a > 0;

/// Types, taps and stops at the first frames of the page, before the tint goes.
Future<void> _jump(WidgetTester t, String q, String id) async {
  await searchFor(t, q);
  await t.ensureVisible(searchResult(id));
  await t.pumpAndSettle();
  await t.tap(searchResult(id));
  await t.pump();
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

void _expectVisible(WidgetTester t, String id) {
  final row = t.getRect(_setting(id));
  expect(row.top, greaterThanOrEqualTo(0), reason: id);
  expect(row.bottom, lessThanOrEqualTo(t.view.physicalSize.height), reason: id);
}

class _Missing extends AudioPermission {
  @override
  bool build() => false;
}

void main() {
  testWidgets('phone: the row of an «Altre opzioni» screen is in view and lit', (t) async {
    final h = await pumpSettings(t, size: const Size(400, 500));
    await _jump(t, 'quanti volta', 'O16');
    expect(t.widget<SettingsPageView>(find.byType(SettingsPageView)).advanced, SettingsAdvanced.av8);
    _expectVisible(t, 'O16');
    expect(_lit(t, _setting('O16')), isTrue);
    await h.dispose(t);
  });

  testWidgets('a row far down a page scrolls into view and is lit for 2.7 s', (t) async {
    final h = await pumpSettings(t, size: const Size(400, 400));
    await _jump(t, 'cuffie', 'R15');
    _expectVisible(t, 'R15');
    expect(_lit(t, _setting('R15')), isTrue);
    await t.pump(const Duration(milliseconds: 2000));
    expect(_lit(t, _setting('R15')), isTrue);
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(_lit(t, _setting('R15')), isFalse);
    await h.dispose(t);
  });

  testWidgets('a view built again with the same jump does not jump again', (t) async {
    final jump = SettingsJump('R15');
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final h = await pumpSettings(
      t,
      wrap: (_) => Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: shown,
          builder: (_, on, _) => on ? SettingsPageView(SettingsPage.playback, jump: jump) : const SizedBox(),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 500));
    expect(_lit(t, _setting('R15')), isTrue);
    // Leaving before the 2.7 s: the timer goes with the page (the test fails on a pending one).
    shown.value = false;
    await t.pump();
    shown.value = true;
    // Two frames after the first: a tint would be fading in during them.
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(_lit(t, _setting('R15')), isFalse);
    await h.dispose(t);
  });

  testWidgets('computer: the same result twice jumps twice', (t) async {
    final h = await pumpSettings(t, size: const Size(1280, 500));
    for (var i = 0; i < 2; i++) {
      await _jump(t, 'caratteri', 'A8');
      expect(_lit(t, _setting('A8')), isTrue, reason: 'pick $i');
      _expectVisible(t, 'A8');
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(_lit(t, _setting('A8')), isFalse);
    }
    await h.dispose(t);
  });

  testWidgets('reduced motion: in view and lit at once, and gone at once', (t) async {
    final h = await pumpSettings(t, size: const Size(400, 400), reducedMotion: true);
    await searchFor(t, 'cuffie');
    await t.ensureVisible(searchResult('R15'));
    await t.pumpAndSettle();
    await t.tap(searchResult('R15'));
    await t.pumpAndSettle();
    _expectVisible(t, 'R15');
    expect(_lit(t, _setting('R15')), isTrue);
    await t.pump(const Duration(milliseconds: 2700));
    await t.pump();
    expect(_lit(t, _setting('R15')), isFalse);
    await h.dispose(t);
  });

  testWidgets('an exception with mobile data on: the note on top is lit', (t) async {
    final h = await pumpSettings(t);
    ProviderScope.containerOf(t.element(find.byType(SettingsScreen)))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(mobileData: true));
    await t.pumpAndSettle();
    await _jump(t, 'anticipare', 'N2');
    expect(_lit(t, find.byKey(const ValueKey('mobile-data-turn-off'))), isTrue);
    await h.dispose(t);
  });

  test('text stays readable on the tint in every built-in theme and accent', () {
    for (final theme in AppThemeId.values) {
      for (final accent in CcAccent.values) {
        final cc = buildPalette(theme, accent);
        final bg = Color.alphaBlend(cc.accent.withValues(alpha: HighlightOnJump.tint), cc.surface1);
        // In the light theme accent text is near 4.5 with no tint at all: the lit row writes it
        // in the text colour instead (tested below).
        for (final fg in [cc.text, cc.textMuted, if (!cc.isLight) cc.accentText]) {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5), reason: '${theme.name} ${accent.name} $fg');
        }
      }
    }
  });

  testWidgets('light theme: the button of a lit row is written in the text colour', (t) async {
    final h = await pumpSettings(t, colors: CcColors.chiaro, overrides: [audioPermissionProvider.overrideWith(_Missing.new)]);
    Color button() => t
        .widget<RichText>(find.descendant(of: find.descendant(of: _setting('L1'), matching: find.byType(TextButton)), matching: find.byType(RichText)))
        .text
        .style!
        .color!;
    await _jump(t, 'permessi', 'L1');
    expect(button(), CcColors.chiaro.text);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(button(), isNot(CcColors.chiaro.text));
    await h.dispose(t);
  });
}
