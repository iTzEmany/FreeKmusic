// The rows of the settings, grouped as the widget tests pump them: the pages build them one by one from the registry.
import 'package:codecore/ui/screens/settings/advanced_section.dart';
import 'package:codecore/ui/screens/settings/backup_section.dart';
import 'package:codecore/ui/screens/settings/cleanup_tiles.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:codecore/ui/screens/settings/offline_tiles.dart';
import 'package:codecore/ui/screens/settings/release_settings_tiles.dart';
import 'package:codecore/ui/screens/settings/resume_devices_tiles.dart';
import 'package:codecore/ui/screens/settings/tag_write_tiles.dart';
import 'package:codecore/ui/screens/settings/theme_tiles.dart';
import 'package:codecore/ui/screens/settings/transition_settings_tiles.dart';
import 'package:material_ui/material_ui.dart';

class AdvancedSettingsTiles extends StatelessWidget {
  const AdvancedSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [ImportThresholdTile(sure: true), ImportThresholdTile(sure: false), ImportThresholdsResetTile()],
  );
}

class DownloadSettingsTiles extends StatelessWidget {
  const DownloadSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [YtDlpTile(), DownloadParallelTile(), DownloadFormatTile(), SearchCacheTile(), DownloadRateTile()],
  );
}

class OfflineTiles extends StatelessWidget {
  const OfflineTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [OfflineAutoTile(), OfflineListsTile(), OfflineCapTile(), OfflineNowTile(), OfflineUsageTile()],
  );
}

class ReleaseSettingsTiles extends StatelessWidget {
  const ReleaseSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(children: [ReleaseTopArtistsTile(), ReleaseNotifyTile()]);
}

class ResumeDevicesTiles extends StatelessWidget {
  const ResumeDevicesTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(children: [ResumeDeviceListTile(), ResumeAutoTile()]);
}

class TransitionSettingsTiles extends StatelessWidget {
  const TransitionSettingsTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [TransitionModeTile(), CrossfadeLengthTile(), CrossfadePlainInAlbumTile()],
  );
}

class ThemeTiles extends StatelessWidget {
  const ThemeTiles({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [ThemeChoiceTile(), NewThemeTile(), ThemeActionsTile(), ThemeImportTile(), AccentTile()],
  );
}

const backupTiles = [BackupCreateTile(), BackupRestoreTile()];
const playlistFileTiles = [PlaylistExportTile(), PlaylistImportTile()];
const cleanupTiles = [LibraryCheckTile(), HiddenTracksTile(), WriteTagsTile(), WriteTagsAfterDownloadTile(), TagBackupsTile()];
const tagWriteTiles = [WriteTagsTile(), WriteTagsAfterDownloadTile(), TagBackupsTile()];
