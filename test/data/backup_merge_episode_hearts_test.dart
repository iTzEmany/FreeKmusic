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
Future<void> addEpisode(AppDatabase db, String dir, {String feed = 'http://f', bool track = true, bool heart = false}) async {
  final pod = await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: feed, title: 'Pod', addedAt: 1));
  final id = !track
      ? null
      : await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '$dir/podcasts/1/e1.mp3', title: 'E1', albumKey: 'podcast|$pod', format: 'mp3', sizeBytes: 1,
          mtimeMs: 1, addedAt: 1, durationMs: const Value(60000), kind: const Value(kEpisodeKind),
          isFavorite: Value(heart)));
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
  Future<MergeReport> unisci(Future<void> Function(AppDatabase b) fill) async {
    final other = tempDir();
    final file = File('${other.path}/codecore.sqlite');
    final b = AppDatabase(NativeDatabase(file));
    await fill(b);
    final data = await collectUserData(b);
    await b.close();
    final resolver = await PlaylistSyncRepository(local).resolver();
    final report = await mergeUserData(local, data, resolver);
    report.tables = await mergeBackupTables(local, file, resolver);
    return report;
  }

  Future<List<Track>> tracks() => local.select(local.tracks).get();

  test('the heart of an episode is found again by feed address and guid (F-1695)', () async {
    await addEpisode(local, dir.path);
    await unisci((b) => addEpisode(b, '/other', heart: true));
    final t = (await tracks()).single;
    expect(t.isFavorite, isTrue);
    expect(t.favoritedAt, isNotNull);
  });

  test('the same guid of another feed is not guessed', () async {
    await addEpisode(local, dir.path);
    await unisci((b) => addEpisode(b, '/other', feed: 'http://other', heart: true));
    expect((await tracks()).single.isFavorite, isFalse);
  });

  test('an episode with no row here is skipped, not created', () async {
    await addEpisode(local, dir.path, track: false);
    await unisci((b) => addEpisode(b, '/other', heart: true));
    expect(await tracks(), isEmpty);
  });

  test('a merge never removes a heart', () async {
    await addEpisode(local, dir.path, heart: true);
    await unisci((b) => addEpisode(b, '/other'));
    expect((await tracks()).single.isFavorite, isTrue);
  });
}
