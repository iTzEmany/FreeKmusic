import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/theme_providers.dart' show wallpaperSelectedProvider;
import '../../../theme/app_theme.dart';
import '../../../../providers/custom_themes_providers.dart';
import '../../../../providers/settings_providers.dart';
import '../appearance_tiles.dart';
import '../icon_follow_tile.dart';
import '../theme_tiles.dart';
import 'settings_entry.dart';

final appearanceEntries = [
  SettingsEntry(
    id: 'A1',
    page: SettingsPage.appearance,
    section: SettingsSection.themeColors,
    title: (l) => l.settingsTheme,
    builder: (_) => const ThemeChoiceTile(),
  ),
  SettingsEntry(
    id: 'A5',
    page: SettingsPage.appearance,
    section: SettingsSection.themeColors,
    title: (l) => l.settingsAccent,
    // A custom or wallpaper theme in use brings its own accent.
    shown: (ref) {
      if (ref.watch(wallpaperSelectedProvider)) return false;
      final id = customThemeIdOf(ref.watch(settingsProvider.select((s) => s.theme)));
      return id == null || ref.watch(customThemesProvider).byId(id) == null;
    },
    builder: (_) => const AccentTile(),
  ),
  SettingsEntry(
    id: 'A8',
    page: SettingsPage.appearance,
    section: SettingsSection.textLanguage,
    title: (l) => l.settingsTextSize,
    builder: (_) => const TextSizeTile(),
  ),
  SettingsEntry(
    id: 'A12',
    page: SettingsPage.appearance,
    section: SettingsSection.textLanguage,
    title: (l) => l.settingsLanguage,
    builder: (_) => const LanguageTile(),
  ),
  SettingsEntry(
    id: 'A10',
    page: SettingsPage.appearance,
    section: SettingsSection.motion,
    title: (l) => l.settingsReducedMotion,
    builder: (_) => const ReducedMotionTile(),
  ),
  SettingsEntry(
    id: 'A11',
    page: SettingsPage.appearance,
    section: SettingsSection.motion,
    title: (l) => l.settingsSpinCover,
    builder: (_) => const SpinCoverTile(),
  ),
  SettingsEntry(
    id: 'A13',
    page: SettingsPage.appearance,
    section: SettingsSection.motion,
    title: (l) => l.settingsPlayerBars,
    builder: (_) => const PlayerBarsTile(),
  ),
  SettingsEntry(
    id: 'A6',
    page: SettingsPage.appearance,
    section: SettingsSection.barsIcon,
    advanced: SettingsAdvanced.av1,
    title: (l) => l.blurredChrome,
    builder: (_) => const BlurredChromeTile(),
  ),
  SettingsEntry(
    id: 'A7',
    page: SettingsPage.appearance,
    section: SettingsSection.barsIcon,
    advanced: SettingsAdvanced.av1,
    platform: SettingsPlatform.android,
    title: (l) => l.iconFollowTitle,
    builder: (_) => const IconFollowTile(),
  ),
  SettingsEntry(
    id: 'A9',
    page: SettingsPage.appearance,
    section: SettingsSection.lists,
    advanced: SettingsAdvanced.av1,
    title: (l) => l.settingsCompact,
    builder: (_) => const CompactModeTile(),
  ),
  SettingsEntry(
    id: 'A2',
    page: SettingsPage.appearance,
    section: SettingsSection.myThemes,
    advanced: SettingsAdvanced.av1,
    title: (l) => l.themeNew,
    builder: (_) => const NewThemeTile(),
  ),
  SettingsEntry(
    id: 'A3',
    page: SettingsPage.appearance,
    section: SettingsSection.myThemes,
    advanced: SettingsAdvanced.av1,
    title: (l) => l.themeEditorTitle,
    shown: (ref) {
      final id = customThemeIdOf(ref.watch(settingsProvider.select((s) => s.theme)));
      return id != null && ref.watch(customThemesProvider).byId(id) != null;
    },
    builder: (_) => const ThemeActionsTile(),
  ),
  SettingsEntry(
    id: 'A4',
    page: SettingsPage.appearance,
    section: SettingsSection.myThemes,
    advanced: SettingsAdvanced.av1,
    title: (l) => l.themeImport,
    builder: (_) => const ThemeImportTile(),
  ),
];
