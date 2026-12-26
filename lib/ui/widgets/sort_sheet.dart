import 'package:material_ui/material_ui.dart';

import '../../data/sort_spec.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../theme/tokens.dart';
import 'cc_sheet.dart';
import 'segmented_blocks.dart';

/// Name of a criterion on [screen]; null = an open playlist.
String sortKeyName(AppLocalizations l, SortKey key, ListScreen? screen) => switch (key) {
  SortKey.personal => switch (screen) {
    null => l.sortPersonal,
    ListScreen.radios => l.sortMyOrder,
    _ => l.sortDefault,
  },
  SortKey.title => switch (screen) {
    ListScreen.artists || ListScreen.followed || ListScreen.genres || ListScreen.podcasts || ListScreen.radios => l.sortName,
    _ => l.sortTitle,
  },
  SortKey.artist => l.sortArtist,
  SortKey.album => screen == ListScreen.likedEpisodes ? l.podcastsTitle : l.sortAlbum,
  SortKey.year => l.sortYear,
  SortKey.added => l.sortAddedDate,
  SortKey.recent => l.sortLastPlayed,
  SortKey.plays => l.sortMostPlayed,
  SortKey.duration => l.sortDuration,
  SortKey.trackCount => l.sortTrackCount,
  SortKey.albumCount => l.sortAlbumCount,
  SortKey.favorited => screen == ListScreen.likedEpisodes ? l.sortHeartDate : l.sortFavorited,
  SortKey.followed => l.sortFollowed,
  SortKey.lastEpisode => l.sortLastEpisode,
  SortKey.toListen => l.sortToListen,
  SortKey.published => l.sortEpisodeDate,
};

/// A direction in words, as fits the criterion.
String sortDirectionName(AppLocalizations l, SortKey key, bool ascending) => switch (key) {
  SortKey.personal => ascending ? l.sortAscending : l.sortDescending,
  SortKey.title || SortKey.artist || SortKey.album => ascending ? l.sortAtoZ : l.sortZtoA,
  SortKey.year ||
  SortKey.added ||
  SortKey.recent ||
  SortKey.favorited ||
  SortKey.followed ||
  SortKey.published ||
  SortKey.lastEpisode => ascending ? l.sortOldestFirst : l.sortNewestFirst,
  SortKey.plays || SortKey.duration || SortKey.trackCount || SortKey.albumCount || SortKey.toListen =>
    ascending ? l.sortLowestFirst : l.sortHighestFirst,
};

/// Track lists, and an open playlist (null), start year and duration from the top.
bool _forTracks(ListScreen? screen) => const [
  null,
  ListScreen.tracks,
  ListScreen.downloaded,
  ListScreen.genre,
  ListScreen.favorites,
].contains(screen);

/// [key] in the direction it starts with on [screen].
SortSpec _startingSpec(SortKey key, ListScreen? screen) =>
    _forTracks(screen) ? SortSpec.tracks(key) : SortSpec(key, key.ascendingByDefault);

/// The order as written on screen: «Titolo A-Z» always says its direction, the
/// others only when it is not the starting one («Anno, prima i più recenti»).
String sortSpecName(AppLocalizations l, SortSpec spec, ListScreen? screen) {
  final name = sortKeyName(l, spec.key, screen);
  if (spec.key == SortKey.personal) return name;
  final direction = sortDirectionName(l, spec.key, spec.ascending);
  return switch (spec.key) {
    SortKey.title || SortKey.artist || SortKey.album => '$name $direction',
    _ when spec == _startingSpec(spec.key, screen) => name,
    _ => '$name, ${direction[0].toLowerCase()}${direction.substring(1)}',
  };
}

/// The one «Ordina per» sheet: the criteria of [screen] (null = an open
/// playlist), then the direction. Another criterion is reported with its own
/// direction and closes; the selected one again flips it and closes; the
/// direction switch reports and stays open.
Future<void> showSortSheet({
  required BuildContext context,
  ListScreen? screen,
  required SortSpec selected,
  required ValueChanged<SortSpec> onChanged,
}) {
  final l = context.l10n;
  var current = selected;
  final isDialog = ccSheetIsDialog(context);
  return showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    // Own handle: the built-in one leaves 22 dp above the title, the mockup 12.
    showDragHandle: false,
    barrierLabel: l.close,
    builder: (sheet) {
      final cc = sheet.cc;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.85),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: true,
          label: l.sortBy,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isDialog)
                  Container(
                    key: const ValueKey('sort-grab'),
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(top: CcDims.gap12, bottom: CcDims.gap8),
                    decoration: BoxDecoration(color: cc.surface3, borderRadius: BorderRadius.circular(CcDims.gap2)),
                  ),
                Flexible(
                  child: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (_, setState) {
                  // An order with no direction («Ordine personale») turns the switch off (D-410).
                  final hasDirection = current.key != SortKey.personal;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(CcDims.margin, isDialog ? CcDims.gap16 : CcDims.gap4, CcDims.margin, CcDims.gap6),
                          child: Text(
                            l.sortBy,
                            style: Theme.of(sheet).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      for (final key in screen?.keys ?? ListScreen.tracks.keys)
                        ListTile(
                          key: ValueKey(key),
                          minTileHeight: 48,
                          horizontalTitleGap: CcDims.gap12,
                          leading: Icon(
                            key == current.key
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: key == current.key ? cc.accent : cc.textMuted,
                          ),
                          title: Text(sortKeyName(l, key, screen)),
                          selected: key == current.key,
                          selectedColor: cc.text,
                          onTap: () {
                            Navigator.of(sheet).pop();
                            if (key != current.key) {
                              onChanged(_startingSpec(key, screen));
                            } else if (hasDirection) {
                              onChanged(SortSpec(key, !current.ascending));
                            }
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap8, CcDims.margin, CcDims.gap24),
                        child: Semantics(
                          enabled: hasDirection,
                          container: true,
                          child: IgnorePointer(
                            key: const ValueKey('sort-direction'),
                            ignoring: !hasDirection,
                            child: Opacity(
                              opacity: hasDirection ? 1 : 0.4,
                              child: ExcludeSemantics(
                                excluding: !hasDirection,
                                child: SegmentedBlocks<bool>(
                                  track: true,
                                  items: [
                                    for (final asc in const [true, false])
                                      BlockItem(value: asc, label: sortDirectionName(l, current.key, asc)),
                                  ],
                                  selected: current.ascending,
                                  onChanged: (asc) {
                                    setState(() => current = SortSpec(current.key, asc));
                                    onChanged(current);
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
