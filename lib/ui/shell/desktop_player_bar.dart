import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/continue_providers.dart';
import '../../providers/jam_providers.dart';
import '../../providers/nav_providers.dart';
import '../../providers/player_providers.dart';
import '../widgets/repeat_label.dart';
import '../../providers/player_streams.dart' show audioHandlerProvider, currentShadowRowProvider, currentTrackProvider, isPlayingProvider, liveCurrentTrackProvider, repeatProvider;
import '../../providers/track_ops.dart' show trackOpsProvider;
import '../../services/audio/play_queue.dart';
import '../../services/jam/jam_models.dart';
import '../screens/devices/continue_ui.dart'
    show ContinueSuggestionPill, resumeHere;
import '../screens/devices/devices_sheet.dart';
import '../screens/jam/jam_screen.dart';
import '../screens/jam/jam_command.dart';
import '../screens/now_playing/now_playing_screen.dart';
import '../theme/tokens.dart';
import '../widgets/artist_links.dart';
import '../screens/jam/jam_requests_counter.dart';
import '../widgets/empty_player.dart';
import '../widgets/favorite_actions.dart';
import '../widgets/focus_ring_button.dart';
import '../widgets/mini_player.dart' show kBarCoverHero;
import '../widgets/play_buttons.dart';
import '../widgets/motion.dart';
import '../widgets/track_art.dart';
import '../widgets/action_catalog.dart';
import '../widgets/karaoke_sheet.dart';
import '../screens/now_playing/now_playing_controls.dart' show SleepChip;
import '../widgets/radio_now.dart';
import '../widgets/radio_song.dart';
import '../../services/radio/icy_title.dart';
import '../widgets/ring_progress.dart';
import '../widgets/skip_icon.dart';
import '../../providers/radio_providers.dart' show onAirProvider;
import '../widgets/shuffle_button.dart';
import 'player_bar_parts.dart';
import '../widgets/quality_tag.dart';
import '../widgets/speed_button.dart';
import 'shell_layout.dart';
import '../widgets/marquee_text.dart';
import '../../data/repositories/track_kinds.dart';

/// The 80 px player of the desktop layout (replaces the mini-player).
class DesktopPlayerBar extends ConsumerWidget {
  const DesktopPlayerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final jam = ref.watch(jamProvider);
    final track =
        ref.watch(liveCurrentTrackProvider).value ??
        ref.watch(currentTrackProvider).value;
    final inJam = jam.active;
    final live = track != null && radioOfTrack(ref, track) != null;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < CcDims.wideBreakpoint;
    // Below 1200 the seek line between the three columns would be too short (under 260 px).
    final seekAbove = width < CcDims.xlBreakpoint;
    final info = inJam
        ? _JamInfo(state: jam)
        : track == null
        ? const _EmptyInfo()
        : _TrackInfo(track: track);
    return Material(
      color: cc.surface1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ContinueSuggestionPill(),
          Container(
            // The narrower bar's two text lines sit under the seek line: it grows with them.
            height: CcDims.desktopPlayerBarHeight + (seekAbove ? math.max(0, MediaQuery.textScalerOf(context).scale(32) - 32) : 0),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: cc.surface3)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: seekAbove
                ? Column(
                    children: [
                      SizedBox(height: 20, child: track == null || inJam || live ? null : BarSeek(track: track, slim: true)),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: info),
                            const JamRequestsCounter(),
                            inJam ? const _JamControls() : _Center(track: track, live: live, compact: compact, seekAbove: true),
                            compact ? const _Right(compact: true) : const Expanded(child: _Right()),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 3, child: info),
                      const JamRequestsCounter(),
                      Expanded(
                        flex: 4,
                        child: inJam ? const _JamControls() : _Center(track: track, live: live),
                      ),
                      const Expanded(flex: 3, child: _Right()),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Nothing plays (D-364): the bar keeps its place, with the last queue named.
class _EmptyInfo extends ConsumerWidget {
  const _EmptyInfo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final subtitle = emptyPlayerSubtitle(
      context,
      ref.watch(lastQueueProvider).value,
    );
    return Semantics(
      liveRegion: true,
      container: true,
      label: '${l.playerEmptyTitle}. $subtitle',
      excludeSemantics: true,
      child: Row(
        children: [
          const EmptyPlayerDisc(size: 56),
          const SizedBox(width: CcDims.gap12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.playerEmptyTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyLarge?.copyWith(color: cc.textMuted),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackInfo extends ConsumerWidget {
  const _TrackInfo({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final playing = ref.watch(isPlayingProvider).value ?? false;
    final radio = radioOfTrack(ref, track);
    final fav = track.queueId.isOnline
        ? ref.watch(currentShadowRowProvider)
        : track;
    final onAir = radio == null ? null : ref.watch(onAirProvider).value;
    final texts = radio == null ? null : radioTexts(l, radio, onAir, radioLinkOf(ref));
    final listeningOn = ref.watch(
      continueProvider.select((s) => s.listeningOnName),
    );
    void openPlayer() => Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()));
    return Row(
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Semantics(
            button: true,
            label: l.nowPlaying,
            onTap: openPlayer,
            excludeSemantics: true,
            child: FocusRingButton(
              onTap: openPlayer,
              child: RingProgress(
                size: 56,
                live: radio != null,
                child: TrackArt(
                  track: track,
                  size: RingProgress.innerSize(56),
                  radius: RingProgress.innerSize(56) / 2,
                  heroTag: kBarCoverHero,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: CcDims.gap12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MarqueeText(texts?.title ?? track.title, style: theme.bodyLarge, cycles: playing ? null : 1),
              if (listeningOn != null)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () => unawaited(resumeHere(context, ref)),
                  child: Text(
                    l.continueListeningResume(listeningOn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              else if (radio == null)
                ArtistLinks(track, style: theme.bodyMedium, minHeight: 36)
              else
                Text(
                  texts!.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyMedium,
                ),
            ],
          ),
        ),
        if (radio != null) ...[
          if (splitIcyTitle(onAir, radio.name) case final song?) RadioSongMark(key: ValueKey(song), song: song),
          RadioHeartButton(station: radio, color: cc.textMuted),
        ]
        else
          IconButton(
            tooltip: fav?.isFavorite ?? false
                ? l.removeFromFavorites
                : l.bulkAddToFavorites,
            // Disabled until a stream is bound to its library row.
            onPressed: fav == null
                ? null
                : () => toggleFavorite(context, ref, fav),
            icon: HeartIcon(
              favorite: fav?.isFavorite ?? false,
              color: fav?.isFavorite ?? false ? cc.accent : cc.textMuted,
            ),
          ),
      ],
    );
  }
}

class _JamInfo extends StatelessWidget {
  const _JamInfo({required this.state});

  final JamUiState state;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final cur = state.jam?.current;
    final playing = state.jam?.playing ?? false;
    return InkWell(
      onTap: () => Navigator.of(
        context,
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => const JamScreen())),
      child: Row(
        children: [
          RingProgress(
            size: 56,
            live: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cc.surface3,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.queue_music_rounded, color: cc.accent),
            ),
          ),
          const SizedBox(width: CcDims.gap12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  cur?.title ?? l.jamNothingPlaying,
                  style: theme.bodyLarge,
                  cycles: playing ? null : 1,
                ),
                Row(
                  children: [
                    Icon(Icons.circle, size: 8, color: cc.accent),
                    const SizedBox(width: CcDims.gap6),
                    Text(
                      l.jamPeople(state.jam?.participants.length ?? 1),
                      style: theme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JamControls extends ConsumerWidget {
  const _JamControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(jamProvider);
    final playing = s.jam?.playing ?? false;
    final ctrl = ref.read(jamProvider.notifier);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PlayCircleButton(
          size: 40,
          playing: playing,
          onPressed: s.jam?.current == null
              ? null
              : () => sendJamCommand(
                  context,
                  ctrl,
                  playing ? const JamCommand.pause() : const JamCommand.play(),
                ),
        ),
        if (s.isHost)
          IconButton(
            tooltip: l.nextTrack,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: () =>
                sendJamCommand(context, ctrl, const JamCommand.next()),
          ),
      ],
    );
  }
}

/// Transport buttons and the seek line.
class _Center extends ConsumerWidget {
  const _Center({required this.track, this.live = false, this.compact = false, this.seekAbove = false});

  final Track? track;

  /// A radio: no shuffle, repeat or seek line, a «In diretta» mark instead.
  final bool live;

  /// A small window: only previous, play and next.
  final bool compact;

  /// The seek line runs along the top of the bar: no line under the buttons.
  final bool seekAbove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final ctrl = ref.read(playerControllerProvider);
    final playing = ref.watch(isPlayingProvider).value ?? false;
    final repeat = ref.watch(repeatProvider).value ?? PlayRepeat.off;
    final hasTrack = track != null;
    final episode = isEpisodeTrack(track);
    final link = live ? radioLinkOf(ref) : null;
    final lost = link?.retryAt != null;
    Widget skip(bool forward) => IconButton(
      tooltip: forward ? l.skipAhead30 : l.skipBack15,
      icon: SkipIcon(forward: forward, size: 28),
      onPressed: () {
        final h = ref.read(audioHandlerProvider);
        forward ? h.fastForward() : h.rewind();
      },
    );
    final buttons = SizedBox(
          height: 40,
          child: Row(
            mainAxisSize: seekAbove ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!live && !episode && !compact) const ShuffleModeButton(size: 20, dot: false),
              IconButton(
                tooltip: l.previousTrack,
                onPressed: hasTrack ? ctrl.previous : null,
                icon: const Icon(Icons.skip_previous_rounded),
              ),
              if (episode) skip(false),
              PlayCircleButton(
                size: 36,
                playing: playing,
                icon: lost ? Icons.replay_rounded : null,
                tooltip: lost
                    ? l.retry
                    : hasTrack
                    ? null
                    : emptyPlayerAction(l, ref.watch(lastQueueProvider).value),
                // Lost: not the toggle, which pauses during the wait.
                onPressed: lost
                    ? ref.read(audioHandlerProvider).play
                    : hasTrack
                    ? ctrl.togglePlayPause
                    : ref.read(trackOpsProvider).playWhenEmpty,
              ),
              if (episode) skip(true),
              IconButton(
                tooltip: l.nextTrack,
                onPressed: hasTrack ? ctrl.next : null,
                icon: const Icon(Icons.skip_next_rounded),
              ),
              if (!live && !episode && !compact)
                IconButton(
                  tooltip: repeatModeLabel(l, repeat),
                  iconSize: 20,
                  onPressed: ctrl.cycleRepeat,
                  icon: Icon(
                    repeat == PlayRepeat.one
                        ? Icons.repeat_one_rounded
                        : Icons.repeat_rounded,
                    color: repeat == PlayRepeat.off ? cc.textMuted : cc.accent,
                  ),
                ),
            ],
          ),
        );
    if (compact) return buttons;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (seekAbove && !live)
          // The quality and speed chips of the seek line sit beside the buttons.
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              barSlot(track == null ? null : QualityTag(track!)),
              buttons,
              barSlot(const SpeedButton()),
            ],
          )
        else
          buttons,
        if (link != null)
          Text(
            radioState(l, link),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: cc.accentText),
          )
        else if (!seekAbove)
          BarSeek(track: track),
      ],
    );
  }
}

/// Lyrics, queue, devices, mute and volume.
class _Right extends ConsumerWidget {
  const _Right({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final panel = watchSidePanel(context, ref);
    // An episode has no lyrics: the same place opens its description.
    final episode = isEpisodeTrack(ref.watch(liveCurrentTrackProvider).value ?? ref.watch(currentTrackProvider).value);
    Color on(SidePanel p) => panel == p ? cc.accent : cc.textMuted;
    // Karaoke and sleep timer stay reachable from the player on a narrow window.
    final roomy = MediaQuery.sizeOf(context).width >= 900;
    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          tooltip: episode ? l.panelEpisode : l.lyrics,
          icon: Icon(episode ? Icons.info_outline_rounded : Icons.lyrics_outlined, color: on(SidePanel.lyrics)),
          onPressed: () => toggleSidePanel(context, ref, SidePanel.lyrics),
        ),
        if (roomy) ...const [KaraokeButton(), SleepChip()],
        IconButton(
          tooltip: CatalogAction.queuePanel.label(l),
          icon: Icon(CatalogAction.queuePanel.icon, color: on(SidePanel.queue)),
          onPressed: () => toggleSidePanel(context, ref, SidePanel.queue),
        ),
        IconButton(
          tooltip: l.devicesTitle,
          icon: Icon(Icons.devices_rounded, color: cc.textMuted),
          onPressed: () => DevicesSheet.show(context),
        ),
        // What the buttons leave, up to 168 px; with little of it, a button that opens the slider.
        compact
            ? const SizedBox(width: CcDims.gap48, child: VolumeControl())
            : Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 168),
                  child: const VolumeControl(),
                ),
              ),
      ],
    );
  }
}
