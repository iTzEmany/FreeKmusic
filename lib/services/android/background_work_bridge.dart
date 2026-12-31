import 'dart:async';

import 'package:flutter/services.dart';

import '../../core/app_log.dart';
import '../../core/platform.dart' show isAndroid;

/// [notStarted]: the system refused the foreground service after [BackgroundWorkBridge.start] said yes.
enum BackgroundWorkEvent { pause, jobStarted, jobStopped, notStarted }

typedef BatteryStatus = ({int level, bool charging});

/// `codecore/background` and `codecore/battery` (Android): the foreground service
/// and the charge job of the library completion. Elsewhere every call does nothing.
///
/// One instance per app: it owns the channel's incoming calls.
class BackgroundWorkBridge {
  BackgroundWorkBridge({
    this._channel = const MethodChannel('codecore/background'),
    this._battery = const EventChannel('codecore/battery'),
  }) {
    if (isAndroid) _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  final EventChannel _battery;
  final _events = StreamController<BackgroundWorkEvent>.broadcast();

  /// A job that started before anyone listened is not here: ask [jobPending].
  Stream<BackgroundWorkEvent> get events => _events.stream;

  Stream<BatteryStatus> get battery => isAndroid
      ? _battery.receiveBroadcastStream().map((e) {
          final m = e as Map;
          return (level: m['level'] as int, charging: m['charging'] as bool);
        })
      : const Stream.empty();

  /// False: not started (the app has been in the background too long, or not Android).
  Future<bool> start(String text, {String? title, String? pauseLabel}) async =>
      await _call<bool>('start', {'text': text, 'title': title, 'pause': pauseLabel}) ?? false;

  /// Also keeps the phone awake (call it at least every 30 minutes), unless [awake] is false.
  Future<void> update(String text, int done, int total, {bool awake = true}) =>
      _call('update', {'text': text, 'done': done, 'total': total, 'awake': awake});

  Future<void> stop() => _call('stop');

  /// The charge job's own notification, for while no service shows one; removed natively when
  /// the job ends.
  Future<void> notice(String text, int done, int total, {required String title, required String pauseLabel}) =>
      _call('notice', {'text': text, 'done': done, 'total': total, 'title': title, 'pause': pauseLabel});

  Future<void> scheduleChargeJob() => _call('scheduleChargeJob');

  Future<void> cancelChargeJob() => _call('cancelChargeJob');

  Future<bool> jobPending() async => await _call<bool>('jobPending') ?? false;

  /// Ends the running job; [more] false makes the next one come much later.
  Future<void> jobDone({required bool more}) => _call('jobDone', {'more': more});

  Future<void> dispose() {
    if (isAndroid) _channel.setMethodCallHandler(null);
    return _events.close();
  }

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException catch (e) {
      AppLog.w('background work: no native side for $method', e);
    } on PlatformException catch (e) {
      AppLog.w('background work: $method failed', e);
    }
    return null;
  }

  Future<void> _onCall(MethodCall call) async {
    final event = BackgroundWorkEvent.values.asNameMap()[call.method];
    if (event == null) throw MissingPluginException(call.method);
    _events.add(event);
  }
}
