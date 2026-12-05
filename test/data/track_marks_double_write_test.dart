import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// F-306 (189.3): the per-track data is written to the database AND to the preferences (1.9.0 still reads them).
void main() {
  late AppDatabase db;
  late SettingsStore store;
  late TrackMarksRepository marks;
  final ids = <int>[];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore(await SharedPreferences.getInstance());
    marks = TrackMarksRepository(db, prefs: () => store);
    ids.clear();
    for (final i in [1, 2, 3]) {
      ids.add(await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1)));
    }
  });
  tearDown(() => db.close());

  test('romanization, marks and «Non sono duplicati» land in the database and in the preferences', () async {
    await marks.setRomanization(ids[0], 'la la');
    await marks.setMarks([ids[0], ids[1]], TrackMark.reviewDismissed, true);
    await marks.setMark(ids[1], TrackMark.lyricsUnsynced, true);
    await marks.setMark(ids[0], TrackMark.reviewDismissed, false);
    await NotDuplicateRepository(db, prefs: () => store).dismiss(ids, groupKey: '1,2,3');

    expect(await marks.romanizations(), {ids[0]: 'la la'});
    expect(store.readManualRomanizations(), {ids[0]: 'la la'});
    expect(await marks.marked(TrackMark.reviewDismissed), {ids[1]});
    expect(store.readReviewDismissed(), {ids[1]});
    expect(await marks.marked(TrackMark.lyricsUnsynced), {ids[1]});
    expect(store.readUnsyncedLyrics(), {ids[1]});
    expect((await NotDuplicateRepository(db).pairs()), hasLength(3));
    expect(store.readNotDuplicates(), {'1,2,3'});

    await marks.setRomanization(ids[0], null);
    expect(await marks.romanizations(), isEmpty);
    expect(store.readManualRomanizations(), isEmpty);
  });

  test('a write never wipes preferences the database does not have yet (a failed copy)', () async {
    await store.writeReviewChecked({ids[2]});
    await marks.setMark(ids[0], TrackMark.reviewChecked, true);
    expect(store.readReviewChecked(), {ids[0], ids[2]});
  });

  test('addMissingRomanizations keeps what is there and reports what it added', () async {
    await marks.setRomanization(ids[0], 'mine');
    final added = await marks.addMissingRomanizations({ids[0]: 'theirs', ids[1]: 'new'});
    expect(added, {ids[1]: 'new'});
    expect(await marks.romanizations(), {ids[0]: 'mine', ids[1]: 'new'});
    expect(store.readManualRomanizations(), {ids[0]: 'mine', ids[1]: 'new'});
  });

  test('a duplicate merge moves the transliteration and the marks, in the database and in the preferences', () async {
    await marks.setRomanization(ids[1], 'from dup');
    await marks.setMark(ids[1], TrackMark.lyricsHandWritten, true);
    await marks.setMark(ids[2], TrackMark.reviewChecked, true);
    await marks.setMark(ids[0], TrackMark.lyricsUnsynced, true);
    await DuplicateRepository(db, prefs: () => store).merge(ids[0], [ids[1], ids[2]]);

    expect(await marks.romanizations(), containsPair(ids[0], 'from dup'));
    expect(await marks.marked(TrackMark.lyricsHandWritten), contains(ids[0]));
    expect(await marks.marked(TrackMark.reviewChecked), contains(ids[0]));
    expect(await marks.marked(TrackMark.lyricsUnsynced), contains(ids[0]), reason: 'its own mark stays');
    expect(store.readManualRomanizations()[ids[0]], 'from dup');
    expect(store.readHandWrittenLyrics(), contains(ids[0]));
    expect(store.readReviewChecked(), contains(ids[0]));
  });

  test('a kept track keeps its own transliteration over the dropped one', () async {
    await marks.setRomanization(ids[0], 'mine');
    await marks.setRomanization(ids[1], 'theirs');
    await DuplicateRepository(db, prefs: () => store).merge(ids[0], [ids[1]]);
    expect(await marks.romanizations(), containsPair(ids[0], 'mine'));
    expect(store.readManualRomanizations()[ids[0]], 'mine');
  });

  test('mergeStreamRow carries the shadow row\'s transliteration and marks to the downloaded row', () async {
    const key = 'youtube:abcdefghijk';
    final shadow = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:$key', title: 'S', albumKey: 'k', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(2)));
    await marks.setRomanization(shadow, 'roman');
    await marks.setMark(shadow, TrackMark.lyricsHandWritten, true);
    await TrackRepository(db, prefs: () => store).mergeStreamRow(key, ids[0]);

    expect(await marks.romanizations(), {ids[0]: 'roman'}, reason: 'the shadow row is gone with its marks');
    expect(await marks.marked(TrackMark.lyricsHandWritten), {ids[0]});
    expect(store.readManualRomanizations()[ids[0]], 'roman');
    expect(store.readHandWrittenLyrics(), contains(ids[0]));
  });
}
