import 'dart:async';
// Fase 253 (F-1590, F-1592, F-1594): the eight coloured backgrounds as drawn pictures.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:codecore/ui/screens/online/shared_page_parts.dart';
import 'package:codecore/core/theme/background_contrast.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/db/app_database.dart' show Track;
import 'package:codecore/providers/player_streams.dart' show currentTrackProvider, liveCurrentTrackProvider;
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/cover_tint.dart' show coverPaletteProvider;
import 'package:codecore/ui/theme/background_painters.dart';
import 'package:codecore/ui/theme/colored_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/temp_dir.dart';
import '../support/wait_until.dart';

/// The «suggerimenti» of the mockup.
const _presets = {
  'Tramonto': [Color(0xFFFF7A59), Color(0xFFFFC15E), Color(0xFFE0457B), Color(0xFF2B9EB3)],
  'Laguna': [Color(0xFF12B5A5), Color(0xFF3E8EDE), Color(0xFFF0647A), Color(0xFFF4B942)],
  'Bosco': [Color(0xFF2FBF71), Color(0xFFF2C94C), Color(0xFF18899B), Color(0xFFE86A4A)],
  'Lampone': [Color(0xFFE0457B), Color(0xFFFF9E7A), Color(0xFF7A2E8E), Color(0xFFF4D35E)],
  'Carta': [Color(0xFFE8D5B5), Color(0xFFB5C99A), Color(0xFFF2A07B), Color(0xFF8FB8DE)],
  'Brace': [Color(0xFFE5532D), Color(0xFFF2B48A), Color(0xFF2FA4B5), Color(0xFF7A1F3D)],
};

const _phone = Size(360, 800);

Future<Uint8List> _overPage(ui.Image image, Color page) async {
  final rec = ui.PictureRecorder();
  final size = Size(image.width.toDouble(), image.height.toDouble());
  Canvas(rec)
    ..drawRect(Offset.zero & size, Paint()..color = page)
    ..drawImage(image, Offset.zero, Paint());
  final picture = rec.endRecording();
  final flat = await picture.toImage(image.width, image.height);
  final data = await flat.toByteData(format: ui.ImageByteFormat.rawRgba);
  picture.dispose();
  flat.dispose();
  return data!.buffer.asUint8List();
}

void _expectReadable(Uint8List rgba, CcColors c, String what) {
  final worst = worstPixel(rgba, 0, c.textMuted, c.bg)!;
  for (final (name, token) in [
    ('muted', c.textMuted),
    ('text', c.text),
    ('accentText', c.accentText),
    ('accentSoft', c.accentSoft),
    ('error', c.error),
  ]) {
    expect(contrastRatio(token, worst), greaterThanOrEqualTo(4.5), reason: '$what $name on $worst');
  }
  expect(contrastRatio(c.accent, worst), greaterThanOrEqualTo(3), reason: '$what accent fill on $worst');
}

/// Four blocks of the preset, standing in for a cover.
Future<File> _coverFile(Directory dir, String name, List<Color> colors) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  for (var i = 0; i < 4; i++) {
    canvas.drawRect(Rect.fromLTWH(32.0 * (i % 2), 32.0 * (i ~/ 2), 32, 32), Paint()..color = colors[i]);
  }
  final image = await rec.endRecording().toImage(64, 64);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return File('${dir.path}/$name.png')..writeAsBytesSync(png!.buffer.asUint8List());
}

CcColors _resolved(AppThemeId base, ThemeBackground b) =>
    CustomTheme(id: 't', name: 'T', base: base, background: b).resolve();

const _mesh = ThemeBackground(
  kind: ThemeBackgroundKind.mesh,
  colors: [Color(0xFFFF7A59), Color(0xFF2B9EB3)],
);

/// The background where the app puts it: behind the navigator.
Widget _app(ThemeBackground b, {bool reduce = false, bool covered = false}) => MaterialApp(
  theme: ThemeData(extensions: const [CcColors.notte]),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: AppBackground(colors: _resolved(AppThemeId.notte, b), background: b, child: child!),
  ),
  home: CoversBackground(active: covered, child: const SizedBox.expand()),
);

List<ui.Image> _images(WidgetTester tester) =>
    [for (final w in tester.widgetList<RawImage>(find.byType(RawImage))) w.image!];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Track track(String cover) => Track(hiddenByFolder: false, excludeFromStats: false,
    saved: false, coverSource: 0, id: 1, path: '/m/$cover.mp3', title: cover, albumKey: 'k', durationMs: 1000,
    format: 'mp3', sizeBytes: 1, mtimeMs: 1, hasCover: true, coverKey: cover, isFavorite: false, enrichStatus: 0,
    userEdited: false, missing: false, ignored: false, kind: 0, addedAt: 1, playCount: 0,
  );

  // Paused or static the app passes `drift: false`: the cover must still follow the track (D-1560).
  for (final animated in [false, true]) {
    testWidgets('cover background ${animated ? 'animated while paused' : 'static'}: a track change updates it', (tester) async {
      final tracks = StreamController<Track?>();
      addTearDown(() => unawaited(tracks.close())); // a paused subscription never lets close() end
      final b = ThemeBackground(kind: ThemeBackgroundKind.cover, animated: animated);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentTrackProvider.overrideWith((ref) => tracks.stream),
            liveCurrentTrackProvider.overrideWith((ref) async* {
              yield ref.watch(currentTrackProvider).value;
            }),
            coverPaletteProvider.overrideWith((ref, key) async => [key == 'a' ? const Color(0xFFFF0000) : const Color(0xFF00FF00)]),
          ],
          child: MaterialApp(
            home: AppBackground(colors: _resolved(AppThemeId.notte, b), background: b, drift: false, child: const SizedBox.shrink()),
          ),
        ),
      );
      List<Color> shown() => tester.widget<ColoredBackground>(find.byType(ColoredBackground)).cover;
      for (final (cover, color) in [('a', const Color(0xFFFF0000)), ('b', const Color(0xFF00FF00))]) {
        tracks.add(track(cover));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(shown(), [color], reason: cover);
      }
      expect(driftingBackgrounds, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final kind in [ThemeBackgroundKind.mesh, ThemeBackgroundKind.blobs, ThemeBackgroundKind.waves, ThemeBackgroundKind.cover]) {
    for (final variant in [0, 1]) {
      test('${kind.name} ${variant == 0 ? 'A' : 'B'}: the text reads on every pixel of both pictures', () async {
        final dir = tempDir();
        for (final base in [AppThemeId.notte, AppThemeId.chiaro]) {
          for (final MapEntry(:key, :value) in _presets.entries) {
            final b = ThemeBackground(kind: kind, variant: variant, colors: value, animated: true, intensity: 1);
            final c = _resolved(base, b);
            final what = '${base.name} $key';
            if (kind == ThemeBackgroundKind.cover && variant == 1) {
              final (:min, :max) = channelLimits(c);
              final image = await renderPicture((
                path: (await _coverFile(dir, key, value)).path,
                pixels: (112, 248),
                sigma: kCoverBlur * kCoverScale,
                vivid: true,
                overlay: c.bg.withValues(alpha: 1 - b.intensity),
                min: min,
                max: max,
                squeeze: true,
              ), c.bg);
              _expectReadable(await _overPage(image!, c.bg), c, what);
              image.dispose();
              continue;
            }
            final painted = _phone * kBackgroundMargin;
            for (final t in [0.0, kBackgroundSecondTime]) {
              final image = renderBackground(
                kind: kind,
                variant: variant,
                colors: safeBackgroundColors(b, c, cover: value),
                base: c.bg,
                size: painted,
                pixels: backgroundPixels(kind, variant, painted, 1, kBackgroundMargin),
                t: t,
              );
              _expectReadable(await _overPage(image, c.bg), c, '$what t=$t');
              image.dispose();
            }
          }
        }
      });
    }
  }

  test('soft shapes are drawn small, the thin lines at the screen\'s width', () {
    final painted = const Size(392.7, 872.7) * kBackgroundMargin;
    (int, int) of(ThemeBackgroundKind k, int v) => backgroundPixels(k, v, painted, 2.75, kBackgroundMargin);
    expect(of(ThemeBackgroundKind.mesh, 0).$1, inInclusiveRange(180, 232));
    expect(of(ThemeBackgroundKind.waves, 1).$1, 1080);
    final desktop = backgroundPixels(ThemeBackgroundKind.waves, 1, const Size(3840, 2160), 1, 1);
    expect(desktop.$1 * desktop.$2, lessThanOrEqualTo(2610000));
  });

  testWidgets('without «animated» one picture and no ticker', (tester) async {
    await tester.pumpWidget(_app(_mesh));
    expect(_images(tester), hasLength(1));
    expect(driftingBackgrounds, 0);
    final first = _images(tester).single;
    await tester.pumpWidget(_app(_mesh));
    expect(_images(tester).single.isCloneOf(first), isTrue, reason: 'not drawn again at a rebuild');
  });

  testWidgets('animated: two pictures, never redrawn; still with reduced motion, in background or covered', (
    tester,
  ) async {
    final b = _mesh.copyWith(animated: true);
    await tester.pumpWidget(_app(b));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_images(tester), hasLength(2));
    expect(driftingBackgrounds, 1);
    expect(tester.binding.transientCallbackCount, 0, reason: 'a few steps a second, not every frame of the screen');
    final first = _images(tester).first;
    await tester.pump(const Duration(seconds: 5));
    expect(_images(tester).first.isCloneOf(first), isTrue);

    await tester.pumpWidget(_app(b, reduce: true));
    await tester.pump();
    expect(driftingBackgrounds, 0);
    await tester.pumpWidget(_app(b));
    expect(driftingBackgrounds, greaterThan(0));

    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(driftingBackgrounds, 0);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(driftingBackgrounds, greaterThan(0));

    await tester.pumpWidget(_app(b, covered: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(driftingBackgrounds, 0, reason: 'an opaque page hides it');
    await tester.pumpWidget(_app(b));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(driftingBackgrounds, greaterThan(0));

    await tester.pumpWidget(const SizedBox());
    expect(driftingBackgrounds, 0);
    expect(first.debugDisposed, isTrue);
  });

  testWidgets('a page that covers stops counting when offstage or under a see-through page', (tester) async {
    final b = _mesh.copyWith(animated: true);
    Widget app(bool tickers) => MaterialApp(
      builder: (context, child) => AppBackground(colors: _resolved(AppThemeId.notte, b), background: b, child: child!),
      home: TickerMode(enabled: tickers, child: const CoversBackground(active: true, child: SizedBox.expand())),
    );
    Future<void> frames() async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    await tester.pumpWidget(app(false));
    await frames();
    expect(driftingBackgrounds, greaterThan(0), reason: 'a hidden tab covers nothing');
    await tester.pumpWidget(app(true));
    await frames();
    expect(driftingBackgrounds, 0);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator)).push(
      MaterialPageRoute<void>(builder: (_) => const SizedBox.expand()),
    ));
    await frames();
    await frames();
    expect(driftingBackgrounds, greaterThan(0), reason: 'the covering page is offstage');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a shared page covers the background behind the app', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: SharedPageScaffold(title: 'x', slivers: [])),
    ));
    await tester.pump();
    expect(backgroundCovers.value, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(backgroundCovers.value, 0);
  });

  testWidgets('a new look replaces the pictures and frees the old ones; a resize too', (tester) async {
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_mesh));
    final first = _images(tester).single;
    await tester.pumpWidget(_app(_mesh.copyWith(variant: 1)));
    await tester.pumpAndSettle();
    final second = _images(tester).single;
    expect(second.isCloneOf(first), isFalse);
    expect(first.debugDisposed, isTrue);
    tester.view.physicalSize = const Size(5760, 3000);
    await tester.pumpAndSettle();
    final wide = _images(tester).single;
    expect(wide.width, greaterThan(wide.height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('new cover colours fade in over the old ones in 320 ms', (tester) async {
    const b = ThemeBackground(kind: ThemeBackgroundKind.cover);
    Widget of(List<Color> cover, {bool waiting = false}) => MaterialApp(
      home: ColoredBackground(
        colors: _resolved(AppThemeId.notte, b),
        background: b,
        cover: cover,
        waiting: waiting,
      ),
    );
    await tester.pumpWidget(of(const []));
    expect(find.byType(RawImage), findsNothing, reason: 'no track: the plain colour');
    await tester.pumpWidget(of(_presets['Bosco']!));
    await tester.pumpAndSettle();
    await tester.pumpWidget(of(const [], waiting: true));
    expect(find.byType(RawImage), findsOneWidget, reason: 'the old one stays while the next is read');
    await tester.pumpWidget(of(_presets['Brace']!));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RawImage), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('a new picture is shown within the limit; one that cannot be read leaves the colour', (tester) async {
    final dir = tempDir();
    final white = (await tester.runAsync(() => _coverFile(dir, 'white', List.filled(4, Colors.white))))!;
    ThemeBackground image(String path) =>
        ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: path, dim: 0, clamped: true);
    Future<void> show(String path, bool Function() done) async {
      await tester.pumpWidget(_app(image(path)));
      await pumpUntil(tester, done, reason: path);
    }

    await show(white.path, () => find.byType(RawImage).evaluate().isNotEmpty);
    final shown = _images(tester).single;
    final c = _resolved(AppThemeId.notte, image(white.path));
    await tester.runAsync(() async => _expectReadableMuted(await _overPage(shown, c.bg), c));
    // Back from a painted background to the same picture.
    await tester.pumpWidget(_app(_mesh));
    await tester.pump();
    await show(white.path, () => _images(tester).length == 1 && _images(tester).single.width == shown.width);
    await show('${dir.path}/gone.png', () => find.byType(RawImage).evaluate().isEmpty);
    expect(find.byType(RawImage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

void _expectReadableMuted(Uint8List rgba, CcColors c) =>
    expect(contrastRatio(c.textMuted, worstPixel(rgba, 0, c.textMuted, c.bg)!), greaterThanOrEqualTo(4.5));
