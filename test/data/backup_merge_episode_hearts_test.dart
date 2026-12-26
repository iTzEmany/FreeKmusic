@Timeout(Duration(minutes: 3)) // loaded machine: the first test pays a ~20 s cold start (sqlite load), each merge spawns an isolate
library;

import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/backup_merge.dart';
import 'package:codecore/data/repositories/backup_merge_tables.dart';
import 'package:codecore/data/repositories/backup_queries.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

/// One podcast with episode «g1»; [track] makes its library row (kind 1) in [dir], [heart] marks it.
Future<void> addEpisode(AppDatabase db, String dir, {String feed = 'http://f', bool track = true, bool heart = false, bool episode = true}) async {
  final pod = await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: feed, title: 'Pod', addedAt: 1));
  final id = !track
      ? null
      : await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '$dir/podcasts/1/e1.mp3', title: 'E1', albumKey: 'podcast|$pod', format: 'mp3', sizeBytes: 1,
          mtimeMs: 1, addedAt: 1, durationMs: const Value(60000), kind: const Value(kEpisodeKind),
          isFavorite: Value(heart), favoritedAt: Value(heart ? 500 : null)));
  if (!episode) return; // the row of a removed podcast: hearted, with no episode
  await db.into(db.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
      podcastId: pod, guid: 'g1', title: 'E1', audioUrl: 'http://e1', trackId: Value(id)));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late AppDatabase local;

  setUp(() {
    dir = tempDir();
    local = AppDatabase(NativeDatabase.memory());
    addTearDown(local.close);
  });

  /// «Unisci» as `RestoreService` runs it: the user data first, then the backup's tables.
  Future<MergeReport> unisci(Future<void> Function(AppDatabase b) fill, {bool dropDate = false}) async {
    final other = tempDir();
    final file = File('${other.path}/codecore.sqlite');
    final b = AppDatabase(NativeDatabase(file));
    await fill(b);
    final data = await collectUserData(b);
    if (dropDate) await b.customStatement('ALTER TABLE tracks DROP COLUMN favorited_at'); // an older schema
    await b.close();
    final resolver = await PlaylistSyncRepository(local).resolver();
    final report = await mergeUserData(local, data, resolver);
    report.addTables(await mergeBackupTables(local, file, resolver));
    return report;
  }

  Future<List<Track>> tracks() => local.select(local.tracks).get();

  test('the heart of an episode is found again by feed address and guid, with the backup date (F-1695)', () async {
    await addEpisode(local, dir.path);
    await unisci((b) => addEpisode(b, '/other', heart: true));
    final t = (await tracks()).single;
    expect((t.isFavorite, t.favoritedAt), (true, 500));
  });

  test('the same guid in two feeds: only the feed of the backup gets the heart', () async {
    await addEpisode(local, dir.path, feed: 'http://other');
    await addEpisode(local, '${dir.path}/b');
    await unisci((b) => addEpisode(b, '/other', heart: true));
    final hearted = (await tracks()).where((t) => t.isFavorite);
    expect(hearted.single.path, startsWith('${dir.path}/b/'));
  });

  test('a known, never opened episode gets its row, linked', () async {
    await addEpisode(local, dir.path, track: false);
    final report = await unisci((b) => addEpisode(b, '/other', heart: true));
    final t = (await tracks()).single;
    expect((t.kind, t.path, t.isFavorite, t.favoritedAt), (kEpisodeKind, 'http://e1', true, 500));
    expect((await local.select(local.podcastEpisodes).getSingle()).trackId, t.id);
    expect(report.notFound, isEmpty);
  });

  test('a fresh device takes feed, episode and heart from the same backup; a second merge changes nothing', () async {
    final other = tempDir();
    final file = File('${other.path}/codecore.sqlite');
    final b = AppDatabase(NativeDatabase(file));
    await addEpisode(b, '/other', heart: true);
    final data = await collectUserData(b);
    await b.close();
    Future<List<Object>> merge() async {
      final resolver = await PlaylistSyncRepository(local).resolver();
      final report = await mergeUserData(local, data, resolver);
      report.addTables(await mergeBackupTables(local, file, resolver));
      expect(report.notFound, isEmpty);
      return [...await tracks(), ...await local.select(local.podcastEpisodes).get(), ...await local.select(local.podcasts).get()];
    }

    final first = await merge();
    expect(first, hasLength(3));
    expect((await tracks()).single.isFavorite, isTrue);
    expect(await merge(), first);
  });

  test('an episode unknown here is skipped and stays under «not found»', () async {
    await addEpisode(local, dir.path, track: false);
    final report = await unisci((b) => addEpisode(b, '/other', heart: true, episode: false));
    expect(await tracks(), isEmpty);
    expect(report.notFound.single.title, 'E1');
  });

  test('a backup without the favorited_at column still merges, dated now', () async {
    await addEpisode(local, dir.path);
    await unisci((b) async {
      await addEpisode(b, '/other', heart: true);
    }, dropDate: true);
    final t = (await tracks()).single;
    expect(t.isFavorite, isTrue);
    expect(t.favoritedAt, greaterThan(500));
  });

  test('a merge never removes a heart nor moves its date', () async {
    await addEpisode(local, dir.path, heart: true);
    await (local.update(local.tracks)).write(const TracksCompanion(favoritedAt: Value(900)));
    await unisci((b) => addEpisode(b, '/other', heart: true));
    await unisci((b) => addEpisode(b, '/other'));
    final t = (await tracks()).single;
    expect((t.isFavorite, t.favoritedAt), (true, 900));
  });
}
