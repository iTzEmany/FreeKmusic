import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/nav_providers.dart';
import '../../providers/player_streams.dart' show currentShadowRowProvider, currentTrackProvider, liveCurrentTrackProvider, onlineEntriesProvider;
import '../screens/lyrics/lyrics_menu.dart';
import '../screens/lyrics/lyrics_panel.dart';
import '../screens/now_playing/episode_panels.dart';
import '../screens/now_playing/now_playing_cards.dart';
import '../screens/now_playing/panel_ids.dart';
import '../screens/now_playing/queue_sheet.dart';
import '../theme/tokens.dart';
import '../widgets/empty_state.dart';
import '../../data/repositories/track_kinds.dart';
import 'shell_layout.dart';

/// 320 px column on the right: queue, lyrics or track info.
class SidePanelView extends ConsumerStatefulWidget {
  const SidePanelView({super.key, required this.panel});

  final SidePanel panel;

  @override
  ConsumerState<SidePanelView> createState() => _SidePanelViewState();
}

class _SidePanelViewState extends ConsumerState<SidePanelView> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final track =
        ref.watch(liveCurrentTrackProvider).value ??
        ref.watch(currentTrackProvider).value;
    // A streamed track shows the info of its shadow row (real id).
    final info = track != null && track.queueId.isOnline
        ? ref.watch(currentShadowRowProvider)
        : track;
    // Lyrics are searched and saved on a real row only: never on a stream's negative id.
    // An episode has its description instead of lyrics and info: nothing is looked up for it.
    final episode = isEpisodeTrack(track);
    final lyricsTrack = widget.panel == SidePanel.lyrics && !episode ? info : null;
    final radio = track != null &&
        ref.watch(onlineEntriesProvider)?.isRadioId(QueueId(track.id)) == true;
    final title = switch (widget.panel) {
      SidePanel.queue => l.queue,
      SidePanel.lyrics => episode ? l.panelEpisode : l.lyrics,
      SidePanel.info => episode ? l.panelEpisode : l.trackInfo,
      SidePanel.none => '',
    };
    final Widget body = switch (widget.panel) {
      SidePanel.lyrics || SidePanel.info when episode => EpisodeInfoPanel(key: ValueKey(track!.id), track: track, links: false, header: false),
      SidePanel.queue => QueueSheet(
        scrollController: _scroll,
        showTitle: false,
      ),
      SidePanel.lyrics => lyricsTrack != null && !radio
          ? LyricsPanel(track: lyricsTrack, embedded: true)
          : track == null || radio
          ? EmptyState(icon: Icons.lyrics_rounded, message: radio ? l.panelRadioEmpty : l.nothingPlaying)
          : StreamCardsWait(key: ValueKey(track.id), trackId: track.id, panel: PlayerPanel.lyrics),
      SidePanel.info =>
        info == null
            // A streamed track waits for its row (D-350); nothing for a radio or no track.
            ? track == null || radio
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: const EdgeInsets.all(CcDims.gap12),
                      children: [
                        StreamCardsWait(
                          key: ValueKey(track.id),
                          trackId: track.id,
                        ),
                      ],
                    )
            : ListView(
                padding: const EdgeInsets.all(CcDims.gap12),
                children: [InfoCard(track: info)],
              ),
      SidePanel.none => const SizedBox.shrink(),
    };
    return SizedBox(
      width: MediaQuery.sizeOf(context).width >= CcDims.xlBreakpoint
          ? CcDims.sidePanelWidthXl
          : CcDims.sidePanelWidth,
      child: Material(
        color: cc.surface1,
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: CcDims.gap16),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (lyricsTrack != null && !radio) LyricsMenuButton(track: lyricsTrack),
                  IconButton(
                    tooltip: l.close,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => closeSidePanel(context, ref),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
