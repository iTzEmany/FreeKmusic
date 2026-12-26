import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_nav.dart';
import '../activity/activity_log_screen.dart';
import '../memory/memory_screen.dart';
import 'settings_index_cards.dart';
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

  static const _icons = {
    SettingsPage.appearance: Icons.palette_rounded,
    SettingsPage.playback: Icons.volume_up_rounded,
    SettingsPage.library: Icons.folder_rounded,
    SettingsPage.online: Icons.download_rounded,
    SettingsPage.daylist: Icons.schedule_rounded,
    SettingsPage.network: Icons.wifi_rounded,
    SettingsPage.backup: Icons.cloud_upload_rounded,
    SettingsPage.about: Icons.info_rounded,
    SettingsPage.shortcuts: Icons.keyboard_rounded,
  };

  /// Opens a screen that is not a settings page; its summary may be known on the way back.
  Future<void> _open(Widget screen) async {
    await ShellNav.open<void>(context, screen);
    if (mounted) setState(() {});
  }

  void _show(SettingsPage p, bool wide) {
    if (wide) return setState(() => _page = p);
    ShellNav.open<void>(
      context,
      Scaffold(
        appBar: CcAppBar(title: settingsPageTitle(context.l10n, p)),
        body: SettingsPageView(p),
      ),
    );
  }

  /// The pages, with the Memory and the Log screens in their place (mockup B).
  List<SettingsCard> _cards(bool wide) {
    final l = context.l10n;
    SettingsCard page(SettingsPage p) => SettingsCard(
      id: p.name,
      icon: _icons[p]!,
      title: settingsPageTitle(l, p),
      summary: settingsSummary(context, ref, p),
      selected: wide && p == _page,
      onTap: () => _show(p, wide),
    );
    return [
      for (final p in visibleSettingsPages) ...[
        page(p),
        if (p == SettingsPage.library)
          SettingsCard(
            id: 'memory',
            icon: Icons.storage_rounded,
            title: l.navMemory,
            summary: memorySummary(context, ref),
            onTap: () => _open(const MemoryScreen()),
          ),
        if (p == SettingsPage.about)
          SettingsCard(
            id: 'log',
            icon: Icons.receipt_long_rounded,
            title: l.activityLog,
            summary: logSummary(context, ref),
            onTap: () => _open(const ActivityLogScreen()),
          ),
      ],
    ];
  }

  Widget _index(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Same frame as the Library header (whose row is 48 high).
      Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.gap4, CcDims.gap4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CcDims.gap48),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Text(context.l10n.navSettings, style: Theme.of(context).textTheme.headlineSmall),
            ),
          ),
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.margin).withDock(context),
          children: [SettingsIndexCards(_cards(wide))],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    if (wide) {
      return PageFrame(child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Two columns of cards where the window is wide enough for them and the page.
            SizedBox(width: box.maxWidth >= 1000 ? 440 : 280, child: _index(true)),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: TabFade(
                  child: SettingsPageView(_page, key: ValueKey(_page)),
                ),
              ),
            ),
          ],
        ),
      ));
    }
    final initial = widget.initial;
    return initial != null ? SettingsPageView(initial) : _index(false);
  }
}
