import 'package:codecore/core/app_info.dart' show kAppVersion;
import 'package:codecore/data/settings/settings_store.dart' show lastSeenVersionKey;
import 'dart:convert';
import 'dart:io';
import '../../support/temp_dir.dart';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/db/tables.dart' show TombstoneKind, kPlaysClearedKey;
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/restore_service.dart';
import 'package:codecore/services/shuffle_plus/dislike_store.dart';
import 'package:codecore/core/theme/custom_theme.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  const schema = kSchemaVersion;

  setUp(() => dir = tempDir());

  // Every database starts in memory: creating the schema on disk costs a sync
  // per statement, which took tens of seconds on a busy disk. `VACUUM INTO`
  // (what the backup itself uses) writes a file in one go when one is needed.

  /// A real backup of a database with [titles] as tracks and [folders] as
  /// music folders.
  Future<File> makeBackup(
    List<String> titles, {
    String deviceId = 'dev-A',
    List<String> folders = const [],
    Future<void> Function(AppDatabase)? seed,
    File? dislikes,
    Map<String, Object> extraPrefs = const {},
    Directory? themeDir,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    for (final f in folders) {
      await db
          .into(db.folders)
          .insert(FoldersCompanion.insert(path: f, addedAt: 1));
    }
    for (final t in titles) {
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/m/$t.mp3',
              title: t,
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
    }
    await seed?.call(db);
    SharedPreferences.setMockInitialValues({
      'theme': 'oled',
      'deviceId': deviceId,
      'genreRereadAfter': 7,
      'genreRereadDone': 1,
      ...extraPrefs,
    });
    final prefs = await SharedPreferences.getInstance();
    final covers = Directory(p.join(dir.path, 'src-covers'))..createSync();
    File(p.join(covers.path, 'new.jpg')).writeAsBytesSync([1, 2, 3]);
    File(p.join(covers.path, 'both.jpg')).writeAsBytesSync([9, 9]);
    final out = File(p.join(dir.path, 'b-${titles.length}.zip'));
    await BackupService(
      db: db,
      prefs: prefs,
      coversDir: covers,
      themeDir: themeDir,
      downloadsFile: File(p.join(dir.path, 'none.json')),
      dislikesFile: dislikes,
      deviceId: deviceId,
    ).createBackup(out.path);
    await db.close();
    return out;
  }

  group('inspectBackup', () {
    test(
      'reads the manifest; same device by id, or by folders that all exist',
      () async {
        final zip = await makeBackup(['a', 'b']);
        var plan = await inspectBackup(
          zip,
          deviceId: 'dev-A',
          schemaVersion: schema,
        );
        expect(plan.sameDevice, isTrue);
        expect(plan.trackCount, 2);
        expect(plan.platform, isNotEmpty);

        plan = await inspectBackup(
          zip,
          deviceId: 'dev-B',
          schemaVersion: schema,
          folderExists: (_) => true,
        );
        expect(
          plan.sameDevice,
          isFalse,
          reason: 'this backup has no folders (none in its DB)',
        );

        final withFolders = await makeBackup(
          ['a'],
          folders: const ['/music', '/more'],
        );
        plan = await inspectBackup(
          withFolders,
          deviceId: 'dev-B',
          schemaVersion: schema,
          folderExists: (_) => true,
        );
        expect(
          plan.sameDevice,
          isTrue,
          reason: 'every folder of the backup exists here',
        );
        plan = await inspectBackup(
          withFolders,
          deviceId: 'dev-B',
          schemaVersion: schema,
          folderExists: (f) => f == '/music',
        );
        expect(plan.sameDevice, isFalse, reason: 'one folder is missing');
      },
    );

    test(
      'a newer schema or an unknown format is refused; a non-backup too',
      () async {
        Future<File> forged(Map<String, Object?> manifest) async {
          final enc = ZipEncoder();
          final a = Archive()
            ..addFile(
              ArchiveFile.bytes(
                'manifest.json',
                utf8.encode(jsonEncode(manifest)),
              ),
            );
          final f = File(p.join(dir.path, 'forged-${manifest.hashCode}.zip'))
            ..writeAsBytesSync(enc.encode(a));
          return f;
        }

        await expectLater(
          inspectBackup(
            await forged({'backupFormat': 1, 'schemaVersion': 99}),
            deviceId: 'x',
            schemaVersion: schema,
          ),
          throwsA(isA<RestoreException>()),
        );
        await expectLater(
          inspectBackup(
            await forged({'backupFormat': 7, 'schemaVersion': 1}),
            deviceId: 'x',
            schemaVersion: schema,
          ),
          throwsA(isA<RestoreException>()),
        );
        final junk = File(p.join(dir.path, 'junk.zip'))
          ..writeAsStringSync('not a zip');
        await expectLater(
          inspectBackup(junk, deviceId: 'x', schemaVersion: schema),
          throwsA(isA<RestoreException>()),
        );
      },
    );
  });

  group('stage and apply', () {
    late File dbFile;
    late Directory staging, covers;
    late SharedPreferences prefs;

    setUp(() async {
      dbFile = File(p.join(dir.path, 'codecore.sqlite'));
      staging = Directory(p.join(dir.path, 'restore'));
      covers = Directory(p.join(dir.path, 'covers'))..createSync();
      File(p.join(covers.path, 'both.jpg')).writeAsBytesSync([5]);
      SharedPreferences.setMockInitialValues({
        'theme': 'light',
        'deviceId': 'this-device',
      });
      prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/m/old.mp3',
              title: 'old',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
      await db.customStatement('VACUUM INTO ?', [dbFile.path]);
      await db.close();
    });

    Future<List<String>> titles(File f) async {
      final db = AppDatabase(NativeDatabase(f));
      final t = [for (final r in await db.select(db.tracks).get()) r.title];
      await db.close();
      return t;
    }

    Future<bool> apply() => applyPendingRestore(
      dbFile: dbFile,
      staging: staging,
      prefs: prefs,
      coversDir: covers,
      schemaVersion: schema,
    );

    test('the database is replaced, the old one kept, settings applied, covers merged without overwriting, staging removed', () async {
      await stageFullRestore(await makeBackup(['n1', 'n2']), staging);
      expect(await apply(), isTrue);
      expect(await titles(dbFile), unorderedEquals(['n1', 'n2']));
      expect(await titles(File('${dbFile.path}.before-restore')), ['old']);
      expect(prefs.getString('theme'), 'oled');
      expect(prefs.getString(lastSeenVersionKey), kAppVersion, reason: 'a restore is not an update');
      expect(
        prefs.getString('deviceId'),
        'this-device',
        reason: 'never taken from a backup',
      );
      expect(File(p.join(covers.path, 'new.jpg')).existsSync(), isTrue);
      expect(File(p.join(covers.path, 'both.jpg')).readAsBytesSync(), [
        5,
      ], reason: 'the existing cover wins');
      expect(staging.existsSync(), isFalse);
    });

    test('a beforeReady hook edits the staged database before the marker; a failing hook leaves nothing staged', () async {
      await stageFullRestore(
        await makeBackup(['n1'], folders: const ['/m']),
        staging,
        beforeReady: (f) async {
          expect(File(p.join(staging.path, 'ready')).existsSync(), isFalse, reason: 'marker is written last');
          final raw = sqlite3.open(f.path);
          raw.execute("UPDATE tracks SET path = '/new/n1.mp3'");
          raw.close();
        },
      );
      expect(await apply(), isTrue);
      final db = AppDatabase(NativeDatabase(dbFile));
      expect([for (final t in await db.select(db.tracks).get()) t.path], ['/new/n1.mp3']);
      await db.close();
      expect(await titles(File('${dbFile.path}.before-restore')), ['old'], reason: 'R24');

      await expectLater(
        stageFullRestore(await makeBackup(['n2']), staging, beforeReady: (_) async => throw StateError('x')),
        throwsStateError,
      );
      expect(staging.existsSync(), isFalse);
    });

    test('a backup made at schema 27 is restored and migrates to 28: empty device tables, data stays', () async {
      final zip = await makeBackup(
        ['n1'],
        seed: (db) async {
          await db.customStatement('DROP TABLE device_tracks');
          await db.customStatement('DROP TABLE device_inventories');
          await db.customStatement('PRAGMA user_version = 27');
        },
      );
      await stageFullRestore(zip, staging);
      expect(await apply(), isTrue);
      final db = AppDatabase(NativeDatabase(dbFile));
      expect(await db.select(db.deviceInventories).get(), isEmpty);
      expect(await db.select(db.deviceTracks).get(), isEmpty);
      expect((await db.select(db.tracks).get()).length, 1);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), kSchemaVersion);
      await db.close();
    });

    test('a backup made at schema 26 is restored and migrates to 27: empty offline_files, data stays', () async {
      final zip = await makeBackup(
        ['n1'],
        seed: (db) async {
          await db.customStatement('DROP TABLE offline_files');
          await db.customStatement('PRAGMA user_version = 26');
        },
      );
      await stageFullRestore(zip, staging);
      expect(await apply(), isTrue);
      final db = AppDatabase(NativeDatabase(dbFile));
      expect(await db.select(db.offlineFiles).get(), isEmpty);
      expect((await db.select(db.tracks).get()).length, 1);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), kSchemaVersion);
      await db.close();
    });

    test('a backup made at schema 25 is restored and migrates to 26: episodes stay, link is null (R113)', () async {
      final zip = await makeBackup(
        ['n1'],
        seed: (db) async {
          final id = await db.into(db.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'https://x/f', title: 'Show', addedAt: 1));
          await db.into(db.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(podcastId: id, guid: 'g', title: 'E', audioUrl: 'https://x/a.mp3'));
          await db.customStatement('ALTER TABLE podcast_episodes DROP COLUMN link');
          await db.customStatement('PRAGMA user_version = 25');
        },
      );
      await stageFullRestore(zip, staging);
      expect(await apply(), isTrue);
      final db = AppDatabase(NativeDatabase(dbFile));
      final eps = await db.select(db.podcastEpisodes).get();
      expect([for (final e in eps) (e.guid, e.link)], [('g', null)]);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), kSchemaVersion);
      await db.close();
    });

    test('a hot -journal next to the database moves with the old one, none stays next to the new one', () async {
      File('${dbFile.path}-journal').writeAsBytesSync([1]);
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isTrue);
      expect(File('${dbFile.path}-journal').existsSync(), isFalse);
      expect(File('${dbFile.path}.before-restore-journal').existsSync(), isTrue);
    });

    test('a failure after the original moved puts the database and its -journal back', () async {
      File('${dbFile.path}-journal').writeAsBytesSync([1]);
      File('${dbFile.path}-wal').writeAsBytesSync([2]);
      // A directory where the -wal would go makes that rename fail, after the journal moved.
      Directory('${dbFile.path}.before-restore-wal').createSync();
      File(p.join('${dbFile.path}.before-restore-wal', 'x')).writeAsBytesSync([3]);
      final before = dbFile.readAsBytesSync();
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isFalse);
      expect(dbFile.readAsBytesSync(), before);
      expect(File('${dbFile.path}-journal').readAsBytesSync(), [1]);
      expect(File('${dbFile.path}.before-restore-journal').existsSync(), isFalse);
    });

    test('a stale <backup>-journal is not put next to the original by a rollback', () async {
      File('${dbFile.path}.before-restore-journal').writeAsBytesSync([9]);
      Directory('${dbFile.path}.before-restore-wal').createSync();
      File(p.join('${dbFile.path}.before-restore-wal', 'x')).writeAsBytesSync([3]);
      File('${dbFile.path}-wal').writeAsBytesSync([2]);
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isFalse);
      expect(File('${dbFile.path}-journal').existsSync(), isFalse);
    });

    test('unsyncedLyrics is dropped with the replaced database: a backup without it leaves none (a v28 backup that carries it: backup_fixture_v28_test)', () async {
      await prefs.setStringList('unsyncedLyrics', ['9']);
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isTrue);
      expect(prefs.containsKey('unsyncedLyrics'), isFalse);
    });

    test('manualRomanization is dropped with the replaced database: a backup without it leaves none (a v28 backup that carries it: backup_fixture_v28_test)', () async {
      await prefs.setString('manualRomanization', '{"9":"old"}');
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isTrue);
      expect(prefs.containsKey('manualRomanization'), isFalse);
    });

    test('handWrittenLyrics is dropped with the replaced database: a backup without it leaves none (a v28 backup that carries it: backup_fixture_v28_test)', () async {
      await prefs.setStringList('handWrittenLyrics', ['9']);
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isTrue);
      expect(prefs.containsKey('handWrittenLyrics'), isFalse);
    });

    test(
      'dislikes.json travels in the backup and replaces the current one',
      () async {
        final src = File(p.join(dir.path, 'src-dislikes.json'))
          ..writeAsStringSync('{"tracks":[{"id":"x"}]}');
        final live = File(p.join(dir.path, 'live', 'dislikes.json'))
          ..createSync(recursive: true)
          ..writeAsStringSync('{"tracks":[]}');
        await stageFullRestore(
          await makeBackup(['n1'], dislikes: src),
          staging,
        );
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            dislikesFile: live,
          ),
          isTrue,
        );
        expect(live.readAsStringSync(), '{"tracks":[{"id":"x"}]}');
      },
    );

    test(
      'a full restore deletes daylist.json (ids of the old database)',
      () async {
        final live = File(p.join(dir.path, 'live', 'daylist.json'))
          ..createSync(recursive: true)
          ..writeAsStringSync('{"items":[{"t":1}]}');
        await stageFullRestore(await makeBackup(['n1']), staging);
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            daylistFile: live,
          ),
          isTrue,
        );
        expect(live.existsSync(), isFalse);
      },
    );

    test(
      'a full restore deletes the romanization cache (ids of the old database)',
      () async {
        final live = File(p.join(dir.path, 'live', 'romanization_cache.json'))
          ..createSync(recursive: true)
          ..writeAsStringSync('{"1":{"at":1}}');
        await stageFullRestore(await makeBackup(['n1']), staging);
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            romanizationCacheFile: live,
          ),
          isTrue,
        );
        expect(live.existsSync(), isFalse);
      },
    );

    test(
      'translation_cache.json is never in a backup; a full restore removes it and works without it',
      () async {
        final zip = await makeBackup(['n1']);
        final names = ZipDecoder().decodeBytes(zip.readAsBytesSync()).files.map((f) => f.name);
        expect(names, isNot(contains('translation_cache.json')));
        final live = File(p.join(dir.path, 'live', 'translation_cache.json'))
          ..createSync(recursive: true)
          ..writeAsStringSync('{"v":1,"e":{}}');
        await stageFullRestore(zip, staging);
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            translationCacheFile: live,
          ),
          isTrue,
        );
        expect(live.existsSync(), isFalse);
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            translationCacheFile: File(p.join(dir.path, 'live', 'absent.json')),
          ),
          isFalse,
        );
      },
    );

    test(
      'a backup without dislikes.json leaves the current choices alone',
      () async {
        final live = File(p.join(dir.path, 'live', 'dislikes.json'))
          ..createSync(recursive: true)
          ..writeAsStringSync('keep');
        await stageFullRestore(await makeBackup(['n1']), staging);
        expect(
          await applyPendingRestore(
            dbFile: dbFile,
            staging: staging,
            prefs: prefs,
            coversDir: covers,
            schemaVersion: schema,
            dislikesFile: live,
          ),
          isTrue,
        );
        expect(live.readAsStringSync(), 'keep');
      },
    );

    test(
      'merging adds the blocks of dislikes.json to the current ones',
      () async {
        final src = File(p.join(dir.path, 'src-dislikes.json'))
          ..writeAsStringSync(
            '{"tracks":[{"id":"b","title":"B","artist":"x"}],"artists":[{"key":"k","name":"K"}]}',
          );
        final zip = await makeBackup(['n1'], dislikes: src);
        final live = File(p.join(dir.path, 'live-dislikes.json'));
        final store = DislikeStore(
          file: () async => live,
          writeDelay: Duration.zero,
        );
        await store.load();
        store.blockTrack(
          const DislikedTrack(videoId: 'a', title: 'A', artist: 'x'),
        );
        final here = AppDatabase(NativeDatabase.memory());
        addTearDown(here.close);
        await mergeBackup(
          zip,
          here,
          Directory(p.join(dir.path, 'm-covers')),
          dislikes: store,
        );
        expect([
          for (final t in store.tracks) t.videoId,
        ], unorderedEquals(['a', 'b']));
        expect(store.artistBlocked('k'), isTrue);
        // Windows cannot delete the folder while the debounced write is open.
        await store.flush();
      },
    );

    test(
      'an unreadable dislikes.json in the zip does not fail the merge',
      () async {
        final src = File(p.join(dir.path, 'src-bad.json'))
          ..writeAsStringSync('{nope');
        final zip = await makeBackup(['n1'], dislikes: src);
        final store = DislikeStore(
          file: () async => File(p.join(dir.path, 'l2.json')),
          writeDelay: Duration.zero,
        );
        final here = AppDatabase(NativeDatabase.memory());
        addTearDown(here.close);
        await mergeBackup(
          zip,
          here,
          Directory(p.join(dir.path, 'm-covers2')),
          dislikes: store,
        );
        expect(store.tracks, isEmpty);
      },
    );

    test('the recognition pass bookmarks are cleared: the restored rows may be older', () async {
      await prefs.setInt('recogPassDone', 2);
      await prefs.setString('recogPassAfter', '2:50');
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(await apply(), isTrue);
      expect(
        [
          prefs.containsKey('recogPassDone'),
          prefs.containsKey('recogPassAfter'),
        ],
        [false, false],
      );
    });

    test('track_genres and artist_countries come back with the database; the re-read bookmarks do not travel and are cleared', () async {
      await prefs.setInt('genreRereadDone', 1);
      await prefs.setInt('genreRereadAfter', 99);
      final zip = await makeBackup(
        ['n1'],
        seed: (db) async {
          await db
              .into(db.trackGenres)
              .insert(
                TrackGenresCompanion.insert(
                  trackId: 1,
                  genre: 'Rock',
                  position: 0,
                ),
              );
          await db
              .into(db.trackGenres)
              .insert(
                TrackGenresCompanion.insert(
                  trackId: 1,
                  genre: 'Pop',
                  position: 1,
                ),
              );
          await db
              .into(db.artistCountries)
              .insert(
                ArtistCountriesCompanion.insert(
                  artistKey: 'queen',
                  country: const Value('GB'),
                  source: const Value('musicbrainz'),
                  checkedAt: 5,
                ),
              );
        },
      );
      final settings = ZipDecoder()
          .decodeBytes(zip.readAsBytesSync())
          .findFile('settings.json')!;
      final json = jsonDecode(
        utf8.decode(settings.content as List<int>),
      ) as Map<String, dynamic>;
      expect(
        json.keys,
        isNot(anyOf(contains('genreRereadAfter'), contains('genreRereadDone'))),
      );
      await stageFullRestore(zip, staging);
      expect(await apply(), isTrue);
      expect(
        [
          prefs.containsKey('genreRereadAfter'),
          prefs.containsKey('genreRereadDone'),
        ],
        [false, false],
      );
      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);
      expect(
        [for (final g in await db.select(db.trackGenres).get()) g.genre],
        ['Rock', 'Pop'],
      );
      expect((await db.select(db.artistCountries).getSingle()).country, 'GB');
    });

    test(
      'artist_aliases and artist_not_same come back with the database',
      () async {
        final zip = await makeBackup(
          ['n1'],
          seed: (db) async {
            await db
                .into(db.artistAliases)
                .insert(
                  ArtistAliasesCompanion.insert(aliasId: 'UC2', mainId: 'UC1'),
                );
            await db
                .into(db.artistNotSame)
                .insert(ArtistNotSameCompanion.insert(a: 'UC1', b: 'UC3'));
          },
        );
        await stageFullRestore(zip, staging);
        expect(await apply(), isTrue);
        final db = AppDatabase(NativeDatabase(dbFile));
        addTearDown(db.close);
        expect((await db.select(db.artistAliases).getSingle()).mainId, 'UC1');
        expect((await db.select(db.artistNotSame).getSingle()).b, 'UC3');
      },
    );

    test(
      'podcasts come back with their source: YouTube Music and RSS (D-404)',
      () async {
        final zip = await makeBackup(
          ['n1'],
          seed: (db) async {
            await db
                .into(db.podcasts)
                .insert(
                  PodcastsCompanion.insert(
                    feedUrl: 'https://music.youtube.com/browse/MPSPPx',
                    title: 'Show',
                    addedAt: 1,
                    source: const Value(1),
                    sourceId: const Value('MPSPPx'),
                  ),
                );
            await db
                .into(db.podcasts)
                .insert(
                  PodcastsCompanion.insert(
                    feedUrl: 'https://x/feed',
                    title: 'Feed',
                    addedAt: 2,
                  ),
                );
          },
        );
        await stageFullRestore(zip, staging);
        expect(await apply(), isTrue);
        final db = AppDatabase(NativeDatabase(dbFile));
        addTearDown(db.close);
        final rows = await db.select(db.podcasts).get();
        expect(
          [for (final r in rows) (r.title, r.source, r.sourceId)],
          [('Show', 1, 'MPSPPx'), ('Feed', 0, null)],
        );
      },
    );

    test(
      'a v14 backup is accepted and upgraded to the current schema',
      () async {
        final old = AppDatabase(NativeDatabase.memory());
        await old
            .into(old.tracks)
            .insert(
              TracksCompanion.insert(
                path: '/m/v14.mp3',
                title: 'v14',
                albumKey: 'k',
                format: 'mp3',
                sizeBytes: 1,
                mtimeMs: 1,
                addedAt: 1,
              ),
            );
        for (final t in [
          'track_credits',
          'track_enrich',
          'activity_log',
          'track_genres',
          'artist_countries',
        ]) {
          await old.customStatement('DROP TABLE $t');
        }
        await old.customStatement(
          'ALTER TABLE tracks DROP COLUMN cover_source',
        );
        await old.customStatement('PRAGMA user_version = 14');
        staging.createSync(recursive: true);
        await old.customStatement('VACUUM INTO ?', [
          p.join(staging.path, 'codecore.sqlite'),
        ]);
        await old.close();
        File(p.join(staging.path, 'ready')).writeAsStringSync('1');
        expect(await apply(), isTrue);
        expect(await titles(dbFile), ['v14']);
      },
    );

    test('nothing staged: nothing happens', () async {
      expect(await apply(), isFalse);
      expect(await titles(dbFile), ['old']);
    });

    test('a half-extracted staging (no ready marker) is dropped and the database is untouched', () async {
      staging.createSync(recursive: true);
      File(p.join(staging.path, 'codecore.sqlite')).writeAsBytesSync([1, 2, 3]);
      expect(await apply(), isFalse);
      expect(await titles(dbFile), ['old']);
      expect(staging.existsSync(), isFalse);
    });

    test(
      'a damaged staged database leaves the original database in place',
      () async {
        staging.createSync(recursive: true);
        File(p.join(staging.path, 'codecore.sqlite'))
            .writeAsStringSync('this is not sqlite ' * 50);
        File(p.join(staging.path, 'ready')).writeAsStringSync('1');
        expect(await apply(), isFalse);
        expect(await titles(dbFile), ['old']);
        expect(File('${dbFile.path}.before-restore').existsSync(), isFalse);
        expect(prefs.getString('theme'), 'light');
      },
    );

    test('a staged database with a corrupt page (readable header) leaves the original in place', () async {
      staging.createSync(recursive: true);
      final staged = File(p.join(staging.path, 'codecore.sqlite'));
      final raw = sqlite3.open(staged.path);
      raw.execute(
        'PRAGMA page_size = 4096; CREATE TABLE t(x TEXT); PRAGMA user_version = 1;',
      );
      for (var i = 0; i < 300; i++) {
        raw.execute("INSERT INTO t VALUES ('${'row $i ' * 20}')");
      }
      raw.close();
      final bytes = staged.readAsBytesSync();
      expect(bytes.length, greaterThan(8192));
      for (var i = 4096; i < 8192; i++) {
        bytes[i] = 0xAB;
      }
      staged.writeAsBytesSync(bytes);
      File(p.join(staging.path, 'ready')).writeAsStringSync('1');
      expect(await apply(), isFalse);
      expect(await titles(dbFile), ['old']);
    });

    test('a complete extraction leaves the ready marker; a zip without a database removes the staging folder', () async {
      await stageFullRestore(await makeBackup(['n1']), staging);
      expect(File(p.join(staging.path, 'ready')).existsSync(), isTrue);
      expect(File(p.join(staging.path, 'codecore.sqlite')).existsSync(), isTrue);
      final zip = File(p.join(dir.path, 'nodb2.zip'))
        ..writeAsBytesSync(ZipEncoder().encode(Archive()..addFile(ArchiveFile.bytes('settings.json', [123, 125]))));
      await expectLater(stageFullRestore(zip, staging), throwsA(isA<RestoreException>()));
      expect(staging.existsSync(), isFalse);
    });

    test('a zip without a database cannot be staged; unexpected entries are never extracted', () async {
      final a = Archive()
        ..addFile(ArchiveFile.bytes('manifest.json', [1]))
        ..addFile(ArchiveFile.bytes('../evil.txt', [1]));
      final zip = File(p.join(dir.path, 'nodb.zip'))
        ..writeAsBytesSync(ZipEncoder().encode(a));
      await expectLater(
        stageFullRestore(zip, staging),
        throwsA(isA<RestoreException>()),
      );
      expect(File(p.join(dir.path, 'evil.txt')).existsSync(), isFalse);
    });
  });

  test(
    'mergeBackup merges the user data and copies covers without overwriting',
    () async {
      final src = AppDatabase(NativeDatabase.memory());
      await src
          .into(src.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/m/x.mp3',
              title: 'x',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
              isFavorite: const Value(true),
            ),
          );
      SharedPreferences.setMockInitialValues({'deviceId': 'A'});
      final covers = Directory(p.join(dir.path, 'm-covers'))..createSync();
      File(p.join(covers.path, 'c1.jpg')).writeAsBytesSync([1]);
      final zip = File(p.join(dir.path, 'm.zip'));
      await BackupService(
        db: src,
        prefs: await SharedPreferences.getInstance(),
        coversDir: covers,
        downloadsFile: File(p.join(dir.path, 'none.json')),
        deviceId: 'A',
      ).createBackup(zip.path);
      await src.close();

      final here = AppDatabase(NativeDatabase.memory());
      addTearDown(here.close);
      await here
          .into(here.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/other/x.mp3',
              title: 'x',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
      final dest = Directory(p.join(dir.path, 'm-dest'))..createSync();
      File(p.join(dest.path, 'c1.jpg')).writeAsBytesSync([7]);
      final report = await mergeBackup(zip, here, dest);
      expect(
        report.recognized,
        1,
        reason: 'same title, no artist, no duration',
      );
      expect((await here.select(here.tracks).getSingle()).isFavorite, isTrue);
      expect(File(p.join(dest.path, 'c1.jpg')).readAsBytesSync(), [7]);
    },
  );

  test('mergeBackup brings history, smart playlists and podcasts by title when paths differ, once', () async {
    Future<void> track(AppDatabase d, String path) => d.into(d.tracks).insert(TracksCompanion.insert(
        path: path, title: 'x', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1,
        artist: const Value('A'), durationMs: const Value(1000)));
    final src = AppDatabase(NativeDatabase.memory());
    await track(src, '/m/x.mp3');
    await src.into(src.plays).insert(PlaysCompanion.insert(trackId: 1, playedAt: 100));
    await src.into(src.plays).insert(PlaysCompanion.insert(trackId: 1, playedAt: 200));
    await src.into(src.smartPlaylists).insert(SmartPlaylistsCompanion.insert(name: 'S', rules: 'r', createdAt: 1));
    final pod = await src.into(src.podcasts).insert(PodcastsCompanion.insert(feedUrl: 'http://f', title: 'P', addedAt: 1));
    await src.into(src.podcastEpisodes).insert(PodcastEpisodesCompanion.insert(
        podcastId: pod, guid: 'g', title: 'E', audioUrl: 'http://e'));
    SharedPreferences.setMockInitialValues({'deviceId': 'A'});
    final zip = File(p.join(dir.path, 'tables.zip'));
    await BackupService(
      db: src,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(dir.path, 'none'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'A',
    ).createBackup(zip.path);
    await src.close();

    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await track(here, '/elsewhere/x.mp3');
    Future<List<int>> counts() async => [
          (await here.select(here.plays).get()).length,
          (await here.select(here.smartPlaylists).get()).length,
          (await here.select(here.podcasts).get()).length,
          (await here.select(here.podcastEpisodes).get()).length,
        ];
    final dest = Directory(p.join(dir.path, 'tables-dest'));
    final first = await mergeBackup(zip, here, dest);
    expect(first.tables.playsAdded, 2);
    expect(first.backupDbUnreadable, isFalse);
    final after = await counts();
    expect(after, [2, 1, 1, 1]);
    final second = await mergeBackup(zip, here, dest);
    expect(await counts(), after);
    expect(second.tables.playsAdded, 0);

    // F-1687: «Unisci» asks for the listens back, removed or cleared, and drops their `play` marks only.
    final history = PlayHistoryRepository(here);
    await history.remove([(await here.select(here.plays).get()).first.id]);
    await history.clear();
    await here.into(here.syncTombstones).insert(SyncTombstonesCompanion.insert(kind: TombstoneKind.play, key: '100'));
    await here.into(here.syncTombstones).insert(SyncTombstonesCompanion.insert(kind: TombstoneKind.play, key: '999'));
    expect((await mergeBackup(zip, here, dest)).tables.playsAdded, 2);
    expect(await counts(), after);
    expect(
      {for (final m in await here.select(here.syncTombstones).get()) (m.kind, m.key)},
      {(TombstoneKind.playsCleared, kPlaysClearedKey), (TombstoneKind.play, '999')},
    );
  });

  test('mergeBackup puts back hand-set covers (track and album) with their files; a track with its own hand cover keeps it', () async {
    final src = AppDatabase(NativeDatabase.memory());
    Future<void> add(AppDatabase d, String t, {int source = 0, String? key, bool fav = false}) =>
        d
            .into(d.tracks)
            .insert(
              TracksCompanion.insert(
                path: '/m/$t.mp3',
                title: t,
                albumKey: 'k',
                format: 'mp3',
                sizeBytes: 1,
                mtimeMs: 1,
                addedAt: 1,
                coverSource: Value(source),
                coverKey: Value(key),
                isFavorite: Value(fav),
              ),
            );
    await add(src, 'one', source: 2, key: 'manual_one');
    await add(src, 'two', source: 1, key: 'manual_alb');
    await add(src, 'three', source: 2, key: 'manual_theirs');
    await add(src, 'auto', key: 'auto_k', fav: true);
    SharedPreferences.setMockInitialValues({'deviceId': 'A'});
    final covers = Directory(p.join(dir.path, 'h-covers'))..createSync();
    for (final k in ['manual_one', 'manual_alb', 'manual_theirs', 'auto_k']) {
      File(p.join(covers.path, '$k.jpg')).writeAsBytesSync(k.codeUnits);
    }
    final zip = File(p.join(dir.path, 'h.zip'));
    await BackupService(
      db: src,
      prefs: await SharedPreferences.getInstance(),
      coversDir: covers,
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'A',
    ).createBackup(zip.path);
    await src.close();

    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    for (final t in ['one', 'two', 'auto']) {
      await add(here, t);
    }
    await add(here, 'three', source: 2, key: 'manual_mine');
    final dest = Directory(p.join(dir.path, 'h-dest'));
    await mergeBackup(zip, here, dest);
    final rows = {
      for (final t in await here.select(here.tracks).get())
        t.title: (t.coverSource, t.coverKey),
    };
    expect(rows['one'], (2, 'manual_one'));
    expect(rows['two'], (1, 'manual_alb'));
    expect(rows['three'], (
      2,
      'manual_mine',
    ), reason: 'its own hand cover stays');
    expect(rows['auto'], (0, 'auto_k'));
    expect(
      File(p.join(dest.path, 'manual_one.jpg')).readAsBytesSync(),
      'manual_one'.codeUnits,
    );
  });

  test('mergeBackup recognizes a track whose title differs only by case when the backup says windows', () async {
    final src = AppDatabase(NativeDatabase.memory());
    await src.into(src.tracks).insert(TracksCompanion.insert(
        path: 'C:/m/X.mp3', title: 'X', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, isFavorite: const Value(true)));
    SharedPreferences.setMockInitialValues({'deviceId': 'A'});
    final zip = File(p.join(dir.path, 'win.zip'));
    await BackupService(
      db: src,
      prefs: await SharedPreferences.getInstance(),
      coversDir: Directory(p.join(dir.path, 'none'))..createSync(),
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'A',
      platform: 'windows',
    ).createBackup(zip.path);
    await src.close();
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await here.into(here.tracks).insert(TracksCompanion.insert(
        path: '/other/x.mp3', title: 'x', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    final report = await mergeBackup(zip, here, Directory(p.join(dir.path, 'win-dest')));
    expect(report.recognized, 1);
  });

  test('mergeBackup links the automatic cover of a track that is not a favourite', () async {
    final src = AppDatabase(NativeDatabase.memory());
    await src.into(src.tracks).insert(TracksCompanion.insert(
        path: '/m/x.mp3', title: 'x', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1, coverKey: const Value('auto_k')));
    SharedPreferences.setMockInitialValues({'deviceId': 'A'});
    final covers = Directory(p.join(dir.path, 'n-covers'))..createSync();
    File(p.join(covers.path, 'auto_k.jpg')).writeAsBytesSync([1]);
    final zip = File(p.join(dir.path, 'n.zip'));
    await BackupService(
      db: src,
      prefs: await SharedPreferences.getInstance(),
      coversDir: covers,
      downloadsFile: File(p.join(dir.path, 'none.json')),
      deviceId: 'A',
    ).createBackup(zip.path);
    await src.close();
    final here = AppDatabase(NativeDatabase.memory());
    addTearDown(here.close);
    await here.into(here.tracks).insert(TracksCompanion.insert(
        path: '/o/x.mp3', title: 'x', albumKey: 'k', format: 'mp3', sizeBytes: 1, mtimeMs: 1, addedAt: 1));
    final report = await mergeBackup(zip, here, Directory(p.join(dir.path, 'n-dest')));
    expect(report.tables.coversLinked, 1);
  });

  String themesJson(List<(String, String, String)> items) => jsonEncode([
    for (final (id, name, img) in items)
      {
        'id': id,
        'name': name,
        'base': 'notte',
        'overrides': <String, int>{},
        'background': {'kind': 'image', 'imagePath': img},
      },
  ]);

  /// A backup holding the themes [items] and the picture `bg.jpg`.
  Future<File> themedBackup(List<(String, String, String)> items) {
    final themes = Directory(p.join(dir.path, 'src-theme'))..createSync();
    File(p.join(themes.path, 'bg.jpg')).writeAsBytesSync([8, 8]);
    return makeBackup(
      ['x'],
      themeDir: themes,
      extraPrefs: {
        'customThemes': themesJson(items),
        'compactMode': true,
        'playlistSorts': '{"3":"title"}',
        'lastQueueIds': ['7'],
        'lastListKey': 'library',
        'deviceName': 'Other phone',
        'trustedDevices': '[1]',
        'jamLatencyMs': 120,
      },
    );
  }

  String? imageOf(SharedPreferences prefs, String id) => CustomThemes.decode(
    prefs.getString('customThemes'),
  ).byId(id)?.background.imagePath;

  test('a full restore puts the theme picture in themeDir and points the theme at it', () async {
    final staging = Directory(p.join(dir.path, 'restore'));
    final themeDir = Directory(p.join(dir.path, 'theme'));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(
      await themedBackup([('t1', 'One', '/other/device/theme/bg.jpg')]),
      staging,
    );
    expect(
      await applyPendingRestore(
        dbFile: File(p.join(dir.path, 'codecore.sqlite')),
        staging: staging,
        prefs: prefs,
        coversDir: Directory(p.join(dir.path, 'covers')),
        themeDir: themeDir,
        schemaVersion: schema,
      ),
      isTrue,
    );
    expect(File(p.join(themeDir.path, 'bg.jpg')).readAsBytesSync(), [8, 8]);
    expect(imageOf(prefs, 't1'), p.join(themeDir.path, 'bg.jpg'));
  });

  test('a full restore keeps every field of v1 and v2 themes, the picture relinked', () async {
    final staging = Directory(p.join(dir.path, 'restore'));
    final themeDir = Directory(p.join(dir.path, 'theme'));
    final themes = Directory(p.join(dir.path, 'src-theme'))..createSync();
    File(p.join(themes.path, 'bg.jpg')).writeAsBytesSync([8, 8]);
    const v1 = CustomTheme(id: 'old', name: 'Old', background: ThemeBackground(kind: ThemeBackgroundKind.solid));
    final v2 = CustomTheme(
      id: 'new',
      name: 'New',
      background: ThemeBackground.fromJson({
        'kind': 'hologram',
        'imagePath': '/other/device/theme/bg.jpg',
        'colors': [0xFF112233, 0xFF445566],
        'variant': 1,
        'animated': true,
        'intensity': 0.5,
      }),
    );
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await stageFullRestore(
      await makeBackup(['x'], themeDir: themes, extraPrefs: {'customThemes': CustomThemes([v1, v2]).encode()}),
      staging,
    );
    await applyPendingRestore(
      dbFile: File(p.join(dir.path, 'codecore.sqlite')),
      staging: staging,
      prefs: prefs,
      coversDir: Directory(p.join(dir.path, 'covers')),
      themeDir: themeDir,
      schemaVersion: schema,
    );
    final back = CustomThemes.decode(prefs.getString('customThemes'));
    expect(back.byId('old'), v1);
    expect(back.byId('new'), v2.copyWith(background: v2.background.copyWith(imagePath: p.join(themeDir.path, 'bg.jpg'))));
  });

  group('mergeBackup settings and themes', () {
    late AppDatabase here;
    late SharedPreferences prefs;
    late Directory themeDir;

    setUp(() async {
      here = AppDatabase(NativeDatabase.memory());
      themeDir = Directory(p.join(dir.path, 'here-theme'));
      SharedPreferences.setMockInitialValues({
        'deviceName': 'This phone',
        'trustedDevices': '[2]',
        'jamLatencyMs': 40,
        'playlistSorts': '{"1":"mine"}',
        'playlistShuffles': '{"1":"plus"}',
        'smartMixOff': ['1'],
        'lastQueueIds': ['1'],
        'lastListKey': 'mine',
        'customThemes': themesJson([('t2', 'Local', '/x/y.jpg')]),
      });
      prefs = await SharedPreferences.getInstance();
    });
    tearDown(() => here.close());

    Future<void> merge(File zip) => mergeBackup(
      zip,
      here,
      Directory(p.join(dir.path, 'here-covers')),
      prefs: prefs,
      themeDir: themeDir,
    );

    test('a setting of the backup arrives; device and id-bound keys stay local', () async {
      await merge(await themedBackup([]));
      expect(prefs.getBool('compactMode'), isTrue);
      expect(prefs.getString('theme'), 'oled');
      expect(prefs.getString('deviceName'), 'This phone');
      expect(prefs.getString('trustedDevices'), '[2]');
      expect(prefs.getInt('jamLatencyMs'), 40);
      expect(prefs.getString('playlistSorts'), '{"1":"mine"}');
      expect(prefs.getString('playlistShuffles'), '{"1":"plus"}');
      expect(prefs.getStringList('smartMixOff'), ['1']);
      expect(prefs.getStringList('lastQueueIds'), ['1']);
      expect(prefs.getString('lastListKey'), 'mine');
    });

    test('«Unisci» keeps the p: marks of offlinePlaylists and drops the s: ones; mine s: stay', () async {
      await prefs.setStringList('offlinePlaylists', ['s:9']);
      await merge(await makeBackup(['x'], extraPrefs: {'offlinePlaylists': ['p:abc', 's:3']}));
      expect(prefs.getStringList('offlinePlaylists'), ['p:abc', 's:9']);
    });

    test('themes are united by id and the backup wins on the same id; the picture lands in themeDir', () async {
      await merge(
        await themedBackup([
          ('t1', 'Theirs', '/other/theme/bg.jpg'),
          ('t2', 'Backup wins', '/other/theme/bg.jpg'),
        ]),
      );
      final themes = CustomThemes.decode(prefs.getString('customThemes'));
      expect(themes.items.map((t) => t.id), unorderedEquals(['t1', 't2']));
      expect(themes.byId('t2')!.name, 'Backup wins');
      final local = p.join(themeDir.path, 'bg.jpg');
      expect(File(local).readAsBytesSync(), [8, 8]);
      expect(imageOf(prefs, 't1'), local);
    });

    test('a theme picture already in themeDir with other content stays as it is', () async {
      themeDir.createSync(recursive: true);
      File(p.join(themeDir.path, 'bg.jpg')).writeAsBytesSync([1]);
      await merge(await themedBackup([]));
      expect(File(p.join(themeDir.path, 'bg.jpg')).readAsBytesSync(), [1]);
    });

    test('a theme whose picture is not in themeDir loses the image; a local theme keeps its path', () async {
      await merge(await themedBackup([('t1', 'Theirs', '/other/theme/missing.jpg')]));
      expect(imageOf(prefs, 't1'), isNull);
      expect(imageOf(prefs, 't2'), '/x/y.jpg');
    });

    test('a backup without theme/ pictures gives the merged theme no image', () async {
      await merge(await makeBackup(['x'], extraPrefs: {'customThemes': themesJson([('t1', 'Old', '/data/user/0/app/files/theme/a.jpg')])}));
      expect(imageOf(prefs, 't1'), isNull);
    });

    test('merging the same backup twice leaves the same themes', () async {
      final zip = await themedBackup([('t1', 'Theirs', '/o/bg.jpg')]);
      await merge(zip);
      final first = prefs.getString('customThemes');
      await merge(zip);
      expect(prefs.getString('customThemes'), first);
    });

    test('duplicate-group choices and device timers of the backup are not applied', () async {
      SharedPreferences.setMockInitialValues({'notDuplicates': ['mine']});
      prefs = await SharedPreferences.getInstance();
      await merge(
        await makeBackup(
          ['x'],
          extraPrefs: {'notDuplicates': ['theirs'], 'exportifyLastSyncAt': 5, 'compactMode': true},
        ),
      );
      expect(prefs.getStringList('notDuplicates'), ['mine']);
      expect(prefs.getInt('exportifyLastSyncAt'), isNull);
      expect(prefs.getBool('compactMode'), isTrue);
    });

    test('a theme that does not fit is counted and the theme setting naming it stays local', () async {
      SharedPreferences.setMockInitialValues({
        'theme': 'notte',
        'customThemes': themesJson([for (var i = 0; i < kMaxCustomThemes; i++) ('l$i', 'L$i', '/x.jpg')]),
      });
      prefs = await SharedPreferences.getInstance();
      final zip = await makeBackup(
        ['x'],
        extraPrefs: {
          'theme': 'custom:over',
          'customThemes': themesJson([('over', 'Over', '/x.jpg')]),
        },
      );
      final report = await mergeBackup(zip, here, Directory(p.join(dir.path, 'here-covers')), prefs: prefs, themeDir: themeDir);
      expect(report.themesDropped, 1);
      expect(prefs.getString('theme'), 'notte');
      expect(CustomThemes.decode(prefs.getString('customThemes')).byId('over'), isNull);
    });

    test('theme and cover entries that are not plain file names are never extracted', () async {
      final src = await themedBackup([]);
      final a = ZipDecoder().decodeBytes(src.readAsBytesSync());
      for (final n in ['theme/..', 'theme/.', 'covers/..', 'theme/a/b.jpg']) {
        a.addFile(ArchiveFile.bytes(n, [1]));
      }
      final zip = File(p.join(dir.path, 'crafted.zip'))..writeAsBytesSync(ZipEncoder().encode(a));
      await merge(zip);
      expect(themeDir.listSync().map((e) => p.basename(e.path)), ['bg.jpg']);
      expect(File(p.join(dir.path, 'a')).existsSync(), isFalse);
    });
  });
}
