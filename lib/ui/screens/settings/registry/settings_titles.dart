import '../../../../l10n/app_localizations.dart';
import 'settings_entry.dart';

// The titles of pages, «Altre opzioni» screens and panels: shared by the pages and by the search.

String settingsPageTitle(AppLocalizations l, SettingsPage p) => switch (p) {
  SettingsPage.appearance => l.settingsPageAppearance,
  SettingsPage.playback => l.settingsPagePlayback,
  SettingsPage.library => l.settingsPageLibrary,
  SettingsPage.daylist => l.settingsPageDaylist,
  SettingsPage.online => l.settingsPageOnline,
  SettingsPage.network => l.settingsPageNetwork,
  SettingsPage.backup => l.settingsPageBackup,
  SettingsPage.about => l.settingsPageAdvanced,
  SettingsPage.shortcuts => l.settingsPageShortcuts,
};

String settingsAdvancedTitle(AppLocalizations l, SettingsAdvanced a) => switch (a) {
  SettingsAdvanced.av1 || SettingsAdvanced.av2 || SettingsAdvanced.avd => l.settingsMoreTitle(settingsPageTitle(l, a.page)),
  SettingsAdvanced.av3 => l.settingsAvFiles,
  SettingsAdvanced.av4 => l.offlineSection,
  SettingsAdvanced.av5 => l.settingsAvExceptions,
  SettingsAdvanced.av6 => l.settingsAvSongData,
  SettingsAdvanced.av7 => l.settingsAvReleases,
  SettingsAdvanced.av8 => l.settingsAvDownloader,
  SettingsAdvanced.av9 => l.settingsAvConnections,
};

/// The title of a panel, also the label of its chip at the top of the page.
String? settingsSectionTitle(AppLocalizations l, SettingsSection s, List<SettingsEntry> entries) => switch (s) {
  SettingsSection.themeColors => l.settingsSecThemeColors,
  SettingsSection.textLanguage => l.settingsSecTextLanguage,
  SettingsSection.motion => l.settingsSecMotion,
  SettingsSection.barsIcon => l.settingsSecBarsIcon,
  SettingsSection.lists => l.settingsSecLists,
  SettingsSection.myThemes => l.settingsSecMyThemes,
  SettingsSection.sound => l.settingsSecSound,
  SettingsSection.transition => l.transitionMode,
  SettingsSection.headphones => l.settingsSecHeadphones,
  SettingsSection.player => l.settingsSecPlayer,
  SettingsSection.computer => l.settingsSecComputer,
  SettingsSection.shufflePlus => l.shufflePlusTitle,
  SettingsSection.excluded => l.settingsSecExcluded,
  SettingsSection.history => l.settingsSecHistory,
  SettingsSection.volume => l.settingsSecVolume,
  SettingsSection.folders => l.settingsSecFolders,
  SettingsSection.streaming => l.settingsSecStreaming,
  SettingsSection.spaceChecks => l.settingsSecSpaceChecks,
  SettingsSection.files => l.settingsAvFiles,
  SettingsSection.importing => l.settingsSecImporting,
  SettingsSection.offline => l.offlineSection,
  SettingsSection.songData => l.settingsSecSongData,
  SettingsSection.charts => l.settingsSecCharts,
  SettingsSection.download => l.settingsSecDownload,
  SettingsSection.onlineData => l.settingsSecOnlineData,
  SettingsSection.newReleases => l.newReleasesTitle,
  SettingsSection.podcast => l.settingsSecPodcast,
  SettingsSection.downloader => l.ytDlpTitle,
  SettingsSection.daylistMeasure => l.measureCardTitle,
  SettingsSection.daylistSlots => l.daylistSlotsTitle,
  SettingsSection.daylistMore => l.settingsMoreOptions,
  SettingsSection.mobileData => l.settingsSecMobileData,
  SettingsSection.otherDevices => l.settingsSecOtherDevices,
  SettingsSection.exceptions => l.mobileDataExceptions,
  SettingsSection.connection => l.settingsSecConnection,
  SettingsSection.jam => 'Jam',
  SettingsSection.thisDevice => l.settingsSecThisDevice,
  SettingsSection.devices => entries.any((e) => e.id == 'N14') ? l.trustedSection : l.devicesTitle,
  // One row that already says it.
  SettingsSection.speakerJam => null,
  SettingsSection.backupCopy => l.settingsSecBackupCopy,
  SettingsSection.playlists => l.settingsSecPlaylists,
  SettingsSection.otherDevice => l.settingsSecOtherDevice,
  SettingsSection.version => l.settingsSecVersion,
  SettingsSection.help => l.settingsSecHelp,
  SettingsSection.keyboard => l.settingsSecKeyboard,
};
