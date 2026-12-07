import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart' show Track;
import '../../l10n/l10n_ext.dart';
import '../../providers/offline_ui_providers.dart' show toggleOfflineMark;
import '../../providers/settings_providers.dart';
import 'cc_sheet.dart';
import 'confirm.dart';
import 'keep_offline_action.dart';

enum _Choice { forever, managed, none }

/// The one «Offline» of a playlist or album (D-862): «Per sempre» = real downloads into the library (D-578, the
/// managed mark goes, so no song is kept twice), «Gestiti da soli» = the managed area (D-790) marked by [mark]
/// (`p:<uuid>`, `s:<id>`, `a:<albumKey>`); with Offline automatico off it asks to turn it on first.
Future<void> offlineChoiceFlow(BuildContext context, WidgetRef ref, {required String mark, required List<Track> tracks}) async {
  final l = context.l10n;
  final marked = ref.read(settingsProvider).offlinePlaylists.contains(mark);
  final v = await showCcActionSheet<_Choice>(
    context: context,
    title: l.offlineSection,
    subtitle: l.offlineChoiceHint,
    groups: [
      [
        CcAction(icon: Icons.download_rounded, label: l.offlineForever, value: _Choice.forever),
        CcAction(icon: Icons.offline_pin_outlined, label: l.offlineManaged, value: _Choice.managed, selected: marked, semanticsLabel: marked ? l.offlineManagedOn : null),
        if (marked) CcAction(icon: Icons.cloud_off_outlined, label: l.offlineNone, value: _Choice.none),
      ],
    ],
  );
  if (v == null || !context.mounted) return;
  switch (v) {
    case _Choice.forever:
      // The managed mark goes only once the downloads are queued: a declined confirm or a failure keeps the copies.
      final started = await keepOfflineFlow(context, ref, tracks);
      if (started && marked && context.mounted && ref.read(settingsProvider).offlinePlaylists.contains(mark)) toggleOfflineMark(ref, mark);
    case _Choice.managed:
      if (!ref.read(settingsProvider).offlineAuto) {
        if (!await showConfirm(context, title: l.offlineAutoAsk, body: l.offlineAutoAskBody, confirmLabel: l.offlineAutoAskYes)) return;
        ref.read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true));
      }
      if (!marked) toggleOfflineMark(ref, mark);
    case _Choice.none:
      toggleOfflineMark(ref, mark);
  }
}
