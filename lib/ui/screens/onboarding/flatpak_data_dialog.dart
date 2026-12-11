import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/platform/flatpak_data_notice.dart';
import '../../theme/tokens.dart';

Future<void> showFlatpakDataDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (ctx) {
    final l = ctx.l10n;
    return AlertDialog(
      title: Text(l.flatpakDataTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.flatpakDataBody(flatpakOldDir, flatpakNewDir)),
            const SizedBox(height: CcDims.gap12),
            SelectableText(flatpakCopyCommand),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(ctx);
            await Clipboard.setData(const ClipboardData(text: flatpakCopyCommand));
            messenger.showSnackBar(SnackBar(content: Text(l.copied)));
          },
          child: Text(l.flatpakDataCopy),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
      ],
    );
  },
);
