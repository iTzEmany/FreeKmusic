part of 'jam_player.dart';

/// The player's [PanelShell] for the Jam's playing item: lyrics, curiosity and
/// credits as its owner sends them (read only), and the shared queue.
class JamPanels extends ConsumerStatefulWidget {
  const JamPanels({
    super.key,
    required this.panel,
    required this.onPanel,
    required this.position,
    this.onSeek,
    this.docked = false,
    this.onClose,
  });

  final PlayerPanel panel;
  final ValueChanged<PlayerPanel> onPanel;
  final ValueListenable<Duration> position;
  final ValueChanged<Duration>? onSeek;
  final bool docked;
  final VoidCallback? onClose;

  @override
  ConsumerState<JamPanels> createState() => _JamPanelsState();
}

class _JamPanelsState extends ConsumerState<JamPanels> {
  final _queueScroll = ScrollController();

  @override
  void dispose() {
    _queueScroll.dispose();
    super.dispose();
  }

  (IconData, String) _tab(PlayerPanel p) {
    final l = context.l10n;
    return switch (p) {
      PlayerPanel.lyrics => (Icons.subtitles_rounded, l.lyrics),
      PlayerPanel.curiosity => (Icons.lightbulb_rounded, l.fieldCuriosity),
      PlayerPanel.credits => (Icons.person_rounded, l.enrichPartCredits),
      // An episode's own panels: the Jam has none.
      PlayerPanel.queue || PlayerPanel.episode || PlayerPanel.chapters || PlayerPanel.others => (
        CatalogAction.queuePanel.icon,
        l.queue,
      ),
    };
  }

  Widget _page() {
    final panel = widget.panel;
    if (panel == PlayerPanel.queue) return JamQueueSheet(scrollController: _queueScroll);
    final l = context.l10n;
    final (icon, title) = _tab(panel);
    final item = ref.watch(jamProvider.select((s) => s.jam?.current));
    if (item == null) {
      return PanelPage(title: title, body: PanelState.empty(icon: icon, title: l.jamNothingPlaying));
    }
    final meta = jamTrackMetaProvider(item.id);
    ref.listen(meta, (_, next) {
      if (next.hasError && !next.isLoading) AppLog.w('jam: could not read the track info', next.error!, next.stackTrace);
    });
    final async = ref.watch(meta);
    final data = async.value;
    if (data == null) {
      return PanelPage(
        title: title,
        body: async.hasError && !async.isLoading
            ? PanelState.error(title: l.panelServiceDown, retryLabel: l.retry, onRetry: () => ref.invalidate(meta))
            : PanelState.loading(title: l.jamMetaLoading),
      );
    }
    final key = ValueKey((panel, item.id));
    // Our own track keeps its translation in the library's cache.
    final own = item.ownerDeviceId == (ref.read(shareHubProvider.notifier).deviceId ?? '');
    final row = own && panel == PlayerPanel.lyrics ? ref.watch(jamItemRowProvider(item.id)).value : null;
    return switch (panel) {
      PlayerPanel.lyrics => LyricsPanel.shared(
        key: key,
        meta: data,
        // A peer's meta can lack them: the item has both.
        title: item.title,
        artist: item.artist,
        cover: JamCover(item: item, size: CcDims.gap48),
        position: widget.position,
        onSeek: widget.onSeek,
        translation: (id: item.id, jam: true, cacheId: row?.id),
        durationMs: item.durationMs,
      ),
      PlayerPanel.curiosity => CuriosityPanel.shared(
        key: key,
        meta: data,
        // A LAN library item has a video id too, but asking about it would hit the network.
        top: CoverLine(videoId: item.selfFetchable || ref.watch(jamProvider.select((j) => j.remote)) ? item.videoId : null),
      ),
      _ => CreditsPanel.shared(key: key, meta: data),
    };
  }

  @override
  Widget build(BuildContext context) => PanelShell(
    docked: widget.docked,
    onClose: widget.onClose,
    selected: widget.panel.index,
    onTab: (i) => widget.onPanel(kSongPanels[i]),
    tabs: [
      for (final p in kSongPanels) PanelTab(icon: _tab(p).$1, label: _tab(p).$2),
    ],
    child: _page(),
  );
}
