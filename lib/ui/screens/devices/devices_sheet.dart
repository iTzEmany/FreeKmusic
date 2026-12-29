import '../../../providers/track_ops.dart';
import '../../widgets/cc_sheet.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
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
import '../share/share_choice.dart';
import '../share/share_screen.dart';
import '../share/sync_flow.dart';
import '../../widgets/section_header.dart';
import 'continue_ui.dart';
import 'device_list.dart';
import 'peer_card.dart';
import 'jam_active_block.dart';
import 'sent_requests.dart';
import '../../widgets/show_msg.dart';

/// «Dispositivi»: the active Jam, one card per device with its actions, then where a Jam starts and the rest.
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

  /// Actions under way, by kind and device: a double tap starts the work once, the others stay usable.
  final _running = <String>{};

  /// The ones that show progress (not while they wait for the user).
  final _working = <String>{};

  /// A «Continua» is under way: another would only get «busy» and close the sheet.
  bool _continuing = false;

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

  Future<void> _once(String key, Future<void> Function(ValueChanged<bool> working) run) async {
    if (!_running.add(key)) return;
    try {
      await run((on) {
        if (mounted) setState(() => on ? _working.add(key) : _working.remove(key));
      });
    } finally {
      _running.remove(key);
      if (mounted) setState(() => _working.remove(key));
    }
  }

  /// Closes the sheet, unless something else is open over it.
  void _closeSheet(NavigatorState nav) {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) nav.pop();
  }

  Future<void> _send(Peer peer, ValueChanged<bool> working) async {
    final l = context.l10n;
    final nav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    final ids = widget.trackIds;
    final ops = ref.read(trackOpsProvider);
    final chosen = ids ?? await askTracksToShare(context, ref);
    if (chosen == null || !mounted) return;
    working(true);
    final tracks = await ops.byIds(chosen);
    if (!mounted) return;
    if (tracks.isEmpty) {
      showMsgOn(messenger, l.offerChooseFirst);
      return;
    }
    // Meanwhile it may have gone off or changed address: only the same device, as it is now.
    final now = ref.read(shareHubProvider).peers.where((p) => p.id == peer.id).firstOrNull;
    if (now == null) {
      showMsgOn(messenger, l.continueFailUnreachable(peer.name));
      _closeSheet(nav);
      return;
    }
    final out = await _hub.sendOffer(now, tracks, playlistName: widget.playlistName);
    showMsgOn(messenger, out.message(l, now.name));
    _closeSheet(nav);
  }

  Future<void> _continue(Future<ContinueOutcome> Function() run, {required bool sent}) async {
    if (_continuing) return;
    setState(() => _continuing = true);
    final ContinueOutcome out;
    try {
      out = await run();
    } finally {
      if (mounted) setState(() => _continuing = false);
    }
    _continued(out, sent: sent);
  }

  DeviceCallbacks get _callbacks {
    ContinueController ctrl() => ref.read(continueProvider.notifier);
    return (
      send: (p) => fireAndLog(_once('send:${p.id}', (working) => _send(p, working)), 'devices send'),
      jam: _startJam,
      sync: (d) => fireAndLog(_once('sync:${d.id}', (working) async {
        // Removed while the card was on screen: nothing to talk to.
        final now = ref.read(trustedDevicesProvider).byId(d.id);
        if (now != null) await syncFlow(context, ref, now, working: working);
      }), 'devices sync'),
      pair: (p) => fireAndLog(_once('pair:${p.id}', (working) => pairFlow(context, ref, p, working: working)), 'devices pair'),
      continueThere: (id) => fireAndLog(_continue(() => ctrl().sendTo(id), sent: true), 'continue there'),
      continueHere: (id) => fireAndLog(_continue(() => ctrl().takeFrom(id), sent: false), 'continue here'),
    );
  }

  /// Closes the sheet and says how the handover went (a take is announced by the arrival listener).
  void _continued(ContinueOutcome out, {required bool sent}) {
    if (!mounted) return;
    final l = context.l10n;
    final nav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    _closeSheet(nav);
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
    final locked = _continuing || ref.watch(continueProvider.select((s) => s.busy));
    final ownId = _hub.deviceId ?? '';
    final others = <String>[
      for (final p in jam.jam?.participants ?? const [])
        if (p.id != ownId) p.name,
    ];
    final rows = <Widget>[
      Semantics(header: true, child: Text(l.devicesTitle, style: theme.titleLarge)),
      const SizedBox(height: CcDims.gap12),
      if (_locationOff) ...[
        Text(l.jamBleLocationOff, style: theme.bodyMedium?.copyWith(color: cc.textMuted)),
        const SizedBox(height: CcDims.gap12),
      ],
      if (jam.active) ...[
        SectionHeader(l.devicesJamActive),
        DevicesJamActive(
          jam: jam,
          others: others,
          onOpen: _openJam,
          onInvite: jam.isHost ? () => _remote(JamInviteSheet.show) : null,
          onEnd: () {
            unawaited(ref.read(jamProvider.notifier).end());
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: CcDims.gap16),
      ],
      if (announced != null && !jam.active) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.queue_music_rounded, color: cc.accent),
          title: Text(l.jamInviteBanner(announced.jamName!)),
          onTap: () => _startJam(announced),
        ),
        const SizedBox(height: CcDims.gap8),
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
      ...deviceWidgets(context, ref,
          on: _callbacks, jamActive: jam.active, locked: locked, running: _running, working: _working),
      // With a device listed as off, «none found» would contradict it; the switch and the search stay.
      if (hub.peers.isEmpty && !(visible && hub.active && ref.watch(trustedDevicesProvider).all.isNotEmpty))
        _NoPeers(visible: visible, hubActive: hub.active),
      if (hub.outgoing.isNotEmpty) SentRequests(hub: hub),
      const SizedBox(height: CcDims.gap8),
      // While a Jam runs its block above is the only one.
      if (!jam.active) ...[
        SectionHeader(l.devicesJamShort),
        DeviceActions([
          DeviceAction(Icons.qr_code_2_rounded, l.jamInviteShort, l.devicesInviteJam, () => _remote(JamInviteSheet.show)),
          DeviceAction(Icons.keyboard_rounded, l.jamJoinAction, l.devicesEnterJam,
              () => _remote((c) => JamJoinSheet.show(c, screen: (_) => const JamScreen()))),
        ]),
        const SizedBox(height: CcDims.gap8),
      ],
      SectionHeader(l.devicesOtherSection),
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
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _push(ShareScreen(initialTrackIds: widget.trackIds)),
      ),
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        // A section header has its own side margin.
        children: [
          for (final w in rows)
            w is SectionHeader ? w : Padding(padding: const EdgeInsets.symmetric(horizontal: CcDims.margin), child: w),
        ],
      ),
    );
  }

  void _push(Widget screen) {
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => screen));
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
            subtitle: Text(l.receiveFromLanHint),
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
            const SizedBox(width: CcDims.gap12),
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
