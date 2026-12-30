import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../core/platform.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/track_kinds.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/equalizer_providers.dart';
import '../../../providers/external_share_provider.dart' show externalShareProvider;
import '../../../providers/jam_heart.dart';
import '../../../providers/jam_media.dart' show jamLocalRowProvider, jamRowKey;
import '../../../providers/jam_providers.dart';
import '../../../providers/karaoke_video_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../providers/track_ops.dart';
import '../../../services/jam/jam_karaoke_video.dart';
import '../../../services/jam/jam_models.dart';
import '../../../services/jam/jam_online_adder.dart' show jamYtResult;
import '../../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/artist_links.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/favorite_actions.dart';
import '../../widgets/karaoke_video_view.dart';
import '../../widgets/marquee_text.dart';
import '../../widgets/motion.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/ring_progress.dart';
import '../../widgets/seek_bar.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/smooth_position.dart';
import '../../widgets/track_artists_sheet.dart';
import '../lyrics/lyrics_panel.dart';
import '../now_playing/credits_panel.dart';
import '../now_playing/curiosity_panel.dart';
import '../now_playing/now_playing_controls.dart';
import '../now_playing/np_source.dart';
import '../now_playing/panel_ids.dart';
import '../now_playing/player_panels.dart' show showPanelsSheet;
import '../now_playing/proposal_card.dart' show CoverLine;
import '../now_playing/spectrum_bars.dart';
import '../settings/equalizer_screen.dart';
import 'jam_command.dart';
import 'jam_np_source.dart';
import 'jam_outputs_sheet.dart';
import 'jam_parts.dart';
import 'jam_queue_sheet.dart';
import 'jam_remote_sheets.dart';
import 'jam_track_info_screen.dart';
import '../../../providers/jam_request_list.dart';
import 'jam_requests_counter.dart';

part 'jam_header.dart';
part 'jam_heart.dart';
part 'jam_panels.dart';
part 'jam_player_parts.dart';

const _wideBreakpoint = 900.0;
const _desktopBreakpoint = 840.0;

/// The Jam screen is the player, fed by [JamNpSource]: same cover, bar,
/// controls and panels, on the Jam's clock.
class JamPlayerView extends ConsumerStatefulWidget {
  const JamPlayerView({super.key, required this.state});

  final JamUiState state;

  @override
  ConsumerState<JamPlayerView> createState() => _JamPlayerViewState();
}

class _JamPlayerViewState extends ConsumerState<JamPlayerView> {
  // The Jam's position, frozen while paused (JamState.positionAtTime).
  final _smooth = SmoothPosition();
  // Own drag state: the Jam's clock is not the local player's (bar, times).
  final _scope = [seekDragProvider.overrideWith(SeekDrag.new)];

  // The Jam clock is refined after the first state arrives: re-read it.
  Timer? _refresh;

  JamState get _jam => widget.state.jam!;

  (int?, int) _fedKey = (null, 0);

  bool _seeking = false; // a user seek waits for the host's answer

  // Tab of the docked panels (wide window): the queue is what the Jam is about.
  PlayerPanel _panel = PlayerPanel.queue;

  void _feed({bool refresh = false}) {
    final jam = _jam;
    var shown = jam.positionAtTime(ref.read(jamProvider.notifier).jamNowMs());
    final was = _smooth.value.inMilliseconds;
    // Same item and base, and a backstep within the start lead (synced start):
    // never backwards. A bigger step (item restarted) or a seek is immediate.
    final key = (jam.current?.id, jam.positionMs);
    if (key == _fedKey && shown < was && was - shown <= jamStartLeadMs + 500) shown = was;
    _fedKey = key;
    if (refresh && jam.playing && (was - shown).abs() > 100) {
      AppLog.d('jam ui: shown position moved ${shown - was}ms on refresh');
    }
    _smooth.update(
      Duration(milliseconds: shown),
      playing: jam.playing && jam.current != null,
      duration: Duration(milliseconds: jam.current?.durationMs ?? 0),
    );
  }

  @override
  void initState() {
    super.initState();
    _feed();
    _refresh = Timer.periodic(CcTiming.slowTick, (_) {
      if (!_seeking) _feed(refresh: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _smooth.bindTickerMode(context);
  }

  @override
  void didUpdateWidget(JamPlayerView old) {
    super.didUpdateWidget(old);
    if (old.state.jam == widget.state.jam) return;
    // After the frame: the panels' sheet listens to the position and is not below us.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _feed();
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _smooth.dispose();
    super.dispose();
  }

  /// [from] is where the answer is shown: the panels' sheet covers the player.
  Future<void> _seek(Duration d, [BuildContext? from]) async {
    _seeking = true;
    final JamError? err;
    try {
      err = await ref
          .read(jamProvider.notifier)
          .send(JamCommand.seek(d.inMilliseconds));
    } finally {
      _seeking = false;
      _fedKey = (null, 0); // the Jam's answer wins over the dragged position
    }
    if (!mounted) return;
    final at = from != null && from.mounted ? from : context;
    if (!at.mounted) return; // the same test again: it is what the analyzer reads
    if (err == JamError.noSpeaker || err == JamError.unreachable) {
      _feed();
      tellJamError(at, at.l10n, err);
    }
    if (err != JamError.invalid) return;
    _feed(); // back to the Jam's position
    showMsg(at, at.l10n.jamSeekInvalid);
  }

  void _openPanels(PlayerPanel initial) => showPanelsSheet(
    context,
    initial,
    (_, panel, onPanel, docked, onClose) => Builder(
      // Under the sheet's own messenger.
      builder: (sheet) => JamPanels(
        panel: panel,
        onPanel: onPanel,
        docked: docked,
        onClose: onClose,
        position: _smooth,
        // The sheet may outlive this view by its closing animation.
        onSeek: (d) {
          if (mounted) _seek(d, sheet);
        },
      ),
    ),
    // No cover tint: that one follows the local player's track.
    theme: (child) => Builder(
      builder: (context) => Theme(data: panelTheme(Theme.of(context), null), child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final jam = _jam;
    final header = JamHeader(
      jam: jam,
      isHost: s.isHost,
      onEnd: ref.read(jamProvider.notifier).end,
      unreachable: ref.watch(jamProvider.select((j) => j.unreachable)),
    );
    if (jam.items.isEmpty) return _empty(context, header);
    return ProviderScope(
      overrides: _scope,
      child: LayoutBuilder(builder: (context, c) => _layout(context, c, header)),
    );
  }

  Widget _empty(BuildContext context, Widget header) {
    final l = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          child: header,
        ),
        Expanded(
          child: EmptyState(
            icon: CatalogAction.queuePanel.icon,
            message: l.jamEmpty,
            actionLabel: l.jamAddSongs,
            // Without Music Search cannot add a song: the Library can.
            onAction: () => ref.read(searchHasMusicProvider) ? ShellNav.showSearch(context, ref) : ShellNav.showLibrary(context, ref),
            // Only the host can invite.
            secondaryLabel: widget.state.isHost ? l.jamInviteShort : null,
            onSecondary: () => JamInviteSheet.show(context),
          ),
        ),
      ],
    );
  }

  Widget _layout(BuildContext context, BoxConstraints c, Widget header) {
    final jam = _jam;
    final width = MediaQuery.sizeOf(context).width;
    final bigDesktop = isDesktop && width >= _desktopBreakpoint;
    final wide = bigDesktop || width >= _wideBreakpoint;
    final alone = widget.state.isHost && jam.participants.length <= 1;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // The player's minimum plus «aggiunto da», the outputs row and «Aspetti qualcuno?».
    final together = jam.mode == JamMode.together;
    final minH = 504 + 160 * scale + (alone ? 48 : 0) + (together ? 64 * scale : 0);
    final source = JamNpSource(
      jam: jam,
      ctrl: ref.read(jamProvider.notifier),
      position: _smooth,
      onSeek: _seek,
      unsupported: widget.state.unsupported,
    );
    final player = NpPlayerColumn(
      source: source,
      header: header,
      cover: JamPlayerCover(jam: jam, source: source, bigDesktop: bigDesktop),
      info: [JamTitleRow(item: jam.current)],
      // The ring is decoration only: the bar is the one slider (F-1564).
      seek: NpSeekRow(accessible: true, source: source),
      status: together
          ? Column(children: [const JamTogetherNote(), JamOutputRow(jam: jam)])
          : JamOutputRow(jam: jam),
      onQueue: wide ? () => setState(() => _panel = PlayerPanel.queue) : () => _openPanels(PlayerPanel.queue),
      footer: Column(
        children: [
          if (alone) const JamAloneRow(),
          SizedBox(height: !wide && jam.current != null ? npEdgeReserve : CcDims.gap8),
        ],
      ),
    );
    if (!wide) {
      return NpPhoneBody(
        player: player,
        minHeight: minH,
        edge: jam.current == null ? null : LyricsEdge(onOpen: () => _openPanels(PlayerPanel.lyrics)),
      );
    }
    final height = math.max(c.maxHeight, minH);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: bigDesktop ? 1480 : 1012),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: SingleChildScrollView(child: SizedBox(height: height, child: player)),
            ),
            const SizedBox(width: CcDims.gap32),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, CcDims.gap16, CcDims.margin, CcDims.gap16),
              child: SizedBox(
                width: bigDesktop && width >= 1100 ? 520 : 400,
                child: Material(
                  color: context.cc.surface1,
                  borderRadius: BorderRadius.circular(CcDims.rPanel),
                  clipBehavior: Clip.antiAlias,
                  child: JamPanels(
                    panel: _panel,
                    docked: true,
                    onPanel: (p) => setState(() => _panel = p),
                    position: _smooth,
                    onSeek: _seek,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
