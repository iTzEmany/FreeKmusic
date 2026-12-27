import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/podcast/episode_details.dart';
import '../../../core/text/format_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_details_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show audioHandlerProvider, durationProvider, positionProvider;
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';

/// The chapters of the episode behind [trackId]; empty while unknown. Watch it
/// only from the open episode player: the first watch may download them.
List<EpisodeChapter> watchChapters(WidgetRef ref, int trackId) {
  final id = ref.watch(episodeOfTrackProvider(trackId).select((e) => e.value?.id));
  if (id == null) return const [];
  final all = ref.watch(episodeDetailsProvider(id)).value?.chapters ?? const <EpisodeChapter>[];
  // The feed may give no duration: the player's own drops those past the end.
  final length = ref.watch(durationProvider.select((d) => d.value));
  if (length == null || length <= Duration.zero || all.every((c) => c.start < length)) return all;
  return [for (final c in all) if (c.start < length) c];
}

/// The publisher's title, or «Capitolo 3».
String chapterName(BuildContext context, List<EpisodeChapter> chapters, int i) =>
    chapters[i].title.isEmpty ? context.l10n.chapterNumber(i + 1) : chapters[i].title;

/// Seeks inside the episode playing. [undo]: a time written in a description
/// may be a clock time («alle 21:30»), so a wrong tap can be taken back.
void episodeJump(BuildContext context, WidgetRef ref, Duration to, {bool undo = false}) {
  final handler = ref.read(audioHandlerProvider);
  final ctrl = ref.read(playerControllerProvider);
  final before = handler.place.at;
  final track = handler.currentTrack?.id;
  // Past the end, the episode would end and count as heard.
  final length = ref.read(durationProvider).value;
  if (length != null && length > Duration.zero && to >= length) return;
  ctrl.seek(to);
  if (!undo) {
    // A chapter is picked to be heard.
    if (!handler.isPlaying) handler.play();
    return;
  }
  showUndoSnack(context, context.l10n.episodeJumped(formatDuration(to.inMilliseconds)), () {
    // Another episode since: its place is not this one.
    if (handler.currentTrack?.id == track) ctrl.seek(before);
  });
}

/// Shift+← and Shift+→: the skips from the keyboard, on the open player.
Map<ShortcutActivator, VoidCallback> episodeSkipKeys(WidgetRef ref) => {
  const SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true): () => ref.read(audioHandlerProvider).rewind(),
  const SingleActivator(LogicalKeyboardKey.arrowRight, shift: true): () => ref.read(audioHandlerProvider).fastForward(),
};

/// Title on up to three lines (all of it with large text), podcast and date.
class EpisodeHeading extends ConsumerWidget {
  const EpisodeHeading({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final published = ref.watch(episodeOfTrackProvider(track.id).select((e) => e.value?.publishedAt));
    final large = largeEpisodeText(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            track.title,
            maxLines: large ? null : 3,
            overflow: large ? null : TextOverflow.ellipsis,
            // Smaller than a song's: these titles are sentences.
            style: theme.titleLarge?.copyWith(fontSize: 19),
          ),
          Text(
            [
              ?track.artist,
              if (published != null)
                DateFormat.yMMMd(Localizations.localeOf(context).toString())
                    .format(DateTime.fromMillisecondsSinceEpoch(published)),
            ].join(', '),
            maxLines: large ? null : 1,
            overflow: large ? null : TextOverflow.ellipsis,
            style: theme.bodyLarge?.copyWith(color: context.cc.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Above this text size the episode player drops its cover and scrolls the middle.
bool largeEpisodeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) >= 1.5;

/// The chapter playing, «3 di 6»: opens the chapters. Nothing without chapters.
class EpisodeChapterChip extends ConsumerWidget {
  const EpisodeChapterChip({super.key, required this.track, required this.onOpen});

  final Track track;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chapters = watchChapters(ref, track.id);
    if (chapters.isEmpty) return const SizedBox.shrink();
    final at = ref.watch(positionProvider.select((p) => chapterIndexAt(chapters, p.value ?? Duration.zero)));
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final large = largeEpisodeText(context);
    // Before the first chapter begins (an intro) the chip names the list.
    final name = at < 0 ? l.panelChapters : chapterName(context, chapters, at);
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap4),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: cc.text.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(CcDims.rSheet),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: CcDims.gap48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap4),
                  child: Row(
                    spacing: CcDims.gap8,
                    children: [
                      const Icon(Icons.format_list_bulleted_rounded, size: 20),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: large ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.titleSmall,
                        ),
                      ),
                      if (at >= 0)
                        Text(l.chapterOf(at + 1, chapters.length), style: theme.labelMedium?.copyWith(color: cc.textMuted)),
                      const Icon(Icons.chevron_right_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
