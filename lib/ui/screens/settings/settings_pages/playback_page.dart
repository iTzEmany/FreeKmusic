import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../settings_group.dart';
import '../../../../core/platform.dart';
import '../../../../providers/equalizer_providers.dart';
import '../../../../providers/karaoke_providers.dart'
    show separationServiceProvider;
import '../../../../providers/settings_providers.dart';
import '../../../shell/shell_nav.dart';
import '../dislikes_screen.dart';
import '../equalizer_screen.dart';
import '../resume_devices_tiles.dart';
import '../shuffle_plus_tiles.dart';
import '../transition_settings_tiles.dart';

List<SettingsGroup> playbackGroups(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final s = ref.watch(
    settingsProvider.select((c) => (showKaraoke: c.showKaraoke, recordHistory: c.recordHistory, showUndoSnackbar: c.showUndoSnackbar, normalizeVolume: c.normalizeVolume, pauseOnZeroVolume: c.pauseOnZeroVolume)),
  );
  final notifier = ref.read(settingsProvider.notifier);
  return [
    SettingsGroup(
      title: l.settingsPlayback,
      children: [
        if (ref.watch(equalizerProvider) != null)
          ListTile(
            leading: const Icon(Icons.equalizer_rounded),
            title: Text(l.equalizer),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => ShellNav.open<void>(context, const EqualizerScreen()),
          ),
        const TransitionSettingsTiles(),
        const ShufflePlusTiles(),
        ListTile(
          key: const ValueKey('dislikes-tile'),
          leading: const Icon(Icons.thumb_down_outlined),
          title: Text(l.dislikesTitle),
          subtitle: Text(l.dislikesTileHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => ShellNav.open<void>(context, const DislikesScreen()),
        ),
        if (ref.watch(separationServiceProvider) != null)
          SwitchListTile(
            key: const ValueKey('show-karaoke'),
            title: Text(l.showKaraoke),
            subtitle: Text(l.showKaraokeHint),
            value: s.showKaraoke,
            onChanged: (v) => notifier.update(
              (c) => c.copyWith(showKaraoke: v, karaokeOn: v && c.karaokeOn),
            ),
          ),
        SwitchListTile(
          title: Text(l.settingsRecordHistory),
          subtitle: Text(l.settingsRecordHistoryHint),
          value: s.recordHistory,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(recordHistory: v)),
        ),
        SwitchListTile(
          key: const ValueKey('show-undo'),
          title: Text(l.syncSettingUndo),
          value: s.showUndoSnackbar,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(showUndoSnackbar: v)),
        ),
        SwitchListTile(
          title: Text(l.normalizeVolume),
          subtitle: Text(l.normalizeVolumeHint),
          value: s.normalizeVolume,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(normalizeVolume: v)),
        ),
        SwitchListTile(
          key: const ValueKey('pause-on-zero-volume'),
          title: Text(l.pauseOnZeroVolume),
          subtitle: Text(l.pauseOnZeroVolumeHelp),
          value: s.pauseOnZeroVolume,
          onChanged: (v) =>
              notifier.update((c) => c.copyWith(pauseOnZeroVolume: v)),
        ),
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

