import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/youtube/online_results_sections.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('search source chips: every label has the same size, however narrow the row (F-713)', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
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
    expect(find.byType(FittedBox), findsNothing);
    final sizes = {
      for (final t in ['Tutte', 'YouTube Music', 'YouTube'])
        tester.widget<Text>(find.text(t)).style?.fontSize ?? 0,
    };
    expect(sizes.length, 1);
    expect(tester.getSize(find.text('YouTube Music')).height, tester.getSize(find.text('Tutte')).height);
  });
}
