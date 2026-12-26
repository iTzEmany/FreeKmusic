import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/releases/release_check_controller.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// 185.2 (F-1017, D-863, D-888) and F-1628: one «Usa i dati mobili» in Settings > Network; the «Anche con i dati mobili»
// exceptions are on their «Altre opzioni» screen, only while the main switch is off.
const _keys = ['mobile-data-prefetch', 'mobile-data-enrich', 'mobile-data-suggestions', 'mobile-data-releases'];

Finder _sw(String key) => find.byKey(ValueKey(key));

class _Spy implements ReleaseCheckController {
  _Spy(this.store, this.seen);
  @override
  final SettingsStore store;
  final List<bool> seen;
  @override
  Future<void> optionsChanged() async => seen.add(store.releasesOnMobile);
  @override
  void dispose() {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  setUp(() {
    debugIsDesktopOverride = false;
    debugIsAndroidOverride = true;
  });
  tearDown(() {
    debugIsDesktopOverride = null;
    debugIsAndroidOverride = null;
  });

  testWidgets('main off (defaults): the 4 exceptions are active and mirror the old defaults', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av5)));
    expect(find.text('Anche con i dati mobili'), findsOneWidget);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).value], [true, false, false, true]);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).onChanged != null], everyElement(isTrue));
    expect(_sw('mobile-data-turn-off'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the «why jobs wait» line shows only when no exception lets a job through (R4)', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.network)));
    expect(t.widget<SwitchListTile>(_sw('mobile-data')).value, isFalse);
    expect(_sw('mobile-data-why'), findsNothing, reason: 'two exceptions are on: «everything waits» would be false (R4)');
    final c = ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(mobileDataPrefetch: false, mobileDataReleases: false));
    await t.pump();
    expect(_sw('mobile-data-why'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('no mobile data rows on desktop (R5)', (t) async {
    debugIsDesktopOverride = true;
    debugIsAndroidOverride = false;
    t.view.physicalSize = const Size(1200, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.network)));
    expect(_sw('mobile-data'), findsNothing);
    expect(find.byKey(const ValueKey('settings-more-av5')), findsNothing);
    expect(find.byKey(const ValueKey('settings-more-av9')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('turning the releases exception off is stored before the release controller is told (R1)', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    final seen = <bool>[];
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av5)),
        extraOverrides: [releaseCheckControllerProvider.overrideWith((ref) => _Spy(ref.read(settingsStoreProvider), seen))]);
    await t.tap(_sw('mobile-data-releases'));
    await t.pump();
    expect(seen, [false], reason: 'the controller saw the new value, not the old one');
    await h.dispose(t);
  });

  testWidgets('an exception writes its own key; with the main switch on only the note is left, and the values stay', (t) async {
    t.view.physicalSize = const Size(600, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network, advanced: SettingsAdvanced.av5)));
    final c = ProviderScope.containerOf(t.element(find.byType(SettingsPageView)));

    await t.tap(_sw('mobile-data-enrich'));
    await t.pump();
    var s = c.read(settingsProvider);
    expect((s.mobileDataEnrich, s.mobileDataPrefetch, s.mobileDataSuggestions, s.mobileDataReleases), (true, true, false, true));

    c.read(settingsProvider.notifier).update((s) => s.copyWith(mobileData: true));
    await t.pumpAndSettle();
    expect([for (final k in _keys) _sw(k).evaluate().length], everyElement(0));
    expect(find.text('Le eccezioni non servono ora: usi già i dati mobili per tutto'), findsOneWidget);
    s = c.read(settingsProvider);
    expect(s.mobileSuggestions, isTrue, reason: 'main on: everything uses mobile data');
    expect((s.mobileDataEnrich, s.mobileDataPrefetch, s.mobileDataSuggestions, s.mobileDataReleases), (true, true, false, true));

    await t.tap(_sw('mobile-data-turn-off'));
    await t.pumpAndSettle();
    expect(c.read(settingsProvider).mobileData, isFalse);
    expect([for (final k in _keys) t.widget<SwitchListTile>(_sw(k)).value], [true, true, false, true]);
    await h.dispose(t);
  });
}
