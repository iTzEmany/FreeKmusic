import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/offline_ui_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';

/// «Offline» at the top of the activity sheet: files kept of those wanted, and the space used on the cap (R-336).
class OfflineSection extends ConsumerWidget {
  const OfflineSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final auto = ref.watch(settingsProvider.select((s) => s.offlineAuto));
    final cap = ref.watch(settingsProvider.select((s) => s.offlineCapMb));
    final stats = ref.watch(offlineStatsProvider).value ?? (count: 0, bytes: 0);
    if (!auto && stats.count == 0) return const SizedBox.shrink();
    final wanted = ref.watch(offlineWantedProvider);
    final total = (wanted ?? stats.count) < stats.count ? stats.count : (wanted ?? stats.count);
    final locale = l.localeName;
    final count = l.offlineProgress(stats.count, total);
    final space = l.streamCacheUsage(formatBytes(stats.bytes, locale), formatBytes(cap * 1024 * 1024, locale));
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
      child: Semantics(
        label: '${l.offlineSection}: $count, $space',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.offlineSection, style: Theme.of(context).textTheme.bodyLarge),
            for (final t in [count, space])
              Text(t, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted)),
            const SizedBox(height: CcDims.gap6),
            LinearProgressIndicator(value: total == 0 ? 0 : stats.count / total),
          ],
        ),
      ),
    );
  }
}
