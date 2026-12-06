import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/not_duplicate_repository.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// F-306: «Non sono duplicati» by pair. A group is dismissed while all its pairs are stored.

Future<int> _track(AppDatabase db, String name) => db.into(db.tracks).insert(TracksCompanion.insert(
  path: '/m/$name.mp3', title: name, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late NotDuplicateRepository repo;
  late List<int> ids;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = NotDuplicateRepository(db);
    ids = [for (final n in ['a', 'b', 'c', 'd']) await _track(db, n)];
  });
  tearDown(() => db.close());

  test('pairsOf: every distinct pair once, smaller id first, whatever the order and repeats', () {
    expect(NotDuplicateRepository.pairsOf([3, 1, 2, 1]), {(1, 2), (1, 3), (2, 3)});
    expect(NotDuplicateRepository.pairsOf([5]), isEmpty);
  });

  test('a dismissed group stays dismissed, in any order; one track alone is never a dismissed group', () async {
    await repo.dismiss([ids[2], ids[0], ids[1]]);
    final pairs = await repo.pairs();
    expect(pairs.length, 3);
    expect(NotDuplicateRepository.isDismissed([ids[0], ids[1], ids[2]], pairs), isTrue);
    expect(NotDuplicateRepository.isDismissed([ids[1], ids[2]], pairs), isTrue, reason: 'a subset has only dismissed pairs');
    expect(NotDuplicateRepository.isDismissed([ids[0]], pairs), isFalse);
  });

  test('a new member makes the group come back', () async {
    await repo.dismiss(ids.take(3));
    expect(NotDuplicateRepository.isDismissed(ids, await repo.pairs()), isFalse);
  });

  test('a deleted member takes only its pairs away: the rest stays dismissed', () async {
    await repo.dismiss(ids.take(3));
    await (db.delete(db.tracks)..where((t) => t.id.equals(ids[1]))).go();
    final pairs = await repo.pairs();
    expect(pairs, {(ids[0], ids[2])});
    expect(NotDuplicateRepository.isDismissed([ids[0], ids[2]], pairs), isTrue);
  });

  test('dismissing twice and overlapping groups keep one row per pair', () async {
    await repo.dismiss([ids[0], ids[1]]);
    await repo.dismiss([ids[0], ids[1], ids[2]]);
    expect(await repo.count(), 3);
  });

  test('the table refuses a pair in the wrong order and a pair of a missing track', () async {
    await expectLater(db.customStatement('INSERT INTO not_duplicate_pairs VALUES (?, ?)', [ids[1], ids[0]]), throwsA(anything));
    await expectLater(db.customStatement('INSERT INTO not_duplicate_pairs VALUES (?, ?)', [ids[0], 999]), throwsA(anything));
    expect(await repo.count(), 0);
  });

  test('addAll adds pairs and keeps the ones already there', () async {
    await repo.dismiss([ids[0], ids[1]]);
    await repo.addAll({(ids[0], ids[1]), (ids[0], ids[3])});
    expect(await repo.pairs(), {(ids[0], ids[1]), (ids[0], ids[3])});
  });

  test('track marks: set, clear, read back; the row goes with the track', () async {
    final marks = TrackMarksRepository(db);
    await marks.setRomanization(ids[0], 'ko\nre');
    await marks.setMark(ids[0], TrackMark.reviewChecked, true);
    await marks.setMark(ids[1], TrackMark.lyricsUnsynced, true);
    await marks.setMark(ids[1], TrackMark.lyricsUnsynced, false);
    expect(await marks.romanizations(), {ids[0]: 'ko\nre'});
    expect(await marks.marked(TrackMark.reviewChecked), {ids[0]});
    expect(await marks.marked(TrackMark.lyricsUnsynced), isEmpty);
    await marks.setRomanization(ids[0], null);
    expect(await marks.romanizations(), isEmpty);
    expect(await marks.marked(TrackMark.reviewChecked), {ids[0]}, reason: 'clearing one field keeps the others');
    await (db.delete(db.tracks)..where((t) => t.id.equals(ids[0]))).go();
    expect(await marks.marked(TrackMark.reviewChecked), isEmpty);
  });

  test('dismiss with a member deleted meanwhile stores the pairs of the others and does not throw', () async {
    await (db.delete(db.tracks)..where((t) => t.id.equals(ids[2]))).go();
    await repo.dismiss([ids[0], ids[1], ids[2]]);
    expect(await repo.pairs(), {(ids[0], ids[1])});
  });

  test('a huge group keeps only the pairs with its smallest id: n-1 rows, still dismissed, a new member brings it back', () {
    final big = [for (var i = 1; i <= 1500; i++) i];
    final pairs = NotDuplicateRepository.pairsOf(big);
    expect(pairs, hasLength(1499));
    expect(NotDuplicateRepository.isDismissed(big, pairs), isTrue);
    expect(NotDuplicateRepository.isDismissed([...big, 2000], pairs), isFalse);
    expect(NotDuplicateRepository.isDismissed([0, ...big], pairs), isFalse);
  });
}
