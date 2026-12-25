part of 'now_playing_screen.dart';

/// Header, cover, title row, seek, controls and the bottom row.
class _Player extends ConsumerWidget {
  const _Player({
    required this.track,
    required this.edge,
    required this.onQueue,
    required this.desktop,
    required this.linearBar,
    required this.onDragUpdate,
    required this.onDragEnd,
    this.source,
  });

  final NpSource? source;
  final Track track;
  /// The lyrics edge sits under the player: leave it the room of its target.
  final bool edge;
  final VoidCallback onQueue;
  final bool desktop;
  /// Desktop window: no ring; the linear bar is the one slider.
  final bool linearBar;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = track.trackKind == TrackKind.online;
    final radio = radioOfTrack(ref, track);
    final onAir = radio == null ? null : ref.watch(onAirProvider).value;
    final source = this.source ?? LocalNpSource(radio: radio != null);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Column(
        children: [
          _PlayerHeader(
            track: track,
            desktop: desktop,
            onDragUpdate: onDragUpdate,
            onDragEnd: onDragEnd,
          ),
          _PlayerCover(
            track: track,
            radio: radio,
            linearBar: linearBar,
            onDragUpdate: onDragUpdate,
            onDragEnd: onDragEnd,
            source: source,
          ),
          const SizedBox(height: CcDims.gap16),
          _TitleRow(track: track, radio: radio, onAir: onAir, source: source),
          if (radio != null)
            NpRadioActions(station: radio, onAir: onAir)
          else if (online)
            SuggestedInfo(
              track: track,
              onDislike: () => showDislikeSheet(context, ref, track.id),
            ),
          if (radio != null)
            NpLiveRow(station: radio)
          else
            // The ring is decoration only: the bar is the one slider (F-1416, F-1407).
            NpSeekRow(track: track, accessible: true, source: source),
          const SizedBox(height: CcDims.gap8),
          NpControls(source: source),
          NpBottomRow(source: source, onQueue: onQueue),
          SizedBox(height: edge ? _edgeReserve : CcDims.gap8),
        ],
      ),
    );
  }
}

class _PlayerHeader extends ConsumerWidget {
  const _PlayerHeader({
    required this.track,
    required this.desktop,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final Track track;
  final bool desktop;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final ctx = playContextName(l, ref.watch(playContextProvider));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: onDragUpdate,
      onVerticalDragEnd: onDragEnd,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            // Equal side slots (two 48 px buttons) keep the title centred.
            SizedBox(
              width: 96,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(
                  tooltip: l.back,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ctx == null ? l.nowPlaying : l.playingFrom,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelSmall,
                  ),
                  if (ctx != null)
                    Text(
                      ctx,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cc.text,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 96,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Builder(
                    builder: (button) => IconButton(
                      tooltip: l.moreActions,
                      icon: Icon(CatalogAction.more.icon),
                      onPressed: () {
                        final nav = Navigator.of(context);
                        final b = button.findRenderObject()! as RenderBox;
                        showTrackActions(
                          button,
                          track,
                          // A desktop opens the menu under the button, like the rows; a phone keeps the sheet.
                          at: desktop ? b.localToGlobal(Offset(0, b.size.height)) : null,
                          // D-732: car mode lives in ⋮, not as a button of its own.
                          lead: desktop
                              ? null
                              : TrackAction(
                                  Icons.directions_car_outlined,
                                  l.carMode,
                                  () async => nav.push(
                                    MaterialPageRoute<void>(builder: (_) => const CarModeScreen()),
                                  ),
                                ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerCover extends ConsumerWidget {
  const _PlayerCover({
    required this.track,
    required this.radio,
    required this.linearBar,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.source,
  });

  final NpSource source;
  final Track track;
  final RadioStation? radio;
  final bool linearBar;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(playerControllerProvider);
    final loading = ref.watch(streamLoadingProvider).value ?? false;
    final karaoke = isKaraokeVideo(track);
    final videoStatus = karaoke
        ? ref.watch(karaokeVideoProvider.select((v) => v.status))
        : KaraokeVideoStatus.none;
    if (karaoke) {
      ref.listen(karaokeVideoProvider.select((v) => v.status), (_, s) {
        if (s == KaraokeVideoStatus.failed) {
          showMsg(context, context.l10n.karaokeVideoFailed);
        }
      });
    }
    // none/failed: cover and ring as for any track (R-263).
    final video =
        videoStatus == KaraokeVideoStatus.loading ||
        videoStatus == KaraokeVideoStatus.ready;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: onDragUpdate,
        onVerticalDragEnd: onDragEnd,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300 && ctrl.hasNext) ctrl.next();
          if (v > 300) ctrl.previous();
        },
        child: LayoutBuilder(
          builder: (_, c) {
            // The phone cover is a share of the screen height (F-710, F-1575).
            final cap = linearBar ? 640.0 : math.min(460.0, MediaQuery.sizeOf(context).height * 0.42);
            if (video) {
              return Center(
                child: KaraokeVideoView(track: track, width: c.maxWidth),
              );
            }
            Widget art(double s) {
              const stroke = 12.0;
              final inner = RingProgress.innerSize(s, stroke: stroke);
              if (linearBar) {
                return TrackArt(
                  track: track,
                  size: s,
                  radius: CcDims.rSheet,
                  semanticLabel: track.album ?? track.title,
                  heroTag: coverHeroTagFor(MediaQuery.sizeOf(context).width),
                );
              }
              return RingProgress(
                size: s,
                stroke: stroke,
                live: radio != null,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SpinWhilePlaying(
                      trackKey: track.id,
                      child: TrackArt(
                        track: track,
                        size: inner,
                        radius: inner / 2,
                        semanticLabel: track.album ?? track.title,
                        heroTag: coverHeroTagFor(MediaQuery.sizeOf(context).width),
                      ),
                    ),
                    // The thumbnail stays (R-02); the ring turns over it.
                    if (loading)
                      SizedBox.square(
                        dimension: inner,
                        child: CircularProgressIndicator(
                          key: const ValueKey('np-cover-loading'),
                          semanticsLabel: context.l10n.playerLoading,
                        ),
                      ),
                  ],
                ),
              );
            }

            if (!source.caps.contains(NpCap.bars)) {
              return Center(child: art(c.biggest.shortestSide.clamp(80.0, cap)));
            }
            return SpectrumBars(track: track, square: linearBar, box: c.biggest, cap: cap, builder: art);
          },
        ),
      ),
    );
  }
}

class _TitleRow extends ConsumerWidget {
  const _TitleRow({
    required this.track,
    required this.radio,
    required this.onAir,
    required this.source,
  });

  final NpSource source;
  final Track track;
  final RadioStation? radio;
  final String? onAir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final radio = this.radio;
    final fav = track.queueId.isOnline ? ref.watch(currentShadowRowProvider) : track;
    final texts = radio == null ? null : radioTexts(l, radio, onAir);
    return Row(
      children: [
        Expanded(
          child: Padding(
            // The heart's glyph ends at npEdge: the title mirrors it.
            padding: EdgeInsetsDirectional.only(
              start: npEdge,
              end: 0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(texts?.title ?? track.title, style: theme.titleLarge),
                if (radio == null)
                  ArtistLinks(
                    track,
                    style: theme.bodyLarge?.copyWith(color: cc.textMuted),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: CcDims.gap2),
                    child: Text(
                      // «In diretta» is already in the live row below.
                      onAir == null ? '' : texts!.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyLarge?.copyWith(color: cc.textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (radio != null)
          RadioStarButton(station: radio)
        else if (source.caps.contains(NpCap.heart))
          IconButton(
            tooltip: fav?.isFavorite ?? false ? l.removeFromFavorites : l.bulkAddToFavorites,
            // A stream not yet bound to its library row has nothing to favourite: disabled until it is.
            onPressed: fav == null ? null : () => toggleFavorite(context, ref, fav),
            icon: HeartIcon(
              favorite: fav?.isFavorite ?? false,
              color: fav?.isFavorite ?? false ? cc.accent : cc.text,
            ),
          ),
      ],
    );
  }
}
