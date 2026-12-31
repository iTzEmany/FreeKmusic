import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart' show Track;
import '../../l10n/l10n_ext.dart';
import '../../providers/continue_providers.dart';
import '../../providers/jam_providers.dart';
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show audioHandlerProvider, currentTrackProvider, isPlayingProvider, liveCurrentTrackProvider, streamLoadingProvider;
import '../../providers/track_ops.dart' show trackOpsProvider;
import '../../services/jam/jam_models.dart';
import '../../core/radio/radio_station.dart' show RadioStation;
import '../screens/devices/continue_ui.dart' show resumeHere;
import '../screens/devices/devices_sheet.dart';
import '../screens/jam/jam_requests_counter.dart';
import '../screens/jam/jam_screen.dart';
import '../screens/now_playing/now_playing_screen.dart';
import '../shell/bottom_bar.dart' show DockLayers;
import '../shell/player_bar_parts.dart' show VolumeControl;
import 'action_catalog.dart';
import '../../core/theme/cc_colors.dart';
import '../theme/app_theme.dart' show ccIconDensity;
import '../theme/tokens.dart';
import 'empty_player.dart';
import 'favorite_actions.dart';
import 'grow_route.dart';
import 'motion.dart';
import 'play_buttons.dart';
import 'radio_now.dart';
import 'radio_song.dart';
import '../../services/radio/icy_title.dart';
import '../../providers/nav_providers.dart' show searchHasMusicProvider;
import 'ring_progress.dart';
import '../../providers/radio_providers.dart' show onAirProvider;
import 'track_art.dart';
import 'library_mark.dart';
import 'marquee_text.dart';
import 'skip_icon.dart';
import '../../data/repositories/track_kinds.dart' show isEpisodeTrack;

/// Shared-element tags of the cover between the player (mini player or desktop
/// bar, by width) and Now Playing.
const kMiniCoverHero = 'player-cover-mini';
const kBarCoverHero = 'player-cover-bar';

/// The cover tag of whichever of the two the shell shows at this [width].
String coverHeroTagFor(double width) =>
    width >= CcDims.shellBreakpoint ? kBarCoverHero : kMiniCoverHero;

const _swipeDistance = 72.0;
const _swipeVelocity = 700.0;
const _flingDuration = CcMotion.enter;

/// The row at the top of the dock (the dock gives it background and clip):
/// swipe sideways to change track, up or tap to open Now Playing. With a Jam
/// active it shows the Jam's track and controls.
class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({super.key, this.desktop = false, this.onQueue});

  /// A narrow computer window: previous, next, queue and volume join the row.
  final bool desktop;
  final VoidCallback? onQueue;

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle =
      AnimationController(vsync: this, duration: _flingDuration)
        ..addListener(() {
          final a = _anim;
          if (a != null) _dx.value = a.value;
        });
  Animation<double>? _anim;
  // Drag offset: only the translate rebuilds while dragging, not the card.
  final _dx = ValueNotifier<double>(0);

  @override
  void dispose() {
    _settle.dispose();
    _dx.dispose();
    super.dispose();
  }

  Future<void> _animateTo(double target) {
    _anim = Tween<double>(
      begin: _dx.value,
      end: target,
    ).animate(CurvedAnimation(parent: _settle, curve: CcMotion.curveIn));
    return _settle.forward(from: 0);
  }

  Future<void> _onDragEnd(
    DragEndDetails d,
    double width,
    PlayerController ctrl,
  ) async {
    final v = d.primaryVelocity ?? 0;
    final dx = _dx.value;
    final go = dx.abs() > _swipeDistance || v.abs() > _swipeVelocity;
    final wantsNext = (dx != 0 ? dx : -v) < 0;
    // Past the last track the player would stop and the card disappear.
    if (!go || (wantsNext && !ctrl.hasNext)) {
      await _animateTo(0);
      return;
    }
    final dir = (dx != 0 ? dx : -v).sign;
    await _animateTo(dir * width);
    if (!mounted) return;
    dir < 0 ? ctrl.next() : ctrl.previous();
    _dx.value = -dir * width * 0.4;
    await _animateTo(0);
  }

  /// Global rect of the dock layers this mini-player sits in (its own box if
  /// it is shown outside one).
  Rect _dockRect() {
    RenderBox? box;
    context.visitAncestorElements((e) {
      if (e.widget is! DockLayers) return true;
      box = e.findRenderObject() as RenderBox?;
      return false;
    });
    box ??= context.findRenderObject() as RenderBox;
    return box!.localToGlobal(Offset.zero) & box!.size;
  }

  void _openNowPlaying() => Navigator.of(context, rootNavigator: true).push(
    growRoute<void>(
      from: _dockRect(),
      builder: (_) => const NowPlayingScreen(),
      reduceMotion: MediaQuery.disableAnimationsOf(context),
    ),
  );

  void _openJam() => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => const JamScreen()));

  @override
  Widget build(BuildContext context) {
    final jam = ref.watch(jamProvider);
    final jamItem = jam.active ? jam.jam?.current : null;
    final track =
        ref.watch(liveCurrentTrackProvider).value ??
        ref.watch(currentTrackProvider).value;
    final inJam = jam.active;
    final empty = !inJam && track == null;
    // The departure waits in pause: «In ascolto su <nome>» / «Riprendi qui · brano» (R-285).
    final listeningOn = inJam || track == null ? null : ref.watch(continueProvider.select((s) => s.listeningOnName));

    final l = context.l10n;
    final ctrl = ref.read(playerControllerProvider);
    final width = MediaQuery.sizeOf(context).width;

    final radio = (!inJam && track != null) ? radioOfTrack(ref, track) : null;
    final link = radio == null ? null : radioLinkOf(ref);
    final onAir = link == null || !radioIsLive(link) ? null : ref.watch(onAirProvider).value;
    final String title;
    final String subtitle;
    final bool playing;
    if (inJam) {
      title = jamItem?.title ?? l.jamNothingPlaying;
      subtitle = l.jamPeople(jam.jam?.participants.length ?? 1);
      playing = jam.jam?.playing ?? false;
    } else if (empty) {
      title = l.playerEmptyTitle;
      subtitle = emptyPlayerSubtitle(context, ref.watch(lastQueueProvider).value);
      playing = false;
    } else {
      final t = track!;
      // A radio: the song on air, and the station below it.
      final song = radio == null ? null : splitIcyTitle(onAir, radio.name);
      final texts = radio == null
          ? null
          : onAir == null
          ? radioTexts(l, radio, null, link!)
          : (title: song?.title ?? onAir, subtitle: l.radioLiveOn(radio.name));
      title = listeningOn == null ? texts?.title ?? t.title : l.continueListeningOn(listeningOn);
      final loading = ref.watch(streamLoadingProvider).value ?? false;
      subtitle = listeningOn != null
          ? l.continueResumeTrack(t.title)
          : loading
          ? l.playerLoading
          : texts?.subtitle ?? t.artist ?? l.unknownArtist;
      playing = ref.watch(isPlayingProvider).value ?? false;
    }

    final card = _MiniCard(
      inJam: inJam,
      empty: empty,
      track: track,
      radio: radio,
      title: title,
      subtitle: subtitle,
      playing: playing,
      // «+» takes the place of the heart while a song is on air.
      song: radio == null || !ref.watch(searchHasMusicProvider) ? null : splitIcyTitle(onAir, radio.name),
      lost: link?.retryAt != null,
      desktop: widget.desktop,
      onQueue: widget.onQueue,
    );

    return RiseIn(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: inJam || empty ? null : (_) => _settle.stop(),
        onHorizontalDragUpdate: inJam || empty ? null : (d) => _dx.value += d.delta.dx,
        onHorizontalDragEnd: inJam || empty ? null : (d) => _onDragEnd(d, width, ctrl),
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -300) {
            inJam ? _openJam() : _openNowPlaying();
          }
        },
        child: ValueListenableBuilder<double>(
          valueListenable: _dx,
          // InkWell gives Enter/Space and the focus ring; the rest of the
          // gestures stay on the GestureDetector above.
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              button: true,
              // The empty card is announced once when it appears (F-48).
              liveRegion: empty,
              label: empty || listeningOn != null ? '$title. $subtitle' : l.nowPlaying,
              child: InkWell(
                onTap: inJam ? _openJam : listeningOn != null ? () => unawaited(resumeHere(context, ref)) : _openNowPlaying,
                child: card,
              ),
            ),
          ),
          builder: (_, dx, c) =>
              Transform.translate(offset: Offset(dx, 0), child: c),
        ),
      ),
    );
  }
}

class _MiniCard extends ConsumerWidget {
  const _MiniCard({
    required this.inJam,
    required this.empty,
    required this.track,
    required this.radio,
    required this.title,
    required this.subtitle,
    required this.playing,
    required this.song,
    required this.lost,
    required this.desktop,
    required this.onQueue,
  });

  final bool desktop;
  final VoidCallback? onQueue;

  final bool inJam;

  /// Nothing plays and there is no Jam (D-364): a quiet card whose ▶ starts something.
  final bool empty;
  final Track? track;
  final RadioStation? radio;
  final String title;
  final String subtitle;
  final bool playing;
  final IcySong? song;

  /// The radio is down: the button tries again, as the full player's does.
  final bool lost;

  /// A computer's row has the desktop bar's round button, the spinner over it: one button, the focus stays.
  Widget _roundPlay(BuildContext context, {required bool loading, required String tooltip, required VoidCallback? onPressed}) => Stack(
    alignment: Alignment.center,
    children: [
      PlayCircleButton(
        size: CcDims.gap48 - CcDims.gap8,
        playing: playing,
        icon: lost ? Icons.replay_rounded : null,
        tooltip: tooltip,
        onPressed: onPressed,
      ),
      if (loading)
        IgnorePointer(
          child: SizedBox.square(
            dimension: CcDims.gap32,
            child: CircularProgressIndicator(
              key: const ValueKey('mini-loading'),
              strokeWidth: 2,
              color: context.cc.onAccent,
              semanticsLabel: context.l10n.playerLoading,
            ),
          ),
        ),
    ],
  );

  Widget _cover(CcColors cc, double size) {
    if (inJam) {
      return RingProgress(
        size: size,
        live: true,
        child: DecoratedBox(
          decoration: BoxDecoration(color: cc.surface3, shape: BoxShape.circle),
          child: Icon(Icons.queue_music_rounded, color: cc.accent),
        ),
      );
    }
    final track = this.track;
    if (empty || track == null) return EmptyPlayerDisc(size: size);
    return TrackMark(
      track: track,
      quiet: true,
      readOnly: true,
      child: RingProgress(
        size: size,
        live: radio != null,
        child: TrackArt(
          track: track,
          size: RingProgress.innerSize(size),
          radius: RingProgress.innerSize(size) / 2,
          heroTag: kMiniCoverHero,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final ctrl = ref.read(playerControllerProvider);
    final track = this.track;
    final radio = this.radio;
    // An episode: pause and «Avanti 30», without devices and heart (the player has them).
    final episode = !inJam && isEpisodeTrack(track);
    final coverSize = desktop ? CcDims.gap48 - CcDims.gap8 : 52.0;
    // Previous, next, queue and volume: what a phone leaves to gestures and side keys.
    final transport = desktop && !inJam && !empty;
    return FocusTraversalGroup(
      child: ConstrainedBox(
        // Grows with the text so nothing overflows at 200 %.
        constraints: BoxConstraints(minHeight: desktop ? CcDims.gap48 - CcDims.gap8 : CcDims.miniPlayerHeight),
        child: LayoutBuilder(builder: (context, box) {
          // A narrow row drops devices first, then the queue (both are in the full player), so the
          // title keeps 96 px (times the text size).
          final titleRoom = MediaQuery.textScalerOf(context).scale(CcDims.gap48 * 2);
          final fixed = CcDims.gap4 + coverSize + CcDims.gap8 + CcDims.gap48 - CcDims.gap8;
          // Heart or «+», previous, play, next, volume; an episode has «30» and no heart.
          final base = fixed + 4 * (CcDims.gap48 - CcDims.gap8);
          final showQueue = !transport || box.maxWidth - base - (CcDims.gap48 - CcDims.gap8) >= titleRoom;
          final devices = !empty && !episode && radio == null;
          final showDevices = devices && (!transport || box.maxWidth - base - 2 * (CcDims.gap48 - CcDims.gap8) >= titleRoom);
          final previous = _MiniButton(icon: Icons.skip_previous_rounded, size: desktop ? 24 : 22, tooltip: l.previousTrack, onPressed: ctrl.previous);
          final devicesButton = _MiniButton(
            icon: Icons.devices_rounded,
            tooltip: l.devicesTitle,
            onPressed: () => DevicesSheet.show(context),
          );
          final loading = !inJam && (ref.watch(streamLoadingProvider).value ?? false);
          final playTip = empty
              ? emptyPlayerAction(l, ref.watch(lastQueueProvider).value)
              : lost ? l.retry : playing ? l.pause : l.play;
          final onPlay = lost
              ? ref.read(audioHandlerProvider).play // not the toggle: during the wait that one pauses
              : empty
              ? ref.read(trackOpsProvider).playWhenEmpty
              : inJam
              ? () => ref.read(jamProvider.notifier).send(playing ? const JamCommand.pause() : const JamCommand.play())
              : ctrl.togglePlayPause;
          return Row(
            children: [
              const SizedBox(width: CcDims.gap4),
              _cover(context.cc, coverSize),
              SizedBox(width: desktop ? CcDims.gap8 : CcDims.gap10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    () {
                      final style = theme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: empty ? cc.textMuted : null);
                      // Nothing playing: a static label, no endless animation.
                      return empty
                          ? Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
                          : MarqueeText(title, style: style, cycles: playing ? null : 1);
                    }(),
                    Row(
                      children: [
                        if (inJam)
                          Padding(
                            padding: const EdgeInsets.only(right: CcDims.gap6),
                            child: Icon(Icons.circle, size: 8, color: cc.accent),
                          ),
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const JamRequestsCounter(),
              // A computer has them after the queue.
              if (devices && !transport) devicesButton,
              if (song case final s?)
                RadioSongMark(key: ValueKey(s), song: s)
              else if (radio != null)
                RadioHeartButton(station: radio, color: cc.textMuted)
              else if (!inJam && !episode && track != null)
                _MiniButton(
                  icon: Icons.favorite_rounded,
                  iconWidget: HeartIcon(favorite: track.isFavorite),
                  color: track.isFavorite ? cc.accent : null,
                  tooltip: track.isFavorite ? l.removeFromFavorites : l.bulkAddToFavorites,
                  onPressed: () => toggleFavorite(context, ref, track),
                ),
              if (transport) previous,
              if (desktop)
                _roundPlay(context, loading: loading, tooltip: playTip, onPressed: onPlay)
              else
                _MiniButton(
                iconWidget: loading
                    ? SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          key: const ValueKey('mini-loading'),
                          semanticsLabel: l.playerLoading,
                        ),
                      )
                    : null,
                icon: lost ? Icons.replay_rounded : playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: empty ? cc.accent : cc.text,
                size: 28,
                tooltip: playTip,
                onPressed: onPlay,
              ),
              if (episode)
                _MiniButton(
                  icon: Icons.forward_30_rounded,
                  iconWidget: const SkipIcon(forward: true, size: 28),
                  color: cc.text,
                  tooltip: l.skipAhead30,
                  onPressed: () => ref.read(audioHandlerProvider).fastForward(),
                ),
              if (transport) ...[
                _MiniButton(icon: Icons.skip_next_rounded, size: 24, tooltip: l.nextTrack, onPressed: ctrl.next),
                if (showQueue)
                  _MiniButton(icon: CatalogAction.queuePanel.icon, tooltip: CatalogAction.queuePanel.label(l), onPressed: onQueue),
                if (showDevices) devicesButton,
                const SizedBox.square(dimension: CcDims.gap48 - CcDims.gap8, child: VolumeControl()),
              ] else
                const SizedBox(width: CcDims.gap4),
            ],
          );
        }),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 22,
    this.iconWidget,
  });

  final IconData icon;

  /// In place of [icon] (the heart that beats).
  final Widget? iconWidget;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    iconSize: size,
    color: color ?? context.cc.textMuted,
    visualDensity: ccIconDensity,
    icon: iconWidget ?? Icon(icon),
  );
}
