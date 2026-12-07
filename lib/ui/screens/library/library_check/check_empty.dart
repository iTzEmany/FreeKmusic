import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import 'check_meta.dart';

/// The rule of a section, under its name.
class CheckRule extends StatelessWidget {
  const CheckRule({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap12),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted)),
  );
}

/// No problem here: one sentence, how many tracks were looked at, and «Ricontrolla».
class CheckEmpty extends ConsumerWidget {
  const CheckEmpty({super.key, required this.section});

  final LibraryCheckSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final total = ref.watch(libraryCheckSummaryProvider).value?.total;
    return Padding(
      key: ValueKey('check-empty-${section.name}'),
      padding: const EdgeInsets.all(CcDims.margin),
      child: Row(
        children: [
          Icon(Icons.check_rounded, color: cc.text),
          const SizedBox(width: CcDims.gap12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(section.empty(l), style: Theme.of(context).textTheme.titleSmall),
                if (total != null)
                  Text(l.lcheckCheckedOn(total), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted)),
              ],
            ),
          ),
          TextButton(
            key: const ValueKey('check-recheck'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: ref.read(libraryCheckActionsProvider).refresh,
            child: Text(l.lcheckRecheck),
          ),
        ],
      ),
    );
  }
}
