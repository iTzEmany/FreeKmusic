import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';

/// The «now playing» mark over a 48 dp cover (mockup `.eq`): a 67% black layer with three white bars that rise and
/// fall (0.9 s, alternating, 0.3 s apart). Still while [playing] is false and under «Riduci animazioni». The ticker
/// stops by itself when the route is not visible; only this layer repaints.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({super.key, required this.playing});

  final bool playing;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars> with SingleTickerProviderStateMixin {
  // One full cycle = rise and fall: 2 x 0.9 s.
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  bool _run = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(EqualizerBars old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    _run = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (_run) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: const Size.square(48), painter: _BarsPainter(_c, _run)),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.t, this.moving) : super(repaint: t);

  final Animation<double> t;
  final bool moving;

  static const _min = 8.0, _max = 22.0, _w = 4.0, _gap = 3.0, _pad = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(CcDims.rChip)),
      Paint()..color = const Color(0xAA000000),
    );
    final left = (size.width - (3 * _w + 2 * _gap)) / 2;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    for (var k = 0; k < 3; k++) {
      var h = _min;
      if (moving) {
        final p = (t.value + k * 0.3 / 1.8) % 1;
        h += (_max - _min) * Curves.easeInOut.transform(p < 0.5 ? p * 2 : 2 - p * 2);
      }
      final x = left + k * (_w + _gap), bottom = size.height - _pad;
      canvas.drawRRect(RRect.fromLTRBR(x, bottom - h, x + _w, bottom, const Radius.circular(CcDims.rBar)), white);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.moving != moving || old.t != t;
}
