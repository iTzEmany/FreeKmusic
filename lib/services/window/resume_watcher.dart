import 'dart:async';

import 'package:dbus/dbus.dart';

import '../../core/app_log.dart';

/// System sleep and wake. The real one is [LogindPowerEvents]; tests use a fake.
abstract class PowerEvents {
  /// true just before the system sleeps, false when it is back.
  Stream<bool> get sleeping;

  Future<void> dispose();
}

/// logind's `PrepareForSleep` on the system bus (Linux only). Windows has no source here:
/// WASAPI usually survives sleep, and a power broadcast needs a native hook (not verified on hardware).
class LogindPowerEvents implements PowerEvents {
  LogindPowerEvents({DBusClient? client}) : _client = client ?? DBusClient.system();

  final DBusClient _client;

  @override
  Stream<bool> get sleeping => DBusSignalStream(
    _client,
    sender: 'org.freedesktop.login1',
    interface: 'org.freedesktop.login1.Manager',
    name: 'PrepareForSleep',
    path: DBusObjectPath('/org/freedesktop/login1'),
  ).map((s) => s.values.first.asBoolean());

  @override
  Future<void> dispose() => _client.close();
}

/// After a suspend the libmpv output may be dead while the app still shows «playing» (F-810):
/// on wake the current track is opened again at its position, playing if it was playing when the system slept.
/// The audio device cannot be followed separately: just_audio_media_kit keeps its media_kit `Player` private.
class ResumeWatcher {
  ResumeWatcher({required this.events, required this.isPlaying, required this.reopen});

  final PowerEvents events;
  final bool Function() isPlaying;
  final Future<void> Function({required bool play}) reopen;
  bool? _wasPlaying;
  StreamSubscription<bool>? _sub;

  void start() {
    _sub = events.sleeping.listen(
      (sleeping) {
        if (sleeping) {
          _wasPlaying = isPlaying();
          return;
        }
        final play = _wasPlaying;
        _wasPlaying = null;
        if (play != null) unawaited(_reopen(play));
      },
      onError: (Object e, StackTrace st) => AppLog.w('power events unavailable', e, st),
    );
  }

  Future<void> _reopen(bool play) async {
    try {
      await reopen(play: play);
    } on Object catch (e, st) {
      AppLog.w('reopen after resume failed', e, st);
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await events.dispose();
  }
}
