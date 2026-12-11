import 'package:codecore/core/constants.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/playlist_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/l10n/app_localizations_en.dart';
import 'package:codecore/l10n/l10n_ext.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a playlist never gets an empty name (F-714): blank create falls back, blank rename is refused', () async {
    final repo = PlaylistRepository(db);
    final blank = await repo.create('   ');
    final named = await repo.create('  Mix  ');
    await repo.rename(named, '  \t ');
    await repo.rename(blank, ' Jazz ');
    final names = {for (final p in await db.select(db.playlists).get()) p.id: p.name};
    expect(names[named], 'Mix', reason: 'a blank rename changes nothing');
    expect(names[blank], 'Jazz');
    expect(await repo.create(''), isNot(blank));
    expect((await db.select(db.playlists).get()).last.name, kUnnamedPlaylist);
  });

  test('watchCounts: a hidden and a missing row are told apart from the listed ones', () async {
    final repo = TrackRepository(db);
    Future<void> add(String path, {bool ignored = false, bool missing = false}) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: path, title: path, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        ignored: Value(ignored), missing: Value(missing), durationMs: const Value(1000)));
    await add('/a');
    await add('/b');
    await add('/hidden', ignored: true);
    await add('/gone', missing: true);
    expect(await repo.watchCounts().first, (visible: 2, hidden: 1, durationMs: 2000));
  });

  test('the UI default is localized, the stored fallback stays the last resort', () {
    final en = AppLocalizationsEn();
    expect(en.playlistNameOrUnnamed('  '), 'Unnamed');
    expect(en.playlistNameOrUnnamed(' Mix '), 'Mix');
  });

  test('same for a smart playlist', () async {
    final repo = SmartPlaylistRepository(db, TrackRepository(db));
    final id = await repo.create(name: ' ', rules: 'artist:x');
    expect((await repo.get(id))!.name, kUnnamedPlaylist);
    await repo.update(id, name: '   ');
    expect((await repo.get(id))!.name, kUnnamedPlaylist);
    await repo.update(id, name: ' Rock ');
    expect((await repo.get(id))!.name, 'Rock');
  });
}
