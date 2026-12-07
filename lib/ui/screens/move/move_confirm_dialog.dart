import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';

/// The old device's question «Mandare tutto a NAME?». Only an explicit «Manda» says yes; anything else denies (R-369).
Future<bool> showMoveConfirmDialog(BuildContext context, String name) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(l.moveConfirmTitle(name)),
      content: Text(l.moveConfirmBody),
      actions: [
        TextButton(autofocus: true, onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(l.moveConfirmSend)),
      ],
    ),
  );
  return ok ?? false;
}
