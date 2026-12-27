import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/ui/screens/home/home_row.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/widgets/section_header.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: buildThemeFromColors(CcColors.notte, false),
  home: Scaffold(body: Column(children: [child])),
);

void main() {
  testWidgets('shows the title and no action by default', (t) async {
    await t.pumpWidget(_app(const SectionHeader('Brani')));
    expect(find.text('Brani'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('the action label calls the callback', (t) async {
    var taps = 0;
    await t.pumpWidget(
      _app(SectionHeader('Brani', actionLabel: 'Tutti', onAction: () => taps++)),
    );
    await t.tap(find.text('Tutti'));
    expect(taps, 1);
  });

  testWidgets('the action does not change the header height', (t) async {
    await t.pumpWidget(_app(const SectionHeader('Brani')));
    final plain = t.getSize(find.byType(SectionHeader));
    await t.pumpWidget(
      _app(SectionHeader('Brani', actionLabel: 'Tutti', onAction: () {})),
    );
    expect(t.getSize(find.byType(SectionHeader)).height, plain.height);
  });

  testWidgets('only the title is a heading', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(_app(SectionHeader('Brani', actionLabel: 'Tutti', onAction: () {})));
    expect(t.getSemantics(find.text('Brani')), matchesSemantics(label: 'Brani', isHeader: true));
    expect(t.getSemantics(find.text('Tutti')).flagsCollection.isHeader, isFalse);
    semantics.dispose();
  });

  testWidgets('a page with three sections has three headings', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(CcColors.notte, false),
      home: const Scaffold(body: Column(children: [SectionHeader('Uno'), SectionHeader('Due'), SectionHeader('Tre')])),
    ));
    expect(find.semantics.byFlag(SemanticsFlag.isHeader), findsNWidgets(3));
    semantics.dispose();
  });

  testWidgets('48 dp at least, taller with large text', (t) async {
    await t.pumpWidget(_app(const SectionHeader('Brani')));
    expect(t.getSize(find.byType(SectionHeader)).height, 48);
    await t.pumpWidget(_app(const MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(2)),
      child: SizedBox(width: 200, child: SectionHeader('I tuoi podcast preferiti')),
    )));
    expect(t.takeException(), isNull);
    expect(t.getSize(find.byType(SectionHeader)).height, greaterThan(48));
  });

  for (final desktop in [false, true]) {
    testWidgets('HomeBlock: same space above and below (desktop=$desktop)', (
      t,
    ) async {
      debugIsDesktopOverride = desktop;
      addTearDown(() => debugIsDesktopOverride = null);
      await t.pumpWidget(_app(const HomeBlock(children: [SizedBox(height: 40)])));
      final block = t.getRect(find.byType(HomeBlock));
      final box = t.getRect(find.byType(Material).last);
      expect(box.top - block.top, block.bottom - box.bottom);
      expect((box.top - block.top) * 2, desktop ? 32 : 24);
    });
  }
}
