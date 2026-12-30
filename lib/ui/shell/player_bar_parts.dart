import 'package:flutter/gestures.dart' show GestureBinding, PointerScrollEvent;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/text/format_utils.dart';
import '../../data/db/app_database.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/player_providers.dart';
import '../../providers/player_streams.dart' show durationProvider;
import '../theme/tokens.dart';
import '../widgets/quality_tag.dart';
import '../widgets/seek_bar.dart';
import '../widgets/smooth_position.dart';
import '../widgets/speed_button.dart';

/// A fixed place for a chip of the desktop bar (quality, speed), filled or not.
Widget barSlot(Widget? child) => SizedBox(
  width: 56,
  child: Center(child: child == null ? null : FittedBox(child: child)),
);

/// The seek line of the desktop bar.
class BarSeek extends ConsumerStatefulWidget {
  const BarSeek({super.key, required this.track, this.slim = false, this.bare = false});

  final Track? track;

  /// Only the line and its times: no quality and speed beside them.
  final bool slim;

  /// Only a thin line, without times: the top edge of the narrow computer's dock.
  final bool bare;

  @override
  ConsumerState<BarSeek> createState() => _BarSeekState();
}

class _BarSeekState extends ConsumerState<BarSeek> {
  final _smooth = SmoothPosition();

  @override
  void initState() {
    super.initState();
    _smooth.followPlayer(ref);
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
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: cc.textMuted);
    final dur = ref.watch(durationProvider).value ?? Duration.zero;

    final theme = SliderTheme.of(context).copyWith(
      // The 5 s keyboard steps would show as a row of dots on a long line.
      tickMarkShape: SliderTickMarkShape.noTickMark,
    );
    final line = SliderTheme(
      data: !widget.bare
          ? theme
          : theme.copyWith(
              activeTrackColor: cc.accent,
              trackHeight: CcDims.gap2,
              padding: EdgeInsets.zero,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: CcDims.gap4),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: CcDims.gap10),
            ),
      child: SeekBar(
        position: _smooth,
        duration: dur,
        onSeek: (d) => ref.read(playerControllerProvider).seek(d),
      ),
    );
    if (widget.bare) return line;
    // Equal side slots keep the slider centred.
    return Row(
      children: [
        if (!widget.slim) barSlot(widget.track == null ? null : QualityTag(widget.track!)),
        SizedBox(
          width: 44,
          child: Align(
            alignment: Alignment.centerRight,
            child: SeekTime(position: _smooth, duration: dur, style: style),
          ),
        ),
        Expanded(
          child: SizedBox(height: 20, child: line),
        ),
        SizedBox(
          width: 44,
          child: Text(formatDuration(dur.inMilliseconds), style: style),
        ),
        if (!widget.slim) barSlot(const SpeedButton()),
      ],
    );
  }
}

/// Mute and the volume slider; without room for the slider, a button that opens
/// it. The wheel changes the volume over either.
class VolumeControl extends ConsumerWidget {
  const VolumeControl({super.key});

  static const _step = 0.05;

  /// Scroll distance worth a whole step: just under a mouse notch (53 px on Linux, 100 on Windows).
  static const _notch = 50.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final vol = ref.watch(volumeProvider);
    final ctl = ref.read(volumeProvider.notifier);
    final icon = Icon(
      vol == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
      color: context.cc.textMuted,
    );
    final mute = IconButton(tooltip: l.mute, icon: icon, onPressed: ctl.toggleMute);
    final slider = Expanded(child: Slider(value: vol, onChanged: ctl.set));
    Widget wheel(Widget child) => Listener(
      onPointerSignal: (e) {
        if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
        GestureBinding.instance.pointerSignalResolver.register(
          e,
          (_) => ctl.set((ref.read(volumeProvider) - (e.scrollDelta.dy / _notch).clamp(-1.0, 1.0) * _step).clamp(0.0, 1.0)),
        );
      },
      child: child,
    );
    return wheel(
      LayoutBuilder(
        builder: (_, box) => box.maxWidth >= 104
            ? Row(children: [mute, slider])
            : MenuAnchor(
                menuChildren: [
                  // The menu is an overlay: the wheel over it needs its own listener.
                  wheel(SizedBox(width: 220, child: Row(children: [mute, slider]))),
                ],
                builder: (_, menu, _) => IconButton(
                  tooltip: l.settingsSecVolume,
                  icon: icon,
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
      ),
    );
  }
}
