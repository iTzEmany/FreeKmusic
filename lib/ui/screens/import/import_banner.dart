import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';
import 'import_plan_screen.dart';
import 'import_review_screen.dart';

/// Top of a playlist page while its CSV import is running or has rows that
/// need the user. Hidden once everything is resolved.
class ImportBanner extends ConsumerWidget {
  const ImportBanner({super.key, required this.playlistId});

  final int playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(playlistImportProgressProvider(playlistId));
    final running = ref.watch(importProgressProvider).any((i) => i.playlistId == playlistId);
    if (p == null ||
        (!running && p.review == 0 && p.missing == 0 && p.planned == 0)) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final cc = context.cc;
    final text = p.planned > 0 && p.paused
        ? l.csvImportBannerPlanned(p.planned)
        : p.paused
        ? l.csvImportBannerPaused(p.done, p.total, p.review, p.missing)
        : l.csvImportBanner(p.done, p.total, p.review, p.missing) +
              (p.eta == null ? '' : ', ${etaLabel(l, p.eta!)}');
    final svc = ref.read(playlistImportServiceProvider);
    return Container(
      margin: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap8),
      padding: const EdgeInsets.fromLTRB(CcDims.gap12, CcDims.gap8, CcDims.gap4, CcDims.gap8),
      decoration: BoxDecoration(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.rCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            liveRegion: p.paused,
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              children: [
                if (p.paused && p.planned == 0)
                  TextButton(onPressed: () => svc.resume(p.id), child: Text(l.csvImportResume)),
                // Two different pages, two different verbs (F-1937).
                if (p.planned > 0)
                  TextButton(
                    onPressed: () => ShellNav.open<void>(context, ImportPlanScreen(importId: p.id, reviewPage: (id) => ImportReviewScreen(importId: id))),
                    child: Text(l.csvImportReview),
                  ),
                if (p.review + p.missing > 0)
                  TextButton(
                    onPressed: () => ShellNav.open<void>(context, ImportReviewScreen(importId: p.id)),
                    child: Text(l.importFixSongs(p.review + p.missing)),
                  ),
              ],
            ),
          ),
          if (running && !p.paused)
            Padding(
              padding: const EdgeInsets.only(right: CcDims.gap8, bottom: CcDims.gap4),
              child: LinearProgressIndicator(value: p.fraction),
            ),
        ],
      ),
    );
  }
}
