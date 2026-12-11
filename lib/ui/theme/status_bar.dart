import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/cc_colors.dart';

/// Status bar icons contrasting with the theme: dark on light themes, light on dark ones (F-701).
SystemUiOverlayStyle ccOverlayStyle(CcColors c) => SystemUiOverlayStyle(
  // Status fields only: the navigation bar keeps whatever the system draws.
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: c.isLight ? Brightness.dark : Brightness.light,
  statusBarBrightness: c.isLight ? Brightness.light : Brightness.dark,
);

/// App-wide default style. Screens that draw an AppBar get the same style from `appBarTheme`,
/// so no screen leaves the opposite style behind after it is closed.
class ThemedStatusBar extends StatelessWidget {
  const ThemedStatusBar({super.key, required this.colors, required this.child});

  final CcColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: ccOverlayStyle(colors),
    child: child,
  );
}
