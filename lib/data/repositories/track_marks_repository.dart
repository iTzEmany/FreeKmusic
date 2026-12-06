import 'package:drift/drift.dart';

import '../../core/app_log.dart';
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

/// Where the per-track marks are mirrored for 1.9.0 (`SettingsStore`): declared here so this repository does not
/// import the settings (an import cycle).
abstract interface class TrackMarksPrefs {
  Map<int, String> readManualRomanizations();
  Future<void> writeManualRomanizations(Map<int, String> texts);
  Set<int> readHandWrittenLyrics();
  Future<void> writeHandWrittenLyrics(Set<int> ids);
  Set<int> readUnsyncedLyrics();
  Future<void> writeUnsyncedLyrics(Set<int> ids);
  Set<int> readReviewDismissed();
  Future<void> writeReviewDismissed(Set<int> ids);
  Set<int> readReviewChecked();
  Future<void> writeReviewChecked(Set<int> ids);
}

/// What [TrackMarksRepository.moveInto] moved to the kept track.
typedef MovedMarks = ({String? romanization, Set<TrackMark> marks});

/// The user's own decisions about a track (`track_user_marks`, F-306): hand-typed transliteration and four marks.
class TrackMarksRepository {
  /// Every write also goes to the preferences ([prefs], double write while 1.9.0 may still read them, F-306): only
  /// the change itself, never the whole table, so a copy that failed cannot wipe them.
  TrackMarksRepository(this._db, {this._prefs});

  final AppDatabase _db;
  final TrackMarksPrefs Function()? _prefs;

  /// A key of the wrong type reads as empty, so the write that follows overwrites it (heals it, as before F-306).
  static Set<int> _readPref(TrackMarksPrefs s, TrackMark m) {
    try {
      return switch (m) {
        TrackMark.lyricsHandWritten => s.readHandWrittenLyrics(),
        TrackMark.lyricsUnsynced => s.readUnsyncedLyrics(),
        TrackMark.reviewDismissed => s.readReviewDismissed(),
        TrackMark.reviewChecked => s.readReviewChecked(),
      };
    } on Object catch (e, st) {
      AppLog.w('preference ${m.name} unreadable, overwritten', e, st);
      return {};
    }
  }

  /// The preferences side of a write, after the database committed: it never throws (the change happened).
  Future<void> _mirror(Future<void> Function(TrackMarksPrefs s) write) async {
    final s = _prefs?.call();
    if (s == null) return;
    try {
      await write(s);
    } on Object catch (e, st) {
      AppLog.w('preferences mirror failed (the database has the change)', e, st);
    }
  }

  static Future<void> _writePref(TrackMarksPrefs s, TrackMark m, Set<int> ids) => switch (m) {
    TrackMark.lyricsHandWritten => s.writeHandWrittenLyrics(ids),
    TrackMark.lyricsUnsynced => s.writeUnsyncedLyrics(ids),
    TrackMark.reviewDismissed => s.writeReviewDismissed(ids),
    TrackMark.reviewChecked => s.writeReviewChecked(ids),
  };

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
    await _mirror((s) {
      final m = {...s.readManualRomanizations()};
      text == null ? m.remove(trackId) : m[trackId] = text;
      return s.writeManualRomanizations(m);
    });
  }

  /// Adds the romanizations of [texts] for tracks that have none; returns the ones added.
  Future<Map<int, String>> addMissingRomanizations(Map<int, String> texts) async {
    final have = await romanizations();
    final fresh = {for (final e in texts.entries) if (!have.containsKey(e.key)) e.key: e.value};
    for (final e in fresh.entries) {
      await _upsert(e.key, 'romanization', Variable<String>(e.value));
    }
    if (fresh.isNotEmpty) await _mirror((s) => s.writeManualRomanizations({...s.readManualRomanizations(), ...fresh}));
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
    await _mirror((s) {
      final cur = _readPref(s, mark);
      return _writePref(s, mark, on ? {...cur, ...list} : cur.difference(list));
    });
  }

  Future<void> setMark(int trackId, TrackMark mark, bool on) => setMarks([trackId], mark, on);

  /// What [dropIds] carry moves to [keepId] (a duplicate merge, a download replacing a streamed row): every
  /// review mark any of them has; the transliteration and the hand-written/unsynced marks only from [lyricsFrom], the
  /// drop whose lyrics [keepId] took (null: keep has its own lyrics or took none, so they would not fit). The
  /// transliteration of [keepId] wins. Database only, so it can run inside the caller's transaction; the caller then
  /// hands the result to [mirrorMoved]. Null when nothing moved.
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

  /// The preferences side of [moveInto], once the outermost transaction committed. The ids of the dropped tracks
  /// stay in them (harmless, rows are hidden).
  Future<void> mirrorMoved(int keepId, MovedMarks? moved) async {
    if (moved == null) return;
    await _mirror((s) async {
      final r = moved.romanization;
      if (r != null) await s.writeManualRomanizations({...s.readManualRomanizations(), keepId: r});
      for (final mark in moved.marks) {
        await _writePref(s, mark, {..._readPref(s, mark), keepId});
      }
    });
  }

  Future<void> _upsert(int trackId, String column, Variable value) => _db.customInsert(
    // A track that is gone has no row here (the foreign key); the preferences still get the write.
    'INSERT INTO track_user_marks (track_id, $column) SELECT ?, ? WHERE EXISTS (SELECT 1 FROM tracks WHERE id = ?) '
    'ON CONFLICT(track_id) DO UPDATE SET $column = excluded.$column',
    variables: [Variable<int>(trackId), value, Variable<int>(trackId)],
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
