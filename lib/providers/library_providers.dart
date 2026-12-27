import '../core/text_utils.dart';
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;


import '../core/app_log.dart';
import '../core/platform.dart';
import '../core/import_row.dart' show LibraryEntryLite;
import '../data/sort_spec.dart';
import '../data/library/track_matcher.dart' show LibraryIndex;
import '../data/db/app_database.dart';
import '../data/repositories/home_sections.dart';
import '../data/repositories/library_entries.dart';
import '../data/repositories/library_queries.dart';
import '../data/repositories/smart_search.dart';
import '../data/repositories/track_kinds.dart' show LibraryFilter;
import '../data/repositories/track_repository.dart';
import '../services/covers/cover_store.dart';
import '../services/covers/cover_thumbnails.dart';
import '../services/scanner/library_scanner.dart';
import '../services/files/media_publisher.dart' show installTagged;
import '../services/tags/audio_metadata_tag_reader.dart';
import '../services/tags/metadata_god_tag_writer.dart';
import '../services/tags/safe_tag_writer.dart';
import '../services/tags/tag_backups.dart';
import '../core/tags/tag_reader.dart';
import '../services/tags/tag_writer.dart';
import '../data/rules/rule_parser.dart';
import '../services/library/track_editor.dart';
import '../services/library/track_file_sync.dart';
import '../core/paths.dart';
import 'database_providers.dart';
import 'playlist_delete_providers.dart';
import 'smart_playlist_providers.dart';
import 'genre_list_providers.dart';
import 'list_sort_providers.dart';
import 'settings_providers.dart';
import 'youtube_providers.dart' show downloadIndexProvider;
import 'cache_for.dart';

final tagReaderProvider = Provider<TagReader>(
  (ref) => const AudioMetadataTagReader(),
);

/// Resolved once in `main` (and overridden in tests): synchronous everywhere.
final coversDirProvider = Provider<Directory>(
  (ref) => throw UnimplementedError('coversDirProvider not overridden'),
);

final coverStoreProvider = Provider<CoverStore>((ref) {
  final dir = ref.watch(coversDirProvider);
  return CoverStore(dir, thumbnails: encodeCoverThumbnail);
});

final libraryScannerProvider = Provider<LibraryScanner>(
  (ref) => LibraryScanner(
    ref.watch(tagReaderProvider),
    ref.watch(trackWriteRepositoryProvider),
    ref.watch(coverStoreProvider),
    coverRows: ref.watch(coverRowsRepositoryProvider),
  ),
);

class TrackQuery {
  const TrackQuery({
    this.text = '',
    this.sort = SortSpec.personal,
    this.favoritesOnly = false,
    this.filter = LibraryFilter.all,
  });

  final String text;
  final SortSpec sort;
  final bool favoritesOnly;
  final LibraryFilter filter;

  TrackQuery copyWith({String? text, SortSpec? sort, bool? favoritesOnly, LibraryFilter? filter}) =>
      TrackQuery(
        text: text ?? this.text,
        sort: sort ?? this.sort,
        favoritesOnly: favoritesOnly ?? this.favoritesOnly,
        filter: filter ?? this.filter,
      );

  @override
  bool operator ==(Object other) =>
      other is TrackQuery &&
      other.text == text &&
      other.sort == sort &&
      other.favoritesOnly == favoritesOnly &&
      other.filter == filter;

  @override
  int get hashCode => Object.hash(text, sort, favoritesOnly, filter);
}

Iterable<String?> trackSearchFields(Track t) => [t.title, t.artist, t.album];

/// [all] filtered by [text] (accents ignored, D-500). A big list gets its
/// search texts made in another isolate at the first key, not on the UI thread.
Future<List<Track>> searchTracks(List<Track> all, String text) async {
  if (text.trim().isEmpty) return all;
  if (all.length > 2000) {
    try {
      await primeHaystacks(all, trackSearchFields);
    } on Object catch (e, st) {
      AppLog.w('search prime failed', e, st);
    }
  }
  return filterByText(all, text, trackSearchFields);
}

final _failedPlain = Expando<Set<Object>>();

/// The plain list under a public provider. A plain list that failed is kept by
/// Riverpod, so Retry (`ref.invalidate(public)`) would re-read the same error:
/// the next read after a failure starts the plain provider again.
Future<List<Track>> readPlainList(
  Ref ref,
  StreamProvider<List<Track>> plain,
) async {
  final failed = _failedPlain[ref.container] ??= {};
  if (failed.remove(plain)) ref.invalidate(plain);
  try {
    return await ref.watch(plain.future);
  } catch (_) {
    failed.add(plain);
    rethrow;
  }
}

// The list without text, as read from the database; the text is filtered on
// top of it in Dart and without accents (D-500), so it stays cached while typing.
final _plainTracksProvider = StreamProvider.autoDispose.family<List<Track>, TrackQuery>(
  (ref, q) => ref
      .watch(trackRepositoryProvider)
      .watchTracks(sort: q.sort, favoritesOnly: q.favoritesOnly, filter: q.filter),
);

final tracksProvider = StreamProvider.autoDispose.family<List<Track>, TrackQuery>((ref, q) async* {
  final all = await readPlainList(ref, _plainTracksProvider(q.copyWith(text: '')));
  yield await searchTracks(all, q.text);
});

/// Id of the library folder that is a download location itself (null when none);
/// tests override it. Read only: it never adds a folder.
final downloadFolderIdProvider = FutureProvider<int?>((ref) async {
  // Watch the derived id only: a folders emission that leaves it unchanged
  // (each download touches folders) must not restart the downloaded list.
  final paths = (await ref.watch(downloadRootsProvider.future)).toSet();
  return ref.watch(
    foldersProvider.selectAsync((f) => f.where((x) => paths.contains(x.path)).firstOrNull?.id),
  );
});

/// Every place downloads have lived: `<Music>/FreeKmusic` and, on Android, the
/// 1.5.1 app folder. Desktop 1.5.1 downloads sat in the first library folder:
/// those are found through the download index.
final downloadRootsProvider = FutureProvider<List<String>>((ref) async => [
      (await resolveDefaultFolders(create: false)).downloads,
      if (await androidAppMusicDir() case final a?) p.join(a, 'Music'),
    ]);

typedef _DownloadScope = ({int? folderId, List<String> prefixes, Set<String> paths});

final _downloadScopeProvider = FutureProvider<_DownloadScope>((ref) async {
  // Watch first, await after: a Ref is dead once the provider is disposed mid-await.
  final index = ref.watch(downloadIndexProvider.future);
  final folderId = ref.watch(downloadFolderIdProvider.future);
  final roots = ref.watch(downloadRootsProvider.future);
  return (
    folderId: await folderId,
    // With a trailing separator, so `FreeKmusic` does not match `FreeKmusic2`.
    prefixes: [for (final r in await roots) r.endsWith(p.separator) ? r : r + p.separator],
    paths: (await index).paths.toSet(),
  );
});

final _plainDownloadedProvider =
    StreamProvider.autoDispose.family<List<Track>, TrackQuery>((ref, q) async* {
  final repo = ref.watch(trackRepositoryProvider);
  final s = await ref.watch(_downloadScopeProvider.future);
  yield* repo
      .watchDownloadedWithoutPlaylist(folderId: s.folderId, prefixes: s.prefixes, paths: s.paths, sort: q.sort);
});

/// Downloaded tracks that are in no playlist (D-485).
final downloadedNoPlaylistProvider =
    StreamProvider.autoDispose.family<List<Track>, TrackQuery>((ref, q) async* {
  final all = await readPlainList(ref, _plainDownloadedProvider(q.copyWith(text: '')));
  yield await searchTracks(all, q.text);
});

/// How many [downloadedNoPlaylistProvider] lists, counted by the database.
final downloadedNoPlaylistCountProvider = StreamProvider.autoDispose<int>((ref) async* {
  final repo = ref.watch(trackRepositoryProvider);
  final s = await ref.watch(_downloadScopeProvider.future);
  yield* repo
      .watchDownloadedWithoutPlaylistCount(folderId: s.folderId, prefixes: s.prefixes, paths: s.paths);
});

/// The one definition of the library numbers (Home, Libreria, Impostazioni): listed tracks, hidden ones, hours.
final libraryCountsProvider = StreamProvider<LibraryCounts>(
  (ref) => ref.watch(trackRepositoryProvider).watchCounts(),
);

/// All listed tracks, whatever the Library search says (hidden ones excluded, see [libraryCountsProvider]).
final trackCountProvider = Provider<AsyncValue<int>>(
  (ref) => ref.watch(libraryCountsProvider.select((c) => c.whenData((v) => v.visible))),
);

/// Favourites, whatever the Favourites search says.
final favoriteCountProvider = StreamProvider<int>(
  (ref) => ref.watch(trackRepositoryProvider).watchCount(favoritesOnly: true),
);

/// The filter each filtered list was read under: a failed source keeps its last list, which is
/// shown only as the answer to its own filter.
final _readUnder = Expando<LibraryFilter>();
final _loggedStale = Expando<bool>();

/// Library rows for a (screen, order; null screen = everything): sorted once and kept. [filtered]: the Album and Artisti
/// screens apply their own filter; the Library buttons never do.
final libraryEntriesProvider = Provider.family<
  AsyncValue<List<LibraryEntry>>,
  (ListScreen?, SortKey, bool, bool)
>((ref, key) {
  final (screen, sort, ascending, filtered) = key;
  bool has(ListScreen s) => screen == null || screen == s;
  final playlists = has(ListScreen.playlists) ? ref.watch(playlistsProvider) : null;
  final smart = has(ListScreen.playlists) ? ref.watch(smartPlaylistsProvider) : null;
  final albums = has(ListScreen.albums) ? ref.watch(filtered ? filteredAlbumsProvider : albumsProvider) : null;
  final artists = has(ListScreen.artists) ? ref.watch(filtered ? filteredArtistsProvider : artistsProvider) : null;
  final sources = <AsyncValue<Object>?>[playlists, smart, albums, artists].nonNulls;
  final filter = filtered && screen != null ? ref.watch(libraryFilterProvider(screen)) : null;
  for (final v in sources) {
    if (!v.hasError) continue;
    final under = v.hasValue ? _readUnder[v.value!] : null;
    if (!v.hasValue || (under != null && under != filter)) {
      return AsyncError(v.error!, v.stackTrace ?? StackTrace.current);
    }
    // A failed refresh of the same query keeps the list: logged once, whatever the orders that read it.
    if (!v.isLoading && _loggedStale[v] == null) {
      _loggedStale[v] = true;
      AppLog.e('library list refresh failed', v.error, v.stackTrace);
    }
  }
  if (sources.any((v) => !v.hasValue)) return const AsyncLoading();
  return AsyncData(
    buildLibraryEntries(
      playlists: playlists?.value ?? const [],
      albums: albums?.value ?? const [],
      artists: artists?.value ?? const [],
      smart: smart?.value ?? const [],
      sort: sort,
      ascending: ascending,
    ),
  );
});

/// Normal and smart playlists together: the one number of Home, Libreria and the sidebar (F-1861).
final playlistTotalProvider = Provider<int>(
  (ref) =>
      ref.watch(playlistsProvider.select((p) => p.value?.length ?? 0)) +
      ref.watch(smartPlaylistsProvider.select((p) => p.value?.length ?? 0)),
);

/// Home: playlists and albums by last play, for «Riprendi».
final recentEntriesProvider = Provider<List<LibraryEntry>>((ref) {
  return buildLibraryEntries(
    playlists: ref.watch(playlistsProvider).value ?? const [],
    albums: ref.watch(albumsProvider).value ?? const [],
    artists: const [],
    sort: SortKey.recent,
  );
});

/// Home: «Riscopri» albums, derived once per change of the albums.
final rediscoverAlbumsProvider = Provider<List<AlbumSummary>>(
  (ref) => rediscoverAlbums(
    ref.watch(albumsProvider).value ?? const [],
    DateTime.now(),
  ).take(3).toList(),
);

/// Home: «Aggiunti da poco» albums, derived once per change of the albums.
final recentlyAddedAlbumsProvider = Provider<List<AlbumSummary>>(
  (ref) => recentlyAddedAlbums(
    ref.watch(albumsProvider).value ?? const [],
    limit: 20,
  ),
);

final foldersProvider = StreamProvider<List<Folder>>(
  (ref) => ref.watch(folderRepositoryProvider).watchAll(),
);

class ScanState {
  const ScanState({this.running = false, this.progress, this.error});

  final bool running;
  final ScanProgress? progress;
  final String? error;
}

class ScanNotifier extends Notifier<ScanState> {
  @override
  ScanState build() => const ScanState();

  Future<void> scanAll() async {
    if (state.running) return;
    state = const ScanState(running: true);
    try {
      final folders = await ref.read(folderRepositoryProvider).getAll();
      final scanner = ref.read(libraryScannerProvider);
      String? error;
      for (final folder in folders) {
        await for (final p in scanner.scan(folder)) {
          if (p.failed) error = p.error;
          state = ScanState(running: true, progress: p, error: error);
        }
      }
      state = ScanState(progress: state.progress, error: error);
    } on Object catch (e, st) {
      AppLog.e('scan failed', e, st);
      state = ScanState(error: '$e');
    }
  }
}

final scanStateProvider = NotifierProvider<ScanNotifier, ScanState>(
  ScanNotifier.new,
);

final libraryQueriesProvider = Provider<LibraryQueries>(
  (ref) => LibraryQueries(ref.watch(databaseProvider)),
);

/// The filter on top of Tutti i brani, Album and Artisti, one per screen; leaving the Library resets them.
class LibraryFilterNotifier extends Notifier<LibraryFilter> {
  LibraryFilterNotifier(this.screen);

  final ListScreen screen;

  @override
  LibraryFilter build() => LibraryFilter.all;

  void set(LibraryFilter f) => state = f;
}

final libraryFilterProvider =
    NotifierProvider.family<LibraryFilterNotifier, LibraryFilter, ListScreen>(LibraryFilterNotifier.new);

/// [albumsProvider] under the Album screen's filter. One provider that re-runs when the filter changes,
/// so the previous list stays (reloading) while the new one loads: the page does not flash.
final filteredAlbumsProvider = StreamProvider<List<AlbumSummary>>((ref) {
  final filter = ref.watch(libraryFilterProvider(ListScreen.albums));
  return ref.watch(libraryQueriesProvider).watchAlbums(filter: filter).map((list) {
    _readUnder[list] = filter;
    return list;
  });
});

final filteredArtistsProvider = StreamProvider<List<ArtistSummary>>((ref) {
  final filter = ref.watch(libraryFilterProvider(ListScreen.artists));
  return ref.watch(libraryQueriesProvider).watchArtists(filter: filter).map((list) {
    _readUnder[list] = filter;
    return list;
  });
});

final albumsProvider = StreamProvider<List<AlbumSummary>>(
  (ref) => ref
      .watch(libraryQueriesProvider)
      .watchAlbums(),
);

final artistsProvider = StreamProvider<List<ArtistSummary>>(
  (ref) => ref.watch(libraryQueriesProvider).watchArtists(),
);

final albumTracksProvider = StreamProvider.autoDispose.family<List<Track>, String>(
  (ref, albumKey) {
    ref.cacheFor(kFamilyCache);
    return ref.watch(libraryQueriesProvider).watchAlbumTracks(albumKey);
  });

/// One-shot read (album preview): unlike [albumTracksProvider], no stream
/// stays open afterwards.
final albumTracksOnceProvider = Provider<Future<List<Track>> Function(String)>(
  (ref) =>
      (albumKey) =>
          ref.read(libraryQueriesProvider).watchAlbumTracks(albumKey).first,
);

final genresProvider = StreamProvider<List<GenreSummary>>(
  (ref) => ref.watch(libraryQueriesProvider).watchGenres(),
  retry: shortRetry,
);

final genreTracksProvider = StreamProvider.autoDispose.family<List<Track>, GenreFilter>(
  (ref, f) {
    ref.cacheFor(kFamilyCache);
    final sort = ref.watch(listSortProvider(ListScreen.genre));
    final rest = f.style == kRestStyle;
    final big = rest ? ref.watch(genreListProvider.select((v) => bigStyleIds(v.value, f.genre))) : '';
    return ref.watch(genrePickRepositoryProvider).watchSongs(
      f.genre,
      style: rest ? null : f.style,
      notStyles: big.isEmpty ? null : big.split('\n'),
      sort: sort,
    );
  });

/// The genre's tracks that match the text of its page's field (D-500).
final genreSearchProvider = FutureProvider.autoDispose.family<List<Track>, ({GenreFilter filter, String text})>(
  (ref, q) async => searchTracks(await ref.watch(genreTracksProvider(q.filter).future), q.text),
);

/// Every visible track, normalised once per change of the
/// library (not at every key typed).
final _indexTracksProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchTracks(),
);

/// Built on another isolate: normalising the whole library takes tens of ms
/// on a phone. Its own function so the closure sends only this value.
Future<SearchIndex> _buildIndex(List<Track> tracks) => Isolate.run(() => SearchIndex(tracks));

final searchIndexProvider = FutureProvider<SearchIndex>(
  (ref) async => _buildIndex(await ref.watch(_indexTracksProvider.future)),
);

// autoDispose (here and below): one entry per text typed, and an entry left
// paused would keep its last result, rows of an older read of the library,
// for the whole session.
final _ruleTracksProvider = StreamProvider.autoDispose
    .family<List<Track>, String>(
      (ref, text) => ref
          .watch(trackRepositoryProvider)
          .watchByRules(parseRules(text).expr),
    );

/// Tracks matching a search: free words look in title, artist, album, genre
/// and year together, best match first. Typed operators
/// (`artista:x anno:1990..1999 -live`) still run as rules in SQL, silently.
final searchTracksProvider = Provider.autoDispose
    .family<AsyncValue<List<Track>>, String>((ref, text) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (hasOperators(text)) return ref.watch(_ruleTracksProvider(text));
      // `.value`, not `whenData`: while the index is rebuilt after a change of
      // the library the rows of the old one stay, instead of going empty.
      final index = ref.watch(searchIndexProvider);
      if (index.hasError) {
        AppLog.w('search index failed', index.error, index.stackTrace);
        return AsyncError(index.error!, index.stackTrace!);
      }
      final i = index.value;
      if (i == null) return const AsyncLoading();
      return AsyncData(smartSearch(i, text, nowMs: now));
    });

/// «Riprova» of a failed search: the index alone would only await again the cached error of the read under it.
void retrySearch(WidgetRef ref, String text) => ref
  ..invalidate(_indexTracksProvider)
  ..invalidate(_ruleTracksProvider(text))
  ..invalidate(searchIndexProvider);

/// The music added last, for the empty player (D-379).
final recentlyAddedTracksProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchRecentlyAdded(),
);

final resumableTracksProvider = StreamProvider.autoDispose<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchResumable(),
);

final artistTracksProvider = StreamProvider.autoDispose.family<List<Track>, String>(
  (ref, key) {
    ref.cacheFor(kFamilyCache);
    return ref.watch(libraryQueriesProvider).watchArtistTracks(key);
  });

final artistAlbumsProvider = StreamProvider.autoDispose.family<List<AlbumSummary>, String>(
  (ref, key) {
    ref.cacheFor(kFamilyCache);
    return ref.watch(libraryQueriesProvider).watchArtistAlbums(key);
  });

/// The only door to writing tags into files; tests override it.
final tagWriterProvider = Provider<TagWriter>((ref) => MetadataGodTagWriter());

final tagBackupStoreProvider = FutureProvider<TagBackupStore>(
  (ref) async =>
      TagBackupStore(
        Directory(p.join(await appSupportDir(), 'tag_backups')),
        maxCount: isAndroid ? kAndroidTagBackupMaxCount : 200,
        maxBytes: isAndroid ? kAndroidTagBackupMaxBytes : 2 << 30,
        install: installTagged,
        workDir: Directory(p.join(await appSupportDir(), 'tagwork')),
      ),
  retry: shortRetry,
);

final safeTagWriterProvider = FutureProvider<SafeTagWriter>((ref) async {
  return SafeTagWriter(
    writer: ref.watch(tagWriterProvider),
    reader: ref.watch(tagReaderProvider),
    workDir: Directory(p.join(await appSupportDir(), 'tagwork')),
    backups: await ref.watch(tagBackupStoreProvider.future),
    install: installTagged,
  );
});

final trackEditorProvider = Provider<TrackEditor>((ref) {
  final db = ref.watch(databaseProvider);
  return TrackEditor(
    db,
    ref.watch(tagReaderProvider),
    files: TrackFileSync(db, () => ref.read(safeTagWriterProvider.future)),
    fileWritesEnabled: () {
      final s = ref.read(settingsProvider);
      return s.writeTagsToFiles && s.tagsAlsoInFile;
    },
  );
});

final missingTracksProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(trackRepositoryProvider).watchMissing(),
);

class PermissionDeniedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final permissionDeniedProvider =
    NotifierProvider<PermissionDeniedNotifier, bool>(
      PermissionDeniedNotifier.new,
    );

/// While a new query loads (and has no value yet) keep showing [prev]; an
/// error or data shows at once.
AsyncValue<T> keepWhileLoading<T>(AsyncValue<T> fresh, AsyncValue<T>? prev) =>
    fresh.isLoading && !fresh.hasValue && prev != null && prev.hasValue ? prev : fresh;

LibraryIndex _buildLibraryIndex(List<LibraryEntryLite> entries) => LibraryIndex(entries);

/// The library index, built off the UI isolate and shared by Shuffle+ (its
/// seeds and matching) and the genre mix. Rebuilt when the track count changes
/// (import, scan, download, delete), after 5 minutes, and 5 seconds after a
/// failure (so a failure is not kept).
final libraryIndexProvider = FutureProvider<LibraryIndex>((ref) async {
  ref.watch(trackCountProvider.select((c) => c.value)); // import, scan, download, delete
  final repo = ref.watch(trackRepositoryProvider);
  var timer = Timer(const Duration(minutes: 5), ref.invalidateSelf);
  ref.onDispose(() => timer.cancel());
  try {
    return await compute(_buildLibraryIndex, await repo.liteEntries());
  } on Object {
    // A failure is not kept for 5 minutes: the next ask retries soon.
    timer.cancel();
    timer = Timer(const Duration(seconds: 5), ref.invalidateSelf);
    rethrow;
  }
});
