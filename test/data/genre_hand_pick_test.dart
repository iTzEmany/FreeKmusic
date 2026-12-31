import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';
import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/core/genres/genre_pick.dart';
import 'package:codecore/core/genres/genre_table.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/services/library/track_editor.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

class _Tags implements TagReader {
  _Tags([this.info = const TagInfo(failed: true)]);

  final TagInfo info;

  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => info;
}

// Phase 273.5: the genre typed by hand, and the choice by hand through a merge of duplicates.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late GenrePickRepository picks;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    picks = GenrePickRepository(db);
    for (var i = 1; i <= 3; i++) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
            path: '/m/$i.mp3', title: 'S$i', albumKey: 'a|b', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: i,
            genre: const Value('Pop'),
          ));
    }
    await picks.refresh();
  });
  tearDown(() => db.close());

  test('the genre text changed in «Modifica i dati del brano» is the choice by hand; emptied, it is given back', () async {
    final editor = TrackEditor(db, _Tags());
    Future<Track> row() => (db.select(db.tracks)..where((t) => t.id.equals(1))).getSingle();
    await editor.save(await row(), const TrackEdit(title: 'S1 new', genre: 'Pop'));
    expect((await picks.pickOf(1))!.byHand, isFalse);
    await editor.save(await row(), const TrackEdit(title: 'S1', genre: 'Trap'));
    expect(await picks.pickOf(1), (genre: 'hiphop', style: 'hiphop.trap', byHand: true));
    // A name the table does not know stays a file label.
    await editor.save(await row(), const TrackEdit(title: 'S1', genre: 'Zeuhl'));
    expect((await picks.pickOf(1))!.byHand, isFalse);
    await editor.save(await row(), const TrackEdit(title: 'S1', genre: 'Trap'));
    await editor.save(await row(), const TrackEdit(title: 'S1'));
    expect(await picks.pickOf(1), (genre: null, style: null, byHand: false));
  });

  test('a song edited by hand takes the genre the sources give; a choice by hand does not move', () async {
    final db1 = db.update(db.tracks)..where((t) => t.id.isIn([1, 2]));
    await db1.write(const TracksCompanion(userEdited: Value(true), genre: Value('Rock')));
    await db.delete(db.trackGenres).go();
    await picks.setManual([2], 'jazz');
    for (final id in [1, 2]) {
      await picks.saveLabels(GenrePickRepository.trackScope(id), GenreSource.musicbrainz, {'trap': 3});
    }
    await picks.refresh();
    expect(await picks.pickOf(1), (genre: 'hiphop', style: 'hiphop.trap', byHand: false));
    expect(await picks.pickOf(2), (genre: 'jazz', style: null, byHand: true));
  });

  test('metadata received from another device is not a choice by hand', () async {
    await TrackWriteRepository(db).applyReceivedMeta(1, const TrackMeta(genre: 'Trap'));
    await picks.refresh();
    expect((await picks.pickOf(1))!.byHand, isFalse);
  });

  test('«Ricontrolla»: every mark goes, the labels and the choices by hand stay', () async {
    final scopes = [GenrePickRepository.trackScope(1), 'al:k', 'ar:band'];
    for (final s in scopes) {
      await picks.saveLabels(s, GenreSource.musicbrainz, {'trap': 1, '': -5});
    }
    await picks.saveLabels(scopes.first, GenreSource.file, {'': -5});
    await picks.setManual([1], 'jazz');
    await picks.reaskAll();
    final left = await db.select(db.genreLabels).get();
    expect([for (final l in left) l.label], everyElement('trap'));
    expect(left.map((l) => l.scopeKey), unorderedEquals(scopes));
    expect((await picks.pickOf(1))!.byHand, isTrue);
  });

  test('duplicates: the kept song keeps its own choice, else takes the other one', () async {
    await picks.setManual([2], 'rock', 'rock.grunge');
    await DuplicateRepository(db).merge(1, [2]);
    await picks.refresh();
    expect(await picks.pickOf(1), (genre: 'rock', style: 'rock.grunge', byHand: true));
    await picks.setManual([3], 'jazz');
    await DuplicateRepository(db).merge(1, [3]);
    expect((await picks.pickOf(1))!.genre, 'rock');
  });

  Future<Track> row(int id) => (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();

  test('duplicates with two choices by hand: the kept song\'s wins', () async {
    await picks.setManual([1], 'rock');
    await picks.setManual([2], 'jazz');
    await DuplicateRepository(db).merge(1, [2]);
    expect((await picks.pickOf(1))!.genre, 'rock');
  });

  test('an automatic correction is not a choice by hand', () async {
    await TrackEditor(db, _Tags()).save(await row(1), const TrackEdit(title: 'S1', genre: 'Trap'), markEdited: false);
    await picks.refresh();
    expect((await picks.pickOf(1))!.byHand, isFalse);
  });

  test('restoring the file tags gives back the automatic genre and asks again', () async {
    final editor = TrackEditor(db, _Tags(const TagInfo(title: 'S1', genre: 'Pop', genres: ['Pop'])));
    await editor.save(await row(1), const TrackEdit(title: 'S1 wrong', genre: 'Metal'));
    await picks.saveLabels('t:1', GenreSource.file, {'': -1});
    await editor.restoreFromFile(await row(1));
    await picks.refresh();
    expect(await picks.pickOf(1), (genre: 'pop', style: null, byHand: false));
    expect(await picks.askedDay('t:1', GenreSource.file), isNull, reason: 'the title changed back');
  });

  /// An album with styles from Discogs, its songs through the genre part.
  Future<void> albumStyles(String key) async {
    await db.customStatement("UPDATE tracks SET album = 'b', artist = 'a', album_key = '$key'");
    await picks.saveLabels('al:$key', GenreSource.discogs, {'Electronic': 1, 'Disco': 2, '': -1});
    for (var i = 1; i <= 3; i++) {
      await picks.saveLabels('t:$i', GenreSource.file, {'': -1});
    }
    await picks.refresh();
    expect(await picks.pickOf(1), (genre: 'electronic', style: 'electronic.disco', byHand: false));
  }

  Future<void> kept() async {
    await picks.refresh();
    expect(await picks.pickOf(1), (genre: 'electronic', style: 'electronic.disco', byHand: false));
    expect(await picks.askedDay('t:1', GenreSource.file), isNull, reason: 'the new key goes through the part again');
  }

  test('a new album artist keeps the album styles, one song or the whole album', () async {
    await albumStyles('a|b');
    await TrackEditor(db, _Tags()).saveMany([await row(1)], album: 'b', albumArtist: 'Other');
    expect((await row(1)).albumKey, isNot('a|b'));
    await kept();
    final one = await row(2);
    await TrackEditor(db, _Tags()).save(one, TrackEdit(title: one.title, artist: 'a', album: 'b', albumArtist: 'Third', genre: 'Pop'));
    await picks.refresh();
    expect((await picks.pickOf(2))!.style, 'electronic.disco');
  });

  test('another album name asks again, and takes nothing of the old one', () async {
    await albumStyles('a|b');
    await TrackEditor(db, _Tags()).saveMany([await row(1)], album: 'c', albumArtist: '');
    await picks.refresh();
    expect((await picks.pickOf(1))!.genre, 'pop');
    expect(await picks.askedDay('t:1', GenreSource.file), isNull);
  });

  test('a downloaded stream keeps its album styles, and so does «Libera spazio»', () async {
    final tmp = tempDir('genre_dl');
    final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: tmp.path, addedAt: 1));
    await db.customStatement('DELETE FROM tracks WHERE id > 1');
    await albumStyles('stream|a|b');
    await db.customStatement("UPDATE tracks SET kind = 2, path = 'stream:youtube:abcdefghijk' WHERE id = 1");
    final file = File('${tmp.path}/s.m4a')..writeAsStringSync('x');
    final streams = StreamRowRepository(db);
    await streams.promoteStreamRow('youtube:abcdefghijk', file.path, folder, file);
    expect((await row(1)).albumKey, 'a|b');
    await kept();
    await picks.saveLabels('t:1', GenreSource.file, {'': -1});
    await db.customStatement("DELETE FROM genre_labels WHERE scope_key = 'al:stream|a|b'");
    await streams.demoteToStream(1, 'youtube:abcdefghijk');
    expect((await row(1)).albumKey, 'stream|a|b');
    await kept();
  });

  test('a style typed by hand with other case or spaces is the same style', () async {
    await picks.setManual([1], 'pop', customStyleId('pop', 'Mio genere'));
    await picks.setManual([2], 'pop', customStyleId('pop', ' mio  GENERE '));
    expect((await picks.pickOf(2))!.style, 'pop.u:Mio genere');
  });
}
