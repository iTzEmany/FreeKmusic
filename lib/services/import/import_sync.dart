import 'package:path/path.dart' as p;

import '../../core/artist_key.dart';
import '../../core/text/song_key.dart';
import '../../data/db/app_database.dart';
import '../../data/library/playlist_paths.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import 'import_diff.dart';
import 'imported_playlist.dart';

/// What earlier imports of a playlist say about a new file: the rows already
/// in it (left out of a second import), and the diff a sync applies.
class ImportSyncReader {
  ImportSyncReader({required this.imports, required this.playlists});

  final ImportRepository imports;
  final PlaylistRepository playlists;

  /// Relative entries of a playlist file are saved relative to its folder, so
  /// resuming later does not depend on where the file was.
  static List<ImportRow> withAbsoluteLocations(ImportedPlaylist list) {
    final base = list.baseDir;
    if (base == null) return list.rows;
    return [
      for (final r in list.rows)
        r.location != null && !r.location!.startsWith('stream:') && !isAbsoluteLocalPath(r.location!)
            ? r.withLocation(
                p.posix.normalize(
                  '${base.replaceAll(r'\', '/')}/${r.location}',
                ),
              )
            : r,
    ];
  }

  /// What a sync of [csv] into [playlistId] would add and take out.
  Future<ImportDiff> diffFor(ImportedPlaylist csv, int playlistId) async =>
      diffImport(
        await _trackedItems(playlistId),
        withAbsoluteLocations(csv),
        parked: await _parkedItems(playlistId),
      );

  /// The tracks of [playlistId] that an earlier import put there, one item per
  /// track (the latest import wins), in their old row order.
  Future<List<PlaylistImportItem>> _trackedItems(int playlistId) async {
    final inPlaylist = (await playlists.watchTracks(playlistId).first)
        .map((t) => t.id)
        .toSet();
    final all = await imports.forPlaylist(playlistId)
      ..sort((a, b) => a.id.compareTo(b.id));
    final latest = <int, PlaylistImportItem>{};
    for (final imp in all) {
      for (final it in await imports.items(imp.id)) {
        final t = it.trackId;
        if (t != null &&
            inPlaylist.contains(t) &&
            it.state != ImportItemStatus.removed) {
          latest[t] = it;
        }
      }
    }
    return latest.values.toList()
      ..sort((a, b) => a.rowIndex.compareTo(b.rowIndex));
  }

  /// Rows of earlier imports of [playlistId] that ended «not found» or
  /// «skipped» (the latest import wins): a sync does not count them as new.
  Future<List<PlaylistImportItem>> _parkedItems(int playlistId) async {
    final all = await imports.forPlaylist(playlistId)
      ..sort((a, b) => a.id.compareTo(b.id));
    final latest = <String, PlaylistImportItem>{};
    for (final imp in all) {
      for (final it in await imports.items(imp.id)) {
        final key = '${songKey(it.title)}|${matchKey(it.toRow().primaryArtist)}';
        if (it.state == ImportItemStatus.notFound ||
            it.state == ImportItemStatus.skipped) {
          latest[key] = it;
        } else {
          latest.remove(key);
        }
      }
    }
    return latest.values.toList();
  }

  /// [rows] without the ones an earlier import already put in [playlistId].
  Future<List<ImportRow>> withoutAlreadyImported(
    int playlistId,
    List<ImportRow> rows,
  ) async {
    final inPlaylist = (await playlists.watchTracks(playlistId).first)
        .map((t) => t.id)
        .toSet();
    final isrcs = <String>{}, keys = <String>{};
    for (final imp in await imports.forPlaylist(playlistId)) {
      for (final it in await imports.items(imp.id)) {
        if (it.trackId == null || !inPlaylist.contains(it.trackId)) continue;
        if (it.isrc != null) isrcs.add(it.isrc!);
        keys.add(_rowKey(it.toRow()));
      }
    }
    return [
      for (final r in rows)
        if (!(r.isrc != null && isrcs.contains(r.isrc)) &&
            !keys.contains(_rowKey(r)))
          r,
    ];
  }

  static String _rowKey(ImportRow r) =>
      '${songKey(r.title)}|${matchKey(r.primaryArtist)}';
}
