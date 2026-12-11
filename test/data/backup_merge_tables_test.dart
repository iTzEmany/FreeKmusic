@Timeout(Duration(minutes: 3)) // loaded machine: the first test pays a ~20 s cold start (sqlite load), each merge spawns an isolate (~3 s); alone 0.4 s
library;

import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/backup_merge_helpers.dart';
import 'package:codecore/data/repositories/backup_merge_tables.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/stream_key.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

Future<void> addTracks(AppDatabase db, {String? coverKeyOfA}) async {
  final folder = await db.into(db.folders).insert(FoldersCompanion.insert(path: '/music', addedAt: 1));
  for (final n in ['a', 'b']) {
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/music/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder),
        coverKey: Value(n == 'a' ? coverKeyOfA : null), hasCover: Value(n == 'a' && coverKeyOfA != null)));
  }
}

void main() {
  late Directory dir;
  late AppDatabase local;
  late File backup;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Backup DB: track 'a' (id 1) and 'c' (id 2, unknown here), with data on both.
  Future<void> buildBackup({String? coverKey}) async {
    final b = AppDatabase(NativeDatabase(backup));
    final folder = await b.into(b.folders).insert(FoldersCompanion.insert(path: '/other', addedAt: 1));
    for (final n in ['a', 'c']) {
      await b.into(b.tracks).insert(TracksCompanion.insert(
          path: '/other/$n.mp3', title: n, albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
          artist: const Value('Art'), durationMs: const Value(60000), folderId: Value(folder),
          coverKey: Value(n == 'a' ? coverKey : null), hasCover: Value(n == 'a' && coverKey != null)));
    }
    await b.into(b.plays).insert(PlaysCompanion.insert(
        trackId: 1, playedAt: 1000, msPlayed: const Value(5000), context: const Value(2), contextName: const Value('Mix'), contextUuid: const Value('u-1')));
    await b.into(b.plays).insert(PlaysCompanion.insert(trackId: 2, playedAt: 2000));
    final rock = await b.into(b.userTags).insert(UserTagsCompanion.insert(name: 'Rock', color: const Value(3)));
    await b.into(b.trackTags).insert(TrackTagsCompanion.insert(trackId: 1, tagId: rock));
    await b.into(b.trackTags).insert(TrackTagsCompanion.insert(trackId: 2, tagId: rock));
    await b.into(b.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Mine', rules: 'tag:Rock', createdAt: 5));
    await b.into(b.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Same', rules: 'x', createdAt: 5));
    final pod = await b.into(b.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'Pod', addedAt: 1, language: const Value('it')));
    await b.into(b.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g1', title: 'E1', audioUrl: 'http://e1', trackId: const Value(1), played: const Value(true), playedAt: const Value(900)));
    await b.into(b.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g2', title: 'E2', audioUrl: 'http://e2', trackId: const Value(2)));
    await b.close();
  }

  Future<TablesMergeReport> merge({Directory? covers}) async =>
      mergeBackupTables(local, backup, await PlaylistSyncRepository(local).resolver(), coversDir: covers);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('mt');
    backup = File('${dir.path}/codecore.sqlite');
    local = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await local.close();
    dir.deleteSync(recursive: true);
  });

  test('plays of a recognised track arrive; the others are counted as unlinked', () async {
    await addTracks(local);
    await buildBackup();
    final r = await merge();
    expect((r.playsAdded, r.playsUnlinked), (1, 1));
    final p = await local.select(local.plays).getSingle();
    expect((p.playedAt, p.msPlayed, p.context, p.contextName, p.contextUuid), (1000, 5000, 2, 'Mix', 'u-1'));
  });

  test('tags arrive by name and sit only on recognised tracks', () async {
    await addTracks(local);
    await local.into(local.userTags).insert(UserTagsCompanion.insert(name: 'rock'));
    await buildBackup();
    final r = await merge();
    expect((r.tagsAdded, r.trackTagsAdded), (0, 1));
    expect((await local.select(local.userTags).get()).length, 1);
  });

  test('a smart playlist with the same name and rules is skipped, other rules make a suffixed copy', () async {
    await addTracks(local);
    await local.into(local.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Same', rules: 'x', createdAt: 1));
    await local.into(local.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Mine', rules: 'other', createdAt: 1));
    await buildBackup();
    final r = await merge();
    expect(r.smartPlaylistsAdded, 1);
    final names = [for (final s in await local.select(local.smartPlaylists).get()) s.name];
    expect(names..sort(), ['Mine', 'Mine (ripristinata)', 'Same']);
  });

  test('podcasts and episodes arrive; the episode track is remapped or null', () async {
    await addTracks(local);
    await buildBackup();
    final r = await merge();
    expect((r.podcastsAdded, r.episodesAdded), (1, 2));
    expect((await local.select(local.podcasts).getSingle()).language, isNull, reason: 'write-only column, no longer written (F-312)');
    final eps = {for (final e in await local.select(local.podcastEpisodes).get()) e.guid: e};
    expect(eps['g1']!.trackId, isNotNull);
    expect((eps['g1']!.played, eps['g1']!.playedAt), (true, 900));
    expect(eps['g2']!.trackId, isNull);
  });

  test('an existing episode keeps the furthest progress', () async {
    await addTracks(local);
    final pod = await local.into(local.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'P', addedAt: 1));
    await local.into(local.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g1', title: 'E1', audioUrl: 'u', playedAt: const Value(5000)));
    await buildBackup();
    final r = await merge();
    expect((r.podcastsAdded, r.episodesAdded), (0, 1));
    final e = await (local.select(local.podcastEpisodes)..where((x) => x.guid.equals('g1'))).getSingle();
    expect((e.played, e.playedAt), (true, 5000));
  });

  test('an old-schema backup does not throw', () async {
    await addTracks(local);
    final db = sqlite3.open(backup.path);
    db.execute('CREATE TABLE tracks (id INTEGER PRIMARY KEY, path TEXT, title TEXT, artist TEXT, duration_ms INTEGER)');
    db.execute('CREATE TABLE plays (track_id INTEGER, played_at INTEGER)');
    db.execute("INSERT INTO tracks VALUES (1, '/x/a.mp3', 'a', 'Art', 60000)");
    db.execute('INSERT INTO plays VALUES (1, 77)');
    db.close();
    final r = await merge();
    expect(r.playsAdded, 1);
    expect((await local.select(local.plays).getSingle()).msPlayed, 0);
  });

  test('an old backup gives its automatic cover to a track with none', () async {
    await addTracks(local);
    await buildBackup(coverKey: 'abc');
    final covers = Directory('${dir.path}/covers')..createSync();
    File('${covers.path}/abc.webp').writeAsBytesSync([1]);
    final r = await merge(covers: covers);
    expect(r.coversLinked, 1);
    final a = await (local.select(local.tracks)..where((t) => t.title.equals('a'))).getSingle();
    expect((a.hasCover, a.coverKey, a.coverSource), (true, 'abc', 0));
  });

  test('what only the local database has survives a merge, and library tracks (kind 0) are not changed', () async {
    // characterization: the table merge never deletes or rewrites local rows.
    await addTracks(local);
    await local.into(local.plays).insert(PlaysCompanion.insert(trackId: 1, playedAt: 7));
    await local.into(local.userTags).insert(UserTagsCompanion.insert(name: 'Mine only'));
    await local.into(local.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Local', rules: 'y', createdAt: 1));
    final tracksBefore = await local.select(local.tracks).get();
    await buildBackup();
    await merge();
    expect((await local.select(local.plays).get()).map((p) => p.playedAt), containsAll([7, 1000]));
    expect((await local.select(local.userTags).get()).map((t) => t.name), containsAll(['Mine only', 'Rock']));
    expect((await local.select(local.smartPlaylists).get()).map((t) => t.name), contains('Local'));
    expect(await local.select(local.tracks).get(), tracksBefore, reason: 'no track row created or changed');
  });

  test('merging twice adds nothing the second time', () async {
    await addTracks(local);
    await buildBackup(coverKey: 'abc');
    final covers = Directory('${dir.path}/covers')..createSync();
    File('${covers.path}/abc.jpg').writeAsBytesSync([1]);
    await merge(covers: covers);
    Future<List<int>> counts() async => [
          (await local.select(local.plays).get()).length,
          (await local.select(local.userTags).get()).length,
          (await local.select(local.trackTags).get()).length,
          (await local.select(local.smartPlaylists).get()).length,
          (await local.select(local.podcasts).get()).length,
          (await local.select(local.podcastEpisodes).get()).length,
        ];
    final first = await counts();
    final r = await merge(covers: covers);
    expect(await counts(), first);
    expect((r.playsAdded, r.tagsAdded, r.trackTagsAdded, r.smartPlaylistsAdded, r.podcastsAdded, r.episodesAdded, r.coversLinked),
        (0, 0, 0, 0, 0, 0, 0));
  });

  test('a play of a stream track is linked to its existing shadow row, otherwise unlinked', () async {
    Future<void> streamTrack(AppDatabase d, String path, {int? at}) async {
      await d.into(d.tracks).insert(TracksCompanion.insert(
          path: path, title: 's', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, kind: const Value(2)));
      if (at != null) await d.into(d.plays).insert(PlaysCompanion.insert(trackId: 1, playedAt: at));
    }

    final path = streamPathOf('youtube:v1');
    final b = AppDatabase(NativeDatabase(backup));
    await streamTrack(b, path, at: 10);
    await b.close();

    await streamTrack(local, path);
    var r = await merge();
    expect((r.playsAdded, r.playsUnlinked), (1, 0));
    expect((await local.select(local.plays).getSingle()).trackId, 1);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    r = await mergeBackupTables(other, backup, await PlaylistSyncRepository(other).resolver());
    expect((r.playsAdded, r.playsUnlinked), (0, 1));
    expect(await other.select(other.tracks).get(), isEmpty);
  });

  test('a smart playlist already copied as «X (ripristinata)» is not copied again', () async {
    await addTracks(local);
    await local.into(local.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Mine (ripristinata)', rules: 'tag:Rock', createdAt: 1));
    await local.into(local.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'Same', rules: 'x', createdAt: 1));
    await buildBackup();
    expect((await merge()).smartPlaylistsAdded, 0);
    expect((await local.select(local.smartPlaylists).get()).length, 2);
  });

  test('restoredName never returns an empty name', () {
    expect(restoredName('  ', {}), 'Senza nome');
    expect(restoredName('', {'Senza nome'}), 'Senza nome (ripristinata)');
  });

  test('restoredName counts up: the third same-name item is «X (ripristinata 2)»', () {
    expect(restoredName('X', {'X', 'X (ripristinata)'}), 'X (ripristinata 2)');
  });

  test('a cover key whose file is not in the covers folder links nothing', () async {
    await addTracks(local);
    await buildBackup(coverKey: 'abc');
    final covers = Directory('${dir.path}/covers')..createSync();
    expect((await merge(covers: covers)).coversLinked, 0);
    expect((await (local.select(local.tracks)..where((t) => t.title.equals('a'))).getSingle()).hasCover, isFalse);
  });

  test('more than 32766 tracks sharing one cover are all linked (ids are queried in chunks)', () async {
    const n = 32800;
    final stopwatch = Stopwatch()..start();
    Future<void> fill(AppDatabase d, {String? key}) async {
      await d.batch((b) => b.insertAll(d.tracks, [
            for (var i = 0; i < n; i++)
              TracksCompanion.insert(
                  path: '/m/$i.mp3', title: 't$i', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
                  coverKey: Value(key), hasCover: Value(key != null)),
          ]));
    }

    final b = AppDatabase(NativeDatabase(backup));
    await fill(b, key: 'abc');
    await b.close();
    await fill(local);
    final covers = Directory('${dir.path}/covers')..createSync();
    File('${covers.path}/abc.jpg').writeAsBytesSync([1]);
    expect((await merge(covers: covers)).coversLinked, n);
    // ignore: avoid_print
    print('big covers test: ${stopwatch.elapsedMilliseconds} ms');
  });

  test('the same episode guid twice in the backup arrives once', () async {
    await addTracks(local);
    final db = sqlite3.open(backup.path);
    db.execute('CREATE TABLE podcasts (id INTEGER PRIMARY KEY, feed_url TEXT, title TEXT)');
    db.execute('CREATE TABLE podcast_episodes (id INTEGER PRIMARY KEY, podcast_id INTEGER, guid TEXT, title TEXT, audio_url TEXT)');
    db.execute("INSERT INTO podcasts VALUES (1, 'http://f', 'P')");
    db.execute("INSERT INTO podcast_episodes VALUES (1, 1, 'g', 'E', 'http://e')");
    db.execute("INSERT INTO podcast_episodes VALUES (2, 1, 'g', 'E again', 'http://e2')");
    db.close();
    expect((await merge()).episodesAdded, 1);
    expect((await local.select(local.podcastEpisodes).get()).length, 1);
  });

  test('a local episode already played, or with a track, keeps those values', () async {
    await addTracks(local);
    final pod = await local.into(local.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'P', addedAt: 1));
    // g1: backup is played at 900 with local track 1; g2: backup is not played.
    await local.into(local.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g1', title: 'E1', audioUrl: 'u', trackId: const Value(2), played: const Value(true), playedAt: const Value(5000)));
    await local.into(local.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g2', title: 'E2', audioUrl: 'u', trackId: const Value(1), played: const Value(true), playedAt: const Value(7000)));
    await buildBackup();
    await merge();
    final eps = {for (final e in await local.select(local.podcastEpisodes).get()) e.guid: e};
    expect((eps['g1']!.played, eps['g1']!.playedAt, eps['g1']!.trackId), (true, 5000, 2));
    expect((eps['g2']!.played, eps['g2']!.playedAt, eps['g2']!.trackId), (true, 7000, 1));
  });

  test('a podcast not followed in the backup stays not followed', () async {
    await addTracks(local);
    await buildBackup();
    final db = sqlite3.open(backup.path);
    db.execute('UPDATE podcasts SET followed = 0');
    db.close();
    await merge();
    expect((await local.select(local.podcasts).getSingle()).followed, isFalse);
  });

  test('a blank tag name in the backup creates no tag', () async {
    await addTracks(local);
    await buildBackup();
    final db = sqlite3.open(backup.path);
    db.execute("INSERT INTO user_tags (id, name) VALUES (50, ''), (51, '  ')");
    db.execute('INSERT INTO track_tags (track_id, tag_id) VALUES (1, 50), (1, 51)');
    db.close();
    final r = await merge();
    expect((r.tagsAdded, r.trackTagsAdded), (1, 1));
    expect((await local.select(local.userTags).getSingle()).name, 'Rock');
  });

  test('an unreadable backup database is reported', () async {
    backup.writeAsStringSync('not sqlite');
    expect((await merge()).backupDbUnreadable, isTrue);
  });
}
