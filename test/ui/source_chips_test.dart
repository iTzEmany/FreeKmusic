import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/youtube/online_results_sections.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildThemeFromColors(CcColors.notte, false),
    locale: const Locale('it'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SourceFilterChips(filter: SourceFilter.all, onPick: (_) {})),
  ));
  await tester.pump();
}

void main() {
  testWidgets('360 dp: chips on one row, every label at the theme font size (F-713)', (tester) async {
    await _pump(tester, 360);
    expect(find.byType(FittedBox), findsNothing);
    final labels = ['Tutte', 'YouTube Music', 'YouTube'];
    final themeSize = Theme.of(tester.element(find.text('Tutte'))).textTheme.labelLarge!.fontSize!;
    for (final t in labels) {
      final rp = tester.renderObject<RenderParagraph>(find.text(t));
      expect(rp.text.style?.fontSize, themeSize, reason: t);
      expect(rp.size.height, lessThan(themeSize * 2), reason: '$t is on one line');
    }
    expect({for (final t in labels) tester.getTopLeft(find.text(t)).dy}.length, 1);
  });

  testWidgets('320 dp: the row scrolls when it overflows', (tester) async {
    await _pump(tester, 320);
    final scroll = find.byType(SingleChildScrollView);
    expect(tester.state<ScrollableState>(find.descendant(of: scroll, matching: find.byType(Scrollable))).position.maxScrollExtent, greaterThan(0));
    final tutte = tester.getTopLeft(find.text('Tutte')).dy;
    expect(tester.getTopLeft(find.text('YouTube Music')).dy, tutte);
  });
}
