import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/share_providers.dart';
import '../../../services/share/trusted_devices.dart';
import '../share/sync_flow.dart';

/// One expandable entry per paired device: its fingerprint, «accept
/// automatically» and «revoke». Empty while nothing is paired, so the
/// «Rete locale» group does not show a section that leads nowhere.
List<Widget> trustedDevicesTiles(BuildContext context, WidgetRef ref) {
  final devices = ref.watch(trustedDevicesProvider).all;
  final byName = <String, List<TrustedDevice>>{};
  for (final d in devices) {
    byName.putIfAbsent(d.name.toLowerCase(), () => []).add(d);
  }
  return [
    for (final d in devices)
      _DeviceTile(device: d, homonym: byName[d.name.toLowerCase()]!.length > 1),
    for (final g in byName.values)
      if (g.length > 1) _RemoveOldTile(group: g),
  ];
}

String _date(BuildContext context, int ms) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(DateTime.fromMillisecondsSinceEpoch(ms));

/// «fingerprint · paired on»: tells same-name devices apart (F-720).
String trustedHomonymLine(BuildContext context, TrustedDevice d) =>
    context.l10n.trustedFpPaired(formatFingerprint(d.fingerprint, groups: 2), _date(context, d.pairedAt));

/// Same-name devices: keeps the most recently paired one (the stored data has no «last seen»).
class _RemoveOldTile extends ConsumerWidget {
  const _RemoveOldTile({required this.group});

  final List<TrustedDevice> group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final keep = group.reduce((a, b) => b.pairedAt > a.pairedAt ? b : a);
    // A device marked «mine» is never removed: its sync and inventory would be lost.
    final old = [
      for (final d in group)
        if (d.id != keep.id && !d.mine) d,
    ];
    final kept = group.where((d) => d.id != keep.id && d.mine).length;
    if (old.isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.cleaning_services_outlined),
      title: Text(l.trustedRemoveOld(keep.name, old.length)),
      onTap: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.trustedRemoveOldTitle(keep.name, old.length)),
            content: Text(
              l.trustedRemoveOldBody(_date(context, keep.pairedAt)) +
                  (kept > 0 ? '\n\n${l.trustedRemoveOldKept(kept)}' : ''),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l.removeFromList),
              ),
            ],
          ),
        );
        if (ok != true) return;
        final n = ref.read(trustedDevicesProvider.notifier);
        for (final d in old) {
          await n.revokeAndForget(d.id);
        }
      },
    );
  }
}

class _DeviceTile extends ConsumerWidget {
  const _DeviceTile({required this.device, this.homonym = false});

  final TrustedDevice device;
  final bool homonym;

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.trustedRevokeTitle(device.name)),
        content: Text(l.trustedRevokeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.trustedRevoke),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(trustedDevicesProvider.notifier)
          .revokeAndForget(device.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final paired = _date(context, device.pairedAt);
    return ExpansionTile(
      leading: const Icon(Icons.verified_user_outlined),
      title: Text(device.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        homonym
            ? trustedHomonymLine(context, device)
            : l.trustedFingerprint(formatFingerprint(device.fingerprint)),
      ),
      shape: const Border(),
      collapsedShape: const Border(),
      children: [
        ListTile(dense: true, title: Text(l.trustedPairedOn(paired))),
        SwitchListTile(
          title: Text(l.trustedAutoAccept),
          subtitle: Text(l.trustedAutoAcceptHint),
          value: device.autoAccept,
          onChanged: (v) => ref
              .read(trustedDevicesProvider.notifier)
              .setAutoAccept(device.id, v),
        ),
        SwitchListTile(
          title: Text(l.trustedMine),
          subtitle: Text(l.trustedMineHint),
          value: device.mine,
          onChanged: (v) =>
              ref.read(trustedDevicesProvider.notifier).setMine(device.id, v),
        ),
        ListTile(
          leading: const Icon(Icons.sync_rounded),
          title: Text(device.mine ? l.syncNow : l.syncDevice),
          onTap: () => syncFlow(context, ref, device),
        ),
        ListTile(
          leading: const Icon(Icons.link_off),
          title: Text(l.trustedRevoke),
          onTap: () => _revoke(context, ref),
        ),
      ],
    );
  }
}

/// «Impronta di questo dispositivo»: what to compare when pairing.
Widget ownFingerprintTile(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final fp = ref.watch(ownIdentityProvider).value?.fingerprint;
  return ListTile(
    leading: const Icon(Icons.fingerprint_rounded),
    title: Text(l.ownFingerprint),
    subtitle: Text(
      fp == null
          ? l.ownFingerprintHint
          : '${formatFingerprint(fp, groups: 8)}\n${l.ownFingerprintHint}',
    ),
    isThreeLine: fp != null,
  );
}
