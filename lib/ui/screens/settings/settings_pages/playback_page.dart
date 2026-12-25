import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform.dart';
import '../../../../l10n/l10n_ext.dart';
import '../registry/setting_key.dart';
import '../resume_devices_tiles.dart';
import '../settings_group.dart';
import '../transition_settings_tiles.dart';
import '../playback_tiles.dart';
import '../shuffle_plus_tiles.dart';

List<SettingsGroup> playbackGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  return [
    SettingsGroup(
      title: l.settingsPlayback,
      children: [
        setting('R1', const EqualizerTile()),
        const TransitionSettingsTiles(),
        setting('R6', const ShufflePlusTiles()),
        setting('R9', const DislikesTile()),
        setting('R10', const KaraokeTile()),
        setting('R11', const RecordHistoryTile()),
        setting('R12', const ShowUndoTile()),
        setting('R13', const NormalizeVolumeTile()),
        setting('R14', const PauseOnZeroVolumeTile()),
      ],
    ),
    // FE-057: with the playback options, not in a network page (Android only: the devices come from the native side).
    if (isAndroid)
      SettingsGroup(
        title: l.resumeSection,
        children: const [ResumeDevicesTiles()],
      ),
  ];
}
