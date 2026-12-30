import 'package:codecore/core/audio/queue_id.dart';
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show durationProvider, positionProvider;
import 'package:codecore/ui/widgets/track_art.dart';
import 'package:codecore/ui/screens/library/artist_screen.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/context_menu.dart' show MenuAction;
import 'package:codecore/ui/widgets/motion.dart';
import 'package:codecore/ui/widgets/quality_tag.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/cover_backdrop.dart';
import 'package:codecore/ui/widgets/ring_progress.dart';
import 'package:codecore/ui/widgets/seek_bar.dart';
import 'package:codecore/ui/widgets/speed_button.dart';
import 'package:codecore/core/theme/custom_theme.dart';
import 'package:codecore/ui/theme/theme_providers.dart';
import 'package:codecore/ui/theme/colored_background.dart' show driftingBackgrounds;
import 'package:codecore/ui/theme/theme_background.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:drift/drift.dart' show Value;
import 'package:codecore/ui/widgets/marquee_text.dart';
import 'package:codecore/data/repositories/track_kinds.dart' show kStreamKind;
import 'package:codecore/ui/screens/car/car_mode_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/providers/karaoke_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import '../support/app_harness.dart';
import '../support/mark_finder.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

class _SeekSpy implements PlayerController {
  _SeekSpy(this.seeks);

  final List<Duration> seeks;

  @override
  Future<void> seek(Duration position) async => seeks.add(position);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets('now playing: context, heart in the title row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    final ids = rows!.map((t) => t.id).toList();
    await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
    await h.pump(tester, const NowPlayingScreen());
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Artist'), findsWidgets);
    expect(markIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.queue_music_rounded), findsOneWidget);
    expect(
      tester
          .widget<RingProgress>(
            find.descendant(
              of: find.byType(NowPlayingScreen),
              matching: find.byType(RingProgress),
            ),
          )
          .seekable,
      // The ring is decoration; the bar is the one slider (F-1416).
      isFalse,
    );
    // 59.5: the bar is back between the two times; the quality tag and the
    // speed sit below it, centred (the ring keeps its gap).
    final bar = tester.getRect(find.byType(SeekBar));
    expect(
      tester.getCenter(find.text('0:00').first).dy,
      closeTo(bar.center.dy, 1),
    );
    expect(tester.getCenter(find.text('0:00').first).dx, lessThan(bar.left));
    expect(
      tester.getCenter(find.byType(QualityTag)).dy,
      greaterThan(bar.bottom - 8),
    );
    final chips = tester
        .getRect(find.byType(QualityTag))
        .expandToInclude(tester.getRect(find.byType(SpeedButton)));
    expect(chips.center.dx, closeTo(200, 1));
    // Without a context the header just says «In riproduzione».
    expect(find.text('In riproduzione'), findsOneWidget);
    await h.dispose(tester);
  });

  Future<Harness> openKaraokePlayer(WidgetTester tester,
      {required bool voice, bool bypass = false}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen(), extraOverrides: [
      if (voice) karaokeButtonVisibleProvider.overrideWithValue(true),
      if (bypass) karaokeBypassProvider.overrideWithValue(true),
    ]);
    return h;
  }

  testWidgets('desktop at 900 px: player and cards fit without overflow', (tester) async {
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen(desktop: true));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('karaoke: no microphone where there is no separation engine', (tester) async {
    final h = await openKaraokePlayer(tester, voice: false);
    expect(find.byTooltip('Karaoke'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('karaoke: the microphone opens the sheet with the switch',
      (tester) async {
    final sem0 = tester.ensureSemantics();
    final h = await openKaraokePlayer(tester, voice: true);
    await tester.tap(find.byTooltip('Karaoke'));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text('Voce'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    final ctx = tester.element(find.byType(Switch));
    expect(ProviderScope.containerOf(ctx).read(karaokeProvider).on, isTrue);
    sem0.dispose();
    await h.dispose(tester);
  });

  testWidgets('karaoke: switching on keeps the sheet open, with no lyrics page and no «Rete» node',
      (tester) async {
    final sem0 = tester.ensureSemantics();
    final h = await openKaraokePlayer(tester, voice: true);
    await tester.runAsync(() => h.db.update(h.db.tracks).write(
        const TracksCompanion(lyricsSynced: Value('[00:01.00]ciao'))));
    await tester.tap(find.byTooltip('Karaoke'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byType(LyricsPanel), findsNothing);
    // The barrier read «Rete» (Flutter's Italian scrimLabel): it says «Chiudi».
    expect(find.bySemanticsLabel('Rete'), findsNothing);
    expect(find.bySemanticsLabel('Chiudi'), findsWidgets);
    sem0.dispose();
    await h.dispose(tester);
  });

  testWidgets('karaoke: TalkBack reads the microphone as «Karaoke» with its on/off state',
      (tester) async {
    final sem0 = tester.ensureSemantics();
    final h = await openKaraokePlayer(tester, voice: true);
    mic() => tester.getSemantics(find.byTooltip('Karaoke'));
    expect(mic(), isSemantics(label: 'Karaoke', hasToggledState: true, isToggled: false));
    final c = ProviderScope.containerOf(tester.element(find.byTooltip('Karaoke')));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(karaokeOn: true));
    await tester.pump();
    expect(mic(), isSemantics(label: 'Karaoke', hasToggledState: true, isToggled: true));
    sem0.dispose();
    await h.dispose(tester);
  });

  testWidgets('karaoke: on an episode or radio the microphone looks off and the sheet says why',
      (tester) async {
    final h = await openKaraokePlayer(tester, voice: true, bypass: true);
    final c = ProviderScope.containerOf(tester.element(find.byTooltip('Karaoke')));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(karaokeOn: true));
    await tester.pump();
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Karaoke'));
    await tester.pumpAndSettle();
    expect(find.text('Spento su episodi e radio'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a long title scrolls on one line (D-486)', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final longTitle = 'A very long title ' * 20;
    final h = await Harness.create(tester, tracks: 1);
    await tester.runAsync(
      () => h.db
          .update(h.db.tracks)
          .write(TracksCompanion(title: Value(longTitle))),
    );
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    await _settle(tester);
    expect(find.widgetWithText(MarqueeText, longTitle), findsOneWidget);
    expect(tester.widget<Text>(find.text(longTitle)).softWrap, isFalse);
    await h.dispose(tester);
  });

  testWidgets('play context shows the album name', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    h.handler.setPlayContext(PlayContextKind.album.index, 'Album 0');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('In riproduzione da'), findsOneWidget);
    expect(find.text('Album 0'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('tap on the artist opens the artist page in the Library', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const AppShell());
    await _settle(tester);
    // Open Now Playing from the mini-player (tap on the title).
    await tester.tap(find.text('Song 0').last);
    await _settle(tester);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await tester.tap(find.text('Artist').last);
    await tester.pump(const Duration(milliseconds: 50));
    await _settle(tester);
    expect(find.byType(NowPlayingScreen), findsNothing);
    expect(find.byType(ArtistDetailScreen), findsOneWidget);
    // The artist page sits in the Library tab: bar + mini-player remain.
    expect(find.text('Libreria'), findsWidgets);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the now playing cover sits in a ring', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    expect(
      find.descendant(
        of: find.byType(NowPlayingScreen),
        matching: find.byType(RingProgress),
      ),
      findsOneWidget,
    );
    expect(find.byType(SpinWhilePlaying), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the player background is one flat tint when the option is on', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    final scaffold = tester.widget<Scaffold>(
      find
          .descendant(
            of: find.byType(NowPlayingScreen),
            matching: find.byType(Scaffold),
          )
          .first,
    );
    // No cover: the tint falls back to heroBase.
    expect(scaffold.backgroundColor, CcColors.notte.heroBase);
    expect(find.byType(CoverBackdrop), findsNothing);
    await h.dispose(tester);
  });

  for (final (name, background, expected) in [
    ('a simple theme: bg', const ThemeBackground(coverBackdrop: false), CcColors.notte.bg),
    (
      'a background of its own: see-through, so it shows',
      const ThemeBackground(
        kind: ThemeBackgroundKind.mesh,
        colors: [Color(0xFFFF7A59), Color(0xFF2B9EB3)],
        coverBackdrop: false,
      ),
      Colors.transparent,
    ),
  ]) {
  testWidgets('the player background with the tint off, $name', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(
      tester,
      const NowPlayingScreen(),
      extraOverrides: [
        themeBackgroundProvider.overrideWithValue(background),
      ],
    );
    final scaffold = tester.widget<Scaffold>(
      find
          .descendant(
            of: find.byType(NowPlayingScreen),
            matching: find.byType(Scaffold),
          )
          .first,
    );
    expect(scaffold.backgroundColor, expected);
    await h.dispose(tester);
  });
  }

  group('seek ring on the screen', () {
    final seeks = <Duration>[];
    setUp(seeks.clear);

    Future<(Harness, Offset, double)> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
      await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
      await h.pump(
        tester,
        const NowPlayingScreen(),
        extraOverrides: [
          playerControllerProvider.overrideWithValue(_SeekSpy(seeks)),
          positionProvider.overrideWith((_) => Stream.value(Duration.zero)),
          durationProvider.overrideWith(
            (_) => Stream.value(const Duration(seconds: 100)),
          ),
        ],
      );
      final ring = find.descendant(
        of: find.byType(NowPlayingScreen),
        matching: find.byType(RingProgress),
      );
      final size = tester.getSize(ring).width;
      return (
        h,
        tester.getCenter(ring),
        RingProgress.innerSize(size, stroke: CcDims.playerRingStroke) / 2,
      );
    }

    testWidgets('a drag just inside the cover edge does not seek', (
      tester,
    ) async {
      final (h, c, coverR) = await open(tester);
      final g = await tester.startGesture(c + Offset(0, coverR - 8));
      // A first move to cross the touch slop, then the ones that count.
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, 30));
      await tester.pump();
      final shift = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(NowPlayingScreen),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .map((w) => w.transform?.getTranslation().y ?? 0)
          .fold(0.0, (a, b) => a + b);
      expect(shift, greaterThan(0), reason: 'the sheet drag took it');
      await g.up();
      expect(seeks, isEmpty);
      await h.dispose(tester);
    });
  });

  testWidgets(
    'reduce motion: the player opens without growing and the cover does not spin',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.reset);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final h = await Harness.create(tester, tracks: 2);
      final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
      await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
      await h.pump(tester, const AppShell());
      await _settle(tester);
      await tester.tap(find.text('Song 0').last);
      await tester.pump();
      expect(find.byType(NowPlayingScreen), findsOneWidget);
      // The grow clip is an ancestor of the page, not a descendant.
      expect(
        find.byWidgetPredicate((w) => w is ClipRRect && w.clipper != null),
        findsNothing,
      );
      final route = ModalRoute.of(
        tester.element(find.byType(NowPlayingScreen)),
      )!;
      expect(
        route.animation!.status,
        AnimationStatus.completed,
        reason: 'the route settled in one frame',
      );
      expect(
        find.descendant(
          of: find.byType(SpinWhilePlaying),
          matching: find.byType(RotationTransition),
        ),
        findsNothing,
      );
      await h.dispose(tester);
    },
  );

  testWidgets('a see-through player paints the app background itself while it opens and closes', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    const background = ThemeBackground(
      kind: ThemeBackgroundKind.mesh,
      colors: [Color(0xFFFF7A59), Color(0xFF2B9EB3)],
      animated: true,
      coverBackdrop: false,
    );
    const screen = ValueKey('screen');
    await h.pump(
      tester,
      // The app's background, with a page below that is red where the player has nothing.
      RepaintBoundary(
        key: screen,
        child: AppBackground(
          colors: CcColors.notte,
          background: background,
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const Align(
                alignment: Alignment.bottomLeft,
                child: SizedBox(width: 8, height: 8, child: ColoredBox(color: Color(0xFFFF0000))),
              ),
            ),
          ),
        ),
      ),
      extraOverrides: [themeBackgroundProvider.overrideWithValue(background)],
    );
    Future<List<int>> pixels() async => (await tester.runAsync(() async {
      final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(screen)).toImage();
      final data = (await image.toByteData())!;
      image.dispose();
      return [for (final (x, y) in [(3, 3), (3, 896), (396, 896)]) data.getUint32((y * 400 + x) * 4)];
    }))!;
    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
    // No fade: what shows is exactly what the player paints.
    unawaited(nav.push(PageRouteBuilder<void>(
      transitionDuration: const Duration(seconds: 1),
      reverseTransitionDuration: const Duration(seconds: 1),
      pageBuilder: (_, _, _) => const NowPlayingScreen(),
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ThemeBackdrop), findsOneWidget);
    final opening = await pixels();
    expect(opening[1], isNot(0xFF0000FF), reason: 'the page below is hidden');
    // One still picture while the player moves: the drift waits for it, on the copy and behind.
    final copy = find.byType(ThemeBackdrop);
    expect(find.descendant(of: copy, matching: find.byType(RawImage)), findsOneWidget);
    final behind = find.descendant(of: find.byType(AppBackground), matching: find.byType(RawImage)).first;
    Matrix4 phase() => tester.renderObject(behind).getTransformTo(null);
    final still = phase();
    await tester.pump(const Duration(milliseconds: 300));
    expect(phase(), still, reason: 'no step during the transition');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(ThemeBackdrop), findsNothing);
    expect(phase(), still, reason: 'the first settled frame is the still one');
    await tester.pump(const Duration(seconds: 2));
    expect(phase(), isNot(still), reason: 'the drift runs once settled');
    final settled = await pixels();
    final ticking = tester.binding.transientCallbackCount;
    nav.pop();
    // No time passes: the animation is in the same phase.
    await tester.pump();
    expect(find.byType(ThemeBackdrop), findsOneWidget);
    expect(await pixels(), settled, reason: 'nothing changes at the hand-over');
    expect(tester.binding.transientCallbackCount, lessThanOrEqualTo(ticking + 1), reason: 'only the route: no second controller');
    expect(driftingBackgrounds, 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect((await pixels())[1], isNot(0xFF0000FF));
    await tester.pump(const Duration(seconds: 1));
    await h.dispose(tester);
  });

  testWidgets('the player grows out of the dock', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const AppShell());
    await _settle(tester);
    await tester.tap(find.text('Song 0').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final clip = tester.widget<ClipRRect>(
      find.byWidgetPredicate((w) => w is ClipRRect && w.clipper != null),
    );
    final rrect = clip.clipper!.getClip(const Size(400, 900));
    expect(rrect.height, lessThan(900));
    expect(rrect.top, greaterThan(300), reason: 'still near the dock');
    await _settle(tester);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await h.dispose(tester);
  });

  Future<Harness> openPlayer(WidgetTester tester, {bool? desktop}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, NowPlayingScreen(desktop: desktop));
    return h;
  }

  testWidgets('desktop window: linear bar with times (F-111); the cover is round at every width (D-1548)', (tester) async {
    final h = await openPlayer(tester, desktop: true);
    expect(find.byType(RingProgress), findsOneWidget, reason: '400 px wide: still the phone layout');
    await h.dispose(tester);
    tester.view.physicalSize = const Size(1440, 900);
    final w = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => w.db.select(w.db.tracks).get());
    await tester.runAsync(() => w.handler.playQueue([QueueId(rows!.first.id)], 0));
    await w.pump(tester, const NowPlayingScreen(desktop: true));
    final cover = find.descendant(of: find.byType(NowPlayingScreen), matching: find.byType(RingProgress));
    expect(cover, findsOneWidget);
    final size = tester.getSize(cover).width;
    expect(tester.widget<TrackArt>(find.descendant(of: cover, matching: find.byType(TrackArt))).radius, RingProgress.innerSize(size, stroke: CcDims.playerRingStroke) / 2);
    expect(find.byType(SeekBar), findsOneWidget);
    expect(find.byType(SeekTime), findsWidgets);
    await w.dispose(tester);
  });

  testWidgets('symmetry: the top-bar title sits at the screen centre', (
    tester,
  ) async {
    // Mobile: only more on the right, back alone on the left.
    final h = await openPlayer(tester, desktop: false);
    expect(tester.getCenter(find.text('In riproduzione')).dx, closeTo(200, 1));
    await h.dispose(tester);
  });

  testWidgets('D-732: car mode is in the ⋮ menu, not in view; devices, timer and queue stay in view', (
    tester,
  ) async {
    final h = await openPlayer(tester, desktop: false);
    expect(find.byIcon(Icons.directions_car_outlined), findsNothing);
    expect(find.text('Dispositivi'), findsOneWidget);
    expect(find.byKey(const Key('np-sleep-chip')), findsOneWidget);
    expect(find.text('Coda'), findsOneWidget);
    await tester.tap(find.byTooltip('Altre azioni'));
    await _settle(tester);
    expect(find.text('Modalità in auto'), findsOneWidget);
    await tester.tap(find.text('Modalità in auto'));
    await _settle(tester);
    expect(find.byType(CarModeScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('desktop: the ⋮ of the player opens the pointer menu under the button, not the phone sheet', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen(desktop: true));
    // The player's comes first; the docked lyrics panel has its own.
    final button = tester.getRect(find.byTooltip('Altre azioni').first);
    await tester.tap(find.byTooltip('Altre azioni').first);
    await _settle(tester);
    expect(find.byType(PopupMenuItem<MenuAction>), findsWidgets);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Modalità in auto'), findsNothing, reason: 'car mode is a phone entry');
    final menu = tester.getRect(find.byType(PopupMenuItem<MenuAction>).first);
    expect(menu.top, greaterThanOrEqualTo(button.bottom - 1));
    expect(menu.right, lessThanOrEqualTo(button.right + 1), reason: 'opens from the button leftwards, inside the window');
    await h.dispose(tester);
  });

  testWidgets('the heart is there for a streamed track too and favourites it', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final row = (await tester.runAsync(() async {
      final r = await h.db.select(h.db.tracks).getSingle();
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(r.id))).write(
        const TracksCompanion(kind: Value(kStreamKind)),
      );
      return r;
    }))!;
    await tester.runAsync(() => h.handler.playQueue([QueueId(row.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    await tester.tap(find.byTooltip('Aggiungi ai preferiti'));
    await _settle(tester);
    final after = await tester.runAsync(
      () => (h.db.select(h.db.tracks)..where((t) => t.id.equals(row.id))).getSingle(),
    );
    expect(after!.isFavorite, isTrue);
    await h.dispose(tester);
  });

  testWidgets(
    'symmetry: the quality tag does not move when the total toggles',
    (tester) async {
      final h = await openPlayer(tester);
      final before = tester.getCenter(find.byType(QualityTag)).dx;
      // Elapsed and total are both 0:00 here; the total is the last one.
      await tester.tap(find.text('0:00').last);
      await tester.pump();
      expect(find.text('-0:00'), findsOneWidget);
      expect(
        tester.getCenter(find.byType(QualityTag)).dx,
        closeTo(before, 0.5),
      );
      await h.dispose(tester);
    },
  );

  testWidgets('symmetry: the sleep chip sits at the centre of the bottom row', (
    tester,
  ) async {
    final h = await openPlayer(tester);
    expect(find.text('Dispositivi'), findsOneWidget);
    expect(find.text('Coda'), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const Key('np-sleep-chip'))).dx,
      closeTo(200, 1),
    );
    await h.dispose(tester);
  });

  testWidgets(
    'symmetry: the title mirrors the heart and lines up with the track',
    (tester) async {
      final h = await openPlayer(tester);
      final left = tester.getTopLeft(find.text('Song 0')).dx;
      expect(
        400 - tester.getTopRight(find.byType(HeartIcon)).dx,
        closeTo(left, 1),
      );
      // Same edge as the elapsed time below the seek bar.
      expect(tester.getTopLeft(find.text('0:00').first).dx, closeTo(left, 1));
      await h.dispose(tester);
    },
  );

  testWidgets('wide layout: player and panels form one centred group', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(
      () => h.handler.playQueue([for (final i in rows!.map((t) => t.id).toList()) QueueId(i)], 0),
    );
    await h.pump(tester, const NowPlayingScreen());
    final cards = tester.getRect(find.byType(PanelShell));
    final slider = tester.getRect(find.byType(NpSeekRow));
    // The panels end as far from the right edge as the player starts from the left.
    expect(slider.left, closeTo(1600 - cards.right, 1));
    await h.dispose(tester);
  });

  testWidgets('desktop volume row shows the percentage', (tester) async {
    final h = await openPlayer(tester);
    ProviderScope.containerOf(tester.element(find.byType(NowPlayingScreen)))
        .read(volumeProvider.notifier)
        .set(0.7);
    await tester.pump();
    expect(find.text('70%'), findsOneWidget);
    // Mute button and percentage have the same width: the slider is centred.
    expect(tester.getCenter(find.byType(Slider).last).dx, closeTo(200, 1));
    await h.dispose(tester);
    // Linux: the desktop theme shrink-wraps the mute button.
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('the big heart favourites the song and «Annulla» puts it back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(tester, const NowPlayingScreen());
    Future<bool> favorite() async => (await tester.runAsync(
      () => (h.db.select(h.db.tracks)..where((r) => r.id.equals(rows!.first.id))).getSingle(),
    ))!.isFavorite;
    await tester.tap(find.byTooltip('Aggiungi ai preferiti'));
    await _settle(tester);
    expect(await favorite(), isTrue);
    expect(find.text('Aggiunto ai preferiti'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(await favorite(), isFalse);
    expect(find.byTooltip('Aggiungi ai preferiti'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('desktop: Esc closes the full-screen player', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 1);
    final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
    await tester.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen(desktop: true)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(NowPlayingScreen), findsNothing);
    await h.dispose(tester);
  });
}
