import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/move_providers.dart' show MoveIssue;
import '../../../services/share/move_copy.dart'
    show kNoteAlreadyThere, kNoteRenamedExists, kNoteRenamedRefused;
import '../../theme/tokens.dart';

/// Why a file was not copied or was renamed, from the copy's code (R135).
String moveReasonText(AppLocalizations l, String code) => switch (code) {
  kNoteRenamedExists => l.moveReasonRenamedExists,
  kNoteRenamedRefused => l.moveReasonRenamedRefused,
  kNoteAlreadyThere => l.moveReasonAlreadyThere,
  'unreadable' => l.moveReasonUnreadable,
  'hashMismatch' => l.moveReasonHashMismatch,
  'noSpace' => l.moveReasonNoSpace,
  'cancelled' => l.moveReasonCancelled,
  _ => l.moveReasonWriteFailed,
};

/// End of the move on the new device (R-378): the four counts, then the files not copied or renamed with the reason.
class MoveSummaryView extends StatelessWidget {
  const MoveSummaryView({
    super.key,
    required this.tracks,
    required this.playlists,
    required this.copied,
    required this.skipped,
    required this.issues,
  });

  final int tracks, playlists, copied, skipped;
  final List<MoveIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, cc = context.cc;
    final counts = [
      l.moveSumTracks(tracks),
      l.moveSumPlaylists(playlists),
      l.moveSumCopied(copied),
      l.moveSumSkipped(skipped),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: counts.join(', '),
          excludeSemantics: true,
          child: Wrap(
            spacing: CcDims.gap24,
            runSpacing: CcDims.gap8,
            children: [
              for (final c in counts)
                Text(c, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
        if (issues.isNotEmpty) ...[
          const SizedBox(height: CcDims.gap16),
          Semantics(
            header: true,
            child: Text(
              l.moveIssuesTitle,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: CcDims.gap4),
          for (final i in issues)
            Text(
              l.moveIssueLine(i.name, moveReasonText(l, i.code)),
              style: TextStyle(color: cc.textMuted),
            ),
        ],
      ],
    );
  }
}
