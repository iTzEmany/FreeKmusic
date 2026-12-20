import 'dart:async';
import 'package:drift/drift.dart';
import '../db/app_database.dart';

/// The cover columns of `tracks`: automatic and hand-picked covers, and how a row moving album settles its cover.
class CoverRowsRepository {
  CoverRowsRepository(this._db);

  final AppDatabase _db;

  /// Automatic cover for the album; rows with a hand-picked cover keep theirs.
  Future<void> setCoverForAlbum(
    String albumKey,
    bool hasCover,
    String? coverKey,
  ) async {
    await (_db.update(_db.tracks)
          ..where((t) => t.albumKey.equals(albumKey) & t.coverSource.equals(0)))
        .write(
          TracksCompanion(hasCover: Value(hasCover), coverKey: Value(coverKey)),
        );
  }

  /// Rows with an automatic cover whose album is a real one (not «unknown|dir»).
  Future<List<Track>> autoCoverRowsOfRealAlbums() =>
      (_db.select(_db.tracks)..where(
            (t) =>
                t.coverSource.equals(0) &
                t.coverKey.isNotNull() &
                t.albumKey.like('unknown|%').not(),
          ))
          .get();

  /// Sets the automatic cover of one row (null clears it); a hand-picked one stays.
  Future<void> setAutoCover(int trackId, String? coverKey) =>
      (_db.update(_db.tracks)
            ..where((t) => t.id.equals(trackId) & t.coverSource.equals(0)))
          .write(
            TracksCompanion(
              hasCover: Value(coverKey != null),
              coverKey: Value(coverKey),
            ),
          );

  /// A hand-picked cover for one track (`cover_source = 2`).
  Future<void> setManualCover(int trackId, String coverKey) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(trackId))).write(
        TracksCompanion(
          hasCover: const Value(true),
          coverKey: Value(coverKey),
          coverSource: const Value(2),
        ),
      );

  /// A hand-picked cover for an album (`cover_source = 1`); tracks with their own stay.
  Future<void> setManualAlbumCover(String albumKey, String coverKey) =>
      (_db.update(_db.tracks)..where(
            (t) => t.albumKey.equals(albumKey) & t.coverSource.isNotValue(2),
          ))
          .write(
            TracksCompanion(
              hasCover: const Value(true),
              coverKey: Value(coverKey),
              coverSource: const Value(1),
            ),
          );

  /// Back to the automatic cover [coverKey] (null = none) for track [trackId], or,
  /// with [albumKey], for the rows of that album whose cover was picked for the album.
  Future<void> restoreCover({
    int? trackId,
    String? albumKey,
    required String? coverKey,
  }) {
    assert((trackId == null) != (albumKey == null));
    final q = _db.update(_db.tracks)
      ..where(
        (t) => trackId != null
            ? t.id.equals(trackId) & t.coverSource.isBiggerThanValue(0)
            : t.albumKey.equals(albumKey!) & t.coverSource.equals(1),
      );
    return q.write(
      TracksCompanion(
        hasCover: Value(coverKey != null),
        coverKey: Value(coverKey),
        coverSource: const Value(0),
      ),
    );
  }

  /// [row] with the hand-picked cover its album has now (automatic when it has none).
  Future<TracksCompanion> freshAlbumCover(TracksCompanion row) async {
    final album = row.albumKey.value;
    final manual = await albumManualRow(album);
    if (manual?.coverKey != null) {
      return row.copyWith(coverKey: Value(manual!.coverKey));
    }
    final auto = await _autoCoverOf(album);
    return row.copyWith(
      hasCover: Value(auto?.hasCover ?? false),
      coverKey: Value(auto?.coverKey),
      coverSource: const Value(0),
    );
  }

  /// A row of the album with an automatic cover, a real one (`hasCover`) before a stream's thumbnail.
  Future<Track?> _autoCoverOf(String albumKey) =>
      (_db.select(_db.tracks)
            ..where(
              (t) =>
                  t.albumKey.equals(albumKey) &
                  t.coverSource.equals(0) &
                  t.coverKey.isNotNull(),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.hasCover)])
            ..limit(1))
          .getSingleOrNull();

  /// [before] (a row with a hand-picked album cover) now has album key [newKey]: it
  /// leaves that cover behind and takes the one of the new album.
  Future<void> settleMovedCover(Track before, String newKey) async {
    if (before.coverSource != 1 || before.albumKey == newKey) return;
    final manual = await albumManualRow(newKey, exceptId: before.id);
    final auto = manual == null ? await _autoCoverOf(newKey) : null;
    final key = manual?.coverKey ?? auto?.coverKey;
    await (_db.update(_db.tracks)..where((t) => t.id.equals(before.id))).write(
      TracksCompanion(
        hasCover: Value(manual?.coverKey != null || (auto?.hasCover ?? false)), // a thumbnail is not a cover
        coverKey: Value(key),
        coverSource: Value(manual?.coverKey != null ? 1 : 0),
      ),
    );
  }

  /// Every cover key a hand-picked cover (track or album) points at.
  Future<Set<String>> handPickedCoverKeys() async {
    final rows =
        await (_db.select(_db.tracks)..where(
              (t) =>
                  t.coverSource.isBiggerThanValue(0) & t.coverKey.isNotNull(),
            ))
            .get();
    return {for (final r in rows) r.coverKey!};
  }

  /// The distinct keys of the hand-picked covers of the album's rows.
  Future<Set<String>> albumManualKeys(String albumKey) async {
    final rows =
        await (_db.select(_db.tracks)..where(
              (t) =>
                  t.albumKey.equals(albumKey) &
                  t.coverSource.equals(1) &
                  t.coverKey.isNotNull(),
            ))
            .get();
    return {for (final r in rows) r.coverKey!};
  }

  /// How many rows show the cover [key].
  Future<int> countWithCoverKey(String key) async {
    final n = _db.tracks.id.count();
    final q = _db.selectOnly(_db.tracks)
      ..addColumns([n])
      ..where(_db.tracks.coverKey.equals(key));
    return (await q.map((r) => r.read(n)).getSingle()) ?? 0;
  }

  /// A row of the album whose cover was picked for the album, if any.
  Future<Track?> albumManualRow(String albumKey, {int? exceptId}) =>
      (_db.select(_db.tracks)
            ..where(
              (t) =>
                  t.albumKey.equals(albumKey) &
                  t.coverSource.equals(1) &
                  t.id.equals(exceptId ?? -1).not(),
            )
            ..limit(1))
          .getSingleOrNull();

  /// Forgets cover info (not the hand-picked ones) and forces the next scan to re-read every file.
  Future<void> resetCovers() async {
    await (_db.update(_db.tracks)..where((t) => t.coverSource.equals(0))).write(
      const TracksCompanion(hasCover: Value(false), coverKey: Value(null)),
    );
    await _db
        .update(_db.tracks)
        .write(const TracksCompanion(mtimeMs: Value(0)));
  }
}
