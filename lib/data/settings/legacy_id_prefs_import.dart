import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_log.dart';
import '../db/app_database.dart';
import '../repositories/not_duplicate_repository.dart';
import '../repositories/track_marks_repository.dart';
import 'settings_store.dart';

/// Device-bound: the schema version whose per-track preferences are in the database (absent = copy them).
const idPrefsImportedKey = 'idPrefsImported';
const kIdPrefsImportVersion = 29;

/// The six preferences keyed by track id (F-306): they belong to one database.
const idKeyedPrefKeys = [
  manualRomanizationKey, handWrittenLyricsKey, unsyncedLyricsKey, 'reviewDismissed', 'reviewChecked', 'notDuplicates',
];

/// Copies the six per-track preferences (romanizations, hand-written/unsynced lyrics, review marks, «Non sono
/// duplicati») into `track_user_marks`/`not_duplicate_pairs` (F-306, § 2.2). The preferences are only read, never
/// written: a 1.9.0 still finds them whole. Runs until a copy is verified, then never again unless the flag goes
/// (a restore, a move, the v29 step run again).
class LegacyIdPrefsImport {
  /// [onStep] is told each stage inside the transaction (tests throw from it).
  LegacyIdPrefsImport(this._db, this._prefs, {this.onStep});

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final void Function(String step)? onStep;

  /// True when the copy is (or already was) done and verified. Never throws: a failure is logged, the tables keep
  /// what they had and the next start tries again. [force] copies again even if the flag is set.
  Future<bool> run({bool force = false}) async {
    try {
      if (force) await _prefs.remove(idPrefsImportedKey);
      if (_prefs.getInt(idPrefsImportedKey) == kIdPrefsImportVersion) return true;
      final store = SettingsStore(_prefs);
      final roman = store.readManualRomanizations();
      final marks = {
        TrackMark.lyricsHandWritten: store.readHandWrittenLyrics(),
        TrackMark.lyricsUnsynced: store.readUnsyncedLyrics(),
        TrackMark.reviewDismissed: store.readReviewDismissed(),
        TrackMark.reviewChecked: store.readReviewChecked(),
      };
      final groups = [
        for (final key in store.readNotDuplicates()) {...key.split(',').map((s) => int.tryParse(s.trim())).whereType<int>()},
      ];
      final wanted = {...roman.keys, for (final s in marks.values) ...s, for (final g in groups) ...g};
      final existing = await _existing(wanted);

      final validRoman = {for (final e in roman.entries) if (existing.contains(e.key)) e.key: e.value};
      final validMarks = {for (final e in marks.entries) e.key: e.value.intersection(existing)};
      final pairs = {for (final g in groups) ...NotDuplicateRepository.pairsOf(g.intersection(existing))};
      final dropped = wanted.length - existing.length;

      final marksRepo = TrackMarksRepository(_db);
      final pairsRepo = NotDuplicateRepository(_db);
      await _db.transaction(() async {
        await marksRepo.replaceAll(romanizations: validRoman, marks: validMarks);
        onStep?.call('marks');
        await pairsRepo.replaceAll(pairs);
        onStep?.call('pairs');
      });

      final got = await marksRepo.counts();
      final gotPairs = await pairsRepo.count();
      final ok = got.romanizations == validRoman.length &&
          TrackMark.values.every((m) => got.marks[m] == validMarks[m]!.length) &&
          gotPairs == pairs.length;
      if (!ok) {
        AppLog.w('id prefs import: check failed (db $got, $gotPairs pairs; prefs ${validRoman.length} romanizations, '
            '${{for (final e in validMarks.entries) e.key.name: e.value.length}}, ${pairs.length} pairs), retried at next start');
        return false;
      }
      await _prefs.setInt(idPrefsImportedKey, kIdPrefsImportVersion);
      AppLog.i('id prefs imported: ${validRoman.length} romanizations, '
          '${{for (final e in validMarks.entries) e.key.name: e.value.length}}, ${pairs.length} pairs; '
          '$dropped ids of deleted tracks dropped');
      return true;
    } on Object catch (e, st) {
      AppLog.w('id prefs import failed, retried at next start (preferences untouched)', e, st);
      return false;
    }
  }

  /// The ids of [ids] that are still rows of `tracks`.
  Future<Set<int>> _existing(Set<int> ids) async {
    final list = ids.toList();
    final out = <int>{};
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final rows = await _db
          .customSelect(
            'SELECT id FROM tracks WHERE id IN (${List.filled(chunk.length, '?').join(',')})',
            variables: [for (final id in chunk) Variable<int>(id)],
          )
          .get();
      out.addAll(rows.map((r) => r.read<int>('id')));
    }
    return out;
  }
}
