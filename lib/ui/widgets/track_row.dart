import 'package:codecore/data/repositories/track_trim.dart';
import 'dart:math' as math;


import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../services/audio/track_clip.dart' show resumeInPartMs;
import '../../data/repositories/track_kinds.dart' show kStreamKind, TrackQueueId;
import '../../l10n/l10n_ext.dart';
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show currentTrackProvider, isPlayingProvider;
import '../../core/platform.dart';
import '../../providers/selection_providers.dart';
import '../theme/app_theme.dart' show ccIconDensity;
import '../theme/tokens.dart';
import 'cover_image.dart';
import 'favorite_actions.dart';
import '../../core/text/format_utils.dart';
import 'progress_frame.dart';
import 'ring_progress.dart' show NowPlayingDot;
import 'online_queue_row.dart';
import 'equalizer_bars.dart';
import 'match_text.dart';
import 'preview_cover.dart';
import 'track_actions.dart';
import 'track_drag.dart';
import 'track_row_selection.dart';
import 'motion.dart';
import 'show_msg.dart';
import 'action_catalog.dart';
import 'library_mark.dart';
import 'context_menu.dart';
part 'track_row/leading.dart';
part 'track_row/tail.dart';
part 'track_row/live.dart';
part 'track_row/swipe.dart';


enum TrackRowVariant {
  /// Cover, title, «artist · album».
  standard,

  /// Track number, then a small cover; artist only when it differs.
  album,

  /// Drag handle on the right (needs [TrackRow.reorderIndex]).
  queue,

  /// Round ＋/✓ on the right (selection lists).
  pick,
}

/// Whether a row [maxWidth] wide shows its columns (the table layout).
bool trackRowWide(BuildContext context, double maxWidth) =>
    MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint && maxWidth >= 520;

/// Width of the track number column: grows with large text, so three digits are not cut.
double trackNumberWidth(BuildContext context, {required bool wide}) => math.max(
  wide ? 40.0 : 28.0,
  MediaQuery.textScalerOf(context).scale(Theme.of(context).textTheme.labelSmall?.fontSize ?? 11) * 2,
);

Widget _trackNumber(BuildContext context, int? n) => Text(
  n == null ? '' : '$n',
  maxLines: 1,
  softWrap: false,
  textAlign: TextAlign.center,
  style: Theme.of(context).textTheme.labelSmall,
);

/// The only track row of the app. Fixed height: pair it with `itemExtent`
/// from `trackRowExtentOf`.
class TrackRow extends StatefulWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.onTap,
    this.variant = TrackRowVariant.standard,
    this.isCurrent = false,
    this.isPlaying = false,
    this.compact = false,
    this.onMore,
    this.onMoreAt,
    this.onFavorite,
    this.onLongPress,
    this.onSecondaryTap,
    this.index,
    this.albumArtist,
    this.picked = false,
    this.reorderIndex,
    this.selectionMode = false,
    this.selected = false,
    this.selectedPosition,
    this.subtitleSuffix,
    this.keepSuffix = false,
    this.times = 1,
    this.albumAsSubtitle = false,
    this.artistColumn = false,
    this.equalizer = false,
    this.highlight,
  });

  /// The searched text, marked in title, artist and album (see [MatchText]).
  final String? highlight;

  /// The queue's playing row: equalizer bars over the cover, no progress frame and no divider.
  final bool equalizer;

  final Track track;
  final VoidCallback onTap;
  final TrackRowVariant variant;
  final bool isCurrent, isPlaying, compact, picked;

  /// Wide row only: the artist gets a column of its own (a `TrackTable`) instead of sitting under the title.
  final bool artistColumn;

  /// The list is in selection mode: a tick box replaces the cover or number,
  /// and a picked row ([selected]) is tinted. Same height either way.
  final bool selectionMode, selected;

  /// Place of a picked row in the order of the picks (1-based).
  final int? selectedPosition;

  /// Appended to the subtitle (the time of a listen in the history).
  final String? subtitleSuffix;

  /// [subtitleSuffix] is never cut: what comes before it gives way.
  final bool keepSuffix;

  /// Times in a row this one row stands for (the history): «× 3» from two on.
  final int times;

  /// The subtitle shows the album instead of the artist (artist page).
  final bool albumAsSubtitle;

  final VoidCallback? onMore, onFavorite, onLongPress;

  /// The ⋮ of a desktop, with the global point under the button (the menu opens there); else [onMore].
  final void Function(Offset position)? onMoreAt;

  /// Right click on desktop; receives the global pointer position.
  final void Function(Offset position)? onSecondaryTap;

  /// 1-based position shown in the wide «#» column (track number if null); in
  /// the queue variant also between cover and title of a narrow row (the block).
  final int? index;

  /// Album variant: the artist is hidden when it equals this one.
  final String? albumArtist;

  /// Position inside a `ReorderableListView` for the drag handle.
  final int? reorderIndex;

  @override
  State<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends State<TrackRow> {
  bool _hover = false;
  bool _focused = false;

  /// The wide row hides its ⋮ until the pointer is over it or focus is in it;
  /// a touch screen has no hover, so it always shows.
  bool _revealMore(BuildContext context) =>
      _hover ||
      _focused ||
      switch (Theme.of(context).platform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.fuchsia => true,
        _ => false,
      };
  /// Columns (# · title · album · duration) only when the row itself is wide
  /// enough: the desktop side panel is 320 px inside a wide window.
  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width < CcDims.wideBreakpoint
      // A phone is never wide: no layout callback per row while scrolling.
      ? _row(context, false)
      : LayoutBuilder(builder: (context, c) => _row(context, trackRowWide(context, c.maxWidth)));

  /// The «+»/check is on the cover (or the number): it already says «streaming».
  bool get _marked => !widget.selectionMode && widget.variant != TrackRowVariant.pick;

  /// Wide library rows have the heart in a column of the tail; elsewhere it leads the subtitle.
  bool _subtitleHeart(bool wide) =>
      widget.track.isFavorite && (!wide || widget.variant == TrackRowVariant.queue || widget.variant == TrackRowVariant.pick);

  Widget _titleBlock(BuildContext context, String titleSub, bool saved, bool heart) {
    final cc = context.cc;
    final theme = Theme.of(context);
    final t = widget.track;
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
      color: widget.isCurrent ? cc.accentText : cc.text,
    );
    return ExcludeSemantics(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (saved && !_marked)
            Row(
              children: [
                Flexible(
                  child: MatchText(t.title, widget.highlight, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
                ),
                const SizedBox(width: CcDims.gap4),
                Icon(Icons.cloud_outlined, size: 14, color: cc.textMuted),
              ],
            )
          else
            MatchText(t.title, widget.highlight, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
          if (heart)
            Row(
              children: [
                Icon(Icons.favorite_rounded, size: 14, color: cc.accent),
                if (titleSub.isNotEmpty) ...[
                  const SizedBox(width: CcDims.gap4),
                  Expanded(child: _subtitleLine(context, titleSub, theme.textTheme.bodyMedium)),
                ],
              ],
            )
          else if (titleSub.isNotEmpty)
            _subtitleLine(context, titleSub, theme.textTheme.bodyMedium),
        ],
      ),
    );
  }

  /// With large text a history row has no room for a chip beside the title: the time comes first, then «× 3».
  bool _timeFirst(BuildContext context) =>
      widget.keepSuffix && widget.subtitleSuffix != null && MediaQuery.textScalerOf(context).scale(10) >= 13;

  Widget _subtitleLine(BuildContext context, String text, TextStyle? style) {
    Widget line(String s) => MatchText(s, widget.highlight, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final suffix = widget.subtitleSuffix;
    if (!widget.keepSuffix || suffix == null) return line(text);
    // No artist: [text] is the time alone, there is no separator to cut.
    final rest = text.length <= suffix.length ? '' : text.substring(0, text.length - suffix.length - 2);
    if (_timeFirst(context)) {
      return line([suffix, if (widget.times > 1) context.l10n.historyRepeat(widget.times), if (rest.isNotEmpty) rest].join(', '));
    }
    if (rest.isEmpty) return line(text);
    return Row(
      children: [
        Flexible(child: line(rest)),
        Text(', $suffix', maxLines: 1, style: style),
      ],
    );
  }

  Widget _wideRow(BuildContext context, Widget titleBlock, double cover, bool asColumn) {
    final theme = Theme.of(context);
    final t = widget.track;
    final num = widget.variant == TrackRowVariant.album
        ? t.trackNumber
        : widget.index;
    return Row(
      children: [
        SizedBox(
          width: trackNumberWidth(context, wide: true),
          // With the bars on the cover, the number stays.
          child: widget.isCurrent && !widget.equalizer
              ? const Center(child: NowPlayingDot())
              : _trackNumber(context, num),
        ),
        // Without the bars the dot already sits in the number column.
        _leading(context, cover, dot: widget.equalizer),
        const SizedBox(width: CcDims.gap12),
        // The chip sits inside the title column, so the columns of the other rows stay aligned.
        Expanded(
          flex: 5,
          child: widget.times > 1 && !_timeFirst(context)
              ? Row(children: [Expanded(child: titleBlock), _timesChip(context)])
              : titleBlock,
        ),
        if (asColumn) ...[
          const SizedBox(width: CcDims.gap12),
          Expanded(
            flex: 3,
            child: ExcludeSemantics(
              child: MatchText(
                t.artist ?? '',
                widget.highlight,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
        if (widget.variant != TrackRowVariant.album) ...[
          const SizedBox(width: CcDims.gap12),
          Expanded(
            flex: 3,
            child: MatchText(
              t.album ?? '',
              widget.highlight,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
        _wideTail(context),
      ],
    );
  }

  Widget _narrowRow(BuildContext context, Widget titleBlock, double cover) {
    final theme = Theme.of(context);
    final t = widget.track;
    return Row(
      children: [
        if (widget.variant == TrackRowVariant.album)
          SizedBox(width: trackNumberWidth(context, wide: false), child: _trackNumber(context, t.trackNumber)),
        _leading(context, cover),
        const SizedBox(width: CcDims.gap12),
        if (widget.variant == TrackRowVariant.queue && widget.index != null) QueueNumber(widget.index!),
        Expanded(child: titleBlock),
        if (widget.times > 1 && !_timeFirst(context)) _timesChip(context),
        _trimMark(context),
        if (widget.variant == TrackRowVariant.album)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: CcDims.gap8),
            child: Text(
              formatDuration(playedDurationMs(t)),
              style: theme.textTheme.labelSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        _trailing(context),
      ],
    );
  }

  Widget _row(BuildContext context, bool wide) {
    final cc = context.cc;
    final t = widget.track;
    final subtitle = _subtitle(context);
    final asColumn = wide && widget.artistColumn && widget.variant == TrackRowVariant.standard;
    final titleSub = asColumn ? _subtitle(context, artist: false) : subtitle;
    final cover = widget.compact || widget.variant == TrackRowVariant.album ? 40.0 : 48.0;
    // A saved stream (D-607): the cloud, and its words for the screen reader.
    final saved = t.kind == kStreamKind && t.saved;
    final titleBlock = _titleBlock(context, titleSub, saved, _subtitleHeart(wide && widget.variant != TrackRowVariant.pick));

    final Widget row;
    if (wide && widget.variant != TrackRowVariant.pick) {
      row = _wideRow(context, titleBlock, cover, asColumn);
    } else {
      row = _narrowRow(context, titleBlock, cover);
    }

    final tint = widget.selected
        ? cc.accentSoft.withValues(alpha: 0.16)
        : _hover && wide
        ? cc.surface2.withValues(alpha: 0.5)
        : Colors.transparent;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) => setState(() => _focused = f),
        child: Semantics(
          // One node named by title and artist (no empty twin: the cover's long press used to split it).
          button: true,
          label: [
            t.title,
            if (subtitle.isNotEmpty) subtitle,
            if (t.isFavorite) context.l10n.isFavoriteLabel,
            if (saved) context.l10n.storageModeStream,
            if (widget.times > 1) context.l10n.historyRepeatLabel(widget.times),
          ].join(', '),
          hint:
              widget.variant == TrackRowVariant.queue &&
                  widget.reorderIndex != null
              ? context.l10n.queueReorderHandle
              : null,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          selected: widget.selectionMode ? widget.selected : null,
          value: widget.selected
              ? (widget.selectedPosition == null
                    ? context.l10n.selectedRow
                    : context.l10n.selectedRowAt(widget.selectedPosition!))
              : null,
          child: ContextMenuKey(
            onOpen: (p) => widget.onSecondaryTap?.call(p),
            child: GestureDetector(
              // Right click only: its empty semantics tap would be TalkBack's.
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onSecondaryTapDown: widget.onSecondaryTap == null
                  ? null
                  : (d) => widget.onSecondaryTap!(d.globalPosition),
              child: Material(
                color: tint,
                child: _tappable(context, wide, cover, row),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Where the title of a narrow row starts, after the number and the cover.
  double _textStart(BuildContext context, double cover) =>
      (widget.variant == TrackRowVariant.album ? trackNumberWidth(context, wide: false) : 0) +
      (widget.variant == TrackRowVariant.pick ? cover : math.max(cover, CcDims.gap48)) +
      CcDims.gap12;

  /// [row] under its InkWell. A queue row's grip is outside: the row's long press would take the finger
  /// that waits before dragging.
  Widget _tappable(BuildContext context, bool wide, double cover, Widget row) {
    final cc = context.cc;
    final grips = widget.variant == TrackRowVariant.queue && widget.reorderIndex != null;
    final inked = InkWell(
      excludeFromSemantics: true,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // «Quaderno» row: 1 dp hairline in surface2 from the text on; none in the queue.
          if (widget.variant != TrackRowVariant.queue && !widget.equalizer)
            PositionedDirectional(
              start: CcDims.margin + (wide ? 0 : _textStart(context, cover)),
              end: CcDims.margin,
              bottom: 0,
              height: 1,
              child: ColoredBox(color: cc.separator),
            ),
          Padding(
            padding: EdgeInsetsDirectional.only(start: CcDims.margin, end: grips ? CcDims.margin + CcDims.gap48 : CcDims.margin),
            child: row,
          ),
        ],
      ),
    );
    if (!grips) return inked;
    // Over the InkWell, not beside it: the row keeps its own constraints (a reorderable list gives no height).
    return Stack(
      fit: StackFit.passthrough,
      children: [
        inked,
        PositionedDirectional(end: CcDims.margin, top: 0, bottom: 0, child: Center(child: _grip(context))),
      ],
    );
  }
}
