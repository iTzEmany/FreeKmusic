import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/jam_gate_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import 'mobile_data_tiles.dart';
import 'registry/settings_entry.dart';
import 'settings_group.dart';

export 'registry/settings_entry.dart' show SettingsAdvanced, SettingsPage;
export 'settings_group.dart' show SettingsGroup, languageName;

/// The pages shown in the index on this platform (D-720: shortcuts only on desktop).
List<SettingsPage> get visibleSettingsPages => [
  for (final p in SettingsPage.values)
    if (p != SettingsPage.shortcuts || isDesktop) p,
];

/// The index groups, in order (F-719).
List<(String, List<SettingsPage>)> settingsIndexGroups(AppLocalizations l) => [
  (l.settingsGroupLook, [SettingsPage.appearance, SettingsPage.playback]),
  (l.settingsGroupMusic, [SettingsPage.library]),
  (l.settingsGroupOnline, [SettingsPage.online, SettingsPage.daylist, SettingsPage.network]),
  (l.settingsGroupData, [
    SettingsPage.backup,
    SettingsPage.about,
    SettingsPage.shortcuts,
  ]),
];

String settingsPageTitle(AppLocalizations l, SettingsPage p) => switch (p) {
  SettingsPage.appearance => l.settingsPageAppearance,
  SettingsPage.playback => l.settingsPagePlayback,
  SettingsPage.library => l.settingsPageLibrary,
  SettingsPage.daylist => l.settingsPageDaylist,
  SettingsPage.online => l.settingsPageOnline,
  SettingsPage.network => l.settingsPageNetwork,
  SettingsPage.backup => l.settingsPageBackup,
  SettingsPage.about => l.settingsPageAdvanced,
  SettingsPage.shortcuts => l.settingsPageShortcuts,
};

String settingsAdvancedTitle(AppLocalizations l, SettingsAdvanced a) => switch (a) {
  SettingsAdvanced.av1 || SettingsAdvanced.av2 || SettingsAdvanced.avd => l.settingsMoreTitle(settingsPageTitle(l, a.page)),
  SettingsAdvanced.av3 => l.settingsAvFiles,
  SettingsAdvanced.av4 => l.offlineSection,
  SettingsAdvanced.av5 => l.settingsAvExceptions,
  SettingsAdvanced.av6 => l.settingsAvSongData,
  SettingsAdvanced.av7 => l.settingsAvReleases,
  SettingsAdvanced.av8 => l.settingsAvDownloader,
  SettingsAdvanced.av9 => l.settingsAvConnections,
};

/// The only panel titles that carry what the rows alone do not say.
String? _sectionTitle(AppLocalizations l, SettingsSection s, List<SettingsEntry> entries) => switch (s) {
  SettingsSection.headphones => l.resumeSection,
  SettingsSection.newReleases => l.newReleasesTitle,
  SettingsSection.exceptions => l.mobileDataExceptions,
  SettingsSection.devices when entries.any((e) => e.id == 'N14') => l.trustedSection,
  _ => null,
};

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
  const SettingsPageView(this.page, {super.key, this.advanced});

  final SettingsPage page;
  final SettingsAdvanced? advanced;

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

  List<Widget> _groups(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shown = [
      for (final e in _entries(ref, advanced))
        if (e.shown?.call(ref) ?? true) e,
    ];
    final groups = <Widget>[];
    for (var i = 0; i < shown.length;) {
      final section = shown[i].section;
      final panel = [
        for (; i < shown.length && shown[i].section == section; i++) shown[i],
      ];
      groups.addAll([for (final e in panel) if (e.ownGroups) e.widget]);
      final rows = [for (final e in panel) if (!e.ownGroups) e];
      if (rows.isNotEmpty) {
        groups.add(SettingsGroup(
          key: ValueKey(section),
          title: _sectionTitle(l, section, rows),
          children: [for (final e in rows) e.widget, ?_sectionNote(context, section)],
        ));
      }
    }
    if (advanced == SettingsAdvanced.av5 && shown.isEmpty) {
      groups.add(const SettingsGroup(children: [MobileDataNotNeeded()]));
    }
    if (advanced == null) {
      final more = _moreRows(context, ref);
      if (more.isNotEmpty) {
        groups.add(SettingsGroup(title: more.length > 1 ? l.settingsMoreOptions : null, children: more));
      }
    }
    return groups;
  }

  /// One row per «Altre opzioni» screen of the page that has something on this device: it counts and
  /// names only what is there now. With one screen the row is just «Altre opzioni».
  List<Widget> _moreRows(BuildContext context, WidgetRef ref) {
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
        ListTile(
          key: ValueKey('settings-more-${a.name}'),
          title: Text(rows.length > 1 ? settingsAdvancedTitle(l, a) : l.settingsMoreOptions),
          subtitle: Text(
            names.isEmpty
                ? l.mobileDataNotNeeded
                : l.settingsMoreCount(names.length, '${names.take(3).join(', ')}${names.length > 3 ? '…' : ''}'),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => ShellNav.open<void>(
            context,
            Scaffold(
              appBar: CcAppBar(title: settingsAdvancedTitle(l, a)),
              body: SettingsPageView(page, advanced: a),
            ),
          ),
        ),
    ];
  }

  Widget _frame(BuildContext context, List<Widget> groups) {
    final list = ListView(
      padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
      children: groups,
    );
    if (!isDesktop) {
      return Center(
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
