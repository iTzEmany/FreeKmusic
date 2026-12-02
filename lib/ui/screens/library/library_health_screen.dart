import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_health_ops.dart';
import '../../../providers/library_health_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import 'app_trash_tile.dart';
import 'health_category_screen.dart';
import 'health_cells.dart';
import 'health_common.dart';
import 'health_duplicates_screen.dart';
import 'health_header.dart';

/// «Controllo della libreria» (R-346..R-352): how much of the library is in order, the counts of what is not,
/// and a list per category with the actions in bulk.
class LibraryHealthScreen extends ConsumerWidget {
  const LibraryHealthScreen({super.key});

  /// Counts are computed when the page opens (off the UI thread), never from a stale answer.
  static Future<void> open(BuildContext context, WidgetRef ref) {
    ref.read(libraryHealthOpsProvider).refresh();
    return ShellNav.open<void>(context, const LibraryHealthScreen());
  }

  /// The Library ⋮ entry: its title with the total of problems when that is ready in 0.4 s, else the plain title.
  static Future<String> menuLabel(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final number = healthNum;
    try {
      final c = await ref.read(libraryHealthCountsProvider.future).timeout(const Duration(milliseconds: 400));
      if (!context.mounted) return l.healthTitle;
      return l.healthMenuEntry(number(context, c.total));
    } on Object catch (e) {
      AppLog.w('health: total not ready for the menu', e);
      return l.healthTitle;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    void openCategory(HealthCategory c) => ShellNav.open<void>(
      context,
      c == HealthCategory.duplicates ? const HealthDuplicatesScreen() : HealthCategoryScreen(category: c),
    );
    return Scaffold(
      appBar: CcAppBar(title: l.healthTitle),
      body: AsyncBody<HealthSummary>(
        value: ref.watch(healthSummaryProvider),
        onRetry: () => ref.invalidate(healthSummaryProvider),
        data: (s) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1136),
            child: ListView(
              padding: EdgeInsets.zero.withDock(context),
              children: [
                HealthHeader(summary: s, wide: wide),
                const SizedBox(height: CcDims.gap8),
                HealthCells(summary: s, onOpen: openCategory),
                const Divider(height: 1),
                const AppTrashTile(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
