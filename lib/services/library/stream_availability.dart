import 'dart:async';

import '../../core/app_log.dart';
import '../online/ytdlp/vanished_tracks.dart' show isVideoGone;
import '../../core/online/yt_types.dart' show YtErrorKind, YtException;
/// Checks saved streamed tracks one by one and collects the ones YouTube no longer has (R-348).
/// Only a certain «video unavailable / removed» answer counts ([isVideoGone]); a network error or
/// anything else leaves the track «not checked». A 429 stops the whole run. Result in memory only.
class StreamAvailability {
  /// [resolve] asks YouTube for the track's stream and throws [YtException] when it cannot.
  StreamAvailability({
    required this.resolve,
    this.gap = const Duration(seconds: 1),
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? Future.delayed;

  final Future<void> Function(int id) resolve;
  final Duration gap;
  final Future<void> Function(Duration) _sleep;

  bool _stop = false;

  /// Ends the run after the current check; honoured also before [check] starts. One run per instance.
  void cancel() => _stop = true;

  /// Checks [ids] in series with [gap] between two. [onProgress] gets (done, total). Returns the ids found gone;
  /// [stoppedByLimit] tells if a 429 cut it short.
  Future<AvailabilityResult> check(
    List<int> ids, {
    void Function(int done, int total)? onProgress,
  }) async {
    final gone = <int>[];
    var done = 0, checked = 0, limited = false;
    for (final id in ids) {
      if (_stop) break;
      if (checked++ > 0) {
        await _sleep(gap);
        if (_stop) break; // cancelled during the gap: no further request
      }
      try {
        await resolve(id);
      } on Object catch (e, st) {
        if (e is YtException && e.kind == YtErrorKind.rateLimited) {
          limited = true;
          break;
        }
        if (isVideoGone(e)) {
          gone.add(id);
        } else {
          AppLog.w('availability $id: not decided', e, st);
        }
      }
      onProgress?.call(++done, ids.length);
    }
    return AvailabilityResult(gone, limited);
  }
}

class AvailabilityResult {
  const AvailabilityResult(this.unavailable, this.stoppedByLimit);
  final List<int> unavailable;
  final bool stoppedByLimit;
}
