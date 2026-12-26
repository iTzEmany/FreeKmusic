import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/podcast/podcast_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/podcast_discover_providers.dart';
import '../../../providers/podcast_ops.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/error_state.dart';
import '../../widgets/focus_ring_button.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/skeleton.dart';
import 'podcast_detail_screen.dart';
import 'podcast_preview_screen.dart';
import 'podcast_texts.dart';

// The search of Search › Podcast; the charts are in podcast_chart_grid.dart.

/// Apple and YouTube Music results for [query], one row per show.
List<Widget> podcastSearchList(
  BuildContext context,
  WidgetRef ref,
  String query,
  PodcastSubscriptions subs,
) {
  final AppLocalizations l = context.l10n;
  final arg = (query: query, hl: Localizations.localeOf(context).languageCode);
  return ref
      .watch(podcastSearchProvider(arg))
      .when(
        loading: () => const [Skeleton.bigRow(rows: 5)],
        error: (e, _) => [
          ErrorState(
            message: podcastErrorText(
              l,
              e is PodcastException ? e.kind : PodcastErrorKind.network,
            ),
            onRetry: () => ref.invalidate(podcastSearchProvider(arg)),
          ),
        ],
        data: (items) {
          final merged = mergeListings(items, subs);
          if (merged.isEmpty) {
            return [
              Padding(
                padding: const EdgeInsets.all(CcDims.margin),
                child: Text(l.podcastSearchNone),
              ),
            ];
          }
          return [
            for (final e in merged)
              PodcastListingTile(key: ValueKey('listing-${e.key}'), item: e, subs: subs, origin: true),
          ];
        },
      );
}

/// The shows being followed, by listing key: it outlives the row that asked.
final _followingProvider = NotifierProvider<_Following, Set<String>>(_Following.new);

class _Following extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void set(String key, bool busy) => state = busy ? {...state, key} : state.difference({key});
}

/// The preview of a show, or its page when it is followed ([id]).
void openPodcastListing(BuildContext context, PodcastListing item, int? id) => ShellNav.open<void>(
  context,
  id == null ? PodcastPreviewScreen(listing: item) : PodcastDetailScreen(podcastId: id),
);

/// A [PodcastListingRow] that follows and opens its own show.
class PodcastListingTile extends ConsumerWidget {
  const PodcastListingTile({
    super.key,
    required this.item,
    required this.subs,
    this.origin = false,
  });

  final PodcastListing item;
  final PodcastSubscriptions subs;
  final bool origin;

  // Everything is read before the await: the row may be gone by then.
  Future<void> _subscribe(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final following = ref.read(_followingProvider.notifier);
    final ops = ref.read(podcastOpsProvider);
    following.set(item.key, true);
    try {
      final id = await ops.followListing(item);
      if (!messenger.mounted) return;
      showMsgOn(messenger, id == null ? l.podcastNoFeed : l.podcastSubscribed(item.title));
    } on PodcastException catch (e) {
      AppLog.w('podcast subscribe failed', e);
      if (messenger.mounted) showMsgOn(messenger, podcastFailureText(messenger.context, l, e.kind, e.yt));
    } finally {
      following.set(item.key, false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = subs.idOf(item);
    return PodcastListingRow(
      item: item,
      showOrigin: origin,
      subscribed: id != null,
      busy: ref.watch(_followingProvider.select((s) => s.contains(item.key))),
      onSubscribe: () => _subscribe(context, ref),
      onOpen: () => openPodcastListing(context, item, id),
    );
  }
}

/// One show of the search: cover, name, author, where it comes
/// from and «Segui» / «Già seguito».
class PodcastListingRow extends StatelessWidget {
  const PodcastListingRow({
    super.key,
    required this.item,
    required this.subscribed,
    required this.busy,
    required this.onSubscribe,
    this.onOpen,
    this.showOrigin = false,
  });

  final PodcastListing item;
  final bool subscribed, busy, showOrigin;
  final VoidCallback onSubscribe;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final origin = item.origin == PodcastOrigin.ytm
        ? l.searchSourceYoutubeMusic
        : l.podcastOriginApple;
    return FocusRing(
      child: InkWell(
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CcDims.margin,
            vertical: CcDims.gap8,
          ),
          child: Row(
            children: [
              NetThumbnail(
                url: item.artworkUrl,
                width: CcDims.rowCover,
                height: CcDims.rowCover,
                icon: Icons.podcasts_rounded,
                radius: CcDims.rowCoverRadius,
              ),
              const SizedBox(width: CcDims.gap12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.author != null)
                      Text(
                        item.author!,
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (showOrigin)
                      Padding(
                        padding: const EdgeInsets.only(top: CcDims.gap2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: cc.surface2,
                            borderRadius: BorderRadius.circular(CcDims.rList),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: CcDims.gap6,
                              vertical: CcDims.gap2,
                            ),
                            child: Text(
                              origin,
                              key: ValueKey('origin-${item.key}'),
                              style: theme.labelSmall,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: CcDims.gap8),
              if (subscribed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
                  child: Text(
                    l.podcastSubscribedLabel,
                    key: ValueKey('subscribed-${item.key}'),
                    style: theme.labelLarge?.copyWith(color: cc.textMuted),
                  ),
                )
              else
                Semantics(
                  button: true,
                  enabled: !busy,
                  label: l.podcastSubscribeTo(item.title),
                  excludeSemantics: true,
                  onTap: busy ? null : onSubscribe,
                  child: OutlinedButton(
                    key: ValueKey('subscribe-${item.key}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: busy ? null : onSubscribe,
                    child: Text(l.podcastSubscribe),
                  ),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
