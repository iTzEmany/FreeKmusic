part of '../track_row.dart';

/// Right-hand side of [TrackRow]: favourite, duration and ⋮.
extension _TrackRowTail on _TrackRowState {
  /// Wide rows end with [heart slot] [duration] [more slot]: fixed widths so
  /// the columns line up whether or not the actions are visible.
  Widget _wideTail(BuildContext context) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final fav = widget.track.isFavorite;
    final showHeart = _hover || fav;
    if (widget.variant == TrackRowVariant.pick ||
        widget.variant == TrackRowVariant.queue) {
      return Row(
        children: [
          SizedBox(
            width: 56,
            child: _withTrimMark(
              context,
              Text(formatDuration(playedDurationMs(widget.track)), textAlign: TextAlign.end, style: theme.labelSmall),
            ),
          ),
          _trailing(context, true),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 40,
          child: showHeart && widget.onFavorite != null
              ? IconButton(
                  tooltip: fav ? l.removeFromFavorites : l.bulkAddToFavorites,
                  onPressed: widget.onFavorite,
                  visualDensity: ccIconDensity,
                  icon: HeartIcon(
                    favorite: fav,
                    size: 18,
                    color: fav ? cc.accent : cc.textMuted,
                  ),
                )
              : null,
        ),
        SizedBox(
          width: 56,
          child: _withTrimMark(
            context,
            Text(
              formatDuration(playedDurationMs(widget.track)),
              textAlign: TextAlign.center,
              style: theme.labelSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: widget.onMore == null
              ? null
              : _moreButton(context, visible: _revealMore(context)),
        ),
      ],
    );
  }

  /// The «× 3» of a repeated listen; its words are in the row's label.
  Widget _timesChip(BuildContext context) => ExcludeSemantics(
    child: Container(
      margin: const EdgeInsetsDirectional.only(start: CcDims.gap8),
      padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap4),
      decoration: BoxDecoration(color: context.cc.surface3, borderRadius: BorderRadius.circular(CcDims.rPill)),
      child: Text(context.l10n.historyRepeat(widget.times), style: Theme.of(context).textTheme.labelLarge),
    ),
  );

  /// Scissors of a trimmed track (R-393), spoken «tagliato»; nothing when the track is whole.
  Widget _trimMark(BuildContext context) {
    final t = widget.track;
    if (t.trimStartMs == null && t.trimEndMs == null) return const SizedBox.shrink();
    return Semantics(
      label: context.l10n.trimmedLabel,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: CcDims.gap4),
          child: Icon(Icons.content_cut_rounded, size: 16, color: context.cc.accentSoft),
        ),
      ),
    );
  }

  /// [duration] with the scissors before it, scaled to fit its fixed column; whole tracks keep the plain text.
  Widget _withTrimMark(BuildContext context, Widget duration) {
    final t = widget.track;
    if (t.trimStartMs == null && t.trimEndMs == null) return duration;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [_trimMark(context), duration]),
    );
  }

  /// The ⋮; hidden it is out of semantics and focus, and always >= 48 dp to hit.
  Widget _moreButton(BuildContext context, {required bool visible}) {
    if (!visible) return const SizedBox(width: 48, height: 48);
    return Builder(
      builder: (context) => IconButton(
        tooltip: CatalogAction.more.label(context.l10n),
        onPressed: widget.onMoreAt != null && isDesktop
            ? () {
                final b = context.findRenderObject()! as RenderBox;
                widget.onMoreAt!(b.localToGlobal(Offset(0, b.size.height)));
              }
            : widget.onMore,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(CatalogAction.more.icon, color: context.cc.textMuted),
      ),
    );
  }

  Widget _trailing(BuildContext context, bool wide) {
    final cc = context.cc;
    final l = context.l10n;
    final fav = widget.track.isFavorite;
    switch (widget.variant) {
      case TrackRowVariant.pick:
        return Padding(
          padding: const EdgeInsets.only(left: CcDims.gap8),
          child: Icon(
            widget.picked
                ? Icons.check_circle_rounded
                : Icons.add_circle_outline_rounded,
            color: widget.picked ? cc.accent : cc.textMuted,
          ),
        );
      case TrackRowVariant.queue:
        final i = widget.reorderIndex;
        // 48x48 to grab, the transparent fill makes all of it hit-testable.
        final handle = ColoredBox(
          color: Colors.transparent,
          child: SizedBox.square(
            dimension: CcDims.gap48,
            child: Icon(Icons.drag_handle_rounded, color: cc.textMuted),
          ),
        );
        // Spoken as the row's hint (no second stop); the move actions sit on the list item.
        final grip = ExcludeSemantics(
          child: i == null ? handle : ReorderableDragStartListener(index: i, child: handle),
        );
        if (!widget.inLibrary) return grip;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: CcDims.gap8),
              child: Icon(
                Icons.check_circle_rounded,
                color: cc.accentSoft,
                semanticLabel: l.ytAlreadyInLibrary,
              ),
            ),
            grip,
          ],
        );
      case _:
    }
    final showActions = !wide || _revealMore(context) || fav;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wide && (_hover || fav) && widget.onFavorite != null)
          IconButton(
            tooltip: fav ? l.removeFromFavorites : l.bulkAddToFavorites,
            onPressed: widget.onFavorite,
            visualDensity: ccIconDensity,
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 18,
              color: fav ? cc.accent : cc.textMuted,
            ),
          )
        else if (fav)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.gap4),
            child: Icon(Icons.favorite_rounded, size: 16, color: cc.accent),
          ),
        if (widget.onMore != null) _moreButton(context, visible: showActions),
      ],
    );
    // Same width whether or not the actions show, so the columns line up.
    return wide
        ? SizedBox(
            width: 96,
            child: Align(alignment: Alignment.centerRight, child: actions),
          )
        : actions;
  }
}
