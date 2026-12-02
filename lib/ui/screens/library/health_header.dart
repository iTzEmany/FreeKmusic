import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_health_ops.dart';
import '../../theme/tokens.dart';
import 'health_common.dart';

/// «N di M in ordine»: the answer first, with a bar at the true ratio (R-346).
class HealthHeader extends StatelessWidget {
  const HealthHeader({super.key, required this.summary, this.wide = false});

  final HealthSummary summary;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final ratio = summary.library == 0 ? 0.0 : summary.inOrder / summary.library;
    final percent = NumberFormat.decimalPercentPattern(locale: Localizations.localeOf(context).toString(), decimalDigits: 1).format(ratio);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    final big = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          healthNum(context, summary.inOrder),
          key: const ValueKey('health-in-order'),
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: CcDims.gap8),
        Text(l.healthOutOf(healthNum(context, summary.library)), style: small),
      ],
    );
    final bar = Semantics(
      label: '${l.healthInOrder} $percent',
      child: ClipRRect(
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
    );
    final text = Text(l.healthSummary(summary.withProblem, percent), style: small);
    return Semantics(
      container: true,
      label:
          '${l.healthHeaderSentence(healthNum(context, summary.inOrder), healthNum(context, summary.library))}. ${l.healthSummary(summary.withProblem, percent)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.healthInOrder, style: small),
                        big,
                      ],
                    ),
                  ),
                  const SizedBox(width: CcDims.gap32),
                  SizedBox(
                    width: 560,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar,
                        const SizedBox(height: CcDims.gap8),
                        text,
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.healthInOrder, style: small),
                  big,
                  const SizedBox(height: CcDims.gap8),
                  bar,
                  const SizedBox(height: CcDims.gap8),
                  text,
                ],
              ),
      ),
    );
  }
}
