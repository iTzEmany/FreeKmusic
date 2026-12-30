import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_traits_repository.dart';
import 'package:codecore/services/traits/language_refresh.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late TrackTraitsRepository repo;
  final asked = <String>[];

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TrackTraitsRepository(db);
    asked.clear();
  });
  tearDown(() => db.close());

  Future<TextLanguages> detect(String text) async {
    asked.add(text);
    return (main: text.contains('ciao') ? 'it' : 'en', second: null);
  }

  Future<int> song(int n, {String? synced}) => db.into(db.tracks).insert(
    TracksCompanion.insert(
      path: '/m/$n.mp3',
      title: 't$n',
      albumKey: 'k',
      format: 'mp3',
      sizeBytes: 1,
      mtimeMs: 1,
      addedAt: 1,
      lyricsSynced: Value(synced),
    ),
  );

  Future<List<String>> langs(int id) async => (await repo.watchTraits(id).first).langs;

  Future<void> setLyrics(int id, String? text) => (db.update(db.tracks)..where((t) => t.id.equals(id))).write(
    TracksCompanion(lyricsSynced: Value(text), lyricsPlain: const Value(null)),
  );

  test('times and LRC headers are removed, the lines stay', () {
    expect(
      stripLrc('[ar:Someone]\n[ti:Song]\n[00:01.20]ciao <00:02.00>mondo\n[Chorus]\n[01:02]again'),
      '\n\nciao mondo\n[Chorus]\nagain',
    );
  });

  test('a changed text is read again, a removed one becomes unknown', () async {
    final id = await song(1, synced: '[00:01.00]ciao');
    expect(await refreshLanguages(repo, detect), 1);
    expect(asked, ['ciao']);
    expect(await langs(id), ['it']);
    expect(await refreshLanguages(repo, detect), 0);

    await setLyrics(id, '[00:01.00]hello');
    await refreshLanguages(repo, detect);
    expect(await langs(id), ['en']);

    await setLyrics(id, null);
    asked.clear();
    expect(await refreshLanguages(repo, detect), 1);
    expect(asked, isEmpty);
    expect(await langs(id), isEmpty);
    expect(await refreshLanguages(repo, detect), 0);
  });

  test('a bridge that does not load leaves every text to read', () async {
    final id = await song(1, synced: 'ciao');
    await expectLater(
      refreshLanguages(repo, detect, prepare: () async => throw Exception('no library')),
      throwsException,
    );
    expect(asked, isEmpty);
    expect(await refreshLanguages(repo, detect), 1);
    expect(await langs(id), ['it']);
  });

  test('more songs than a block are all read; one failing text does not stop the rest', () async {
    for (var i = 0; i < 205; i++) {
      await song(i, synced: i == 0 ? 'boom' : 'ciao');
    }
    final n = await refreshLanguages(repo, (t) async => t == 'boom' ? throw Exception('no') : await detect(t));
    expect(n, 205);
    expect(asked, hasLength(204));
    expect(await repo.staleTexts(), isEmpty);
  });
}
