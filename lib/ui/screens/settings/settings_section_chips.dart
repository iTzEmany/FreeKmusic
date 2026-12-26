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
  final _viewKey = GlobalKey();
  final _chipKeys = <String, GlobalKey>{};
  final _chipScroll = ScrollController();

  /// A tapped chip stays selected while the list travels to its panel.
  bool _jumping = false;

  @override
  void dispose() {
    _chipScroll.dispose();
    super.dispose();
  }

  GlobalKey _key(String title) => _keys.putIfAbsent(title, GlobalKey.new);

  void _jump(String title) {
    setState(() => _current = title);
    final target = _key(title).currentContext;
    if (target == null) return;
    _jumping = true;
    Scrollable.ensureVisible(
      target,
      duration: ccDuration(context, CcMotion.page),
    ).whenComplete(() => _jumping = false);
  }

  /// Selects the last panel that reached the top; at the very end, the last one.
  bool _spy(ScrollUpdateNotification n, List<String> titles) {
    final view = _viewKey.currentContext?.findRenderObject();
    if (_jumping || n.depth != 0 || view == null) return false;
    var current = titles.first;
    for (final title in titles) {
      final box = _key(title).currentContext?.findRenderObject();
      if (box is RenderBox && box.localToGlobal(Offset.zero, ancestor: view).dy <= CcDims.gap48) current = title;
    }
    if (n.metrics.extentAfter <= 0 && n.metrics.pixels > 0) current = titles.last;
    if (current == _current) return false;
    setState(() => _current = current);
    final chip = _chipKeys[current]?.currentContext?.findRenderObject();
    if (chip != null) _chipScroll.position.ensureVisible(chip, alignment: 0.5);
    return false;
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
          controller: _chipScroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap6),
          child: Row(
            spacing: CcDims.gap8,
            children: [
              for (final title in titles)
                Semantics(
                  key: _chipKeys.putIfAbsent(title, GlobalKey.new),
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
                                color: title == current ? cc.bg : cc.text,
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
        Expanded(
          child: NotificationListener<ScrollUpdateNotification>(
            key: _viewKey,
            onNotification: (n) => _spy(n, titles),
            child: list,
          ),
        ),
      ],
    );
  }
}
