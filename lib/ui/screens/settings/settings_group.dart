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

/// A (optionally titled) group of settings on a rounded surface.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap20, CcDims.margin, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(
                left: CcDims.gap4,
                bottom: CcDims.gap8,
              ),
              child: Text(
                title!,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Material(
            color: cc.surface1,
            borderRadius: BorderRadius.circular(CcDims.rCard),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}
