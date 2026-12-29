import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/duplicate_providers.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/error_state.dart';
import '../../../../core/text/format_utils.dart';
import '../../../widgets/show_msg.dart';
import '../../cleanup/delete_files_dialogs.dart';
import '../../cleanup/duplicate_group_card.dart';
import 'check_meta.dart';
import 'check_empty.dart';

/// The duplicate groups, each as the old Duplicati card: pick the copy to keep, «Unisci» or «Non sono duplicati».
class CheckDuplicates extends ConsumerWidget {
  const CheckDuplicates({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    const s = LibraryCheckSection.duplicates;
    final ops = ref.read(libraryCheckActionsProvider);
    final st = ref.watch(duplicateSearchProvider);
    // Exactly what the deletion would take: a button that deletes less than it says is worse than none.
    final files = ref.watch(deletableMergedProvider);
    // Merged copies still hidden whose files must stay.
    final hidden = st.merged.isEmpty
        ? const <int>{}
        : {for (final t in ref.watch(hiddenTracksProvider).value ?? const []) t.id};
    final none = (files.value?.isEmpty ?? false) && st.merged.any((m) => m.dropped.any((d) => hidden.contains(d.id)));
    if (st.phase == DuplicatePhase.failed) {
      return ErrorState(
        message: l.loadFailed,
        onRetry: ref.read(duplicateSearchProvider.notifier).start,
      );
    }
    if (st.phase != DuplicatePhase.done) {
      return Padding(
        padding: const EdgeInsets.all(CcDims.margin),
        child: LinearProgressIndicator(
          value: st.phase == DuplicatePhase.hashing && st.total > 0
              ? st.done / st.total
              : null,
        ),
      );
    }
    final groups = st.groups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (none)
          Padding(
            key: const ValueKey('delete-files-none'),
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
            child: Text(l.duplicatesDeleteNone, style: Theme.of(context).textTheme.bodyMedium),
          ),
        if (files.value case final files? when files.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('delete-files'),
              onPressed: () => confirmAndDeleteMerged(context, ref),
              child: Text(
                l.duplicatesDeleteFiles(
                  files.length,
                  formatBytes(
                    files.fold<int>(0, (n, e) => n + e.sizeBytes),
                    Localizations.localeOf(context).toString(),
                  ),
                ),
              ),
            ),
          ),
        if (groups.isEmpty)
          const CheckEmpty(section: s)
        else ...[
          CheckRule(text: s.rule(l)),
          for (final g in groups)
            DuplicateGroupCard(
              key: ValueKey(g.key),
              group: g,
              onMerge: (keepId) async {
                await ops.merge(g, keepId);
                ops.refresh();
                if (context.mounted) {
                  showMsg(context, l.lcheckMerged(g.members.length - 1));
                }
              },
              onNotDuplicates: () async {
                await ops.notDuplicates(g);
                ops.refresh();
              },
            ),
        ],
      ],
    );
  }
}
