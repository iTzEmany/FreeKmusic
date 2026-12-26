import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';

/// The one-of-many choices of the settings, as a sheet from the bottom; null when dismissed.
/// Tapping the ticked one returns it too.
Future<T?> showSettingsChoice<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<({T value, String label, String? hint})> options,
  String? footer,
}) => showCcSheet<T>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) => SafeArea(
    child: SingleChildScrollView(
      child: RadioGroup<T>(
        groupValue: current,
        onChanged: (v) => Navigator.pop(sheet, v ?? current),
        // A radio group picks on the arrows, and a pick closes the sheet: here they only move.
        child: Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(TraversalDirection.up),
            SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(TraversalDirection.down),
            SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.up),
            SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.down),
          },
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap4, CcDims.gap16, CcDims.gap6),
              child: Semantics(header: true, child: Text(title, style: Theme.of(sheet).textTheme.titleMedium)),
            ),
            for (final o in options)
              RadioListTile<T>(
                value: o.value,
                toggleable: true,
                title: Text(o.label),
                subtitle: o.hint == null ? null : Text(o.hint!),
              ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap12, CcDims.gap16, CcDims.gap16),
                child: Text(footer, style: Theme.of(sheet).textTheme.bodySmall?.copyWith(color: sheet.cc.textMuted)),
              ),
          ],
        ),
        ),
      ),
    ),
  ),
);
