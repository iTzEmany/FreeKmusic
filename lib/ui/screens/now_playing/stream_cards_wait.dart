part of 'now_playing_cards.dart';

/// A streamed track's cards before its data row exists: skeletons with the
/// shape and height of the real ones (no jump on arrival); after 20 s a single
/// «Non disponibile» card with Riprova (F-52). [infoOnly] is the side panel's.
class StreamCardsWait extends ConsumerStatefulWidget {
  const StreamCardsWait({
    super.key,
    required this.trackId,
    this.infoOnly = false,
    this.panel,
  });

  static const wait = Duration(seconds: 20);

  /// The queue id of the streamed track (negative).
  final int trackId;
  final bool infoOnly;

  /// Set: only that panel's skeleton or unavailable state, as a panel body.
  final PlayerPanel? panel;

  @override
  ConsumerState<StreamCardsWait> createState() => _StreamCardsWaitState();
}

class _StreamCardsWaitState extends ConsumerState<StreamCardsWait> {
  Timer? _timer;
  bool _late = false;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(StreamCardsWait.wait, () => setState(() => _late = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _retry() {
    setState(() => _late = false);
    _arm();
    // A sibling widget on this track may still watch the wait: it starts over too.
    ref.invalidate(shadowWaitProvider(widget.trackId));
    unawaited(
      ref.read(playerControllerProvider).retryShadow().catchError((
        Object e,
        StackTrace st,
      ) {
        AppLog.w('stream cards retry failed', e, st);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    if (!_late) return _skeleton(context);
    // A slow but working download keeps the skeleton: the row is made when the file is whole.
    final wait = ref.watch(shadowWaitProvider(widget.trackId)).value;
    return wait == ShadowWait.unavailable
        ? _unavailable(l, t)
        : _skeleton(context);
  }

  Widget _unavailable(AppLocalizations l, TextTheme t) => widget.panel != null
      ? PanelState.error(
          title: l.streamCardsUnavailable,
          message: l.streamCardsUnavailableBody,
          retryLabel: l.retry,
          onRetry: _retry,
        )
      : NpCard(
    title: l.streamCardsUnavailable,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.streamCardsUnavailableBody,
          style: t.bodyMedium?.copyWith(color: context.cc.textMuted),
        ),
        TextButton.icon(
          style: curiosityButtonStyle,
          onPressed: _retry,
          icon: const Icon(Icons.refresh),
          label: Text(l.retry),
        ),
      ],
    ),
  );

  Widget _panelSkeleton(PlayerPanel panel) => SingleChildScrollView(
    padding: const EdgeInsets.all(CcDims.margin),
    child: switch (panel) {
      PlayerPanel.lyrics => const Skeleton.card(lines: 8, onCard: false),
      PlayerPanel.curiosity => const Skeleton.card(lines: 12, onCard: false),
      PlayerPanel.credits => const Skeleton.card(lines: 4, roles: true, onCard: false),
      PlayerPanel.queue => const Skeleton.card(lines: 4, roles: true, onCard: false),
    },
  );

  Widget _skeleton(BuildContext context) {
    final panel = widget.panel;
    if (panel != null) return _panelSkeleton(panel);
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final body = _lineOf(context, t.bodyLarge);
    // Same blocks as InfoCard: heading, 5 lines, the «show more» and source rows.
    final block = [
      Skeleton.card(lines: 1, lineHeight: _lineOf(context, t.labelLarge)),
      const SizedBox(height: CcDims.gap4),
      Skeleton.card(lines: 5, lineHeight: body),
      const SizedBox(height: 96),
    ];
    final info = NpCard(
      title: l.fieldCuriosity,
      child: Column(
        children: [
          ...block,
          const SizedBox(height: CcDims.gap16),
          ...block,
          const SizedBox(height: 52),
        ],
      ),
    );
    return Semantics(
      label: l.loadingContent,
      liveRegion: true,
      child: ExcludeSemantics(
        child: widget.infoOnly
            ? info
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NpCard(
                    title: l.lyrics,
                    child: Skeleton.card(
                      lines: 5,
                      lineHeight: _lyricsRowHeight(context),
                    ),
                  ),
                  const SizedBox(height: CcDims.gap12),
                  info,
                  const SizedBox(height: CcDims.gap12),
                  NpCard(
                    title: l.creditsTitle,
                    child: Column(
                      children: [
                        // The group heading of the real rows.
                        SizedBox(height: 16 + _lineOf(context, t.labelLarge)),
                        const Skeleton.card(lines: 3, roles: true),
                        // The real card's «Aggiorna» button: no jump on arrival.
                        if (ref.watch(
                          settingsProvider.select((s) => s.creditsDetails),
                        ))
                          const SizedBox(height: creditsRefreshHeight),
                      ],
                    ),
                  ),
                  const SizedBox(height: CcDims.gap12),
                ],
              ),
      ),
    );
  }
}
