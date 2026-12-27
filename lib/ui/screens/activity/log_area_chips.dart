import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/segmented_blocks.dart';

String logAreaName(AppLocalizations l, LogArea a) => switch (a) {
  LogArea.all => l.logAreaAll,
  LogArea.songs => l.logAreaSongs,
  LogArea.online => l.logAreaOnline,
  LogArea.system => l.logAreaSystem,
};

class LogAreaChips extends StatelessWidget {
  const LogAreaChips({super.key, required this.selected, required this.onSelected});

  final LogArea selected;
  final ValueChanged<LogArea> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
    child: SegmentedBlocks<LogArea>(
      compact: true,
      wrap: true,
      items: [for (final a in LogArea.values) BlockItem(value: a, label: logAreaName(context.l10n, a))],
      selected: selected,
      onChanged: onSelected,
    ),
  );
}
