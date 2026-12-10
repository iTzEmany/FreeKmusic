import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_gate_providers.dart';
import '../../shell/shell_keys.dart' show ShortcutGroup, shortcutGroupText;
import '../../shell/shortcuts_overlay.dart' show shortcutRows;
import '../../theme/tokens.dart';
export 'settings_group.dart' show SettingsGroup, languageName;
import 'daylist_settings.dart';
import 'settings_group.dart';
import 'settings_pages/advanced_page.dart';
import 'settings_pages/appearance_page.dart';
import 'settings_pages/backup_page.dart';
import 'settings_pages/library_page.dart';
import 'settings_pages/network_page.dart';
import 'settings_pages/online_page.dart';
import 'settings_pages/playback_page.dart';


enum SettingsPage {
  appearance,
  playback,
  library,
  daylist,
  online,
  network,
  backup,
  advanced,
  shortcuts, // desktop only
}

/// The pages shown in the index on this platform (D-720: shortcuts only on
/// desktop). Daylist has no entry of its own: its groups are in «Online»
/// (F-611); the page stays for the Daylist screen's own «Impostazioni» button.
List<SettingsPage> get visibleSettingsPages => [
  for (final p in SettingsPage.values)
    if (p != SettingsPage.daylist && (p != SettingsPage.shortcuts || isDesktop))
      p,
];

/// The index groups, in order (F-719).
List<(String, List<SettingsPage>)> settingsIndexGroups(AppLocalizations l) => [
  (l.settingsGroupLook, [SettingsPage.appearance, SettingsPage.playback]),
  (l.settingsGroupMusic, [SettingsPage.library]),
  (l.settingsGroupOnline, [SettingsPage.online, SettingsPage.network]),
  (l.settingsGroupData, [
    SettingsPage.backup,
    SettingsPage.advanced,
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
  SettingsPage.advanced => l.settingsPageAdvanced,
  SettingsPage.shortcuts => l.settingsPageShortcuts,
};

/// The groups of one settings page, in a scrolling column (max 760 wide).
class SettingsPageView extends ConsumerWidget {
  const SettingsPageView(this.page, {super.key});

  final SettingsPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The gate lists change without a provider rebuild.
    if (page == SettingsPage.network) {
      return ListenableBuilder(
        listenable: ref.watch(jamGateProvider),
        builder: (context, _) => _body(context, ref),
      );
    }
    return _body(context, ref);
  }

  Widget _body(BuildContext context, WidgetRef ref) {
    final groups = switch (page) {
      SettingsPage.appearance => appearanceGroups(context, ref),
      SettingsPage.playback => playbackGroups(context, ref),
      SettingsPage.library => libraryGroups(context, ref),
      SettingsPage.daylist => _daylist(),
      SettingsPage.online => onlineGroups(context, ref),
      SettingsPage.network => networkGroups(context, ref),
      SettingsPage.backup => backupGroups(context, ref),
      SettingsPage.advanced => advancedGroups(context, ref),
      SettingsPage.shortcuts => [
        for (final g in ShortcutGroup.values)
          SettingsGroup(
            title: shortcutGroupText(context.l10n, g),
            children: shortcutRows(context, g),
          ),
      ],
    };
    // A page with a single group needs no group title.
    final single = groups.length == 1;
    final list = ListView(
      padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
      children: [
        for (final g in groups)
          single ? SettingsGroup(children: g.children) : g,
      ],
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

List<SettingsGroup> _daylist() => const [
  SettingsGroup(children: [DaylistSlotsTiles()]),
  SettingsGroup(children: [DaylistExtraTiles()]),
];

