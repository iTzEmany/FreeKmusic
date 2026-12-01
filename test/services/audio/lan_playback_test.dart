import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/online_entries.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/audio/playback_persistence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late OnlineEntries online;
  late CodecoreAudioHandler handler;
  late List<PlaybackFailure> failures;
  late List<int> lanFailed;
  late int libraryId;

  LanSource src(String n) => LanSource(
        uri: Uri.parse('http://192.168.1.5:8080/t/$n'),
        headers: {'X-Token': 'tok$n'},
        title: 'Lan $n',
        durationMs: 200000,
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/a.mp3', title: 'a', albumKey: 'k', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(200000)));
    libraryId = (await db.select(db.tracks).get()).single.id;
    backend = FakeBackend();
    online = OnlineEntries();
    failures = [];
    lanFailed = [];
    handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
        onError: failures.add, online: online)
      ..onLanFailed = lanFailed.add;
  });
  tearDown(() async {
    await handler.dispose();
    await db.close();
  });

  test('a LAN entry loads its exact uri and headers and is not persisted', () async {
    final id = online.registerLan(src('1'));
    await handler.playQueue([id, libraryId], 0);
    final l = backend.loadedUris.single;
    expect(l.uri.toString(), 'http://192.168.1.5:8080/t/1');
    expect(l.headers, {'X-Token': 'tok1'});
    expect(backend.loaded, isEmpty);
    expect(handler.mediaItem.value!.title, 'Lan 1');
    expect(savedQueue([id, libraryId], 0).ids, [libraryId]);
  });

  test('a load failure reports once and moves to the next track', () async {
    final bad = online.registerLan(src('bad'));
    backend.failing.add(src('bad').uri.toString());
    await handler.playQueue([bad, libraryId], 0);
    expect(lanFailed, [bad]);
    expect(failures.single.reason, PlaybackFailureReason.onlineUnavailable);
    expect(backend.loaded, ['/m/a.mp3']);
  });

  test('an explicit start position is honoured', () async {
    final id = online.registerLan(src('1'));
    await handler.restore([id], 0, const Duration(seconds: 30));
    expect(backend.seeks, [const Duration(seconds: 30)]);
  });
}
