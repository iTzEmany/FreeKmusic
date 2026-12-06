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

/// What [TrackMarksRepository.moveInto] moved to the kept track.
typedef MovedMarks = ({String? romanization, Set<TrackMark> marks});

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
  Future<void> setRomanization(int trackId, String? text) async {
    await _upsert(trackId, 'romanization', Variable<String>(text));
  }

  /// Adds the romanizations of [texts] for tracks that have none; returns the ones added.
  Future<Map<int, String>> addMissingRomanizations(Map<int, String> texts) async {
    final have = await romanizations();
    final fresh = {for (final e in texts.entries) if (!have.containsKey(e.key)) e.key: e.value};
    for (final e in fresh.entries) {
      await _upsert(e.key, 'romanization', Variable<String>(e.value));
    }
    return fresh;
  }

  /// Sets or clears [mark] on every track of [ids].
  Future<void> setMarks(Iterable<int> ids, TrackMark mark, bool on) async {
    final list = ids.toSet();
    if (list.isEmpty) return;
    await _db.transaction(() async {
      for (final id in list) {
        await _upsert(id, mark.column, Variable<int>(on ? 1 : 0));
      }
    });
  }

  Future<void> setMark(int trackId, TrackMark mark, bool on) => setMarks([trackId], mark, on);

  /// What [dropIds] carry moves to [keepId] (a duplicate merge, a download replacing a streamed row): every
  /// review mark any of them has; the transliteration and the hand-written/unsynced marks only from [lyricsFrom], the
  /// drop whose lyrics [keepId] took (null: keep has its own lyrics or took none, so they would not fit). The
  /// transliteration of [keepId] wins. Can run inside the caller's transaction. Null when nothing moved.
  Future<MovedMarks?> moveInto(int keepId, Iterable<int> dropIds, {int? lyricsFrom}) async {
    final drops = dropIds.toSet()..remove(keepId);
    if (drops.isEmpty) return null;
    final rows = await _db
        .customSelect(
          'SELECT * FROM track_user_marks WHERE track_id IN (${List.filled(drops.length + 1, '?').join(',')})',
          variables: [Variable<int>(keepId), for (final d in drops) Variable<int>(d)],
          readsFrom: {_db.trackUserMarks},
        )
        .get();
    final own = rows.where((r) => r.read<int>('track_id') == keepId).firstOrNull;
    final other = rows.where((r) => r.read<int>('track_id') != keepId).toList();
    if (other.isEmpty) return null;
    final text = other.where((r) => r.read<int>('track_id') == lyricsFrom).firstOrNull;
    const withText = {TrackMark.lyricsHandWritten, TrackMark.lyricsUnsynced};
    final roman = own?.read<String?>('romanization') ?? text?.read<String?>('romanization');
    final marks = {
      for (final m in TrackMark.values)
        if (own?.read<int>(m.column) == 1 ||
            (withText.contains(m) ? text?.read<int>(m.column) == 1 : other.any((r) => r.read<int>(m.column) == 1)))
          m,
    };
    await _db.into(_db.trackUserMarks).insertOnConflictUpdate(TrackUserMarksCompanion.insert(
      trackId: Value(keepId),
      romanization: Value(roman),
      lyricsHandWritten: Value(marks.contains(TrackMark.lyricsHandWritten)),
      lyricsUnsynced: Value(marks.contains(TrackMark.lyricsUnsynced)),
      reviewDismissed: Value(marks.contains(TrackMark.reviewDismissed)),
      reviewChecked: Value(marks.contains(TrackMark.reviewChecked)),
    ));
    return (romanization: roman, marks: marks);
  }

  Future<void> _upsert(int trackId, String column, Variable value) => _db.customInsert(
    // A track that is gone has no row here (the foreign key).
    'INSERT INTO track_user_marks (track_id, $column) SELECT ?, ? WHERE EXISTS (SELECT 1 FROM tracks WHERE id = ?) '
    'ON CONFLICT(track_id) DO UPDATE SET $column = excluded.$column',
    variables: [Variable<int>(trackId), value, Variable<int>(trackId)],
    updates: {_db.trackUserMarks},
  );
}
