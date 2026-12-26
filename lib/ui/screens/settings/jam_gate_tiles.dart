import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_gate_providers.dart';
import '../../../services/jam/jam_gate.dart';
import 'settings_group.dart';

/// Who joins without asking, and who is blocked or suspended, with the way back.
/// Nothing when the lists are empty. The gate notifies; the page rebuilds on it.
List<SettingsGroup> jamGateGroups(BuildContext context, JamGate gate) {
  final l = context.l10n;
  final always = gate.always, blocked = gate.blocked, suspended = gate.suspended;
  String until(JamGateEntry e) => e.when == null
      ? l.jamUntilJamEnds
      : l.jamSuspendedUntil(MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(e.when!)));
  Widget tile(JamGateEntry e, String? sub, void Function(String) undo, [String? action]) => ListTile(
        title: Text(e.name),
        subtitle: sub == null ? null : Text(sub),
        trailing: Semantics(
          button: true,
          label: '${action ?? l.jamUnblock} ${e.name}',
          onTap: () => undo(e.id),
          excludeSemantics: true,
          child: TextButton(onPressed: () => undo(e.id), child: Text(action ?? l.jamUnblock)),
        ),
      );
  return [
    if (always.isNotEmpty)
      SettingsGroup(
        title: l.jamAlwaysTitle,
        children: [for (final e in always) tile(e, null, gate.removeAlways, l.jamAlwaysRemove)],
      ),
    if (blocked.isNotEmpty)
      SettingsGroup(title: l.jamBlockedTitle, children: [for (final e in blocked) tile(e, null, gate.unblock)]),
    if (suspended.isNotEmpty)
      SettingsGroup(title: l.jamSuspendedTitle, children: [for (final e in suspended) tile(e, until(e), gate.unsuspend)]),
  ];
}

/// The two lists as one row of the settings.
class JamGateTiles extends ConsumerWidget {
  const JamGateTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(jamGateProvider);
    return ListenableBuilder(
      listenable: gate,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: jamGateGroups(context, gate),
      ),
    );
  }
}
