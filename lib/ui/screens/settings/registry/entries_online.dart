import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform.dart';
import '../../../../providers/settings_providers.dart';
import '../../../../providers/storage_providers.dart';
import '../background_enrich_tile.dart';
import '../chart_country_tile.dart';
import '../download_location_tile.dart';
import '../download_settings_tiles.dart';
import '../enrich_library_tile.dart';
import '../genre_sources_screen.dart';
import '../models_screen.dart';
import '../online_switch_tiles.dart';
import '../podcast_background_tile.dart';
import '../release_settings_tiles.dart';
import 'settings_entry.dart';

final onlineEntries = [
  SettingsEntry(
    id: 'O1',
    page: SettingsPage.online,
    section: SettingsSection.songData,
    title: (l) => l.enrichLibrary,
    builder: (_) => const EnrichLibraryTile(),
  ),
  SettingsEntry(
    id: 'O3',
    page: SettingsPage.online,
    section: SettingsSection.songData,
    title: (l) => l.autoEnrich,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.autoEnrich),
  ),
  SettingsEntry(
    id: 'O26',
    page: SettingsPage.online,
    section: SettingsSection.songData,
    platform: SettingsPlatform.android,
    title: (l) => l.backgroundEnrich,
    builder: (_) => const BackgroundEnrichTile(),
  ),
  SettingsEntry(
    id: 'O4',
    page: SettingsPage.online,
    section: SettingsSection.songData,
    title: (l) => l.autoLyrics,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.autoLyrics),
  ),
  SettingsEntry(
    id: 'O24',
    page: SettingsPage.online,
    section: SettingsSection.songData,
    title: (l) => l.genreSourcesTitle,
    builder: (_) => const GenreSourcesTile(),
  ),
  SettingsEntry(
    id: 'O2',
    page: SettingsPage.online,
    section: SettingsSection.charts,
    title: (l) => l.chartCountryTitle,
    builder: (_) => const ChartCountryTile(),
  ),
  SettingsEntry(
    id: 'O13',
    page: SettingsPage.online,
    section: SettingsSection.download,
    title: (l) => l.downloadFolder,
    // A phone with no SD card and nothing chosen has no row.
    shown: (ref) =>
        !isAndroid ||
        ref.watch(settingsProvider.select((s) => s.downloadLocation)).isNotEmpty ||
        (ref.watch(sdVolumesProvider).value?.isNotEmpty ?? false),
    builder: (_) => const DownloadLocationTile(),
  ),
  SettingsEntry(
    id: 'O14',
    page: SettingsPage.online,
    section: SettingsSection.download,
    title: (l) => l.qualityDownload,
    builder: (_) => const DownloadChoiceTile(),
  ),
  SettingsEntry(
    id: 'O5',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    title: (l) => l.autoCuriosities,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.autoCuriosities),
  ),
  SettingsEntry(
    id: 'O6',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    title: (l) => l.deezerMeta,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.deezerMeta),
  ),
  SettingsEntry(
    id: 'O7',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    title: (l) => l.acoustId,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.acoustId),
  ),
  SettingsEntry(
    id: 'O8',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    title: (l) => l.creditsDetails,
    builder: (_) => const OnlineSwitchTile(OnlineSwitch.creditsDetails),
  ),
  SettingsEntry(
    id: 'O11',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    full: true,
    title: (l) => l.settingsMergedArtists,
    builder: (_) => const MergedArtistsTile(),
  ),
  SettingsEntry(
    id: 'O23',
    page: SettingsPage.online,
    section: SettingsSection.onlineData,
    advanced: SettingsAdvanced.av6,
    title: (l) => l.modelsTitle,
    builder: (_) => const ModelsTile(),
  ),
  SettingsEntry(
    id: 'O9',
    page: SettingsPage.online,
    section: SettingsSection.newReleases,
    advanced: SettingsAdvanced.av7,
    full: true,
    title: (l) => l.releasesTopArtists,
    builder: (_) => const ReleaseTopArtistsTile(),
  ),
  SettingsEntry(
    id: 'O10',
    page: SettingsPage.online,
    section: SettingsSection.newReleases,
    advanced: SettingsAdvanced.av7,
    full: true,
    title: (l) => l.releasesNotify,
    builder: (_) => const ReleaseNotifyTile(),
  ),
  SettingsEntry(
    id: 'O12',
    page: SettingsPage.online,
    section: SettingsSection.podcast,
    advanced: SettingsAdvanced.av7,
    title: (l) => l.podcastsBackground,
    builder: (_) => const PodcastBackgroundTile(),
  ),
  SettingsEntry(
    id: 'O15',
    page: SettingsPage.online,
    section: SettingsSection.downloader,
    advanced: SettingsAdvanced.av8,
    full: true,
    title: (l) => l.ytDlpTitle,
    builder: (_) => const YtDlpTile(),
  ),
  SettingsEntry(
    id: 'O16',
    page: SettingsPage.online,
    section: SettingsSection.downloader,
    advanced: SettingsAdvanced.av8,
    full: true,
    title: (l) => l.downloadParallel,
    builder: (_) => const DownloadParallelTile(),
  ),
  SettingsEntry(
    id: 'O18',
    page: SettingsPage.online,
    section: SettingsSection.downloader,
    advanced: SettingsAdvanced.av8,
    full: true,
    title: (l) => l.downloadRateLimit,
    builder: (_) => const DownloadRateTile(),
  ),
  SettingsEntry(
    id: 'O19',
    page: SettingsPage.online,
    section: SettingsSection.downloader,
    advanced: SettingsAdvanced.av8,
    full: true,
    title: (l) => l.searchCacheClear,
    builder: (_) => const SearchCacheTile(),
  ),
];
