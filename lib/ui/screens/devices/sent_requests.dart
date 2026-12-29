import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/share_hub.dart';
import '../share/offer_status_label.dart';
import '../../theme/tokens.dart';

/// The offers this device sent, with their state and a way to cancel the open ones.
class SentRequests extends ConsumerWidget {
  const SentRequests({super.key, required this.hub});

  final ShareHubState hub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: CcDims.gap16),
        Semantics(header: true, child: Text(l.sentRequests, style: Theme.of(context).textTheme.titleMedium)),
        for (final o in hub.outgoing)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.north_east),
            title: Text(o.toName),
            subtitle: Text('${l.tracksCount(o.entries.length)}, ${offerStatusLabel(l, o.status)}'),
            trailing: o.open
                ? IconButton(
                    tooltip: l.cancel,
                    icon: const Icon(Icons.close),
                    onPressed: () => ref
                        .read(shareHubProvider.notifier)
                        .cancelOutgoing(o, hub.peers.where((p) => p.id == o.toId).firstOrNull),
                  )
                : null,
          ),
      ],
    );
  }
}
