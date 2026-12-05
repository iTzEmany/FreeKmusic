import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/library/duplicate_finder.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Characterization (phase 181.5, F-306): six marks bound to track ids live only in SharedPreferences.
DupEntry _e(int id) => DupEntry(id: id, path: '/m/$id.mp3', title: 't$id', artist: 'a', durationMs: 1000, format: 'mp3', sizeBytes: 1);

void main() {
  test('the six track-bound keys are written and read only through preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.writeNotDuplicates({'1,2', '3,4'});
    await s.writeReviewDismissed({3, 1});
    await s.writeReviewChecked({4});
    await s.writeUnsyncedLyrics({2});
    await s.writeHandWrittenLyrics({1, 2});
    await s.writeManualRomanizations({2: 'la la'});

    expect(prefs.getKeys(), {'notDuplicates', 'reviewDismissed', 'reviewChecked', 'unsyncedLyrics', 'handWrittenLyrics', 'manualRomanization'});
    expect(prefs.getStringList('notDuplicates'), ['1,2', '3,4']);
    expect(prefs.getStringList('reviewDismissed'), ['1', '3'], reason: 'ids are stored as sorted strings');
    expect(prefs.getStringList('reviewChecked'), ['4']);
    expect(prefs.getStringList('unsyncedLyrics'), ['2']);
    expect(prefs.getStringList('handWrittenLyrics'), ['1', '2']);
    expect(prefs.getString('manualRomanization'), '{"2":"la la"}');

    final fresh = SettingsStore(prefs);
    expect(fresh.readNotDuplicates(), {'1,2', '3,4'});
    expect(fresh.readReviewDismissed(), {1, 3});
    expect(fresh.readReviewChecked(), {4});
    expect(fresh.readUnsyncedLyrics(), {2});
    expect(fresh.readHandWrittenLyrics(), {1, 2});
    expect(fresh.readManualRomanizations(), {2: 'la la'});
  });

  test('the database has the tables for these marks (189.1), and the ids stay in the preferences when the tracks are gone', () async {
    // Flipped in 189.1: the tables exist; the preferences are still only read (double write until 189.4).
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final names = {for (final r in await db.customSelect("SELECT name FROM sqlite_master WHERE type='table'").get()) r.read<String>('name')};
    expect(names.intersection({'track_user_marks', 'not_duplicate_pairs'}), {'track_user_marks', 'not_duplicate_pairs'});

    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore(await SharedPreferences.getInstance());
    await s.writeReviewDismissed({77});
    expect(await db.select(db.tracks).get(), isEmpty);
    expect(s.readReviewDismissed(), {77}, reason: 'no track 77: nothing cleans the id');
  });

  test('«Non sono duplicati» reappears when a member of the group is gone: the key is the set of ids', () async {
    // CHAR-DEFECT F-306: flips on purpose in phase 189
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore(await SharedPreferences.getInstance());
    final whole = DuplicateGroup([_e(1), _e(2), _e(3)], exact: false);
    expect(whole.key, '1,2,3');
    await s.writeNotDuplicates({whole.key});

    // The duplicates screen drops a group only when its key is in the set (duplicate_providers.dart).
    bool shown(DuplicateGroup g) => !s.readNotDuplicates().contains(g.key);
    expect(shown(DuplicateGroup([_e(3), _e(1), _e(2)], exact: false)), isFalse, reason: 'order does not matter');
    expect(shown(DuplicateGroup([_e(1), _e(2)], exact: false)), isTrue, reason: 'track 3 vanished: the discarded group comes back');
    expect(shown(DuplicateGroup([_e(1), _e(2), _e(3), _e(4)], exact: false)), isTrue, reason: 'a new member too');
  });
}
