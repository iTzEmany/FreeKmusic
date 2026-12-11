import 'package:flutter/widgets.dart' show Brightness, WidgetsBinding, WidgetsBindingObserver, WidgetsFlutterBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme.dart';
import '../../core/theme/cc_colors.dart';
import '../../providers/settings_providers.dart';
import '../../providers/custom_themes_providers.dart';

/// The colours in use: the theme setting, its accent and the user's themes.
final themeColorsProvider = Provider<CcColors>((ref) {
  final (theme, accent) = ref.watch(settingsProvider.select((s) => (s.theme, s.accent)));
  return resolveColors(
    theme,
    accent,
    ref.watch(customThemesProvider),
    ref.watch(platformBrightnessProvider),
  );
});

/// The system's light or dark setting, live («Sistema» theme).
class PlatformBrightnessNotifier extends Notifier<Brightness>
    with WidgetsBindingObserver {
  @override
  Brightness build() {
    final b = WidgetsFlutterBinding.ensureInitialized()..addObserver(this);
    ref.onDispose(() => b.removeObserver(this));
    return b.platformDispatcher.platformBrightness;
  }

  @override
  void didChangePlatformBrightness() =>
      state = WidgetsBinding.instance.platformDispatcher.platformBrightness;
}

final platformBrightnessProvider =
    NotifierProvider<PlatformBrightnessNotifier, Brightness>(
      PlatformBrightnessNotifier.new,
    );

/// The background of the theme in use (plain when it is not one of the user's).
final themeBackgroundProvider = Provider<ThemeBackground>((ref) {
  final id = customThemeIdOf(ref.watch(settingsProvider.select((s) => s.theme)));
  if (id == null) return const ThemeBackground();
  return ref.watch(customThemesProvider).byId(id)?.background ?? const ThemeBackground();
});
