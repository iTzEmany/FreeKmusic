import 'dart:async';
import 'dart:io';
import '../../support/temp_dir.dart';

import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/just_audio_backend.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

/// A native player that takes a moment to start (the first one of a session does) and then loads at once.
class _Platform extends JustAudioPlatform {
  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return _Player(request.id);
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(DisposePlayerRequest request) async => DisposePlayerResponse();

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(DisposeAllPlayersRequest request) async =>
      DisposeAllPlayersResponse();
}

var _platformLoads = 0;
final _requests = <AudioSourceMessage>[];
final _inserted = <AudioSourceMessage>[];


class _Player extends AudioPlayerPlatform {
  _Player(super.id);

  final _events = StreamController<PlaybackEventMessage>.broadcast();
  final _data = StreamController<PlayerDataMessage>.broadcast();

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;
  @override
  Stream<PlayerDataMessage> get playerDataMessageStream => _data.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    _platformLoads++;
    _requests.add(request.audioSourceMessage);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    _events.add(PlaybackEventMessage(
      processingState: ProcessingStateMessage.ready,
      updateTime: DateTime.now(),
      updatePosition: Duration.zero,
      bufferedPosition: Duration.zero,
      duration: const Duration(seconds: 100),
      icyMetadata: null,
      currentIndex: 0,
      androidAudioSessionId: null,
    ));
    return LoadResponse(duration: const Duration(seconds: 100));
  }

  @override
  Future<ConcatenatingInsertAllResponse> concatenatingInsertAll(ConcatenatingInsertAllRequest request) async {
    _inserted.addAll(request.children);
    return ConcatenatingInsertAllResponse();
  }

  @override
  Future<ConcatenatingRemoveRangeResponse> concatenatingRemoveRange(ConcatenatingRemoveRangeRequest request) async =>
      ConcatenatingRemoveRangeResponse();

  @override
  Future<PauseResponse> pause(PauseRequest request) async => PauseResponse();
  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async => SetVolumeResponse();
  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async => SetSpeedResponse();
  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async => SetPitchResponse();
  @override
  Future<SetSkipSilenceResponse> setSkipSilence(SetSkipSilenceRequest request) async => SetSkipSilenceResponse();
  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async => SetLoopModeResponse();
  @override
  Future<SetShuffleModeResponse> setShuffleMode(SetShuffleModeRequest request) async => SetShuffleModeResponse();
  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async => DisposeResponse();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the newest of two quick first loads is not left «interrupted»', () async {
    JustAudioPlatform.instance = _Platform();
    final dir = tempDir();
    final files = [for (var i = 0; i < 3; i++) (File('${dir.path}/$i.mp3')..writeAsBytesSync([0])).path];
    final backend = JustAudioBackend();
    final first = expectLater(
      backend.load(files[0]),
      throwsA(isA<BackendException>().having((e) => e.interrupted, 'interrupted', true)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await backend.load(files[1]); // the newest: must load
    await first;
    await backend.load(files[2]); // and the player keeps working
    await backend.dispose();
  });

  test('a stop during a load: the load is not started again', () async {
    JustAudioPlatform.instance = _Platform();
    final dir = tempDir();
    final file = (File('${dir.path}/0.mp3')..writeAsBytesSync([0])).path;
    final backend = JustAudioBackend();
    _platformLoads = 0;
    final load = expectLater(
      backend.load(file),
      throwsA(isA<BackendException>().having((e) => e.interrupted, 'interrupted', true)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await backend.stop();
    await load;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(_platformLoads, 0, reason: "the stopped load must not come back");
    await backend.dispose();
  });

  group('clip', () {
    // The sources of the last load, one per playlist entry.
    List<AudioSourceMessage> sources() {
      final m = _requests.last;
      return m is ConcatenatingAudioSourceMessage ? m.children : [m];
    }

    Future<(JustAudioBackend, String, String)> setUpBackend() async {
      JustAudioPlatform.instance = _Platform();
      _requests.clear();
      _inserted.clear();
      final dir = tempDir();
      final a = (File('${dir.path}/a.mp3')..writeAsBytesSync([0])).path;
      final b = (File('${dir.path}/b.mp3')..writeAsBytesSync([0])).path;
      return (JustAudioBackend(), a, b);
    }

    test('a whole track loads a plain source, as before', () async {
      final (backend, a, _) = await setUpBackend();
      await backend.load(a);
      expect(sources().single, isA<ProgressiveAudioSourceMessage>());
      await backend.dispose();
    });

    test('a clip loads a ClippingAudioSource with its bounds', () async {
      final (backend, a, _) = await setUpBackend();
      await backend.load(a, clip: const Clip(startMs: 35000, endMs: 230000));
      final c = sources().single as ClippingAudioSourceMessage;
      expect(c.start, const Duration(seconds: 35));
      expect(c.end, const Duration(seconds: 230));
      expect(c.child, isA<ProgressiveAudioSourceMessage>());
      await backend.dispose();
    });

    test('a clip without an end is open-ended', () async {
      final (backend, a, _) = await setUpBackend();
      await backend.load(a, clip: const Clip(startMs: 1000));
      expect((sources().single as ClippingAudioSourceMessage).end, isNull);
      await backend.dispose();
    });

    test('a stream loads clipped only with a clip', () async {
      final (backend, _, _) = await setUpBackend();
      await backend.loadUri(Uri.parse('http://h/x.mp3'));
      expect(sources().single, isA<ProgressiveAudioSourceMessage>());
      await backend.loadUri(Uri.parse('http://h/x.mp3'), clip: const Clip(startMs: 5, endMs: 9));
      expect(sources().single, isA<ClippingAudioSourceMessage>());
      await backend.dispose();
    });

    test('the same next file with another clip replaces the one in the window', () async {
      final (backend, a, b) = await setUpBackend();
      await backend.load(a);
      await backend.setNext(b);
      _inserted.clear();
      await backend.setNext(b); // nothing changed: nothing happens
      expect(_inserted, isEmpty);
      await backend.setNext(b, clip: const Clip(startMs: 1000, endMs: 9000));
      expect(_inserted.single, isA<ClippingAudioSourceMessage>());
      await backend.dispose();
    });

    test('the next track joins the window plain, or clipped', () async {
      final (backend, a, b) = await setUpBackend();
      await backend.load(a);
      await backend.setNext(b);
      expect(_inserted.single, isA<ProgressiveAudioSourceMessage>());
      await backend.setNext(null);
      _inserted.clear();
      await backend.setNext(b, clip: const Clip(startMs: 35000, endMs: 230000));
      final c = _inserted.single as ClippingAudioSourceMessage;
      expect(c.start, const Duration(seconds: 35));
      expect(c.end, const Duration(seconds: 230));
      await backend.dispose();
    });
  });
}
