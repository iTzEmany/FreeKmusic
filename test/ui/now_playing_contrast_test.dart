// Phase 221: the first screen of the player (F-710), one progress indicator (F-1416, F-1407),
// its contrast (F-1415) and the Repeat state (F-706).
import 'dart:math';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart' show NpSeekRow;
import 'package:codecore/ui/widgets/seek_bar.dart';
import 'package:codecore/ui/widgets/track_art.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart' show Slider;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final l1 = _lum(a), l2 = _lum(b);
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  group('contrast on the player page', () {
    for (final id in AppThemeId.values) {
      for (final accent in CcAccent.values) {
        test('${id.name} + ${accent.name}', () {
          final c = buildPalette(id, accent);
          for (final page in [c.bg, c.heroBase]) {
            final track = Color.alphaBlend(c.npTrack, page);
            expect(_contrast(track, page), greaterThanOrEqualTo(3.0), reason: 'unplayed track on $page');
            expect(_contrast(c.npSecondary, page), greaterThanOrEqualTo(4.5), reason: 'secondary text on $page');
          }
        });
      }
    }
  });

  group('player first screen', () {
    late SemanticsHandle handle;
    setUp(() => handle = TestWidgetsFlutterBinding.ensureInitialized().ensureSemantics());
    tearDown(() => handle.dispose());

    Future<Harness> open(WidgetTester tester, {Size size = const Size(360, 706)}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 2);
      final rows = await tester.runAsync(() => h.db.select(h.db.tracks).get());
      await tester.runAsync(() => h.handler.playQueue([for (final t in rows!) QueueId(t.id)], 0));
      await h.pump(tester, const NowPlayingScreen());
      return h;
    }

    final edge = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_LyricsEdge');

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('phone 360x706, text x$scale: the lyrics edge peeks, no overflow', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await open(tester);
        expect(tester.takeException(), isNull);
        if (scale == 1.0) {
          expect(edge, findsOneWidget);
          expect(tester.getBottomLeft(edge).dy, 706);
        }
        await h.dispose(tester);
      });
    }

    // Small and landscape screens: the cover shrinks (ring floor 80 dp = cover 70, and the page scrolls when the controls do not fit); never an overflow.
    for (final (size, scale) in [
      (const Size(360, 520), 1.0),
      (const Size(360, 520), 2.0),
      (const Size(640, 360), 1.0),
      (const Size(640, 360), 2.0),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}, text x$scale: no overflow, cover >= 64 dp', (tester) async {
        debugIsDesktopOverride = false; // a phone: «Barre» off by default (D-1549)
        addTearDown(() => debugIsDesktopOverride = null);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await open(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(TrackArt).first).width, greaterThanOrEqualTo(64));
        await h.dispose(tester);
      });
    }

    testWidgets('desktop 1000x700: Testo is visible beside the player', (tester) async {
      final h = await open(tester, size: const Size(1000, 700));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(find.byType(LyricsPanel)).dy, lessThan(700));
      await h.dispose(tester);
    });

    testWidgets('one slider: the bar only, not the cover; the ring has no semantics', (tester) async {
      final h = await open(tester);
      expect(find.semantics.byLabel('Posizione nel brano').evaluate(), hasLength(1), reason: 'the ring no longer speaks');
      final bar = tester.getSemantics(find.descendant(of: find.byType(NpSeekRow), matching: find.byType(Slider)));
      final data = bar.getSemanticsData();
      expect(data.label, contains('Posizione nel brano'));
      expect(bar.rect.height, lessThan(80), reason: 'a bar, not the cover');
      expect(data.value, matches(RegExp(r'^\d+:\d\d / \d+:\d\d$')));
      expect(find.byType(SeekBar), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('Repeat announces its state', (tester) async {
      final h = await open(tester);
      // The tooltip is the node's announced text, as for the shuffle button.
      expect(tester.getSemantics(find.byTooltip('Ripeti: spenta')).tooltip, 'Ripeti: spenta');
      await tester.tap(find.byTooltip('Ripeti: spenta'));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(tester.getSemantics(find.byTooltip('Ripeti: tutto')).tooltip, 'Ripeti: tutto');
      await h.dispose(tester);
    });
  });
}
