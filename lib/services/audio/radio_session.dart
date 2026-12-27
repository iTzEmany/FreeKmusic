import 'dart:async';

import '../../core/audio/queue_id.dart';
import '../../core/app_log.dart';
import '../../core/radio/radio_station.dart';
import '../radio/icy_title.dart';
import 'audio_backend.dart';
import 'online_entries.dart';
import 'play_queue.dart';

/// Live radio: the station list as a queue, the «on air» text, the new
/// attempts after a drop and when the stream was left paused. Knows nothing of
/// the handler: it gets what it needs through the constructor.
class RadioSession {
  RadioSession({
    required this.backend,
    required this.queue,
    required this.online,
    required this.nowPlaying,
    required this.queueRadio,
    required this.loadToken,
    required this.startList,
    required this.publishLoading,
    required this.republish,
    required this.goIdle,
    required this.onFailure,
    required this.onAirChanged,
    required this.now,
    this.onRadioStart,
    this.onAired,
  });

  /// Waits before the 1st, 2nd and 3rd new attempt when a radio stream drops.
  static const retryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
  ];

  /// A radio paused for longer has lost its stream: resuming connects again.
  static const resumeAfter = Duration(seconds: 30);
  static const _steadyAfter = Duration(seconds: 10);

  final AudioBackend backend;
  final PlayQueue queue;
  final OnlineEntries? Function() online;

  /// The station playing now (null: the current entry is not a radio).
  final RadioEntry? Function() nowPlaying;

  /// The station the queue points at, even while nothing is loaded.
  final RadioEntry? Function() queueRadio;
  final int Function() loadToken;

  /// Makes [ids] the playing list from [index] and loads it.
  final Future<void> Function(List<QueueId> ids, int index) startList;
  final void Function() publishLoading;

  /// A connection ended: the screens read [busy] again (a player already playing says nothing new).
  final void Function() republish;
  final void Function() goIdle;
  final void Function(RadioStation station) onFailure;

  /// The on-air text changed: the media item shows it.
  final void Function() onAirChanged;
  final DateTime Function() now;
  final void Function(RadioStation station)? onRadioStart;

  /// Told each new non-empty «on air» text with its station.
  final void Function(RadioStation station, String text)? onAired;

  String? _onAir;
  final _onAirController = StreamController<String?>.broadcast();
  int _retries = 0;

  /// A load or a reconnection is in flight: a drop is not new.
  bool busy = false;
  bool _stale = false;

  /// The user paused while the stream was down or opening: no attempt until play.
  bool _held = false;
  Timer? _retryTimer;
  Timer? _steadyTimer;

  /// When the next attempt is due while the stream is down; null otherwise.
  DateTime? retryAt;
  DateTime? _pausedAt;
  ({bool shuffle, PlayRepeat repeat})? _beforeRadio;

  /// What the station says is on air, or null.
  String? get onAir => _onAir;
  Stream<String?> get onAirStream => _onAirController.stream;

  /// Plays [stations] from [index]: the queue is that list, so next and
  /// previous move between stations. Shuffle and repeat are set aside until
  /// something else is played.
  Future<void> playStations(List<RadioStation> stations, int index) async {
    final registry = online();
    if (registry == null || stations.isEmpty) return;
    final ids = [for (final s in stations) registry.registerRadio(s)];
    _beforeRadio ??= (shuffle: queue.shuffle, repeat: queue.repeat);
    queue.shuffle = false;
    queue.repeat = PlayRepeat.off;
    await startList(ids, index);
  }

  void leaveMode() {
    final before = _beforeRadio;
    if (before == null) return;
    _beforeRadio = null;
    queue.shuffle = before.shuffle;
    queue.repeat = before.repeat;
  }

  Uri streamUri(RadioStation s) {
    final uri = Uri.tryParse(s.streamUrl);
    if (uri == null || !uri.hasScheme) {
      throw const BackendException('bad stream address');
    }
    return uri;
  }

  void notifyStart(RadioStation station) {
    try {
      onRadioStart?.call(station);
    } on Object catch (e, st) {
      AppLog.w('radio start hook failed', e, st);
    }
  }

  void cancelTimers() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _steadyTimer?.cancel();
    _steadyTimer = null;
    busy = false;
    retryAt = null;
    _held = false;
  }

  /// A load or a new attempt is pending.
  bool get attempting => busy || (_retryTimer?.isActive ?? false);

  /// The user paused: cancels what is pending, play connects again. False: nothing was.
  bool hold() {
    if (!attempting) return false;
    cancelTimers();
    _held = true;
    _stale = true;
    return true;
  }

  /// The handler goes idle: nothing of the session is left.
  void reset() {
    cancelTimers();
    _retries = 0;
    _stale = false;
    _pausedAt = null;
  }

  /// A Jam starts: the timers and attempts stop, the on-air text goes away unannounced.
  void resetForJam() {
    cancelTimers();
    _retries = 0;
    _onAir = null;
  }

  /// A new radio entry became the current one or the load ended: the on-air text goes.
  void clearOnAir() {
    if (_onAir == null) return;
    _onAir = null;
    _onAirController.add(null);
  }

  /// The load of [radio] failed: fresh set of attempts.
  void loadFailed(RadioEntry radio, int token) {
    busy = false;
    _retries = 0;
    scheduleRetry(radio, token);
  }

  /// The backend state changed while a radio is current. True: the stream
  /// dropped, nothing else should be done with this change.
  bool onBackendState(
    RadioEntry radio,
    BackendState s, {
    required bool wasPlaying,
    required bool wasLive,
  }) {
    if (wasPlaying && s == BackendState.paused) _pausedAt = now();
    _steadyTimer?.cancel();
    if (s == BackendState.playing) {
      // A stream that holds for a while has earned a fresh set of attempts.
      _steadyTimer = Timer(_steadyAfter, () => _retries = 0);
    }
    if (s == BackendState.completed || s == BackendState.error) {
      _onDrop(radio, wasLive);
      return true;
    }
    return false;
  }

  /// The stream dropped or could not be opened: tries again after 2, 5 and
  /// 15 seconds, then gives up. It never jumps to another station.
  void scheduleRetry(RadioEntry radio, int token) {
    if (_held) {
      _stale = true;
      return;
    }
    if (_retries >= retryDelays.length) {
      _retries = 0;
      retryAt = null;
      try {
        onFailure(radio.station);
      } on Object catch (e, st) {
        AppLog.w('radio: failure hook failed', e, st);
      }
      goIdle(); // also when the failure could not be told
      return;
    }
    final delay = retryDelays[_retries++];
    AppLog.w(
      'radio "${radio.station.name}" down, new attempt in ${delay.inSeconds}s',
    );
    retryAt = now().add(delay);
    publishLoading();
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (token != loadToken()) return;
      reconnect(radio, token).ignore(); // it handles its own failures
    });
  }

  /// Opens the stream again. Whatever goes wrong is logged (F-1112), also for a
  /// load that is no longer current: nothing escapes to the timer or to play().
  Future<void> reconnect(RadioEntry radio, int token) async {
    busy = true;
    retryAt = null;
    _held = false;
    try {
      publishLoading();
      await backend.loadUri(streamUri(radio.station));
      if (token != loadToken() || _held) return;
      busy = false;
      _stale = false;
      _pausedAt = null;
      await backend.play();
      republish();
    } on Object catch (e, st) {
      AppLog.w('radio reconnection failed', e, st);
      if (token != loadToken()) return;
      busy = false;
      try {
        scheduleRetry(radio, token);
      } on Object catch (e2, st2) {
        AppLog.w('radio: could not schedule a new attempt', e2, st2);
        goIdle(); // no timer is pending: without this the player would stay «loading» for good
      }
    }
  }

  /// Play after a pause that lost the stream: connects again with new attempts.
  Future<void> resume(RadioEntry radio, int token) {
    _retries = 0;
    cancelTimers();
    return reconnect(radio, token);
  }

  /// A drop seen while playing; while paused it is only remembered, and the
  /// next play connects again.
  void _onDrop(RadioEntry radio, bool wasLive) {
    if (busy || (_retryTimer?.isActive ?? false)) return;
    // A late event of the station we are leaving must not retry it.
    if (!identical(radio, queueRadio())) return;
    if (!wasLive) {
      _stale = true;
      return;
    }
    _retries = 0;
    scheduleRetry(radio, loadToken());
  }

  void onStreamTitle(String? raw) {
    final radio = nowPlaying();
    if (radio == null) return;
    final text = cleanIcyTitle(raw, radio.station.name);
    _setOnAir(text);
    if (text != null) onAired?.call(radio.station, text); // repeats are collapsed by the listener
  }

  void _setOnAir(String? value) {
    if (value == _onAir) return;
    _onAir = value;
    _onAirController.add(value);
    onAirChanged();
  }

  bool wentStale() {
    if (_stale) return true;
    final since = _pausedAt;
    return since != null && now().difference(since) > resumeAfter;
  }

  Future<void> close() => _onAirController.close();
}
