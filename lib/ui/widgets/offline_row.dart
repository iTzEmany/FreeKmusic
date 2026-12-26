import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/connectivity_providers.dart';
import '../theme/tokens.dart';

/// «Sei offline» on top of a page that lists things from the network; nothing
/// while online. What was already read stays below.
class OfflineRow extends ConsumerWidget {
  const OfflineRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(offlineProvider).value != true) return const SizedBox.shrink();
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: CcDims.gap16, color: cc.textMuted),
          const SizedBox(width: CcDims.gap8),
          Expanded(
            child: Text(
              context.l10n.sharedOfflineTitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cc.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
