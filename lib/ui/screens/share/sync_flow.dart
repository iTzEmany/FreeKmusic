import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/share_providers.dart' show trustedDevicesProvider;
import '../../../providers/share_hub.dart';
import '../../../services/share/sync_client.dart';
import '../../../services/share/trusted_devices.dart';
import 'sync_preview_dialog.dart';
import '../../widgets/show_msg.dart';

/// «Sincronizza ora» with an own [device] (playlists and the rest) or «Sincronizza playlist» with another trusted one:
/// read, show what would change, and write only after the user confirms. Started only by the user.
/// [working] says when the flow is busy (not while the user reads the preview).
Future<void> syncFlow(BuildContext context, WidgetRef ref, TrustedDevice device, {ValueChanged<bool>? working}) async {
  final l = context.l10n;
  final hub = ref.read(shareHubProvider.notifier);
  final providers = ProviderScope.containerOf(context, listen: false);
  try {
    working?.call(true);
    final plan = await hub.planPlaylistSync(device);
    if (!context.mounted) return;
    working?.call(false);
    final choice = await showSyncPreview(context, plan, name: _spokenName(providers, l, device), canAsk: true, mine: device.mine);
    if (choice == null) return;
    // Unpaired, or paired again, while the preview was open: nothing is done for it.
    final now = providers.read(trustedDevicesProvider).byId(device.id);
    if (now == null || now.fingerprint != device.fingerprint) {
      if (context.mounted) showMsg(context, l.syncNotPaired);
      return;
    }
    working?.call(true);
    final written = await hub.applyPlaylistSync(plan, collections: now.mine);
    if (now.mine) hub.applySettingsSync(plan, choice.settings);
    if (!context.mounted) return;
    if (choice.decision == SyncDecision.applyAndAsk) {
      final int asked;
      try {
        asked = await hub.askMissingTracks(now, plan);
      } on Object catch (e, st) {
        AppLog.w('sync applied, asking for the missing tracks failed', e, st);
        if (context.mounted) showMsg(context, l.syncAskFailed);
        return;
      }
      if (!context.mounted) return;
      showMsg(context, l.syncAsked(asked));
    } else if (device.mine) {
      final c = plan.collections;
      showMsg(context, l.syncDone(written + c.additions + c.tables.trims.length + c.tables.traits.length + c.deletes.length + choice.settings.length));
    } else {
      showMsg(context, l.syncApplied(written));
    }
  } on SyncException catch (e) {
    AppLog.w('sync failed', e);
    if (!context.mounted) return;
    showMsg(context, switch (e.error) {
      SyncError.unreachable => l.syncUnreachable,
      SyncError.identityChanged => l.shareErrIdentity,
      _ => l.syncFailed,
    });
  } on Object catch (e, st) {
    AppLog.e('playlist sync failed', e, st);
    if (!context.mounted) return;
    showMsg(context, l.syncFailed);
  }
}

/// The name, with the address when another device around or paired has the same.
String _spokenName(ProviderContainer providers, AppLocalizations l, TrustedDevice device) {
  final peers = providers.read(shareHubProvider).peers;
  final name = device.name.toLowerCase();
  final namesakes = {
    for (final d in providers.read(trustedDevicesProvider).all)
      if (d.name.toLowerCase() == name) d.id,
    for (final p in peers)
      if (p.name.toLowerCase() == name) p.id,
  };
  final host = peers.where((p) => p.id == device.id).firstOrNull?.host;
  return namesakes.length > 1 && host != null ? l.devicesNameAt(device.name, host) : device.name;
}
