import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_info.dart';
import '../../../../providers/update_providers.dart';
import '../about_tiles.dart';
import '../log_export_tile.dart';
import '../report_issue_tile.dart';
import '../update_tiles.dart';
import 'settings_entry.dart';

/// The three update rows are empty while no release repository is configured.
bool _hasReleases(WidgetRef ref) => ref.watch(releaseRepoProvider).isNotEmpty;

final aboutEntries = [
  SettingsEntry(
    id: 'I6',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (l) => l.appVersion(kAppVersion),
    builder: (_) => const VersionTile(),
  ),
  SettingsEntry(
    id: 'I10',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (l) => l.whatsNewTile,
    shown: _hasReleases,
    builder: (_) => const WhatsNewTile(),
  ),
  SettingsEntry(
    id: 'I9',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (l) => l.updateCheck,
    shown: _hasReleases,
    builder: (_) => const UpdateCheckTile(),
  ),
  SettingsEntry(
    id: 'I11',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (l) => l.updateOnStart,
    shown: _hasReleases,
    builder: (_) => const UpdateOnStartTile(),
  ),
  SettingsEntry(
    id: 'I7',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (l) => l.licenses,
    builder: (_) => const LicensesTile(),
  ),
  SettingsEntry(
    id: 'I8',
    page: SettingsPage.about,
    section: SettingsSection.version,
    title: (_) => 'CC-CEDICT',
    builder: (_) => const CedictTile(),
  ),
  SettingsEntry(
    id: 'I12',
    page: SettingsPage.about,
    section: SettingsSection.help,
    title: (l) => l.exportLog,
    builder: (_) => const LogExportTile(),
  ),
  SettingsEntry(
    id: 'I13',
    page: SettingsPage.about,
    section: SettingsSection.help,
    title: (l) => l.reportIssue,
    builder: (_) => const ReportIssueTile(),
  ),
];
