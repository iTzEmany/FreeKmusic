import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../settings/log_export_tile.dart' show exportDiagnostics;
import 'log_area_chips.dart';

/// What stands in place of the lines: first load, failed read, nothing at all.
/// Null when there are lines to show.
Widget? logWholeState(BuildContext context, WidgetRef ref, ActivityLogState log) {
  final l = context.l10n;
  if (!log.loaded) return const RowsLoading();
  if (log.entries.isNotEmpty) return null;
  if (log.error != null) {
    return ErrorState(
      message: l.logReadFailed,
      help: l.logReadFailedHelp,
      onRetry: ref.read(activityLogProvider.notifier).reload,
      secondaryLabel: kDebugMode ? null : l.exportLog,
      onSecondary: () => exportDiagnostics(context, ref),
    );
  }
  return EmptyState(icon: Icons.receipt_long_rounded, message: l.activityLogEmpty, help: l.logEmptyHelp);
}

/// The chosen area has no line in the last 30 days.
class LogAreaEmpty extends StatelessWidget {
  const LogAreaEmpty(this.area, {super.key, required this.onShowAll});

  final LogArea area;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return EmptyState(
      icon: Icons.filter_list_off_rounded,
      message: l.logAreaEmpty(logAreaName(l, area)),
      help: l.logAreaEmptyHelp,
      secondaryLabel: l.logShowAll,
      onSecondary: onShowAll,
    );
  }
}

/// Below the lines: the next page on its way, or its failure with «Riprova».
class LogPageFooter extends ConsumerWidget {
  const LogPageFooter({super.key, required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(CcDims.margin),
      child: Wrap(
        spacing: CcDims.gap12,
        runSpacing: CcDims.gap8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: failed
            ? [
                Text(l.logReadFailed),
                OutlinedButton(onPressed: ref.read(activityLogProvider.notifier).reload, child: Text(l.retry)),
              ]
            : [
                const SizedBox.square(dimension: CcDims.gap20, child: CircularProgressIndicator(strokeWidth: 2)),
                Text(l.logLoadingMore),
              ],
      ),
    );
  }
}
