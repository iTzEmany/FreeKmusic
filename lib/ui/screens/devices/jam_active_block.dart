import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../theme/tokens.dart';

/// The running Jam in the devices sheet: who is in it, the buttons under the name (they wrap at large text).
class DevicesJamActive extends StatelessWidget {
  const DevicesJamActive({
    super.key,
    required this.jam,
    required this.others,
    required this.onOpen,
    required this.onEnd,
    this.onInvite,
  });

  final JamUiState jam;
  final List<String> others;
  final VoidCallback onOpen, onEnd;

  /// Host only.
  final VoidCallback? onInvite;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: CcDims.gap20,
              backgroundColor: cc.surface2,
              child: Icon(Icons.queue_music_rounded, color: cc.accent),
            ),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(others.isEmpty ? jam.peerName : others.join(', '), style: theme.bodyLarge),
                  Text(
                    l.jamParticipantsCount(others.length + 1),
                    style: theme.labelSmall?.copyWith(color: cc.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: CcDims.gap8),
        Wrap(
          spacing: CcDims.gap8,
          runSpacing: CcDims.gap4,
          children: [
            FilledButton(onPressed: onOpen, child: Text(l.jamOpen)),
            if (onInvite != null)
              OutlinedButton(
                onPressed: onInvite,
                child: Text(l.jamInviteShort, semanticsLabel: l.devicesInviteJam),
              ),
            OutlinedButton(onPressed: onEnd, child: Text(jam.isHost ? l.jamEnd : l.jamLeave)),
          ],
        ),
      ],
    );
  }
}
