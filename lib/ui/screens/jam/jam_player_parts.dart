part of 'jam_player.dart';

// The drag down that closes the player, as in the local one.
const _closeDistance = 120.0;
const _closeVelocity = 700.0;

/// The player's cover for the Jam: ring (decoration only) or square on a
/// desktop window, or the karaoke video; swipe to change track, drag down to close.
class JamPlayerCover extends ConsumerStatefulWidget {
  const JamPlayerCover({super.key, required this.jam, required this.source, required this.linearBar});

  final JamState jam;
  final NpSource source;
  final bool linearBar;

  @override
  ConsumerState<JamPlayerCover> createState() => _JamPlayerCoverState();
}

class _JamPlayerCoverState extends ConsumerState<JamPlayerCover> {
  double _dragged = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cur = widget.jam.current;
    // Watched only for a karaoke item: autoDispose, so no video player exists otherwise.
    // Not after the Jam ended: it keeps `playing`, so the position would keep moving.
    final karaoke = cur != null &&
        jamKaraokeVideoId(cur) != null &&
        ref.watch(jamProvider.select((u) => u.phase == JamPhase.active));
    final videoStatus = karaoke
        ? ref.watch(jamKaraokeVideoProvider.select((v) => v.status))
        : KaraokeVideoStatus.none;
    if (karaoke) {
      ref.listen(jamKaraokeVideoProvider.select((v) => v.status), (_, s) {
        if (s == KaraokeVideoStatus.failed) showMsg(context, l.karaokeVideoFailed);
      });
    }
    final video = videoStatus == KaraokeVideoStatus.loading || videoStatus == KaraokeVideoStatus.ready;
    // The bars need the analysis of a file on this device.
    final ownId = ref.read(shareHubProvider.notifier).deviceId ?? '';
    final row = cur == null ? null : ref.watch(jamLocalRowProvider(jamRowKey(cur, ownId))).value;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300) widget.source.next(context, ref)?.call();
          if (v > 300) widget.source.previous(context, ref)?.call();
        },
        onVerticalDragStart: (_) => _dragged = 0,
        onVerticalDragUpdate: (d) => _dragged += d.delta.dy,
        onVerticalDragEnd: (d) {
          if (_dragged > _closeDistance || (d.primaryVelocity ?? 0) > _closeVelocity) {
            Navigator.of(context).maybePop();
          }
        },
        child: LayoutBuilder(
          builder: (_, c) {
            if (video) {
              return Center(
                child: KaraokeVideoView(
                  provider: jamKaraokeVideoProvider,
                  cover: JamCover(item: cur, size: c.maxWidth, radius: 0),
                  width: c.maxWidth,
                ),
              );
            }
            final cap = widget.linearBar ? 640.0 : math.min(460.0, MediaQuery.sizeOf(context).height * 0.42);
            Widget art(double s) {
              if (widget.linearBar) return JamCover(item: cur, size: s, radius: CcDims.rSheet);
              const stroke = CcDims.playerRingStroke;
              final inner = RingProgress.innerSize(s, stroke: stroke);
              return RingProgress(
                size: s,
                stroke: stroke,
                paused: !widget.jam.playing,
                position: widget.source.position,
                duration: widget.source.duration(ref),
                child: SpinWhilePlaying(
                  trackKey: cur?.id ?? 0,
                  playing: cur != null && widget.jam.playing,
                  child: JamCover(item: cur, size: inner, radius: inner / 2),
                ),
              );
            }

            if (!widget.source.caps.contains(NpCap.bars)) {
              return Center(child: art(c.biggest.shortestSide.clamp(80.0, cap)));
            }
            return SpectrumBars(
              track: row,
              square: widget.linearBar,
              box: c.biggest,
              cap: cap,
              position: widget.source.position,
              playing: cur != null && widget.jam.playing,
              startMs: cur?.clip?.startMs ?? 0,
              builder: art,
            );
          },
        ),
      ),
    );
  }
}

/// Title, artists and who added the playing item.
class JamTitleRow extends ConsumerWidget {
  const JamTitleRow({super.key, required this.item});

  final JamItem? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final it = item;
    final who = it == null ? null : jamPersonName(l, ref, it.ownerDeviceId);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: npEdge),
        child: Row(
          children: [
            Expanded(child: _text(context, ref, it, who)),
            if (it != null) JamHeart(item: it),
          ],
        ),
      ),
    );
  }

  Widget _text(BuildContext context, WidgetRef ref, JamItem? it, String? who) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MarqueeText(it?.title ?? l.jamNothingPlaying, style: theme.titleLarge),
        if (it != null) ...[
          ArtistLinks.names(jamArtists(it, ref), style: theme.bodyLarge?.copyWith(color: cc.textMuted)),
          Row(
            spacing: CcDims.gap6,
            children: [
              ExcludeSemantics(child: JamAvatar(name: jamAvatarName(l, ref, it.ownerDeviceId), size: 20)),
              Flexible(
                child: Text(
                  it.selfFetchable ? '${l.jamPlayerAddedBy(who!)}, YouTube' : l.jamPlayerAddedBy(who!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodySmall?.copyWith(color: cc.npSecondary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (jamHeartOf(context, ref, it, ref.watch(jamItemRowProvider(it.id))).offNote case final note?)
            Text(note, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
        ],
      ],
    );
  }
}

/// Where the sound comes from and how far off it is (when synchronised); opens the outputs.
class JamOutputRow extends ConsumerWidget {
  const JamOutputRow({super.key, required this.jam});

  final JamState jam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final ownId = ref.read(shareHubProvider.notifier).deviceId ?? '';
    final delay = ref.watch(jamProvider.select((j) => j.syncErrorMs));
    final here = jam.outputs.contains(ownId);
    final names = [
      for (final id in jam.outputs)
        if (id != ownId) jamPersonName(l, ref, id),
    ].join(', ');
    final rest = [
      if (here && names.isNotEmpty) ' ${l.jamStatHereAnd(names)}',
      if (!here) ' ${l.jamStatFrom(names)}',
      if (delay != null && jam.synced && here) ', ${l.jamStatDelay(delay.abs())}',
    ].join();
    return InkWell(
      onTap: () => JamOutputsSheet.show(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: npEdge),
          child: Row(
            spacing: CcDims.gap10,
            children: [
              Icon(here ? Icons.volume_up_outlined : Icons.smartphone_rounded, size: 20, color: cc.npSecondary),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: here ? l.jamStatHere : l.jamStatNotHere,
                        style: TextStyle(color: cc.text, fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: rest),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodySmall?.copyWith(color: cc.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A host on their own: «Aspetti qualcuno?» with «Invita».
class JamAloneRow extends StatelessWidget {
  const JamAloneRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: npEdge),
            child: Text(l.jamWaitingSomeone, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => JamInviteSheet.show(context),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
          label: Text(l.jamInviteShort),
        ),
      ],
    );
  }
}

/// Why shuffle is off and repeat has one step only in «Insieme».
class JamTogetherNote extends StatelessWidget {
  const JamTogetherNote({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
    child: DecoratedBox(
      decoration: BoxDecoration(color: context.cc.surface1, borderRadius: BorderRadius.circular(CcDims.rPanel)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap8),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 18, color: context.cc.textMuted),
            const SizedBox(width: CcDims.gap8),
            Expanded(
              child: Text(
                context.l10n.jamTogetherModesNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
