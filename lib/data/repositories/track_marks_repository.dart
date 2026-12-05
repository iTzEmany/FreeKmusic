import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// The yes/no marks of `track_user_marks`, by column.
enum TrackMark {
  lyricsHandWritten('lyrics_hand_written'),
  lyricsUnsynced('lyrics_unsynced'),
  reviewDismissed('review_dismissed'),
  reviewChecked('review_checked');

  const TrackMark(this.column);
  final String column;
}

/// The user's own decisions about a track (`track_user_marks`, F-306): hand-typed transliteration and four marks.
class TrackMarksRepository {
  TrackMarksRepository(this._db);

  final AppDatabase _db;

  /// Track id -> transliteration typed by hand.
  Future<Map<int, String>> romanizations() async => {
    for (final r in await _db
        .customSelect(
          'SELECT track_id, romanization FROM track_user_marks WHERE romanization IS NOT NULL',
          readsFrom: {_db.trackUserMarks},
        )
        .get())
      r.read<int>('track_id'): r.read<String>('romanization'),
  };

  /// The tracks that have [mark] set.
  Future<Set<int>> marked(TrackMark mark) async => {
    for (final r in await _db
        .customSelect(
          'SELECT track_id FROM track_user_marks WHERE ${mark.column} = 1',
          readsFrom: {_db.trackUserMarks},
        )
        .get())
      r.read<int>('track_id'),
  };

  /// [text] null clears it.
  Future<void> setRomanization(int trackId, String? text) => _upsert(trackId, 'romanization', Variable<String>(text));

  Future<void> setMark(int trackId, TrackMark mark, bool on) => _upsert(trackId, mark.column, Variable<int>(on ? 1 : 0));

  Future<void> _upsert(int trackId, String column, Variable value) => _db.customInsert(
    'INSERT INTO track_user_marks (track_id, $column) VALUES (?, ?) '
    'ON CONFLICT(track_id) DO UPDATE SET $column = excluded.$column',
    variables: [Variable<int>(trackId), value],
    updates: {_db.trackUserMarks},
  );

  /// The whole table becomes exactly these values (the copy from the preferences); the caller holds the transaction.
  Future<void> replaceAll({
    required Map<int, String> romanizations,
    required Map<TrackMark, Set<int>> marks,
  }) async {
    final ids = {...romanizations.keys, for (final s in marks.values) ...s};
    await _db.delete(_db.trackUserMarks).go();
    await _db.batch((b) => b.insertAll(_db.trackUserMarks, [
      for (final id in ids)
        TrackUserMarksCompanion.insert(
          trackId: Value(id),
          romanization: Value(romanizations[id]),
          lyricsHandWritten: Value(marks[TrackMark.lyricsHandWritten]?.contains(id) ?? false),
          lyricsUnsynced: Value(marks[TrackMark.lyricsUnsynced]?.contains(id) ?? false),
          reviewDismissed: Value(marks[TrackMark.reviewDismissed]?.contains(id) ?? false),
          reviewChecked: Value(marks[TrackMark.reviewChecked]?.contains(id) ?? false),
        ),
    ]));
  }

  /// How many tracks have a transliteration, and how many have each mark (the import's check).
  Future<({int romanizations, Map<TrackMark, int> marks})> counts() async {
    final r = await _db
        .customSelect(
          'SELECT COUNT(romanization) AS roman, '
          '${[for (final m in TrackMark.values) 'COALESCE(SUM(${m.column}), 0) AS ${m.column}'].join(', ')} '
          'FROM track_user_marks',
        )
        .getSingle();
    return (
      romanizations: r.read<int>('roman'),
      marks: {for (final m in TrackMark.values) m: r.read<int>(m.column)},
    );
  }
}
