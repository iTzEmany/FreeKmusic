import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_gate_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import 'mobile_data_tiles.dart';
import 'registry/settings_entry.dart';
import 'registry/settings_titles.dart';
import 'settings_group.dart';
import 'settings_jump.dart';
import 'settings_more_box.dart';
import 'settings_section_chips.dart';

export 'registry/settings_entry.dart' show SettingsAdvanced, SettingsPage;
export 'registry/settings_titles.dart';
export 'settings_group.dart' show SettingsGroup, languageName;
export 'settings_jump.dart' show SettingsJump;

/// The pages shown in the index on this platform (D-720: shortcuts only on desktop), in the order of
/// the mockup: Daylist after «Online e download».
List<SettingsPage> get visibleSettingsPages => [
  for (final p in const [
    SettingsPage.appearance,
    SettingsPage.playback,
    SettingsPage.library,
    SettingsPage.online,
    SettingsPage.daylist,
    SettingsPage.network,
    SettingsPage.backup,
    SettingsPage.about,
    SettingsPage.shortcuts,
  ])
    if (p != SettingsPage.shortcuts || isDesktop) p,
];

/// A sentence under the rows of a panel; it is no setting of its own.
Widget? _sectionNote(BuildContext context, SettingsSection s) {
  final l = context.l10n;
  final text = switch (s) {
    SettingsSection.backupCopy => l.backupContents,
    SettingsSection.exceptions => l.mobileDataNoteFree,
    _ => null,
  };
  if (text == null) return null;
  return Padding(
    padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap8, CcDims.gap16, CcDims.gap8),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

/// One settings page, or one of its «Altre opzioni» screens, built from the registry in a scrolling
/// column (max 760 wide).
class SettingsPageView extends ConsumerWidget {
  const SettingsPageView(this.page, {super.key, this.advanced, this.jump});

  final SettingsPage page;
  final SettingsAdvanced? advanced;

  /// The row to scroll to and light up; one that is not there leaves the page as it opens.
  final SettingsJump? jump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The gate lists change without a provider rebuild.
    if (page == SettingsPage.network) {
      return ListenableBuilder(
        listenable: ref.watch(jamGateProvider),
        builder: (context, _) => _frame(context, _groups(context, ref)),
      );
    }
    return _frame(context, _groups(context, ref));
  }

  List<SettingsEntry> _entries(WidgetRef ref, SettingsAdvanced? a) {
    final ctx = ref.watch(settingsContextProvider);
    return [
      for (final e in ref.watch(settingsEntriesProvider))
        if (e.page == page && e.advanced == a && e.visibleIn(ctx)) e,
    ];
  }

  Widget _row(SettingsEntry e) => HighlightOnJump(
    key: ValueKey(e.id),
    jump: jump?.id == e.id ? jump : null,
    over: e.ownGroups,
    child: e.widget,
  );

  List<(String?, Widget)> _groups(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shown = [
      for (final e in _entries(ref, advanced))
        if (e.shown?.call(ref) ?? true) e,
    ];
    // A screen with one panel needs no title over it, but the exceptions: the title says of what.
    final titled =
        advanced == null || advanced == SettingsAdvanced.av5 || shown.map((e) => e.section).toSet().length > 1;
    final groups = <(String?, Widget)>[];
    for (var i = 0; i < shown.length;) {
      final section = shown[i].section;
      final title = titled ? settingsSectionTitle(l, section, shown) : null;
      var rows = <Widget>[];
      var first = true;
      void add(Widget w) {
        groups.add((first ? title : null, w));
        first = false;
      }

      // Registry order: an entry with its own groups closes the panel before it.
      void flush() {
        if (rows.isEmpty) return;
        add(SettingsGroup(key: ValueKey(section), title: first ? title : null, children: rows));
        rows = [];
      }

      for (; i < shown.length && shown[i].section == section; i++) {
        if (shown[i].ownGroups) {
          flush();
          add(_row(shown[i]));
        } else {
          rows.add(_row(shown[i]));
        }
      }
      if (rows.isNotEmpty) {
        final note = _sectionNote(context, section);
        if (note != null) rows.add(note);
      }
      flush();
    }
    if (advanced == SettingsAdvanced.av5 && shown.isEmpty) {
      // The exceptions are not there with mobile data on: a jump to one lights the note instead.
      final wanted = _entries(ref, advanced).any((e) => e.id == jump?.id);
      final note = HighlightOnJump(jump: wanted ? jump : null, child: const MobileDataNotNeeded());
      groups.add((null, SettingsGroup(children: [note])));
    }
    if (advanced == null) {
      final more = _moreRows(context, ref);
      if (more.isNotEmpty) groups.add((null, SettingsMoreBox(rows: more)));
    }
    return groups;
  }

  /// One row per «Altre opzioni» screen of the page that has something on this device: it counts and
  /// names only what is there now. With one screen the row is just «Altre opzioni».
  List<SettingsMoreRow> _moreRows(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rows = <(SettingsAdvanced, List<String>)>[];
    for (final a in SettingsAdvanced.values) {
      if (a.page != page) continue;
      final all = _entries(ref, a);
      if (all.isEmpty) continue;
      final names = [
        for (final e in all)
          if (e.shown?.call(ref) ?? true) e.title(l),
      ];
      // AV5 stays reachable with mobile data on: it says why there is nothing to choose.
      if (names.isNotEmpty || a == SettingsAdvanced.av5) rows.add((a, names));
    }
    return [
      for (final (a, names) in rows)
        SettingsMoreRow(
          id: a.name,
          title: rows.length > 1 ? settingsAdvancedTitle(l, a) : l.settingsMoreOptions,
          text: names.isEmpty ? l.mobileDataNotNeeded : l.settingsMoreRare(names.length),
          names: names,
          onTap: () => ShellNav.open<void>(
            context,
            Scaffold(
              appBar: CcAppBar(compactTitle: true, title: settingsAdvancedTitle(l, a)),
              body: SettingsPageView(page, advanced: a),
            ),
          ),
        ),
    ];
  }

  Widget _frame(BuildContext context, List<(String?, Widget)> groups) {
    final list = SettingsSections(groups, chips: advanced == null);
    if (!isDesktop) {
      // Short pages start at the top.
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: list,
        ),
      );
    }
    // Desktop (D-720): label and switch stay close, text >= 13 px, 36 px rows.
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Theme(
          data: theme.copyWith(
            listTileTheme: theme.listTileTheme.copyWith(minTileHeight: 36),
            textTheme: theme.textTheme.copyWith(
              bodySmall: small?.copyWith(
                fontSize: math.max(13, small.fontSize ?? 13),
              ),
            ),
          ),
          child: list,
        ),
      ),
    );
  }
}
