import 'entries_advanced.dart';
import 'entries_appearance.dart';
import 'entries_backup.dart';
import 'entries_daylist.dart';
import 'entries_library.dart';
import 'entries_network.dart';
import 'entries_online.dart';
import 'entries_playback.dart';
import 'entries_shortcuts.dart';
import 'settings_entry.dart';

export 'settings_entry.dart';

/// Every row of the settings, in the order of the pages and of their sections. No screen imports
/// this yet: one that does pulls the registry into the big import cycle (test/architecture ratchet).
final List<SettingsEntry> settingsEntries = [
  ...appearanceEntries,
  ...playbackEntries,
  ...libraryEntries,
  ...onlineEntries,
  ...daylistEntries,
  ...networkEntries,
  ...backupEntries,
  ...advancedEntries,
  ...shortcutsEntries,
];

/// The entries of [page], or of one of its «Altre opzioni» screens, that exist on this device.
List<SettingsEntry> visibleEntries(SettingsPage page, SettingsAdvanced? advanced, SettingsContext ctx) => [
  for (final e in settingsEntries)
    if (e.page == page && e.advanced == advanced && e.visibleIn(ctx)) e,
];
