import 'package:drift/drift.dart';

import '../../core/app_log.dart';
import '../db/app_database.dart';

/// A pair of tracks, smaller id first (the table's CHECK).
typedef TrackPair = (int, int);

/// Where the group keys are mirrored for 1.9.0 (`SettingsStore`): declared here to keep the settings out of the imports.
abstract interface class NotDuplicatePrefs {
  Set<String> readNotDuplicates();
  Future<void> writeNotDuplicates(Set<String> keys);
}

/// «Non sono duplicati» by pair (`not_duplicate_pairs`, F-306). A group is dismissed while all its pairs are stored:
/// a new member brings it back, a deleted member takes only its own pairs away (ON DELETE CASCADE).
class NotDuplicateRepository {
  /// [prefs]: the double write while 1.9.0 may still read the group keys (F-306).
  NotDuplicateRepository(this._db, {this._prefs});

  final AppDatabase _db;
  final NotDuplicatePrefs Function()? _prefs;

  /// Above this size a group is stored as the pairs of its smallest id only (n-1 rows instead of n²/2).
  static const fullPairsLimit = 200;

  /// Every pair of distinct [ids], smaller id first; for a group above [fullPairsLimit], only the pairs with the
  /// smallest id. shortcut: such a group comes back when its smallest member is deleted; fine while groups that big
  /// are freak cases (a broken tag scan).
  static Set<TrackPair> pairsOf(Iterable<int> ids) {
    final s = ids.toSet().toList()..sort();
    final heads = s.length > fullPairsLimit ? 1 : s.length;
    return {
      for (var i = 0; i < heads; i++)
        for (var j = i + 1; j < s.length; j++) (s[i], s[j]),
    };
  }

  /// [ids] form a dismissed group: at least two tracks and every pair in [pairs].
  static bool isDismissed(Iterable<int> ids, Set<TrackPair> pairs) {
    final all = pairsOf(ids);
    return all.isNotEmpty && pairs.containsAll(all);
  }

  Future<Set<TrackPair>> pairs() async => {
    for (final r in await _db
        .customSelect('SELECT track_a, track_b FROM not_duplicate_pairs', readsFrom: {_db.notDuplicatePairs})
        .get())
      (r.read<int>('track_a'), r.read<int>('track_b')),
  };

  /// «Non sono duplicati» on the group [ids]; [groupKey] (`DuplicateGroup.key`) is what the preferences keep.
  /// A member deleted meanwhile is left out (its pairs would break the foreign key).
  Future<void> dismiss(Iterable<int> ids, {String? groupKey}) async {
    final list = ids.toSet().toList();
    final existing = list.isEmpty
        ? const <int>[]
        : [
            for (final r in await _db
                .customSelect(
                  'SELECT id FROM tracks WHERE id IN (${List.filled(list.length, '?').join(',')})',
                  variables: [for (final id in list) Variable<int>(id)],
                )
                .get())
              r.read<int>('id'),
          ];
    await _insert(pairsOf(existing));
    final s = _prefs?.call();
    if (s == null || groupKey == null) return;
    try {
      // A key of the wrong type reads as empty and is overwritten (healed).
      Set<String> cur;
      try {
        cur = s.readNotDuplicates();
      } on Object catch (e, st) {
        AppLog.w('preference notDuplicates unreadable, overwritten', e, st);
        cur = {};
      }
      await s.writeNotDuplicates({...cur, groupKey});
    } on Object catch (e, st) {
      AppLog.w('preferences mirror failed (the database has the pairs)', e, st);
    }
  }

  /// The pairs of [dropId] become pairs of [keepId] (a download replacing its streamed row, before the row goes).
  Future<void> moveInto(int keepId, int dropId) => _db.customInsert(
    'INSERT OR IGNORE INTO not_duplicate_pairs (track_a, track_b) SELECT MIN(?1, o), MAX(?1, o) FROM '
    '(SELECT CASE WHEN track_a = ?2 THEN track_b ELSE track_a END AS o FROM not_duplicate_pairs '
    'WHERE track_a = ?2 OR track_b = ?2) WHERE o <> ?1',
    variables: [Variable<int>(keepId), Variable<int>(dropId)],
    updates: {_db.notDuplicatePairs},
  );

  /// The whole table becomes exactly [pairs] (the copy from the preferences); the caller holds the transaction.
  Future<void> replaceAll(Set<TrackPair> pairs) async {
    await _db.delete(_db.notDuplicatePairs).go();
    await _insert(pairs);
  }

  Future<void> _insert(Set<TrackPair> pairs) => _db.batch((b) => b.insertAll(
    _db.notDuplicatePairs,
    [for (final (a, c) in pairs) NotDuplicatePairsCompanion.insert(trackA: a, trackB: c)],
    mode: InsertMode.insertOrIgnore,
  ));

  Future<int> count() async =>
      (await _db.customSelect('SELECT COUNT(*) AS n FROM not_duplicate_pairs').getSingle()).read<int>('n');
}
