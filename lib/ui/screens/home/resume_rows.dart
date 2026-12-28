import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../data/db/app_database.dart';
import '../../../services/audio/track_clip.dart' show resumeInPartMs;
import '../../../data/repositories/home_sections.dart';
import '../../../data/repositories/library_entries.dart' show AlbumEntry, PlaylistEntry;
import '../../../data/repositories/radio_repository.dart';
import '../../../data/repositories/track_kinds.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/daylist_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext, playContextProvider;
import '../../../providers/resume_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/radio_art.dart';
import '../../widgets/section_header.dart';
import '../library/album_detail_screen.dart';
import '../now_playing/now_playing_screen.dart' show playContextName;
import '../playlists/playlist_detail_screen.dart';
import 'resume_carousel.dart';

/// «Riprendi»: the latest things played, newest first, as a carousel (D-725, D-1446).
/// Hidden when empty.
class ResumeList extends ConsumerWidget {
  const ResumeList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(resumeItemsProvider);
    if (items.isEmpty) return const SizedBox.shrink();
    final seen = <ResumeArea, int>{};
    // No surface around it: the covers start at the page margin, like the header.
    return Padding(
      padding: EdgeInsets.symmetric(vertical: CcDims.blockPad),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            SectionHeader(context.l10n.homeResume),
            ResumeCarousel(
              slots: [
                for (final r in items)
                  _slot(
                    context,
                    ref,
                    r,
                    'resume-${r.area.name}${seen.update(r.area, (n) => n + 1, ifAbsent: () => 0) == 0 ? '' : '-${seen[r.area]}'}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ResumeSlot _slot(BuildContext context, WidgetRef ref, ResumeItem r, String key) {
      final l = context.l10n;
      final source = ref.watch(playContextProvider);
      final ctrl = ref.read(playerControllerProvider);
      // What the queue plays now: a tap pauses/resumes it, never restarts it.
      final nowTap = ctrl.togglePlayPause;
      final t = r.track, e = r.entry;
      final album = e is AlbumEntry ? e : null;
      final (icon, areaLabel) = switch (r.area) {
        ResumeArea.track => (Icons.music_note_rounded, l.resumeAreaTrack),
        ResumeArea.podcast => (Icons.podcasts_rounded, l.podcastsTitle),
        ResumeArea.album => (Icons.album_rounded, l.albums),
        ResumeArea.playlist => (Icons.queue_music, l.navPlaylists),
        ResumeArea.radio => (Icons.radio, l.radioTitle),
        ResumeArea.daylist => (Icons.auto_awesome, l.daylistTitle),
      };
      final title = switch (r.area) {
        ResumeArea.track || ResumeArea.podcast => t!.title,
        ResumeArea.album => _orElse(e!.title, l.unknownAlbum),
        ResumeArea.playlist => _orElse(e!.title, l.navPlaylists),
        ResumeArea.radio => r.radio!.name,
        ResumeArea.daylist => l.daylistTitle,
      };
      final subtitle = switch (r.area) {
        _ when r.queueIndex != null => _queueSubtitle(context, r, source),
        ResumeArea.track || ResumeArea.podcast =>
          t!.resumePositionMs != null
              ? _trackSubtitle(context, t)
              : (t.artist ?? l.unknownArtist),
        ResumeArea.album =>
          album!.variousArtists ? l.variousArtists : (album.artist ?? l.unknownArtist),
        ResumeArea.playlist => l.tracksCount(e!.count),
        ResumeArea.radio || ResumeArea.daylist => areaLabel,
      };
      // The radio and the daylist say their type only once, so does a track of a queue.
      final meta = subtitle == areaLabel
          ? areaLabel
          : r.area == ResumeArea.track && r.queueIndex != null && source == null
          ? subtitle
          : '$areaLabel, $subtitle';
      // A small card has one line: where it was left, else what it is.
      final short = switch (r.area) {
        _ when r.queueIndex != null => l.homeResumeQueue(r.queueIndex! + 1, r.queueLength!),
        ResumeArea.track || ResumeArea.podcast when t!.resumePositionMs != null =>
          l.durationMinutes(_minutesLeft(t)),
        ResumeArea.playlist => subtitle,
        _ => areaLabel,
      };
      return ResumeSlot(
        key: key,
        id: '${r.area.name}:${r.track?.id ?? r.entry?.id ?? r.radio?.stationId}',
        title: title,
        meta: meta,
        short: short,
        label: [areaLabel, title, if (subtitle != areaLabel) subtitle].join(', '),
        cover: switch (r.area) {
          ResumeArea.track || ResumeArea.podcast => CoverImage(
            coverKey: t!.coverKey,
            size: kResumeLead,
            radius: CcDims.rGrid,
          ),
          ResumeArea.album => CoverImage(
            coverKey: e!.coverKey,
            size: kResumeLead,
            radius: CcDims.rGrid,
          ),
          ResumeArea.playlist => PlaylistCover(
            size: kResumeLead,
            radius: CcDims.rGrid,
            coverKeys: playlistCoverKeys(
              e is PlaylistEntry ? e.playlist.playlist.coverKey : null, const []),
          ),
          ResumeArea.radio => RadioArt(
            station: r.radio!.toStation(),
            size: kResumeLead,
            radius: CcDims.rGrid,
          ),
          ResumeArea.daylist => _IconCover(icon: icon),
        },
        progress: r.progress,
        live: r.queueIndex == null ? null : (r.queueIndex!, r.queueLength!),
        onTap: switch (r.area) {
          ResumeArea.track || ResumeArea.podcast =>
            r.queueIndex != null ? nowTap : () => ctrl.playFromList([t!], 0),
          ResumeArea.album => () => ShellNav.open<void>(
            context,
            AlbumDetailScreen(album: album!.album),
          ),
          ResumeArea.playlist =>
            () => e is! PlaylistEntry
                ? null
                : ShellNav.open<void>(
                    context,
                    PlaylistDetailScreen(playlist: e.playlist.playlist),
                  ),
          ResumeArea.radio => () => ctrl.playStations(
            [r.radio!.toStation()],
            0,
            context: PlayContext(PlayContextKind.radio, r.radio!.name),
          ),
          ResumeArea.daylist =>
            r.queueIndex != null
                ? nowTap
                : () => ref.read(daylistActionsProvider).play(),
        },
      );
    }

  /// A blank title (empty tag or name) reads as the fallback too, not only null.
  String _orElse(String? title, String fallback) =>
      title == null || title.trim().isEmpty ? fallback : title;

  String _queueSubtitle(
    BuildContext context,
    ResumeItem r,
    PlayContext? source,
  ) {
    final l = context.l10n;
    final from = playContextName(l, source);
    final n = r.queueIndex! + 1, m = r.queueLength!;
    if (from != null) return l.homeResumeQueueFrom(from, n, m);
    // Alone it starts the line, after the type it does not.
    return r.area == ResumeArea.track ? l.homeResumeQueue(n, m) : l.homeResumeQueueLower(n, m);
  }

  /// An episode names its podcast (the artist column) and where it was left.
  String _trackSubtitle(BuildContext context, Track t) {
    final l = context.l10n;
    if (t.kind != kEpisodeKind) return l.homeEpisodeLeft(_minutesLeft(t));
    return [
      if (t.artist != null) t.artist!,
      l.resumeFrom(formatDuration(resumeInPartMs(t))),
      l.homeEpisodeLeft(_minutesLeft(t)),
    ].join(', ');
  }

  int _minutesLeft(Track t) {
    final left = (t.trimEndMs ?? t.durationMs) - (t.resumePositionMs ?? t.trimStartMs ?? 0);
    return (left / 60000).ceil().clamp(1, 1 << 30);
  }
}

/// The daylist has no cover of its own: its icon on a plain tile.
class _IconCover extends StatelessWidget {
  const _IconCover({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.rGrid),
      ),
      child: SizedBox.square(
        dimension: kResumeLead,
        child: Icon(icon, color: cc.accentSoft, size: kResumeLead / 2),
      ),
    );
  }
}
