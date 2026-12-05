import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/async_body.dart';
import '../../../widgets/show_msg.dart';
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
    return AsyncBody<List<DuplicateGroup>>(
      value: ref.watch(libraryCheckDuplicatesProvider),
      onRetry: () => ref.invalidate(libraryCheckDuplicatesProvider),
      loading: const Padding(
        padding: EdgeInsets.all(CcDims.margin),
        child: LinearProgressIndicator(),
      ),
      data: (groups) => groups.isEmpty
          ? const CheckEmpty(section: s)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
            ),
    );
  }
}
