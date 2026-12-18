import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/better_version_providers.dart';
import '../../../providers/library_check_providers.dart';
import '../../../services/library/app_trash.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/show_msg.dart';

/// The row «Cestino» (R-357): the count, and a list to restore a replaced file from.
class AppTrashTile extends ConsumerWidget {
  const AppTrashTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final n = ref.watch(appTrashEntriesProvider).value?.length ?? 0;
    return ListTile(
      leading: const Icon(Icons.delete_outline_rounded),
      title: Text(l.trashTitle),
      subtitle: Text(l.trashSubtitle(n)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showCcSheet<void>(context: context, isScrollControlled: true, barrierLabel: l.close, builder: (_) => const _TrashList()),
    );
  }
}

class _TrashList extends ConsumerStatefulWidget {
  const _TrashList();

  @override
  ConsumerState<_TrashList> createState() => _TrashListState();
}

class _TrashListState extends ConsumerState<_TrashList> {
  final _running = <String>{}; // entry folders being restored: one writer each

  Future<void> _restore(AppTrashEntry e) async {
    if (!_running.add(e.dir)) return;
    setState(() {});
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ops = ref.read(libraryCheckActionsProvider);
    final r = await ref.read(appTrashProvider).restore(e);
    ops.refresh(); // the row's values changed: counts, lists and this list follow
    if (mounted) setState(() => _running.remove(e.dir));
    showMsgOn(messenger, r.ok ? (r.trimDropped ? '${l.trashRestored} ${l.trimDroppedNotice}' : l.trashRestored) : l.trashRestoreFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final entries = ref.watch(appTrashEntriesProvider).value ?? const <AppTrashEntry>[];
    final now = DateTime.now();
    return SafeArea(
      child: entries.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(CcDims.margin),
              child: Text(l.trashEmpty, style: Theme.of(context).textTheme.bodyMedium),
            )
          : ListView(
              shrinkWrap: true,
              children: [
                for (final e in entries)
                  ListTile(
                    title: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      l.trashDaysLeft((kTrashDays - now.difference(e.deletedAt).inDays).clamp(0, kTrashDays)),
                      style: TextStyle(color: cc.textMuted),
                    ),
                    trailing: Semantics(
                      label: l.trashRestoreLabel(e.title),
                      button: true,
                      onTap: _running.contains(e.dir) ? null : () => _restore(e),
                      excludeSemantics: true,
                      child: TextButton.icon(
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: Text(l.trashRestore),
                        onPressed: _running.contains(e.dir) ? null : () => _restore(e),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
