import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/player_streams.dart' show audioHandlerProvider;
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/providers/resume_on_connect_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/android/release_notifier.dart';
import 'package:codecore/services/audio/bluetooth_outputs.dart';
import 'package:codecore/services/audio/codecore_audio_handler.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_write_repository.dart';

class _FakeJam extends JamController {
  @override
  JamUiState build() => const JamUiState();
  void set(JamPhase p) => state = state.copyWith(phase: p);
}

class _Backend extends FakeBackend {
  int plays = 0;
  bool throwOnPlay = false;
  @override
  Future<void> play() async {
    plays++;
    if (throwOnPlay) throw StateError('audio focus denied');
    return super.play();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const audio = MethodChannel('codecore/audio');
  const notify = MethodChannel('codecore/notify');

  late AppDatabase db;
  late CodecoreAudioHandler handler;
  late _Backend backend;
  late ProviderContainer c;
  late List<MethodCall> calls;
  late List<String?> targets; // what takeLaunchTarget answers, one per call
  var btActive = true;

  Future<void> wait([int ms = 120]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> connect(String address) async {
    handleBluetoothCall('bluetoothConnected', {
      'address': address,
      'name': 'x',
    });
    await wait();
  }

  Future<void> tap() async {
    targets.add('resume');
    await messenger.handlePlatformMessage(
      'codecore/notify',
      notify.codec.encodeMethodCall(const MethodCall('launchTarget')),
      (_) {},
    );
    await wait();
  }

  Future<void> start({bool queue = true, List<String>? chosen}) async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            path: '/m/t.mp3',
            title: 'Song',
            albumKey: 'a|b',
            format: 'mp3',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
          ),
        );
    final id = (await db.select(db.tracks).get()).first.id;
    backend = _Backend();
    handler = CodecoreAudioHandler(
      backend,
      PlayQueue(),
      TrackRepository(db), streamRows: StreamRowRepository(db), trackWrites: TrackWriteRepository(db),
      onError: (_) {},
    );
    if (queue) {
      await handler.playQueue([QueueId(id)], 0);
      await handler.pause();
    }
    final store = await SettingsStore.open();
    c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        audioHandlerProvider.overrideWithValue(handler),
        settingsStoreProvider.overrideWithValue(store),
        jamProvider.overrideWith(_FakeJam.new),
        releaseNotifierProvider.overrideWithValue(
          ReleaseNotifier(channel: notify),
        ),
      ],
    );
    if (chosen != null) {
      c
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(resumeDevices: chosen));
    }
    c.listen(resumeOnConnectProvider, (_, _) {});
    await wait();
  }

  setUp(() {
    debugIsAndroidOverride = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    btActive = true;
    calls = [];
    targets = [];
    messenger.setMockMethodCallHandler(audio, (m) async {
      calls.add(m);
      return m.method == 'bluetoothOutputActive' ? btActive : null;
    });
    messenger.setMockMethodCallHandler(notify, (m) async {
      if (m.method == 'takeLaunchTarget') {
        return targets.isEmpty ? null : targets.removeAt(0);
      }
      return null;
    });
  });

  tearDown(() async {
    c.dispose();
    await handler.dispose();
    await db.close();
    debugIsAndroidOverride = null;
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(audio, null);
    messenger.setMockMethodCallHandler(notify, null);
  });

  Object? args(String m) => calls
      .lastWhere((x) => x.method == m, orElse: () => const MethodCall(''))
      .arguments;

  test(
    'the chosen devices are pushed to the native side at start and on change',
    () async {
      await start(chosen: ['AA:01']);
      expect(args('setResumeDevices'), ['AA:01']);
      c
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(resumeDevices: ['AA:01', 'BB:02']));
      await wait(20);
      expect(args('setResumeDevices'), ['AA:01', 'BB:02']);
    },
  );

  test(
    'a Jam tells the native side to stay out, and the end lifts it',
    () async {
      await start();
      expect(args('setResumeBlocked'), false);
      (c.read(jamProvider.notifier) as _FakeJam).set(JamPhase.active);
      await wait(20);
      expect(args('setResumeBlocked'), true);
      (c.read(jamProvider.notifier) as _FakeJam).set(JamPhase.idle);
      await wait(20);
      expect(args('setResumeBlocked'), false);
    },
  );

  test('playing removes the «Riprendi» notification', () async {
    await start();
    calls.clear();
    await handler.play();
    await wait(20);
    expect(calls.any((m) => m.method == 'cancelResumeNotification'), isTrue);
  });

  test('a chosen device connecting plays the restored queue', () async {
    await start(chosen: ['AA']);
    await connect('AA');
    expect(backend.playing, isTrue);
  });

  test('an address not chosen does nothing', () async {
    await start(chosen: ['AA']);
    await connect('ZZ');
    expect(backend.playing, isFalse);
  });

  test('already playing: no second play', () async {
    await start(chosen: ['AA']);
    await handler.play();
    final before = backend.plays;
    await connect('AA');
    expect(backend.plays, before);
  });

  test('an empty queue: nothing plays', () async {
    await start(queue: false, chosen: ['AA']);
    await connect('AA');
    expect(backend.playing, isFalse);
  });

  for (final p in [JamPhase.requesting, JamPhase.active]) {
    test('a Jam in phase $p: nothing plays', () async {
      await start(chosen: ['AA']);
      (c.read(jamProvider.notifier) as _FakeJam).set(p);
      await connect('AA');
      expect(backend.playing, isFalse);
    });
  }

  test('off Android nothing is started or pushed', () async {
    debugIsAndroidOverride = false;
    await start(chosen: ['AA']);
    await connect('AA');
    expect(backend.playing, isFalse);
    expect(calls.where((m) => m.method == 'setResumeDevices'), isEmpty);
  });

  test(
    'two taps on «Riprendi» resume twice (equal targets are not dropped)',
    () async {
      await start();
      await tap();
      expect(backend.playing, isTrue);
      await handler.pause();
      backend.playing = false;
      await wait(3100); // past the cooldown
      await tap();
      expect(backend.playing, isTrue);
    },
  );

  test('another target does not resume', () async {
    await start();
    targets.add('releases');
    await messenger.handlePlatformMessage(
      'codecore/notify',
      notify.codec.encodeMethodCall(const MethodCall('launchTarget')),
      (_) {},
    );
    await wait();
    expect(backend.playing, isFalse);
  });

  test('play() throwing leaves nothing asking for playback', () async {
    await start(chosen: ['AA']);
    final before = backend.plays;
    backend.throwOnPlay = true;
    await connect('AA');
    expect(backend.plays, before + 1);
    expect(handler.wantsPlay, isFalse);
  });
}
