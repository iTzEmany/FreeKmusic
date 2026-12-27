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
import '../../../providers/player_streams.dart' show PlayContext, currentShadowRowProvider, currentTrackProvider, durationProvider, liveCurrentTrackProvider, playContextProvider, streamLoadingProvider;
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
import 'episode_links.dart';
import 'episode_player.dart';
import 'spectrum_bars.dart';
import 'radio_player.dart';
import '../../widgets/show_msg.dart';
import '../../../providers/radio_providers.dart' show onAirProvider;
import '../../widgets/radio_now.dart';
import '../../widgets/station_disc.dart';
import '../../widgets/favorite_actions.dart';
import '../../widgets/mini_player.dart' show coverHeroTagFor;
import '../../widgets/library_mark.dart';
import '../../../providers/suggestion_actions.dart';
import '../../widgets/track_actions.dart';
import 'now_playing_controls.dart';
import 'np_source.dart';
import 'np_source_local.dart';
import '../../widgets/motion.dart';
import '../../widgets/ring_progress.dart';
import '../../theme/theme_providers.dart';
import '../../theme/theme_background.dart' show ThemeBackdrop;
import '../../theme/colored_background.dart' show CoversBackground;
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
    PlayContextKind.jam => l.jamTitle,
  };
}

/// Opens the player on top of everything, as the desktop bar does.
Future<void> openPlayer(BuildContext context) =>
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
    unawaited(openPlayer(context));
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
  // False while the route opens or closes: a see-through page would show the
  // pages below through the player.
  bool _settled = true;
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
    if (_routeAnim != null) return;
    final a = _routeAnim = ModalRoute.of(context)?.animation;
    _settled = a == null || a.isCompleted;
    if (_settled) _cardsReady = true;
    a?.addStatusListener(_onRouteStatus);
  }

  void _onRouteStatus(AnimationStatus s) {
    if (!mounted) return;
    setState(() {
      _settled = s == AnimationStatus.completed;
      if (_settled) _cardsReady = true;
    });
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
    final episode = isEpisodeTrack(track);
    final width = MediaQuery.sizeOf(context).width;
    final bigDesktop = (widget.desktop ?? isDesktop) && width >= _desktopBreakpoint;
    final wide = bigDesktop || width >= _wideBreakpoint;
    final reduce = MediaQuery.disableAnimationsOf(context);
    // Option «tinta della copertina» (D-54): one flat colour, else the theme's
    // own background behind the app, or `bg` when it has none.
    final background = ref.watch(themeBackgroundProvider);
    final tinted = background.coverBackdrop;
    final scaffold = CoversBackground(active: tinted, child: Scaffold(
      backgroundColor: tinted
          ? resolvedHeroTint(context, ref, track?.coverKey)
          : background.isCustom
          ? Colors.transparent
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
                    final edge = !wide;
                    final player = _Player(
                      source: widget.source,
                      track: track,
                      edge: edge,
                      onQueue: wide
                          ? () => setState(() => _panel = PlayerPanel.queue)
                          : () => showPlayerPanels(context, PlayerPanel.queue),
                      desktop: widget.desktop ?? isDesktop,
                      linearBar: bigDesktop,
                      onChapters: wide
                          ? () => setState(() => _panel = PlayerPanel.chapters)
                          : () => showPlayerPanels(context, PlayerPanel.chapters),
                      onDragUpdate: (d) {
                        _dragging = true;
                        _dy.value = (_dy.value + d.delta.dy).clamp(0.0, 600.0);
                      },
                      onDragEnd: _onDragEnd,
                    );
                    if (wide) {
                      // A short landscape screen: the player keeps its minimum height and scrolls.
                      final minH = _minPlayerHeight(context, episode: episode, radio: radio);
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
                    return NpPhoneBody(
                      player: player,
                      minHeight: _minPlayerHeight(context, episode: episode, radio: radio),
                      edge: edge ? PlayerTint(child: _LyricsEdge(episode: episode, radio: radio)) : null,
                    );
                  },
                ),
        ),
      ),
    ));
    // While the route fades a see-through player would show the pages below: it
    // paints the app's background itself meanwhile.
    final page = Stack(
      fit: StackFit.expand,
      children: [
        !tinted && background.isCustom && !_settled ? const ThemeBackdrop() : const SizedBox.shrink(),
        scaffold,
      ],
    );
    // Desktop: Esc closes the full-screen player, like the arrow. An episode has its skips too.
    // One tree for both kinds: going from a song to an episode must not rebuild the player from scratch.
    final desktop = widget.desktop ?? isDesktop;
    return CallbackShortcuts(
      bindings: {
        if (episode) ...episodeSkipKeys(ref),
        if (desktop) const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(autofocus: true, includeSemantics: desktop, child: page),
    );
  }
}

/// What header, title, seek row, controls and bottom row need, plus the desktop volume row and an 80 dp cover.
double _minPlayerHeight(BuildContext context, {required bool episode, required bool radio}) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  // Heading and card instead of title and seek row; large text scrolls them.
  if (radio) return largeEpisodeText(context) ? 320 + 100 * scale : 460 + 100 * scale;
  if (!episode) return 460 + 100 * scale;
  // Large text: the middle scrolls, only header and controls need room. Else three title lines and the chapter.
  return largeEpisodeText(context) ? 320 + 100 * scale : 520 + 100 * scale;
}

class _LyricsEdge extends StatelessWidget {
  const _LyricsEdge({required this.episode, required this.radio});

  final bool episode, radio;

  @override
  Widget build(BuildContext context) => LyricsEdge(
    label: radio ? context.l10n.panelAired : (episode ? context.l10n.panelEpisode : null),
    onOpen: () => showPlayerPanels(
      context,
      radio ? PlayerPanel.aired : (episode ? PlayerPanel.episode : PlayerPanel.lyrics),
    ),
  );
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
