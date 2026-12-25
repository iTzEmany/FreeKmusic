import '../shortcuts_tiles.dart';
import 'settings_entry.dart';

final shortcutsEntries = [
  SettingsEntry(
    id: 'S1',
    page: SettingsPage.shortcuts,
    section: SettingsSection.keyboard,
    platform: SettingsPlatform.desktop,
    title: (l) => l.settingsPageShortcuts,
    builder: (_) => const ShortcutsTiles(),
  ),
];
