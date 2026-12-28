import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/genres/genre_table.dart' show genreOfStyle;
import '../../../data/repositories/library_search.dart';
import '../../../data/repositories/radio_repository.dart' show SavedRadioStation;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_search_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/artist_avatar.dart';
import '../../widgets/async_body.dart' show RowsLoading;
import '../../widgets/card_shelf.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/match_text.dart';
import '../../widgets/playlist_cover.dart';
import '../../widgets/section_header.dart';
import '../../widgets/smart_cover.dart';
import 'album_detail_screen.dart';
import 'artist_screen.dart';
import '../online/artist_picker_sheet.dart';
import '../playlists/playlist_detail_screen.dart';
import '../podcast/podcast_detail_screen.dart';
import '../radio/radio_actions.dart';
import '../radio/radio_station_row.dart';
import '../radio/radio_station_sheet.dart';
import '../search/genre_screen.dart';
import '../smart/smart_playlist_screen.dart';
import '../../widgets/cc_app_bar.dart';

/// The groups of the lens after the tracks, in the order shown.
enum SearchSectionKind { albums, artists, playlists, genres, podcasts, radios }

String searchSectionTitle(BuildContext context, SearchSectionKind kind) {
  final l = context.l10n;
  return switch (kind) {
    SearchSectionKind.albums => l.albums,
    SearchSectionKind.artists => l.artists,
    SearchSectionKind.playlists => l.navPlaylists,
    SearchSectionKind.genres => l.genresTitle,
    SearchSectionKind.podcasts => l.podcastsTitle,
    SearchSectionKind.radios => l.radioTitle,
  };
}

/// What [searchLibrary] found of one kind, and how many matched in all.
(int shown, int total) searchSectionCount(
  SearchSectionKind kind,
  LibrarySearchResults res,
) => switch (kind) {
  SearchSectionKind.albums => (res.albums.length, res.albumTotal),
  SearchSectionKind.artists => (res.artists.length, res.artistTotal),
  SearchSectionKind.playlists => (res.playlists.length + res.smart.length, res.playlistTotal),
  SearchSectionKind.genres => (res.genres.length, res.genreTotal),
  SearchSectionKind.podcasts => (res.podcasts.length, res.podcastTotal),
  SearchSectionKind.radios => (res.radios.length, res.radioTotal),
};

/// One found thing with a picture, drawn as a row or as a shelf card.
class _Hit {
  const _Hit(this.id, this.cover, this.title, this.subtitle, this.open, {this.trailing, this.cardSubtitle});

  final String id, title;
  final String? subtitle;

  /// Shorter line under a shelf card, when the row's one does not fit.
  final String? cardSubtitle;
  final Widget Function(double size) cover;
  final Widget Function() open;
  final Widget? trailing;
}

List<_Hit> _hits(BuildContext context, SearchSectionKind kind, LibrarySearchResults res) {
  final l = context.l10n;
  return switch (kind) {
    SearchSectionKind.albums => [
      for (final a in res.albums)
        _Hit(
          'album-${a.albumKey}',
          (s) => CoverImage(coverKey: a.coverKey, size: s, radius: s > CcDims.rowCover ? CcDims.rGrid : CcDims.rList),
          a.title ?? l.unknownAlbum,
          a.artist ?? l.unknownArtist,
          () => AlbumDetailScreen(album: a),
        ),
    ],
    SearchSectionKind.artists => [
      for (final a in res.artists)
        _Hit(
          'artist-${a.key}',
          (s) => ArtistAvatar(name: a.name, size: s, coverKey: a.coverKey, artistKey: a.key),
          a.name ?? l.unknownArtist,
          [l.albumsCount(a.albumCount), l.tracksCount(a.trackCount)].join(', '),
          () => ArtistDetailScreen(artist: a),
          cardSubtitle: l.kindArtist,
          trailing: kEnableYoutube && a.name != null ? _YtmArtistButton(name: a.name!, id: a.key) : null,
        ),
    ],
    SearchSectionKind.playlists => [
      for (final p in res.playlists)
        _Hit(
          'playlist-${p.playlist.id}',
          (s) => PlaylistCover(size: s, coverKeys: playlistCoverKeys(p.playlist.coverKey, [p.autoCoverKey])),
          l.playlistLabel(p.playlist.name),
          l.playlistCountLabel(p.trackCount),
          () => PlaylistDetailScreen(playlist: p.playlist),
        ),
      for (final x in res.smart)
        _Hit(
          'smart-${x.id}',
          (s) => SmartCover(size: s),
          l.playlistLabel(x.name),
          l.smartPlaylistLabel,
          () => SmartPlaylistScreen(id: x.id),
        ),
    ],
    SearchSectionKind.genres => [
      for (final g in res.genres)
        _Hit(
          'genre-${g.name}',
          (s) => SizedBox.square(dimension: s, child: const Icon(Icons.music_note_rounded)),
          g.name,
          l.tracksCount(g.trackCount),
          () {
            final id = g.id!;
            return id.contains('.') ? GenreScreen(genre: genreOfStyle(id), style: id) : GenreScreen(genre: id);
          },
        ),
    ],
    SearchSectionKind.podcasts => [
      for (final p in res.podcasts)
        _Hit(
          'podcast-${p.podcast.id}',
          (s) => CoverImage(coverKey: p.podcast.coverKey, size: s, radius: s > CcDims.rowCover ? CcDims.rGrid : CcDims.rList),
          p.podcast.title,
          p.toListen > 0 ? l.podcastToListen(p.toListen) : l.podcastSubscribedLabel,
          () => PodcastDetailScreen(podcastId: p.podcast.id),
        ),
    ],
    // Stations are played, not opened: they keep the Radio screen's own row.
    SearchSectionKind.radios => const [],
  };
}

void _openHit(BuildContext context, _Hit hit, VoidCallback? onOpened) {
  onOpened?.call();
  ShellNav.open<void>(context, hit.open());
}

/// One result row: 48 leading, a line of title and one of subtitle.
class SearchResultRow extends StatelessWidget {
  const SearchResultRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final Widget leading;
  final String title, subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(width: CcDims.margin),
            leading,
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyLarge,
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyMedium,
                  ),
                ],
              ),
            ),
            ?trailing,
            SizedBox(width: trailing == null ? CcDims.margin : 4),
          ],
        ),
      ),
    );
  }
}

List<Widget> _radioRows(BuildContext context, WidgetRef ref, LibrarySearchResults res, VoidCallback? onOpened,
    {String? highlight}) {
  final stations = [for (final r in res.radios) r.toStation()];
  return [
    for (var i = 0; i < stations.length; i++)
      RadioStationRow(
        key: ValueKey('radio-${stations[i].id}'),
        station: stations[i],
        highlight: highlight,
        unreachable: res.radios[i].unreachable,
        onTap: () {
          onOpened?.call();
          playRadioList(context, ref, stations, i, context.l10n.radioMine);
        },
        onMore: () => RadioStationSheet.show(context, stations[i]),
      ),
  ];
}

/// The rows of [kind] in [res], for «Tutti».
List<Widget> searchSectionRows(
  BuildContext context,
  WidgetRef ref,
  SearchSectionKind kind,
  LibrarySearchResults res, {
  VoidCallback? onOpened,
}) => kind == SearchSectionKind.radios
    ? _radioRows(context, ref, res, onOpened)
    : [
        for (final hit in _hits(context, kind, res))
          SearchResultRow(
            key: ValueKey(hit.id),
            leading: hit.cover(CcDims.rowCover),
            title: hit.title,
            subtitle: hit.subtitle ?? '',
            onTap: () => _openHit(context, hit, onOpened),
            trailing: hit.trailing,
          ),
      ];

/// One group of the lens: header with the total and «Tutti», then a shelf of
/// cards, the genres as chips or the stations as rows.
List<Widget> searchSectionPreview(
  BuildContext context,
  WidgetRef ref,
  SearchSectionKind kind,
  LibrarySearchResults res, {
  required String text,
  VoidCallback? onOpened, // a result was tapped (the Library saves its search)
}) {
  final (shown, total) = searchSectionCount(kind, res);
  if (shown == 0) return const [];
  final title = searchSectionTitle(context, kind);
  final all = context.l10n.showAll;
  void showWhole() => ShellNav.open<void>(context, SearchSectionScreen(text: text, kind: kind));
  final spokenAll = context.l10n.showAllOf(title);
  final header =
      SectionHeader(title, count: '$total', actionLabel: all, actionSemantics: spokenAll, onAction: showWhole);
  switch (kind) {
    case SearchSectionKind.radios:
      return [header, ..._radioRows(context, ref, res, onOpened, highlight: text)];
    case SearchSectionKind.genres:
      return [
        header,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
          child: Wrap(
            spacing: CcDims.gap8,
            children: [
              for (final hit in _hits(context, kind, res))
                ActionChip(label: MatchText(hit.title, text), onPressed: () => _openHit(context, hit, onOpened)),
            ],
          ),
        ),
      ];
    case SearchSectionKind.albums || SearchSectionKind.artists || SearchSectionKind.playlists || SearchSectionKind.podcasts:
      final hits = _hits(context, kind, res);
      return [
        CardShelf(
          title: title,
          count: '$total',
          actionLabel: all,
          actionSemantics: spokenAll,
          highlight: text,
          onAction: showWhole,
          itemCount: hits.length,
          itemBuilder: (context, i) => ShelfCard(
            key: ValueKey(hits[i].id),
            cover: hits[i].cover(CcDims.shelfCard),
            title: hits[i].title,
            subtitle: hits[i].cardSubtitle ?? hits[i].subtitle,
            onTap: () => _openHit(context, hits[i], onOpened),
          ),
        ),
      ];
  }
}

/// «Su YouTube Music» for a library artist.
class _YtmArtistButton extends ConsumerWidget {
  const _YtmArtistButton({required this.name, required this.id});

  final String name, id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    key: ValueKey('ytm-$id'),
    tooltip: context.l10n.ytmOnYoutubeMusic,
    icon: Icon(Icons.smart_display_rounded, color: context.cc.accentSoft),
    onPressed: () => openYtmArtist(
      context,
      ref,
      name,
      open: (page) => ShellNav.open<void>(context, page),
    ),
  );
}

/// «Tutti» of one group: the whole list for the same text as the preview.
class SearchSectionScreen extends ConsumerWidget {
  const SearchSectionScreen({
    super.key,
    required this.text,
    required this.kind,
  });

  final String text;
  final SearchSectionKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(libraryResultsProvider((text: text, whole: true)));
    final rows = searchSectionRows(context, ref, kind, res);
    return Scaffold(
      appBar: CcAppBar(title: searchSectionTitle(context, kind)),
      body: rows.isEmpty
          ? (ref.watch(libraryResultsPendingProvider(text))
                ? const RowsLoading()
                : EmptyState(icon: Icons.search_off_rounded, message: context.l10n.noResults))
          : ListView.builder(
              itemCount: rows.length + 1,
              itemBuilder: (_, i) =>
                  i < rows.length ? rows[i] : SizedBox(height: 24 + context.dockInset),
            ),
    );
  }
}
