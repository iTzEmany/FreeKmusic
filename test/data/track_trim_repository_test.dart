import 'package:codecore/core/clock.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/data/repositories/track_trim.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TrackWriteRepository repo;

  Future<int> add(String path, {int kind = kMusicKind, int duration = 240000}) => db.into(db.tracks).insert(
    TracksCompanion.insert(path: path, title: 't', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: kind == 0 ? const Value.absent() : Value(kind), durationMs: Value(duration)),
  );
  Future<Track> get(int id) => (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackWriteRepository(db);
    nowMsOverride = () => 777;
  });
  tearDown(() async {
    nowMsOverride = null;
    await db.close();
  });

  test('refuses a start 2 s before the end of a 4:00 file and an end past it', () async {
    final id = await add('/a.mp3');
    expect(await repo.setTrim(id, 238000, null), TrimError.tooShort);
    expect(await repo.setTrim(id, null, 250000), TrimError.pastEnd);
    expect(await repo.setTrim(id, -1, null), TrimError.negative);
    expect(await repo.setTrim(id, 10000, 12000), TrimError.tooShort);
    final t = await get(id);
    expect((t.trimStartMs, t.trimEndMs, t.trimUpdatedAt), (null, null, null));
  });

  test('accepts 0:10-0:15, dates it, and a null end means the file end', () async {
    final id = await add('/a.mp3');
    expect(await repo.setTrim(id, 10000, 15000), isNull);
    var t = await get(id);
    expect((t.trimStartMs, t.trimEndMs, t.trimUpdatedAt), (10000, 15000, 777));
    expect(playedDurationMs(t), 5000);
    expect(await repo.setTrim(id, 35000, null), isNull);
    t = await get(id);
    expect((t.trimStartMs, t.trimEndMs), (35000, null));
    expect(playedDurationMs(t), 205000);
  });

  test('refuses an episode and an unknown id', () async {
    final id = await add('/e.mp3', kind: kEpisodeKind);
    expect(await repo.setTrim(id, 10000, 20000), TrimError.episode);
    expect(await repo.setTrim(999, 10000, 20000), TrimError.notFound);
    expect((await get(id)).trimStartMs, isNull);
  });

  test('clearTrim removes the points, dates only trimmed rows', () async {
    final a = await add('/a.mp3');
    final b = await add('/b.mp3');
    await repo.setTrim(a, 10000, 20000);
    nowMsOverride = () => 888;
    await repo.clearTrim([a, b]);
    final ta = await get(a);
    expect((ta.trimStartMs, ta.trimEndMs, ta.trimUpdatedAt), (null, null, 888));
    expect((await get(b)).trimUpdatedAt, isNull);
    expect(playedDurationMs(ta), 240000);
  });

  test('a no-op trim is stored as null; null/null clears even a file under 5 s', () async {
    final id = await add('/a.mp3');
    expect(await repo.setTrim(id, 0, 240000), isNull);
    var t = await get(id);
    expect((t.trimStartMs, t.trimEndMs), (null, null));
    expect(await repo.setTrim(id, 0, 100000), isNull);
    t = await get(id);
    expect((t.trimStartMs, t.trimEndMs), (null, 100000));
    expect(await repo.setTrim(id, 20000, 240000), isNull);
    t = await get(id);
    expect((t.trimStartMs, t.trimEndMs), (20000, null));
    final short = await add('/s.mp3', duration: 3000);
    expect(await repo.setTrim(short, null, null), isNull);
  });

  test('trimMany (R-394): 4:00, 3:00, 0:20, an episode; N=15 M=10 trims two, skips two', () async {
    final a = await add('/a.mp3'), b = await add('/b.mp3', duration: 180000), c = await add('/c.mp3', duration: 20000);
    final e = await add('/e.mp3', kind: kEpisodeKind);
    final r = await repo.trimMany([a, b, c, e], skipStartMs: 15000, cutEndMs: 10000);
    expect((r.trimmed, r.skipped), (2, 2));
    var t = await get(a);
    expect((t.trimStartMs, t.trimEndMs, t.trimUpdatedAt), (15000, 230000, 777));
    t = await get(b);
    expect((t.trimStartMs, t.trimEndMs), (15000, 170000));
    for (final id in [c, e]) {
      t = await get(id);
      expect((t.trimStartMs, t.trimEndMs), (null, null));
    }
    // Only the end: the start trim already there is kept.
    await repo.trimMany([a], skipStartMs: 0, cutEndMs: 5000);
    t = await get(a);
    expect((t.trimStartMs, t.trimEndMs), (15000, 235000));
    // Only the start: the end trim is kept, not erased.
    await repo.trimMany([a], skipStartMs: 20000, cutEndMs: 0);
    t = await get(a);
    expect((t.trimStartMs, t.trimEndMs), (20000, 235000));
  });
}
