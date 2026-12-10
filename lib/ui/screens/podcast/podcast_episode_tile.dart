import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/platform.dart';
import '../../../core/text/format_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_selection_providers.dart';
import '../../../providers/podcast_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/track_row_selection.dart';
import 'episode_actions.dart';
import 'podcast_texts.dart';

class EpisodeTile extends ConsumerWidget {
  const EpisodeTile({
    super.key,
    required this.row,
    required this.podcast,
    required this.visibleIds,
    required this.download,
    required this.onPlay,
  });

  final EpisodeRow row;
  final Podcast podcast;

  /// The episodes as shown: a Shift+click range follows them.
  final List<EpisodeId> visibleIds;
  final EpisodeDownload? download;
  final VoidCallback onPlay;

  String _status(BuildContext context, AppLocalizations l) {
    final d = download;
    if (d != null && d.active) {
      return l.podcastStateDownloading(((d.progress ?? 0) * 100).round());
    }
    if (d != null &&
        d.status == EpisodeDownloadStatus.failed &&
        d.error != null) {
      return podcastFailureText(context, l, d.error!, d.ytError);
    }
    if (row.episode.played) return l.podcastStateHeard;
    final t = row.track;
    final resume = t?.resumePositionMs;
    if (t != null && resume != null && t.durationMs > resume) {
      return l.podcastStateRemaining(
        etaLabel(l, Duration(milliseconds: t.durationMs - resume)),
      );
    }
    return row.downloaded ? l.podcastStateDownloaded : '';
  }

  Widget _action(
    BuildContext context,
    WidgetRef ref, {
    required bool busy,
    required bool failedYt,
  }) {
    final l = context.l10n;
    final e = row.episode;
    final Widget action;
    if (busy) {
      action = IconButton(
        key: ValueKey('cancel-${e.id}'),
        tooltip: l.cancel,
        icon: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            value: download?.progress,
          ),
        ),
        onPressed: () =>
            ref.read(podcastDownloadsProvider.notifier).cancel(e.id),
      );
    } else if (row.downloaded) {
      action = IconButton(
        key: ValueKey('play-${e.id}'),
        tooltip: l.play,
        icon: const Icon(Icons.play_circle_rounded),
        onPressed: onPlay,
      );
    } else {
      action = IconButton(
        key: ValueKey('download-${e.id}'),
        tooltip: failedYt ? l.retry : l.ytDownload,
        icon: const Icon(Icons.download_rounded),
        onPressed: failedYt && !podcastCanRetry(download?.ytError)
            ? null
            : () => ref
                  .read(podcastDownloadsProvider.notifier)
                  .add(e.id, e.title),
      );
    }
    return action;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final e = row.episode;
    final locale = Localizations.localeOf(context).toString();
    final date = e.publishedAt == null
        ? null
        : DateFormat.yMMMd(locale)
              .format(DateTime.fromMillisecondsSinceEpoch(e.publishedAt!));
    final status = _status(context, l);
    final id = EpisodeId(e.id);
    final (active, picked) = ref.watch(
      episodeSelectionProvider(podcast.id)
          .select((s) => (s.active, s.contains(id))),
    );
    final selector = ref.read(episodeSelectionProvider(podcast.id).notifier);
    final busy = download?.active ?? false;
    final failedYt =
        download?.status == EpisodeDownloadStatus.failed &&
        download?.ytError != null;
    final action = _action(context, ref, busy: busy, failedYt: failedYt);
    void menu([Offset? at]) =>
        showEpisodeActions(context, ref, row, podcast, at: at);
    void tap() {
      final keys = HardwareKeyboard.instance;
      if (!active &&
          !keys.isShiftPressed &&
          !keys.isControlPressed &&
          !keys.isMetaPressed) {
        if (!busy) onPlay();
        return;
      }
      keys.isShiftPressed
          ? selector.selectRange(visibleIds, id)
          : selector.toggle(id);
    }

    // A phone picks with a long press; a desktop keeps the menu there.
    final phone = switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    return Semantics(
      selected: active ? picked : null,
      child: GestureDetector(
        onSecondaryTapDown: (d) => menu(d.globalPosition),
        child: InkWell(
          onTap: tap,
          onLongPress: () {
            if (!phone) return menu();
            HapticFeedback.selectionClick();
            selector.toggle(id);
          },
          child: Padding(
            padding: const EdgeInsets.only(
              left: CcDims.margin,
              right: CcDims.gap4,
            ),
            child: Row(
              children: [
                if (active) ...[
                  SelectionBox(selected: picked, size: 40),
                  const SizedBox(width: CcDims.gap8),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyLarge?.copyWith(
                          color: e.played ? cc.textMuted : null,
                        ),
                      ),
                      Text(
                        [
                          ?date,
                          if (e.durationMs != null)
                            formatDuration(e.durationMs!),
                          if (status.isNotEmpty) status,
                        ].join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    ],
                  ),
                ),
                if (active)
                  const SizedBox(width: 48, height: 48)
                else ...[
                  action,
                  Builder(
                    builder: (btn) => IconButton(
                      key: ValueKey('menu-${e.id}'),
                      tooltip: l.moreActions,
                      icon: Icon(CatalogAction.more.icon),
                      onPressed: () {
                        final b = btn.findRenderObject()! as RenderBox;
                        menu(
                          isDesktop
                              ? b.localToGlobal(Offset(0, b.size.height))
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

