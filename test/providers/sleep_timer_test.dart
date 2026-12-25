import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/sleep_timer_provider.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:codecore/data/settings/settings_store.dart';

import '../support/fake_backend.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

/// The Jam as the timer sees it: this phone is [ownId]; commands and fades are recorded.
class _Jam extends JamController {
  _Jam(this.own);
  final String own;
  final sent = <JamCommand>[];
  final gains = <double>[];
  var released = 0;
  JamError? answer;

  /// Set: commands are answered when the test completes it.
  Completer<void>? held;

  @override
  String get ownId => own;

  @override
  JamUiState build() => const JamUiState();

  void put(JamState? s) => state = s == null
      ? const JamUiState(phase: JamPhase.ended)
      : JamUiState(phase: JamPhase.active, role: own == 'host' ? JamRole.host : JamRole.guest, jam: s);

  @override
  int jamNowMs() => 0;

  @override
  Future<JamError?> send(JamCommand cmd) async {
    sent.add(cmd);
    await held?.future;
    return answer;
  }

  @override
  Future<void> setFade(double gain) async => gains.add(gain);

  @override
  void endFade() => released++;
}

JamState _state(List<String> outputs, {int current = 0, int positionMs = 0, bool playing = true}) => JamState(
  version: 1,
  items: const [
    JamItem(id: 1, ownerDeviceId: 'host', title: 'a', ext: 'mp3', durationMs: 180000),
    JamItem(id: 2, ownerDeviceId: 'host', title: 'b', ext: 'mp3', durationMs: 180000),
  ],
  currentIndex: current,
  playing: playing,
  positionMs: positionMs,
  hostDeviceId: 'host',
  outputDeviceId: outputs.first,
  outputDeviceIds: outputs.length > 1 ? outputs : const [],
);

void main() {
  group('in a Jam', () {
    late _Jam jam;
    late CodecoreAudioHandler handler;
    late FakeBackend backend;

    /// The container, with the timer alive before the Jam (as at the app root).
    Future<ProviderContainer> open(String own) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      backend = FakeBackend();
      handler = CodecoreAudioHandler(backend, PlayQueue(), TrackRepository(db),
          streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db), onError: (_) {});
      addTearDown(handler.dispose);
      jam = _Jam(own);
      final c = ProviderContainer(overrides: [
        audioHandlerProvider.overrideWithValue(handler),
        settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
        jamProvider.overrideWith(() => jam),
      ]);
      addTearDown(c.dispose);
      c.listen(sleepTimerProvider, (_, _) {});
      return c;
    }

    for (final (own, other) in [('host', 'peer'), ('peer', 'host')]) {
      for (final alone in [true, false]) {
        test('$own, ${alone ? 'only output: the Jam pauses' : 'other outputs: this phone leaves'}', () async {
          final c = await open(own);
          jam.put(_state(alone ? [own] : [own, other]));
          fakeAsync((async) {
            c.read(sleepTimerProvider.notifier).startMinutes(15);
            async.elapse(const Duration(minutes: 15));
            async.flushMicrotasks();
          });
          final cmd = jam.sent.single;
          expect(cmd.type, alone ? JamCommandType.pause : JamCommandType.setOutput);
          if (!alone) expect(cmd.deviceId, other);
          expect(jam.gains.last, lessThan(0.1)); // faded this phone's player only
          expect(jam.sent.any((s) => s.type == JamCommandType.volume), isFalse);
          expect(jam.gains.last, 0);
        });
      }
    }

    test('a timer of the normal player is dropped when a Jam starts, and none survives the Jam', () async {
      final c = await open('host');
      final n = c.read(sleepTimerProvider.notifier);
      n.startAtTrackEnd();
      jam.put(_state(['host']));
      await pumpEventQueue();
      expect(c.read(sleepTimerProvider).active, isFalse);
      expect(handler.pauseAtTrackEnd, isFalse);

      n.startAtTrackEnd();
      expect(handler.pauseAtTrackEnd, isFalse); // the local player is not the one playing
      jam.put(null);
      await pumpEventQueue();
      expect(c.read(sleepTimerProvider).active, isFalse);
      expect(jam.sent, isEmpty);
    });

    test('leaving the outputs drops the timer', () async {
      final c = await open('peer');
      jam.put(_state(['peer', 'host']));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startMinutes(15);
      jam.put(_state(['host']));
      await pumpEventQueue();
      expect(c.read(sleepTimerProvider).active, isFalse);
    });

    test('«end of track»: this phone stops before reporting the end', () async {
      final c = await open('host');
      jam.put(_state(['host']));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startAtTrackEnd();
      jam.reportTrackEnded(1);
      await pumpEventQueue();
      expect(jam.sent.map((s) => s.type), [JamCommandType.pause, JamCommandType.trackEnded]);
      expect(c.read(sleepTimerProvider).atTrackEnd, isFalse);
    });

    test('«end of track»: another output ending first stops this phone too', () async {
      final c = await open('peer');
      jam.put(_state(['peer', 'host'], positionMs: 179000));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startAtTrackEnd();
      jam.put(_state(['peer', 'host'], current: 1));
      await pumpEventQueue();
      expect(jam.sent.single.type, JamCommandType.setOutput);
      expect(jam.sent.single.deviceId, 'host');
    });

    test('«end of track»: the other output leaves first and then the Jam moves on', () async {
      final c = await open('peer');
      jam.put(_state(['peer', 'host'], positionMs: 179000));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startAtTrackEnd();
      jam.put(_state(['peer'], positionMs: 179500)); // one output: not synced any more
      jam.put(_state(['peer'], current: 1));
      await pumpEventQueue();
      expect(jam.sent.single.type, JamCommandType.pause);
    });

    /// A timer run out on [own] while [other] plays too.
    (ProviderContainer, void Function(Duration)) expired(ProviderContainer c, FakeAsync async) {
      c.read(sleepTimerProvider.notifier).startMinutes(15);
      async.elapse(const Duration(minutes: 15));
      return (c, async.elapse);
    }

    test('after expiry a phone brought back by a stale command leaves again, silent', () async {
      final c = await open('host');
      jam.put(_state(['host', 'peer']));
      fakeAsync((async) {
        final (_, elapse) = expired(c, async);
        jam.put(_state(['peer']));
        elapse(const Duration(seconds: 2));
        jam.put(_state(['host'])); // the other phone's «only you» crossed ours
        elapse(Duration.zero);
        expect(jam.sent.map((s) => s.type), [JamCommandType.setOutput, JamCommandType.pause]);
        expect((jam.gains.last, jam.released), (0, 0));
        jam.put(_state(['peer']));
        elapse(SleepTimerNotifier.leftGrace);
        expect((c.read(sleepTimerProvider).active, jam.released), (false, 1));
      });
    });

    test('a failed exit keeps this phone silent and is retried until the Jam pauses', () async {
      final c = await open('peer');
      jam.answer = JamError.unreachable;
      jam.put(_state(['peer', 'host']));
      fakeAsync((async) {
        final (_, elapse) = expired(c, async);
        elapse(SleepTimerNotifier.retryEvery * 2);
        expect(jam.sent.length, 3);
        expect(jam.sent.every((s) => s.type == JamCommandType.setOutput && s.deviceId == 'host'), isTrue);
        expect((jam.gains.last, jam.released, c.read(sleepTimerProvider).active), (0, 0, true));
        jam.put(_state(['peer', 'host'], playing: false));
        elapse(SleepTimerNotifier.retryEvery * 2);
        expect((jam.sent.length, jam.released, c.read(sleepTimerProvider).active), (3, 1, false));
      });
    });

    for (final (name, act, ends) in [
      ('cancel', (SleepTimerNotifier n, _Jam j) => n.cancel(), true),
      ('play', (SleepTimerNotifier n, _Jam j) => j.noteUserSound(const JamCommand.play()), true),
      ('choosing this phone as output', (SleepTimerNotifier n, _Jam j) => j.noteUserSound(const JamCommand.setOutput('peer')), true),
      ('choosing this phone among several', (SleepTimerNotifier n, _Jam j) => j.noteUserSound(const JamCommand.setOutputs(['host', 'peer'])), true),
      ('choosing the other one', (SleepTimerNotifier n, _Jam j) => j.noteUserSound(const JamCommand.setOutput('host')), false),
    ]) {
      test('after expiry, $name ${ends ? 'gives the volume back' : 'changes nothing'}', () async {
        final c = await open('peer');
        jam.answer = JamError.unreachable;
        jam.put(_state(['peer', 'host']));
        fakeAsync((async) {
          expired(c, async);
          act(c.read(sleepTimerProvider.notifier), jam);
          async.elapse(Duration.zero);
          expect((c.read(sleepTimerProvider).active, jam.released), ends ? (false, 1) : (true, 0));
          c.read(sleepTimerProvider.notifier).cancel();
        });
      });
    }

    test('«end of track»: a skip in the middle of the song does not stop this phone', () async {
      final c = await open('peer');
      jam.put(_state(['peer', 'host'], positionMs: 60000));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startAtTrackEnd();
      jam.put(_state(['peer', 'host'], current: 1));
      await pumpEventQueue();
      expect(jam.sent, isEmpty);
      expect(c.read(sleepTimerProvider).atTrackEnd, isTrue);
    });

    test('asleep, leaving the outputs does not drop the timer', () async {
      final c = await open('host');
      jam.put(_state(['host', 'peer']));
      await pumpEventQueue();
      c.read(sleepTimerProvider.notifier).startAtTrackEnd();
      jam.reportTrackEnded(1);
      await pumpEventQueue();
      jam.put(_state(['peer']));
      await pumpEventQueue();
      expect((c.read(sleepTimerProvider).asleep, jam.released), (true, 0));
    });

    test('after expiry, a new timer survives «play»', () async {
      final c = await open('peer');
      jam.answer = JamError.unreachable;
      jam.put(_state(['peer', 'host']));
      fakeAsync((async) {
        expired(c, async);
        final n = c.read(sleepTimerProvider.notifier)..cancel();
        n.startMinutes(15);
        jam.noteUserSound(const JamCommand.play());
        expect(c.read(sleepTimerProvider).active, isTrue);
        n.cancel();
      });
    });

    test('brought back and leaving again, the phone is watched for the whole grace', () async {
      final c = await open('host');
      jam.put(_state(['host', 'peer']));
      fakeAsync((async) {
        final (_, elapse) = expired(c, async);
        jam.put(_state(['peer']));
        elapse(SleepTimerNotifier.leftGrace - const Duration(seconds: 2));
        jam.put(_state(['host']));
        elapse(const Duration(seconds: 1));
        jam.put(_state(['peer']));
        elapse(SleepTimerNotifier.leftGrace - const Duration(seconds: 1));
        expect(c.read(sleepTimerProvider).asleep, isTrue);
        elapse(const Duration(seconds: 1));
        expect(c.read(sleepTimerProvider).asleep, isFalse);
      });
    });

    test('an exit still waiting for its answer is not asked twice', () async {
      final c = await open('peer');
      jam.put(_state(['peer', 'host']));
      fakeAsync((async) {
        jam.held = Completer<void>();
        final (_, elapse) = expired(c, async);
        elapse(SleepTimerNotifier.retryEvery * 2);
        expect(jam.sent, hasLength(1));
        c.read(sleepTimerProvider.notifier).cancel();
        jam.held!.complete();
        elapse(Duration.zero);
      });
    });

    test('a Jam starting during the local fade leaves the local volume as it was', () async {
      final c = await open('host');
      fakeAsync((async) {
        c.read(sleepTimerProvider.notifier).startMinutes(15);
        async.elapse(const Duration(minutes: 15) - const Duration(seconds: 2));
        expect(backend.volumes.last, lessThan(0.8));
        jam.put(_state(['host']));
        async.elapse(const Duration(seconds: 5));
        expect(backend.volumes.last, 1.0);
      });
    });
  });

  test('timer states', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final handler = CodecoreAudioHandler(
        FakeBackend(), PlayQueue(), TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {});
    final c = ProviderContainer(overrides: [
      audioHandlerProvider.overrideWithValue(handler),
      settingsStoreProvider
          .overrideWithValue(await SettingsStore.open()),
    ]);
    addTearDown(c.dispose);
    final n = c.read(sleepTimerProvider.notifier);

    n.startAtTrackEnd();
    expect(c.read(sleepTimerProvider).atTrackEnd, true);
    expect(handler.pauseAtTrackEnd, true);

    n.startMinutes(30);
    expect(c.read(sleepTimerProvider).endsAt, isNotNull);
    expect(handler.pauseAtTrackEnd, false);

    n.cancel();
    expect(c.read(sleepTimerProvider).active, false);
  });

  test('«end of track» clears once the handler has stopped at it', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TrackRepository(db);
    final id = await db.into(db.tracks).insert(TracksCompanion.insert(
          path: '/m/a.mp3',
          title: 'a',
          albumKey: 'k',
          format: 'mp3',
          sizeBytes: 1,
          mtimeMs: 1,
          addedAt: 1,
        ));
    final backend = FakeBackend();
    final handler = CodecoreAudioHandler(backend, PlayQueue(), repo, streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
        onError: (_) {});
    addTearDown(handler.dispose);
    final c = ProviderContainer(overrides: [
      audioHandlerProvider.overrideWithValue(handler),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
    ]);
    addTearDown(c.dispose);
    c.read(sleepTimerProvider); // alive, listening
    await handler.playQueue([QueueId(id)], 0);
    c.read(sleepTimerProvider.notifier).startAtTrackEnd();
    expect(c.read(sleepTimerProvider).active, true);

    backend.stateC.add(BackendState.completed);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(c.read(sleepTimerProvider).active, false);
    expect(handler.pauseAtTrackEnd, false);
  });
}
