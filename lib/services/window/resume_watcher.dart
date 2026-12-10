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
/// on wake, if it was playing when the system slept, the current track is opened again at its position and plays.
/// Paused stays paused (the next play loads it as usual). An online item first waits for the network
/// (logind announces the wake before it is back); after the bounded wait it is left for the user to play.
/// The audio device cannot be followed separately: just_audio_media_kit keeps its media_kit `Player` private.
class ResumeWatcher {
  ResumeWatcher({
    required this.events,
    required this.isPlaying,
    required this.reopen,
    this.canReopen = _yes,
    this.needsNetwork = _no,
    this.hasNetwork = _yesAsync,
    this.delay = _wait,
  });

  final PowerEvents events;
  final bool Function() isPlaying;
  final Future<void> Function({required bool play}) reopen;

  /// false: nothing to reopen (ended, idle, empty queue) or not ours to drive (a Jam guest).
  final bool Function() canReopen;
  final bool Function() needsNetwork;
  final Future<bool> Function() hasNetwork;
  final Future<void> Function(Duration) delay;
  bool? _wasPlaying;
  StreamSubscription<bool>? _sub;

  static bool _yes() => true;
  static bool _no() => false;
  static Future<bool> _yesAsync() async => true;
  static Future<void> _wait(Duration d) => Future<void>.delayed(d);

  void start() {
    _sub = events.sleeping.listen(
      (sleeping) {
        if (sleeping) {
          _wasPlaying = isPlaying();
          return;
        }
        final was = _wasPlaying;
        _wasPlaying = null;
        if (was == true) unawaited(_reopen().catchError((Object e, StackTrace st) => AppLog.w('reopen after resume failed', e, st)));
      },
      // Flatpak without the login1 permission, or no system bus: one line, the feature is just off.
      onError: (Object e) => AppLog.i('power events unavailable: $e'),
    );
  }

  Future<void> _reopen() async {
    if (!canReopen()) return;
    if (needsNetwork()) {
      var wait = const Duration(seconds: 1);
      for (var i = 0; !await hasNetwork(); i++) {
        if (i == 6) return AppLog.i('no network after the wake: the track is left for the user to play');
        await delay(wait);
        wait *= 2;
      }
      if (!canReopen()) return; // the user or a Jam changed things meanwhile
    }
    await reopen(play: true);
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await events.dispose();
  }
}
