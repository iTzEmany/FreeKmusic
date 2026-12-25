import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// The panels of a settings page in one scroll view; with more than one titled panel a row of
/// chips on top jumps to each.
class SettingsSections extends StatefulWidget {
  const SettingsSections(this.groups, {super.key, required this.chips});

  /// Each widget, with the title of the panel it starts (null: no chip).
  final List<(String?, Widget)> groups;
  final bool chips;

  @override
  State<SettingsSections> createState() => _SettingsSectionsState();
}

class _SettingsSectionsState extends State<SettingsSections> {
  final _keys = <String, GlobalKey>{};
  String? _current;

  GlobalKey _key(String title) => _keys.putIfAbsent(title, GlobalKey.new);

  void _jump(String title) {
    setState(() => _current = title);
    final target = _key(title).currentContext;
    if (target != null) Scrollable.ensureVisible(target, duration: ccDuration(context, CcMotion.page));
  }

  @override
  Widget build(BuildContext context) {
    final titles = [for (final (title, _) in widget.groups) ?title];
    final cc = context.cc;
    final list = SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (title, child) in widget.groups)
            title == null ? child : KeyedSubtree(key: _key(title), child: child),
        ],
      ),
    );
    if (!widget.chips || titles.length < 2) return list;
    final current = titles.contains(_current) ? _current : titles.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap6),
          child: Row(
            spacing: CcDims.gap8,
            children: [
              for (final title in titles)
                Semantics(
                  button: true,
                  selected: title == current,
                  child: Material(
                    color: title == current ? cc.text : cc.surface2,
                    borderRadius: BorderRadius.circular(CcDims.rGrid),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(CcDims.rGrid),
                      onTap: () => _jump(title),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: CcDims.gap48, minWidth: CcDims.gap48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: title == current ? Theme.of(context).scaffoldBackgroundColor : cc.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: list),
      ],
    );
  }
}
