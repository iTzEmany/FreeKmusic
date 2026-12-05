import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../settings/settings_store.dart';

/// A pair of tracks, smaller id first (the table's CHECK).
typedef TrackPair = (int, int);

/// «Non sono duplicati» by pair (`not_duplicate_pairs`, F-306). A group is dismissed while all its pairs are stored:
/// a new member brings it back, a deleted member takes only its own pairs away (ON DELETE CASCADE).
class NotDuplicateRepository {
  /// [prefs]: the double write while 1.9.0 may still read the group keys (F-306).
  NotDuplicateRepository(this._db, {this._prefs});

  final AppDatabase _db;
  final SettingsStore Function()? _prefs;

  /// Every pair of distinct [ids], smaller id first.
  static Set<TrackPair> pairsOf(Iterable<int> ids) {
    final s = ids.toSet().toList()..sort();
    return {
      for (var i = 0; i < s.length; i++)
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
  Future<void> dismiss(Iterable<int> ids, {String? groupKey}) async {
    await _insert(pairsOf(ids));
    final s = _prefs?.call();
    if (s != null && groupKey != null) await s.writeNotDuplicates({...s.readNotDuplicates(), groupKey});
  }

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
