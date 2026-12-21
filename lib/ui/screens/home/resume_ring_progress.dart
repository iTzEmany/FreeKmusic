import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../providers/player_streams.dart' show durationProvider, positionProvider;
import '../../widgets/broken_ring_painter.dart';

/// The ring of a «Riprendi» tile. [base] is the fixed fill (0..1). With [live] (queue index, queue
/// length: the tile the queue plays) it follows the position of the playing track, in 1 % steps: at
/// most 100 rebuilds per track, no timer and no ticker (F-1571). No animation, so it moves the same
/// with reduced motion.
class ResumeRingProgress extends ConsumerWidget {
  const ResumeRingProgress({
    super.key,
    required this.base,
    required this.color,
    required this.track,
    required this.rotation,
    this.live,
  });

  final double base, rotation;
  final (int, int)? live;
  final Color color, track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var progress = base;
    final l = live;
    if (l != null) {
      final ms = ref.watch(durationProvider).value?.inMilliseconds ?? 0;
      final step = ref.watch(
        positionProvider.select((p) => ms <= 0 || !p.hasValue ? -1 : (p.value!.inMilliseconds * 100 / ms).clamp(0, 100).floor()),
      );
      if (step >= 0 && l.$2 > 0) progress = (l.$1 + 1 + step / 100) / l.$2; // starts at the base (index + 1) / length: no jump back
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: BrokenRingPainter(progress: progress.clamp(0.0, 1.0), color: color, track: track, rotation: rotation),
      ),
    );
  }
}
