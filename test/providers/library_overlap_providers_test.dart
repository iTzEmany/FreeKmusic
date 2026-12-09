import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/library_queries.dart' show ArtistSummary;
import 'package:codecore/providers/library_overlap_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_ytm.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<void> song(String title, String artist) => db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/$title.mp3',
        title: title,
        artist: Value(artist),
        albumKey: 'k',
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
      ));

  /// Reads the overlap of [name]; the artist list is one entry, [key], and its tracks are the rows of [byArtist].
  Future<bool Function(String title)> overlap(String name, {required String key, required String byArtist}) async {
    final rows = await (db.select(db.tracks)..where((t) => t.artist.equals(byArtist))).get();
    c = ProviderContainer(overrides: [
      artistsProvider.overrideWith((_) => Stream.value([ArtistSummary(key: key, name: byArtist, trackCount: rows.length, albumCount: 1)])),
      artistTracksProvider.overrideWith((ref, k) => Stream.value(k == key ? rows : const [])),
    ]);
    c.listen(artistsProvider, (_, _) {}); // a provider nobody listens to is paused, its future never completes
    c.listen(artistTracksProvider(key), (_, _) {});
    await c.read(artistsProvider.future);
    c.listen(localOverlapProvider(name), (_, _) {}); // keeps the autoDispose provider alive
    await c.read(artistTracksProvider(key).future);
    return (title) => c.read(localOverlapProvider(name)).owns(ytmSong('x', title));
  }

  test('marks the online songs the library already has by the artist, ignoring edition tags', () async {
    await song('Bohemian Rhapsody', 'Queen');
    await song('Yesterday', 'The Beatles');
    final owns = await overlap('QUEEN', key: 'queen', byArtist: 'Queen');
    expect(owns('Bohemian Rhapsody (Remastered 2011)'), isTrue);
    expect(owns('Yesterday'), isFalse); // another artist's song
    expect(owns('Under Pressure'), isFalse);
  });

  test('an artist with no songs in the library owns nothing', () async {
    await song('Bohemian Rhapsody', 'Queen');
    final owns = await overlap('Muse', key: 'muse', byArtist: 'Muse');
    expect(owns('Bohemian Rhapsody'), isFalse);
  });
}
