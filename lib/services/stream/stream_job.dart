import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;

import '../../core/online/yt_types.dart';

enum StreamPhase { queued, downloading, ready, failed }

/// A queue entry that can be streamed: its cache key and what to download.
class StreamItem {
  const StreamItem(this.key, this.result, {this.pos});
  final String key;
  final YtResult result;

  /// Position in the player's queue counted from the current track (0); null: its place in the list given.
  final int? pos;
}

/// Where a streamed track starts from: the cached [file] or the stream [url]
/// (with the [headers] to open it with). Exactly one of the two is set.
class StreamStart {
  const StreamStart.file(File this.file) : url = null, headers = const {};
  const StreamStart.url(Uri this.url, this.headers) : file = null;
  final File? file;
  final Uri? url;
  final Map<String, String> headers;
}

class StreamJob {
  StreamJob(this.key, this.result) {
    done.future.ignore(); // the error reaches ready() callers only
  }
  final String key;
  final YtResult result;
  final done = Completer<File>();
  var phase = StreamPhase.queued;

  /// A `ready()` caller waits for it: runs first, even out of the queue window.
  var requested = false;

  /// Callers that keep the job requested for good (`ready`, `start`), and callers
  /// that only wait for the address (`keep: false`). The job goes back to being a
  /// prefetch once the second kind is all done and the first kind is absent.
  var keepers = 0, soft = 0;

  /// Token of the running attempt; cancelled on timeout, on leaving the queue, on dispose.
  CancelToken? cancel;
  var dropped = false;

  /// The restart of the running attempt was asked for: its failure is not a failed attempt.
  var restarting = false;

  /// Age-gated video: the YouTube Music track downloaded in its place (tried once).
  YtResult? substitute;
  var ageTried = false;

  /// Last stream address of the running attempt, its headers and when it expires.
  Uri? streamUrl;
  Map<String, String> headers = const {};
  DateTime? urlExpires;

  /// Completed (and replaced) each time an address arrives: wakes who waits for it.
  var urlWake = Completer<void>();

  /// Timings of the last attempt (ms from the start of `_download`); null = not reached.
  DateTime? t0;
  int? spawn, urlMs, downloaded, post, cached;
  var attempt = 0;

  /// A stream address arrived at [now]: remember it with its headers and expiry, wake who waits.
  void onUrl(DateTime now, Uri url, Map<String, String> headers) {
    final expire = int.tryParse(url.queryParameters['expire'] ?? '');
    this
      ..streamUrl = url
      ..headers = headers
      ..urlExpires = expire != null && expire > 0 && expire <= 8640000000000 // DateTime's range, in s
          ? DateTime.fromMillisecondsSinceEpoch(expire * 1000)
          : now.add(const Duration(hours: 5))
      ..urlMs = now.difference(t0!).inMilliseconds;
    final wake = urlWake;
    urlWake = Completer<void>();
    wake.complete();
  }

  /// One line per job: where the time of a streamed track went.
  String timingLine(String result) {
    String v(int? x) => x?.toString() ?? '-';
    return 'stream timing key=$key requested=${requested ? 1 : 0} attempt=$attempt '
        'spawn=${v(spawn)} url=${v(urlMs)} downloaded=${v(downloaded)} post=${v(post)} cached=${v(cached)} result=$result';
  }

  /// True while the address is still usable: an address about to expire is no
  /// use to a player that opens it later.
  bool isLive(DateTime now) =>
      streamUrl != null && now.isBefore(urlExpires!.subtract(const Duration(minutes: 1)));
}

/// A timeout or a network failure.
bool isNetworkish(Object e) =>
    e is TimeoutException || (e is YtException && e.kind == YtErrorKind.network);

/// 403/429: the source asks to slow down.
bool isRateLimited(Object e) =>
    e is YtException &&
    (e.kind == YtErrorKind.rateLimited ||
        (e.detail ?? '').toLowerCase().contains('http error 403'));
