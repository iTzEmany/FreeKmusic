
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/selection_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/library_search_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/settings_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart' show RowsLoading;
import '../../widgets/error_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/selection_bar.dart';
import '../../widgets/track_row.dart';
import '../../widgets/track_row_selection.dart';
import 'search_section_screen.dart';
import 'search_tracks_screen.dart';

/// The lens: everything saved that matches, grouped (Brani, Album, Artisti,
/// Playlist, Generi, Podcast, Radio); moved from Search (D-355).
class LibraryResults extends ConsumerWidget {
  const LibraryResults({
    super.key,
    required this.text,
    required this.onOnline,
    this.onOpened,
  });

  final String text;
  final VoidCallback onOnline;

  /// A result row was tapped (not a header, a button or the empty message).
  final VoidCallback? onOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final res = ref.watch(libraryResultsProvider((text: text, whole: false)));
    final pending = ref.watch(libraryResultsPendingProvider(text));
    final found = ref.watch(searchTracksProvider(text));
    final ctrl = ref.read(playerControllerProvider);
    final compact = ref.watch(settingsProvider.select((s) => s.compactMode));
    final extent = trackRowExtentOf(context, compact);
    final key = SelectionKey.search.key;
    final selection = RowSelection(
      listKey: key,
      visibleIds: [for (final t in res.tracks) t.id],
    );

    final results = ListView(
      children: [
        if (pending)
          SizedBox(height: extent * 6, child: const RowsLoading())
        else if (res.isEmpty && found.hasError)
          LoadError(
            found.error!,
            found.stackTrace!,
            message: l.libraryReadFailed,
            onRetry: () => retrySearch(ref, text),
          )
        else if (res.isEmpty)
          Padding(
            padding: const EdgeInsets.all(CcDims.margin),
            child: Text(
              l.searchEmptyLibrary,
              style: theme.bodyMedium?.copyWith(color: cc.textMuted),
            ),
          )
        else ...[
          if (res.tracks.isNotEmpty) ...[
            SectionHeader(
              l.tracks,
              count: '${res.trackTotal}',
              actionLabel: l.showAll,
              actionSemantics: l.showAllOf(l.tracks),
              onAction: () => ShellNav.open<void>(
                context,
                SearchTracksScreen(text: text),
              ),
            ),
            for (var i = 0; i < res.tracks.length; i++)
              SizedBox(
                key: ValueKey(res.tracks[i].id),
                height: extent,
                child: LiveTrackRow(
                  track: res.tracks[i],
                  highlight: text,
                  compact: compact,
                  selection: selection,
                  // The queue is every match, not just the rows shown.
                  onTap: () {
                    onOpened?.call();
                    ctrl.playFromList(
                      ref.read(searchTracksProvider(text)).value ?? res.tracks,
                      i,
                      context: const PlayContext(PlayContextKind.search),
                    );
                  },
                ),
              ),
          ],
          for (final kind in SearchSectionKind.values)
            ...searchSectionPreview(context, ref, kind, res, text: text, onOpened: onOpened),
          if (res.credited.isNotEmpty) ...[
            SectionHeader(l.creditsInCredits),
            for (var i = 0; i < res.credited.length; i++)
              SizedBox(
                key: ValueKey('credited-${res.credited[i].id}'),
                height: extent,
                child: LiveTrackRow(
                  track: res.credited[i],
                  highlight: text,
                  compact: compact,
                  onTap: () {
                    onOpened?.call();
                    ctrl.playFromList(
                      res.credited,
                      i,
                      context: const PlayContext(PlayContextKind.search),
                    );
                  },
                ),
              ),
          ],
        ],
        if (kEnableYoutube && text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CcDims.margin,
              CcDims.gap16,
              CcDims.margin,
              CcDims.gap24,
            ),
            child: OutlinedButton.icon(
              onPressed: onOnline,
              icon: const Icon(Icons.smart_display_outlined),
              label: Text(
                l.searchOnline(text),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
    return SelectionScope(
      listKey: key,
      visibleIds: selection.visibleIds,
      child: Column(
        children: [
          SelectionBarSlot(
            listKey: key,
            tracks: res.tracks,
            belowStatusBar: false,
          ),
          Expanded(child: results),
        ],
      ),
    );
  }
}
