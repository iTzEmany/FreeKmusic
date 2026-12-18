import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/trim_policy.dart';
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

  test('a duration change over 2 s drops both points and dates it', () async {
    final drop = TrimPolicy.onDurationChanged(await trimmed(), 285000, 999)!;
    expect(drop.trimStartMs.value, isNull);
    expect(drop.trimEndMs.value, isNull);
    expect(drop.trimUpdatedAt.value, 999);
  });

  test('within 2 s, or with no trim, nothing changes', () async {
    expect(TrimPolicy.onDurationChanged(await trimmed(), 281000, 1), isNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(), 282000, 1), isNull);
    expect(TrimPolicy.onDurationChanged(await trimmed(start: null, end: null), 400000, 1), isNull);
  });
}
