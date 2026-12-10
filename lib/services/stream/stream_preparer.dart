import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/part_file.dart';
import '../online/search/query_cleaner.dart';
import '../online/ytdlp/youtube_service.dart';
import '../../core/online/yt_types.dart';
import 'stream_cache.dart';
import 'stream_job.dart';

export 'stream_job.dart' show StreamPhase, StreamItem, StreamStart;
import '../../data/repositories/stream_key.dart';
import '../../data/repositories/stream_row_repository.dart';

const _offline = 'no network';

/// What [StreamPreparer._afterFailure] decided: retry, retry without counting, give up, or forget the job.
enum _Next { retry, again, stop, forget }

/// Downloads the queue's online tracks into the [StreamCache] ahead of the
/// player (at most [maxParallel] at once, queue order, one per key).
/// The handler calls [setQueue] before [ready] (45.4).
class StreamPreparer {
  StreamPreparer({
    required this.cache,
    required this.streamRows,
    required this.youtube,
    required this.isMetered,
    this.offlineFile,
    this.hasNetwork = _dnsReachable,
    this.maxParallel = 2,
    this.ahead = 3,
    this.prefetchOnMetered = _yes,
    this.quality = _high,
    this.isOnline = _yesAsync,
    this.cooldown = const Duration(minutes: 5),
    this.attemptTimeout = const Duration(minutes: 5),
    this.startTimeout = const Duration(seconds: 90),
    this.stallTimeout = const Duration(seconds: 30),
    this.ageSearchTimeout = const Duration(seconds: 20),
    this.clock = DateTime.now,
  }) {
    // A key promoted out of the cache (StreamCache.forget) is no longer ready.
    cache.onForgotten = (key) {
      if (_disposed || phases.value[key] != StreamPhase.ready) return;
      phases.value = {...phases.value}..remove(key);
    };
    // An evicted file is no longer ready: the queue walk may fetch it again.
    cache.onEvicted = (f) {
      if (_disposed) return;
      final stem = p.basenameWithoutExtension(f.path);
      final gone = [
        for (final e in phases.value.entries)
          if (e.value == StreamPhase.ready && streamFileName(e.key) == stem) e.key
      ];
      if (gone.isNotEmpty) phases.value = {...phases.value}..removeWhere((k, _) => gone.contains(k));
    };
  }

  final StreamCache cache;
  final StreamRowRepository streamRows;
  final YoutubeService youtube;
  final Future<bool> Function() isMetered;

  /// The Offline area's file of a key (175.4): played before the cache's, never evicted or pinned.
  final Future<File?> Function(String key)? offlineFile;

  /// False when there is no connectivity: the load then fails at once instead of waiting on yt-dlp's DNS retries.
  final Future<bool> Function() hasNetwork;
  final int maxParallel;

  /// Tracks prepared after the current one (D-609); 0 on a metered network when [prefetchOnMetered] says no.
  final int ahead;
  final bool Function() prefetchOnMetered;

  /// Stream quality (D-580), read at each attempt.
  final AudioQuality Function() quality;
  static AudioQuality _high() => AudioQuality.high;
  static bool _yes() => true;
  static Future<bool> _yesAsync() async => true;

  /// The network probe's state (no network I/O): what the player checks before skipping a track not in the cache.
  final Future<bool> Function() isOnline;

  /// Whether [i], the [index]th of the list, is within the current track and the [ahead] after it.
  bool _inWindow(StreamItem i, int index) => (i.pos ?? index) <= ahead;

  /// Pause of the prefetch after a 403/429 (like Shuffle+'s source cooldown).
  final Duration cooldown;

  /// Longest a single download attempt may take.
  final Duration attemptTimeout;

  /// Longest wait for the first progress event (yt-dlp extraction comes first).
  final Duration startTimeout;

  /// An attempt that reports no progress for this long is aborted (hung network).
  final Duration stallTimeout;

  /// Longest wait for the search of an age-restricted video's substitute.
  final Duration ageSearchTimeout;

  /// Time source of the `stream timing` log line (injectable for tests).
  final DateTime Function() clock;

  /// Phase per key, updated only when it changes (never the byte count).
  final phases = ValueNotifier<Map<String, StreamPhase>>({});

  var _queue = <StreamItem>[];
  final _jobs = <String, StreamJob>{};
  final _pinned = <String>{};
  var _tmpSeq = 0;
  var _active = 0;
  final _yielding = <StreamJob>{};
  var _pumping = false, _again = false, _disposed = false;
  Timer? _resume;
  DateTime? _pausedUntil;

  /// Keys of the entries given to the last [setQueue].
  Set<String> get queuedKeys => {for (final i in _queue) i.key};

  /// The upcoming online entries, current first. Pins current + next 2.
  void setQueue(List<StreamItem> items) {
    if (_disposed) return;
    if (items.isEmpty && _queue.isEmpty) return;
    _queue = List.of(items);
    final want = {
      for (var n = 0; n < items.length; n++)
        if (_inWindow(items[n], n)) items[n].key
    };
    for (final k in _pinned.difference(want)) {
      cache.unpin(k);
    }
    for (final k in want.difference(_pinned)) {
      cache.pin(k);
    }
    _pinned
      ..clear()
      ..addAll(want);
    // Forget what nobody waits for any more.
    final inQueue = {for (final i in items) i.key};
    _jobs.removeWhere((k, j) {
      if (inQueue.contains(k) || j.requested) return false;
      j.dropped = true;
      j.cancel?.cancel('left the queue');
      return true;
    });
    final keep = {...inQueue, ..._jobs.keys};
    if (phases.value.keys.any((k) => !keep.contains(k))) {
      phases.value = {
        for (final e in phases.value.entries)
          if (keep.contains(e.key)) e.key: e.value,
      };
    }
    _pump();
  }

  /// The cached file of [key], downloading it first (ahead of the queue) when
  /// needed. Errors after the second failed attempt. The key is pinned until
  /// the file is handed back; from then on the queue window pins it.
  Future<File> ready(String key, YtResult r) async {
    if (_disposed) throw StateError('disposed');
    cache.pin(key);
    try {
      return await _cached(key, r) ?? await _job(key, r).done.future;
    } finally {
      cache.unpin(key);
    }
  }

  /// Like [ready], but returns as soon as the stream address is known (R-71):
  /// the first of a live address of the job and the cached file.
  ///
  /// With [keep] false the job goes back to being a prefetch once the address is
  /// known (it yields to picks and leaves with the queue window), unless someone
  /// else asked for it meanwhile. For callers that only warm an address up.
  Future<StreamStart> start(String key, YtResult r, {bool keep = true}) async {
    if (_disposed) throw StateError('disposed');
    cache.pin(key);
    try {
      final file = await _cached(key, r);
      if (file != null) return StreamStart.file(file);
      // The address the prefetch got has expired meanwhile: ask for a new one (R-79),
      // unless the download is through and only the file is left to wait for.
      final old = _jobs[key];
      if (old != null && old.streamUrl != null && old.downloaded == null && !_live(old)) return await restart(key, r, keep: keep);
      final job = _job(key, r, keep: keep);
      try {
        return await _firstOf(job);
      } finally {
        if (!keep) _release(job);
      }
    } finally {
      cache.unpin(key);
    }
  }

  /// A new start for a key whose address expired (R-76): the file when it is
  /// there, else the running attempt is cancelled and run again for a fresh address.
  Future<StreamStart> restart(String key, YtResult r, {bool keep = true}) async {
    if (_disposed) throw StateError('disposed');
    cache.pin(key);
    try {
      final file = await _cached(key, r);
      if (file != null) return StreamStart.file(file);
      final running = _jobs[key]; // read after the await: it may have finished meanwhile
      if (running != null && running.phase == StreamPhase.downloading) {
        running.restarting = true;
        running.cancel?.cancel('stream address expired');
      }
      final job = _job(key, r, keep: keep)..streamUrl = null;
      try {
        return await _firstOf(job);
      } finally {
        if (!keep) _release(job);
      }
    } finally {
      cache.unpin(key);
    }
  }

  /// The cached file of [key] (with its shadow row), or null: no download starts.
  Future<File?> cachedFile(String key, YtResult r) => _cached(key, r);

  /// Whether [key] has a file (Offline store or cache), with no side effect: no touch, no row, no phase.
  Future<bool> hasFile(String key) async => await _offlineOf(key) != null || await cache.fileFor(key) != null;

  /// The Offline file of [key]; a failing lookup logs and counts as none (the cache is still tried).
  Future<File?> _offlineOf(String key) async {
    try {
      return await offlineFile?.call(key);
    } on Object catch (e, st) {
      AppLog.w('stream preparer: offline lookup failed', e, st);
      return null;
    }
  }

  /// The cached file of [key] (touched, with its shadow row), or null.
  Future<File?> _cached(String key, YtResult r) async {
    final file = await _offlineOf(key) ?? await cache.fileFor(key);
    if (file == null) return null;
    await cache.touch(key);
    // A file cached by an earlier session may have lost its row: plays need it.
    if (await streamRows.streamRow(key) == null) await streamRows.upsertStreamRow(key, r, file);
    _setPhase(key, StreamPhase.ready);
    return file;
  }

  /// The job of [key] (new if absent or failed), marked as requested.
  StreamJob _job(String key, YtResult r, {bool keep = true}) {
    if (_disposed) throw StateError('disposed');
    var job = _jobs[key];
    if (job == null || job.phase == StreamPhase.failed) {
      job = _jobs[key] = StreamJob(key, r);
    }
    job.requested = true;
    keep ? job.keepers++ : job.soft++;
    _pump();
    return job;
  }

  /// A `keep: false` caller got its answer: back to a prefetch if nobody else wants the job.
  void _release(StreamJob job) {
    if (--job.soft == 0 && job.keepers == 0) job.requested = false;
  }

  bool _live(StreamJob job) => job.isLive(clock());

  /// The first of a live address and the file; throws if the job fails first.
  Future<StreamStart> _firstOf(StreamJob job) async {
    final file = job.done.future.then<StreamStart?>(StreamStart.file);
    file.ignore(); // an early return must not leave its failure unhandled
    while (true) {
      if (_live(job)) return StreamStart.url(job.streamUrl!, job.headers);
      final first = await Future.any([file, job.urlWake.future.then<StreamStart?>((_) => null)]);
      if (first != null) return first;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _resume?.cancel();
    for (final j in _jobs.values) {
      j.cancel?.cancel('disposed');
      _fail(j, StateError('disposed'));
    }
    _pinned.forEach(cache.unpin);
    _pinned.clear();
    phases.dispose();
  }

  void _setPhase(String key, StreamPhase ph) {
    if (!_disposed && phases.value[key] != ph) phases.value = {...phases.value, key: ph};
  }

  void _fail(StreamJob j, Object error) {
    j.phase = StreamPhase.failed;
    _setPhase(j.key, StreamPhase.failed);
    if (!j.done.isCompleted) j.done.completeError(error);
  }

  void _pump() {
    if (_pumping) {
      _again = true;
      return;
    }
    _pumping = true;
    unawaited(() async {
      try {
        do {
          _again = false;
          await _fill();
        } while (_again && !_disposed);
      } on Object catch (e, st) {
        AppLog.w('stream preparer: scheduling failed', e, st);
        for (final j in _jobs.values.toList()) {
          if (j.requested && j.phase == StreamPhase.queued) _fail(j, e);
        }
      } finally {
        _pumping = false;
      }
    }());
  }

  Future<void> _fill() async {
    if (_disposed) return;
    // Requested jobs first, whatever the network or the pause.
    // Queue order: the current track first, keys outside the queue last.
    int rank(StreamJob j) {
      final i = _queue.indexWhere((q) => q.key == j.key);
      return i < 0 ? _queue.length : i;
    }
    final requested = _jobs.values.where((j) => j.requested && j.phase == StreamPhase.queued).toList()
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    // K-04: at most maxParallel downloads in all. A requested job never waits for
    // prefetches: when the cap is hit, running prefetches yield (are cancelled, and
    // picked up again later by the queue walk).
    var free = maxParallel - _active;
    var waiting = requested.length;
    for (final j in requested) {
      if (free <= 0) break;
      free--;
      waiting--;
      _start(j);
    }
    if (waiting > 0) {
      for (final p in _jobs.values.toList()) {
        if (_yielding.length >= waiting) break;
        if (p.requested || p.phase != StreamPhase.downloading) continue;
        p.dropped = true;
        _yielding.add(p);
        _jobs.remove(p.key);
        _setPhase(p.key, StreamPhase.queued);
        p.cancel?.cancel('yields to a requested download');
      }
      return;
    }
    await _prefetchWalk();
  }

  /// Walks the queue window and starts the prefetches that fit.
  Future<void> _prefetchWalk() async {
    if (_pausedUntil?.isAfter(DateTime.now()) ?? false) return;
    bool? room;
    var metered = false;
    try {
      metered = await isMetered();
    } on Object catch (e, st) {
      AppLog.w('stream preparer: network kind unavailable', e, st);
    }
    final none = metered && !prefetchOnMetered();
    for (var n = 0; n < _queue.length; n++) {
      final i = _queue[n];
      if (none || !_inWindow(i, n)) continue; // the queue starts at the current track
      if (_active >= maxParallel || _disposed) return;
      // shortcut: a key marked ready is trusted; if evicted, ready() re-downloads it.
      if (_jobs.containsKey(i.key) || phases.value[i.key] == StreamPhase.ready) continue;
      var cached = false;
      try {
        cached = await _offlineOf(i.key) != null || await cache.fileFor(i.key) != null;
      } on Object catch (e, st) {
        AppLog.w('stream preparer: cache lookup failed', e, st);
      }
      if (_jobs.containsKey(i.key) || _active >= maxParallel || _disposed) continue; // changed meanwhile
      if (cached) {
        _setPhase(i.key, StreamPhase.ready);
      } else if (room ??= await cache.measure() < await cache.effectiveLimit()) {
        // A prefetch never evicts and can overshoot the limit by up to maxParallel
        // files (trimmed by the next requested put/evict). Room is computed once per pass.
        if (_jobs.containsKey(i.key) || _active >= maxParallel || _disposed) continue;
        _start(_jobs[i.key] = StreamJob(i.key, i.result));
      }
    }
  }

  void _start(StreamJob j) {
    _active++;
    j.phase = StreamPhase.downloading;
    _setPhase(j.key, StreamPhase.downloading);
    unawaited(_run(j));
  }

  static Future<bool> _dnsReachable() async {
    try {
      return (await InternetAddress.lookup('www.youtube.com').timeout(const Duration(seconds: 3))).isNotEmpty;
    } on Object catch (e) {
      AppLog.d('stream preparer: no network: $e');
      return false;
    }
  }

  Future<void> _run(StreamJob j) async {
    File? part;
    Object? error;
    for (var attempt = 1; attempt <= 2 && part == null && !_disposed && !j.dropped; attempt++) {
      try {
        j.attempt = attempt;
        part = await _download(j);
      } on Object catch (e, st) {
        if (j.dropped) break; // cancelled on purpose
        if (j.restarting) {
          j.restarting = false; // restart(): run the same attempt again
          attempt--;
          continue;
        }
        AppLog.w('stream download of ${j.key} ($attempt)', e, st);
        final (next, err) = await _afterFailure(j, e);
        error = err;
        if (next == _Next.stop) break;
        if (next == _Next.again) attempt--; // not a failed attempt: same one, with the substitute
        if (next == _Next.forget) {
          _logTiming(j, 'failed');
          return _finish();
        }
      }
    }
    if (j.dropped) {
      _yielding.remove(j);
      // Left the queue mid-download: nobody waits for it, leave no trace.
      final leftover = part;
      if (leftover != null) {
        unawaited(leftover.delete().catchError((Object e, StackTrace st) {
          AppLog.w('stream preparer: cannot delete ${leftover.path}', e, st);
          return leftover; // File.delete's future type
        }));
      }
      _logTiming(j, 'dropped');
      return _finish();
    }
    if (_disposed) error = StateError('disposed');
    if (part != null && !_disposed) {
      try {
        final file = await cache.put(j.key, part, trim: j.requested);
        await streamRows.upsertStreamRow(j.key, j.result, file);
        j.cached = _ms(j);
        _logTiming(j, 'ok');
        if (identical(_jobs[j.key], j)) _jobs.remove(j.key);
        _setPhase(j.key, StreamPhase.ready);
        j.done.complete(file);
        return _finish();
      } on Object catch (e, st) {
        AppLog.w('stream cache/row of ${j.key}', e, st);
        error = e;
      }
    }
    _logTiming(j, 'failed');
    _fail(j, error ?? StateError('no download'));
    _finish();
  }

  /// What to do with the failed attempt [e] of [j], and the error to report if it ends there.
  Future<(_Next, Object)> _afterFailure(StreamJob j, Object e) async {
    if (e is YtException && e.kind == YtErrorKind.network && e.detail == _offline) return (_Next.stop, e); // a retry would wait again
    // The network is asked only after a failure: no DNS round trip before every download.
    if (isNetworkish(e) && !await hasNetwork()) {
      return (_Next.stop, const YtException(YtErrorKind.network, _offline));
    }
    if (isAgeRestricted(e)) {
      if (!j.ageTried) {
        j.ageTried = true;
        j.substitute = await _ageSubstitute(j.result);
        if (j.substitute != null) return (_Next.again, e);
      }
      return (_Next.stop, e); // a retry would be refused the same way
    }
    if (isRateLimited(e)) {
      _pausedUntil = DateTime.now().add(cooldown);
      _resume?.cancel();
      _resume = Timer(cooldown, _pump);
      if (!j.requested) {
        // Prefetch only: forget it, the queue walk picks it up after the pause.
        final mine = identical(_jobs[j.key], j); // the key may have been re-queued
        if (mine) _jobs.remove(j.key);
        if (mine && !_disposed) phases.value = {...phases.value}..remove(j.key);
        return (_Next.forget, e);
      }
    }
    return (_Next.retry, e);
  }

  /// First YouTube Music song other than [r] lasting within 10 s of it (any, if [r] has no length).
  Future<YtResult?> _ageSubstitute(YtResult r) async {
    try {
      final c = cleanSearchQuery(r.title, r.channel);
      final found = await youtube.searchSongs('${c.title} ${c.artist}'.trim()).timeout(ageSearchTimeout);
      for (final s in found) {
        final d = r.duration, sd = s.duration;
        if (s.id == r.id || (d != null && (sd == null || (sd - d).inSeconds.abs() > 10))) continue;
        AppLog.i('age fallback ${r.id} -> ${s.id}');
        return s;
      }
    } on Object catch (e, st) {
      AppLog.w('age fallback search for ${r.id} failed', e, st);
    }
    return null;
  }

  int _ms(StreamJob j) => clock().difference(j.t0!).inMilliseconds;

  void _logTiming(StreamJob j, String result) => AppLog.i(j.timingLine(result));

  void _finish() {
    _active--;
    if (!_disposed) _pump();
  }

  /// Runs the downloader on [tmp] under the watchdog (start timeout, then stall timeout) and returns the path it found.
  Future<String?> _consume(StreamJob j, Directory tmp, CancelToken cancel) async {
    String? found;
    var stalled = false, downloaded = false;
    Timer? dog;
    void arm(Duration wait) {
      dog?.cancel();
      dog = Timer(wait, () {
        stalled = true;
        cancel.cancel('attempt stalled'); // the downloader ends its stream on cancel
      });
    }
    arm(startTimeout);
    try {
      await for (final e in youtube.download(j.substitute ?? j.result, tmp,
          cancel: cancel, options: DownloadOptions(emitStreamUrl: true, quality: quality()))) {
        j.spawn ??= _ms(j);
        final u = e.streamUrl;
        if (u != null) j.onUrl(clock(), u, e.headers ?? const {});
        found = e.path ?? found;
        if (e.path != null) j.downloaded ??= _ms(j);
        // 100% reached: yt-dlp is silent while ffmpeg post-processes; only attemptTimeout applies.
        if (e.total > 0 && e.received >= e.total) downloaded = true;
        if (downloaded) {
          j.downloaded ??= _ms(j);
          dog?.cancel();
        } else if (e.received > 0 || e.path != null || u == null) {
          // An address-only event is not download progress: keep startTimeout until real progress.
          arm(stallTimeout);
        }
      }
    } on Object {
      if (stalled) throw TimeoutException('download stalled', stallTimeout);
      rethrow;
    } finally {
      dog?.cancel();
    }
    if (stalled) throw TimeoutException('download stalled', stallTimeout);
    j.post = _ms(j);
    return found;
  }

  /// Downloads into a temp folder inside the cache and returns the file as
  /// `<key>.<ext>.part`, the shape [StreamCache.put] takes.
  Future<File> _download(StreamJob j) async {
    final name = streamFileName(j.key);
    // A folder and a token per attempt: a hung attempt must not share them with the retry.
    final tmp = Directory(p.join(cache.dir.path, '.dl-$name-${_tmpSeq++}'));
    final cancel = j.cancel = CancelToken();
    j.t0 = clock();
    j.spawn = j.urlMs = j.downloaded = j.post = j.cached = null;
    j.streamUrl = null;
    try {
      // One attempt that hangs counts as a failed attempt.
      final path = await _consume(j, tmp, cancel).timeout(attemptTimeout, onTimeout: () {
        cancel.cancel('attempt timed out');
        throw TimeoutException('download attempt', attemptTimeout);
      });
      if (path == null) throw StateError('download ended without a file');
      return await File(path).rename(PartFile.at(p.join(cache.dir.path, '$name${p.extension(path)}')).file.path);
    } finally {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    }
  }
}
