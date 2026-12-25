import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants.dart';
import '../../../../l10n/l10n_ext.dart';
import '../download_settings_tiles.dart';
import '../registry/setting_key.dart';
import '../release_settings_tiles.dart';
import '../settings_group.dart';
import '../chart_country_tile.dart';
import '../daylist_settings.dart';
import '../download_location_tile.dart';
import '../enrich_library_tile.dart';
import '../online_switch_tiles.dart';
import '../models_screen.dart';
import '../podcast_background_tile.dart';
import '../quality_tiles.dart';

List<SettingsGroup> onlineGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.settingsOnline,
      children: [
        setting('O1', const EnrichLibraryTile()),
        setting('O2', const ChartCountryTile()),
        setting('O3', const OnlineSwitchTile(OnlineSwitch.autoEnrich)),
        setting('O4', const OnlineSwitchTile(OnlineSwitch.autoLyrics)),
        setting('O5', const OnlineSwitchTile(OnlineSwitch.autoCuriosities)),
        setting('O6', const OnlineSwitchTile(OnlineSwitch.deezerMeta)),
        setting('O7', const OnlineSwitchTile(OnlineSwitch.acoustId)),
        setting('O8', const OnlineSwitchTile(OnlineSwitch.creditsDetails)),
      ],
    ),
    if (kEnableYoutube)
      SettingsGroup(
        title: l.newReleasesTitle,
        children: [const ReleaseSettingsTiles(), setting('O11', const MergedArtistsTile())],
      ),
    SettingsGroup(children: [setting('O12', const PodcastBackgroundTile())]),
    // F-603: everything about downloads in one group.
    SettingsGroup(
      title: l.settingsDownloads,
      children: [
        setting('O13', const DownloadLocationTile()),
        setting('O14', const QualityTile(stream: false)),
        if (kEnableYoutube) const DownloadSettingsTiles(),
      ],
    ),
    // F-611: the Daylist is an online mix like the others here.
    SettingsGroup(title: l.settingsPageDaylist, children: [setting('O20', const DaylistSlotsTiles())]),
    SettingsGroup(
      children: [
        setting('O21', const DaylistMoodTile()),
        setting('O22', const DaylistResetTile()),
      ],
    ),
    SettingsGroup(children: [setting('O23', const ModelsTile())]),
  ];
}
