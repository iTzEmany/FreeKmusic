import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/continue_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../providers/share_providers.dart' show trustedDevicesProvider;
import '../../../services/share/discovery.dart';
import '../../../services/share/trusted_devices.dart' show TrustedDevice;
import '../../theme/tokens.dart';
import '../../widgets/section_header.dart';
import '../settings/trusted_devices_tiles.dart' show trustedHomonymLine;
import 'peer_card.dart';

/// What the cards can ask for; the sheet runs it.
typedef DeviceCallbacks = ({
  void Function(Peer) send,
  void Function(Peer) jam,
  void Function(TrustedDevice) sync,
  void Function(Peer) pair,
  void Function(String id) continueThere,
  void Function(String id) continueHere,
});

/// One card per paired device (off ones last, muted), then the devices around that are not paired (D-1463).
/// Returns nothing when there is neither. [locked]: a handover is under way.
List<Widget> deviceWidgets(
  BuildContext context,
  WidgetRef ref, {
  required DeviceCallbacks on,
  required bool jamActive,
  required bool locked,
}) {
  final l = context.l10n;
  final peers = ref.watch(shareHubProvider.select((s) => s.peers));
  final continuing = {for (final p in ref.watch(continueProvider.select((s) => s.peers))) p.id: p};
  final trusted = ref.watch(trustedDevicesProvider);
  final all = trusted.all;

  final names = <String, Set<String>>{};
  for (final (id, name) in [for (final d in all) (d.id, d.name), for (final p in peers) (p.id, p.name)]) {
    (names[name.toLowerCase()] ??= {}).add(id);
  }
  bool homonym(String name) => (names[name.toLowerCase()]?.length ?? 0) > 1;

  final here = [for (final p in peers) if (trusted.byId(p.id) != null) p];
  final off = [for (final d in all) if (!peers.any((p) => p.id == d.id)) d];
  final near = [for (final p in peers) if (trusted.byId(p.id) == null) p];

  return [
    if (here.isNotEmpty || off.isNotEmpty) _summary(context, here.length, off.length),
    for (final p in here)
      _card(
        l,
        p,
        key: ValueKey(p.id),
        spoken: homonym(p.name) ? l.devicesNameAt(p.name, p.host) : p.name,
        detail: homonym(p.name) ? p.host : null,
        continuing: continuing[p.id],
        on: on,
        sync: trusted.byId(p.id),
        jamActive: jamActive,
        locked: locked,
      ),
    for (final d in off)
      PeerCard(
        key: ValueKey(d.id),
        icon: Icons.devices_rounded,
        name: d.name,
        on: false,
        status: l.continueUnreachable,
        detail: homonym(d.name) ? trustedHomonymLine(context, d) : l.deviceOfflineHint,
      ),
    if (jamActive && continuing.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: CcDims.gap8),
        child: Text(l.continueJamNote, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted)),
      ),
    if (near.isNotEmpty) SectionHeader(l.devicesNotPaired),
    for (final p in near)
      _card(
        l,
        p,
        key: ValueKey(p.id),
        spoken: homonym(p.name) ? l.devicesNameAt(p.name, p.host) : p.name,
        detail: homonym(p.name) ? p.host : null,
        on: on,
        jamActive: jamActive,
        locked: locked,
      ),
  ];
}

Widget _summary(BuildContext context, int ready, int off) {
  final l = context.l10n;
  final text = off == 0
      ? l.devicesReady(ready)
      : ready == 0
      ? l.devicesOffline(off)
      : l.devicesStatusBoth(l.devicesReady(ready), l.devicesOffline(off));
  return Padding(
    padding: const EdgeInsets.only(bottom: CcDims.gap12),
    child: Semantics(liveRegion: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
  );
}

/// A device on the network. [spoken] is the name a screen reader hears, with the address for namesakes.
Widget _card(
  AppLocalizations l,
  Peer peer, {
  required Key key,
  required String spoken,
  required DeviceCallbacks on,
  required bool jamActive,
  required bool locked,
  String? detail,
  ContinuePeer? continuing,
  TrustedDevice? sync,
}) {
  final c = continuing;
  final canContinue = c != null && c.capable && c.reachable;
  final now = canContinue ? c.nowPlaying : null;
  final idle = !jamActive && !locked;
  final status = c == null || (canContinue && now == null)
      ? l.deviceOn
      : !c.capable
      ? l.continueOutdated
      : !c.reachable
      ? l.deviceNoAnswer
      : now!.playing
      ? l.devicePlayingNow(now.title)
      : l.deviceOnPaused;
  return PeerCard(
    key: key,
    icon: PeerCard.platformIcon(peer.platform),
    name: peer.name,
    status: status,
    detail: detail,
    trailing: sync == null && peer.tlsPort != null
        ? TextButton(onPressed: () => on.pair(peer), child: Text(l.pairAction, semanticsLabel: l.devicesPairWith(spoken)))
        : null,
    primary: now == null
        ? null
        : FilledButton.icon(
            onPressed: idle ? () => on.continueHere(peer.id) : null,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l.continueSuggestionAction, semanticsLabel: l.continueFrom(spoken)),
          ),
    actions: [
      if (canContinue)
        DeviceAction(Icons.send_to_mobile_rounded, l.devicesContinueThere, l.continueOn(spoken),
            idle ? () => on.continueThere(peer.id) : null),
      DeviceAction(Icons.ios_share_rounded, l.devicesSendShort, l.devicesSendTo(spoken), () => on.send(peer)),
      if (sync != null) DeviceAction(Icons.sync_rounded, l.devicesSyncShort, l.devicesSyncWith(spoken), () => on.sync(sync)),
      if (!jamActive) DeviceAction(Icons.queue_music_rounded, l.devicesJamShort, l.devicesJamWith(spoken), () => on.jam(peer)),
    ],
  );
}
