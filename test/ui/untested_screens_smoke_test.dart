import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_player.dart';
import 'package:codecore/ui/screens/onboarding/onboarding_pages.dart';
import 'package:codecore/ui/screens/settings/daylist_settings.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:codecore/ui/widgets/playlist_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

/// Smoke for screens no other test names: it pumps, nothing throws, one key text shows.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

AppLocalizations _l(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(Scaffold).first));

class _FakeJam extends JamController {
  _FakeJam(this.initial);
  final JamUiState initial;
  @override
  JamUiState build() => initial;
}

void main() {
  testWidgets('settings_pages: the Appearance page shows its essential rows', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, const Scaffold(body: SettingsPageView(SettingsPage.appearance)));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(_l(tester).settingsTextSize), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('daylist_settings: the slots tiles show the intro', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    await h.pump(tester, const Scaffold(body: SingleChildScrollView(child: DaylistSlotsTiles())));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(_l(tester).daylistIntro), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('onboarding_pages: the welcome page shows its title', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: WelcomePage()));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(_l(tester).onboardingWelcomeTitle), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('jam_player: the Jam player shows the current item title', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    const item = JamItem(id: 1, ownerDeviceId: 'h', title: 'Jam Song', artist: 'Jam Artist', ext: 'mp3', durationMs: 180000);
    final state = JamUiState(
      phase: JamPhase.active,
      role: JamRole.host,
      jam: const JamState(version: 1, items: [item], currentIndex: 0, hostDeviceId: 'h', outputDeviceId: 'h'),
    );
    await h.pump(tester, Scaffold(body: JamPlayerView(state: state)), extraOverrides: [jamProvider.overrideWith(() => _FakeJam(state))]);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Jam Song'), findsWidgets);
    await h.dispose(tester);
  });

  testWidgets('playlist_sheet: «New playlist» opens the sheet', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => showPlaylistSheet(c), child: const Text('open')))),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(_l(tester).newPlaylist), findsWidgets);
    await h.dispose(tester);
  });
}
