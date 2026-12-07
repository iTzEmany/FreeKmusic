import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/db/app_database.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import 'check_empty.dart';

/// «Non più disponibili online» checks the network on demand: not checked (with «Controlla ora»), checking
/// (progress and «Annulla»), or done (the rows, built by [rows]).
class CheckUnavailable extends ConsumerWidget {
  const CheckUnavailable({super.key, required this.rows});

  final Widget Function(BuildContext context, List<Track> rows) rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final av = ref.watch(streamAvailabilityProvider);
    final small = Theme.of(context).textTheme.bodyMedium?.copyWith(color: cc.textMuted);
    final notifier = ref.read(streamAvailabilityProvider.notifier);
    const s = LibraryCheckSection.unavailable;
    if (av.status == AvailabilityStatus.checking) {
      return Padding(
        padding: const EdgeInsets.all(CcDims.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.lcheckChecking(av.done, av.total), key: const ValueKey('check-checking'), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: CcDims.gap8),
            LinearProgressIndicator(value: av.total == 0 ? null : av.done / av.total),
            TextButton(
              key: const ValueKey('check-cancel'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: notifier.cancel,
              child: Text(l.cancel),
            ),
          ],
        ),
      );
    }
    if (av.status == AvailabilityStatus.notChecked) {
      return Padding(
        padding: const EdgeInsets.all(CcDims.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${l.lcheckNotChecked} ', style: Theme.of(context).textTheme.titleSmall),
                  TextSpan(text: l.lcheckNotCheckedBody),
                ],
              ),
              style: small,
            ),
            const SizedBox(height: CcDims.gap12),
            FilledButton.icon(
              key: const ValueKey('check-check-now'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.search_rounded),
              label: Text(l.lcheckCheckNow),
              onPressed: notifier.check,
            ),
          ],
        ),
      );
    }
    final list = ref.watch(libraryCheckRowsProvider(s)).value ?? const <Track>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (list.isEmpty) const CheckEmpty(section: s) else rows(context, list),
        if (av.stoppedByLimit) CheckRule(text: l.lcheckPartial),
      ],
    );
  }
}
