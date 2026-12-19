import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:codecore/data/repositories/track_trim.dart';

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
import '../../widgets/broken_ring_painter.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/motion.dart' show SpinWhilePlaying;
import '../../../core/text/format_utils.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/radio_art.dart';
import '../../widgets/section_header.dart';
import '../library/album_detail_screen.dart';
import '../now_playing/now_playing_screen.dart' show playContextName;
import '../playlists/playlist_detail_screen.dart';
import 'home_row.dart';
import 'resume_wheel.dart';

/// «Riprendi»: the latest thing played big in the middle, the others on an open arc
/// around it (D-725, F-21). Hidden when empty; with few items the arc has fewer slots.
class ResumeList extends ConsumerWidget {
  const ResumeList({super.key, this.wide = false});

  /// Desktop: the full list of the items sits right of the wheel.
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(resumeItemsProvider);
    if (items.isEmpty) return const SizedBox.shrink();
    final seen = <ResumeArea, int>{};
    final slots = [
      for (final r in items)
        _slot(
          context,
          ref,
          r,
          'resume-${r.area.name}${seen.update(r.area, (n) => n + 1, ifAbsent: () => 0) == 0 ? '' : '-${seen[r.area]}'}',
        ),
    ];
    return _ringBlock(context, slots);
  }

  Widget _ringBlock(BuildContext context, List<_Slot> slots) {
    final l = context.l10n;
    return HomeBlock(
      header: SectionHeader(l.homeResume),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CcDims.gap12,
            0,
            CcDims.gap12,
            CcDims.gap12,
          ),
          child: ResumeWheel(
            list: wide
                ? (c, goTo) => _fullList(context, slots, c, goTo)
                : null,
            ids: [for (final s in slots) s.id],
            titles: [for (final s in slots) s.title],
            subtitles: [for (final s in slots) s.subtitle],
            tile: (i, size, t, toCenter, angle) =>
                _tile(context, slots[i], i, size, t, toCenter, angle),
            // The middle cover already speaks for it: the button is for the eyes.
            action: (c) => ExcludeSemantics(
              child: FilledButton.icon(
                onPressed: slots[c].onTap,
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: Text(l.homeResume),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Desktop: every item as a row (the mockup's list), the middle one marked.
  Widget _fullList(
    BuildContext context,
    List<_Slot> slots,
    int center,
    ValueChanged<int> goTo,
  ) {
    final cc = context.cc;
    return Column(
      children: [
        for (var i = 0; i < slots.length; i++)
          Material(
            color: i == center ? cc.surface2 : Colors.transparent,
            borderRadius: BorderRadius.circular(CcDims.rCard),
            child: InkWell(
              borderRadius: BorderRadius.circular(CcDims.rCard),
              // A wheel that does not turn (1-2 items) has nothing to bring over: the row acts.
              onTap: i == center || slots.length <= 2
                  ? slots[i].onTap
                  : () => goTo(i),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CcDims.gap12,
                    vertical: CcDims.gap4,
                  ),
                  child: Row(
                    children: [
                      ClipOval(child: slots[i].cover(36, 18)),
                      const SizedBox(width: CcDims.gap12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slots[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${slots[i].areaLabel}, ${slots[i].subtitle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: cc.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  _Slot _slot(BuildContext context, WidgetRef ref, ResumeItem r, String key) {
      final l = context.l10n;
      final source = ref.watch(playContextProvider);
      final ctrl = ref.read(playerControllerProvider);
      // What the queue plays now: a tap pauses/resumes it, never restarts it. The ring does
      // not watch the play state (it would rebuild at every play/pause).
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
      return _Slot(
        key: key,
        id: '${r.area.name}:${r.track?.id ?? r.entry?.id ?? r.radio?.stationId}',
        radio: r.area == ResumeArea.radio,
        areaLabel: areaLabel,
        playing: r.queueIndex != null,
        title: title,
        subtitle: subtitle,
        cover: (size, radius) => switch (r.area) {
          ResumeArea.track || ResumeArea.podcast => CoverImage(
            coverKey: t!.coverKey,
            size: size,
            radius: radius,
          ),
          ResumeArea.album => CoverImage(
            coverKey: e!.coverKey,
            size: size,
            radius: radius,
          ),
          ResumeArea.playlist => PlaylistCover(
            size: size,
            radius: radius,
            coverKeys: playlistCoverKeys(
              e is PlaylistEntry ? e.playlist.playlist.coverKey : null, const []),
          ),
          ResumeArea.radio => RadioArt(
            station: r.radio!.toStation(),
            size: size,
            circle: true,
          ),
          ResumeArea.daylist => _IconCover(
            icon: icon,
            size: size,
            radius: radius,
          ),
        },
        progress: t == null
            ? null
            : _fraction(t),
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

  /// One tile of the wheel: the middle one resumes and wears the progress ring, a side
  /// one comes to the middle (or resumes when the wheel does not turn).
  Widget _tile(
    BuildContext context,
    _Slot s,
    int i,
    double size,
    double t,
    VoidCallback? toCenter,
    double angle,
  ) {
    final core = t < .5;
    final p = s.progress;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: _SlotButton(
            slot: s,
            size: size,
            radius: size / 2,
            index: i,
            lead: core ? context.l10n.homeResume : null,
            spin: core && s.playing,
            onTap: core ? s.onTap : toCenter ?? s.onTap,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              // The ring fills as the item is played; the text keeps the figure.
              child: CustomPaint(
                painter: BrokenRingPainter(
                  progress: core ? (p ?? 0).clamp(0.0, 1.0) : 0,
                  color: core ? context.cc.accent : context.cc.textFaint,
                  track: core ? context.cc.surface3 : context.cc.textFaint,
                  // The break follows the tile round the wheel.
                  rotation: (angle + 180) * math.pi / 180,
                ),
              ),
            ),
          ),
        ),
      ],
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
    return from == null
        ? l.homeResumeQueue(n, m)
        : l.homeResumeQueueFrom(from, n, m);
  }

  /// An episode names its podcast (the artist column) and where it was left.
  String _trackSubtitle(BuildContext context, Track t) {
    final l = context.l10n;
    if (t.kind != kEpisodeKind) return l.homeMinutesLeft(_minutesLeft(t));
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

  // The saved position is absolute in the file (D-1062): the bar runs over the played part only.
  double _fraction(Track t) {
    final played = playedDurationMs(t), position = t.resumePositionMs;
    return played <= 0 || position == null ? 0 : ((position - (t.trimStartMs ?? 0)) / played).clamp(0.0, 1.0);
  }
}

/// What one item of the ring needs: its texts, cover and tap.
class _Slot {
  const _Slot({
    required this.key,
    required this.id,
    required this.areaLabel,
    required this.title,
    required this.subtitle,
    required this.cover,
    required this.onTap,
    this.playing = false,
    this.progress,
    this.radio = false,
  });

  final bool radio, playing;
  final String key, id, areaLabel, title, subtitle;
  final Widget Function(double size, double radius) cover;
  final VoidCallback? onTap;
  final double? progress;
}

/// A cover that taps: at least 48 dp, read by screen readers as «lead, area, title, detail».
class _SlotButton extends StatelessWidget {
  const _SlotButton({
    required this.slot,
    required this.size,
    required this.radius,
    required this.index,
    required this.onTap,
    this.lead,
    this.spin = false,
  });

  final _Slot slot;
  final double size, radius;
  final int index;
  final String? lead;
  final bool spin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // The cover sits inside the ring: 5 dp in from the edge.
    const inset = 5.0;
    // Built once at the big size, scaled to the tile (no new image decode per frame).
    const base = resumeWheelCoreSize - 2 * inset;
    final cover = FittedBox(
      child: SizedBox.square(
        dimension: base,
        child: slot.cover(base, base / 2),
      ),
    );
    return Semantics(
      key: ValueKey(slot.key),
      container: true,
      button: onTap != null,
      sortKey: OrdinalSortKey(index.toDouble()),
      label:
          '${lead == null ? '' : '$lead, '}${slot.areaLabel}, ${slot.title}, ${slot.subtitle}',
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(inset),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: onTap,
            child: spin
                // Only the middle one, and only the queue that plays (D-11, F-1504).
                ? SpinWhilePlaying(
                    trackKey: slot.key,
                    child: cover,
                  )
                : cover,
          ),
        ),
      ),
    );
  }
}

/// The daylist has no cover of its own: its icon on a plain tile.
class _IconCover extends StatelessWidget {
  const _IconCover({
    required this.icon,
    required this.size,
    required this.radius,
  });

  final IconData icon;
  final double size, radius;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: cc.accentSoft, size: size / 2),
    );
  }
}
