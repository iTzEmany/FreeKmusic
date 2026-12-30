import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants.dart';
import '../../../../core/platform.dart';
import '../../../../l10n/app_localizations.dart';
import 'setting_key.dart';

export 'setting_key.dart' show SettingsPage;

/// The «Altre opzioni» screens (AV1…AV9 of `impostazioni.md`); [avd] is the box inside the Daylist page.
enum SettingsAdvanced {
  av1(SettingsPage.appearance),
  av2(SettingsPage.playback),
  av3(SettingsPage.library),
  av4(SettingsPage.library),
  av5(SettingsPage.network),
  av6(SettingsPage.online),
  av7(SettingsPage.online),
  av8(SettingsPage.online),
  av9(SettingsPage.network),
  avd(SettingsPage.daylist);

  const SettingsAdvanced(this.page);

  final SettingsPage page;
}

/// The panel of a page an entry sits in (mockup B); titles come with the look.
enum SettingsSection {
  themeColors,
  textLanguage,
  motion,
  barsIcon,
  lists,
  myThemes,
  sound,
  transition,
  headphones,
  player,
  computer,
  shufflePlus,
  excluded,
  history,
  volume,
  folders,
  streaming,
  spaceChecks,
  files,
  importing,
  offline,
  songData,
  charts,
  download,
  onlineData,
  newReleases,
  podcast,
  downloader,
  daylistMeasure,
  daylistSlots,
  daylistMore,
  mobileData,
  otherDevices,
  exceptions,
  connection,
  jam,
  thisDevice,
  devices,
  speakerJam,
  backupCopy,
  playlists,
  otherDevice,
  version,
  help,
  keyboard,
}

enum SettingsPlatform { all, android, desktop }

/// What the app runs on; tests pass their own.
class SettingsContext {
  const SettingsContext({required this.android, required this.desktop, required this.full});

  SettingsContext.current() : android = isAndroid, desktop = isDesktop, full = kEnableYoutube;

  final bool android;
  final bool desktop;
  final bool full;
}

/// One visible row of the settings. Its widget may still hide itself (no permission, switch off).
class SettingsEntry {
  const SettingsEntry({
    required this.id,
    required this.page,
    required this.section,
    required this.title,
    required this.builder,
    this.advanced,
    this.platform = SettingsPlatform.all,
    this.full = false,
    this.shown,
    this.ownGroups = false,
  });

  final String id;
  final SettingsPage page;
  final SettingsSection section;

  /// Null: shown on the page itself.
  final SettingsAdvanced? advanced;
  final String Function(AppLocalizations) title;
  final SettingsPlatform platform;

  /// Only in the flavor with YouTube.
  final bool full;
  final WidgetBuilder builder;

  /// False while the row has nothing to show: «Altre opzioni» must not count it.
  final bool Function(WidgetRef ref)? shown;

  /// The widget brings its own groups: the page does not put it inside a panel.
  final bool ownGroups;

  Widget get widget => setting(id, Builder(builder: builder));

  bool visibleIn(SettingsContext ctx) =>
      (!full || ctx.full) &&
      switch (platform) {
        SettingsPlatform.all => true,
        SettingsPlatform.android => ctx.android,
        SettingsPlatform.desktop => ctx.desktop,
      };
}

/// The registry, filled at the app root: a screen that imported it would pull every tile into the
/// import cycle of the ratchet.
final settingsEntriesProvider = Provider<List<SettingsEntry>>(
  (ref) => throw UnimplementedError('override settingsEntriesProvider with settingsEntries'),
);

/// What the settings are built for; tests override it to build the lite flavor.
final settingsContextProvider = Provider<SettingsContext>((ref) => SettingsContext.current());
