import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/duplicate_repository.dart';
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/services/library/track_editor.dart';
import 'package:codecore/core/tags/tag_reader.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tags implements TagReader {
  @override
  Future<TagInfo> read(String path, {bool withCover = true}) async => const TagInfo(failed: true);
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
    await editor.save(await row(), const TrackEdit(title: 'S1', genre: 'Zeuhl'));
    expect(await picks.pickOf(1), (genre: 'other', style: 'other.u:Zeuhl', byHand: true));
    await editor.save(await row(), const TrackEdit(title: 'S1'));
    expect(await picks.pickOf(1), (genre: null, style: null, byHand: false));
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
}
