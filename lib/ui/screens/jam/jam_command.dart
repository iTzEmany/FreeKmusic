import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../services/jam/jam_models.dart';
import '../../widgets/show_msg.dart';

/// Sends a Jam command; a refusal for the missing speaker says so.
Future<void> sendJamCommand(
  BuildContext context,
  JamController ctrl,
  JamCommand cmd,
) async {
  final l = context.l10n;
  final err = await ctrl.send(cmd);
  if (context.mounted) tellJamError(context, l, err);
}

/// Shows the message of a failed command (speaker away, host not reachable); silent otherwise.
void tellJamError(BuildContext context, AppLocalizations l, JamError? err) {
  if (err == JamError.noSpeaker) showMsg(context, l.speakerAwayNotice);
  if (err == JamError.unreachable) showMsg(context, l.jamCommandUnreachable);
}
