import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/repositories/track_trim.dart';
import 'package:codecore/data/rules/rule_parser.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Rules by duration, sorting and totals use the trimmed duration (D-1064); SQL and Dart agree.

void main() {
  late AppDatabase db;
  late TrackRepository repo;
  final now = DateTime(2026, 10, 16, 12);

  Future<int> add(String n, int ms, {int? start, int? end}) => db.into(db.tracks).insert(TracksCompanion.insert(
    path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
    durationMs: Value(ms), trimStartMs: Value(start), trimEndMs: Value(end),
  ));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackRepository(db);
  });
  tearDown(() => db.close());

  Future<Set<String>> run(String rule) async =>
      {for (final t in await repo.watchByRules(parseRules(rule).expr, now: now).first) t.title};

  test('a rule by duration reads the trimmed length', () async {
    await add('whole', 240000);
    await add('cut', 240000, start: 35000, end: 50000); // 15 s
    await add('tail', 240000, start: 200000); // 40 s
    expect(await run('durata<60s'), {'cut', 'tail'});
    expect(await run('durata>=200s'), {'whole'});
  });

  test('SQL and Dart agree on the trimmed duration', () async {
    final ids = [await add('a', 240000), await add('b', 240000, start: 10000, end: 15000), await add('c', 240000, end: 100000), await add('d', 0, start: 5000)];
    for (final id in ids) {
      final t = (await (db.select(db.tracks)..where((r) => r.id.equals(id))).getSingle());
      final sql = await db.customSelect('SELECT ${playedDurationSql()} AS d FROM tracks WHERE id = ?', variables: [Variable.withInt(id)]).getSingle();
      expect(sql.read<int>('d'), playedDurationMs(t), reason: t.title);
    }
  });

  test('sorting by duration follows the trimmed length', () async {
    await add('long', 300000, start: 0, end: 100000);
    await add('short', 120000);
    await add('mid', 240000, start: 100000);
    final order = await db.customSelect('SELECT title FROM tracks ORDER BY ${playedDurationSql()} DESC').get();
    expect([for (final r in order) r.read<String>('title')], ['mid', 'short', 'long']);
  });
}
