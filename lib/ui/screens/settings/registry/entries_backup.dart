import '../auto_backup_tile.dart';
import '../backup_section.dart';
import 'settings_entry.dart';

final backupEntries = [
  SettingsEntry(
    id: 'B1',
    page: SettingsPage.backup,
    section: SettingsSection.backupCopy,
    title: (l) => l.autoBackup,
    builder: (_) => const AutoBackupTile(),
  ),
  SettingsEntry(
    id: 'B2',
    page: SettingsPage.backup,
    section: SettingsSection.backupCopy,
    title: (l) => l.backupCreate,
    builder: (_) => const BackupCreateTile(),
  ),
  SettingsEntry(
    id: 'B3',
    page: SettingsPage.backup,
    section: SettingsSection.backupCopy,
    title: (l) => l.backupRestore,
    builder: (_) => const BackupRestoreTile(),
  ),
  SettingsEntry(
    id: 'B4',
    page: SettingsPage.backup,
    section: SettingsSection.playlists,
    title: (l) => l.backupExportPlaylists,
    builder: (_) => const PlaylistExportTile(),
  ),
  SettingsEntry(
    id: 'B5',
    page: SettingsPage.backup,
    section: SettingsSection.playlists,
    title: (l) => l.backupImportPlaylists,
    builder: (_) => const PlaylistImportTile(),
  ),
  SettingsEntry(
    id: 'B6',
    page: SettingsPage.backup,
    section: SettingsSection.otherDevice,
    title: (l) => l.moveSection,
    builder: (_) => const MoveTile(),
  ),
];
