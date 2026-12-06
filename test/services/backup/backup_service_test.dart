import 'package:codecore/data/settings/settings_store.dart' show lastSeenVersionKey;
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_marks_repository.dart';
import 'package:codecore/data/repositories/offline_repository.dart';
import 'package:codecore/services/backup/backup_service.dart';
import 'package:codecore/services/backup/backup_store.dart';
import 'package:flutter/services.dart';
import 'package:codecore/services/offline/offline_store.dart';
import 'package:codecore/services/backup/restore_service.dart' show mergeBackup;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 10, 22, 12);

  group('isBackupDue', () {
    test('due at 7 days or never made, not at 6, not with the clock set back', () {
      expect(isBackupDue(null, now), isTrue);
      expect(isBackupDue(now.subtract(const Duration(days: 7)), now), isTrue);
      expect(isBackupDue(now.subtract(const Duration(days: 6, hours: 23)), now), isFalse);
      expect(isBackupDue(now.add(const Duration(days: 1)), now), isFalse);
    });
  });

  late Directory dir;
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('bk');
    // In memory: `VACUUM INTO` copies it the same way, and a file database
    // would cost a disk sync per schema statement in every setUp.
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({
      'theme': 'oled',
      'compactMode': true,
      'playbackSpeed': 1.25,
      'volume': 3,
      'lastQueueIds': ['a', 'b'], // a list setting (the per-track list keys are no longer exported, 189.4)
      'deviceId': 'dev-1',
      'deviceName': 'Telefono',
      'trustedDevices': '[]',
      'enrichMark': 42,
      'lastUpdateCheckDay': 20000,
      'playlistSorts': '{"12":"title:asc"}',
      'libraryGrid': true,
      'libraryDensity': 2,
    });
    prefs = await SharedPreferences.getInstance();
    final folder = await db
        .into(db.folders)
        .insert(FoldersCompanion.insert(path: '/music', addedAt: 1));
    for (var i = 0; i < 3; i++) {
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/music/$i.mp3',
              title: 'T$i',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
              folderId: Value(folder),
              isFavorite: Value(i == 0),
              playCount: Value(i == 0 ? 5 : 0),
              lastPlayedAt: Value(i == 0 ? 99 : null),
              lyricsPlain: Value(i == 0 ? 'la la' : null),
              lyricsSynced: Value(i == 0 ? '[00:01.00]la' : null),
              curiosities: Value(i == 0 ? 'curious' : null),
            ),
          );
    }
    final pl = await db
        .into(db.playlists)
        .insert(PlaylistsCompanion.insert(name: 'Mix', createdAt: 1));
    await db
        .into(db.playlistTracks)
        .insert(
          PlaylistTracksCompanion.insert(
            playlistId: pl,
            trackId: 1,
            position: 0,
          ),
        );
    await db
        .into(db.playlistTracks)
        .insert(
          PlaylistTracksCompanion.insert(
            playlistId: pl,
            trackId: 3,
            position: 1,
          ),
        );
    await db
        .into(db.playlistTracks)
        .insert(
          PlaylistTracksCompanion.insert(
            playlistId: pl,
            trackId: 2,
            position: 2,
          ),
        );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  BackupService service({File? downloads, Directory? themeDir}) {
    final covers = Directory(p.join(dir.path, 'covers'))..createSync();
    File(p.join(covers.path, 'a.jpg')).writeAsBytesSync(List.filled(500, 7));
    File(p.join(covers.path, 'b.bin')).writeAsBytesSync(List.filled(500, 0));
    return BackupService(
      db: db,
      prefs: prefs,
      coversDir: covers,
      themeDir: themeDir,
      downloadsFile: downloads ?? File(p.join(dir.path, 'downloads.json')),
      deviceId: 'dev-1',
      platform: 'linux',
      now: () => DateTime(2026, 10, 19, 12),
    );
  }

  test('the Offline folder never travels; after a restore reconcile(atStart) drops the rows left without a file (R-345)', () async {
    final off = Directory(p.join(dir.path, 'offline'))..createSync();
    final repo = OfflineRepository(db);
    for (final k in ['youtube:aaaaaaaaaaa', 'youtube:bbbbbbbbbbb']) {
      final name = k.replaceAll(':', '_');
      File(p.join(off.path, '$name.m4a')).writeAsBytesSync(List.filled(100, 1));
      await repo.upsert(k, fileName: '$name.m4a', bytes: 100, source: 0);
    }
    final out = p.join(dir.path, 'off.zip');
    await service().createBackup(out);
    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    expect(zip.files.where((f) => f.name.contains('offline') && f.name != 'codecore.sqlite'), isEmpty);

    // The restored database keeps the rows; the new device's Offline folder is empty.
    final copy = File(p.join(dir.path, 'off.sqlite'))
      ..writeAsBytesSync(zip.findFile('codecore.sqlite')!.content as List<int>);
    final db2 = AppDatabase(NativeDatabase(copy));
    addTearDown(db2.close);
    final repo2 = OfflineRepository(db2);
    expect(await repo2.all(), hasLength(2));
    final empty = Directory(p.join(dir.path, 'restored', 'offline'))..createSync(recursive: true);
    await OfflineStore(repo2, () async => empty).reconcile({'youtube:aaaaaaaaaaa', 'youtube:bbbbbbbbbbb'}, atStart: true);
    expect(await repo2.all(), isEmpty);
  });

  test('the playlists travel inside the zip, with their tracks in order', () async {
    final out = p.join(dir.path, 'pl.zip');
    await service().createBackup(out);
    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    final j = jsonDecode(utf8.decode(zip.findFile('user_data.json')!.content as List<int>)) as Map;
    final pls = j['playlists'] as List;
    expect(pls, hasLength(1));
    expect(pls.single['name'], 'Mix');
    expect([for (final i in pls.single['items'] as List) i['title']], ['T0', 'T2', 'T1']);
  });

  test('the file name carries the date', () {
    expect(
      BackupService.fileName(DateTime(2026, 3, 7)),
      'freekmusic-backup-2026-03-07.zip',
    );
  });

  test('the pictures of the custom themes travel as theme/<file>', () async {
    final themes = Directory(p.join(dir.path, 'theme'))..createSync();
    File(p.join(themes.path, 'bg.jpg')).writeAsBytesSync([4, 2]);
    final out = p.join(dir.path, 'th.zip');
    await service(themeDir: themes).createBackup(out);
    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    expect(zip.findFile('theme/bg.jpg')!.content, [4, 2]);
  });

  test('the zip holds manifest, settings, user data, database and covers (downloads.json is not backed up)', () async {
    final dl = File(p.join(dir.path, 'downloads.json'))
      ..writeAsStringSync('{"youtube:x":"/a.mp3"}');
    final out = p.join(dir.path, 'out.zip');
    final s = await service(downloads: dl).createBackup(out);
    expect(s.tracks, 3);
    expect(s.playlists, 1);
    expect(s.covers, 2);
    expect(s.bytes, File(out).lengthSync());

    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    expect(zip.files.map((f) => f.name).toSet(), {
      'manifest.json',
      'settings.json',
      'user_data.json',
      'codecore.sqlite',
      'covers/a.jpg',
      'covers/b.bin',
    });
    String text(String n) => utf8.decode(zip.findFile(n)!.content as List<int>);
    final manifest = jsonDecode(text('manifest.json')) as Map;
    expect(manifest['backupFormat'], 1);
    expect(manifest['schemaVersion'], db.schemaVersion);
    expect(manifest['deviceId'], 'dev-1');
    expect(manifest['folders'], ['/music']);

    final settings = jsonDecode(text('settings.json')) as Map;
    expect(settings.containsKey('deviceId'), isFalse);
    expect(
      settings.containsKey('enrichMark'),
      isFalse,
      reason: 'bound to this device',
    );
    expect(settings.containsKey('deviceName'), isFalse);
    expect(settings.containsKey('libraryGrid'), isFalse, reason: 'layout stays on the PC (D-739)');
    expect(settings.containsKey('libraryDensity'), isFalse);
    expect(settings.containsKey('lastUpdateCheckDay'), isFalse, reason: 'session of this device');
    expect(
      settings.containsKey('trustedDevices'),
      isFalse,
      reason: 'bound to this device',
    );
    expect(settings['compactMode'], {'t': 'bool', 'v': true});
    expect(settings['playbackSpeed'], {'t': 'double', 'v': 1.25});
    expect(settings['lastQueueIds'], {
      't': 'list',
      'v': ['a', 'b'],
    });
    expect(jsonDecode(text('user_data.json'))['format'], 1);
  });

  test(
    'the copied database opens with the same counts; temporary files are gone',
    () async {
      final out = p.join(dir.path, 'out.zip');
      final tmp = Directory(p.join(dir.path, 'tmp'))..createSync();
      await IOOverrides.runZoned(
        () => service().createBackup(out),
        getSystemTempDirectory: () => tmp,
      );
      expect(tmp.listSync(), isEmpty, reason: 'the work folder is removed');
      final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
      final copy = File(p.join(dir.path, 'copy.sqlite'))
        ..writeAsBytesSync(
          zip.findFile('codecore.sqlite')!.content as List<int>,
        );
      final db2 = AppDatabase(NativeDatabase(copy));
      addTearDown(db2.close);
      expect((await db2.select(db2.tracks).get()).length, 3);
      expect((await db2.select(db2.playlists).get()).single.name, 'Mix');
    },
  );

  test(
    'settings survive a round trip, without the device-bound keys',
    () async {
      final json =
          jsonDecode(jsonEncode(settingsToJson(prefs))) as Map<String, dynamic>;
      SharedPreferences.setMockInitialValues({'deviceId': 'other'});
      final fresh = await SharedPreferences.getInstance();
      await applySettingsJson(fresh, {
        ...json,
        'deviceId': {'t': 'string', 'v': 'hacked'},
      });
      expect(fresh.getString('theme'), 'oled');
      expect(fresh.getBool('compactMode'), isTrue);
      expect(fresh.getDouble('playbackSpeed'), 1.25);
      expect(fresh.getStringList('lastQueueIds'), ['a', 'b']);
      expect(fresh.getString('deviceId'), 'other');
      expect(fresh.getString('playlistSorts'), '{"12":"title:asc"}');
    },
  );

  test('F-602: a backup neither carries nor applies the keys that depend on the device (folder, LAN door, speaker Jam, widget...)', () async {
    const own = {
      'downloadLocation': '/own/dl', 'receiveFromLan': true, 'speakerJam.enabled': true, 'speakerJam.answers': '{}',
      'widget.title': 'x', 'scan_needs_permission': true, 'radioRefreshedAt': 5, 'theme': 'oled',
    };
    SharedPreferences.setMockInitialValues({...own});
    final json = settingsToJson(await SharedPreferences.getInstance());
    expect(json.keys, ['theme']);
    SharedPreferences.setMockInitialValues({'downloadLocation': '/mine', 'widget.title': 'mine'});
    final fresh = await SharedPreferences.getInstance();
    await applySettingsJson(fresh, {
      for (final e in own.entries)
        e.key: {'t': switch (e.value) { bool() => 'bool', int() => 'int', _ => 'string' }, 'v': e.value},
    });
    expect(fresh.getString('downloadLocation'), '/mine', reason: 'an old backup that holds it does not overwrite');
    expect(fresh.getString('widget.title'), 'mine');
    expect(fresh.containsKey('speakerJam.enabled'), isFalse);
    expect(fresh.getString('theme'), 'oled');
  });

  test('the side panel choice is device bound', () {
    expect(kDeviceBoundKeys, contains('sidePanel'));
  });

  test('the last seen version never travel in a backup', () async {
    SharedPreferences.setMockInitialValues({lastSeenVersionKey: '1.6.0', 'theme': 'oled'});
    final json = settingsToJson(await SharedPreferences.getInstance());
    expect(json.keys, ['theme']);
  });

  test('«scarica anche» keys of the imports never travel in a backup, neither written nor applied', () async {
    SharedPreferences.setMockInitialValues({'importDownloadToo.4': true, 'theme': 'oled'});
    final json = settingsToJson(await SharedPreferences.getInstance());
    expect(json.keys, ['theme']);
    SharedPreferences.setMockInitialValues({});
    final fresh = await SharedPreferences.getInstance();
    await applySettingsJson(fresh, {
      'importDownloadToo.9': {'t': 'bool', 'v': true},
    });
    expect(fresh.getKeys(), isEmpty);
  });

  /// A library with the same three tracks as [db] and none of its user data.
  Future<AppDatabase> freshLibrary() async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    for (var i = 0; i < 3; i++) {
      await fresh
          .into(fresh.tracks)
          .insert(
            TracksCompanion.insert(
              path: '/music/$i.mp3',
              title: 'T$i',
              albumKey: 'k',
              format: 'mp3',
              sizeBytes: 1,
              mtimeMs: 1,
              addedAt: 1,
            ),
          );
    }
    return fresh;
  }

  /// Backup of [db] restored (merged) into [fresh]; [edit] may rewrite the zip's JSON files first.
  Future<void> restoreInto(
    AppDatabase fresh, {
    void Function(Map<String, Map<String, dynamic>> json)? edit,
  }) async {
    final out = p.join(dir.path, 'rt.zip');
    await service().createBackup(out);
    if (edit != null) {
      final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
      final json = {
        for (final n in ['manifest.json', 'user_data.json'])
          n: jsonDecode(
            utf8.decode(zip.findFile(n)!.content as List<int>),
          ) as Map<String, dynamic>,
      };
      edit(json);
      final enc = Archive();
      for (final f in zip.files) {
        final body = json[f.name] != null
            ? utf8.encode(jsonEncode(json[f.name]))
            : f.content as List<int>;
        enc.addFile(ArchiveFile(f.name, body.length, body));
      }
      File(out).writeAsBytesSync(ZipEncoder().encode(enc));
    }
    await mergeBackup(
      File(out),
      fresh,
      Directory(p.join(dir.path, 'restored-covers'))..createSync(),
    );
  }

  Future<void> expectSameUserData(AppDatabase fresh) async {
    final favs = (await fresh.select(fresh.tracks).get())
        .where((t) => t.isFavorite)
        .map((t) => t.path);
    expect(favs, ['/music/0.mp3']);
    final t0 = (await fresh.select(fresh.tracks).get()).firstWhere(
      (t) => t.path == '/music/0.mp3',
    );
    expect((t0.playCount, t0.lastPlayedAt), (5, 99));
    expect(
      (t0.lyricsPlain, t0.lyricsSynced, t0.curiosities),
      ('la la', '[00:01.00]la', 'curious'),
    );
    final pl = await fresh.select(fresh.playlists).getSingle();
    expect(pl.name, 'Mix');
    final items = await fresh.select(fresh.playlistTracks).get();
    expect(
      [for (final i in items) (i.trackId, i.position)],
      [(1, 0), (3, 1), (2, 2)],
    );
  }

  test('hand-typed transliterations travel in user_data.json (no longer in settings.json); a backup without them stays valid', () async {
    final out = p.join(dir.path, 'rom.zip');
    // Track 3 has no other user data: the transliteration alone must keep it in.
    await prefs.setString('manualRomanization', '{"1":"la la","3":"ra ra"}');
    await TrackMarksRepository(db).addMissingRomanizations({1: 'la la', 3: 'ra ra'}); // user_data.json reads the database
    await service().createBackup(out);
    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    Map<String, dynamic> read(String n) =>
        jsonDecode(utf8.decode(zip.findFile(n)!.content as List<int>))
            as Map<String, dynamic>;
    expect(read('settings.json').containsKey('manualRomanization'), isFalse, reason: 'a retired key is never exported (189.4)');
    final fresh = await freshLibrary();
    final report = await mergeBackup(
      File(out),
      fresh,
      Directory(p.join(dir.path, 'rom-covers'))..createSync(),
    );
    expect(report.romanizations, {1: 'la la', 3: 'ra ra'});

    // Older backup: no field at all.
    await prefs.remove('manualRomanization');
    await db.delete(db.trackUserMarks).go();
    await service().createBackup(out);
    final older = await mergeBackup(
      File(out),
      await freshLibrary(),
      Directory(p.join(dir.path, 'rom-covers'))..createSync(),
    );
    expect(older.romanizations, isEmpty);
    expect(older.recognized, greaterThan(0));
  });

  test(
    'the merge brings a transliteration only for the text it matches',
    () async {
      final out = p.join(dir.path, 'rom2.zip');
      await TrackMarksRepository(db).addMissingRomanizations({1: 'la la', 3: 'ra ra'});
      await service().createBackup(out);
      final fresh = await freshLibrary();
      // Track 1 has the very same lyrics already; track 3 has another text.
      await (fresh.update(fresh.tracks)..where((t) => t.id.equals(1))).write(
        const TracksCompanion(
          lyricsPlain: Value('la la'),
          lyricsSynced: Value('[00:01.00]la'),
        ),
      );
      await (fresh.update(fresh.tracks)..where((t) => t.id.equals(3))).write(
        const TracksCompanion(lyricsPlain: Value('something else')),
      );
      final report = await mergeBackup(
        File(out),
        fresh,
        Directory(p.join(dir.path, 'rom2-covers'))..createSync(),
      );
      expect(report.romanizations, {1: 'la la'});
    },
  );

  test('a backup in today\'s format restores into a fresh library with the same user data', () async {
    final fresh = await freshLibrary();
    await restoreInto(
      fresh,
      edit: (j) {
        expect(j['manifest.json']!['playlistCount'], 1);
        expect(j['manifest.json']!['trackCount'], 3);
      },
    );
    await expectSameUserData(fresh);
  });

  test('a backup with unknown extra fields (top level and inside entries) restores as if they were absent', () async {
    final fresh = await freshLibrary();
    await restoreInto(
      fresh,
      edit: (j) {
        j['manifest.json']!['future'] = {'x': 1};
        j['user_data.json']!['future'] = [1, 2];
        (j['user_data.json']!['tracks'] as List).first['whatever'] = 7;
        (j['user_data.json']!['playlists'] as List).first['extra'] = 'y';
        ((j['user_data.json']!['playlists'] as List).first['items'] as List)
                .first['more'] =
            true;
      },
    );
    await expectSameUserData(fresh);
  });

  group('automatic backup (R-241)', () {
    final now = DateTime(2026, 10, 19, 12);
    late Directory out;
    DateTime? saved;
    final errors = <Object>[];

    String name(int daysAgo) =>
        autoBackupName(now.subtract(Duration(days: daysAgo)));
    List<String> names() =>
        out.listSync().map((e) => p.basename(e.path)).toList()..sort();

    Future<bool> run(DateTime? lastAt, {String? folder, DateTime? at}) =>
        runAutoBackupIfDue(
          service: service(),
          enabled: true,
          folder: folder ?? out.path,
          lastAt: lastAt,
          now: at ?? now,
          saveLastAt: (d) async => saved = d,
          onError: (e, _) => errors.add(e),
        );

    setUp(() {
      out = Directory(p.join(dir.path, 'out'))..createSync();
      saved = null;
      errors.clear();
    });

    test('at 7 days a zip is born and the last backup time is saved', () async {
      expect(await run(now.subtract(const Duration(days: 7))), isTrue);
      expect(names(), [name(0)]);
      expect(saved, now);
    });

    test('at 6 days nothing happens', () async {
      expect(await run(now.subtract(const Duration(days: 6))), isFalse);
      expect(names(), isEmpty);
      expect(saved, isNull);
    });

    test('off, or without a folder, nothing happens', () async {
      expect(
        await runAutoBackupIfDue(
          service: service(),
          enabled: false,
          folder: out.path,
          lastAt: null,
          now: now,
          saveLastAt: (d) async => saved = d,
          onError: (e, _) => errors.add(e),
        ),
        isFalse,
      );
      expect(await run(null, folder: ''), isFalse);
      expect(names(), isEmpty);
    });

    test('the 4th oldest is deleted, other files never', () async {
      for (final d in [7, 14, 21]) {
        File(p.join(out.path, name(d))).writeAsStringSync('old');
      }
      File(p.join(out.path, 'notes.zip')).writeAsStringSync('mine');
      for (final d in [30, 40, 50]) {
        File(p.join(out.path, BackupService.fileName(now.subtract(Duration(days: d))))).writeAsStringSync('manual');
      }
      File(p.join(out.path, 'freekmusic-backup-x.zip')).writeAsStringSync('mine');
      await run(now.subtract(const Duration(days: 7)));
      expect(names(), [
        for (final d in [30, 40, 50]) BackupService.fileName(now.subtract(Duration(days: d))),
        'freekmusic-backup-x.zip',
        'notes.zip',
        name(14),
        name(7),
        name(0),
      ]..sort());
    });

    test('the zip just written is never deleted, even with a newer one around', () async {
      for (final d in [-3, -2, -1]) {
        File(p.join(out.path, name(d))).writeAsStringSync('future');
      }
      await run(null);
      expect(names().contains(name(0)), isTrue);
      expect(names().length, 3);
    });

    group('through MediaStore (Android 11+, D-883)', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      const ch = MethodChannel('codecore/backupstore');
      final entries = <String>[];
      final calls = <String>[];
      var refuse = false;

      setUp(() {
        entries.clear();
        calls.clear();
        refuse = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, (c) async {
          calls.add(c.method);
          switch (c.method) {
            case 'publish':
              if (refuse) throw PlatformException(code: 'refused', message: 'no Music for zip');
              expect(File(c.arguments['path'] as String).existsSync(), isTrue, reason: 'written from the finished temp zip');
              entries.add(c.arguments['name'] as String);
              return null;
            case 'list':
              return [...entries, 'notes.zip'];
            case 'delete':
              entries.remove(c.arguments['name']);
              return null;
          }
          return null;
        });
      });
      tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, null));

      Future<bool> viaStore({String fallback = ''}) async {
        var fell = false;
        final ok = await runAutoBackupIfDue(
          service: service(),
          enabled: true,
          folder: p.join(dir.path, 'never-made'),
          lastAt: null,
          now: now,
          saveLastAt: (d) async => saved = d,
          onError: (e, _) => errors.add(e),
          store: BackupStore(),
          fallbackFolder: fallback,
          onFallback: () => fell = true,
        );
        expect(fell, refuse && ok);
        return ok;
      }

      test('the zip goes to the store, not to the folder; rotation keeps 3 and touches only auto zips', () async {
        entries.addAll([name(7), name(14), name(21)]);
        expect(await viaStore(), isTrue);
        expect(entries..sort(), [name(14), name(7), name(0)]..sort());
        expect(Directory(p.join(dir.path, 'never-made')).existsSync(), isFalse);
        expect(saved, now);
      });

      test('a refused insert falls back to the Documents folder and the backup is made there', () async {
        refuse = true;
        final docs = p.join(dir.path, 'Documents', 'FreeKmusic');
        for (final d in [7, 14, 21]) {
          Directory(docs).createSync(recursive: true);
          File(p.join(docs, name(d))).writeAsStringSync('old');
        }
        expect(await viaStore(fallback: docs), isTrue);
        expect(Directory(docs).listSync().map((e) => p.basename(e.path)).toList()..sort(), [name(14), name(7), name(0)]..sort());
        expect(errors, isEmpty);
        expect(saved, now);
      });

      test('a refusal with nowhere to fall back reports an error', () async {
        refuse = true;
        expect(await viaStore(), isFalse);
        expect(errors, hasLength(1));
        expect(saved, isNull);
      });
    });

    test('desktop: a folder that does not exist yet (the app default) is made', () async {
      final fresh = p.join(dir.path, 'Documents', 'FreeKmusic', 'Backup');
      expect(await run(null, folder: fresh), isTrue);
      expect(File(p.join(fresh, name(0))).existsSync(), isTrue);
    });

    test('a failed write leaves the earlier zips intact and no partial zip', () async {
      final sameDay = File(p.join(out.path, name(0)))..writeAsStringSync('old');
      final earlier = File(p.join(out.path, name(7)))..writeAsStringSync('older');
      final svc = service();
      await db.close(); // the copy of the database fails after the folder probe
      await runAutoBackupIfDue(
        service: svc,
        enabled: true,
        folder: out.path,
        lastAt: null,
        now: now,
        saveLastAt: (d) async => saved = d,
        onError: (e, _) => errors.add(e),
      );
      expect(errors, hasLength(1));
      expect(sameDay.readAsStringSync(), 'old');
      expect(earlier.readAsStringSync(), 'older');
      expect(names(), [name(7), name(0)]);
    });

    test('after a failure the runner does not try again until the next start', () async {
      final notAFolder = File(p.join(dir.path, 'file.txt'))..writeAsStringSync('x');
      final runner = AutoBackupRunner();
      for (var i = 0; i < 3; i++) {
        await runner.run(
          service: service(),
          enabled: true,
          folder: notAFolder.path,
          lastAt: null,
          now: now,
          saveLastAt: (d) async => saved = d,
          onError: (e, _) => errors.add(e),
        );
      }
      expect(errors, hasLength(1));
    });

    test('an error goes to the callback and the last time is not saved', () async {
      final notAFolder = File(p.join(dir.path, 'file.txt'))..writeAsStringSync('x');
      await run(null, folder: notAFolder.path);
      expect(errors, hasLength(1));
      expect(saved, isNull);
    });
  });
}
