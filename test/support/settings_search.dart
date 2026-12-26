import 'package:codecore/core/platform.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/providers/karaoke_providers.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

/// The settings on a phone (Android) or on a computer, with the search field.
Future<Harness> pumpSettings(
  WidgetTester t, {
  Size size = const Size(400, 900),
  int tracks = 0,
  double textScale = 1,
  bool reducedMotion = false,
  CcColors colors = CcColors.notte,
  Widget Function(Widget screen)? wrap,
  List<Override> overrides = const [],
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  debugIsDesktopOverride = size.width >= 840;
  debugIsAndroidOverride = size.width < 840;
  addTearDown(() {
    t.view.reset();
    debugIsDesktopOverride = null;
    debugIsAndroidOverride = null;
  });
  final h = await Harness.create(t, tracks: tracks);
  // On the platform, so that the pushed pages see it too.
  if (reducedMotion) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  const screen = Scaffold(body: SettingsScreen());
  await h.pump(
    t,
    wrap?.call(screen) ?? screen,
    textScale: textScale,
    colors: colors,
    // The karaoke row of Riproduzione (Android) would open the stream cache.
    extraOverrides: [separationServiceProvider.overrideWithValue(null), ...overrides],
  );
  return h;
}

Finder searchResult(String id) => find.byKey(ValueKey('settings-result-$id'));

Future<void> searchFor(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await t.pumpAndSettle();
}
