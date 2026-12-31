import 'package:flutter/widgets.dart' show Brightness, WidgetsBinding, WidgetsBindingObserver, WidgetsFlutterBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme.dart';
import '../../core/theme/cc_colors.dart';
import '../../providers/settings_providers.dart';
import '../../providers/custom_themes_providers.dart';
import '../../providers/wallpaper_theme_providers.dart';
import '../../core/theme/wallpaper_theme.dart';

/// «Sfondo del PC» is in use: chosen, and on a system that has it (elsewhere its value reads as Notte).
final wallpaperSelectedProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider.select((s) => s.theme)) == kWallpaperTheme &&
      ref.watch(wallpaperThemeFileProvider) != null,
);

/// The colours in use: the theme setting, its accent, the user's themes and the wallpaper file.
final themeColorsProvider = Provider<CcColors>((ref) {
  final (theme, accent) = ref.watch(settingsProvider.select((s) => (s.theme, s.accent)));
  if (ref.watch(wallpaperSelectedProvider)) {
    return ref.watch(wallpaperThemeProvider.select((w) => w.colors)) ?? CcColors.notte;
  }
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
