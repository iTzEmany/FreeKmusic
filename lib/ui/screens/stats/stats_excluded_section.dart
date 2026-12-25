import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../../providers/track_ops.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/track_art.dart';
import 'stats_actions.dart';

/// The «Esclusi dalle statistiche (N)» entry at the foot of Statistiche (D-1047): opens the list. Hidden when none.
class StatsExcludedEntry extends ConsumerWidget {
  const StatsExcludedEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(excludedFromStatsProvider).value?.length ?? 0;
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap12, CcDims.margin, 0),
      child: Material(
        color: context.cc.surface1,
        borderRadius: BorderRadius.circular(CcDims.rCard),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          title: Text(context.l10n.statsExcludedTitle(n)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => openOnce(context, const StatsExcludedScreen()),
        ),
      ),
    );
  }
}

/// The tracks kept out of the statistics, each with «Riammetti».
class StatsExcludedScreen extends ConsumerWidget {
  const StatsExcludedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(excludedFromStatsProvider).value ?? const [];
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: CcAppBar(title: l.statsExcludedScreenTitle),
      body: ListView(
        padding: EdgeInsets.zero.withDock(context),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
            child: Text(tracks.isEmpty ? l.statsExcludedEmpty : l.statsExcludedHelp, style: theme.bodyMedium),
          ),
          for (final t in tracks)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
                child: Row(
                  children: [
                    TrackArt(track: t, size: 40),
                    const SizedBox(width: CcDims.gap12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyLarge),
                          if ((t.artist ?? '').isNotEmpty)
                            Text(t.artist!, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
                        ],
                      ),
                    ),
                    Builder(builder: (context) {
                      Future<void> readmit() async {
                        final r = await ref.read(trackOpsProvider).setExcludeFromStats([t.id], false);
                        if (context.mounted) showUndoSnack(context, l.statsIncludedDone(r.count), r.undo);
                      }

                      return Semantics(
                        container: true,
                        button: true,
                        label: l.statsReadmitLabel(t.title),
                        excludeSemantics: true,
                        onTap: readmit,
                        child: TextButton(
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          onPressed: readmit,
                          child: Text(l.statsReadmit),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
