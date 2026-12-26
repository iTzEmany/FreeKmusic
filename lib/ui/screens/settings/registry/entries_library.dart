import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/settings_providers.dart';
import '../../../../providers/library_providers.dart';
import '../../../../providers/permission_providers.dart';
import '../../library/app_trash_tile.dart';
import '../advanced_section.dart';
import '../cleanup_tiles.dart';
import '../library_tiles.dart';
import '../offline_tiles.dart';
import '../quality_tiles.dart';
import '../stream_cache_tile.dart';
import '../tag_write_tiles.dart';
import 'settings_entry.dart';

final libraryEntries = [
  SettingsEntry(
    id: 'L1',
    page: SettingsPage.library,
    section: SettingsSection.folders,
    platform: SettingsPlatform.android,
    title: (l) => l.audioPermissionTitle,
    shown: (ref) => !ref.watch(audioPermissionProvider),
    builder: (_) => const AudioPermissionTile(),
  ),
  SettingsEntry(
    id: 'L2',
    page: SettingsPage.library,
    section: SettingsSection.folders,
    title: (l) => l.folders,
    shown: (ref) => ref.watch(foldersProvider).value?.isNotEmpty ?? false,
    builder: (_) => const ScannedFoldersTile(),
  ),
  SettingsEntry(
    id: 'L3',
    page: SettingsPage.library,
    section: SettingsSection.folders,
    title: (l) => l.addFolder,
    builder: (_) => const AddFolderTile(),
  ),
  SettingsEntry(
    id: 'L4',
    page: SettingsPage.library,
    section: SettingsSection.folders,
    title: (l) => l.rescanNow,
    builder: (_) => const RescanTile(),
  ),
  SettingsEntry(
    id: 'L5',
    page: SettingsPage.library,
    section: SettingsSection.streaming,
    full: true,
    title: (l) => l.storageWhere,
    builder: (_) => const StorageModeTile(),
  ),
  SettingsEntry(
    id: 'L6',
    page: SettingsPage.library,
    section: SettingsSection.streaming,
    title: (l) => l.streamCacheTitle,
    builder: (_) => const StreamCacheTile(),
  ),
  SettingsEntry(
    id: 'L12',
    page: SettingsPage.library,
    section: SettingsSection.streaming,
    title: (l) => l.qualityStream,
    builder: (_) => const QualityTile(),
  ),
  SettingsEntry(
    id: 'L13',
    page: SettingsPage.library,
    section: SettingsSection.spaceChecks,
    title: (l) => l.freeSpaceTitle,
    builder: (_) => const FreeSpaceTile(),
  ),
  SettingsEntry(
    id: 'L14',
    page: SettingsPage.library,
    section: SettingsSection.spaceChecks,
    title: (l) => l.lcheckTitle,
    builder: (_) => const LibraryCheckTile(),
  ),
  SettingsEntry(
    id: 'L19',
    page: SettingsPage.library,
    section: SettingsSection.spaceChecks,
    title: (l) => l.trashTitle,
    builder: (_) => const AppTrashTile(),
  ),
  SettingsEntry(
    id: 'L15',
    page: SettingsPage.library,
    section: SettingsSection.files,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.hiddenTracksTitle,
    builder: (_) => const HiddenTracksTile(),
  ),
  SettingsEntry(
    id: 'L16',
    page: SettingsPage.library,
    section: SettingsSection.files,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.writeTagsToFiles,
    builder: (_) => const WriteTagsTile(),
  ),
  SettingsEntry(
    id: 'L17',
    page: SettingsPage.library,
    section: SettingsSection.files,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.writeTagsAfterDownload,
    builder: (_) => const WriteTagsAfterDownloadTile(),
  ),
  SettingsEntry(
    id: 'L18',
    page: SettingsPage.library,
    section: SettingsSection.files,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.tagBackupsTitle,
    builder: (_) => const TagBackupsTile(),
  ),
  SettingsEntry(
    id: 'I2',
    page: SettingsPage.library,
    section: SettingsSection.importing,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.importSureThreshold,
    builder: (_) => const ImportThresholdTile(sure: true),
  ),
  SettingsEntry(
    id: 'I3',
    page: SettingsPage.library,
    section: SettingsSection.importing,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.importReviewThreshold,
    builder: (_) => const ImportThresholdTile(sure: false),
  ),
  SettingsEntry(
    id: 'I4',
    page: SettingsPage.library,
    section: SettingsSection.importing,
    advanced: SettingsAdvanced.av3,
    title: (l) => l.importThresholdsReset,
    builder: (_) => const ImportThresholdsResetTile(),
  ),
  SettingsEntry(
    id: 'L7',
    page: SettingsPage.library,
    section: SettingsSection.offline,
    advanced: SettingsAdvanced.av4,
    title: (l) => l.offlineAutoTitle,
    builder: (_) => const OfflineAutoTile(),
  ),
  SettingsEntry(
    id: 'L8',
    page: SettingsPage.library,
    section: SettingsSection.offline,
    advanced: SettingsAdvanced.av4,
    title: (l) => l.offlineListsTitle,
    shown: (ref) => ref.watch(settingsProvider.select((s) => s.offlineAuto)),
    builder: (_) => const OfflineListsTile(),
  ),
  SettingsEntry(
    id: 'L9',
    page: SettingsPage.library,
    section: SettingsSection.offline,
    advanced: SettingsAdvanced.av4,
    title: (l) => l.offlineCapTitle,
    shown: (ref) => ref.watch(settingsProvider.select((s) => s.offlineAuto)),
    builder: (_) => const OfflineCapTile(),
  ),
  SettingsEntry(
    id: 'L10',
    page: SettingsPage.library,
    section: SettingsSection.offline,
    advanced: SettingsAdvanced.av4,
    title: (l) => l.offlineDownloadNow,
    shown: (ref) => ref.watch(settingsProvider.select((s) => s.offlineAuto)),
    builder: (_) => const OfflineNowTile(),
  ),
  SettingsEntry(
    id: 'L11',
    page: SettingsPage.library,
    section: SettingsSection.offline,
    advanced: SettingsAdvanced.av4,
    title: (l) => l.offlineSpaceUsedTitle,
    builder: (_) => const OfflineUsageTile(),
  ),
];
