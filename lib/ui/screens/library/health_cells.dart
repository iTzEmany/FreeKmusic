import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_health_ops.dart';
import '../../../providers/library_health_providers.dart';
import '../../theme/tokens.dart';
import 'health_common.dart';

/// The counts as big figures to tap, each one opening its list (R-347). Two columns on a phone, four on a wide
/// window. Duplicates come last with their own spinner; «Non più disponibili» waits for «Controlla».
class HealthCells extends ConsumerWidget {
  const HealthCells({super.key, required this.summary, required this.onOpen});

  final HealthSummary summary;
  final void Function(HealthCategory) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cols = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint ? 4 : 2;
    final dup = ref.watch(libraryHealthDuplicatesProvider);
    final cells = <Widget>[
      for (final c in summary.counts.keys)
        _Cell(category: c, count: summary.counts[c]!, onTap: summary.counts[c]! > 0 ? () => onOpen(c) : null),
      _Unavailable(onOpen: () => onOpen(HealthCategory.unavailable)),
      _Cell(
        category: HealthCategory.duplicates,
        count: dup.value?.length ?? 0,
        loading: dup.isLoading,
        unit: context.l10n.healthDupUnit,
        onTap: (dup.value?.length ?? 0) > 0 ? () => onOpen(HealthCategory.duplicates) : null,
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < cells.length; i += cols)
          Column(
            children: [
              Divider(height: 1, color: context.cc.surface3),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + cols; j++)
                      Expanded(child: j < cells.length ? cells[j] : const SizedBox.shrink()),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.category, required this.count, this.onTap, this.loading = false, this.unit});

  final HealthCategory category;
  final int count;
  final VoidCallback? onTap;
  final bool loading;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final l = context.l10n;
    final fig = loading
        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
        : Text(
            healthNum(context, count),
            key: ValueKey('health-count-${category.name}'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          );
    return _Frame(
      onTap: onTap,
      label: '${healthLabel(l, category)}: ${loading ? '' : healthNum(context, count)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 34, child: Align(alignment: Alignment.centerLeft, child: fig)),
          Text(healthLabel(l, category), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted)),
          if (unit != null) Text(unit!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted)),
        ],
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child, required this.label, this.onTap, this.merge = true});

  final Widget child;
  final String label;
  final VoidCallback? onTap;

  /// False when the cell holds a button of its own (it must stay reachable).
  final bool merge;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    onTap: onTap,
    excludeSemantics: merge,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 84),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap12), child: child),
      ),
    ),
  );
}

class _Unavailable extends ConsumerWidget {
  const _Unavailable({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final av = ref.watch(streamAvailabilityProvider);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    final check = TextButton(
      key: const ValueKey('health-check'),
      style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
      onPressed: ref.read(streamAvailabilityProvider.notifier).check,
      child: Text(l.healthCheck),
    );
    if (av.status == AvailabilityStatus.checking) {
      return _Frame(
        label: l.healthCatUnavailable,
        merge: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 34, child: Align(alignment: Alignment.centerLeft, child: Text(l.healthChecking(av.done, av.total), key: const ValueKey('health-checking'), style: Theme.of(context).textTheme.titleMedium))),
            LinearProgressIndicator(value: av.total == 0 ? null : av.done / av.total),
            const SizedBox(height: CcDims.gap4),
            Text(l.healthCatUnavailable, style: small),
            TextButton(
              key: const ValueKey('health-check-cancel'),
              onPressed: ref.read(streamAvailabilityProvider.notifier).cancel,
              child: Text(l.cancel),
            ),
          ],
        ),
      );
    }
    final done = av.status == AvailabilityStatus.done;
    final n = done ? ref.watch(healthListProvider(HealthCategory.unavailable)).value?.length ?? av.unavailable.length : 0;
    return _Frame(
      onTap: done && n > 0 ? onOpen : null,
      merge: false,
      label: l.healthCatUnavailable,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 34,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                done ? healthNum(context, n) : '—',
                key: const ValueKey('health-count-unavailable'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: done ? null : cc.textFaint),
              ),
            ),
          ),
          ExcludeSemantics(child: Text(l.healthCatUnavailable, style: small)), // the cell's label already says it
          if (!done) Text(l.healthNotChecked, style: small),
          if (done && av.stoppedByLimit) Text(l.healthCheckPartial, style: small),
          check,
        ],
      ),
    );
  }
}
