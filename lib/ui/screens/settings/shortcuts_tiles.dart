import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_keys.dart' show ShortcutGroup, shortcutGroupText;
import '../../shell/shortcuts_overlay.dart' show shortcutRows;
import 'settings_group.dart';

/// The keyboard shortcuts, one group each (read only).
class ShortcutsTiles extends StatelessWidget {
  const ShortcutsTiles({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final g in ShortcutGroup.values)
        SettingsGroup(
          title: shortcutGroupText(context.l10n, g),
          children: shortcutRows(context, g),
        ),
    ],
  );
}
