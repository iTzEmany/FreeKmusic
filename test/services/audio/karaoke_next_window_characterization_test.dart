import 'package:codecore/core/audio/queue_id.dart';
// Characterization of two small corners, as of today:
//  - karaokeChanged with a missing origin (the base file is not there: the hook
//    answers null) and a change that arrives while a load is in flight.
//  - NextWindow (F-127, had no test of its own): a result that comes back after
//    its token expired (clear(), or a newer refresh) is dropped and never
//    reaches the backend.
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/next_window.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

void main() {
  late AppDatabase db;
  late FakeBackend backend;
  late List<int> ids;
  late List<Track> rows;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    backend = FakeBackend();
    for (final n in ['a', 'b']) {
      await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/$n.mp3', title: n, albumKey: 'k', format: 'mp3',
          sizeBytes: 1, mtimeMs: 1, addedAt: 1, durationMs: const Value(100000)));
    }
    rows = await db.select(db.tracks).get();
    ids = rows.map((t) => t.id).toList();
  });
  tearDown(() => db.close());

  group('karaokeChanged', () {
    late CodecoreAudioHandler handler;
    setUp(() {
      handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
    });
    tearDown(() => handler.dispose());

    test('a missing origin: the hook answers null, the own file reloads in place', () async {
      handler.karaokeSource = (t, _) async => null; // base not there
      await handler.playQueue([for (final i in ids) QueueId(i)], 0);
      backend.posC.add(const Duration(seconds: 30));
      await pumpEventQueue();
      final before = backend.loaded.length;
      await handler.karaokeChanged('/cache/a.wav');
      // The wanted base is not what plays (null), so it reloads the own file at 30 s.
      expect(backend.loaded.length, before + 1);
      expect(backend.loaded.last, '/m/a.mp3');
      expect(backend.seeks.last, const Duration(seconds: 30));
      expect(handler.karaokePath, isNull);
      expect(handler.isPlaying, isTrue);
    });

    test('a change during a load takes the load\'s position and play state', () async {
      final gate = Completer<void>();
      var held = false;
      handler.karaokeSource = (t, _) async {
        if (held) await gate.future;
        return null;
      };
      await handler.playQueue([for (final i in ids) QueueId(i)], 0);
      held = true;
      final skip = handler.skipToNext(); // loads b; waits in the hook
      await pumpEventQueue();
      final change = handler.karaokeChanged('/cache/b.wav');
      await pumpEventQueue();
      gate.complete();
      await Future.wait([skip, change]);
      await pumpEventQueue();
      expect(backend.loaded.last, '/m/b.mp3');
      expect(handler.currentTrack?.title, 'b');
      expect(handler.isPlaying, isTrue);
    });
  });

  group('NextWindow', () {
    late PlayQueue queue;
    late NextWindow window;

    setUp(() {
      queue = PlayQueue()..setItems(ids);
      window = NextWindow(queue, backend);
    });

    Future<void> refresh(Future<({Track track, String path})?> Function(int) resolve) =>
        window.refresh(rows[0],
            enabled: true, volumeFor: (_) => 1, overlap: (_, _) => false, resolve: resolve);

    test('a result that comes back after clear() is dropped', () async {
      final gate = Completer<void>();
      final pending = refresh((id) async {
        await gate.future;
        return (track: rows[1], path: rows[1].path);
      });
      await pumpEventQueue();
      window.clear(); // the token expires
      gate.complete();
      await pending;
      expect(backend.nextCalls, isEmpty);
      expect(window.track, isNull);
      expect(window.id, isNull);
    });

    test('an older refresh that finishes after a newer one never reaches the backend', () async {
      final slow = Completer<void>();
      final first = refresh((id) async {
        await slow.future;
        return (track: rows[1], path: '/old/b.mp3');
      });
      await pumpEventQueue();
      window.invalidate();
      await refresh((id) async => (track: rows[1], path: '/new/b.mp3'));
      slow.complete();
      await first;
      expect(backend.nextCalls, ['/new/b.mp3']);
      expect(window.track?.id, rows[1].id);
    });

    test('with nothing to prepare the backend is told null', () async {
      await refresh((id) async => null);
      expect(backend.nextCalls, [null]);
      expect(window.track, isNull);
    });
  });
}
