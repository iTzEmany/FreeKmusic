import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/repositories/follow_repository.dart' show ArtistProfile;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/artist_merge_providers.dart';
import '../../../core/online/ytm_artist.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/show_msg.dart';
import '../online/artist_page_screen.dart';
import '../online/merged_profiles.dart';
import 'merged_artist_tile.dart';
import '../../widgets/async_body.dart';

/// Settings → «Artisti uniti»: the merged groups with «Separa», and the pairs
/// marked «diversi» with «Rimuovi». Names come from what is stored locally (followed artists, lookups); no request.
class MergedArtistsScreen extends ConsumerWidget {
  const MergedArtistsScreen({super.key});

  Future<void> _change(BuildContext context, WidgetRef ref, Future<void> Function() change) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.loadFailed;
    try {
      await change();
    } on Object catch (e, st) {
      AppLog.w('merged artists change failed', e, st);
      showMsgOn(messenger, failed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final foundGroups = ref.watch(mergedGroupsProvider);
    final foundPairs = ref.watch(notSamePairsProvider);
    final groups = foundGroups.value ?? const <List<String>>[];
    final pairs = foundPairs.value ?? const <(String, String)>[];
    // Names and dates only decorate the rows: a failure is logged, the list stays.
    ref.listen(artistProfilesProvider, (_, next) {
      if (next.hasError && !next.isLoading) AppLog.w('merged names failed', next.error, next.stackTrace);
    });
    ref.listen(mergedAtProvider, (_, next) {
      if (next.hasError && !next.isLoading) AppLog.w('merge dates failed', next.error, next.stackTrace);
    });
    final profiles = ref.watch(artistProfilesProvider).value ?? const <String, ArtistProfile>{};
    final mergedAt = ref.watch(mergedAtProvider).value ?? const <String, int>{};
    final names = {for (final e in profiles.entries) e.key: e.value.name};
    // A merged profile with no name known locally reads as «Altro profilo di <main>»; never the raw id (D-1053).
    final mainOf = {for (final g in groups) for (final id in g.skip(1)) id: g.first};
    String name(String id) {
      final known = names[id];
      if (known != null) return known;
      final main = names[mainOf[id]];
      return main == null ? l.artistUnknownProfile : l.artistOtherProfileOf(main);
    }
    void open(String id) =>
        ShellNav.open<void>(context, ArtistPageScreen(artist: YtmArtistRef(id: id, name: names[id] ?? names[mainOf[id]] ?? '')));
    final ops = ref.read(artistMergeOpsProvider);
    final theme = Theme.of(context).textTheme;
    Widget header(String text) => SectionHeader(text);
    return Scaffold(
      appBar: CcAppBar(compactTitle: true, title: l.settingsMergedArtists),
      body: AsyncBody(
        value: foundGroups,
        onRetry: () => ref.invalidate(mergedGroupsProvider),
        data: (_) => AsyncBody(
          value: foundPairs,
          onRetry: () => ref.invalidate(notSamePairsProvider),
          data: (_) => groups.isEmpty && pairs.isEmpty
          ? EmptyState(
              key: const ValueKey('merged-empty'),
              icon: Icons.people_outline,
              message: l.mergedArtistsEmpty,
              help: l.mergedArtistsEmptyHelp,
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
              children: [
                for (final g in groups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.gap8, 0),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name(g.first), style: theme.titleSmall),
                          Text(l.mergedProfilesCount(g.length), style: theme.bodySmall),
                        ]),
                      ),
                      TextButton(
                        key: ValueKey('split-all-${g.first}'),
                        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                        onPressed: () => _change(context, ref, () => ops.dissolve(g.first)),
                        child: Text(l.mergedArtistsSplitAll),
                      ),
                    ]),
                  ),
                  for (final id in g)
                    MergedArtistTile(
                      key: ValueKey('group-row-$id'),
                      name: name(id),
                      profile: profiles[id],
                      isMain: id == g.first,
                      mergedAt: mergedAt[id],
                      onTap: () => open(id),
                      separateKey: ValueKey('separate-$id'),
                      onSeparate: id == g.first ? null : () => separateProfile(context, ref, id),
                    ),
                ],
                if (pairs.isNotEmpty) header(l.notSameTitle),
                for (final (a, b) in pairs)
                  ListTile(
                    key: ValueKey('pair-$a-$b'),
                    minTileHeight: 56,
                    title: Text(name(a)),
                    subtitle: Text(name(b)),
                    trailing: TextButton(
                      key: ValueKey('unmark-$a-$b'),
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () => _change(context, ref, () => ops.unmarkNotSame(a, b)),
                      child: Text(l.notSameRemove),
                    ),
                  ),
              ],
            ),
        ),
      ),
    );
  }
}
