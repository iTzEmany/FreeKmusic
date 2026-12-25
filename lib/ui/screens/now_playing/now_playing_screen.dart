import '../../widgets/track_kind.dart';
import '../../../core/platform.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../car/car_mode_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/radio/radio_station.dart' show RadioStation;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext, currentShadowRowProvider, currentTrackProvider, liveCurrentTrackProvider, playContextProvider, streamLoadingProvider;
import '../../../providers/karaoke_video_providers.dart';
import '../../../services/karaoke_video/karaoke_video.dart' show isKaraokeVideo;
import '../../../core/online/yt_types.dart' show YtResult;
import '../../widgets/artist_links.dart';
import '../../widgets/empty_player.dart';
import '../../widgets/karaoke_video_view.dart';
import '../../theme/tokens.dart';
import '../../widgets/track_art.dart';
import 'suggested_info.dart';
import 'player_panels.dart';
import 'spectrum_bars.dart';
import '../../widgets/show_msg.dart';
import '../../../providers/radio_providers.dart' show onAirProvider;
import '../../widgets/radio_now.dart';
import '../../widgets/favorite_actions.dart';
import '../../widgets/mini_player.dart' show coverHeroTagFor;
import '../../widgets/dislike_sheet.dart' show showDislikeSheet;
import '../../widgets/track_actions.dart';
import 'now_playing_controls.dart';
import 'np_source.dart';
import 'np_source_local.dart';
import '../../widgets/motion.dart';
import '../../widgets/ring_progress.dart';
import '../../theme/theme_providers.dart';
import '../../theme/cover_tint.dart';
import '../../widgets/marquee_text.dart';
import '../../widgets/action_catalog.dart';
import '../../../data/repositories/track_kinds.dart';

part 'now_playing_player.dart';

const _playerRouteName = 'now-playing';
const _wideBreakpoint = 900.0;
// Desktop window: big cover, lyrics and queue full height, linear bar only (F-111).
const _desktopBreakpoint = 840.0;
const _closeDistance = 120.0;
const _closeVelocity = 700.0;
// The lyrics edge: what shows of it, and the room the player leaves above for its 48 dp target.
const _edgeVisible = 26.0;
const _edgeReserve = 22.0;

/// «In riproduzione da»: the name of where the queue came from.
String? playContextName(AppLocalizations l, PlayContext? c) {
  if (c == null) return null;
  return switch (c.kind) {
    PlayContextKind.album ||
    PlayContextKind.artist ||
    PlayContextKind.playlist ||
    PlayContextKind.podcast ||
    PlayContextKind.radio => c.name,
    PlayContextKind.favorites => l.navFavorites,
    PlayContextKind.library => l.allTracks,
    PlayContextKind.search => l.playContextSearch,
    PlayContextKind.daylist => l.daylistTitle,
  };
}

/// Opens the player on top of everything, as the desktop bar does.
Future<void> _openPlayer(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: _playerRouteName),
        builder: (_) => const NowPlayingScreen(),
      ),
    );

/// Tap on an online result (rows and album call this): starts it and opens the
/// player at once, in loading (R-02). The route is pushed before the load ends.
Future<void> playOnlineAndOpen(
  BuildContext context,
  WidgetRef ref,
  YtResult r,
) => _playAndOpen(context, ref.read(playerControllerProvider).playOnline(r));

/// Tap on a Search result, library [track] or [online] song: it plays and the
/// songs similar to it follow (F-103), telling what happens (D-448). In a Jam
/// it just joins the shared queue. The messenger is taken before the awaits.
Future<void> playFromSearchNotice(
  BuildContext context,
  WidgetRef ref, {
  Track? track,
  YtResult? online,
}) async {
  final ctrl = ref.read(playerControllerProvider);
  if (ctrl.inJam) {
    await ctrl.playFromSearch(track: track, online: online);
    return;
  }
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  // The root navigator outlives the row: «Vedi coda» may come long after the tap.
  final root = Navigator.of(context, rootNavigator: true).context;
  final title = track?.title ?? online!.title;
  showMsgOn(messenger, l.searchSimilarLooking);
  final found = await ctrl.playFromSearch(track: track, online: online);
  // null: another pick or queue took over, the notice would be about the wrong song.
  if (found == null || !messenger.mounted) return;
  showMsgOn(
    messenger,
    found ? l.searchSimilarQueued(title) : l.searchSimilarNone(title),
    action: found
        ? SnackBarAction(
            label: l.searchSeeQueue,
            onPressed: () {
              if (root.mounted) unawaited(showPlayerPanels(root, PlayerPanel.queue));
            },
          )
        : null,
  );
}

/// [playOnlineAndOpen] for a Search result: the similar songs follow.
Future<void> playFromSearchAndOpen(
  BuildContext context,
  WidgetRef ref,
  YtResult r,
) => _playAndOpen(context, playFromSearchNotice(context, ref, online: r));

/// A second tap while the player is already on top plays but does not push again.
bool _playerOnTop(BuildContext context) {
  var onTop = false;
  Navigator.of(context, rootNavigator: true).popUntil((route) {
    onTop = route.settings.name == _playerRouteName;
    return true;
  });
  return onTop;
}

/// Play of a list of library and online songs (a link page): opens the player in loading.
Future<void> playMixedAndOpen(
  BuildContext context,
  WidgetRef ref,
  List<MixItem> items, {
  required PlayContext playContext,
  int? index,
  Object? listKey,
}) => _playAndOpen(
  context,
  ref.read(playerControllerProvider).playMixed(items, index: index, context: playContext, listKey: listKey),
);

Future<void> _playAndOpen(BuildContext context, Future<void> playing) {
  if (context.mounted && !_playerOnTop(context)) {
    unawaited(_openPlayer(context));
  }
  return playing;
}

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key, this.desktop, @visibleForTesting this.source});

  /// Replaces the local source (tests).
  final NpSource? source;

  /// Overrides the platform check for the top bar (tests); null = the platform.
  final bool? desktop;

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  // The close drag moves only the Transform: no rebuild per pointer move.
  final _dy = ValueNotifier<double>(0);
  bool _dragging = false;
  // The docked panels are built once the open transition is over.
  bool _cardsReady = false;
  // Tab of the docked panels (wide window).
  PlayerPanel _panel = PlayerPanel.lyrics;
  Animation<double>? _routeAnim;

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (_dy.value > _closeDistance || v > _closeVelocity) {
      Navigator.of(context).maybePop();
      return;
    }
    _dragging = false;
    _dy.value = 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cardsReady || _routeAnim != null) return;
    final a = _routeAnim = ModalRoute.of(context)?.animation;
    if (a == null || a.isCompleted) {
      _cardsReady = true;
    } else {
      a.addStatusListener(_onRouteStatus);
    }
  }

  void _onRouteStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    _routeAnim?.removeStatusListener(_onRouteStatus);
    if (mounted) setState(() => _cardsReady = true);
  }

  @override
  void dispose() {
    _routeAnim?.removeStatusListener(_onRouteStatus);
    _dy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track =
        ref.watch(liveCurrentTrackProvider).value ??
        ref.watch(currentTrackProvider).value;
    final cc = context.cc;
    final radio = track != null && radioOfTrack(ref, track) != null;
    final width = MediaQuery.sizeOf(context).width;
    final bigDesktop = (widget.desktop ?? isDesktop) && width >= _desktopBreakpoint;
    final wide = bigDesktop || width >= _wideBreakpoint;
    final reduce = MediaQuery.disableAnimationsOf(context);
    // Option «tinta della copertina» (D-54): one flat colour, else `bg`.
    final tinted = ref.watch(themeBackgroundProvider).coverBackdrop;
    final scaffold = Scaffold(
      backgroundColor: tinted
          ? resolvedHeroTint(context, ref, track?.coverKey)
          : cc.bg,
      body: SafeArea(
        child: ValueListenableBuilder<double>(
          valueListenable: _dy,
          builder: (_, dy, child) => AnimatedContainer(
            duration: _dragging || reduce ? Duration.zero : CcMotion.sheet,
            transform: Matrix4.translationValues(0, dy, 0),
            child: child,
          ),
          child: track == null
              ? _Empty(onClose: () => Navigator.of(context).maybePop())
              : LayoutBuilder(
                  builder: (context, c) {
                    final edge = !wide && !radio;
                    final player = _Player(
                      source: widget.source,
                      track: track,
                      edge: edge,
                      onQueue: wide
                          ? () => setState(() => _panel = PlayerPanel.queue)
                          : () => showPlayerPanels(context, PlayerPanel.queue),
                      desktop: widget.desktop ?? isDesktop,
                      linearBar: bigDesktop,
                      onDragUpdate: (d) {
                        _dragging = true;
                        _dy.value = (_dy.value + d.delta.dy).clamp(0.0, 600.0);
                      },
                      onDragEnd: _onDragEnd,
                    );
                    if (wide) {
                      // A short landscape screen: the player keeps its minimum height and scrolls.
                      final minH = _minPlayerHeight(context);
                      final Widget fit = c.maxHeight >= minH
                          ? player
                          : SingleChildScrollView(child: SizedBox(height: minH, child: player));
                      // Player and cards form one group, centred, so no hole opens between them.
                      return Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: bigDesktop ? 1480 : 1012,
                          ),
                          child: Row(
                            children: [
                              if (bigDesktop)
                                Expanded(flex: 5, child: fit)
                              else
                                Flexible(child: fit),
                              const SizedBox(width: CcDims.gap32),
                              // The player pads its own side by CcDims.margin: mirror it.
                              Padding(
                                padding: const EdgeInsets.only(
                                  right: CcDims.margin,
                                ),
                                child: SizedBox(
                                  width: bigDesktop && width >= 1100 ? 520 : 400,
                                  child: !_cardsReady
                                      ? null
                                      : Padding(
                                          padding: const EdgeInsets.symmetric(vertical: CcDims.gap16),
                                          child: PlayerTint(
                                            child: Builder(
                                              builder: (context) => Material(
                                                color: context.cc.surface1,
                                                borderRadius: BorderRadius.circular(CcDims.rPanel),
                                                clipBehavior: Clip.antiAlias,
                                                child: PlayerPanels(
                                                  panel: _panel,
                                                  docked: true,
                                                  onPanel: (p) => setState(() => _panel = p),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    // The lyrics edge peeks under the player (F-710, F-1573): the cover gives up its
                    // 26 dp. Where the controls do not fit, the edge is wholly below the fold and the
                    // page, never shorter than they need (landscape, small screens), scrolls.
                    final minH = _minPlayerHeight(context);
                    final peek = edge && c.maxHeight >= minH;
                    final height = peek ? c.maxHeight - _edgeVisible : math.max(c.maxHeight, minH);
                    return CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: !edge
                              ? SizedBox(height: height, child: player)
                              : SizedBox(
                                  height: height + _edgeVisible,
                                  child: Stack(
                                    children: [
                                      Positioned(top: 0, left: 0, right: 0, height: height, child: player),
                                      const Positioned(left: 0, right: 0, bottom: 0, child: PlayerTint(child: _LyricsEdge())),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
    if (!(widget.desktop ?? isDesktop)) return scaffold;
    // Desktop: Esc closes the full-screen player, like the arrow.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(autofocus: true, child: scaffold),
    );
  }
}

/// What header, title, seek row, controls and bottom row need, plus the desktop volume row and an 80 dp cover.
double _minPlayerHeight(BuildContext context) =>
    460 + 100 * MediaQuery.textScalerOf(context).scale(1);

/// The top of the «Testo» sheet showing under the player: a tap or a drag up opens it.
class _LyricsEdge extends StatefulWidget {
  const _LyricsEdge();

  @override
  State<_LyricsEdge> createState() => _LyricsEdgeState();
}

class _LyricsEdgeState extends State<_LyricsEdge> {
  double _moved = 0;

  void _open() => showPlayerPanels(context, PlayerPanel.lyrics);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: l.lyricsEditorTitle,
        hint: l.lyricsEdgeHint,
        child: GestureDetector(
          onVerticalDragStart: (_) => _moved = 0,
          onVerticalDragUpdate: (d) => _moved += d.delta.dy,
          onVerticalDragEnd: (d) {
            if (_moved < 0 || (d.primaryVelocity ?? 0) < 0) _open();
          },
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: _open,
              child: SizedBox(
                height: _edgeVisible + _edgeReserve,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(CcDims.gap8, _edgeReserve, CcDims.gap8, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cc.surface1,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(CcDims.rSheet)),
                    ),
                    child: Center(
                      child: Container(
                        width: CcDims.gap32,
                        height: CcDims.gap4,
                        decoration: BoxDecoration(
                          color: cc.textMuted,
                          borderRadius: BorderRadius.circular(CcDims.rBar),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: IconButton(
          tooltip: context.l10n.back,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: onClose,
        ),
      ),
      const Expanded(child: EmptyPlayerBody()),
    ],
  );
}
