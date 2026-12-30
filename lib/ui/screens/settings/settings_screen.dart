import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../shell/shell_nav.dart';
import '../activity/activity_log_screen.dart';
import '../memory/memory_screen.dart';
import 'registry/settings_entry.dart';
import 'registry/settings_search.dart';
import 'settings_index_cards.dart';
import '../../theme/tokens.dart';
import '../../widgets/motion.dart';
import 'settings_pages.dart';
import 'settings_search_field.dart';
import 'settings_search_results.dart';
import 'settings_summaries.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';

export 'settings_pages.dart' show SettingsAdvanced, SettingsJump, SettingsPage, SettingsPageView, SettingsGroup, settingsPageTitle;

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

  /// Desktop: the «Altre opzioni» screen and the row a search result asked the right pane for.
  SettingsAdvanced? _advanced;
  SettingsJump? _jump;

  /// The typed search: it lives as long as this screen, never saved.
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(_searchChanged);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // The controller also tells of caret moves.
  void _searchChanged() {
    if (_search.text != _query) setState(() => _query = _search.text);
  }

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

  /// Shows a page, or one of its «Altre opzioni» screens (phone: on top of the page, so Back
  /// goes through it), and reaches the row of [jump] there.
  void _show(SettingsPage p, bool wide, {SettingsAdvanced? advanced, SettingsJump? jump}) {
    if (wide) {
      return setState(() {
        _page = p;
        _advanced = advanced;
        _jump = jump;
      });
    }
    void push(String title, Widget body) => ShellNav.open<void>(context, Scaffold(appBar: CcAppBar(compactTitle: true, title: title), body: body));
    final l = context.l10n;
    push(settingsPageTitle(l, p), SettingsPageView(p, jump: advanced == null ? jump : null));
    if (advanced != null) push(settingsAdvancedTitle(l, advanced), SettingsPageView(p, advanced: advanced, jump: jump));
  }

  void _pick(SettingsHit hit, bool wide) {
    // Or the keyboard comes back with the results.
    if (!wide) FocusManager.instance.primaryFocus?.unfocus();
    final entry = hit.entry;
    if (entry != null) return _show(entry.page, wide, advanced: entry.advanced, jump: SettingsJump(entry.id));
    switch (hit.id) {
      case 'Memory':
        _open(const MemoryScreen());
      case 'Log':
        _open(const ActivityLogScreen());
      default:
        openSettingsShortcut(context, ref, hit.id);
    }
  }

  /// Its own consumer: what each row watches to be shown rebuilds the results alone.
  Widget _results(bool wide) => Consumer(builder: (context, ref, _) {
    final l = context.l10n;
    final entries = ref.watch(settingsEntriesProvider);
    final ctx = ref.watch(settingsContextProvider);
    // A row not there right now is not offered; an exception of AV5 is, its jump lights the note.
    List<SettingsHit> find(String q) => [
      for (final h in searchSettings(q, entries, l, ctx))
        if (h.entry == null || h.advanced == SettingsAdvanced.av5 || (h.entry!.shown?.call(ref) ?? true)) h,
    ];
    final hits = find(_query);
    return SettingsSearchResults(
      query: _query.trim(),
      hits: hits,
      entries: entries,
      pages: visibleSettingsPages,
      tries: hits.isNotEmpty
          ? const []
          : [for (final w in settingsSearchTries(l)) if (find(w).isNotEmpty) w],
      onTap: (hit) => _pick(hit, wide),
      onTry: (word) => _search.value = TextEditingValue(text: word, selection: TextSelection.collapsed(offset: word.length)),
    );
  });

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
      Padding(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap4),
        child: SettingsSearchField(controller: _search),
      ),
      Expanded(
        child: _query.trim().isEmpty
            ? ListView(
                key: const ValueKey('settings-index'),
                padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.margin).withDock(context),
                children: [SettingsIndexCards(_cards(wide))],
              )
            : ListView(
                key: const ValueKey('settings-results'),
                // The panels of the results bring the side margin themselves.
                padding: const EdgeInsets.fromLTRB(0, CcDims.gap8, 0, CcDims.margin).withDock(context),
                children: [_results(wide)],
              ),
      ),
    ],
  );

  /// Back (and Alt+Left) first empties the search, then leaves an «Altre opzioni» screen of the
  /// right pane.
  Widget _backFirst(bool wide, Widget child) => PopScope(
    canPop: _query.isEmpty && !(wide && _advanced != null),
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (_query.isNotEmpty) return _search.clear();
      setState(() => _advanced = null);
    },
    child: child,
  );

  Widget _pane() {
    final view = SettingsPageView(_page, advanced: _advanced, jump: _jump, key: ValueKey((_page, _advanced)));
    final advanced = _advanced;
    if (advanced == null) return view;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => setState(() => _advanced = null),
            ),
            Flexible(
              child: Semantics(
                header: true,
                child: Text(settingsAdvancedTitle(context.l10n, advanced), style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
          ],
        ),
        Expanded(child: view),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= CcDims.wideBreakpoint;
    if (wide) {
      return _backFirst(true, PageFrame(child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Two columns of cards where the window is wide enough for them and the page.
            SizedBox(width: box.maxWidth >= 1000 ? 440 : 280, child: _index(true)),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                // The index starts 12 px down (its title row): so does the page.
                child: Padding(padding: const EdgeInsets.only(top: CcDims.gap12), child: TabFade(child: _pane())),
              ),
            ),
          ],
        ),
      )));
    }
    final initial = widget.initial;
    return initial != null ? SettingsPageView(initial) : _backFirst(false, _index(false));
  }
}
