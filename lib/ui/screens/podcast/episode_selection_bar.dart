import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_selection_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_actions.dart';
import 'episode_actions.dart';

/// The bar over the page header while episodes are picked: count, select all, ✕ (the track lists' frame)
/// and the actions of D-786. Not through `bulk_actions`: those take tracks, and an [EpisodeId] is not one (R109).
class EpisodeSelectionBar extends ConsumerWidget {
  const EpisodeSelectionBar({
    super.key,
    required this.podcastId,
    required this.rows,
  });

  final int podcastId;

  /// The episodes as the page shows them.
  final List<EpisodeRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final selection = ref.watch(episodeSelectionProvider(podcastId));
    final notifier = ref.read(episodeSelectionProvider(podcastId).notifier);
    // In the order shown, not of the picks: queue and playlist follow the list.
    final picked = [
      for (final r in rows)
        if (selection.contains(EpisodeId(r.episode.id))) r,
    ];
    final ids = [for (final r in picked) r.episode.id];
    final ops = ref.read(podcastOpsProvider);
    final toGet = [
      for (final r in picked)
        if (!r.downloaded) r,
    ];
    final onDevice = [
      for (final r in picked)
        if (r.downloaded) r.episode.id,
    ];

    Future<void> markAll(bool heard) async {
      for (final id in ids) {
        await ops.markPlayed(id, heard);
      }
      notifier.clear();
    }

    final groups = [
      TrackActionGroup(l.groupQueue, [
        TrackAction(
          CatalogAction.queue.icon,
          CatalogAction.queue.label(l),
          () async {
            await queueEpisodes(context, ref, ids);
            notifier.clear();
          },
        ),
      ]),
      TrackActionGroup(l.groupCollection, [
        TrackAction(
          CatalogAction.playlist.icon,
          CatalogAction.playlist.label(l),
          () async {
            if (await addEpisodesToPlaylist(context, ref, ids)) {
              notifier.clear();
            }
          },
        ),
      ]),
      TrackActionGroup(l.groupOther, [
        TrackAction(
          Icons.check_circle_outline_rounded,
          l.podcastMarkHeardMany,
          () => markAll(true),
        ),
        TrackAction(
          Icons.radio_button_unchecked_rounded,
          l.podcastMarkNotHeardMany,
          () => markAll(false),
        ),
        if (toGet.isNotEmpty)
          TrackAction(CatalogAction.download.icon, l.ytDownload, () async {
            // The downloader runs them in turn.
            for (final r in toGet) {
              ref
                  .read(podcastDownloadsProvider.notifier)
                  .add(r.episode.id, r.episode.title);
            }
            notifier.clear();
          }),
        if (onDevice.isNotEmpty)
          TrackAction(
            Icons.delete_outline_rounded,
            l.podcastDeleteFiles,
            () async {
              if (await confirmDeleteEpisodeFiles(context, ref, onDevice)) {
                notifier.clear();
              }
            },
            destructive: true,
          ),
      ]),
    ];
    return SelectionBarFrame(
      count: selection.count,
      onClose: notifier.clear,
      onSelectAll: () =>
          notifier.selectAll([for (final r in rows) EpisodeId(r.episode.id)]),
      actions: [
        IconButton(
          key: const ValueKey('episode-bulk-menu'),
          tooltip: l.bulkActions,
          icon: Icon(CatalogAction.more.icon),
          onPressed: picked.isEmpty
              ? null
              : () => showTrackActionGroups(
                  context,
                  groups,
                  title: l.selectedCount(selection.count),
                ),
        ),
      ],
    );
  }
}
