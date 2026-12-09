import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/tag_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';

// More than one 500-id chunk through the repositories: a chunk size of 100000 would fail these.
const _n = 1200;

void main() {
  late AppDatabase db;
  late TrackRepository tracks;
  late StreamRowRepository streamRows;
  late List<int> ids; // insertion order; track i is in album 'a{i}'

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tracks = TrackRepository(db);
    streamRows = StreamRowRepository(db);
    await db.batch((b) => b.insertAll(db.tracks, [
          for (var i = 0; i < _n; i++)
            TracksCompanion.insert(
              path: i.isEven ? '/$i.mp3' : 'stream:y$i',
              title: 'T$i',
              albumKey: 'a$i',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
              kind: Value(i.isEven ? kMusicKind : kStreamKind),
              trackNumber: Value(i),
            ),
        ]));
    ids = (await db.select(db.tracks).get()).map((t) => t.id).toList()..sort();
  });
  tearDown(() => db.close());

  test('getByIds and getByIdsLight return every row in the order asked, across chunks', () async {
    final asked = ids.reversed.toList();
    expect((await tracks.getByIds(asked)).map((t) => t.id), asked);
    expect((await tracks.getByIdsLight(asked)).map((t) => t.id), asked);
  });

  test('streamRowsAmong finds the stream rows among 1200 ids', () async {
    final rows = await streamRows.streamRowsAmong(ids);
    expect(rows, hasLength(_n ~/ 2));
    expect(rows.every((r) => r.kind == kStreamKind), isTrue);
  });

  test('countsAmong sums across chunks and counts a repeated id once', () async {
    final repo = TagRepository(db);
    final tag = await repo.create('x');
    await repo.assign(ids, tag);
    expect(await repo.countsAmong(ids), {tag: _n});
    // The id repeated in the first and the last chunk.
    expect(await repo.countsAmong([...ids, ids.first]), {tag: _n});
  });

  test('tracksOfAlbums keeps the album order across chunks and expands a repeated key once per occurrence', () async {
    final keys = [for (var i = _n - 1; i >= 0; i--) 'a$i'];
    final out = await tracks.tracksOfAlbums(keys);
    // Stream rows are visible only when saved: only the even (device) rows are in the library.
    expect(out.map((t) => t.albumKey), [for (final k in keys) if (int.parse(k.substring(1)).isEven) k]);
    // Keys repeated across the chunk boundary: each occurrence lists the album's tracks once (not once per chunk).
    final again = await tracks.tracksOfAlbums([...keys, 'a0', 'a2']);
    expect(again.map((t) => t.albumKey), [...out.map((t) => t.albumKey), 'a0', 'a2']);
  });
}
