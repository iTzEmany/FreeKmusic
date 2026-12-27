import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import '../../widgets/action_catalog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart' show AppLocalizations;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/spectrum_providers.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/karaoke_providers.dart' show karaokeButtonVisibleProvider;
import '../../../providers/player_providers.dart';
import '../../../providers/sleep_timer_provider.dart';
import '../../../services/audio/play_queue.dart';
import '../../theme/tokens.dart';
import '../../widgets/chapter_track_shape.dart';
import '../../widgets/skip_icon.dart';
import '../../widgets/duration_choice_sheet.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/play_buttons.dart';
import '../../widgets/quality_tag.dart';
import '../../widgets/repeat_label.dart';
import '../../widgets/seek_bar.dart';
import '../../widgets/shuffle_button.dart';
import '../../widgets/smooth_position.dart';
import '../../widgets/speed_button.dart';
import '../devices/continue_ui.dart';
import '../../widgets/karaoke_sheet.dart';
import '../devices/devices_sheet.dart';
import 'np_source.dart';
import 'np_source_local.dart';

part 'np_layout.dart';

/// «Elapsed · bar · total» (tap the total for the rest), the quality tag and
/// the speed centred below. Clock, duration and seek come from [source].
class NpSeekRow extends ConsumerStatefulWidget {
  const NpSeekRow({
    super.key,
    this.track,
    this.accessible = false,
    this.source = const LocalNpSource(),
    this.chapterMarks = const [],
  });

  final NpSource source;

  /// Where the chapters begin, as fractions: the bar is cut there.
  final List<double> chapterMarks;

  /// True when no ring slider is shown: the bar then speaks to a screen reader.
  final bool accessible;

  /// Null (the Jam): no quality tag and no speed.
  final Track? track;

  @override
  ConsumerState<NpSeekRow> createState() => _NpSeekRowState();
}

/// Inset from the page margin shared by the title, the seek row and the glyphs
/// of the 48 px icon buttons at the row ends.
const npEdge = 12.0;

class _NpSeekRowState extends ConsumerState<NpSeekRow> {
  final _smooth = SmoothPosition();
  bool _remaining = false;
  ValueListenable<Duration> get _pos => widget.source.position ?? _smooth;

  @override
  void initState() {
    super.initState();
    if (widget.source.position == null) _smooth.followPlayer(ref);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _smooth.bindTickerMode(context);
  }

  @override
  void dispose() {
    _smooth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: cc.npSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final dur = widget.source.duration(ref);
    // An episode: the speed in view, no analysis of the file.
    final episode = widget.source.caps.contains(NpCap.skip);
    // Never below the widest «m:ss», so the bar does not move as time runs.
    const side = BoxConstraints(minWidth: 44);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: npEdge),
          child: Row(
            children: [
              ConstrainedBox(
                constraints: side,
                child: SeekTime(position: _pos, duration: dur, style: style),
              ),
              // The player's bar speaks for itself (±5 s).
              Expanded(
                child: ExcludeSemantics(
                  excluding: !widget.accessible,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: cc.accent,
                      inactiveTrackColor: cc.npTrack,
                      // Divisions give the ±5 s step, not visible marks.
                      tickMarkShape: SliderTickMarkShape.noTickMark,
                      trackShape: widget.chapterMarks.isEmpty ? null : ChapterTrackShape(widget.chapterMarks),
                      thumbColor: cc.text,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 10,
                      ),
                      overlayColor: cc.accent.withValues(alpha: 0.28),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                    ),
                    child: SeekBar(
                      semanticLabel: Localizations.of<AppLocalizations>(context, AppLocalizations)?.seekPosition,
                      position: _pos,
                      duration: dur,
                      onSeek: (d) => widget.source.seek(ref, d),
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(() => _remaining = !_remaining),
                child: ConstrainedBox(
                  constraints: side.copyWith(minHeight: 48),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _remaining
                        ? SeekTime(
                            position: _pos,
                            duration: dur,
                            remaining: true,
                            style: style,
                          )
                        : Text(formatDuration(dur.inMilliseconds), style: style),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.track != null)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CcDims.gap8,
            children: [
              if (episode && widget.source.caps.contains(NpCap.speed)) const SpeedButton(big: true),
              QualityTag(widget.track!),
              if (!episode && widget.source.caps.contains(NpCap.speed)) const SpeedButton(),
              // The rays stand still with «Riduci animazioni»: say why they are off.
              if (!episode && widget.source.caps.contains(NpCap.bars) && MediaQuery.disableAnimationsOf(context))
                _Analyzing(widget.track!.id),
            ],
          ),
      ],
    );
  }
}

class _Analyzing extends ConsumerWidget {
  const _Analyzing(this.trackId);

  final int trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(spectrumStatusProvider(trackId)) == SpectrumStatus.running
      ? Text(context.l10n.spectrumAnalyzing, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.cc.npSecondary))
      : const SizedBox.shrink();
}

/// Shuffle · previous · play · next · repeat; an episode has the skips around play.
class NpControls extends ConsumerWidget {
  const NpControls({super.key, this.source = const LocalNpSource()});

  final NpSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final playing = source.playing(ref);
    final loading = source.loading(ref);
    final modes = source.caps.contains(NpCap.shuffleRepeat);
    final shuffle = modes ? source.shuffleButton(context, const ShuffleModeButton()) : null;
    final loop = modes ? source.repeat(context, ref) : null;
    final repeat = loop?.mode ?? PlayRepeat.off;
    final repeatOn = repeat != PlayRepeat.off;
    final skips = source.caps.contains(NpCap.skip);
    Widget skipButton(bool forward) => IconButton(
      tooltip: forward ? l.skipAhead30 : l.skipBack15,
      iconSize: 40,
      onPressed: source.skip(ref, forward: forward),
      icon: SkipIcon(forward: forward, size: 40),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ?shuffle,
        IconButton(
          tooltip: l.previousTrack,
          iconSize: 36,
          onPressed: source.previous(context, ref),
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        if (skips) skipButton(false),
        if (loading)
          Padding(
            padding: const EdgeInsets.all(CcDims.gap12),
            child: SizedBox.square(
              dimension: 40,
              child: CircularProgressIndicator(
                key: const ValueKey('np-controls-loading'),
                semanticsLabel: l.playerLoading,
              ),
            ),
          )
        else if (source.lost(ref))
          IconButton.filled(
            tooltip: l.retry,
            iconSize: 32,
            style: IconButton.styleFrom(fixedSize: const Size.square(64)),
            onPressed: source.playPause(context, ref),
            icon: const Icon(Icons.replay_rounded),
          )
        else
          PlayCircleButton(
            size: 64,
            playing: playing,
            onPressed: source.playPause(context, ref),
          ),
        if (skips) skipButton(true),
        IconButton(
          tooltip: l.nextTrack,
          iconSize: 36,
          onPressed: source.next(context, ref),
          icon: const Icon(Icons.skip_next_rounded),
        ),
        if (loop != null)
          IconButton(
            // The tooltip is also the screen reader label: it states the mode (F-706).
            tooltip: repeatModeLabel(l, repeat),
            onPressed: loop.cycle,
            icon: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  repeat == PlayRepeat.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: repeatOn ? cc.accent : cc.textMuted,
                ),
                const SizedBox(height: CcDims.gap2),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: repeatOn ? cc.accent : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Devices (or «Jam» while one is active) · sleep timer chip · queue.
class NpBottomRow extends ConsumerWidget {
  const NpBottomRow({super.key, required this.onQueue, this.source = const LocalNpSource()});

  final NpSource source;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final jam = ref.watch(jamProvider).active;
    final caps = source.caps;
    final karaoke = caps.contains(NpCap.karaokeMic);
    // With the mic there are four items, spread evenly; else (Jam too) equal side slots keep the chip centred.
    final spread = karaoke && ref.watch(karaokeButtonVisibleProvider);
    Widget side(AlignmentGeometry alignment, Widget child) => spread
        ? Flexible(child: child)
        : Expanded(child: Align(alignment: alignment, child: child));
    return Column(
      children: [
        if (caps.contains(NpCap.resumeHere)) const ResumeHereButton(),
        if (isDesktop && caps.contains(NpCap.volume)) const _VolumeRow(),
        Row(
          mainAxisAlignment: spread ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
          children: [
            side(
              AlignmentDirectional.centerStart,
              TextButton.icon(
                // Tight padding: «Dispositivi» fits next to the mic and sleep pair at 360 dp.
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
                ),
                onPressed: source.openDevices(context) ?? () => DevicesSheet.show(context),
                icon: Icon(
                  Icons.devices_rounded,
                  size: 20,
                  color: jam ? cc.accentText : cc.textMuted,
                ),
                label: Text(
                  source.devicesLabel(context, jam: jam),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: jam ? cc.accentText : cc.textMuted),
                ),
              ),
            ),
            if (karaoke) const KaraokeButton(),
            if (caps.contains(NpCap.sleepTimer)) const SleepChip(),
            side(
              AlignmentDirectional.centerEnd,
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8),
                ),
                onPressed: onQueue,
                icon: Icon(
                  CatalogAction.queuePanel.icon,
                  size: 20,
                  color: cc.textMuted,
                ),
                label: Text(
                  l.queue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: cc.textMuted),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Width of both side slots of the volume row (mute button, percentage).
const _volumeSlot = 48.0;

class _VolumeRow extends ConsumerWidget {
  const _VolumeRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(volumeProvider);
    final n = ref.read(volumeProvider.notifier);
    return Row(
      children: [
        // The desktop theme shrink-wraps the button: fix the slot width.
        SizedBox(
          width: _volumeSlot,
          child: IconButton(
            tooltip: context.l10n.mute,
            onPressed: n.toggleMute,
            icon: Icon(
              v == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            ),
          ),
        ),
        Expanded(
          child: Slider(value: v, onChanged: n.set),
        ),
        SizedBox(
          width: _volumeSlot,
          child: Text(
            '${(v * 100).round()}%',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.cc.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// The sleep timer chip; also in the desktop bar.
class SleepChip extends ConsumerStatefulWidget {
  const SleepChip({super.key});

  @override
  ConsumerState<SleepChip> createState() => SleepChipState();
}

class SleepChipState extends ConsumerState<SleepChip> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // The remaining minutes change slowly: refresh twice a minute.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && ref.read(sleepTimerProvider).endsAt != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    // In a Jam the timer is this phone's: gone when it is not one of the outputs.
    final jam = ref.watch(jamProvider.select((s) => s.active));
    if (jam && !ref.watch(jamOutputHereProvider)) return const SizedBox.shrink();
    final timer = ref.watch(sleepTimerProvider);
    final notifier = ref.read(sleepTimerProvider.notifier);
    String? label;
    if (timer.endsAt != null) {
      final left = timer.endsAt!.difference(DateTime.now());
      final min = (left.inSeconds / 60).ceil().clamp(1, 9999);
      label = '$min′';
    } else if (timer.atTrackEnd) {
      label = l.sleepChipEnd;
    }
    return Tooltip(
      message: l.sleepTimer,
      child: Semantics(
        button: true,
        label: l.sleepTimer,
        child: InkWell(
        key: const Key('np-sleep-chip'),
        borderRadius: BorderRadius.circular(CcDims.rPill),
        onTap: () async {
          final v = await showDurationChoiceSheet(
            context,
            title: l.sleepTimer,
            note: jam ? l.jamSleepNote : null,
            endLabel: l.sleepEndOfTrack,
            endSelected: timer.atTrackEnd,
            cancelLabel: timer.active ? l.sleepCancel : null,
          );
          if (v == null) return;
          switch (v) {
            case 0:
              notifier.cancel();
            case -1:
              notifier.startAtTrackEnd();
            default:
              notifier.startMinutes(v);
          }
        },
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: CcDims.gap12,
          vertical: CcDims.gap8,
        ),
        decoration: BoxDecoration(
          color: timer.active ? cc.accent.withValues(alpha: 0.16) : null,
          borderRadius: BorderRadius.circular(CcDims.rPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              timer.active ? Icons.bedtime_rounded : Icons.bedtime_outlined,
              size: 20,
              color: timer.active ? cc.accentSoft : cc.textMuted,
            ),
            if (label != null) ...[
              const SizedBox(width: CcDims.gap6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: cc.accentSoft),
              ),
            ],
          ],
        ),
      ),
      ),
      ),
    );
  }
}
