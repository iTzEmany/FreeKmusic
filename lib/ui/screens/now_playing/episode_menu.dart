import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../data/repositories/track_kinds.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_details_providers.dart';
import '../../../providers/equalizer_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/context_menu.dart';
import '../../widgets/track_actions.dart';
import '../car/car_mode_screen.dart';
import '../podcast/episode_actions.dart';
import '../podcast/podcast_detail_screen.dart';
import '../radio/radio_station_sheet.dart' show openStationSite;
import '../settings/equalizer_screen.dart';
import 'episode_links.dart';

const EpisodeLinks episodeLinks = (playerMenu: _playerMenu, actions: showEpisodeActions, openPodcast: _openPodcast);

/// Opens the page of the podcast over the player.
void _openPodcast(BuildContext context, WidgetRef ref, int podcastId) =>
    ShellNav.openInLibrary(context, ref, PodcastDetailScreen(podcastId: podcastId));

/// ⋮ of the episode player. An episode whose podcast is gone keeps the song menu.
Future<void> _playerMenu(BuildContext context, WidgetRef ref, Track track, {Offset? at}) async {
  // Car mode lives in ⋮ (D-732), on a phone only: a desktop passes [at].
  final nav = Navigator.of(context);
  final lead = at != null
      ? null
      : TrackAction(
          Icons.directions_car_outlined,
          context.l10n.carMode,
          () async => nav.push(MaterialPageRoute<void>(builder: (_) => const CarModeScreen())),
        );
  final e = ref.read(episodeOfTrackProvider(track.id)).value;
  final podcast = e == null ? null : await ref.read(podcastOpsProvider).podcast(e.podcastId);
  if (!context.mounted) return;
  if (e == null || podcast == null) return showTrackActions(context, track, lead: lead, at: at);
  final l = context.l10n;
  final row = EpisodeRow(e, track);
  final page = e.link?.trim();
  final groups = [
    if (lead != null) TrackActionGroup('', [lead]),
    TrackActionGroup('', [
      TrackAction(Icons.restart_alt_rounded, l.restartFromBeginning, () async {
        await ref.read(playerControllerProvider).seek(Duration.zero);
      }),
      TrackAction(
        e.played ? Icons.radio_button_unchecked_rounded : Icons.check_rounded,
        e.played ? l.podcastMarkNotHeard : l.podcastMarkHeard,
        () => ref.read(podcastOpsProvider).markPlayed(e.id, !e.played),
      ),
      if (!row.downloaded)
        TrackAction(CatalogAction.download.icon, l.ytDownload, () async {
          ref.read(podcastDownloadsProvider.notifier).add(e.id, e.title);
        })
      else
        TrackAction(Icons.delete_outline_rounded, l.podcastDeleteFile, () async {
          await confirmDeleteEpisodeFiles(context, ref, [e.id]);
        }, destructive: true),
      TrackAction(CatalogAction.playlist.icon, CatalogAction.playlist.label(l), () async {
        await addEpisodesToPlaylist(context, ref, [e.id]);
      }),
      TrackAction(Icons.podcasts_rounded, l.goToPodcast, () async => _openPodcast(context, ref, e.podcastId)),
      if (page != null && isHttpAddress(page))
        TrackAction(Icons.public_rounded, l.episodeWebPage, () => openStationSite(context, page)),
      if (ref.read(equalizerProvider) != null)
        TrackAction(Icons.equalizer_rounded, l.equalizer, () async {
          ShellNav.openOnTop<void>(context, ref, const EqualizerScreen());
        }),
      TrackAction(CatalogAction.share.icon, CatalogAction.share.label(l), () => shareEpisode(context, ref, e, podcast)),
      TrackAction(Icons.info_outline_rounded, l.details, () => showEpisodeDetails(context, row, podcast)),
    ]),
  ];
  if (at != null) return showContextMenu(context, at, menuGroups(groups));
  await showTrackActionGroups(context, groups, header: trackMenuHeader(track, line: podcast.title));
}
