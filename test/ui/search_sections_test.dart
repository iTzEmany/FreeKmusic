// Fase 265 (265.3, 265.4): three buttons, one field per section, lite without Music.
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_shots/support/shot_harness.dart' show loadFonts;
import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/fake_ytm.dart';

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => pumpEventQueue(times: 100));
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<Harness> _search(WidgetTester t, {Size size = const Size(400, 900), double textScale = 1, List<Override> extra = const []}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 2);
  await h.pump(t, const SearchScreen(), textScale: textScale, extraOverrides: [
    youtubeServiceProvider.overrideWithValue(FakeYoutube()),
    ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
    ...extra,
  ]);
  await _settle(t);
  return h;
}

Finder _button(SearchSection s) => find.byKey(ValueKey('search-section-${s.name}'));
Finder _hint(String text) => find.widgetWithText(TextField, text);

Future<void> _go(WidgetTester t, SearchSection s) async {
  await t.tap(_button(s));
  await _settle(t);
}

const _music = 'Cerca o incolla un link', _podcast = 'Cerca un podcast per nome', _radio = 'Cerca una radio';

void main() {
  // Real glyph widths: whether the buttons stack depends on them.
  setUpAll(loadFonts);

  testWidgets('opens on Musica; each section keeps its own text and scroll', (t) async {
    final h = await _search(t);
    expect(_hint(_music), findsOneWidget);
    await t.drag(find.byKey(const ValueKey('genre-pop')), const Offset(0, -200));
    await _settle(t);
    final scrolled = t.getTopLeft(find.byKey(const ValueKey('genre-pop')));

    await _go(t, SearchSection.podcast);
    await t.enterText(_hint(_podcast), 'storia');
    await _go(t, SearchSection.radio);
    expect(t.widget<TextField>(_hint(_radio)).controller!.text, isEmpty);
    await _go(t, SearchSection.podcast);
    expect(find.text('storia'), findsOneWidget);
    await _go(t, SearchSection.music);
    expect(t.getTopLeft(find.byKey(const ValueKey('genre-pop'))), scrolled);
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  for (final reduced in [false, true]) {
    testWidgets('typing in Musica closes the buttons, an empty field brings them back${reduced ? ' (reduced motion)' : ''}', (t) async {
      if (reduced) {
        t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      final h = await _search(t);
      await t.enterText(_hint(_music), 'Song');
      await _settle(t);
      expect(_button(SearchSection.music), findsNothing);
      expect(find.byKey(const ValueKey('search-online-row')), findsOneWidget);
      await t.tap(find.byTooltip('Cancella ricerca'));
      await _settle(t);
      expect(_button(SearchSection.music), findsOneWidget);
      await h.dispose(t);
    }, skip: !kEnableYoutube);
  }

  testWidgets('without Music: Podcast and Radio only, open on Podcast', (t) async {
    final h = await _search(t, extra: [searchHasMusicProvider.overrideWithValue(false)]);
    expect(_button(SearchSection.music), findsNothing);
    expect(find.text(_music), findsNothing);
    expect(_hint(_podcast), findsOneWidget);
    await _go(t, SearchSection.radio);
    expect(_hint(_radio), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('on the computer the buttons and the field share a row, also while typing', (t) async {
    final h = await _search(t, size: const Size(1280, 800));
    await t.enterText(_hint(_music), 'Song');
    await _settle(t);
    final bar = t.getRect(_button(SearchSection.radio));
    final field = t.getRect(find.byType(TextField));
    expect(field.left, greaterThan(bar.right));
    expect((field.center.dy - bar.center.dy).abs(), lessThan(12));
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('at 200 % the buttons stack and nothing overflows', (t) async {
    final h = await _search(t, size: const Size(360, 800), textScale: 2);
    for (final s in SearchSection.values) {
      expect(t.getSize(_button(s)).height, greaterThanOrEqualTo(48));
    }
    expect(t.getRect(_button(SearchSection.podcast)).top, greaterThan(t.getRect(_button(SearchSection.music)).bottom));
    await _go(t, SearchSection.radio);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  Future<Harness> shell(WidgetTester t, Size size, double scale) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 2);
    await h.pump(t, const AppShell(), textScale: scale, extraOverrides: [
      youtubeServiceProvider.overrideWithValue(FakeYoutube()),
      ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
    ]);
    await _settle(t);
    ProviderScope.containerOf(t.element(find.byType(AppShell))).read(navIndexProvider.notifier).set(NavTab.search.index);
    await _settle(t);
    return h;
  }

  for (final (size, scale, keyboard) in const [
    (Size(740, 360), 1.0, 200.0),
    (Size(640, 360), 1.0, 200.0),
    (Size(360, 640), 2.0, 280.0),
    (Size(800, 360), 2.0, 200.0),
  ]) {
    testWidgets('keyboard up on $size x$scale: no overflow in any section', (t) async {
      debugIsDesktopOverride = false; // the on-screen keyboard is a phone's
      addTearDown(() => debugIsDesktopOverride = null);
      final h = await shell(t, size, scale);
      for (final s in [SearchSection.podcast, SearchSection.radio, SearchSection.music]) {
        t.view.resetViewInsets();
        await _settle(t);
        await t.ensureVisible(_button(s));
        await _go(t, s);
        t.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await _settle(t);
        expect(t.takeException(), isNull, reason: s.name);
      }
      await h.dispose(t);
    }, skip: !kEnableYoutube);
  }

  testWidgets('the keyboard switching the layout keeps text, focus and scroll', (t) async {
    debugIsDesktopOverride = false; // the on-screen keyboard is a phone's
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await shell(t, const Size(740, 560), 1);
    await t.drag(find.byKey(const ValueKey('genre-pop')), const Offset(0, -200));
    await _settle(t);
    double offset() => Scrollable.of(t.element(find.byKey(const ValueKey('genre-pop'), skipOffstage: false))).position.pixels;
    final scrolled = offset();
    await _go(t, SearchSection.podcast);
    await t.showKeyboard(_hint(_podcast));
    await t.enterText(_hint(_podcast), 'storia');
    await _settle(t);
    for (final keyboard in [250.0, 0.0]) {
      t.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await _settle(t);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'storia');
      expect(field.focusNode!.hasFocus, isTrue);
    }
    await _go(t, SearchSection.music);
    expect(offset(), scrolled);
    await h.dispose(t);
  }, skip: !kEnableYoutube);
}
