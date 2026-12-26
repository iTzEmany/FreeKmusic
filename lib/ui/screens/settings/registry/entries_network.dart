import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/jam_gate_providers.dart';
import '../../../../providers/share_providers.dart';
import '../../../../providers/jam_nearby_providers.dart' show jamBleAvailableProvider;
import '../../../../providers/settings_providers.dart';
import '../jam_gate_tiles.dart';
import '../jam_remote_settings.dart';
import '../mobile_data_tiles.dart';
import '../network_tiles.dart';
import '../trusted_devices_tiles.dart';
import 'settings_entry.dart';

final networkEntries = [
  SettingsEntry(
    id: 'N1',
    page: SettingsPage.network,
    section: SettingsSection.mobileData,
    platform: SettingsPlatform.android,
    title: (l) => l.mobileDataTitle,
    builder: (_) => const MobileDataTile(),
  ),
  SettingsEntry(
    id: 'N6',
    page: SettingsPage.network,
    section: SettingsSection.otherDevices,
    title: (l) => l.devicesTitle,
    builder: (_) => const DevicesTile(),
  ),
  SettingsEntry(
    id: 'N8',
    page: SettingsPage.network,
    section: SettingsSection.otherDevices,
    title: (l) => l.continueSuggestSetting,
    builder: (_) => const ContinueHereTile(),
  ),
  SettingsEntry(
    id: 'N13',
    page: SettingsPage.network,
    section: SettingsSection.otherDevices,
    title: (l) => l.shareDeviceName,
    builder: (_) => const DeviceNameTile(),
  ),
  SettingsEntry(
    id: 'N2',
    page: SettingsPage.network,
    section: SettingsSection.exceptions,
    advanced: SettingsAdvanced.av5,
    platform: SettingsPlatform.android,
    title: (l) => l.mobileDataPrefetch,
    shown: (ref) => !ref.watch(settingsProvider.select((s) => s.mobileData)),
    builder: (_) => const MobileDataExceptionTile(MobileDataException.prefetch),
  ),
  SettingsEntry(
    id: 'N3',
    page: SettingsPage.network,
    section: SettingsSection.exceptions,
    advanced: SettingsAdvanced.av5,
    platform: SettingsPlatform.android,
    title: (l) => l.mobileDataEnrich,
    shown: (ref) => !ref.watch(settingsProvider.select((s) => s.mobileData)),
    builder: (_) => const MobileDataExceptionTile(MobileDataException.enrich),
  ),
  SettingsEntry(
    id: 'N4',
    page: SettingsPage.network,
    section: SettingsSection.exceptions,
    advanced: SettingsAdvanced.av5,
    platform: SettingsPlatform.android,
    title: (l) => l.mobileDataSuggestions,
    shown: (ref) => !ref.watch(settingsProvider.select((s) => s.mobileData)),
    builder: (_) => const MobileDataExceptionTile(MobileDataException.suggestions),
  ),
  SettingsEntry(
    id: 'N5',
    page: SettingsPage.network,
    section: SettingsSection.exceptions,
    advanced: SettingsAdvanced.av5,
    platform: SettingsPlatform.android,
    title: (l) => l.mobileDataReleases,
    shown: (ref) => !ref.watch(settingsProvider.select((s) => s.mobileData)),
    builder: (_) => const MobileDataExceptionTile(MobileDataException.releases),
  ),
  SettingsEntry(
    id: 'N7',
    page: SettingsPage.network,
    section: SettingsSection.connection,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.shareTitle,
    builder: (_) => const ManualConnectionTile(),
  ),
  SettingsEntry(
    id: 'N9',
    page: SettingsPage.network,
    section: SettingsSection.connection,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.jamRemoteTitle,
    builder: (_) => const JamRemoteTile(),
  ),
  SettingsEntry(
    id: 'N10',
    page: SettingsPage.network,
    section: SettingsSection.jam,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.jamNearbyScanTitle,
    shown: (ref) => ref.watch(jamBleAvailableProvider),
    builder: (_) => const JamNearbyScanTile(),
  ),
  SettingsEntry(
    id: 'N11',
    page: SettingsPage.network,
    section: SettingsSection.jam,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.jamAutoAcceptFriends,
    builder: (_) => const JamAutoAcceptTile(),
  ),
  SettingsEntry(
    id: 'N12',
    page: SettingsPage.network,
    section: SettingsSection.thisDevice,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.ownFingerprint,
    builder: (_) => const OwnFingerprintTile(),
  ),
  SettingsEntry(
    id: 'N14',
    page: SettingsPage.network,
    section: SettingsSection.devices,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.trustedSection,
    shown: (ref) => ref.watch(trustedDevicesProvider).all.isNotEmpty,
    builder: (_) => const TrustedDevicesTiles(),
  ),
  SettingsEntry(
    id: 'N15',
    page: SettingsPage.network,
    section: SettingsSection.devices,
    advanced: SettingsAdvanced.av9,
    title: (l) => l.jamBlockedTitle,
    shown: (ref) {
      final gate = ref.watch(jamGateProvider);
      return gate.always.isNotEmpty || gate.blocked.isNotEmpty || gate.suspended.isNotEmpty;
    },
    ownGroups: true,
    builder: (_) => const JamGateTiles(),
  ),
  SettingsEntry(
    id: 'N16',
    page: SettingsPage.network,
    section: SettingsSection.speakerJam,
    advanced: SettingsAdvanced.av9,
    platform: SettingsPlatform.android,
    title: (l) => l.speakerJamSection,
    builder: (_) => const SpeakerJamTile(),
  ),
];
