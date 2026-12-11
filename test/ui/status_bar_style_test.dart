import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/status_bar.dart';
import 'package:codecore/ui/widgets/cc_app_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final cases = {'light': CcColors.chiaro, 'dark': CcColors.notte};

  for (final e in cases.entries) {
    final colors = e.value;
    final icons = colors.isLight ? Brightness.dark : Brightness.light;

    testWidgets('${e.key}: root region and AppBar agree on the icons', (t) async {
      final theme = buildThemeFromColors(colors, false);
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (_, child) =>
              ThemedStatusBar(colors: colors, child: child!),
          // The lyrics screen case: transparent app bar over a backdrop.
          home: Scaffold(
            appBar: CcAppBar(
              title: 'x',
              backgroundColor: Colors.transparent,
            ),
          ),
        ),
      );
      final styles = t
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .map((r) => r.value.statusBarIconBrightness)
          .toList();
      expect(styles, isNotEmpty);
      expect(styles.toSet(), {icons});
      // The navigation bar is left to the system.
      for (final r in t.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      )) {
        expect(r.value.systemNavigationBarColor, isNull);
        expect(r.value.systemNavigationBarIconBrightness, isNull);
      }
    });
  }
}
