import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../l10n/l10n_ext.dart';
import '../../widgets/cc_search_field.dart';

/// The search box above the index. Esc empties it; when empty, Esc goes on to the shell. The
/// text lives in [controller] only: never saved.
class SettingsSearchField extends StatelessWidget {
  const SettingsSearchField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      if (controller.text.isNotEmpty) const SingleActivator(LogicalKeyboardKey.escape): controller.clear,
    },
    // The wide layout has no Material of its own.
    child: Material(
      type: MaterialType.transparency,
      child: CcSearchField(controller: controller, hint: context.l10n.settingsSearchHint),
    ),
  );
}
