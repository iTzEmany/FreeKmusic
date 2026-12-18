import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/trim_policy.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  var n = 0;
  Future<Track> trimmed({int? start = 35000, int? end = 230000}) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/${n++}.mp3', title: 'A', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          durationMs: const Value(280000), trimStartMs: Value(start), trimEndMs: Value(end),
        ));
    return (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
  }

  test('a duration change over 2 s drops both points and keeps the old date (not a user removal: sync, R-397)', () async {
    final drop = TrimPolicy.onDurationChanged(await trimmed(), 285000)!;
    expect(drop.trimStartMs.value, isNull);
    expect(drop.trimEndMs.value, isNull);
    expect(drop.trimUpdatedAt.present, isFalse);
  });

  test('within 2 s, or with no trim, nothing changes', () async {
    expect(TrimPolicy.onDurationChanged(await trimmed(), 281000), isNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(), 282000), isNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(start: null, end: null), 400000), isNull);
  });

  test('a duration of 0 (unknown), old or new, never drops the trim', () async {
    expect(TrimPolicy.onDurationChanged(await trimmed(), 0), isNull);
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/z.mp3', title: 'A', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        trimStartMs: const Value(35000), trimEndMs: const Value(230000)));
    final zero = await (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
    expect(TrimPolicy.onDurationChanged(zero, 280000), isNull);
    expect(TrimPolicy.onDurationChanged(zero, 100000), isNotNull); // the points do not fit the real length
  });

  test('start-only and end-only trims are policy targets too', () async {
    expect(TrimPolicy.onDurationChanged(await trimmed(end: null), 290000), isNotNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(start: null), 290000), isNotNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(end: null), 281000), isNull);
  });

  test('within tolerance, a shorter file that leaves the end past it or under 5 s drops the trim', () async {
    expect(TrimPolicy.onDurationChanged(await trimmed(start: null, end: 280000), 278500), isNotNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(start: 274000, end: null), 278500), isNotNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(start: 100000, end: 200000), 278500), isNull);
  });

  test('rescan: the length changing by 5 s drops the trim, by 1 s or to 0 keeps it', () async {
    final repo = TrackWriteRepository(db);
    TracksCompanion row(int d) => TracksCompanion.insert(
        path: '/r.mp3', title: 'A', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 2, addedAt: 1, durationMs: Value(d));
    await repo.upsertBatch([row(280000)]);
    Future<Track> get() => db.select(db.tracks).getSingle();
    await (db.update(db.tracks)).write(const TracksCompanion(trimStartMs: Value(35000), trimEndMs: Value(230000)));
    await repo.upsertBatch([row(281000)]);
    expect(((await get()).trimStartMs, (await get()).durationMs), (35000, 281000));
    await repo.upsertBatch([row(0)]);
    expect((await get()).trimEndMs, 230000);
    await repo.upsertBatch([row(281000)]); // the real length is learned: the points stay
    expect((await get()).trimEndMs, 230000);
    await repo.upsertBatch([row(287000)]);
    expect(((await get()).trimStartMs, (await get()).trimEndMs), (null, null));
  });
}
