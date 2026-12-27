import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_selection_providers.dart' show playableEpisodesProvider;
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/card_shelf.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/show_msg.dart';
import 'episode_actions.dart';

/// «Nuovi episodi», sideways: a tap plays, a long press (or right click) opens the episode menu.
class NewEpisodesRow extends ConsumerWidget {
  const NewEpisodesRow({super.key});

  Future<void> _play(BuildContext context, WidgetRef ref, int episodeId) async {
    final ok = await ref.read(podcastOpsProvider).playStreamed(episodeId);
    if (!ok && context.mounted) showMsg(context, context.l10n.podcastStreamUnavailable);
  }

  Future<void> _menu(BuildContext context, WidgetRef ref, NewEpisode n, Offset? at) async {
    // Only a row already there: opening the menu must not make one (the actions do).
    final tracks = n.episode.trackId == null ? null : await ref.read(playableEpisodesProvider)([n.episode.id]);
    if (!context.mounted) return;
    await showEpisodeActions(context, ref, EpisodeRow(n.episode, tracks?.firstOrNull), n.podcast, at: at);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes = ref.watch(newEpisodesProvider).value ?? const <NewEpisode>[];
    if (episodes.isEmpty) return const SizedBox.shrink();
    return CardShelf(
      title: context.l10n.podcastsNewEpisodesTitle,
      itemCount: episodes.length,
      itemBuilder: (_, i) {
        final n = episodes[i];
        return ShelfCard(
          key: ValueKey('new-episode-${n.episode.id}'),
          cover: CoverImage(coverKey: n.podcast.coverKey, size: CcDims.shelfCard, radius: CcDims.rGrid),
          title: n.episode.title,
          subtitle: n.podcast.title,
          onTap: () => _play(context, ref, n.episode.id),
          onMenu: (at) => _menu(context, ref, n, at),
        );
      },
    );
  }
}

/// The row that leads to «Episodi che mi piacciono».
class LikedEpisodesEntry extends StatelessWidget {
  const LikedEpisodesEntry({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
      child: Material(
        color: cc.surface1,
        borderRadius: BorderRadius.circular(CcDims.rGrid),
        child: ListTile(
          key: const ValueKey('liked-entry'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CcDims.rGrid)),
          leading: Icon(Icons.favorite_border_rounded, color: cc.accentText),
          title: Text(context.l10n.podcastLikedTitle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$count', style: theme.titleSmall?.copyWith(color: cc.textMuted)),
              Icon(Icons.chevron_right_rounded, color: cc.textMuted),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
