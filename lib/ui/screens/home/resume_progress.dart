import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../providers/player_streams.dart' show durationProvider, positionProvider;
import '../../theme/tokens.dart';

/// [base] is the fixed fill (0..1). With [live] (queue index, queue length: the item the queue
/// plays) it follows the position of the playing track, in 1 % steps: at most 100 rebuilds per
/// track, no timer (F-1571). Only the widgets below watch it, never the carousel (phase 247).
double _progress(WidgetRef ref, double base, (int, int)? live) {
  if (live == null) return base.clamp(0.0, 1.0);
  final ms = ref.watch(durationProvider).value?.inMilliseconds ?? 0;
  final step = ref.watch(
    positionProvider.select(
      (p) => ms <= 0 || !p.hasValue
          ? -1
          : (p.value!.inMilliseconds * 100 / ms).clamp(0, 100).floor(),
    ),
  );
  // Starts at the base (index + 1) / length: no jump back.
  if (step < 0 || live.$2 <= 0) return base.clamp(0.0, 1.0);
  return ((live.$1 + 1 + step / 100) / live.$2).clamp(0.0, 1.0);
}

/// The thin bar under an item.
class ResumeProgressBar extends ConsumerWidget {
  const ResumeProgressBar({super.key, required this.base, this.live});

  final double base;
  final (int, int)? live;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RepaintBoundary(
    child: LinearProgressIndicator(
      value: _progress(ref, base, live),
      minHeight: CcDims.gap4,
      borderRadius: BorderRadius.circular(CcDims.gap2),
      color: context.cc.accent,
      backgroundColor: context.cc.surface3,
    ),
  );
}

/// The same figure for the screen reader; null when there is none.
class ResumeProgressSemantics extends ConsumerWidget {
  const ResumeProgressSemantics({super.key, required this.base, required this.builder, this.live});

  final double base;
  final (int, int)? live;
  final Widget Function(String? value) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final percent = (_progress(ref, base, live) * 100).round();
    return builder(percent > 0 ? '$percent%' : null);
  }
}
