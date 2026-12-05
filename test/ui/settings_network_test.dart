import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// 185.2 (F-1017, D-863, D-888): one «Usa i dati mobili» in Settings > Network, with the «Anche con i dati mobili» exceptions
// that only work while the main switch is off.
const _keys = ['mobile-data-prefetch', 'mobile-data-enrich', 'mobile-data-suggestions', 'mobile-data-releases'];

Finder _sw(String key) => find.byKey(ValueKey(key));

void main() {
  testWidgets('main off (defaults): the exceptions are enabled and mirror the old defaults, the reason a job waits is shown', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.network)));
    expect(find.text('Usa i dati mobili'), findsOneWidget);
    expect(t.widget<SwitchListTile>(_sw('mobile-data')).value, isFalse);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).value], [true, false, false, true]);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).onChanged != null], everyElement(isTrue));
    expect(_sw('mobile-data-why'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('an exception writes its own key; the main switch greys all of them out and keeps their values', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.network)));
    final c = ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));

    await t.tap(_sw('mobile-data-enrich'));
    await t.pump();
    var s = c.read(settingsProvider);
    expect((s.mobileDataEnrich, s.mobileDataPrefetch, s.mobileDataSuggestions, s.mobileDataReleases), (true, true, false, true));

    await t.tap(_sw('mobile-data'));
    await t.pump();
    s = c.read(settingsProvider);
    expect(s.mobileData, isTrue);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).onChanged], everyElement(isNull));
    expect(s.mobileSuggestions, isTrue, reason: 'main on: everything uses mobile data');
    expect(s.mobileDataSuggestions, isFalse, reason: 'the exception keeps its value');
    expect(_sw('mobile-data-why'), findsNothing);
    await h.dispose(t);
  });
}
