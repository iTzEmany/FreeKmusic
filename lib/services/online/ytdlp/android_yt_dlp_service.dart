import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../../core/app_log.dart';
import 'yt_dlp_args.dart';
import 'yt_dlp_process_service.dart';
import '../../../core/online/karaoke_video_source.dart';
import 'youtube_service.dart';

import '../../../core/online/yt_types.dart';
/// yt-dlp embedded in the Android app (see MainActivity.kt).
class AndroidYtDlpService implements YoutubeService {
  AndroidYtDlpService({this.stallTimeout = const Duration(minutes: 5)}) {
    _channel.setMethodCallHandler(_onCall);
  }

  /// A download with no native event (progress or line) for this long is cancelled (a stuck job would hold its
  /// queue slot for ever). 5 min: extraction before the first line and the ffmpeg/-x conversion after 100% are
  /// silent and can take minutes on a slow phone.
  final Duration stallTimeout;

  static const _channel = MethodChannel('codecore/ytdlp');

  /// A search that takes longer is cancelled and reported as a network error.
  static const searchTimeout = Duration(seconds: 45);

  final _progress = <String, StreamController<DownloadProgress>>{};
  final _jobs = <String, _Job>{};
  final _streamLines = <String, StreamUrlLines>{};
  // Per download: start time, video id, and whether a stream URL went out.
  final _started = <String, Stopwatch>{};
  final _ids = <String, String>{};
  final _emitted = <String>{};
  int _counter = 0;

  /// Emits the first stream URL of a download, logs every source's outcome.
  void _offerUrl(String pid, String source, DownloadProgress? e) {
    final c = _progress[pid];
    final used = e != null && c != null && !c.isClosed && _emitted.add(pid);
    if (used) c.add(e);
    AppLog.i(
      'stream url source=$source key=youtube:${_ids[pid]} '
      'ms=${_started[pid]?.elapsedMilliseconds ?? -1} '
      'ok=${e == null ? 0 : 1} used=${used ? 1 : 0}',
    );
  }

  /// Asks NewPipe for the stream URL. Without it (lite build, or any failure)
  /// the yt-dlp line of the download is the fallback.
  Future<void> _newPipeUrl(String pid, String id, AudioQuality quality) async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>(
        'streamUrl',
        {'id': id, 'capKbps': quality.capKbps},
      );
      final url = m?['url'];
      if (url is! String) throw StateError('newpipe answered without a url');
      final h = (m!['headers'] as Map?)?.cast<String, String>() ?? {};
      _offerUrl(
        pid,
        'newpipe',
        DownloadProgress(streamUrl: Uri.parse(url), headers: h),
      );
    } on MissingPluginException {
      // Lite flavor has no NewPipe: silent fallback.
    } catch (e, st) {
      AppLog.w('newpipe stream url failed', e, st);
      _offerUrl(pid, 'newpipe', null);
    }
  }

  /// Video-only stream of [id] for the karaoke frame: NewPipe first, then yt-dlp (`-g`). Throws only [YtException].
  Future<KaraokeVideoStream> videoUrl(String id) async {
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('videoUrl', {'id': id, 'maxHeight': 480});
      final url = Uri.tryParse('${m?['url']}');
      if (url == null || !url.isAbsolute) throw StateError('newpipe answered without a url');
      return karaokeVideoStreamOf(url, (m!['headers'] as Map?)?.cast<String, String>() ?? {});
    } on MissingPluginException {
      // Lite flavor: no NewPipe, and no yt-dlp either (below).
    } catch (e, st) {
      AppLog.w('newpipe video url failed', e, st);
    }
    try {
      return karaokeVideoStreamOfOutput(await _call(
        {'id': id, 'selector': videoOnlyFormat},
        method: 'ytdlpVideoUrl',
        timeout: const Duration(seconds: 30),
      ));
    } on MissingPluginException {
      throw const YtException(YtErrorKind.toolMissing, 'yt-dlp');
    }
  }

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method != 'progress') return null;
    final args = call.arguments as Map;
    final id = '${args['processId']}';
    _jobs[id]?.onEvent?.call();
    final c = _progress[id];
    final line = args['line'];
    if (line is String && StreamUrlLines.isMarked(line)) {
      final e = _streamLines[id]?.add(line);
      if (e != null) _offerUrl(id, 'ytdlp', e);
      return null;
    }
    // Extra addresses of `%(urls)s` (one per format) are not progress.
    if (line is String && line.startsWith('http')) return null;
    // youtubedl-android says -1 until it knows the size.
    final percent = ((args['percent'] as num?)?.toDouble() ?? 0).clamp(0, 100);
    if (c != null && !c.isClosed) c.add(DownloadProgress(received: percent.round(), total: 100));
    return null;
  }

  /// Calls the `search` method with a process id so that a search that hangs
  /// can be killed on the Kotlin side after [searchTimeout].
  Future<List<YtResult>> _search(
    Map<String, Object?> args, {
    List<YtResult> Function(String raw) parse = parseYtDlpJson,
  }) async => parse(await _call(args));

  static bool _isHttpUrl(String u) => u.startsWith('http://') || u.startsWith('https://');

  Future<String> _call(
    Map<String, Object?> args, {
    Duration? timeout,
    String method = 'search',
    String? processId,
  }) async {
    // The query goes to the native request as is (no `--` there): a url never looks like an option.
    final query = args['query'];
    if (args['isUrl'] == true && !(query is String && _isHttpUrl(query))) {
      throw const YtException(YtErrorKind.unavailable, 'bad url');
    }
    processId ??= 'sr-${_counter++}';
    try {
      final raw = await _channel
          .invokeMethod<String>(method, {...args, 'processId': processId})
          .timeout(timeout ?? searchTimeout);
      return raw ?? '{}';
    } on TimeoutException {
      await _channel.invokeMethod<void>('cancel', {'processId': processId});
      throw const YtException(YtErrorKind.network, 'timed out', true);
    } on PlatformException catch (e) {
      AppLog.w('yt-dlp search failed: ${e.message}');
      throw ytExceptionFromStderr(e.message ?? '');
    }
  }

  @override
  Future<List<YtResult>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    return _search({'query': q, 'isUrl': isYoutubeUrl(q)});
  }

  @override
  Future<PlaylistListing> listPlaylist(String url, {int limit = 500}) async {
    final raw = await _call({
      'query': url,
      'isUrl': true,
      'items': limit,
      'flat': true,
    }, timeout: const Duration(seconds: 120));
    try {
      return parsePlaylistListing(raw, limit: limit);
    } on FormatException catch (e, st) {
      AppLog.w('yt-dlp playlist output not JSON', e, st);
      throw const YtException(YtErrorKind.changed, 'bad output');
    }
  }

  @override
  Future<List<YtResult>> searchSongs(String query, {int limit = 5}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    return _search({
      'query': youtubeMusicSearchUri(q).toString(),
      'isUrl': true,
      'items': limit,
    });
  }

  @override
  Future<List<YtResult>> searchAlbums(String query, {int limit = 3}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    return _search({
      'query': youtubeMusicAlbumsUri(q).toString(),
      'isUrl': true,
      'items': limit,
      'flat': true,
    }, parse: parseYtAlbumLinks);
  }

  @override
  /// Flat: one request for the page, not one per track (see [parseYtAlbumPage]).
  Future<List<YtResult>> albumTracks(String albumLink) => _search({
    'query': albumLink,
    'isUrl': true,
    'items': 80,
    'flat': true,
  }, parse: parseYtAlbumPage);

  @override
  Stream<DownloadProgress> download(
    YtResult r,
    Directory outDir, {
    CancelToken? cancel,
    DownloadOptions options = const DownloadOptions(),
  }) {
    // An async* generator only sees a cancelled subscription at its next event, so the relay
    // below stops the native job at once when the consumer leaves.
    final processId = 'dl-${_counter++}';
    final job = _Job();
    final out = StreamController<DownloadProgress>();
    late final StreamSubscription<DownloadProgress> inner;
    out.onListen = () {
      inner = _run(r, outDir, cancel, options, processId, job).listen(out.add, onError: out.addError, onDone: out.close);
    };
    out.onCancel = () {
      _cancelNative(processId, job);
      // The generator ends with the job's error (the native cancel): nothing is listening for it.
      unawaited(inner.cancel().catchError((Object e, StackTrace st) => AppLog.w('abandoned download ended', e, st)));
    };
    return out.stream;
  }

  /// Stops the native job of [processId], once. Before the native start it only marks the job: `_run` then never starts it.
  void _cancelNative(String processId, _Job job) {
    if (job.finished || job.cancelSent) return;
    job.cancelSent = true;
    if (!job.started) return;
    unawaited(_channel
        .invokeMethod<void>('cancel', {'processId': processId})
        .catchError((Object e, StackTrace st) => AppLog.w('native cancel failed', e, st)));
  }

  Stream<DownloadProgress> _run(
    YtResult r,
    Directory outDir,
    CancelToken? cancel,
    DownloadOptions options,
    String processId,
    _Job job,
  ) async* {
    // The url goes to the native request as is (no `--` there): never let it look like an option.
    final url = r.downloadUrl;
    if (!_isHttpUrl(url)) {
      throw const YtException(YtErrorKind.unavailable, 'bad url');
    }
    if (cancel?.isCancelled ?? false) return;
    await outDir.create(recursive: true);
    if (job.cancelSent) return; // abandoned while the directory was being made
    // yt-dlp in the app always comes with ffmpeg.
    final choice = downloadChoice(options.format,
        hasFfmpeg: true, selector: options.selector, quality: options.quality);
    final target = uniquePath(
      outDir.path,
      downloadBaseName(r),
      reservedExtension(hasFfmpeg: true, options: options),
      (f) => anyDownloadExtensionExists(f, (x) => File(x).existsSync()),
    );
    final stem = p.withoutExtension(target);
    final controller = StreamController<DownloadProgress>();
    _progress[processId] = controller;
    _jobs[processId] = job;
    job.started = true;
    if (options.emitStreamUrl) {
      _streamLines[processId] = StreamUrlLines();
      _started[processId] = Stopwatch()..start();
      _ids[processId] = r.id;
      unawaited(_newPipeUrl(processId, r.id, options.quality));
    }
    unawaited(
      cancel?.whenCancel.then((_) => _cancelNative(processId, job)),
    );
    final done = _channel
        .invokeMethod<String>('download', {
          'id': r.id,
          'url': url,
          'stem': stem,
          'selector': choice.selector,
          'audioFormat': choice.audioFormat,
          'audioQuality': choice.quality,
          'processId': processId,
          'rateLimit': options.rateLimitKBps,
          'emitStreamUrl': options.emitStreamUrl,
        })
        .then<String?>((path) => path)
        .catchError((Object e) {
          if (cancel?.isCancelled ?? false) return null;
          final msg = e is PlatformException ? (e.message ?? '') : '$e';
          throw ytExceptionFromStderr(msg);
        });
    unawaited(
      done.then(
        (_) {
          job.finished = true;
          controller.close();
        },
        onError: (Object _) {
          job.finished = true;
          controller.close();
        },
      ),
    );
    var completed = false;
    try {
      // No native event for [stallTimeout]: the job is stuck, the finally below cancels it.
      void arm() {
        job.stall?.cancel();
        job.stall = Timer(stallTimeout, () {
          if (controller.isClosed) return;
          controller.addError(const YtException(YtErrorKind.network, 'download stalled'));
          controller.close();
        });
      }

      job.onEvent = arm;
      arm();
      await for (final p in controller.stream) {
        yield p;
      }
      final path = await done;
      if (cancel?.isCancelled ?? false) return; // the finally removes the partial files
      if (path == null) {
        throw const YtException(YtErrorKind.changed, 'no output');
      }
      completed = true;
      yield DownloadProgress(received: 100, total: 100, path: path);
    } finally {
      job.stall?.cancel();
      _cancelNative(processId, job); // it stalled or the consumer failed while the job runs
      // Stalled, cancelled or abandoned: once the job has ended no orphan file stays (a retry would write a «(1)» copy).
      if (!completed) {
        unawaited(done.then<void>((_) => _deleteStem(stem), onError: (Object _) => _deleteStem(stem)).catchError(
          (Object e, StackTrace st) => AppLog.w('partial download cleanup failed', e, st),
        ));
      }
      _jobs.remove(processId);
      _progress.remove(processId);
      _streamLines.remove(processId);
      _started.remove(processId);
      _emitted.remove(processId);
      _ids.remove(processId);
    }
  }

  Future<void> _deleteStem(String stem) async {
    final dir = Directory(p.dirname(stem));
    final base = p.basename(stem);
    if (!await dir.exists()) return;
    await for (final e in dir.list()) {
      if (e is File && p.basename(e.path).startsWith('$base.')) {
        await e.delete();
      }
    }
  }

  @override
  Future<String?> toolVersion() async {
    try {
      final v = await _channel.invokeMethod<String>('version');
      return (v == null || v.trim().isEmpty) ? null : v.trim();
    } on PlatformException catch (e, st) {
      AppLog.w('yt-dlp version lookup failed', e, st);
      return null;
    }
  }

  @override
  void close() {}
}

class _Job {
  bool finished = false; // the native job has answered
  bool cancelSent = false;
  bool started = false; // `download` was invoked on the native side
  Timer? stall;
  void Function()? onEvent;
}
