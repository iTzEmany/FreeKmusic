import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/database_providers.dart' show databaseProvider;
import 'package:codecore/providers/external_share_actions.dart';
import 'package:codecore/providers/external_share_provider.dart';
import 'package:codecore/providers/online_collection_providers.dart' show saveToLibrary;
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_share.dart';

void main() {
  late AppDatabase db;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  Future<Track> add(String name, {String? lyrics}) async {
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$name.mp3', title: name, albumKey: 'k$name', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, lyricsPlain: Value(lyrics)));
    return (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();
  }

  test('metaLoader reloads full rows: a light row (no lyrics) still shares the lyrics of the db', () async {
    final full = await add('a', lyrics: 'the words');
    final light = full.copyWith(lyricsPlain: const Value(''));
    final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db), externalShareProvider.overrideWithValue(FakeShare())]);
    addTearDown(c.dispose);
    final metas = await c.read(externalShareActionsProvider).metaLoader!([light]);
    expect(metas[full.id]!.lyricsPlain, 'the words');
  });

  testWidgets('saveToLibrary: with a row missing in the middle, each found row gets its own meta', (t) async {
    final a = await t.runAsync(() => add('a')), b = await t.runAsync(() => add('b')), c = await t.runAsync(() => add('c'));
    late WidgetRef ref;
    await t.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: Consumer(builder: (_, r, _) {
        ref = r;
        return const SizedBox();
      }),
    ));
    await t.runAsync(() => saveToLibrary(
          ref,
          'L',
          [TrackReady.library(a!), const TrackNotFound(), TrackReady.library(c!)],
          metas: const [TrackMeta(lyricsPlain: 'for a'), TrackMeta(lyricsPlain: 'for the gone one'), TrackMeta(lyricsPlain: 'for c')],
        ));
    final rows = (await t.runAsync(() => db.select(db.tracks).get()))!;
    expect({for (final r in rows) r.title: r.lyricsPlain}, {'a': 'for a', 'b': null, 'c': 'for c'});
    expect(b, isNotNull);
  });
}
