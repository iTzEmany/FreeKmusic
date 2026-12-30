import '../../../providers/follow_ops.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/text_utils.dart';
import '../../../data/db/app_database.dart' show ArtistLookup, FollowedArtist;
import '../../../data/repositories/follow_repository.dart';
import '../../../data/repositories/release_repository.dart' show RecentRelease;
import '../../../data/sort_spec.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/list_sort_providers.dart';
import '../../../providers/releases_providers.dart';
import '../../../providers/ytm_catalog_providers.dart';
import '../../../core/online/ytm_artist.dart';
import '../../theme/tokens.dart';
import '../../shell/shell_nav.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/clip_under_pinned.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/confirm.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/net_thumbnail.dart';
import '../online/artist_page_sections.dart' show thumbAt;
import '../online/artist_picker_sheet.dart' show ArtistPickerSheet;
import 'new_releases_screen.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/cc_search_field.dart';
import '../../widgets/sort_bar.dart';

/// The order of the followed rows: the muted ones stay last whatever the choice.
List<FollowedArtist> sortFollowed(List<FollowedArtist> rows, SortSpec sort) {
  int name(FollowedArtist a, FollowedArtist b) => searchFold(a.name).compareTo(searchFold(b.name));
  int chosen(FollowedArtist a, FollowedArtist b) =>
      sort.key == SortKey.followed ? a.followedAt.compareTo(b.followedAt) : name(a, b);
  return [...rows]..sort((a, b) {
    if (a.muted != b.muted) return a.muted ? 1 : -1;
    final c = chosen(a, b);
    return c == 0 ? name(a, b) : (sort.ascending ? c : -c);
  });
}

/// The artists whose new releases are checked: followed by hand and the most
/// listened (automatic), each with its bell and «Non seguire più».
class FollowedArtistsScreen extends ConsumerStatefulWidget {
  const FollowedArtistsScreen({super.key});

  @override
  ConsumerState<FollowedArtistsScreen> createState() => _FollowedArtistsScreenState();
}

class _FollowedArtistsScreenState extends ConsumerState<FollowedArtistsScreen> {
  final _search = TextEditingController();
  String _text = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Widget> _list(List<FollowedArtist> rows, List<ArtistLookup> toConfirm) {
    final sort = ref.watch(listSortProvider(ListScreen.followed));
    // Only what is already saved: no page is read to say whether there is news.
    final news = ref.watch(recentReleasesProvider(90));
    final fresh = <String, int>{};
    for (final r in news.value ?? const <RecentRelease>[]) {
      if (r.release.isNew) fresh.update(r.release.artistId, (n) => n + 1, ifAbsent: () => 1);
    }
    final pending = filterByText(toConfirm, _text, (ArtistLookup p) => [p.name]);
    final shown = sortFollowed(filterByText(rows, _text, (FollowedArtist a) => [a.name]), sort);
    return [
      SliverToBoxAdapter(
        child: SortBar(
          countLabel: context.l10n.artistsCount(shown.length),
          screen: ListScreen.followed,
          sort: sort,
          onChanged: ref.read(listSortProvider(ListScreen.followed).notifier).set,
        ),
      ),
      if (pending.isEmpty && shown.isEmpty)
        SliverToBoxAdapter(
          child: NoResultsState(
            query: _text,
            onClear: () {
              _search.clear();
              setState(() => _text = '');
            },
          ),
        ),
      SliverList.builder(
        itemCount: pending.length + shown.length,
        itemBuilder: (_, i) {
          if (i < pending.length) return _PendingRow(lookup: pending[i]);
          final artist = shown[i - pending.length];
          return _FollowedRow(artist: artist, newReleases: news.hasValue ? fresh[artist.ytmId] ?? 0 : null);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // The list still shows without the names to confirm or the news: logged, once.
    ref.listen(pendingArtistsProvider, (_, next) {
      if (next.hasError && !next.isLoading) {
        AppLog.e('pending artists failed', next.error, next.stackTrace);
      }
    });
    ref.listen(recentReleasesProvider(90), (_, next) {
      if (next.hasError && !next.isLoading) {
        AppLog.e('followed artists news failed', next.error, next.stackTrace);
      }
    });
    final followed = ref.watch(followedArtistsProvider);
    final pending =
        ref.watch(pendingArtistsProvider).value ?? const <ArtistLookup>[];
    final rows = followed.value ?? const <FollowedArtist>[];
    final followedIds = {for (final r in rows) r.ytmId};
    final toConfirm = [
      for (final p in pending)
        if (!followedIds.contains(p.ytmId)) p,
    ];
    return Scaffold(
      appBar: CcAppBar(
        contentWidth: CcDims.listWidth,
        title: l.releasesFollowedLibrary,
        actions: [
          // The page is also the way to «Controlla ora» when the shelf is hidden.
          IconButton(
            key: const ValueKey('open-new-releases'),
            tooltip: l.newReleasesTitle,
            onPressed: () =>
                ShellNav.open<void>(context, const NewReleasesScreen()),
            icon: const Icon(Icons.new_releases_outlined),
          ),
        ],
      ),
      body: PageFrame.list(
        child: CustomScrollView(
          slivers: [
            PageSearchSliver(
              child: PageSearchBar(
                controller: _search,
                name: l.releasesFollowedLibrary,
                onQuery: (v) => setState(() => _text = v),
              ),
            ),
            ...clipUnderPinned([
              ...sliverStates(
                value: followed,
                onRetry: () => ref.invalidate(followedArtistsProvider),
                isEmpty: (_) => rows.isEmpty && toConfirm.isEmpty,
                empty: () => EmptyState(
                  icon: Icons.notifications_none_rounded,
                  message: l.followedEmpty,
                  actionLabel: l.navSearch,
                  onAction: () => ShellNav.showSearch(context, ref, focus: true),
                ),
                data: (_) => _list(rows, toConfirm),
              ),
              SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _FollowedRow extends ConsumerWidget {
  const _FollowedRow({required this.artist, required this.newReleases});

  final FollowedArtist artist;

  /// Saved releases not opened yet; null while they are not read.
  final int? newReleases;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final ops = ref.read(followOpsProvider);
    // Never checked: nothing is known about its releases yet.
    final news = artist.notFound || artist.lastCheckedAt == null ? null : newReleases;
    return ListTile(
      key: ValueKey('followed-${artist.ytmId}'),
      leading: NetThumbnail(
        url: thumbAt(context, artist.thumbUrl, CcDims.rowCover),
        width: CcDims.rowCover,
        height: CcDims.rowCover,
        icon: Icons.person_rounded,
        circle: true,
      ),
      title: Text(artist.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: !artist.notFound && !artist.isAuto && news == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (artist.notFound) ...[
                  Text(l.followedNotFound, style: TextStyle(color: cc.error)),
                  // Under the text, not beside the bell: at 200 % the row has no room for both.
                  TextButton(
                    key: ValueKey('retry-${artist.ytmId}'),
                    onPressed: () => ops.retry(artist.ytmId),
                    child: Text(l.followedRetry),
                  ),
                ] else if (artist.isAuto)
                  Text(l.followedTopListened, style: TextStyle(color: cc.textMuted)),
                if (news != null)
                  Text(
                    news == 0 ? l.followedNoNews : l.followedNewReleases(news),
                    style: TextStyle(color: news == 0 ? cc.textMuted : cc.accentText),
                  ),
              ],
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: ValueKey('mute-${artist.ytmId}'),
            tooltip: artist.muted ? l.followUnmute : l.followMute,
            onPressed: () => ops.setMuted(artist.ytmId, !artist.muted),
            icon: Icon(
              artist.muted
                  ? Icons.notifications_off_outlined
                  : Icons.notifications_none_rounded,
            ),
          ),
          IconButton(
            key: ValueKey('unfollow-${artist.ytmId}'),
            tooltip: l.followStop,
            onPressed: () async {
              final ok = await showConfirm(
                context,
                title: l.followStopTitle(artist.name),
                body: l.followStopBody,
                confirmLabel: l.followStop,
                destructive: true,
              );
              if (ok) await ops.unfollow(artist.ytmId);
            },
            icon: const Icon(Icons.person_remove_outlined),
          ),
        ],
      ),
    );
  }
}

/// A most-listened name with several matching artists: the user picks one.
class _PendingRow extends ConsumerWidget {
  const _PendingRow({required this.lookup});

  final ArtistLookup lookup;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final List<YtmArtistRef> found;
    try {
      found = await ref
          .read(ytmCatalogProvider)
          .searchArtists(lookup.name, ref.read(ytmLanguageProvider));
    } on Object catch (e) {
      AppLog.w('artist lookup failed ($e)');
      if (!context.mounted) return;
      showMsg(context, l.loadFailed);
      return;
    }
    if (!context.mounted || found.isEmpty) return;
    final chosen = await showCcSheet<YtmArtistRef>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => ArtistPickerSheet(artists: found.take(5).toList()),
    );
    if (chosen == null) return;
    await ref.read(followOpsProvider).followPicked(lookup.artistKey, lookup.name, chosen);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    return ListTile(
      key: ValueKey('pending-${lookup.artistKey}'),
      leading: const CircleAvatar(child: Icon(Icons.help_outline_rounded)),
      title: Text(lookup.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(l.followedToConfirm, style: TextStyle(color: cc.accentText)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => unawaited(_pick(context, ref)),
    );
  }
}
