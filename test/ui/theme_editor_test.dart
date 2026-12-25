import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/custom_themes_providers.dart';
import 'package:codecore/ui/screens/settings/theme_background_editor.dart';
import 'package:codecore/ui/screens/settings/theme_editor_screen.dart';
import 'package:codecore/ui/screens/settings/theme_preview.dart';
import 'package:codecore/ui/screens/settings/theme_tiles.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/background_presets.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/color_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:path/path.dart' as p;

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 600)); // a page leaving takes a moment
}

/// Real I/O (files, the image codec) only moves while the test yields to the
/// real event loop, so wait in small steps until [done]. The budget is generous
/// (it is only spent on a loaded machine): a short one made this flaky.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Ends the page and lets the picture reads still running close their file: Windows does not delete an open one.
/// Each step of a read needs a turn of the real event loop and one of the test's.
Future<void> _closePictures(WidgetTester tester, Harness h) async {
  await h.dispose(tester);
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
}

Future<void> _back(WidgetTester tester) async {
  final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
  await tester.runAsync(nav.maybePop);
  await _settle(tester);
}

/// A page with a button that opens the editor, like the settings screen does.
class _Opener extends StatelessWidget {
  const _Opener(this.theme);

  final CustomTheme theme;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ThemeEditorScreen(initial: theme)),
            ),
            child: const Text('open'),
          ),
        ),
      );
}

const _theme = CustomTheme(id: 'sea', name: 'Mare');

void main() {
  late Harness h;

  Future<ProviderContainer> open(WidgetTester tester, {CustomTheme theme = _theme}) async {
    tester.view.physicalSize = const Size(500, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    await h.pump(tester, _Opener(theme));
    await tester.tap(find.text('open'));
    await _settle(tester);
    return ProviderScope.containerOf(tester.element(find.byType(ThemeEditorScreen)));
  }

  Finder saveButton() => find.descendant(of: find.byType(AppBar), matching: find.text('Salva'));
  Finder hexField() => find.descendant(of: find.byType(CcColorPicker), matching: find.byType(TextField));

  testWidgets('a simple theme asks for background, accent and text; advanced shows all twelve', (tester) async {
    await open(tester);
    for (final t in [CcToken.bg, CcToken.accent, CcToken.text]) {
      expect(find.byKey(ValueKey('token-${t.name}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('token-surface2')), findsNothing);
    await tester.tap(find.text('Avanzata'));
    await _settle(tester);
    for (final t in CcToken.values) {
      expect(find.byKey(ValueKey('token-${t.name}')), findsOneWidget, reason: t.name);
    }
    await h.dispose(tester);
  });

  testWidgets('«Parti da» and the mode switch come before the preview and the colour rows', (tester) async {
    await open(tester);
    final base = tester.getTopLeft(find.text('Parti da')).dy;
    expect(tester.getTopLeft(find.text('Semplice')).dy, lessThan(tester.getTopLeft(find.text('Anteprima')).dy));
    expect(base, lessThan(tester.getTopLeft(find.text('Anteprima')).dy));
    expect(base, lessThan(330), reason: 'above the fold of a 706 dp phone');
    await h.dispose(tester);
  });

  testWidgets('typing a colour changes the theme, saving stores it and makes it the one in use', (tester) async {
    final c = await open(tester);
    await tester.tap(find.byKey(const ValueKey('token-bg')));
    await _settle(tester);
    await tester.enterText(hexField(), '#10203F');
    await _settle(tester);
    expect(find.text('#10203F'), findsWidgets);

    await tester.tap(saveButton());
    await _settle(tester);
    final saved = c.read(customThemesProvider).byId('sea')!;
    expect(saved.overrides[CcToken.bg], const Color(0xFF10203F));
    expect(c.read(settingsProvider).theme, 'custom:sea');
    expect(find.byType(ThemeEditorScreen), findsNothing, reason: 'back on the page that opened it');
    expect(find.text('Tema salvato'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('nothing is stored until «Salva»; leaving with changes asks, without changes does not', (tester) async {
    final c = await open(tester);
    await _back(tester);
    expect(find.byType(ThemeEditorScreen), findsNothing, reason: 'no change: no question');

    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('token-accent')));
    await _settle(tester);
    await tester.enterText(hexField(), '#FF8800');
    await _settle(tester);
    await _back(tester);
    expect(find.text('Scartare le modifiche?'), findsOneWidget);
    await tester.tap(find.text('Scarta'));
    await _settle(tester);
    expect(find.byType(ThemeEditorScreen), findsNothing);
    expect(c.read(customThemesProvider).items, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('a colour set by hand can be taken back with its reset button', (tester) async {
    await open(tester, theme: _theme.withColor(CcToken.accent, const Color(0xFFFF8800)));
    final reset = find.descendant(
      of: find.byKey(const ValueKey('token-accent')),
      matching: find.byTooltip('Ripristina il colore'),
    );
    expect(reset, findsOneWidget);
    await tester.tap(reset);
    await _settle(tester);
    expect(reset, findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('token-accent')), matching: find.text('#A06BFF')), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('unreadable text is flagged and «Correggi» makes it readable', (tester) async {
    final bad = _theme.withColor(CcToken.text, const Color(0xFF07050D)); // text close to the dark bg
    await open(tester, theme: bad);
    final row = find.byKey(const ValueKey('contrast-Testo su sfondo'));
    expect(find.descendant(of: row, matching: find.textContaining('Poco leggibile')), findsOneWidget);
    await tester.tap(find.descendant(of: row, matching: find.text('Correggi')));
    await _settle(tester);
    expect(find.descendant(of: row, matching: find.textContaining('Poco leggibile')), findsNothing);
    expect(find.descendant(of: row, matching: find.text('Correggi')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('an empty name is saved as the editor title; a full list refuses a new theme', (tester) async {
    final c = await open(tester, theme: const CustomTheme(id: 'new', name: ''));
    for (var i = 0; i < kMaxCustomThemes; i++) {
      c.read(customThemesProvider.notifier).put(CustomTheme(id: 'x$i', name: 'x$i'));
    }
    await tester.tap(saveButton());
    await _settle(tester);
    expect(find.text('Hai già 20 temi: eliminane uno'), findsOneWidget);
    expect(find.byType(ThemeEditorScreen), findsOneWidget, reason: 'stays open so nothing is lost');
    c.read(customThemesProvider.notifier).remove('x0');
    await tester.tap(saveButton());
    await _settle(tester);
    expect(c.read(customThemesProvider).byId('new')!.name, 'Tema personalizzato');
    await h.dispose(tester);
  });

  group('background', () {
    Future<Uint8List> png(WidgetTester tester, int w, int h) async => (await tester.runAsync(() async {
          final rec = ui.PictureRecorder();
          ui.Canvas(rec).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..color = const Color(0xFFCC3300));
          final img = await rec.endRecording().toImage(w, h);
          return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        }))!;

    Future<(List<ThemeBackground>, Directory)> pumpEditor(
      WidgetTester tester, {
      ThemeBackground start = const ThemeBackground(),
      Future<File?> Function()? pick,
      Directory? dir,
    }) async {
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      h = await Harness.create(tester);
      final seen = <ThemeBackground>[];
      var current = start;
      await h.pump(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: ThemeBackgroundEditor(
                themeId: 'sea',
                colors: CcColors.notte,
                background: current,
                recent: const [],
                pickImage: pick,
                imageDir: () async => dir ?? Directory.systemTemp,
                onChanged: (b) {
                  seen.add(b);
                  setState(() => current = b);
                },
              ),
            ),
          ),
        ),
      );
      return (seen, Directory.systemTemp);
    }

    testWidgets('choosing a gradient gives it an end colour and an angle', (tester) async {
      final (seen, _) = await pumpEditor(tester);
      await tester.tap(find.text('Sfumatura'));
      await _settle(tester);
      expect(seen.last.kind, ThemeBackgroundKind.gradient);
      expect(seen.last.gradientEnd, CcColors.notte.heroBase);
      expect(find.byKey(const ValueKey('bg-gradient-end')), findsOneWidget);
      expect(find.text('Direzione'), findsOneWidget);
      expect(find.text('Scegli immagine…'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('a picture that cannot be read says so and changes nothing', (tester) async {
      final junk = File('${tempDir().path}/not-a-picture.png')..writeAsStringSync('this is text');
      final (seen, _) = await pumpEditor(
        tester,
        start: const ThemeBackground(kind: ThemeBackgroundKind.image),
        pick: () async => junk,
        dir: tempDir(),
      );
      await tester.tap(find.text('Scegli immagine…'));
      await _until(tester, () => find.text("Impossibile usare l’immagine. Scegline un’altra.").evaluate().isNotEmpty);
      expect(find.text("Impossibile usare l’immagine. Scegline un’altra."), findsOneWidget);
      expect(seen, isEmpty);
      await _closePictures(tester, h);
    });

    // The scaling itself is covered by test/services/theme/background_image_test.dart:
    // a small picture keeps this test quick on a loaded machine.
    testWidgets('a picture is copied in and becomes the background', (tester) async {
      final dir = tempDir();
      final src = File('${dir.path}/src.png')..writeAsBytesSync(await png(tester, 64, 36));
      final (seen, _) = await pumpEditor(
        tester,
        start: const ThemeBackground(kind: ThemeBackgroundKind.image),
        pick: () async => src,
        dir: Directory('${dir.path}/theme'),
      );
      await tester.tap(find.text('Scegli immagine…'));
      await _until(tester, () => seen.isNotEmpty);
      expect(seen.last.clamped, isTrue, reason: 'a new picture is held within the limit');
      final path = seen.last.imagePath!;
      expect(File(path).existsSync(), isTrue);
      expect(path, contains('bg-sea-'));
      expect(seen.last.isCustom, isTrue);
      expect(find.text('Oscuramento'), findsOneWidget);
      expect(find.text('Sfocatura'), findsOneWidget);
      expect(find.text('Rimuovi immagine'), findsOneWidget);
      await _closePictures(tester, h);
    });

    testWidgets('without a picture the sliders are not shown; the cover-tint switch is', (tester) async {
      await pumpEditor(tester, start: const ThemeBackground(kind: ThemeBackgroundKind.image));
      expect(find.text('Oscuramento'), findsNothing);
      expect(find.text('In riproduzione: tinta della copertina'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('plain colour has no extra controls', (tester) async {
      await pumpEditor(tester);
      expect(find.text('Direzione'), findsNothing);
      expect(find.text('Scegli immagine…'), findsNothing);
      expect(find.text('In riproduzione: tinta della copertina'), findsNothing);
      await h.dispose(tester);
    });

    Finder tile(ThemeBackgroundKind k) => find.byKey(ValueKey('bg-kind-${k.name}'));

    testWidgets('switching kinds keeps the colours and the picture, and drops an unknown kind', (tester) async {
      const colors = [Color(0xFF112233), Color(0xFF445566)];
      final (seen, _) = await pumpEditor(
        tester,
        start: const ThemeBackground(rawKind: 'hologram', colors: colors, imagePath: '/nowhere/bg.png', intensity: 0.5),
      );
      expect(tester.getSemantics(tile(ThemeBackgroundKind.solid)).flagsCollection.isSelected, ui.Tristate.isFalse);
      for (final k in [ThemeBackgroundKind.waves, ThemeBackgroundKind.gradient, ThemeBackgroundKind.cover, ThemeBackgroundKind.solid]) {
        await tester.tap(tile(k));
        await _settle(tester);
        expect(seen.last.kind, k);
        expect(seen.last.rawKind, isNull);
        expect(seen.last.colors, colors);
        expect(seen.last.imagePath, '/nowhere/bg.png');
        expect(tester.getSemantics(tile(k)).flagsCollection.isSelected, ui.Tristate.isTrue);
      }
      await h.dispose(tester);
    });

    testWidgets('colours: a suggestion, the swatch picker, add and remove; previews stay put meanwhile', (tester) async {
      final (seen, _) = await pumpEditor(tester);
      await tester.tap(tile(ThemeBackgroundKind.mesh));
      await _settle(tester);
      expect(seen.last.colors, hasLength(4), reason: 'a colour kind starts with a suggestion');
      ThemeBackground thumb() => tester
          .widget<AppBackground>(find.descendant(of: tile(ThemeBackgroundKind.blobs), matching: find.byType(AppBackground)))
          .background;
      final before = thumb();

      tester.widget<Slider>(find.byType(Slider)).onChanged!(0.4);
      await tester.pump();
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Sfondo animato')).onChanged!(true);
      await tester.pump();
      expect((seen.last.intensity, seen.last.animated), (0.4, true));
      expect(thumb(), before, reason: 'no repaint of the seven previews on a slider tick');

      await tester.tap(find.byKey(const ValueKey('bg-color-0')));
      await _settle(tester);
      await tester.enterText(find.descendant(of: find.byType(CcColorPicker), matching: find.byType(TextField)), '#102030');
      await tester.pump();
      expect(seen.last.colors.first, const Color(0xFF102030));
      expect(thumb(), before, reason: 'held while a colour is being picked');
      await tester.tap(find.byKey(const ValueKey('bg-color-0')));
      await _settle(tester);
      expect(thumb().colors.first, const Color(0xFF102030));

      await tester.tap(find.byTooltip('Togli un colore'));
      await _settle(tester);
      expect(seen.last.colors, hasLength(3));
      await tester.tap(find.byTooltip('Aggiungi un colore'));
      await _settle(tester);
      expect(seen.last.colors, hasLength(4));
      await tester.tap(find.text('Brace'));
      await _settle(tester);
      expect(seen.last.colors.first, const Color(0xFFE5532D));
      await h.dispose(tester);
    });
  });

  testWidgets('the adapted colours are shown next to the picked ones, with the intensity hint', (tester) async {
    await open(
      tester,
      theme: _theme.copyWith(
        background: const ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFF201030), Color(0xFFFFFF00)]),
      ),
    );
    expect(find.textContaining('Più bassa'), findsOneWidget);
    expect(find.text('Adattati per leggere bene'), findsOneWidget);
    expect(find.byKey(const ValueKey('adapted-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('adapted-0')), findsNothing, reason: 'within the limit: not listed');
    await h.dispose(tester);
  });

  testWidgets('the previews follow a colour added while a picker is open', (tester) async {
    await open(
      tester,
      theme: _theme.copyWith(
        background: const ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFFFF0000), Color(0xFF00FF00)]),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('bg-color-0')));
    await _settle(tester);
    await tester.tap(find.byTooltip('Aggiungi un colore'));
    await _settle(tester);
    final thumb = tester.widget<AppBackground>(
      find.descendant(of: find.byKey(const ValueKey('bg-kind-blobs')), matching: find.byType(AppBackground)),
    );
    expect(thumb.background.colors, hasLength(3));
    await h.dispose(tester);
  });

  for (final save in [false, true]) {
    testWidgets('a new picture then ${save ? '«Salva»: the old file goes' : 'discard: the saved file stays'}', (tester) async {
      final dir = tempDir();
      final src = File('${dir.path}/src.png');
      await tester.runAsync(() async {
        final rec = ui.PictureRecorder();
        ui.Canvas(rec).drawColor(const Color(0xFF203040), BlendMode.src);
        final img = await rec.endRecording().toImage(8, 8);
        src.writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        img.dispose();
      });
      final old = src.copySync('${dir.path}/bg-sea-1.png');
      final saved = _theme.copyWith(background: ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: old.path, blur: 0));
      tester.view.physicalSize = const Size(500, 4200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      h = await Harness.create(tester);
      await h.pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ThemeEditorScreen(initial: saved, pickImage: () async => src, imageDir: () async => dir),
              )),
              child: const Text('open'),
            ),
          ),
        ),
      );
      final c = ProviderScope.containerOf(tester.element(find.text('open')));
      c.read(customThemesProvider.notifier).put(saved);
      await tester.tap(find.text('open'));
      await _settle(tester);
      List<String> pictures() => [
        for (final f in dir.listSync())
          if (f.path.contains('bg-sea-') && !f.path.contains('-blur')) f.path,
      ];
      await tester.tap(find.text('Scegli immagine…'));
      // The button spins until the editor has taken the new picture.
      await _until(tester, () => pictures().length == 2 && find.byType(CircularProgressIndicator).evaluate().isEmpty);
      await _settle(tester);
      expect(old.existsSync(), isTrue, reason: 'nothing is saved yet');
      final fresh = pictures().singleWhere((f) => !p.equals(f, old.path)); // the listing says \ on Windows
      if (save) {
        await tester.tap(saveButton());
      } else {
        await _back(tester);
        await tester.tap(find.text('Scarta'));
      }
      await _settle(tester);
      await _until(tester, () => pictures().length == 1);
      expect(p.equals(pictures().single, save ? fresh : old.path), isTrue);
      await _closePictures(tester, h);
    });
  }

  test('the suggestions are those of the mockup', () {
    final mockup = File('docs/mockups/giro-natale/sfondi.html').readAsStringSync();
    final list = mockup.substring(mockup.indexOf('const PRESETS=['));
    final wanted = [
      for (final m in RegExp(r"c:\[([^\]]*)\]").allMatches(list.substring(0, list.indexOf('];'))))
        [for (final c in RegExp('#([0-9A-F]{6})').allMatches(m[1]!)) Color(0xFF000000 | int.parse(c[1]!, radix: 16))],
    ];
    expect([kPresetSunset, kPresetLagoon, kPresetForest, kPresetRaspberry, kPresetPaper, kPresetEmber], wanted);
  });

  testWidgets('the badge gives the contrast of the secondary text; «Sfondo animato» comes before «Intensità»', (tester) async {
    await open(
      tester,
      theme: _theme.copyWith(
        background: const ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFF101010), Color(0xFF0A1420)]),
      ),
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('contrast-ratio'))).data,
      matches(RegExp(r'^Testo secondario \d+,\d:1, leggibile$')),
    );
    expect(tester.getTopLeft(find.text('Sfondo animato')).dy, lessThan(tester.getTopLeft(find.text('Intensità')).dy));
    await h.dispose(tester);
  });

  testWidgets('a new picture survives a rebuild of the editor and the tidying below, then is saved', (tester) async {
    final support = tempDir();
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) async => support.path);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final src = File('${support.path}/src.png');
    await tester.runAsync(() async {
      final rec = ui.PictureRecorder();
      ui.Canvas(rec).drawColor(const Color(0xFF203040), BlendMode.src);
      final img = await rec.endRecording().toImage(8, 8);
      src.writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      img.dispose();
    });
    tester.view.physicalSize = const Size(500, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    // The settings page below, remounted as a change of layout would do.
    final tiles = ValueNotifier(0);
    addTearDown(tiles.dispose);
    await h.pump(
      tester,
      Scaffold(
        body: ValueListenableBuilder(
          valueListenable: tiles,
          builder: (context, n, _) => SingleChildScrollView(
            child: Column(children: [
              ThemeTiles(key: ValueKey(n)),
              ElevatedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ThemeEditorScreen(initial: _theme, pickImage: () async => src),
                )),
                child: const Text('open'),
              ),
            ]),
          ),
        ),
      ),
    );
    final c = ProviderScope.containerOf(tester.element(find.text('open')));
    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('bg-kind-image')));
    await _settle(tester);
    await tester.tap(find.text('Scegli immagine…'));
    final dir = Directory('${support.path}/theme');
    List<File> pictures() => dir.existsSync() ? dir.listSync().whereType<File>().toList() : [];
    await _until(tester, () => pictures().isNotEmpty && find.byType(CircularProgressIndicator).evaluate().isEmpty);
    tester.view.physicalSize = const Size(900, 4200);
    tiles.value = 1;
    // Time for the tidying to run, if it does.
    for (var i = 0; i < 4; i++) {
      await _settle(tester);
    }
    expect(pictures(), hasLength(1));
    await tester.tap(saveButton());
    await _settle(tester);
    final path = c.read(customThemesProvider).byId('sea')!.background.imagePath!;
    expect(File(path).existsSync(), isTrue);
    await _closePictures(tester, h);
  });

  testWidgets('every kind and both versions change the preview', (tester) async {
    await open(tester);
    ThemeBackground shown() => tester
        .widget<AppBackground>(find.descendant(of: find.byType(ThemePreview), matching: find.byType(AppBackground)))
        .background;
    const versions = {
      ThemeBackgroundKind.mesh: ['Morbido', 'A fasce'],
      ThemeBackgroundKind.blobs: ['Nuvole', 'Gocce'],
      ThemeBackgroundKind.waves: ['Strati', 'Linee di livello'],
      ThemeBackgroundKind.cover: ['Colori sfumati', 'Copertina sfocata'],
    };
    for (final k in ThemeBackgroundKind.values) {
      await tester.tap(find.byKey(ValueKey('bg-kind-${k.name}')));
      await _settle(tester);
      expect(shown().kind, k);
      for (final (i, name) in (versions[k] ?? const <String>[]).indexed.toList().reversed) {
        await tester.tap(find.text(name));
        await _settle(tester);
        expect(shown().variant, i, reason: name);
      }
    }
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('on a colour background a row keeps the picked colour and says it was adapted', (tester) async {
    final start = _theme
        .copyWith(background: const ThemeBackground(kind: ThemeBackgroundKind.mesh, colors: [Color(0xFFFFFFFF), Color(0xFFFFFF00)]))
        .withColor(CcToken.accent, const Color(0xFF400000));
    await open(tester, theme: start);
    await tester.tap(find.text('Avanzata'));
    await _settle(tester);
    Finder inRow(CcToken t, String text) =>
        find.descendant(of: find.byKey(ValueKey('token-${t.name}')), matching: find.textContaining(text));
    expect(inRow(CcToken.accent, '#400000, adattato'), findsOneWidget);
    expect(inRow(CcToken.textFaint, 'uguale al testo secondario'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('token-accent')));
    await _settle(tester);
    expect(tester.widget<CcColorPicker>(find.byType(CcColorPicker)).color, const Color(0xFF400000));
    expect(find.byKey(const ValueKey('colour-adapted')), findsOneWidget, reason: 'white was darkened on the preview');
    await _closePictures(tester, h);
  });

  for (final clamped in [false, true]) {
    testWidgets('a white picture ${clamped ? 'held within the limit is not measured' : 'of an old theme is flagged'}', (tester) async {
      final file = File('${tempDir().path}/white.png');
      await tester.runAsync(() async {
        final rec = ui.PictureRecorder();
        ui.Canvas(rec).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
        final img = await rec.endRecording().toImage(8, 8);
        file.writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        img.dispose();
      });
      await open(
        tester,
        theme: _theme.copyWith(
          background: ThemeBackground(kind: ThemeBackgroundKind.image, imagePath: file.path, dim: 0, clamped: clamped),
        ),
      );
      final warning = find.byKey(const ValueKey('low-contrast-warning'));
      // Real file reads: give them as long as the flagged case needs.
      await _until(tester, () => warning.evaluate().isNotEmpty || clamped);
      expect(warning, clamped ? findsNothing : findsOneWidget);
      await _closePictures(tester, h);
    });
  }

  testWidgets('360 dp at text ×2: every part of a colour background fits', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(
      tester,
      theme: _theme.copyWith(
        background: const ThemeBackground(kind: ThemeBackgroundKind.waves, colors: [Color(0xFFFF0000), Color(0xFF00FF00)]),
      ),
    );
    tester.view.physicalSize = const Size(360, 7000);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('bg-color-0')));
    await _settle(tester);
    expect(find.byType(CcColorPicker), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
