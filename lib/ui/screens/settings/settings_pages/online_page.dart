import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../core/constants.dart';
import '../../../../providers/settings_providers.dart';
import '../../../shell/shell_nav.dart';
import '../chart_country_tile.dart';
import '../daylist_settings.dart';
import '../download_location_tile.dart';
import '../download_settings_tiles.dart';
import '../enrich_library_tile.dart';
import '../merged_artists_screen.dart';
import '../models_screen.dart';
import '../podcast_background_tile.dart';
import '../quality_tiles.dart';
import '../release_settings_tiles.dart';
import '../../../theme/tokens.dart';

List<SettingsGroup> onlineGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.watch(
    settingsProvider.select((c) => (autoEnrich: c.autoEnrich, autoLyrics: c.autoLyrics, autoCuriosities: c.autoCuriosities, deezerMeta: c.deezerMeta, acoustId: c.acoustId, creditsDetails: c.creditsDetails)),
  );
  final notifier = ref.read(settingsProvider.notifier);
  return [
    SettingsGroup(
      title: l.settingsOnline,
      children: [
        const EnrichLibraryTile(),
        const ChartCountryTile(),
        SwitchListTile(
          title: Text(l.autoEnrich),
          subtitle: Text(l.autoEnrichHint),
          value: s.autoEnrich,
          onChanged: (v) => notifier.update((c) => c.copyWith(autoEnrich: v)),
        ),
        SwitchListTile(
          title: Text(l.autoLyrics),
          subtitle: Text(l.autoLyricsHint),
          value: s.autoLyrics,
          onChanged: (v) => notifier.update((c) => c.copyWith(autoLyrics: v)),
        ),
        SwitchListTile(
          title: Text(l.autoCuriosities),
          subtitle: Text(l.autoCuriositiesHint),
          value: s.autoCuriosities,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(autoCuriosities: v)),
        ),
        SwitchListTile(
          title: Text(l.deezerMeta),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.deezerMetaHint),
              const SizedBox(height: CcDims.gap4),
              Text(l.deezerMetaNote),
            ],
          ),
          isThreeLine: true,
          value: s.deezerMeta,
          onChanged: (v) => notifier.update((c) => c.copyWith(deezerMeta: v)),
        ),
        SwitchListTile(
          title: Text(l.acoustId),
          subtitle: Text(l.acoustIdHint),
          value: s.acoustId,
          onChanged: (v) => notifier.update((c) => c.copyWith(acoustId: v)),
        ),
        SwitchListTile(
          title: Text(l.creditsDetails),
          subtitle: Text('${l.creditsDetailsHint}\n${l.creditsDetailsNote}'),
          isThreeLine: true,
          value: s.creditsDetails,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(creditsDetails: v)),
        ),
      ],
    ),
    if (kEnableYoutube)
      SettingsGroup(
        title: l.newReleasesTitle,
        children: [
          const ReleaseSettingsTiles(),
          ListTile(
            key: const ValueKey('merged-artists-tile'),
            title: Text(l.settingsMergedArtists),
            subtitle: Text(l.settingsMergedArtistsHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                ShellNav.open<void>(context, const MergedArtistsScreen()),
          ),
        ],
      ),
    const SettingsGroup(children: [PodcastBackgroundTile()]),
    // F-603: everything about downloads in one group.
    SettingsGroup(
      title: l.settingsDownloads,
      children: [
        const DownloadLocationTile(),
        const QualityTile(stream: false),
        if (kEnableYoutube) const DownloadSettingsTiles(),
      ],
    ),
    // F-611: the Daylist is an online mix like the others here.
    SettingsGroup(
      title: l.settingsPageDaylist,
      children: const [DaylistSlotsTiles()],
    ),
    const SettingsGroup(children: [DaylistExtraTiles()]),
    const SettingsGroup(children: [ModelsTile()]),
  ];
}

