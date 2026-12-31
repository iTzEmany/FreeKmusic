// D-1560: paused (or hidden) nothing keeps asking for frames, whatever runs in the background.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/providers/spectrum_providers.dart';
import 'package:codecore/core/theme/theme_background_model.dart';
import 'package:codecore/ui/theme/colored_background.dart' show driftingBackgrounds;
import 'package:codecore/ui/theme/theme_background.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/activity_button.dart';
import 'package:codecore/ui/widgets/marquee_text.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

// A completion that runs for hours, with no fraction to show.
const _busy = ActivityState([ActivityItem(kind: ActivityKind.radio, key: 'busy', name: null)], []);

final _longTitle = 'A very long title ' * 20;

Future<Harness> _open(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 1);
  await t.runAsync(() => h.db.update(h.db.tracks).write(TracksCompanion(title: Value(_longTitle))));
  final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
  await t.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
  await h.pump(t, screen, extraOverrides: [
    activityProvider.overrideWithValue(_busy),
    // No analysis ends in a test: its wave is a short wait, not what is checked here.
    spectrumStatusProvider.overrideWith((ref, id) => SpectrumStatus.failed),
  ]);
  await pumpUntil(t, () => find.byType(MarqueeText).evaluate().isNotEmpty, reason: 'the player shows the track');
  await t.pump(const Duration(seconds: 1));
  return h;
}

void _show(WidgetTester t) {
  if (t.binding.lifecycleState != AppLifecycleState.hidden) return;
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

/// Lets every finite animation end (the last pass of a very long title takes minutes), then nothing may be left asking for frames.
Future<void> _expectStill(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(minutes: 5));
  }
  expect(t.binding.transientCallbackCount, 0);
  expect(t.binding.hasScheduledFrame, isFalse);
}

void main() {
  testWidgets('an animated background holds still while nothing plays', (t) async {
    const background = ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFFFF7A59), Color(0xFF2B9EB3)], animated: true);
    Widget app(bool drift) => MaterialApp(
      home: AppBackground(colors: CcColors.notte, background: background, drift: drift, child: const SizedBox.shrink()),
    );
    await t.pumpWidget(app(false));
    await t.pump();
    expect(driftingBackgrounds, 0);
    await t.pumpWidget(app(true));
    expect(driftingBackgrounds, 1);
    await t.pumpWidget(app(false));
    expect(driftingBackgrounds, 0);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final (name, screen) in [('the shell', const AppShell()), ('the full player', const NowPlayingScreen())]) {
    testWidgets('paused on $name with work in progress: no frames', (t) async {
      final h = await _open(t, screen);
      if (screen is AppShell) expect(find.byType(ActivityButton), findsWidgets);
      await t.runAsync(h.handler.pause);
      await t.pump();
      await _expectStill(t);
      await h.dispose(t);
    });

    testWidgets('hidden while playing on $name: no frames, and it resumes', (t) async {
      final h = await _open(t, screen);
      // The engine channel fills in the states between, a direct call does not.
      addTearDown(() => _show(t));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      // Nothing is drawn any more: what was asked before the signal is the last frame.
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(t.binding.hasScheduledFrame, isFalse);
      _show(t);
      expect(t.binding.hasScheduledFrame, isTrue);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.binding.transientCallbackCount, greaterThan(0), reason: 'the title scrolls again');
      await h.dispose(t);
    });
  }
}
