import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';

/// «Da guardare» with its count, or a day with «N voci». Pinned while its rows scroll.
class LogSectionHeader extends ConsumerWidget {
  const LogSectionHeader(this.label, this.count, {super.key});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final cc = context.cc;
    // With a page backdrop the header is see-through (blurring what scrolls under it), not a solid box.
    // The blur follows the setting `blurredChrome` like BlurredChrome (off: solid).
    final backdrop = Theme.of(context).scaffoldBackgroundColor.a == 0 &&
        ref.watch(settingsProvider.select((s) => s.blurredChrome));
    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(CcDims.sectionHeaderHeight)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap6),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(label, style: theme.titleSmall),
              ),
            ),
            Text(context.l10n.logDayCount(count), style: theme.bodySmall?.copyWith(color: cc.textMuted)),
          ],
        ),
      ),
    );
    // As the day header of Cronologia: the page's own colour, see-through over a theme backdrop.
    if (!backdrop) return ColoredBox(color: Theme.of(context).scaffoldBackgroundColor, child: body);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: body,
      ),
    );
  }
}
