import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/motion.dart';
import 'settings_pages.dart';
import 'settings_summaries.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';

export 'settings_pages.dart' show SettingsAdvanced, SettingsPage, SettingsPageView, SettingsGroup, settingsPageTitle;

/// Settings as an index of pages. Phone: the index, each entry opens its
/// page. Desktop: index on the left, the page on the right.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.initial});

  /// The page to show first (phone: opens straight on it).
  final SettingsPage? initial;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late SettingsPage _page = widget.initial ?? SettingsPage.appearance;

  Widget _index(bool wide) {
    final l = context.l10n;
    final cc = context.cc;
    final text = Theme.of(context).textTheme;
    final shown = visibleSettingsPages;
    Widget tile(SettingsPage p) => ListTile(
      selected: wide && p == _page,
      selectedTileColor: cc.surface2,
      selectedColor: cc.text,
      title: Text(
        settingsPageTitle(l, p),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.titleSmall?.copyWith(
          fontWeight: wide && p == _page ? FontWeight.w700 : null,
        ),
      ),
      subtitle: switch (settingsSummary(context, ref, p)) {
        '' => null,
        final summary => Text(
          summary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: cc.textMuted),
        ),
      },
      trailing: wide ? null : const Icon(Icons.chevron_right_rounded),
      onTap: () => wide
          ? setState(() => _page = p)
          : ShellNav.open<void>(
              context,
              Scaffold(
                appBar: CcAppBar(title: settingsPageTitle(l, p)),
                body: SettingsPageView(p),
              ),
            ),
    );
    // F-719: titled groups (F-729: the dock's height is added at the end).
    return ListView(
      padding: const EdgeInsets.only(bottom: CcDims.margin).withDock(context),
      children: [
        for (final (title, pages) in settingsIndexGroups(l))
          SettingsGroup(
            title: title,
            children: [for (final p in pages) if (shown.contains(p)) tile(p)],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    if (wide) {
      return PageFrame(child: Row(
        children: [
          SizedBox(width: 280, child: _index(true)),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: TabFade(
                child: SettingsPageView(_page, key: ValueKey(_page)),
              ),
            ),
          ),
        ],
      ));
    }
    final initial = widget.initial;
    return initial != null ? SettingsPageView(initial) : _index(false);
  }
}
