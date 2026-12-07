import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/track_ops.dart';
import '../../widgets/cc_sheet.dart';
import 'track_picker_screen.dart';

/// «Tutta la libreria / Scegli brani»: sharing everything is a deliberate choice, never a default (F-1412, D-909).
/// Null when the user backs out or picks nothing.
Future<List<int>?> askTracksToShare(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final nav = Navigator.of(context, rootNavigator: true);
  final ops = ref.read(trackOpsProvider);
  final all = await showCcActionSheet<bool>(
    context: context,
    groups: [
      [
        CcAction(
          icon: Icons.library_music_rounded,
          label: l.shareAll,
          value: true,
        ),
        CcAction(
          icon: Icons.checklist_rounded,
          label: l.sharePick,
          value: false,
        ),
      ],
    ],
  );
  if (all == null || !context.mounted) return null;
  if (all) return [for (final t in await ops.all()) t.id];
  final picked = await nav.push<Set<int>>(
    MaterialPageRoute(builder: (_) => const TrackPickerScreen(initial: {})),
  );
  if (picked == null || picked.isEmpty) return null;
  return picked.toList();
}
