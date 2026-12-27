part of '../track_row.dart';

/// Subtitle and leading slot (cover, number or tick box) of [TrackRow].
extension _TrackRowLeading on _TrackRowState {
  String _subtitle(BuildContext context, {bool artist = true}) {
    final t = widget.track;
    final parts = <String>[];
    switch (widget.variant) {
      case TrackRowVariant.album:
        final a = t.artist;
        if (a != null &&
            a.trim().toLowerCase() !=
                (widget.albumArtist ?? '').trim().toLowerCase()) {
          parts.add(a);
        }
      case _:
        final main = widget.albumAsSubtitle ? t.album : t.artist;
        if (main != null && artist) parts.add(main);
    }
    final resume = t.resumePositionMs;
    if (resume != null) {
      parts.add(context.l10n.resumeFrom(formatDuration(resumeInPartMs(t))));
    }
    if (widget.subtitleSuffix != null) parts.add(widget.subtitleSuffix!);
    return parts.join(', ');
  }

  /// The cover with the tick box on top of it (a scrim keeps the box readable).
  Widget _coverWithBox(BuildContext context, double cover, Widget box) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CoverImage(coverKey: widget.track.coverKey, size: cover),
        Container(
          width: cover,
          height: cover,
          decoration: BoxDecoration(
            color: context.cc.bg.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(CcDims.rList),
          ),
        ),
        box,
      ],
    );
  }

  Widget _leading(BuildContext context, double cover, {bool dot = true}) {
    final t = widget.track;
    if (widget.selectionMode) {
      final album = widget.variant == TrackRowVariant.album;
      final box = SelectionBox(
        selected: widget.selected,
        position: widget.selectedPosition,
        size: album ? 32 : cover,
      );
      if (album) return box;
      final picked = _coverWithBox(context, cover, box);
      // The compact cover keeps the 48 dp box of its mark, so the title does not move.
      return cover < CcDims.gap48 ? SizedBox.square(dimension: CcDims.gap48, child: Center(child: picked)) : picked;
    }
    if (widget.variant == TrackRowVariant.album) {
      final n = t.trackNumber;
      // The mark takes the number's corner; its 48 dp box is the target.
      return TrackMark(
        track: t,
        quiet: true,
        child: SizedBox.square(
        dimension: CcDims.gap48,
        child: Center(
          // 2 dp ring around the number of the playing track.
          child: DecoratedBox(
            decoration: widget.isCurrent
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: context.cc.accent, width: 2),
                  )
                : const BoxDecoration(),
            child: SizedBox.square(
              dimension: 28,
              child: Center(
                child: Text(
                  n == null ? '' : '$n',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
        ),
      );
    }
    final plain = CoverImage(coverKey: t.coverKey, size: cover);
    // Hold the cover for a 20 s preview (not in selection lists).
    if (widget.variant == TrackRowVariant.pick) return _playing(context, plain, dot);
    final image = PreviewCover(track: t, size: cover, child: plain);
    final shown = _playing(context, image, dot);
    // The compact cover is 40 dp; the mark on it keeps its 48 dp target.
    return TrackMark(
      track: t,
      quiet: true,
      child: cover < CcDims.gap48 ? SizedBox.square(dimension: CcDims.gap48, child: Center(child: shown)) : shown,
    );
  }

  Widget _playing(BuildContext context, Widget image, bool dot) {
    if (!widget.isCurrent || !dot) return image;
    if (widget.equalizer) {
      return Stack(
        children: [
          image,
          Positioned.fill(
            child: Semantics(
              label: context.l10n.nowPlaying,
              child: IgnorePointer(child: EqualizerBars(playing: widget.isPlaying)),
            ),
          ),
        ],
      );
    }
    // Progress frame 4 dp off the cover (D-25).
    return Stack(
      clipBehavior: Clip.none,
      children: [
        image,
        Positioned(
          left: -4,
          top: -4,
          right: -4,
          bottom: -4,
          child: Semantics(
            label: context.l10n.nowPlaying,
            child: const LiveProgressFrame(),
          ),
        ),
      ],
    );
  }
}
