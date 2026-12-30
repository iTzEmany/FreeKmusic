import '../../../core/platform.dart';
import '../app_settings.dart';
import '../pref_keys.dart';
import 'settings_reader.dart';

/// Look and feel, onboarding flags and the library view (D-739).
abstract final class AppearanceCodec {
  static AppSettings read(SettingsReader r, AppSettings a) => a.copyWith(
    theme: r.get<String>(PrefKeys.theme) ?? 'notte',
    accent: r.get<String>(PrefKeys.accent) ?? 'viola',
    fontScale: r.get<double>(PrefKeys.fontScale) ?? 1.0,
    compactMode: r.get<bool>(PrefKeys.compactMode) ?? false,
    reducedMotion: r.get<bool>(PrefKeys.reducedMotion) ?? false,
    spinCover: r.get<bool>(PrefKeys.spinCover) ?? false,
    playerBars: r.get<bool>(PrefKeys.playerBars) ?? isDesktop,
    blurredChrome: r.get<bool>(PrefKeys.blurredChrome) ?? false,
    language: r.get<String>(PrefKeys.language) ?? 'it',
    showUndoSnackbar: r.get<bool>(PrefKeys.showUndoSnackbar) ?? true,
    ytNoticeSeen: r.get<bool>(PrefKeys.ytNoticeSeen) ?? false,
    onboardingDone: r.get<bool>(PrefKeys.onboardingFinished) ?? false,
    iconFollow: r.enumOf(IconFollow.values, PrefKeys.iconFollow, IconFollow.ask),
  );

  static Map<String, Object?> encode(AppSettings s) => {
    PrefKeys.theme: s.theme,
    PrefKeys.accent: s.accent,
    PrefKeys.fontScale: s.fontScale,
    PrefKeys.compactMode: s.compactMode,
    PrefKeys.reducedMotion: s.reducedMotion,
    PrefKeys.spinCover: s.spinCover,
    PrefKeys.playerBars: s.playerBars,
    PrefKeys.blurredChrome: s.blurredChrome,
    PrefKeys.language: s.language,
    PrefKeys.showUndoSnackbar: s.showUndoSnackbar,
    PrefKeys.ytNoticeSeen: s.ytNoticeSeen,
    PrefKeys.onboardingFinished: s.onboardingDone,
    PrefKeys.iconFollow: s.iconFollow.name,
  };
}
