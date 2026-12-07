import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import 'check_meta.dart';

/// «N di M in ordine»: the answer first, with a bar at the true ratio, then how many tracks have a problem.
class CheckHeader extends ConsumerWidget {
  const CheckHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final s = ref.watch(libraryCheckSummaryProvider).value;
    final small = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: cc.textMuted);
    if (s == null) return const SizedBox(height: 96);
    final inOrder = s.total - s.withProblem;
    final ratio = s.total == 0 ? 0.0 : inOrder / s.total;
    final inOrderText = checkNum(context, inOrder);
    return Semantics(
      container: true,
      label:
          '${l.lcheckBarLabel(checkNum(context, s.total), inOrderText)}. ${l.lcheckSummary(s.withProblem)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          CcDims.gap8,
          CcDims.margin,
          CcDims.gap16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.lcheckInOrder, style: small),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  inOrderText,
                  key: const ValueKey('check-in-order'),
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: CcDims.gap8),
                Text(l.lcheckOutOf(checkNum(context, s.total)), style: small),
              ],
            ),
            const SizedBox(height: CcDims.gap8),
            ClipRRect(
              borderRadius: BorderRadius.circular(CcDims.rPill),
              child: Stack(
                children: [
                  Container(height: 8, color: cc.surface3),
                  FractionallySizedBox(
                    widthFactor: ratio.clamp(0, 1),
                    child: Container(height: 8, color: cc.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: CcDims.gap8),
            Text(l.lcheckSummary(s.withProblem), style: small),
          ],
        ),
      ),
    );
  }
}

/// One line over the list: how many checks, one rule each.
class CheckSectionsLabel extends StatelessWidget {
  const CheckSectionsLabel({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
        child: Text(
          context.l10n.lcheckSectionsCount(count),
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
    ),
  );
}
