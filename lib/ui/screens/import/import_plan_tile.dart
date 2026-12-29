import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../core/online/yt_types.dart';
import '../../../data/repositories/import_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_providers.dart';
import '../../../providers/track_state_providers.dart' show TrackState, trackStateProvider;
import '../../../services/import/import_candidate.dart';
import '../../theme/tokens.dart';
import '../../widgets/net_thumbnail.dart';
import 'import_match.dart';

/// The candidate a planned row would download.
ImportCandidate? plannedCandidate(PlaylistImportItem it, List<ImportCandidate> candidates) =>
    candidates.where((c) => c.id == it.videoId).firstOrNull ?? candidates.firstOrNull;

class ImportPlanTile extends ConsumerWidget {
  const ImportPlanTile(
    this.importId,
    this.it, {
    required this.selected,
    required this.open,
    required this.onSelected,
    required this.onOpen,
    super.key,
  });

  final int importId;
  final PlaylistImportItem it;
  final bool selected, open;
  final ValueChanged<bool> onSelected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodySmall?.copyWith(color: cc.textMuted);
    bool known(ImportCandidate c) =>
        ref.watch(trackStateProvider(downloadIndexKey(c.source, c.id))) == TrackState.downloaded;
    final candidates = decodeCandidates(it.candidates);
    final chosen = plannedCandidate(it, candidates);
    final artists = it.artistList.join(', ');
    String line(ImportCandidate c, String who) => [
      who,
      if (c.durationSec != null) candidateLength(c),
      if (known(c)) l.csvImportPlanKnown,
    ].join(', ');
    final diff = chosen == null ? null : matchDiff(l, it, chosen);
    return MatchCard(
      padding: CcDims.gap8,
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                label: '${it.title}, $artists',
                child: Checkbox(
                  key: ValueKey('plan-check-${it.rowIndex}'),
                  value: selected,
                  onChanged: (v) => onSelected(v ?? false),
                ),
              ),
              NetThumbnail(url: chosen?.thumbnailUrl, width: CcDims.rowCover, height: CcDims.rowCover, icon: Icons.music_note_rounded),
              const SizedBox(width: CcDims.gap8),
              Expanded(
                child: Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(chosen?.title ?? it.title, style: theme.titleSmall),
                      Text(chosen == null ? artists : line(chosen, artists), style: muted),
                      if (diff != null && (diff.off || diff.same))
                        MatchDiffText(diff.off ? diff : (text: l.importDiffMatches, off: false, same: true)),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l.importMoreResults(it.title),
                icon: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                onPressed: onOpen,
              ),
            ],
          ),
          if (open) ...[
            RadioGroup<String>(
              groupValue: chosen?.id,
              onChanged: (id) {
                final c = candidates.where((x) => x.id == id).firstOrNull;
                if (c != null) ref.read(playlistImportServiceProvider).choosePlanned(importId, it.rowIndex, c);
              },
              child: Column(
                children: [
                  for (final c in candidates)
                    RadioListTile<String>(
                      dense: true,
                      value: c.id,
                      title: Text(c.title),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line(c, candidateChannel(l, c))),
                          if (matchDiff(l, it, c) case final d when d.text.isNotEmpty) MatchDiffText(d),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => ref.read(playlistImportServiceProvider).skip(importId, it.rowIndex),
                child: Text(l.csvImportSkip, semanticsLabel: l.importSkipNamed(it.title)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
