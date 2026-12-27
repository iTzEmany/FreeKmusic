import 'dart:async';
import 'dart:io';

import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/services/audio/just_audio_backend.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

import '../../support/temp_dir.dart';

/// A native player that reports errors the way the Android one does: an idle event carrying a code.
class _Platform extends JustAudioPlatform {
  _Player? player;
  int? failNextLoad;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async => player = _Player(request.id, this);
  @override
  Future<DisposePlayerResponse> disposePlayer(DisposePlayerRequest request) async => DisposePlayerResponse();
  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(DisposeAllPlayersRequest request) async =>
      DisposeAllPlayersResponse();
}

class _Player extends AudioPlayerPlatform {
  _Player(super.id, this.platform);

  final _Platform platform;
  final _events = StreamController<PlaybackEventMessage>.broadcast();
  final _data = StreamController<PlayerDataMessage>.broadcast();
  final inserted = <AudioSourceMessage>[];

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;
  @override
  Stream<PlayerDataMessage> get playerDataMessageStream => _data.stream;

  void emit(ProcessingStateMessage state, {int? code, int index = 0, Duration at = Duration.zero}) => _events.add(PlaybackEventMessage(
        processingState: state,
        updateTime: DateTime(2026),
        updatePosition: at,
        bufferedPosition: Duration.zero,
        duration: const Duration(seconds: 100),
        icyMetadata: null,
        currentIndex: index,
        androidAudioSessionId: null,
        errorCode: code,
        errorMessage: code == null ? null : 'Source error',
      ));

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    final code = platform.failNextLoad;
    platform.failNextLoad = null;
    if (code != null) {
      emit(ProcessingStateMessage.idle, code: code);
      throw PlatformException(code: '$code', message: 'Source error');
    }
    emit(ProcessingStateMessage.ready);
    return LoadResponse(duration: const Duration(seconds: 100));
  }

  @override
  Future<ConcatenatingInsertAllResponse> concatenatingInsertAll(ConcatenatingInsertAllRequest request) async {
    inserted.addAll(request.children);
    return ConcatenatingInsertAllResponse();
  }

  @override
  Future<ConcatenatingRemoveRangeResponse> concatenatingRemoveRange(ConcatenatingRemoveRangeRequest request) async =>
      ConcatenatingRemoveRangeResponse();
  @override
  Future<PlayResponse> play(PlayRequest request) async => PlayResponse();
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

  late _Platform platform;
  late JustAudioBackend backend;
  late List<BackendState> states;
  final uri = Uri.parse('http://h/live');

  setUp(() {
    JustAudioPlatform.instance = platform = _Platform();
    backend = JustAudioBackend();
    states = [];
    backend.state.listen(states.add);
  });
  tearDown(() => backend.dispose());

  Future<void> playing() async {
    await backend.loadUri(uri);
    await backend.play();
    await pumpEventQueue();
    states.clear();
  }

  test('the position an error carries is not a place: native leaves it at the last pause or seek', () async {
    await backend.loadUri(uri);
    final places = <Duration>[];
    final sub = backend.position.listen(places.add);
    addTearDown(sub.cancel);
    platform.player!.emit(ProcessingStateMessage.ready, at: const Duration(minutes: 18));
    await pumpEventQueue();
    platform.player!.emit(ProcessingStateMessage.idle, code: 0, at: const Duration(minutes: 14));
    await pumpEventQueue();
    expect(places.last, const Duration(minutes: 18));
  });

  test('an error while playing is told as error, once, with no idle beside it', () async {
    await playing();
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    expect(states, [BackendState.error]);
  });

  test('the same error again after a new load is told again', () async {
    await playing();
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    await playing();
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    expect(states, [BackendState.error]);
  });

  test('a load that fails is told by the load, not as a playback error', () async {
    platform.failNextLoad = 0;
    await expectLater(backend.loadUri(uri), throwsA(isA<BackendException>()));
    await pumpEventQueue();
    expect(states, isNot(contains(BackendState.error)));
    expect(states.last, BackendState.idle);
    states.clear();
    await backend.loadUri(uri); // the old error does not come back with the next load
    await pumpEventQueue();
    expect(states, isNot(contains(BackendState.error)));
  });

  test('a stop after an error says idle', () async {
    await playing();
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    states.clear();
    await backend.stop();
    await pumpEventQueue();
    expect(states, [BackendState.idle]);
  });

  test('after an error the prepared next file is not put back in the window', () async {
    final dir = tempDir();
    final a = (File('${dir.path}/a.mp3')..writeAsBytesSync([0])).path;
    final b = (File('${dir.path}/b.mp3')..writeAsBytesSync([0])).path;
    await backend.load(a);
    await backend.setNext(b);
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    await backend.load(a);
    final before = platform.player!.inserted.length;
    await backend.setNext(b);
    expect(platform.player!.inserted.length, before);
  });

  test('a later track can follow gaplessly the file that was next when the player failed', () async {
    final dir = tempDir();
    final a = (File('${dir.path}/a.mp3')..writeAsBytesSync([0])).path;
    final b = (File('${dir.path}/b.mp3')..writeAsBytesSync([0])).path;
    final c = (File('${dir.path}/c.mp3')..writeAsBytesSync([0])).path;
    await backend.load(a);
    await backend.setNext(b);
    platform.player!.emit(ProcessingStateMessage.idle, code: 0);
    await pumpEventQueue();
    await backend.load(c); // moved on
    final before = platform.player!.inserted.length;
    await backend.setNext(b);
    expect(platform.player!.inserted.length, before + 1);
  });
}
