// Fase 256 against mockup B: value on the right of a single-choice row, section chips that follow the
// scroll, bottom bar labels that fit, the path of «Sposta tutto».

import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/settings/quality_tiles.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:codecore/ui/shell/bottom_bar.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void _view(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('a single choice shows its value on the right of the title', (t) async {
    _view(t, const Size(400, 800));
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: QualityTile()));
    final title = t.getRect(find.text('Qualità streaming'));
    final value = t.getRect(find.text('Alta'));
    expect(value.left, greaterThan(title.right));
    expect((value.center.dy - title.center.dy).abs(), lessThan(8));
    await h.dispose(t);
  });

  testWidgets('at 200 % the value goes under the title, with no overflow', (t) async {
    _view(t, const Size(360, 800));
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: QualityTile()), textScale: 2);
    final title = t.getRect(find.text('Qualità streaming'));
    final value = t.getRect(find.text('Alta'));
    expect(value.top, greaterThanOrEqualTo(title.bottom));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('the section chips follow the panel in view', (t) async {
    _view(t, const Size(400, 500));
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.appearance)));
    final semantics = t.ensureSemantics();
    Matcher selected(bool v) => isSemantics(isButton: true, isSelected: v);
    Finder chip(String label) => find.ancestor(of: find.text(label).first, matching: find.byType(InkWell));
    expect(t.getSemantics(chip('Tema e colori')), selected(true));
    final list = find.byType(SingleChildScrollView).last;
    await t.drag(list, const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.getSemantics(chip('Movimento')), selected(true));
    expect(t.getSemantics(chip('Tema e colori')), selected(false));
    await t.drag(list, const Offset(0, 2000));
    await t.pumpAndSettle();
    expect(t.getSemantics(chip('Tema e colori')), selected(true));
    semantics.dispose();
    await h.dispose(t);
  });

  testWidgets('over a gradient background the selected chip keeps a solid ink, and chips are 48 high', (t) async {
    _view(t, const Size(400, 800));
    final h = await Harness.create(t);
    await h.pump(
      t,
      Builder(
        builder: (c) => Theme(
          data: buildThemeFromColors(c.cc, false, pageBackdrop: true),
          child: const Scaffold(body: SettingsPageView(SettingsPage.appearance)),
        ),
      ),
    );
    final label = find.text('Tema e colori').first;
    final chip = find.ancestor(of: label, matching: find.byType(InkWell));
    final ink = t.widget<Text>(label).style!.color!;
    final fill = t.widget<Material>(find.ancestor(of: chip, matching: find.byType(Material)).first).color!;
    expect(ink.a, 1);
    expect(ink, isNot(fill));
    expect(t.getSize(chip).height, greaterThanOrEqualTo(48));
    expect(t.getSize(chip).width, greaterThanOrEqualTo(48));
    await h.dispose(t);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the four bottom bar labels are whole in every language at $scale', (t) async {
      _view(t, const Size(360, 800));
      for (final locale in AppLocalizations.supportedLocales) {
        final l = lookupAppLocalizations(locale);
        final labels = [l.navHome, l.navSearch, l.navLibrary, l.navSettings];
        final h = await Harness.create(t);
        await h.pump(
          t,
          Scaffold(
            bottomNavigationBar: ShellDock(
              items: [for (final label in labels) BottomBarItem(Icons.home, Icons.home, label)],
              selected: 0,
              onSelect: (_) {},
              showPlayer: false,
              showSearch: true,
            ),
          ),
          textScale: scale,
        );
        for (final label in labels) {
          final text = t.renderObject<RenderParagraph>(find.text(label));
          expect(text.didExceedMaxLines, isFalse, reason: '$locale: $label');
          expect(t.getRect(find.text(label)).width, lessThanOrEqualTo(360 / 4), reason: '$locale: $label');
        }
        final icons = find.byIcon(Icons.home);
        expect({for (var i = 0; i < 4; i++) t.getTopLeft(icons.at(i)).dy}, hasLength(1), reason: '$locale');
        expect(t.takeException(), isNull, reason: '$locale');
        await h.dispose(t);
      }
    });
  }

  test('«Sposta tutto» names the real path with the page names of each language', () {
    for (final Locale locale in AppLocalizations.supportedLocales) {
      final l = lookupAppLocalizations(locale);
      expect(
        l.movePinBody,
        contains('${l.navSettings}, ${l.settingsPageBackup}, ${l.moveSection}, ${l.moveSend}'),
        reason: '$locale',
      );
    }
  });
}
