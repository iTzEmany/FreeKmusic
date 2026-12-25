import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_ext.dart';
import '../registry/setting_key.dart';
import '../settings_group.dart';
import '../theme_tiles.dart';
import 'package:material_ui/material_ui.dart';
import '../appearance_tiles.dart';
import '../icon_follow_tile.dart';

List<SettingsGroup> appearanceGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.settingsAppearance,
      children: [
        const ThemeTiles(),
        setting('A6', const BlurredChromeTile()),
        setting('A7', const IconFollowTile()),
        setting('A8', const TextSizeTile()),
        setting('A9', const CompactModeTile()),
        setting('A10', const ReducedMotionTile()),
        setting('A11', const SpinCoverTile()),
        setting('A13', const PlayerBarsTile()),
      ],
    ),
    SettingsGroup(title: l.settingsLanguage, children: [setting('A12', const LanguageTile())]),
  ];
}
