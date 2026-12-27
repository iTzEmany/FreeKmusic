import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/radio/radio_station.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show currentShadowRowProvider, currentTrackProvider, liveCurrentTrackProvider;
import '../../../data/repositories/track_kinds.dart';
import '../../theme/cover_tint.dart';
import '../../theme/theme_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/radio_now.dart';
import '../../widgets/track_kind.dart';
import '../lyrics/lyrics_panel.dart';
import 'credits_panel.dart';
import 'curiosity_panel.dart';
import 'episode_panels.dart';
import 'episode_player.dart' show watchChapters;
import 'now_playing_cards.dart' show StreamCardsWait;
import 'panel_ids.dart';
import 'proposal_card.dart';
import 'radio_panels.dart';
import 'queue_sheet.dart';

export 'panel_ids.dart';

/// Player left visible above the open sheet.
const _playerAbove = 36.0;

/// [child] themed on the colour of the player page; untouched when the page has the theme's own.
class PlayerTint extends ConsumerWidget {
  const PlayerTint({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (ref.watch(liveCurrentTrackProvider).value ?? ref.watch(currentTrackProvider).value)?.coverKey;
    final tinted = ref.watch(themeBackgroundProvider).coverBackdrop;
    return Theme(
      data: panelTheme(Theme.of(context), tinted ? resolvedHeroTint(context, ref, key) : null),
      child: child,
    );
  }
}

/// The four panels of the playing track in one [PanelShell]: the sheet of the
/// phone, or [docked] beside the player on a wide window.
class PlayerPanels extends ConsumerStatefulWidget {
  const PlayerPanels({super.key, required this.panel, required this.onPanel, this.docked = false, this.onClose});

  final PlayerPanel panel;
  final ValueChanged<PlayerPanel> onPanel;
  final bool docked;
  final VoidCallback? onClose;

  @override
  ConsumerState<PlayerPanels> createState() => _PlayerPanelsState();
}

class _PlayerPanelsState extends ConsumerState<PlayerPanels> {
  final _queueScroll = ScrollController();

  /// The panel the hidden stream wait draws while the queue is on top.
  PlayerPanel _waitPanel = PlayerPanel.lyrics;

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
      PlayerPanel.queue => (CatalogAction.queuePanel.icon, l.queue),
      PlayerPanel.episode => (Icons.info_outline_rounded, l.panelEpisode),
      PlayerPanel.chapters => (Icons.format_list_bulleted_rounded, l.panelChapters),
      PlayerPanel.others => (Icons.mic_none_rounded, l.panelOtherEpisodes),
      PlayerPanel.aired => (Icons.history_rounded, l.panelAired),
      PlayerPanel.mine => (Icons.radio_rounded, l.radioMine),
      PlayerPanel.similar => (Icons.bar_chart_rounded, l.panelSimilar),
    };
  }

  /// The panel on screen: [PlayerPanels.panel], or the first of [tabs] when the
  /// track playing has no such panel (a song became an episode, or back).
  PlayerPanel _shown(List<PlayerPanel> tabs) => tabs.contains(widget.panel) ? widget.panel : tabs.first;

  Widget _page(Track? track, PlayerPanel panel) {
    final station = track == null ? null : radioOfTrack(ref, track);
    final radio = station != null;
    // A streamed track is read and saved on its shadow row (real id).
    final row = track == null || radio
        ? null
        : (track.queueId.isOnline ? ref.watch(currentShadowRowProvider) : track);
    final queue = panel == PlayerPanel.queue ? QueueSheet(scrollController: _queueScroll) : null;
    final waiting = track != null && !radio && row == null;
    final episode = isEpisodeTrack(track);
    if (waiting && queue == null) _waitPanel = panel;
    // One structure in every state, the queue in its own keyed slot: it is never
    // remounted (scroll and drag survive) when a stream starts or gets its row.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (waiting)
          // Stays mounted under the queue: a tab change must not restart its wait.
          Offstage(
            key: const ValueKey('wait'),
            offstage: queue != null,
            child: TickerMode(
              enabled: queue == null,
              child: PanelPage(
                title: _tab(_waitPanel).$2,
                body: StreamCardsWait(key: ValueKey(track.id), trackId: track.id, panel: _waitPanel),
              ),
            ),
          )
        else if (queue == null)
          station != null
              ? _radioPage(panel, station)
              : episode
              ? _episodePage(panel, track!)
              : _trackPage(panel, track, row),
        if (queue != null) KeyedSubtree(key: const ValueKey('queue'), child: queue),
      ],
    );
  }

  Widget _episodePage(PlayerPanel panel, Track track) {
    final key = ValueKey((panel, track.id));
    return switch (panel) {
      PlayerPanel.chapters => ChaptersPanel(key: key, track: track),
      PlayerPanel.others => OtherEpisodesPanel(key: key, track: track),
      _ => EpisodeInfoPanel(key: key, track: track),
    };
  }

  /// Keyed by station: another one under an open panel starts it again.
  Widget _radioPage(PlayerPanel panel, RadioStation station) {
    final key = ValueKey((panel, station.id));
    return switch (panel) {
      PlayerPanel.mine => MyRadiosPanel(key: key, station: station),
      PlayerPanel.similar => SimilarRadiosPanel(key: key, station: station),
      _ => AiredPanel(key: key, station: station),
    };
  }

  Widget _trackPage(PlayerPanel panel, Track? track, Track? row) {
    if (row == null) {
      final l = context.l10n;
      final (icon, title) = _tab(panel);
      return PanelPage(
        title: title,
        body: PanelState.empty(icon: icon, title: l.nothingPlaying),
      );
    }
    final key = ValueKey((panel, row.id));
    return switch (panel) {
      PlayerPanel.lyrics => LyricsPanel(key: key, track: row),
      PlayerPanel.curiosity => CuriosityPanel(
        key: key,
        track: row,
        top: track!.trackKind == TrackKind.online ? null : ProposalCard(track: row),
      ),
      _ => CreditsPanel(key: key, track: row),
    };
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(liveCurrentTrackProvider).value ?? ref.watch(currentTrackProvider).value;
    final tabs = isEpisodeTrack(track)
        ? episodePanels(chapters: watchChapters(ref, track!.id).isNotEmpty)
        : track != null && radioOfTrack(ref, track) != null
        ? kRadioPanels
        : kSongPanels;
    final shown = _shown(tabs);
    return PanelShell(
      docked: widget.docked,
      onClose: widget.onClose,
      selected: tabs.indexOf(shown),
      onTab: (i) => widget.onPanel(tabs[i]),
      tabs: [
        for (final p in tabs) PanelTab(icon: _tab(p).$1, label: _tab(p).$2),
      ],
      child: _page(track, shown),
    );
  }
}

/// The panels drawn inside the sheet; [docked] on a wide desktop window.
typedef PanelsBuilder =
    Widget Function(BuildContext context, PlayerPanel panel, ValueChanged<PlayerPanel> onPanel, bool docked, VoidCallback onClose);

/// Opens the panels as a sheet (a dialog on a wide desktop window) on [initial].
/// Header or handle drag, a tap outside, «Chiudi» and Back close it.
Future<void> showPlayerPanels(BuildContext context, PlayerPanel initial) => showPanelsSheet(
  context,
  initial,
  (_, panel, onPanel, docked, onClose) =>
      PlayerPanels(panel: panel, onPanel: onPanel, docked: docked, onClose: onClose),
  theme: (child) => PlayerTint(child: child),
);

/// The sheet of [showPlayerPanels], also for another source's [panels]; [theme] wraps it.
Future<void> showPanelsSheet(
  BuildContext context,
  PlayerPanel initial,
  PanelsBuilder panels, {
  required Widget Function(Widget child) theme,
}) => showCcSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: false,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(CcDims.rPanel))),
  builder: (_) => _PanelsSheet(initial, panels, theme),
);

class _PanelsSheet extends StatefulWidget {
  const _PanelsSheet(this.initial, this.panels, this.theme);

  final PlayerPanel initial;
  final PanelsBuilder panels;
  final Widget Function(Widget child) theme;

  @override
  State<_PanelsSheet> createState() => _PanelsSheetState();
}

class _PanelsSheetState extends State<_PanelsSheet> {
  late var _panel = widget.initial;

  @override
  Widget build(BuildContext context) {
    // The route removes the top padding: the status bar is read from the view.
    final top = MediaQueryData.fromView(View.of(context)).viewPadding.top;
    return widget.theme(
      Builder(
        builder: (context) => SizedBox(
          height: MediaQuery.sizeOf(context).height - top - _playerAbove,
          // The route paints the plain surface: the tinted one goes over it.
          child: Material(
            color: context.cc.surface1,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(CcDims.rPanel)),
            clipBehavior: Clip.antiAlias,
            // Own messenger: the root one sits under the sheet, so «Annulla» would
            // only show once it closes.
            child: ScaffoldMessenger(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: widget.panels(
                  context,
                  _panel,
                  (p) => setState(() => _panel = p),
                  ccSheetIsDialog(context),
                  () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
