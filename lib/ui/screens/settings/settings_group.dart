import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

const settingsLanguages = {
  'it': 'Italiano',
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'pt': 'Português',
};

/// Language name as shown in the picker and in the index summary.
String languageName(String code) => settingsLanguages[code] ?? code;

/// A (optionally titled) panel of settings: bordered card, a hairline between the rows.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap18, CcDims.margin, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: CcDims.gap4, bottom: CcDims.gap8),
              child: Semantics(
                header: true,
                child: Text(
                  title!,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          Material(
            color: cc.surface1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CcDims.rCard),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: CcDims.gap16, endIndent: CcDims.gap16),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
