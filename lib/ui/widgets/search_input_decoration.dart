import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The one look of a search box: a filled pill with the lens and no border.
/// Every other text field takes the theme's bordered box.
InputDecoration searchInputDecoration(
  BuildContext context, {
  String? hint,
  Widget? suffix,
}) {
  final cc = context.cc;
  const radius = BorderRadius.all(Radius.circular(CcDims.rPill));
  const none = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: hint,
    // Large text wraps the hint instead of cutting it.
    hintMaxLines: 3,
    prefixIcon: const Icon(Icons.search_rounded),
    suffixIcon: suffix,
    filled: true,
    fillColor: cc.surface2,
    constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
    border: none,
    enabledBorder: none,
    disabledBorder: none,
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: cc.accent, width: 1.5),
    ),
  );
}
