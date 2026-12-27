import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/queue_id.dart';
import '../../../core/share/share_fragment.dart' show SharedFragment, SharedRow;
import '../../../core/text/format_utils.dart' show formatDuration;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show currentTrackProvider, isPlayingProvider, onlineEntriesProvider;
import '../../../services/online/catalog/external_collection.dart';
import '../../theme/tokens.dart';
import '../../widgets/equalizer_bars.dart';
import '../../widgets/net_thumbnail.dart';
import 'shared_page_parts.dart' show sharedLine, sharedText, sharedWide;
import '../../widgets/library_mark.dart';
import '../../../providers/library_mark_providers.dart';

/// Which found row is the track playing now: an online result's index key, or `lib:<id>` for a library track.
final sharedPlayingKeyProvider = Provider<String?>((ref) {
  final id = ref.watch(currentTrackProvider.select((t) => t.value?.id));
  if (id == null) return null;
  if (!QueueId(id).isOnline) return 'lib:$id';
  return ref.watch(onlineEntriesProvider)?.entryOf(QueueId(id))?.result.indexKey;
});

/// A cover tile with nothing to show yet: flat, no icon (mockup `.skb`).
class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.size, required this.radius});

  final double size, radius;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: context.cc.surface2, borderRadius: BorderRadius.circular(radius)),
    ),
  );
}

/// The spinner of a row being linked (mockup `.spin`): a 20 dp ring of the line colour with a quarter in the accent,
/// one turn every 0.9 s, linear; still under «Riduci animazioni».
class _RowSpinner extends StatefulWidget {
  const _RowSpinner();

  @override
  State<_RowSpinner> createState() => _RowSpinnerState();
}

class _RowSpinnerState extends State<_RowSpinner> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return RepaintBoundary(
      child: RotationTransition(
        key: const ValueKey('shared-row-spinner'),
        turns: _c,
        child: CustomPaint(size: const Size.square(20), painter: _RingPainter(sharedLine(context), cc.accent)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.track, this.arc);

  final Color track, arc;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 2.5;
    final rect = (Offset.zero & size).deflate(w / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawArc(rect, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(rect, -math.pi / 2, math.pi / 2, false, p..color = arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.track != track || old.arc != arc;
}

/// The bars of the row playing now; follows play and pause on its own, so only this leaf rebuilds on a pause.
class _RowBars extends ConsumerWidget {
  const _RowBars();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      EqualizerBars(playing: ref.watch(isPlayingProvider).value ?? false);
}

/// The top of a shared list: a 2x2 mosaic of the covers found so far, the name and «N brani · M min».
class SharedPlaylistHeader extends StatelessWidget {
  const SharedPlaylistHeader({super.key, required this.fragment, required this.matches, required this.linked, this.actions, this.viaLink = true});

  final SharedFragment fragment;
  final List<TrackMatch> matches;

  /// False offline or without YouTube: the mosaic stays empty.
  final bool linked;

  /// Wide window only: the buttons sit beside the cover, under the text (D-721).
  final Widget? actions;

  /// False for a received file: no «Condivisa con un link» line.
  final bool viaLink;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final wide = sharedWide(context);
    final box = wide ? 200.0 : 112.0, tileSize = (box - 2) / 2;
    final covers = [
      if (linked)
        for (final m in matches)
          if (m is TrackReadyOnline && m.result.thumbnailUrl != null) m.result.thumbnailUrl!,
    ];
    final seconds = [for (final r in fragment.rows) r.seconds];
    final count = fragment.rows.length;
    final sub = seconds.every((s) => s != null) && count > 0
        ? l.sharedCountMinutes(count, (seconds.fold<int>(0, (a, s) => a + s!) / 60).round())
        : l.tracksCount(count);
    Widget tile(int k) => k < covers.length
        ? NetThumbnail(url: covers[k], width: tileSize, height: tileSize, radius: 0, icon: Icons.music_note_rounded)
        : SizedBox.square(dimension: tileSize);
    final mosaic = ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ColoredBox(
          color: cc.surface3,
          child: SizedBox(
            width: box,
            height: box,
            child: Column(
              children: [
                Row(children: [tile(0), const SizedBox(width: CcDims.gap2), tile(1)]),
                const SizedBox(height: CcDims.gap2),
                Row(children: [tile(2), const SizedBox(width: CcDims.gap2), tile(3)]),
              ],
            ),
          ),
        ),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            fragment.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: sharedText(context, 23, 800, color: cc.text, height: 1.15, spacing: -0.345),
          ),
        ),
        const SizedBox(height: CcDims.gap4),
        Text(viaLink ? '$sub\n${l.sharedViaLink}' : sub, style: sharedText(context, 13.5, 400, color: cc.npSecondary, height: 1.35)),
        if (wide && actions != null) ...[const SizedBox(height: CcDims.gap16), actions!],
      ],
    );
    // Large text: the title column beside the mosaic is too narrow and breaks words, so the mosaic goes above it.
    final stacked = !wide && MediaQuery.textScalerOf(context).scale(23) >= 23 * 1.5;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, CcDims.gap4, 0, CcDims.gap8),
      child: stacked
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mosaic, const SizedBox(height: CcDims.gap14), text])
          : Row(
              crossAxisAlignment: wide ? CrossAxisAlignment.end : CrossAxisAlignment.center,
              children: [mosaic, const SizedBox(width: CcDims.gap14), Expanded(child: text)],
            ),
    );
  }
}

/// One row of a shared list. Text and length come from the link; the cover and the playable result arrive when the
/// row is found. A row not found stays, grey, with «Cerca». [onShown] runs once, when the row is first built.
class SharedPlaylistRow extends ConsumerStatefulWidget {
  const SharedPlaylistRow({
    super.key,
    required this.row,
    required this.match,
    required this.waiting,
    required this.onShown,
    required this.onTap,
    this.onFind,
    this.failed = false,
    this.onRetry,
    this.libraryTag = false,
  });

  final SharedRow row;
  final TrackMatch match;

  /// Lookups are running (not offline, not the lite build): a pending row shows its spinner.
  final bool waiting;

  /// The lookup could not be done (not «not found»): the row is grey like a missing one and offers «Riprova».
  final bool failed;
  final VoidCallback onShown;

  /// «Cerca a mano»; null without a music search.
  final VoidCallback? onFind;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;

  /// A received file's page: a row already in the library says «In libreria».
  final bool libraryTag;

  @override
  ConsumerState<SharedPlaylistRow> createState() => _SharedPlaylistRowState();
}

class _SharedPlaylistRowState extends ConsumerState<SharedPlaylistRow> {
  @override
  void initState() {
    super.initState();
    // After the frame: the lookup may change a provider, which cannot happen while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final r = widget.row;
    final m = widget.match;
    final found = switch (m) {
      TrackReadyOnline(:final result) => (
        title: result.title,
        artist: result.artists.isNotEmpty ? result.artists.join(', ') : result.channel,
        ms: result.duration?.inMilliseconds,
        cover: result.thumbnailUrl,
      ),
      TrackReadyLibrary(:final track) => (title: track.title, artist: track.artist ?? '', ms: track.durationMs, cover: null),
      _ => null,
    };
    // The link's own words win; a row without them (an old link) takes the found one's.
    final title = (r.title ?? '').isNotEmpty ? r.title! : (found?.title ?? l.sharedUntitledRow);
    final artist = (r.artist ?? '').isNotEmpty ? r.artist! : (found?.artist ?? '');
    final ms = r.seconds != null ? r.seconds! * 1000 : found?.ms;
    final dur = ms == null ? '' : formatDuration(ms);
    if (m is TrackNotFound) return _notFound(context, title, artist);
    if (widget.failed && m is TrackPending) return _unchecked(context, title, artist);
    final inLib = widget.libraryTag && m is TrackReadyLibrary;
    final label = [title, if (artist.isNotEmpty) artist, if (inLib) l.sharedInLibrary, if (dur.isNotEmpty) dur].join(', ');
    final waiting = m is TrackPending && widget.waiting;
    final key = switch (m) {
      TrackReadyOnline(:final result) => result.indexKey,
      TrackReadyLibrary(:final track) => 'lib:${track.id}',
      _ => null,
    };
    final now = key != null && ref.watch(sharedPlayingKeyProvider.select((k) => k == key));
    final cover = found?.cover;
    return Semantics(
      label: label,
      button: widget.onTap != null,
      onTap: widget.onTap,
      child: InkWell(
        excludeFromSemantics: true,
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
            child: Row(
              children: [
                _marked(
                  m,
                  Stack(
                    children: [
                      if (cover == null)
                        const _Skeleton(size: 48, radius: CcDims.rGrid)
                      else
                        NetThumbnail(url: cover, width: 48, height: 48, radius: CcDims.rGrid, icon: Icons.music_note_rounded),
                      if (now) const _RowBars(),
                    ],
                  ),
                ),
                const SizedBox(width: CcDims.gap12),
                Expanded(child: ExcludeSemantics(child: _texts(context, title, artist, now ? (cc.isLight ? cc.accent : cc.accentSoft) : cc.text, cc.npSecondary, tag: inLib ? l.sharedInLibrary : null))),
                const SizedBox(width: CcDims.gap12),
                if (waiting)
                  const _RowSpinner()
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 36),
                    child: ExcludeSemantics(child: Text(dur, textAlign: TextAlign.right, style: sharedText(context, 13, 400, color: cc.textMuted, height: 1.4, tabular: true))),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The «+»/check on the cover of a row whose song is found.
  Widget _marked(TrackMatch m, Widget cover) => switch (m) {
    TrackReadyOnline(:final result) => LibraryMark(subjects: [MarkSubject.online(result)], child: cover),
    TrackReadyLibrary(:final track) => TrackMark(track: track, child: cover),
    _ => cover,
  };

  Widget _texts(BuildContext context, String title, String artist, Color titleColor, Color artistColor, {String? tail, String? tag}) {
    final sub = [if (artist.isNotEmpty) artist, ?tail].join(', ');
    final cc = context.cc;
    // At large text the status pill goes under the artist: it must never be cut («In libr…»).
    final stack = MediaQuery.textScalerOf(context).scale(13) > 18;
    final subText = Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: sharedText(context, 13, 400, color: artistColor, height: 1.4));
    Widget pill(double left) => Container(
      margin: EdgeInsets.only(left: left),
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: 2),
      decoration: BoxDecoration(color: cc.accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
      child: Text(tag!, maxLines: stack ? null : 1, overflow: stack ? null : TextOverflow.ellipsis, style: sharedText(context, 11, 700, color: cc.isLight ? cc.accentText : cc.accentSoft)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: sharedText(context, 14, 600, color: titleColor, height: 1.4)),
        if (sub.isNotEmpty && (tag == null || !stack))
          Row(
            children: [
              Flexible(child: subText),
              if (tag != null) Flexible(child: pill(CcDims.gap6)),
            ],
          )
        else if (sub.isNotEmpty)
          subText,
        if (tag != null && (sub.isEmpty || stack)) Align(alignment: Alignment.centerLeft, child: pill(0)),
      ],
    );
  }

  Widget _notFound(BuildContext context, String title, String artist) {
    final l = context.l10n;
    // Nothing to search with (an old link without words): no button, the row only says it is missing.
    final words = (widget.row.title ?? '').isNotEmpty || (widget.row.artist ?? '').isNotEmpty;
    return _greyRow(
      context,
      title,
      artist,
      icon: Icons.search_rounded,
      tail: l.sharedNotFoundRow,
      button: words && widget.onFind != null ? (key: 'shared-row-find', label: l.sharedFind, semantics: l.sharedFindLabel(title), onTap: widget.onFind!) : null,
    );
  }

  /// A row whose lookup failed for a passing reason: the look of a missing one (mockup `.nf`), with «Riprova».
  Widget _unchecked(BuildContext context, String title, String artist) {
    final l = context.l10n;
    return _greyRow(
      context,
      title,
      artist,
      icon: Icons.refresh_rounded,
      tail: l.sharedCheckRow,
      button: widget.onRetry == null
          ? null
          : (key: 'shared-row-retry', label: l.retry, semantics: l.sharedRetryLabel(title), onTap: widget.onRetry!),
    );
  }

  Widget _greyRow(
    BuildContext context,
    String title,
    String artist, {
    required IconData icon,
    required String tail,
    required ({String key, String label, String semantics, VoidCallback onTap})? button,
  }) {
    final cc = context.cc;
    return Semantics(
      container: true,
      label: '$title: $tail',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
          child: Row(
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rGrid)),
                    child: Icon(icon, size: 22, color: cc.npSecondary),
                  ),
                ),
              ),
              const SizedBox(width: CcDims.gap12),
              Expanded(child: ExcludeSemantics(child: _texts(context, title, artist, cc.npSecondary, cc.npSecondary, tail: tail))),
              if (button != null) ...[
                const SizedBox(width: CcDims.gap12),
                Semantics(
                  container: true, // its own node: the row's label must not swallow the button's
                  button: true,
                  label: button.semantics,
                  onTap: button.onTap,
                  excludeSemantics: true,
                  child: OutlinedButton(
                    key: ValueKey(button.key),
                    onPressed: button.onTap,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(CcDims.gap48, CcDims.gap48),
                      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap14),
                      shape: const StadiumBorder(),
                      side: BorderSide(color: sharedLine(context), width: 1.5),
                      textStyle: sharedText(context, 13, 700),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 18),
                        const SizedBox(width: CcDims.gap6),
                        Text(button.label),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
