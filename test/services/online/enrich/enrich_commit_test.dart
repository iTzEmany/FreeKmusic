import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart' show CoverResult;
import 'package:codecore/services/online/enrich/enrich_commit.dart';
import 'package:codecore/services/online/enrich/enrich_gather.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:codecore/services/online/enrich/enrich_writer.dart';
import 'package:codecore/services/online/catalog/itunes_client.dart';
import 'package:codecore/services/online/enrich/metadata_resolver.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// 181.7 step 5 (F-127): `EnrichCommitter.commitOne` / `_commitMeta` on gathered
/// answers built by hand (no network): what lands in `tracks` and `track_enrich`,
/// and what an existing value, a hand edit or a lyrics-by-user flag protects.
const _now = 1000000000;
var _n = 0;

void main() {
  late AppDatabase db;
  late TrackRepository tracks;
  late EnrichCommitter committer;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tracks = TrackRepository(db);
    committer = EnrichCommitter(db, tracks, EnrichWriter(db, tracks));
  });
  tearDown(() => db.close());

  Future<int> add({
    String title = 'Song',
    String? artist = 'Band',
    String? album,
    int? year,
    String? genre,
    int? trackNumber,
    String? isrc,
    String? lyricsPlain,
    String? lyricsSynced,
    bool userEdited = false,
    int kind = 0,
    String albumKey = 'band|?',
  }) async {
    final path = kind == 2 ? 'stream:youtube:aaaaaaaaaaa' : '/m/song${_n++}.mp3';
    return db.into(db.tracks).insert(TracksCompanion.insert(
        path: path,
        title: title,
        albumKey: albumKey,
        format: 'mp3',
        sizeBytes: 1,
        mtimeMs: 1,
        addedAt: 1,
        artist: Value(artist),
        album: Value(album),
        year: Value(year),
        genre: Value(genre),
        trackNumber: Value(trackNumber),
        isrc: Value(isrc),
        lyricsPlain: Value(lyricsPlain),
        lyricsSynced: Value(lyricsSynced),
        userEdited: Value(userEdited),
        kind: Value(kind)));
  }

  EnrichGather gather(int id, {ItunesMatch? match, int? disc, String? isrc, String? plain, String? synced, bool metaAsked = true}) {
    final g = EnrichGather(id, {EnrichPart.meta: PartOutcome.skipped, EnrichPart.lyrics: PartOutcome.skipped})
      ..now = _now
      ..mode = AskMode.due
      ..metaAsked = metaAsked
      ..plain = plain
      ..synced = synced;
    if (match != null) g.meta = ResolvedMeta(match, 'itunes', disc: disc, isrc: isrc);
    return g;
  }

  Future<Track> row(int id) async => (await tracks.getById(id))!;
  Future<TrackEnrichData?> enrich(int id) =>
      (db.select(db.trackEnrich)..where((e) => e.trackId.equals(id))).getSingleOrNull();

  const full = ItunesMatch(title: 'Other title', artist: 'Other artist', album: 'Alb', year: 1999, genre: 'Rock', trackNumber: 4);

  test('an empty row gets album, year, genre, track number and ISRC; the match is «found», the meta mark is cleared', () async {
    final id = await add();
    final g = gather(id, match: full, disc: 2, isrc: 'ISRC1');
    await committer.commitOne(g);
    final t = await row(id);
    expect((t.album, t.year, t.genre, t.trackNumber, t.discNumber, t.isrc), ('Alb', 1999, 'Rock', 4, 2, 'ISRC1'));
    expect(g.out[EnrichPart.meta], PartOutcome.found);
    expect(g.marks[EnrichPart.meta], isNull);
    expect(g.marks.containsKey(EnrichPart.meta), isTrue);
    expect(t.enrichStatus, EnrichStatus.found.code);
  });

  test('title and artist are never written, whatever the match says', () async {
    final id = await add(title: 'Mine', artist: 'Me');
    await committer.commitOne(gather(id, match: full));
    final t = await row(id);
    expect((t.title, t.artist), ('Mine', 'Me'));
  });

  test('a value already on the row is not overwritten; only the empty fields are filled', () async {
    final id = await add(album: 'Own album', year: 2001, genre: 'Pop');
    await committer.commitOne(gather(id, match: full));
    final t = await row(id);
    expect((t.album, t.year, t.genre), ('Own album', 2001, 'Pop'));
    expect(t.trackNumber, 4, reason: 'the one empty field is filled');
  });

  test('a row with everything filled and a match with nothing new settles meta as «nothing» with a mark at now', () async {
    final id = await add(album: 'A', year: 1, genre: 'G', trackNumber: 1, isrc: 'X');
    final g = gather(id, match: full, isrc: 'OTHER');
    await committer.commitOne(g);
    final t = await row(id);
    expect((t.album, t.year, t.genre, t.trackNumber, t.isrc), ('A', 1, 'G', 1, 'X'));
    expect(g.out[EnrichPart.meta], PartOutcome.none);
    expect((await enrich(id))!.metaNoneAt, _now);
  });

  test('a row edited by hand keeps its album (not fillable) while year and genre are still filled', () async {
    final id = await add(userEdited: true);
    await committer.commitOne(gather(id, match: full));
    final t = await row(id);
    expect(t.album, isNull);
    expect((t.year, t.genre), (1999, 'Rock'));
  });

  test('the disc number comes from the resolver only while the row has none, and only when the track number is still empty', () async {
    const discOnly = ItunesMatch(title: 't', artist: 'a');
    final a = await add(year: 1, genre: 'g', album: 'a');
    await committer.commitOne(gather(a, match: discOnly, disc: 3));
    expect((await row(a)).discNumber, 3, reason: 'a disc alone is enough to fill');
    await db.customStatement('UPDATE tracks SET disc_number = 1 WHERE id = $a');
    await committer.commitOne(gather(a, match: discOnly, disc: 5));
    expect((await row(a)).discNumber, 1);

    final b = await add(year: 1, genre: 'g', album: 'a', trackNumber: 7);
    await committer.commitOne(gather(b, match: discOnly, disc: 3));
    expect((await row(b)).discNumber, isNull, reason: 'CHAR: with a track number already there the disc is not asked for');
  });

  test('lyrics: written on an empty row; an existing text, or one chosen by the user, is never replaced', () async {
    final empty = await add();
    final g1 = gather(empty, plain: 'la la', synced: '[00:01.00]la');
    await committer.commitOne(g1);
    final t = await row(empty);
    expect((t.lyricsPlain, t.lyricsSynced), ('la la', '[00:01.00]la'));

    final has = await add(lyricsPlain: 'mine');
    final g2 = gather(has, plain: 'theirs', synced: '[00:01.00]theirs');
    g2.out[EnrichPart.lyrics] = PartOutcome.found;
    g2.out[EnrichPart.synced] = PartOutcome.found;
    await committer.commitOne(g2);
    final k = await row(has);
    expect(k.lyricsPlain, 'mine');
    expect(k.lyricsSynced, '[00:01.00]theirs', reason: 'plain is kept, but a missing synced text is still filled');
    expect(g2.out[EnrichPart.lyrics], PartOutcome.skipped);
  });

  test('lyrics by the user: nothing is written and both lyrics parts are left alone', () async {
    final id = await add();
    await db.into(db.trackEnrich).insert(TrackEnrichCompanion(trackId: Value(id), lyricsByUser: const Value(true)));
    final g = gather(id, plain: 'auto', synced: '[00:01.00]auto');
    g.out[EnrichPart.lyrics] = PartOutcome.found;
    g.out[EnrichPart.synced] = PartOutcome.found;
    await committer.commitOne(g);
    final t = await row(id);
    expect((t.lyricsPlain, t.lyricsSynced), (null, null));
    expect((g.out[EnrichPart.lyrics], g.out[EnrichPart.synced]), (PartOutcome.skipped, PartOutcome.skipped));
  });

  test('a streamed shadow row gets its fields but keeps its stream album key', () async {
    final id = await add(kind: 2, albumKey: 'stream|youtube:aaaaaaaaaaa');
    await committer.commitOne(gather(id, match: full));
    final t = await row(id);
    expect(t.album, 'Alb');
    expect(t.albumKey, 'stream|youtube:aaaaaaaaaaa');
  });

  test('the cover: nothing else to fill and a downloaded cover for this album: saved on the album, meta is «found»', () async {
    final id = await add(album: 'A', year: 1, genre: 'G', trackNumber: 1, albumKey: 'band|a');
    final g = gather(id, match: const ItunesMatch(title: 't', artist: 'a', artworkUrl: 'http://x/c.jpg'))
      ..cover = CoverResult.saved
      ..coverAlbum = 'band|a';
    await committer.commitOne(g);
    final t = await row(id);
    expect(t.hasCover, isTrue);
    expect(t.coverKey, isNotNull);
    expect(g.out[EnrichPart.meta], PartOutcome.found);
  });

  test('the cover for another album (the row changed meanwhile) is not applied; a failed download leaves meta «failed», no mark', () async {
    final id = await add(album: 'A', year: 1, genre: 'G', trackNumber: 1, albumKey: 'band|a');
    final g = gather(id, match: const ItunesMatch(title: 't', artist: 'a', artworkUrl: 'http://x/c.jpg'))
      ..cover = CoverResult.saved
      ..coverAlbum = 'band|other';
    await committer.commitOne(g);
    expect((await row(id)).hasCover, isFalse);
    expect(g.out[EnrichPart.meta], PartOutcome.failed);
    expect(g.marks.containsKey(EnrichPart.meta), isFalse);
  });

  test('a cover source with no file settles meta as «nothing» with a mark', () async {
    final id = await add(album: 'A', year: 1, genre: 'G', trackNumber: 1, albumKey: 'band|a');
    final g = gather(id, match: const ItunesMatch(title: 't', artist: 'a', artworkUrl: 'http://x/c.jpg'))
      ..cover = CoverResult.sourceHasNoFile;
    await committer.commitOne(g);
    expect(g.out[EnrichPart.meta], PartOutcome.none);
    expect((await enrich(id))!.metaNoneAt, _now);
  });

  test('a track deleted while the sources were asked: every part skipped, nothing written, no recognition', () async {
    final id = await add();
    final g = gather(id, match: full);
    await (db.delete(db.tracks)..where((t) => t.id.equals(id))).go();
    expect(await committer.commitOne(g), isNull);
    expect(g.out.values.toSet(), {PartOutcome.skipped});
    expect(g.rec, isNull);
    expect(await enrich(id), isNull);
  });

  test('instrumental from the lyrics source is written to track_enrich with the marks', () async {
    final id = await add();
    final g = gather(id)..instrumental = true;
    await committer.commitOne(g);
    expect((await enrich(id))!.instrumental, isTrue);
  });
}
