import '../../../providers/track_ops.dart';
import '../../widgets/cc_sheet.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/continue_providers.dart';
import '../../../providers/jam_nearby_providers.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../providers/share_providers.dart' show trustedDevicesProvider;
import '../../../providers/speaker_providers.dart';
import '../../../services/share/discovery.dart';
import '../../theme/tokens.dart';
import '../jam/ble_permission.dart';
import '../jam/jam_remote_sheets.dart';
import '../jam/jam_screen.dart';
import '../jam/speaker_notices.dart' show joinNearbyJam, nearbyJamText;
import '../move/move_screens.dart' show MoveRolesScreen;
import '../share/pairing_dialogs.dart';
import '../share/share_screen.dart';
import '../share/sync_flow.dart';
import '../share/track_picker_screen.dart';
import 'continue_ui.dart';
import 'peer_card.dart';
import 'sent_requests.dart';
import '../../widgets/show_msg.dart';

/// «Dispositivi»: the active Jam and the nearby devices, with [Jam] / [Invia].
class DevicesSheet extends ConsumerStatefulWidget {
  const DevicesSheet({super.key, this.trackIds, this.playlistName});

  /// Tracks preselected by the caller (track or album menu); null = ask.
  final List<int>? trackIds;

  /// Set when [trackIds] are a playlist, in its order: it arrives as a playlist (D-760).
  final String? playlistName;

  static Future<void> show(BuildContext context, {List<int>? trackIds, String? playlistName}) =>
      showCcSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: DevicesSheet(trackIds: trackIds, playlistName: playlistName),
        ),
      );

  @override
  ConsumerState<DevicesSheet> createState() => _DevicesSheetState();
}

class _DevicesSheetState extends ConsumerState<DevicesSheet> {
  late final ShareHubNotifier _hub;

  /// Android <= 11 with the location off while the nearby search is on (checked at each opening).
  bool _locationOff = false;

  @override
  void initState() {
    super.initState();
    // Captured now: `ref` must not be used from dispose().
    _hub = ref.read(shareHubProvider.notifier);
    unawaited(_hub.enter());
    // First use of the Bluetooth Jams: the explanation, once (R-138).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(continueProvider.notifier).refresh()); // not in initState: it sets state
      unawaited(_askBle());
    });
  }

  /// A snackbar would sit under this sheet: the location-off line is shown inside it.
  Future<void> _askBle() async {
    final beacon = ref.read(jamBeaconProvider);
    await askBlePermission(context, ref, notifyLocationOff: false);
    if (!mounted || !ref.read(jamNearbyScanProvider)) return;
    final off = (await beacon.capabilities()).locationOff;
    if (mounted && off) setState(() => _locationOff = true);
  }

  @override
  void dispose() {
    _hub.leave();
    super.dispose();
  }

  Future<void> _send(Peer peer) async {
    final l = context.l10n;
    final nav = Navigator.of(context, rootNavigator: true);
    final ids = widget.trackIds;
    final ops = ref.read(trackOpsProvider);
    final List<Track> tracks;
    if (ids != null) {
      tracks = await ops.byIds(ids);
    } else {
      // Opened without tracks: an explicit choice, never an empty selection (F-1412).
      final all = await showCcActionSheet<bool>(
        context: context,
        groups: [
          [
            CcAction(icon: Icons.library_music_rounded, label: l.shareAll, value: true),
            CcAction(icon: Icons.checklist_rounded, label: l.sharePick, value: false),
          ],
        ],
      );
      if (all == null || !mounted) return;
      if (all) {
        tracks = await ops.all();
      } else {
        final picked = await nav.push<Set<int>>(
          MaterialPageRoute(builder: (_) => const TrackPickerScreen(initial: {})),
        );
        if (picked == null || picked.isEmpty || !mounted) return;
        tracks = await ops.byIds(picked.toList());
      }
    }
    if (tracks.isEmpty) {
      if (mounted) showMsg(context, l.offerChooseFirst);
      return;
    }
    final out = await _hub.sendOffer(peer, tracks, playlistName: widget.playlistName);
    if (!mounted) return;
    showMsg(context, out.message(l, peer.name));
    nav.maybePop();
  }

  /// Closes the sheet and says how the handover went (a take is announced by the arrival listener).
  void _continued(ContinueOutcome out, {required bool sent}) {
    if (!mounted) return;
    final l = context.l10n;
    final nav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    nav.pop();
    final text = out.ok
        ? (sent ? l.continueDone(out.peerName) : null)
        : continueFailureText(l, out.failure!, out.peerName);
    if (text != null) showMsgOn(messenger, text);
  }

  void _startJam(Peer peer) {
    final nav = Navigator.of(context, rootNavigator: true);
    if (!ref.read(jamProvider).active) {
      unawaited(ref.read(jamProvider.notifier).request(peer));
    }
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => const JamScreen()));
  }

  void _startNearby(JamNearbyJam n) {
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pop();
    joinNearbyJam(nav.context, ref, n);
  }

  void _openJam() {
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => const JamScreen()));
  }

  /// Closes this sheet, then opens the remote-Jam [sheet] on the root navigator.
  void _remote(Future<void> Function(BuildContext) sheet) {
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pop();
    unawaited(sheet(nav.context));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final hub = ref.watch(shareHubProvider);
    final jam = ref.watch(jamProvider);
    final announced = ref.watch(announcedJamProvider);
    final nearby = ref.watch(jamNearbyVisibleProvider);
    final visible = ref.watch(settingsProvider.select((s) => s.receiveFromLan));
    final ownId = _hub.deviceId ?? '';
    final others = <String>[
      for (final p in jam.jam?.participants ?? const [])
        if (p.id != ownId) p.name,
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          0,
          CcDims.margin,
          CcDims.gap16,
        ),
        children: [
          Text(l.devicesTitle, style: theme.titleMedium),
          const SizedBox(height: 12),
          if (_locationOff) ...[
            Text(l.jamBleLocationOff, style: theme.bodyMedium?.copyWith(color: cc.textMuted)),
            const SizedBox(height: 12),
          ],
          if (jam.active) ...[
            _JamActive(
              jam: jam,
              others: others,
              onOpen: _openJam,
              onEnd: () {
                unawaited(ref.read(jamProvider.notifier).end());
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 16),
          ],
          if (announced != null && !jam.active) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.queue_music_rounded, color: cc.accent),
              title: Text(l.jamInviteBanner(announced.jamName!)),
              onTap: () => _startJam(announced),
            ),
            const SizedBox(height: 8),
          ],
          if (!jam.active)
            for (final n in nearby)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.bluetooth_searching_rounded, color: cc.accent),
                title: Text(nearbyJamText(context, n)),
                subtitle: n.friendName == null ? null : Text(l.jamFriendBadge),
                onTap: () => _startNearby(n),
              ),
          ContinueSection(jamActive: jam.active, onOutcome: _continued),
          Text(
            l.nearbyDevices,
            style: theme.labelLarge?.copyWith(color: cc.textMuted),
          ),
          const SizedBox(height: 4),
          for (final peer in hub.peers) _peerCard(peer),
          ..._unreachable(hub.peers),
          if (hub.peers.isEmpty)
            _NoPeers(visible: visible, hubActive: hub.active),
          if (hub.outgoing.isNotEmpty) SentRequests(hub: hub),
          const SizedBox(height: 8),
          ..._jamRows(jam),
          const SizedBox(height: 8),
          Text(l.devicesOtherSection, style: theme.labelLarge?.copyWith(color: cc.textMuted)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.swap_horiz_rounded),
            title: Text(l.moveSection),
            subtitle: Text(l.moveSectionHint),
            onTap: () => _push(const MoveRolesScreen()),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link_rounded),
            title: Text(l.shareTitle),
            subtitle: Text(l.devicesMore),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _push(ShareScreen(initialTrackIds: widget.trackIds)),
          ),
        ],
      ),
    );
  }

  PeerCard _peerCard(Peer peer) {
    final device = ref.watch(trustedDevicesProvider).byId(peer.id);
    return PeerCard(
      peer: peer,
      trusted: device != null,
      onJam: () => _startJam(peer),
      onSend: () => _send(peer),
      onSync: device == null ? null : () => syncFlow(context, ref, device),
      onPair: device == null && peer.tlsPort != null ? () => pairFlow(context, ref, peer) : null,
    );
  }

  /// Paired devices that are not on the network now: named, with the reason (F-721).
  List<Widget> _unreachable(List<Peer> peers) {
    final l = context.l10n;
    final continuing = ref.watch(continueProvider.select((s) => {for (final p in s.peers) p.id}));
    return [
      for (final d in ref.watch(trustedDevicesProvider).all)
        if (!peers.any((p) => p.id == d.id) && !continuing.contains(d.id))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.devices_rounded),
            title: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(l.continueUnreachable),
          ),
    ];
  }

  /// «Jam»: where one starts. Remote Jam: invite (host, or no Jam yet) and join with a code (no Jam yet).
  List<Widget> _jamRows(JamUiState jam) {
    final l = context.l10n;
    return [
      Text(l.devicesJamShort, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.cc.textMuted)),
      if (!jam.active || jam.isHost)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.qr_code_2_rounded),
          title: Text(l.jamInviteNearby),
          onTap: () => _remote(JamInviteSheet.show),
        ),
      if (!jam.active)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.keyboard_rounded),
          title: Text(l.jamEnterCode),
          onTap: () => _remote(JamJoinSheet.show),
        ),
    ];
  }

  void _push(Widget screen) {
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class _JamActive extends StatelessWidget {
  const _JamActive({
    required this.jam,
    required this.others,
    required this.onOpen,
    required this.onEnd,
  });

  final JamUiState jam;
  final List<String> others;
  final VoidCallback onOpen, onEnd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.devicesJamActive,
          style: theme.labelLarge?.copyWith(color: cc.textMuted),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cc.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.queue_music_rounded, color: cc.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      others.isEmpty ? jam.peerName : others.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyLarge,
                    ),
                    Text(
                      l.jamParticipantsCount(others.length + 1),
                      style: theme.labelSmall?.copyWith(color: cc.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onOpen,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: Text(l.jamOpen),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                onPressed: onEnd,
                child: Text(jam.isHost ? l.jamEnd : l.jamLeave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown when no device is around: the visibility switch or the searching hint.
class _NoPeers extends ConsumerWidget {
  const _NoPeers({required this.visible, required this.hubActive});

  final bool visible, hubActive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    if (!visible) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
            child: Text(l.devicesVisibleHint, style: theme.bodyMedium),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.devicesVisibleTitle),
            value: visible,
            onChanged: (v) => ref
                .read(settingsProvider.notifier)
                .update((s) => s.copyWith(receiveFromLan: v)),
          ),
        ],
      );
    }
    // The spinner is only for the search itself; once the service answered, an empty list is just text (F-721).
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap12),
      child: Row(
        children: [
          if (!hubActive) ...[
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              hubActive ? l.noDevicesHint : l.searchingDevices,
              style: theme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
