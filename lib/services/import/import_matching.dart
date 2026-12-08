import '../../core/app_log.dart';
import '../../core/artist_key.dart';
import '../../core/import_row.dart';
import '../../core/online/yt_types.dart';
import '../../core/text/song_key.dart';
import '../../data/db/app_database.dart';
import '../../data/library/track_matcher.dart';
import '../../data/repositories/import_repository.dart';
import '../online/search/row_search.dart';
import '../online/ytdlp/youtube_service.dart';
import 'import_candidate.dart';

/// How a row of an import is matched: the library index, the YouTube search
/// (ISRC, then the album page, then the text queries) and the choice a plan
/// already made. Holds the album pages read for the imports in progress.
class ImportMatching {
  ImportMatching({
    required this.imports,
    required this.youtube,
    required this.loadLibrary,
    required this.thresholds,
    required this.searchGap,
  });

  final ImportRepository imports;
  final YoutubeService youtube;
  final Future<List<LibraryEntryLite>> Function() loadLibrary;

  /// Cut-offs read at each search, so a change in the settings applies at once.
  final MatchThresholds Function()? thresholds;

  /// Pause between two YouTube searches (be gentle: 429 is the main risk).
  final Duration searchGap;

  /// Rows that must share an album before it is worth looking the album up.
  static const albumMinRows = 3;

  final _albumCounts = <int, Map<String, int>>{};
  final _albumTracks = <String, Future<List<YtResult>>>{};

  MatchThresholds get _cutoffs => thresholds?.call() ?? const MatchThresholds();

  Future<LibraryIndex> loadIndex() async => LibraryIndex(await loadLibrary());

  /// Searches YouTube for [row]: a sure match by ISRC comes first (one quick
  /// request). Songs from one album are then looked up on the album page, one
  /// search for all of them; only a sure match counts there, the rest goes the
  /// usual way.
  Future<MatchDecision> search(int importId, ImportRow row) => searchRow(
    row,
    youtube,
    thresholds: () => _cutoffs,
    gap: searchGap,
    afterIsrc: () => _fromAlbum(importId, row),
  );

  /// The album pages read for this block serve no other: a long import in
  /// blocks would keep every one of them for the session.
  void forgetAlbums(int importId) {
    _albumCounts.remove(importId);
    _albumTracks.removeWhere((k, _) => k.startsWith('$importId|'));
  }

  /// A row put back to «pending» by `startPlanned` still carries the candidates
  /// it was planned with; its chosen video is the one to download.
  ImportCandidate? approvedChoice(PlaylistImportItem item) {
    final id = item.videoId;
    if (id == null || item.candidates == null) return null;
    final all = decodeCandidates(item.candidates);
    for (final c in all) {
      if (c.id == id) return c;
    }
    return all.isEmpty ? null : all.first;
  }

  String _albumKey(ImportRow r) => matchKey(r.album ?? '');

  Future<Map<String, int>> _countAlbums(int importId) async {
    final counts = <String, int>{};
    for (final it in await imports.items(importId)) {
      if (it.state != ImportItemStatus.pending) continue;
      final k = _albumKey(it.toRow());
      if (k.isNotEmpty) counts[k] = (counts[k] ?? 0) + 1;
    }
    return counts;
  }

  Future<MatchDecision?> _fromAlbum(int importId, ImportRow row) async {
    final key = _albumKey(row);
    if (key.isEmpty) return null;
    final counts = _albumCounts[importId] ??= await _countAlbums(importId);
    if ((counts[key] ?? 0) < albumMinRows) return null;
    final id = '$importId|$key';
    final tracks = await (_albumTracks[id] ??= _loadAlbum(row)
        .catchError((Object e) {
          // A rate limit must be retried after the wait, not remembered.
          if (e is YtException && e.kind == YtErrorKind.rateLimited) {
            _albumTracks.remove(id);
            throw e;
          }
          // The album page is only a shortcut: without it each song is looked
          // up on its own (a page that took too long used to pause the import).
          AppLog.w('import: album page for "${row.album}" not read', e);
          return const <YtResult>[];
        }));
    // On an album page the song is the one with the same title; a similar
    // title (the next track) must not win on artist and length alone.
    final want = songKey(row.title);
    final same = [
      for (final t in tracks)
        if (songKey(t.title) == want) t,
    ];
    if (same.isEmpty) return null;
    final d = decide(row, same, thresholds: _cutoffs);
    return d.kind == MatchKind.sure ? d : null;
  }

  /// The tracks of the album [row] belongs to, or none when the best album
  /// found is not the one named in the file.
  Future<List<YtResult>> _loadAlbum(ImportRow row) async {
    final album = row.album!;
    final hits = await youtube.searchAlbums(
      '${row.primaryArtist} $album',
      limit: 3,
    );
    if (hits.isEmpty) return const [];
    await Future<void>.delayed(searchGap);
    final tracks = await youtube.albumTracks(hits.first.id);
    final name = matchKey(tracks.isEmpty ? '' : tracks.first.album ?? '');
    final want = matchKey(album);
    final same =
        name.isNotEmpty &&
        (name == want || name.contains(want) || want.contains(name));
    await Future<void>.delayed(searchGap);
    return same ? tracks : const [];
  }
}
