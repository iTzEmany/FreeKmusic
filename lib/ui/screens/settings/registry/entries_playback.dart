import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/audio/audio_prefs.dart' show TransitionMode;
import '../../../../core/platform.dart';
import '../../../../providers/equalizer_providers.dart';
import '../../../../providers/resume_on_connect_providers.dart';
import '../../../../providers/settings_providers.dart';
import '../about_tiles.dart';
import '../advanced_section.dart';
import '../playback_tiles.dart';
import '../resume_devices_tiles.dart';
import '../shuffle_plus_tiles.dart';
import '../transition_settings_tiles.dart';
import 'settings_entry.dart';

final playbackEntries = [
  SettingsEntry(
    id: 'R1',
    page: SettingsPage.playback,
    section: SettingsSection.sound,
    title: (l) => l.equalizer,
    shown: (ref) => ref.watch(equalizerProvider) != null || isDesktop,
    builder: (_) => const EqualizerTile(),
  ),
  SettingsEntry(
    id: 'R13',
    page: SettingsPage.playback,
    section: SettingsSection.sound,
    title: (l) => l.normalizeVolume,
    builder: (_) => const NormalizeVolumeTile(),
  ),
  SettingsEntry(
    id: 'R2',
    page: SettingsPage.playback,
    section: SettingsSection.transition,
    title: (l) => l.transitionMode,
    builder: (_) => const TransitionModeTile(),
  ),
  SettingsEntry(
    id: 'R3',
    page: SettingsPage.playback,
    section: SettingsSection.transition,
    title: (l) => l.crossfadeDurationTitle,
    shown: (ref) => ref.watch(settingsProvider.select((s) => s.transition)) == TransitionMode.crossfade,
    builder: (_) => const CrossfadeLengthTile(),
  ),
  SettingsEntry(
    id: 'R15',
    page: SettingsPage.playback,
    section: SettingsSection.headphones,
    platform: SettingsPlatform.android,
    title: (l) => l.resumeSection,
    builder: (_) => const ResumeDeviceListTile(),
  ),
  SettingsEntry(
    id: 'R16',
    page: SettingsPage.playback,
    section: SettingsSection.headphones,
    platform: SettingsPlatform.android,
    title: (l) => l.resumeAuto,
    shown: (ref) =>
        ref.watch(settingsProvider.select((s) => s.resumeDevices)).isNotEmpty &&
        ref.watch(companionAssociationsProvider).value != null,
    builder: (_) => const ResumeAutoTile(),
  ),
  SettingsEntry(
    id: 'R10',
    page: SettingsPage.playback,
    section: SettingsSection.player,
    platform: SettingsPlatform.android,
    title: (l) => l.showKaraoke,
    builder: (_) => const KaraokeTile(),
  ),
  SettingsEntry(
    id: 'I1',
    page: SettingsPage.playback,
    section: SettingsSection.computer,
    platform: SettingsPlatform.desktop,
    title: (l) => l.closeToTray,
    builder: (_) => const CloseToTrayTile(),
  ),
  SettingsEntry(
    id: 'R4',
    page: SettingsPage.playback,
    section: SettingsSection.transition,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.crossfadePlainInAlbum,
    shown: (ref) => ref.watch(settingsProvider.select((s) => s.transition)) == TransitionMode.crossfade,
    builder: (_) => const CrossfadePlainInAlbumTile(),
  ),
  SettingsEntry(
    id: 'R6',
    page: SettingsPage.playback,
    section: SettingsSection.shufflePlus,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.shuffleEveryTitle,
    builder: (_) => const ShufflePlusTiles(),
  ),
  SettingsEntry(
    id: 'R9',
    page: SettingsPage.playback,
    section: SettingsSection.excluded,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.dislikesTitle,
    builder: (_) => const DislikesTile(),
  ),
  SettingsEntry(
    id: 'R11',
    page: SettingsPage.playback,
    section: SettingsSection.history,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.settingsRecordHistory,
    builder: (_) => const RecordHistoryTile(),
  ),
  SettingsEntry(
    id: 'R12',
    page: SettingsPage.playback,
    section: SettingsSection.history,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.syncSettingUndo,
    builder: (_) => const ShowUndoTile(),
  ),
  SettingsEntry(
    id: 'R14',
    page: SettingsPage.playback,
    section: SettingsSection.volume,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.pauseOnZeroVolume,
    builder: (_) => const PauseOnZeroVolumeTile(),
  ),
  SettingsEntry(
    id: 'I5',
    page: SettingsPage.playback,
    section: SettingsSection.volume,
    advanced: SettingsAdvanced.av2,
    title: (l) => l.rememberedValuesReset,
    builder: (_) => const RememberedValuesTile(),
  ),
];
