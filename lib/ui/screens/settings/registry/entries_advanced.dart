import '../../../../core/app_info.dart';
import '../about_tiles.dart';
import '../log_export_tile.dart';
import '../report_issue_tile.dart';
import '../update_tiles.dart';
import 'settings_entry.dart';

final advancedEntries = [
  SettingsEntry(
    id: 'I6',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (l) => l.appVersion(kAppVersion),
    builder: (_) => const VersionTile(),
  ),
  SettingsEntry(
    id: 'I10',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (l) => l.whatsNewTile,
    builder: (_) => const WhatsNewTile(),
  ),
  SettingsEntry(
    id: 'I9',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (l) => l.updateCheck,
    builder: (_) => const UpdateCheckTile(),
  ),
  SettingsEntry(
    id: 'I11',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (l) => l.updateOnStart,
    builder: (_) => const UpdateOnStartTile(),
  ),
  SettingsEntry(
    id: 'I7',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (l) => l.licenses,
    builder: (_) => const LicensesTile(),
  ),
  SettingsEntry(
    id: 'I8',
    page: SettingsPage.advanced,
    section: SettingsSection.version,
    title: (_) => 'CC-CEDICT',
    builder: (_) => const CedictTile(),
  ),
  SettingsEntry(
    id: 'I12',
    page: SettingsPage.advanced,
    section: SettingsSection.help,
    title: (l) => l.exportLog,
    builder: (_) => const LogExportTile(),
  ),
  SettingsEntry(
    id: 'I13',
    page: SettingsPage.advanced,
    section: SettingsSection.help,
    title: (l) => l.reportIssue,
    builder: (_) => const ReportIssueTile(),
  ),
];
