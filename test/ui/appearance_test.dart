import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/theme/theme_providers.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  void size(WidgetTester t, bool desktop) {
    t.view.physicalSize = desktop ? const Size(1280, 2000) : const Size(400, 2000);
    t.view.devicePixelRatio = 1;
    debugIsDesktopOverride = desktop;
    addTearDown(() {
      t.view.reset();
      debugIsDesktopOverride = null;
    });
  }

  for (final desktop in [false, true]) {
    testWidgets('text size and blurred bars are on the Aspetto page (desktop: $desktop)', (t) async {
      size(t, desktop);
      final h = await Harness.create(t);
      await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.appearance)));
      expect(find.text('Dimensione testo'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('settings-more-av1')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('blurred-chrome')), findsOneWidget);
      await h.dispose(t);
    });
  }

  testWidgets('«Sistema» tile: picking it is stored, and it is not shown as Notte viola too', (t) async {
    size(t, true);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.appearance)));
    await t.tap(find.byKey(const ValueKey('theme-system')));
    await t.pumpAndSettle();
    expect(h.store.readSettings().theme, 'system');
    final selected = t.widgetList<Semantics>(find.byType(Semantics)).where((w) => w.properties.selected == true && (w.properties.label ?? '').isNotEmpty);
    expect(selected.map((w) => w.properties.label), allOf(contains('Sistema'), isNot(contains('Notte viola'))));
    await h.dispose(t);
  });

  testWidgets('«Sistema» follows the platform brightness live; old values keep their meaning', (t) async {
    final h = await Harness.create(t);
    await h.pump(t, const SizedBox());
    final c = ProviderScope.containerOf(t.element(find.byType(SizedBox)));
    void theme(String v) => c.read(settingsProvider.notifier).update((s) => s.copyWith(theme: v));

    theme('system');
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pump();
    expect(c.read(themeColorsProvider).isLight, isTrue);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await t.pump();
    expect(c.read(themeColorsProvider).bg, CcColors.notte.bg);

    // Stored values written before «Sistema» are not touched by the system setting.
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await t.pump();
    for (final (v, want) in [('notte', CcColors.notte.bg), ('oled', CcColors.oled.bg), ('light', buildPalette(AppThemeId.chiaro, CcAccent.viola).bg), ('carbon', CcColors.notte.bg)]) {
      theme(v);
      expect(c.read(themeColorsProvider).bg, want, reason: v);
    }
    await h.dispose(t);
  });
}
