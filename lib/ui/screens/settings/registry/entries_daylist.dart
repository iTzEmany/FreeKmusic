import '../daylist_settings.dart';
import '../daylist_settings/daylist_measure_card.dart';
import 'settings_entry.dart';

final daylistEntries = [
  SettingsEntry(
    id: 'O25',
    page: SettingsPage.daylist,
    section: SettingsSection.daylistMeasure,
    title: (l) => l.measureCardTitle,
    builder: (_) => const DaylistMeasureCard(),
  ),
  SettingsEntry(
    id: 'O20',
    page: SettingsPage.daylist,
    section: SettingsSection.daylistSlots,
    title: (l) => l.daylistSlotsTitle,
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
