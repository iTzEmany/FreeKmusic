import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';

// F-306 (189.4): the per-track data is written to the database only; the preferences are never touched.
void main() {
  late AppDatabase db;
  late TrackMarksRepository marks;
  late SharedPreferences prefs;
  final ids = <int>[];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    marks = TrackMarksRepository(db);
    ids.clear();
    for (final i in [1, 2, 3]) {
      ids.add(await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1)));
    }
  });
  tearDown(() => db.close());

  test('romanization, marks and «Non sono duplicati» land ', () async {
    await marks.setRomanization(ids[0], 'la la');
    await marks.setMarks([ids[0], ids[1]], TrackMark.reviewDismissed, true);
    await marks.setMark(ids[1], TrackMark.lyricsUnsynced, true);
    await marks.setMark(ids[0], TrackMark.reviewDismissed, false);
    await NotDuplicateRepository(db).dismiss(ids);

    expect(await marks.romanizations(), {ids[0]: 'la la'});
    expect(await marks.marked(TrackMark.reviewDismissed), {ids[1]});
    expect(await marks.marked(TrackMark.lyricsUnsynced), {ids[1]});
    expect((await NotDuplicateRepository(db).pairs()), hasLength(3));

    await marks.setRomanization(ids[0], null);
    expect(await marks.romanizations(), isEmpty);
  });

  test('addMissingRomanizations keeps what is there and reports what it added', () async {
    await marks.setRomanization(ids[0], 'mine');
    final added = await marks.addMissingRomanizations({ids[0]: 'theirs', ids[1]: 'new'});
    expect(added, {ids[1]: 'new'});
    expect(await marks.romanizations(), {ids[0]: 'mine', ids[1]: 'new'});
  });

  Future<void> lyrics(int id, String text) =>
      (db.update(db.tracks)..where((t) => t.id.equals(id))).write(TracksCompanion(lyricsPlain: Value(text)));

  test('a duplicate merge moves the transliteration and the marks, ', () async {
    await lyrics(ids[1], 'their words'); // keep has none: it takes these, and the transliteration with them
    await marks.setRomanization(ids[1], 'from dup');
    await marks.setMark(ids[1], TrackMark.lyricsHandWritten, true);
    await marks.setMark(ids[2], TrackMark.reviewChecked, true);
    await marks.setMark(ids[0], TrackMark.lyricsUnsynced, true);
    await DuplicateRepository(db).merge(ids[0], [ids[1], ids[2]]);

    expect(await marks.romanizations(), containsPair(ids[0], 'from dup'));
    expect(await marks.marked(TrackMark.lyricsHandWritten), contains(ids[0]));
    expect(await marks.marked(TrackMark.reviewChecked), contains(ids[0]));
    expect(await marks.marked(TrackMark.lyricsUnsynced), contains(ids[0]), reason: 'its own mark stays');
  });

  test('a kept track keeps its own transliteration over the dropped one', () async {
    await marks.setRomanization(ids[0], 'mine');
    await marks.setRomanization(ids[1], 'theirs');
    await DuplicateRepository(db).merge(ids[0], [ids[1]]);
    expect(await marks.romanizations(), containsPair(ids[0], 'mine'));
  });

  test('mergeStreamRow carries the shadow row\'s transliteration and marks to the downloaded row', () async {
    const key = 'youtube:abcdefghijk';
    final shadow = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:$key', title: 'S', albumKey: 'k', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(2)));
    await lyrics(shadow, 'streamed words');
    await marks.setRomanization(shadow, 'roman');
    await marks.setMark(shadow, TrackMark.lyricsHandWritten, true);
    await StreamRowRepository(db).mergeStreamRow(key, ids[0]);

    expect(await marks.romanizations(), {ids[0]: 'roman'}, reason: 'the shadow row is gone with its marks');
    expect(await marks.marked(TrackMark.lyricsHandWritten), {ids[0]});
  });

  test('a kept track with its own lyrics takes no transliteration, hand-written or unsynced mark from the drop', () async {
    await lyrics(ids[0], 'my words');
    await lyrics(ids[1], 'their words');
    await marks.setRomanization(ids[1], 'their lines');
    await marks.setMarks([ids[1]], TrackMark.lyricsHandWritten, true);
    await marks.setMarks([ids[1]], TrackMark.lyricsUnsynced, true);
    await marks.setMarks([ids[1]], TrackMark.reviewChecked, true);
    await DuplicateRepository(db).merge(ids[0], [ids[1]]);

    expect((await marks.romanizations())[ids[0]], isNull);
    expect(await marks.marked(TrackMark.lyricsHandWritten), isNot(contains(ids[0])));
    expect(await marks.marked(TrackMark.lyricsUnsynced), isNot(contains(ids[0])));
    expect(await marks.marked(TrackMark.reviewChecked), contains(ids[0]), reason: 'review marks still OR');
  });

  test('a downloaded file with embedded lyrics takes no transliteration from its shadow row', () async {
    const key = 'youtube:abcdefghijk';
    final shadow = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:$key', title: 'S', albumKey: 'k', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(2)));
    await lyrics(ids[0], 'embedded');
    await lyrics(shadow, 'streamed words');
    await marks.setRomanization(shadow, 'roman');
    await StreamRowRepository(db).mergeStreamRow(key, ids[0]);
    expect(await marks.romanizations(), isEmpty);
  });

  test('mergeStreamRow carries the shadow row\'s «Non sono duplicati» pairs to the downloaded row', () async {
    const key = 'youtube:abcdefghijk';
    final shadow = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: 'stream:$key', title: 'S', albumKey: 'k', format: '', sizeBytes: 0, mtimeMs: 0, addedAt: 1, kind: const Value(2)));
    await NotDuplicateRepository(db).dismiss([shadow, ids[1]]);
    await StreamRowRepository(db).mergeStreamRow(key, ids[0]);
    expect(await NotDuplicateRepository(db).pairs(), {(ids[0], ids[1])});
  });

  test('setMark on a track deleted meanwhile writes no row (no foreign key error)', () async {
    await (db.delete(db.tracks)..where((t) => t.id.equals(ids[2]))).go();
    await marks.setMark(ids[2], TrackMark.reviewChecked, true);
    expect(await marks.marked(TrackMark.reviewChecked), isEmpty);
  });

  test('no write touches the preferences', () async {
    await marks.setRomanization(ids[0], 'la');
    await marks.setMark(ids[0], TrackMark.reviewChecked, true);
    await NotDuplicateRepository(db).dismiss(ids);
    await DuplicateRepository(db).merge(ids[0], [ids[1]]);
    expect(prefs.getKeys(), isEmpty);
  });
}
