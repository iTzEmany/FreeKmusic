import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_selection_providers.dart'
    show playableEpisodesProvider;
import '../../../providers/external_share_provider.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../../providers/track_ops.dart';
import '../../../services/podcast/episode_share.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/confirm.dart';
import '../../widgets/context_menu.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/track_actions.dart';
import '../playlists/playlist_dialogs.dart';
import 'liked_episodes_screen.dart';

/// «Elimina il file»: one confirmation (with the number when several), then the files go one by one
/// and the episodes stay listed (D-787). Null when cancelled; else the ids whose file could not be deleted
/// (the user is told how many).
Future<List<int>?> confirmDeleteEpisodeFiles(
  BuildContext context,
  WidgetRef ref,
  List<int> episodeIds,
) async {
  if (episodeIds.isEmpty) return null;
  final l = context.l10n;
  final many = episodeIds.length > 1;
  final ok = await showConfirm(
    context,
    title: many
        ? l.podcastDeleteFilesTitle(episodeIds.length)
        : l.podcastDeleteFileTitle,
    body: many ? l.podcastDeleteFilesBody : l.podcastDeleteFileBody,
    confirmLabel: l.delete,
    destructive: true,
  );
  if (!ok) return null;
  final ops = ref.read(podcastOpsProvider);
  final failed = <int>[];
  for (final id in episodeIds) {
    try {
      await ops.deleteEpisodeFile(id);
    } on Object catch (e, st) {
      AppLog.w('episode file not deleted: $id', e, st);
      failed.add(id);
    }
  }
  if (failed.isNotEmpty && context.mounted) {
    showMsg(context, l.podcastFilesNotDeleted(failed.length));
  }
  return failed;
}

/// True when something was queued.
Future<bool> queueEpisodes(
  BuildContext context,
  WidgetRef ref,
  List<int> episodeIds,
) async {
  final l = context.l10n;
  final tracks = await ref.read(playableEpisodesProvider)(episodeIds);
  if (!context.mounted) return false;
  if (tracks.isEmpty) {
    showMsg(context, l.podcastStreamUnavailable);
    return false;
  }
  final ctrl = ref.read(playerControllerProvider);
  var added = 0, full = false;
  for (final t in tracks) {
    final r = await ctrl.addToQueue(t.id);
    added += r?.added ?? 1;
    if (r != null && r.full) {
      full = true;
      break;
    }
  }
  if (context.mounted) {
    showQueued(
      context,
      (added: added, full: full),
      wanted: tracks.length,
      ok: tracks.length == 1
          ? l.addedToQueue
          : l.addedToQueueMany(tracks.length),
    );
  }
  return true;
}

/// True when the episodes went into a playlist.
Future<bool> addEpisodesToPlaylist(
  BuildContext context,
  WidgetRef ref,
  List<int> episodeIds,
) async {
  final tracks = await ref.read(playableEpisodesProvider)(episodeIds);
  if (!context.mounted) return false;
  if (tracks.isEmpty) {
    showMsg(context, context.l10n.podcastStreamUnavailable);
    return false;
  }
  return showAddToPlaylistSheet(context, ref, tracks);
}

Future<void> _favorite(
  BuildContext context,
  WidgetRef ref,
  int episodeId,
) async {
  final l = context.l10n;
  final tracks = await ref.read(playableEpisodesProvider)([episodeId]);
  if (tracks.isEmpty || !context.mounted) return;
  final r = await ref.read(trackOpsProvider).toggleFavorites(tracks);
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  // Taken now: the page may be gone when «Apri» is tapped.
  final navigator = Navigator.of(context);
  showSnackOn(
    messenger,
    r.added ? l.podcastLiked : l.podcastUnliked,
    action: SnackBarAction(label: l.undo, onPressed: r.undo),
    extra: TextButton(
      key: const ValueKey('open-liked'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).snackBarTheme.actionTextColor,
        minimumSize: const Size(CcDims.gap48, CcDims.gap48),
      ),
      onPressed: () {
        messenger.hideCurrentSnackBar();
        navigator.push(MaterialPageRoute<void>(builder: (_) => const LikedEpisodesScreen(onMenu: showEpisodeActions)));
      },
      child: Text(l.sharedFileOpen),
    ),
  );
}

Future<void> _share(
  BuildContext context,
  WidgetRef ref,
  PodcastEpisode e,
  Podcast podcast,
) async {
  try {
    await ref
        .read(externalShareProvider)
        .shareText(
          episodeShareText(
            title: e.title,
            podcast: podcast.title,
            link: e.link,
            audioUrl: e.audioUrl,
            source: podcast.source,
            key: e.guid,
          ),
          subject: e.title,
        );
  } on Object catch (err, st) {
    AppLog.w('episode share failed', err, st);
  }
}

/// The groups of an episode's menu; the same for the sheet, the desktop menu and the right click.
List<TrackActionGroup> episodeActionGroups(
  BuildContext context,
  WidgetRef ref,
  EpisodeRow row,
  Podcast podcast,
) {
  final l = context.l10n;
  final e = row.episode;
  final id = e.id;
  final ops = ref.read(podcastOpsProvider);
  final favorite = row.track?.isFavorite ?? false;
  return [
    TrackActionGroup(l.groupQueue, [
      TrackAction(
        CatalogAction.queue.icon,
        CatalogAction.queue.label(l),
        () => queueEpisodes(context, ref, [id]),
      ),
    ]),
    TrackActionGroup(l.groupCollection, [
      TrackAction(
        CatalogAction.playlist.icon,
        CatalogAction.playlist.label(l),
        () async {
          await addEpisodesToPlaylist(context, ref, [id]);
        },
      ),
      TrackAction(
        favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        favorite ? l.bulkRemoveFromFavorites : l.bulkAddToFavorites,
        () => _favorite(context, ref, id),
      ),
      TrackAction(
        CatalogAction.share.icon,
        CatalogAction.share.label(l),
        () => _share(context, ref, e, podcast),
      ),
      TrackAction(
        Icons.info_outline_rounded,
        l.details,
        () => showEpisodeDetails(context, row, podcast),
      ),
    ]),
    TrackActionGroup(l.groupOther, [
      TrackAction(
        e.played
            ? Icons.radio_button_unchecked_rounded
            : Icons.check_circle_outline_rounded,
        e.played ? l.podcastMarkNotHeard : l.podcastMarkHeard,
        () => ops.markPlayed(id, !e.played),
      ),
      if (!row.downloaded)
        TrackAction(CatalogAction.download.icon, l.ytDownload, () async {
          ref.read(podcastDownloadsProvider.notifier).add(id, e.title);
        })
      else
        TrackAction(
          Icons.delete_outline_rounded,
          l.podcastDeleteFile,
          () async {
            await confirmDeleteEpisodeFiles(context, ref, [id]);
          },
          destructive: true,
        ),
    ]),
  ];
}

/// The menu of an episode: at [at] (a right click, or the ⋮ on a desktop) a pointer menu, else the sheet.
Future<void> showEpisodeActions(
  BuildContext context,
  WidgetRef ref,
  EpisodeRow row,
  Podcast podcast, {
  Offset? at,
}) {
  final groups = episodeActionGroups(context, ref, row, podcast);
  if (at != null) return showContextMenu(context, at, menuGroups(groups));
  return showTrackActionGroups(context, groups, title: row.episode.title);
}

/// Title, podcast, date, length, state and description of the episode.
Future<void> showEpisodeDetails(
  BuildContext context,
  EpisodeRow row,
  Podcast podcast,
) {
  final l = context.l10n;
  final e = row.episode;
  final locale = Localizations.localeOf(context).toString();
  final resume = row.track?.resumePositionMs ?? 0;
  final facts = [
    podcast.title,
    if (e.publishedAt != null)
      DateFormat.yMMMd(locale)
          .format(DateTime.fromMillisecondsSinceEpoch(e.publishedAt!)),
    if (e.durationMs != null) formatDuration(e.durationMs!),
  ].join(', ');
  final states = [
    if (e.played)
      l.podcastStateHeard
    else if (resume > 0)
      l.podcastStateStarted,
    row.downloaded ? l.podcastStateDownloaded : l.podcastStateNotDownloaded,
  ].join(', ');
  return showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierLabel: l.close,
    builder: (sheet) {
      final theme = Theme.of(sheet).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(CcDims.margin),
          child: Column(
            key: const ValueKey('episode-details'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.title, style: theme.titleMedium),
              const SizedBox(height: CcDims.gap8),
              Text(
                facts,
                style: theme.bodyMedium?.copyWith(color: sheet.cc.textMuted),
              ),
              Text(
                states,
                style: theme.bodyMedium?.copyWith(color: sheet.cc.textMuted),
              ),
              const SizedBox(height: CcDims.gap8),
              Text(
                (e.description?.trim().isEmpty ?? true)
                    ? l.podcastNoDescription
                    : e.description!.trim(),
                style: theme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    },
  );
}
