import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/duplicate_providers.dart';
import '../../../providers/library_check_providers.dart' show libraryCheckSummaryIfAny;
import '../library/library_check_screen.dart';
import '../cleanup/hidden_tracks_screen.dart';

class LibraryCheckTile extends ConsumerWidget {
  const LibraryCheckTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary = libraryCheckSummaryIfAny(ref);
    return ListTile(
      leading: const Icon(Icons.fact_check_outlined),
      title: Text(l.lcheckTitle),
      // Only a summary already there; opening Settings never starts a check.
      subtitle: summary == null ? null : Text(l.lcheckEntryMeta(summary.withProblem)),
      onTap: () => LibraryCheckScreen.open(context, ref),
    );
  }
}

class HiddenTracksTile extends ConsumerWidget {
  const HiddenTracksTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final hidden = ref.watch(hiddenTracksProvider).value?.length ?? 0;
    return ListTile(
      leading: const Icon(Icons.visibility_off_outlined),
      title: Text(
        hidden == 0 ? l.hiddenTracksTitle : l.hiddenTracksCount(hidden),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const HiddenTracksScreen()),
      ),
    );
  }
}
