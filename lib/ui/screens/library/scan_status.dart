import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/folder_actions.dart';
import '../../theme/tokens.dart';

/// Scan failure banner, shared by the library pages; with [progress] also the running scan's card.
class ScanStatus extends ConsumerWidget {
  const ScanStatus({super.key, this.progress = false});

  final bool progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(scanStateProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scan.error != null && !scan.running)
          MaterialBanner(
            content: Text(context.l10n.scanFailed(scan.error!)),
            actions: [
              TextButton(
                onPressed: () => scanWithPermission(ref),
                child: Text(context.l10n.retry),
              ),
            ],
          ),
        if (progress && scan.running) _card(context, scan),
      ],
    );
  }

  Widget _card(BuildContext context, ScanState scan) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final at = scan.progress;
    final total = at?.total ?? 0;
    final path = at?.currentPath;
    return Semantics(
      container: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap12),
        decoration: BoxDecoration(color: context.cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Only the title is announced: the progress line changes at every batch of files.
            Semantics(container: true, liveRegion: true, child: Text(l.libraryScanTitle, style: theme.titleSmall)),
            if (total > 0)
              Text(
                l.libraryScanProgress(at!.done, total, path == null ? '' : p.basename(p.dirname(path))),
                style: theme.bodySmall?.copyWith(color: context.cc.textMuted),
              ),
            const SizedBox(height: CcDims.gap8),
            LinearProgressIndicator(value: total > 0 ? at!.done / total : null),
          ],
        ),
      ),
    );
  }
}
