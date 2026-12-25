import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../providers/player_streams.dart' show isPlayingProvider, playbackSpeedProvider, positionProvider;
import '../../../providers/settings_providers.dart';
import '../../../providers/spectrum_providers.dart';
import '../../../services/audio/track_clip.dart';
import '../../../services/spectrum/spectrum_codec.dart';
import '../../theme/tokens.dart';
import '../../widgets/spectrum_bars_painter.dart';

const _halo = 44.0;
const _shortHalo = 30.0; // 360 x 640
const _shortScreen = 700.0;
const _low = 0.04;
// About 30 frames a second: 1/30 s less the slack that lands the request before the right vsync (60, 90, 120 Hz).
const _wait = Duration(microseconds: 1000000 ~/ 30 - 9000);

/// The player cover with its «Corona» bars behind it. [builder] gets the side of
/// the cover: with «Barre» on it leaves room for the rays, whether this track
/// has them or not, so nothing moves when the analysis arrives.
class SpectrumBars extends ConsumerStatefulWidget {
  const SpectrumBars({
    super.key,
    required this.track,
    required this.square,
    required this.box,
    required this.cap,
    required this.builder,
    this.position,
    this.playing = false,
    this.speed = 1,
    this.startMs = 0,
  });

  /// Null: nothing to analyze here; the room for the rays stays.
  final Track? track;

  /// Another source's clock (the Jam), with [playing], [speed] and [startMs]
  /// (where its played part starts in the file). Null: the local player's.
  final ValueListenable<Duration>? position;
  final bool playing;
  final double speed;
  final int startMs;

  final bool square;
  /// The room of the cover zone, inside the player's side margins.
  final Size box;
  final double cap;
  final Widget Function(double side) builder;

  @override
  ConsumerState<SpectrumBars> createState() => _SpectrumBarsState();
}

class _SpectrumBarsState extends ConsumerState<SpectrumBars> {
  // Not a Ticker: it asks a frame at every vsync. One chain: a timer, then one frame.
  Timer? _timer;
  int? _frameId;
  late final AppLifecycleListener _life;
  final _repaint = ValueNotifier(0);

  SpectrumData? _data;
  Float32List _values = Float32List(0);
  bool _still = false;
  bool _foreground = true;
  bool _covered = false;
  bool _visible = true;
  bool _playing = false;
  double _speed = 1;

  // Position = the last one told by the player, carried on by the frame timestamps.
  Duration _told = Duration.zero, _base = Duration.zero, _baseAt = Duration.zero;
  Duration? _last; // null: first frame of a run
  bool _rebase = true;

  /// Position in the frames of the analysis (fraction = between two frames).
  @visibleForTesting
  double frame = 0;

  @override
  void initState() {
    super.initState();
    _foreground = spectrumForeground(WidgetsBinding.instance.lifecycleState);
    _life = AppLifecycleListener(onStateChange: (s) {
      _foreground = spectrumForeground(s);
      _sync();
    });
    if (widget.position case final source?) {
      _playing = widget.playing;
      _speed = widget.speed;
      _told = source.value;
      source.addListener(_onTold);
    } else {
      _followPlayer();
    }
  }

  void _followPlayer() {
    _playing = ref.read(isPlayingProvider).value ?? false;
    _speed = ref.read(playbackSpeedProvider).value ?? 1;
    _told = ref.read(positionProvider).value ?? Duration.zero;
    ref.listenManual(positionProvider, (_, p) {
      _told = p.value ?? Duration.zero;
      _rebase = true;
    });
    ref.listenManual(playbackSpeedProvider, (_, s) {
      _speed = s.value ?? 1;
      _rebase = true;
    });
    ref.listenManual(isPlayingProvider, (_, p) {
      _playing = p.value ?? false;
      _rebase = true;
      _sync();
    });
  }

  void _onTold() {
    _told = widget.position!.value;
    _rebase = true;
  }

  @override
  void didUpdateWidget(SpectrumBars old) {
    super.didUpdateWidget(old);
    if (widget.position == null || (old.playing == widget.playing && old.speed == widget.speed)) return;
    _playing = widget.playing;
    _speed = widget.speed;
    _rebase = true; // build runs `_sync`
  }

  @override
  void dispose() {
    widget.position?.removeListener(_onTold);
    _life.dispose();
    _stop();
    _repaint.dispose();
    super.dispose();
  }

  /// Runs while there is something that moves.
  void _sync() {
    final run = _data != null && !_still && _foreground && !_covered && _visible && (_playing || _values.any((v) => v > _low));
    final running = _timer != null || _frameId != null;
    if (run && !running) {
      _rebase = true;
      _last = null;
      _request();
    } else if (!run && running) {
      _stop();
    }
  }

  void _request() => _frameId = SchedulerBinding.instance.scheduleFrameCallback(_tick);

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (_frameId case final id?) SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _frameId = null;
  }

  void _tick(Duration now) {
    _frameId = null;
    if (_rebase) {
      _rebase = false;
      _base = _told;
      _baseAt = now;
    }
    final dt = math.min(0.1, (now - (_last ?? now)).inMicroseconds / 1e6);
    _last = now;
    final data = _data!;
    final pos = _playing ? _base + (now - _baseAt) * _speed : _base;
    // shortcut: the clip comes from the row; a queue entry played whole this once reads it shifted.
    final startMs = widget.position != null ? widget.startMs : clipOf(widget.track!)?.startMs ?? 0;
    frame = (startMs + pos.inMicroseconds / 1000) * data.fps / 1000;
    // Past the end of the data (shorter than the track): the last frame holds.
    final i = frame.floor().clamp(0, data.frameCount - 1);
    final next = math.min(i + 1, data.frameCount - 1);
    final t = frame - frame.floor();
    final k = t * t * (3 - 2 * t);
    var moving = false;
    for (var b = 0; b < _values.length; b++) {
      final target = _playing
          ? (data.frames[i * data.bands + b] * (1 - k) + data.frames[next * data.bands + b] * k) / 255
          : _low;
      // Up fast, down slower; slower still into the pause.
      final rate = target > _values[b] ? 28 : (_playing ? 9 : 5);
      _values[b] += (target - _values[b]) * (1 - math.exp(-dt * rate));
      if ((_values[b] - target).abs() > 0.005) moving = true;
    }
    if (!_playing && !moving) {
      _values.fillRange(0, _values.length, _low);
    } else {
      _timer = Timer(_wait, () {
        _timer = null;
        _request();
      });
    }
    _repaint.value++;
  }

  /// New analysis, or «Riduci animazioni» changed.
  void _take(SpectrumData? data, bool still) {
    if (identical(data, _data) && still == _still) return;
    final fresh = !identical(data, _data);
    _data = data;
    _still = still;
    if (data != null) {
      if (_values.length != data.bands) _values = Float32List(data.bands)..fillRange(0, data.bands, _low);
      // Paused: the heights of the analysis before (another track) are not this one's.
      if (fresh && !_playing) _values.fillRange(0, _values.length, _low);
      if (still) {
        for (var b = 0; b < _values.length; b++) {
          _values[b] = 0.2 + 0.25 * math.sin(b * 0.7).abs();
        }
      }
      // Same list instance for the painter: it is told here, the frames may be off.
      _repaint.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = ref.watch(settingsProvider.select((s) => s.playerBars));
    final id = widget.track?.id;
    final data = id == null ? null : ref.watch(spectrumProvider(id));
    _take(data, MediaQuery.disableAnimationsOf(context));
    // A sheet or a dialog on top leaves `TickerMode` on: the route says it (and rebuilds us).
    _covered = !(ModalRoute.isCurrentOf(context) ?? true);
    // `TickerMode` off (a Ticker would mute itself).
    _visible = TickerMode.valuesOf(context).enabled;
    _sync();
    final halo = !widget.square && MediaQuery.sizeOf(context).height < _shortScreen ? _shortHalo : _halo;
    // The rays may use the side margins of the player.
    final room = on
        ? math.min(widget.box.width + 2 * CcDims.margin, widget.box.height) - 2 * halo
        : widget.box.shortestSide;
    final side = room.clamp(80.0, math.max(80.0, widget.cap)).toDouble();
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -halo,
            top: -halo,
            right: -halo,
            bottom: -halo,
            child: data == null
                ? const SizedBox.shrink()
                : IgnorePointer(
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: SpectrumBarsPainter(
                            values: _values,
                            halo: halo,
                            square: widget.square,
                            color: context.cc.accent,
                            repaint: _repaint,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          widget.builder(side),
        ],
      ),
    );
  }
}
