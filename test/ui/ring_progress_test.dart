import 'dart:math' as math;

import 'package:codecore/core/theme/palette.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/theme/cover_tint.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show durationProvider, positionProvider;
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/mini_player.dart';
import 'package:codecore/ui/widgets/ring_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

class _Arc {
  _Arc(this.start, this.sweep, this.color, this.width);
  final double start, sweep, width;
  final Color color;
}

/// Canvas that only records the arcs and circles the ring draws.
class _Rec implements Canvas {
  final arcs = <_Arc>[];
  final dots = <Offset>[];
  final radii = <double>[];
  final styles = <PaintingStyle>[];

  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) => arcs.add(_Arc(startAngle, sweepAngle, paint.color, paint.strokeWidth));

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    dots.add(c);
    radii.add(radius);
    styles.add(paint.style);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeController implements PlayerController {
  final seeks = <Duration>[];

  @override
  Future<void> seek(Duration position) async => seeks.add(position);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  test('progress is clamped and null without a duration', () {
    expect(
      ringProgress(const Duration(seconds: 30), const Duration(seconds: 60)),
      0.5,
    );
    expect(
      ringProgress(const Duration(seconds: 90), const Duration(seconds: 60)),
      1.0,
    );
    expect(ringProgress(Duration.zero, null), isNull);
    expect(ringProgress(const Duration(seconds: 5), Duration.zero), isNull);
  });

  test('while the duration is unknown only the thin track is painted, no filled ring', () {
    final c = _Rec();
    final position = ValueNotifier(Duration.zero);
    addTearDown(position.dispose);
    RingPainter(progress: null, position: position, arc: const Color(0xFFF44336), rest: const Color(0xFF9E9E9E), stroke: 2)
        .paint(c, const Size.square(52));
    expect(c.arcs.single.color.toARGB32(), 0xFF9E9E9E);
    expect(c.arcs.single.width, 1);
    expect(c.dots, isEmpty);
  });

  const start = -math.pi / 4 + (40 * math.pi / 180) / 2;
  const sweep = 2 * math.pi - 40 * math.pi / 180;
  const arcColor = Color(0xFFF44336), rest = Color(0xFF9E9E9E), pearl = Color(0xFFFFFFFF);

  // The player's ring and the mini player's.
  for (final (size, stroke, r, pearlR) in [(272.0, 3.0, 128.0, 3.75), (52.0, 2.0, 23.5, 2.5)]) {
    group('painter, $size dp', () {
      // Centre of the pearl to the end of a line: cap, a gap of one stroke, pearl.
      final gap = (stroke * 1.5 + pearlR) / r;

      _Rec paintAt(double? progress, {bool paused = false}) {
        final c = _Rec();
        RingPainter(progress: progress, arc: arcColor, rest: rest, pearl: pearl, paused: paused, stroke: stroke)
            .paint(c, Size.square(size));
        return c;
      }

      _Arc? of(_Rec c, Color color) => c.arcs.where((a) => a.color.toARGB32() == color.toARGB32()).firstOrNull;

      // The clear space between the line's round cap and the pearl.
      void expectClear(double angle) => expect(angle * r - stroke / 2 - pearlR, closeTo(stroke, 1e-9));

      test('no progress: the whole arc, no pearl', () {
        final c = paintAt(null);
        expect(c.arcs.single.start, closeTo(start, 1e-9));
        expect(c.arcs.single.sweep, closeTo(sweep, 1e-9));
        expect(c.arcs.single.color.toARGB32(), arcColor.toARGB32());
        expect(c.arcs.single.width, stroke);
        expect(c.dots, isEmpty);
      });

      for (final p in [0.0, 0.015, 0.03, 0.35, 0.99]) {
        test('at $p: thin rest, pearl detached on both sides', () {
          final c = paintAt(p);
          final tip = start + sweep * p;
          expect(c.dots.single.dx, closeTo(size / 2 + r * math.cos(tip), 1e-9));
          expect(c.dots.single.dy, closeTo(size / 2 + r * math.sin(tip), 1e-9));
          expect(c.radii.single, pearlR);
          final after = of(c, rest), before = of(c, arcColor);
          final left = start + sweep - tip - gap;
          if (left > 0) {
            expectClear(after!.start - tip);
            expect(after.start + after.sweep, closeTo(start + sweep, 1e-9));
            expect(after.width, stroke / 2);
          } else {
            expect(after, isNull);
          }
          if ((sweep * p - gap) * r >= 3) {
            expect(before!.start, closeTo(start, 1e-9));
            expectClear(tip - (before.start + before.sweep));
          } else {
            expect(before, isNull, reason: 'too short to be an arc');
          }
        });
      }

      test('paused: a hollow pearl', () {
        expect(paintAt(0.35, paused: true).styles.single, PaintingStyle.stroke);
        expect(paintAt(0.35).styles.single, PaintingStyle.fill);
      });
    });
  }

  test('the arc keeps 3:1 on every cover tint of every theme', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
    }

    final covers = [for (var h = 0; h < 360; h += 30) for (final v in [0.3, 1.0]) HSVColor.fromAHSV(1, h.toDouble(), 0.8, v).toColor()];
    for (final id in AppThemeId.values) {
      for (final accent in CcAccent.values) {
        final cc = buildPalette(id, accent);
        final pages = [cc.bg, for (final c in covers) heroTint(c, cc.heroBase, light: cc.isLight)];
        for (final page in pages) {
          expect(ratio(ringArcColor(cc, page), page), greaterThanOrEqualTo(3.0), reason: '${id.name} ${accent.name} $page');
        }
      }
    }
  });

  testWidgets('the mini-player shows the ring and no linear bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 3);
    await h.pump(tester, const AppShell());
    await tester.tap(find.text('Libreria'));
    await _settle(tester);
    await tester.tap(find.text('Tutti i brani'));
    await _settle(tester);
    await tester.tap(find.text('Song 1').first);
    await _settle(tester);
    expect(
      find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byType(RingProgress),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
    await h.dispose(tester);
  });

  group('seekable ring (full player)', () {
    final ctrl = _FakeController();
    Future<void> pump(
      WidgetTester tester, {
      bool seekable = true,
      Widget child = const SizedBox.expand(),
    }) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          playerControllerProvider.overrideWithValue(ctrl),
          positionProvider.overrideWith((_) => Stream.value(Duration.zero)),
          durationProvider.overrideWith(
            (_) => Stream.value(const Duration(seconds: 100)),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('it'),
          home: Center(
            child: RingProgress(
              size: 300,
              stroke: 12,
              seekable: seekable,
              child: child,
            ),
          ),
        ),
      ),
    );

    setUp(ctrl.seeks.clear);

    testWidgets('a tap on the cover goes through the ring', (tester) async {
      var taps = 0;
      await pump(
        tester,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.expand(),
        ),
      );
      await tester.tap(find.byType(RingProgress));
      expect(taps, 1);
    });

    testWidgets('dragging on the ring seeks to the position under the finger', (
      tester,
    ) async {
      await pump(tester);
      final c = tester.getCenter(find.byType(RingProgress));
      // Bottom of the ring band: 115 deg past the start of the 320 deg arc.
      final g = await tester.startGesture(c + const Offset(0, 139));
      await g.moveBy(const Offset(0, 4));
      expect(ctrl.seeks, isEmpty, reason: 'seek only on release');
      await g.up();
      expect(ctrl.seeks, hasLength(1));
      expect(ctrl.seeks.single.inMilliseconds / 1000, closeTo(36, 1.5));
    });

    testWidgets('a touch on the cover does not seek', (tester) async {
      await pump(tester);
      final c = tester.getCenter(find.byType(RingProgress));
      await tester.tapAt(c);
      expect(ctrl.seeks, isEmpty);
    });

    testWidgets('right arrow with focus seeks +5 s', (tester) async {
      await pump(tester);
      Focus.of(
        tester.element(
          find
              .descendant(
                of: find.byType(RingProgress),
                matching: find.byType(DecoratedBox),
              )
              .first,
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(ctrl.seeks.single, const Duration(seconds: 5));
    });

    testWidgets('screen readers get a slider with +/-5 s', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await tester.pump();
      final node = tester.getSemantics(
        find.bySemanticsLabel('Posizione nel brano'),
      );
      expect(node.value, '0:00 / 1:40');
      expect(node.increasedValue, '0:05');
      tester.semantics.increase(find.semantics.byLabel('Posizione nel brano'));
      expect(ctrl.seeks.single, const Duration(seconds: 5));
      handle.dispose();
    });
  });

  testWidgets('live turning off while mounted: the ring starts to follow the player',
      (tester) async {
    Widget ring({required bool live}) => ProviderScope(
      overrides: [
        positionProvider.overrideWith((_) => Stream.value(Duration.zero)),
        durationProvider.overrideWith(
          (_) => Stream.value(const Duration(seconds: 100)),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RingProgress(size: 100, live: live, child: const SizedBox.expand()),
      ),
    );
    await tester.pumpWidget(ring(live: true));
    await tester.pumpWidget(ring(live: false));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
