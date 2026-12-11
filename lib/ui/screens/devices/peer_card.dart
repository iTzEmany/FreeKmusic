import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/share/discovery.dart';
import '../../theme/tokens.dart';

/// A nearby device with its two short actions.
class PeerCard extends StatelessWidget {
  const PeerCard({
    super.key,
    required this.peer,
    required this.onJam,
    required this.onSend,
    this.onPair,
    this.onSync,
    this.trusted = false,
  });

  final Peer peer;
  final VoidCallback onJam, onSend;

  /// Shown when the peer can be paired and is not yet.
  final VoidCallback? onPair;

  /// Shown for a trusted peer: the playlist sync (D-864).
  final VoidCallback? onSync;
  final bool trusted;

  static IconData platformIcon(String p) => switch (p) {
    'android' => Icons.smartphone_rounded,
    'windows' || 'linux' => Icons.computer_rounded,
    _ => Icons.devices_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cc.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(platformIcon(peer.platform), color: cc.textMuted),
              ),
              const SizedBox(width: CcDims.gap12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                        child: Text(
                          peer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyLarge,
                        ),
                      ),
                      if (trusted) ...[
                        const SizedBox(width: CcDims.gap6),
                        Tooltip(
                          message: l.trustedBadge,
                          child: Icon(Icons.verified_user_outlined, size: 16, color: cc.accent),
                        ),
                      ],
                    ]),
                    Text(
                      peer.host,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.labelSmall?.copyWith(color: cc.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: CcDims.gap8),
          SizedBox(
            width: double.infinity,
            child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CcDims.gap8,
            runSpacing: CcDims.gap4,
            children: [
              if (onPair != null) TextButton(onPressed: onPair, child: Text(l.pairAction)),
              if (onSync != null) TextButton(onPressed: onSync, child: Text(l.devicesSyncShort)),
              OutlinedButton(
                onPressed: onJam,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap18),
                ),
                child: Text(l.devicesJamShort),
              ),
              FilledButton(
                onPressed: onSend,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: CcDims.gap18),
                ),
                child: Text(l.devicesSendShort),
              ),
            ],
          ),
          ),
        ],
      ),
    );
  }
}
