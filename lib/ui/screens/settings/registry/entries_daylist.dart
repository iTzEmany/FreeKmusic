import '../daylist_settings.dart';
import 'settings_entry.dart';

final daylistEntries = [
  SettingsEntry(
    id: 'O20',
    page: SettingsPage.daylist,
    section: SettingsSection.daylistSlots,
    title: (l) => l.settingsPageDaylist,
    builder: (_) => const DaylistSlotsTiles(),
  ),
  SettingsEntry(
    id: 'O21',
    page: SettingsPage.daylist,
    section: SettingsSection.daylistMore,
    advanced: SettingsAdvanced.avd,
    title: (l) => l.daylistMoodTable,
    builder: (_) => const DaylistMoodTile(),
  ),
  SettingsEntry(
    id: 'O22',
    page: SettingsPage.daylist,
    section: SettingsSection.daylistMore,
    advanced: SettingsAdvanced.avd,
    title: (l) => l.daylistResetAll,
    builder: (_) => const DaylistResetTile(),
  ),
];
