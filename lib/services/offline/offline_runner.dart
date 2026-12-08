import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/part_file.dart';
import '../../core/network_kind.dart';
import '../online/net/retry_policy.dart';
import '../../core/online/yt_types.dart';
import '../shuffle_plus/radio_gate.dart';
import '../../data/repositories/stream_key.dart';
import 'offline_plan.dart';
import 'offline_store.dart';

/// The next missing file to fetch and what to download for it.
typedef OfflineJob = ({OfflineCandidate candidate, YtResult result});

/// Fills the Offline area one file at a time (R117), only while [active] (app open or playing),
/// online, not on a metered network (unless forced) and while the user downloads nothing.
/// A 429 trips the shared [gate] (its pause is shared with the radio) and stops the run until it ends.
/// What to fetch next is asked of [next] before every file, so cap and margin are checked again each time (R116).
class OfflineRunner {
  OfflineRunner({
    required this.store,
    required this.root,
    required this.download,
    required this.next,
    required this.network,
    required this.userBusy,
    required this.active,
    required this.options,
    required this.gate,
    RetryPolicy? retry,
    this.attemptTimeout = const Duration(minutes: 10),
    this.onFetching,
  }) : _retry = retry ?? RetryPolicy();

  final OfflineStore store;
  final Future<Directory> Function() root;
  final Stream<DownloadProgress> Function(YtResult, Directory, CancelToken, DownloadOptions) download;

  /// Next missing file, skipping the keys in the set (failed in this run); null: nothing to do.
  final Future<OfflineJob?> Function(Set<String> skip) next;
  final Future<NetworkKind> Function() network;

  /// The user has downloads queued or running.
  final bool Function() userBusy;
  final bool Function() active;
  final DownloadOptions Function() options;
  final RadioGate gate;

  /// Told when a file starts and stops downloading (the Activity line).
  final void Function(bool fetching)? onFetching;
  final int _launch = DateTime.now().microsecondsSinceEpoch; // a leftover of an earlier launch never shares a name
  final RetryPolicy _retry;
  final Duration attemptTimeout;

  Future<void>? _loop;
  CancelToken? _cancel;
  Timer? _wake;
  var _force = false, _disposed = false, _halted = false, _again = false, _seq = 0;
  final _failed = <String>{};

  bool get running => _loop != null;

  /// Starts a run if none is going, or stops the running download when it is no longer allowed
  /// (network turned metered, user downloading...). [force]: «Scarica ora», metered allowed for this run.
  /// The returned future ends with the run.
  Future<void> poke({bool force = false}) async {
    if (_disposed) return;
    if (force) {
      _force = true;
      _failed.clear();
    }
    final running = _loop;
    if (running != null) {
      _again = true; // a poke in the loop's last turn still gets a pass
      if (!await _allowed()) _halt('not allowed');
      return running;
    }
    return _loop = _run().whenComplete(() => _loop = null);
  }

  Future<bool> _allowed() async {
    if (_disposed || !active() || userBusy() || gate.rateLimited) return false;
    final n = await network();
    if (!n.online) _failed.clear(); // the network is back: failed keys get another go
    return n.online && (_force || !n.metered);
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        while (await _allowed()) {
          final job = await next(_failed);
          if (job == null || _disposed) break;
          if (!await _fetch(job)) break;
        }
      } while (_again && !_disposed);
    } on Object catch (e, st) {
      AppLog.w('offline runner stopped', e, st);
    } finally {
      _force = false;
      _wake?.cancel();
      final until = gate.pausedUntil;
      if (gate.rateLimited && until != null && !_disposed) {
        _wake = Timer(until.difference(DateTime.now()), () => unawaited(poke()));
      }
    }
  }

  /// False: the run must stop (cancelled, rate limited, not allowed any more).
  Future<bool> _fetch(OfflineJob job) async {
    final key = job.candidate.streamKey, name = streamFileName(key);
    final dir = await root();
    await dir.create(recursive: true);
    store.inFlight++;
    onFetching?.call(true);
    try {
      return await _attempts(job, key, name, dir);
    } finally {
      store.inFlight--;
      onFetching?.call(false);
    }
  }

  Future<bool> _attempts(OfflineJob job, String key, String name, Directory dir) async {
    for (var attempt = 0; ; attempt++) {
      final tmp = Directory(p.join(dir.path, '.dl-$name-$_launch-${_seq++}'));
      final cancel = _cancel = CancelToken();
      _halted = false;
      try {
        // A poke while next() ran had nothing to cancel: look again right before the download.
        if (!await _allowed()) return false;
        final path = await _download(job.result, tmp, cancel);
        final part = PartFile.at(p.join(dir.path, '$name${p.extension(path)}'));
        await File(path).rename(part.file.path);
        try {
          await store.put(key, part.file, source: job.candidate.source);
        } on Object {
          await part.abort();
          rethrow;
        }
        return true;
      } on Object catch (e, st) {
        if (_halted || _disposed) return false; // stopped on purpose
        AppLog.w('offline download of $key ($attempt)', e, st);
        if (e is YtException) {
          if (e.kind == YtErrorKind.rateLimited) {
            gate.trip();
            return false;
          }
          final wait = _retry.nextDelay(attempt, retryable: isTransientYtError(e.kind));
          if (wait != null) {
            await Future<void>.delayed(wait);
            continue; // _allowed() is checked again at the top
          }
        }
        _failed.add(key);
        return true;
      } finally {
        _cancel = null;
        try {
          if (await tmp.exists()) await tmp.delete(recursive: true);
        } on Object catch (e, st) {
          AppLog.w('offline: leftover ${tmp.path} not removed (swept at next start)', e, st);
        }
      }
    }
  }

  Future<String> _download(YtResult r, Directory tmp, CancelToken cancel) async {
    String? found;
    await (() async {
      await for (final e in download(r, tmp, cancel, options())) {
        found = e.path ?? found;
      }
    })().timeout(
      attemptTimeout,
      onTimeout: () {
        cancel.cancel('attempt timed out');
        throw const YtException(YtErrorKind.network, 'offline download timed out');
      },
    );
    return found ?? (throw StateError('download ended without a file'));
  }

  /// Cancels the download in flight and waits for the run to end (nothing is stored); «Svuota» calls it before clearing.
  Future<void> halt() async {
    _halt('halted');
    await _loop;
  }

  void dispose() {
    _disposed = true;
    _wake?.cancel();
    _halt('disposed');
  }

  void _halt(String why) {
    _halted = true;
    _cancel?.cancel(why);
  }
}
