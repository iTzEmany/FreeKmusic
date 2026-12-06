import 'dart:convert';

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
/// duplicati») into `track_user_marks`/`not_duplicate_pairs` (F-306, § 2.2), then removes them from the preferences
/// once the database is checked to hold every valid id (189.4). It is the input converter too: a backup of settings
/// v ≤ 28 or a move from a 1.9.0 puts the keys in the preferences, and the next start copies and prunes them.
/// It only ever adds to the tables (a merge), until verified; it runs again only if the flag goes (a restore, a move, the v29 step run again).
class LegacyIdPrefsImport {
  /// [onStep] is told each stage inside the transaction (tests throw from it).
  LegacyIdPrefsImport(this._db, this._prefs, {this.onStep});

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final void Function(String step)? onStep;

  /// True when the data is (or already was) in the database and the keys are gone. Never throws: a failure is
  /// logged, the keys stay and the next start tries again. [force] merges again even if the flag is set.
  Future<bool> run({bool force = false}) async {
    try {
      if (force) await _prefs.remove(idPrefsImportedKey);
      if (!_flagSet()) {
        // No keys (a backup of v29+, or already cleaned): the database is the only copy, nothing to merge.
        if (!idKeyedPrefKeys.any(_prefs.containsKey)) return await _prefs.setInt(idPrefsImportedKey, kIdPrefsImportVersion);
        final l = await _read();
        if (!await _merge(l) || !await _verify(l)) return false;
        await _prefs.setInt(idPrefsImportedKey, kIdPrefsImportVersion);
        AppLog.i('id prefs imported: ${l.summary}; ${l.dropped} ids of deleted tracks dropped');
      }
      return await _cleanup();
    } on Object catch (e, st) {
      AppLog.w('id prefs import failed, retried at next start (preferences untouched)', e, st);
      return false;
    }
  }

  /// A flag of the wrong type reads as unset (the merge is safe to repeat).
  bool _flagSet() {
    try {
      return _prefs.getInt(idPrefsImportedKey) == kIdPrefsImportVersion;
    } on Object catch (e, st) {
      AppLog.w('idPrefsImported unreadable, treated as unset', e, st);
      return false;
    }
  }

  /// What the six keys hold (each read on its own: an unreadable one is logged, counted as empty and pruned with the
  /// others), and the ids among them that are still rows of `tracks`.
  Future<_Legacy> _read() async {
    final store = SettingsStore(_prefs);
    final bad = <String>{};
    T guard<T>(String key, T empty, T Function() read) {
      try {
        return read();
      } on Object catch (e, st) {
        AppLog.w('preference $key unreadable, treated as empty', e, st);
        bad.add(key);
        return empty;
      }
    }

    final roman = guard<Map<int, String>>(manualRomanizationKey, const {}, () {
      final raw = _prefs.get(manualRomanizationKey); // the store reads a broken value as {} without telling
      if (raw == null) return const {};
      if (raw is! String || jsonDecode(raw) is! Map) throw const FormatException('not a JSON object');
      return store.readManualRomanizations();
    });
    final marks = {
      TrackMark.lyricsHandWritten: guard<Set<int>>(handWrittenLyricsKey, const {}, store.readHandWrittenLyrics),
      TrackMark.lyricsUnsynced: guard<Set<int>>(unsyncedLyricsKey, const {}, store.readUnsyncedLyrics),
      TrackMark.reviewDismissed: guard<Set<int>>('reviewDismissed', const {}, store.readReviewDismissed),
      TrackMark.reviewChecked: guard<Set<int>>('reviewChecked', const {}, store.readReviewChecked),
    };
    final groups = [
      for (final key in guard<Set<String>>('notDuplicates', const {}, store.readNotDuplicates))
        {...key.split(',').map((s) => int.tryParse(s.trim())).whereType<int>()},
    ];
    final wanted = {...roman.keys, for (final s in marks.values) ...s, for (final g in groups) ...g};
    final existing = await _existing(wanted);
    return _Legacy(
      romanizations: {for (final e in roman.entries) if (existing.contains(e.key)) e.key: e.value},
      marks: {for (final e in marks.entries) e.key: e.value.intersection(existing)},
      pairs: {for (final g in groups) ...NotDuplicateRepository.pairsOf(g.intersection(existing))},
      dropped: wanted.length - existing.length,
      unreadable: bad,
    );
  }

  /// Adds what the keys hold to the tables, never removing anything: marks and pairs are a union, a romanization
  /// of the preferences overwrites that track's (the preference is newer only if a 1.9.0 wrote it). The keys may be
  /// a partial set (pruned, then a 1.9.0 wrote one), so replacing the tables would erase data.
  Future<bool> _merge(_Legacy l) async {
    final marksRepo = TrackMarksRepository(_db);
    await _db.transaction(() async {
      for (final e in l.romanizations.entries) {
        await marksRepo.setRomanization(e.key, e.value);
      }
      for (final e in l.marks.entries) {
        await marksRepo.setMarks(e.value, e.key, true);
      }
      onStep?.call('marks');
      await NotDuplicateRepository(_db).addAll(l.pairs);
      onStep?.call('pairs');
    });
    return true;
  }

  /// The database holds every valid entry of the keys (it may hold more: it is written alone since 189.3).
  Future<bool> _verify(_Legacy l) async {
    final marksRepo = TrackMarksRepository(_db);
    final roman = await marksRepo.romanizations();
    var ok = l.romanizations.entries.every((e) => roman.containsKey(e.key) && roman[e.key] == e.value);
    for (final e in l.marks.entries) {
      ok = ok && (await marksRepo.marked(e.key)).containsAll(e.value);
    }
    ok = ok && (await NotDuplicateRepository(_db).pairs()).containsAll(l.pairs);
    if (!ok) AppLog.w('id prefs check failed: the database misses data of the preferences (${l.summary}), keys kept, retried at next start');
    return ok;
  }

  /// Removes the six keys, only if the database holds every valid entry they name. When it does not (the flag
  /// is set but a key holds something new), it merges once and checks again; a second failure keeps them.
  Future<bool> _cleanup() async {
    if (!idKeyedPrefKeys.any(_prefs.containsKey)) return true;
    var l = await _read();
    if (!await _verify(l)) {
      await _merge(l);
      l = await _read();
      if (!await _verify(l)) return false;
    }
    for (final k in idKeyedPrefKeys) {
      await _prefs.remove(k);
    }
    AppLog.i('id prefs cleaned: the six per-track keys are out of the preferences'
        '${l.unreadable.isEmpty ? '' : ' (unreadable, dropped: ${l.unreadable.join(', ')})'}');
    return true;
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

class _Legacy {
  const _Legacy({required this.romanizations, required this.marks, required this.pairs, required this.dropped, required this.unreadable});
  final Map<int, String> romanizations;
  final Map<TrackMark, Set<int>> marks;
  final Set<TrackPair> pairs;
  final int dropped;
  final Set<String> unreadable;

  String get summary =>
      '${romanizations.length} romanizations, ${{for (final e in marks.entries) e.key.name: e.value.length}}, ${pairs.length} pairs';
}
