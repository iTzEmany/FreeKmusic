import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/repositories/import_repository.dart' show ImportStatus, PlaylistImportX;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/show_msg.dart';

/// «Ferma tutto» and «Annulla tutto», in the Activity sheet while imports are unfinished.
class ImportsBulkRow extends ConsumerWidget {
  const ImportsBulkRow({super.key});

  Future<void> _guarded(BuildContext context, Future<void> Function() act) async {
    final l = context.l10n;
    try {
      await act();
    } on Object catch (e, st) {
      AppLog.e('import bulk action failed', e, st);
      if (context.mounted) showMsg(context, l.logImportsActionFailed);
    }
  }

  Future<void> _cancelAll(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final cancel = ref.read(playlistImportServiceProvider).cancelAll;
    final ok = await showConfirm(
      context,
      title: l.logCancelAllTitle,
      body: l.logCancelAllBody,
      confirmLabel: l.logCancelAllConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await _guarded(context, cancel);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unfinished = ref.watch(unfinishedImportsProvider).value ?? const [];
    if (unfinished.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final style = TextButton.styleFrom(minimumSize: const Size(48, 48));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
      child: Wrap(
        spacing: CcDims.gap8,
        children: [
          if (unfinished.any((i) => i.state == ImportStatus.running))
            TextButton.icon(
              key: const ValueKey('pause-all'),
              style: style,
              icon: const Icon(Icons.pause_rounded),
              label: Text(l.logPauseAll),
              onPressed: () => _guarded(context, ref.read(playlistImportServiceProvider).pauseAll),
            ),
          TextButton.icon(
            key: const ValueKey('cancel-all'),
            style: style,
            icon: const Icon(Icons.close_rounded),
            label: Text(l.logCancelAll),
            onPressed: () => _cancelAll(context, ref),
          ),
        ],
      ),
    );
  }
}
