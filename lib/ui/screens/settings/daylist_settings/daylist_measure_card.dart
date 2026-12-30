import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/traits_providers.dart';
import '../../../theme/tokens.dart';

/// «Misura di ritmo e intensità» (R-427): count, progress, «Misura ora»/«Pausa» and what cannot be measured.
/// The panel around it has the title.
class DaylistMeasureCard extends ConsumerWidget {
  const DaylistMeasureCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: context.cc.textMuted);
    final runner = ref.watch(traitsRunnerProvider);
    final p = ref.watch(measureProgressProvider).value;
    if (p == null) return const SizedBox.shrink();
    final left = p.total - p.done;
    final away = left > 0 && !runner.manual && ref.watch(unreachableSongsProvider) >= left;
    final active = left > 0 && !runner.paused && !runner.waiting && (runner.running || runner.manual);
    final status = p.total == 0
        ? l.measureEmpty
        : left <= 0
        ? l.measureDone
        : away
        ? l.measureUnreachable(left)
        : active
        ? l.measureRunning
        : runner.paused
        ? l.measurePaused
        : runner.waiting
        ? (isDesktop ? l.measureIdleWaitDesktop : l.measureIdleWait)
        : l.measureWaiting;
    final impossible = p.unsupported + p.unreadable;
    const style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48)),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    Widget reason(String label, int n) => MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CcDims.gap12,
        children: [
          Expanded(child: Text(label, style: muted)),
          Text('$n', style: muted),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CcDims.gap8,
        children: [
          if (p.total > 0) ...[
            Text(l.measureCount(p.done, p.total), style: text.headlineSmall),
            LinearProgressIndicator(
              value: p.done / p.total,
              minHeight: CcDims.gap8,
              semanticsLabel: l.measureProgressLabel,
            ),
          ],
          Semantics(liveRegion: true, child: Text(status, style: muted)),
          if (left > 0 && !away)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: active
                  ? OutlinedButton(
                      style: style,
                      onPressed: () => ref.read(traitsRunnerProvider.notifier).pause(),
                      child: Text(l.pause),
                    )
                  : FilledButton(
                      style: style,
                      onPressed: () => ref.read(traitsRunnerProvider.notifier).measureNow(),
                      child: Text(l.measureNow),
                    ),
            ),
          if (impossible > 0) ...[
            Text(l.measureImpossible(impossible), style: text.titleSmall),
            if (p.unsupported > 0) reason(l.measureBadFormat, p.unsupported),
            if (p.unreadable > 0) reason(l.measureBadFile, p.unreadable),
          ],
        ],
      ),
    );
  }
}
