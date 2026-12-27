import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/selection_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import '../../widgets/async_body.dart';

// Its own file: «Cerca» opens it too, and importing the lens from there closed an import cycle.
/// «Mostra tutti»: every track matching the text.
class SearchTracksScreen extends ConsumerWidget {
  const SearchTracksScreen({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final found = ref.watch(searchTracksProvider(text));
    final tracks = found.value ?? const <Track>[];
    final ctrl = ref.read(playerControllerProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final key = SelectionKey.searchAll.key;
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in tracks) t.id],
    );
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: Scaffold(
        appBar: SelectableAppBar(
          listKey: key,
          tracks: tracks,
          normal: CcAppBar(title: l.tracks),
        ),
        body: AsyncBody(
          value: found,
          onRetry: () => retrySearch(ref, text),
          data: (_) => ListView.builder(
            itemExtent: trackRowExtentOf(context, compact),
            itemCount: tracks.length,
            itemBuilder: (_, i) => LiveTrackRow(
              track: tracks[i],
              compact: compact,
              selection: selection,
              onTap: () => ctrl.playFromList(
                tracks,
                i,
                context: const PlayContext(PlayContextKind.search),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
