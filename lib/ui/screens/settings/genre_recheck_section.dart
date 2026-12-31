import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/genre_recheck.dart';
import '../../../providers/genre_search_progress.dart';
import '../../theme/tokens.dart';
import '../library/genre_tiles.dart' show GenreProgressCard;

/// «Ricontrolla i generi», with the progress of the search or why it does not run (D-1553).
class GenreRecheckSection extends ConsumerStatefulWidget {
  const GenreRecheckSection({super.key});

  @override
  ConsumerState<GenreRecheckSection> createState() => _GenreRecheckSectionState();
}

class _GenreRecheckSectionState extends ConsumerState<GenreRecheckSection> {
  bool _asking = false;

  Future<void> _recheck() async {
    setState(() => _asking = true);
    try {
      await recheckGenres(ref);
    } on Object catch (e, st) {
      AppLog.e('genres: marks not dropped', e, st);
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final progress = ref.watch(genreSearchProgressProvider);
    final busy = ref.watch(genreRecheckBusyProvider);
    final why = switch (ref.watch(genreWaitProvider)) {
      null => null,
      GenreWait.off => l.genreWaitOff,
      GenreWait.paused => l.importStatusPaused,
      GenreWait.jam => l.jamPlaying,
      GenreWait.offline => l.genreWaitOffline,
      GenreWait.metered => l.shufflePlusBlockMetered,
      GenreWait.waiting => l.genreWaitIdle,
      GenreWait.otherFirst => l.genreWaitOtherFirst,
      GenreWait.resting => l.genreWaitResting,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton(onPressed: busy || _asking ? null : _recheck, child: Text(l.genreRecheck)),
        const SizedBox(height: CcDims.gap8),
        Text(l.genreRecheckHelp),
        if (progress != null) ...[
          const SizedBox(height: CcDims.gap12),
          GenreProgressCard(done: progress.done, total: progress.total),
        ],
        if (why != null) ...[
          const SizedBox(height: CcDims.gap8),
          Text(why),
        ],
      ],
    );
  }
}
