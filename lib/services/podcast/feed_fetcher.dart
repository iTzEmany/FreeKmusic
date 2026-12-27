import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../net/http_factory.dart';
import 'podcast_net_error.dart';
import '../../core/app_log.dart';
import '../online/net/http_client.dart';
import '../../core/podcast/podcast_models.dart';

/// The real [FeedFetcher]: a GET that reads the answer as a stream and stops
/// as soon as it is bigger than [maxBytes] (a feed is text, never 20 MB of it
/// by accident). Text is decoded as UTF-8, tolerating bad bytes.
FeedFetcher dioFeedFetcher({Dio? dio, int maxBytes = maxFeedBytes}) {
  final client = dio ??
      newDio(
        connect: const Duration(seconds: 10),
        receive: const Duration(seconds: 30),
        userAgent: DioWebClient.userAgent,
        validateStatus: acceptAnyStatus,
      );
  return (url) => _download(client, url, maxBytes: maxBytes, label: url, logError: true);
}

/// A chapters file bigger than this, or slower than [kChaptersTimeout], is refused.
const kMaxChaptersBytes = 1024 * 1024;
const kChaptersTimeout = Duration(seconds: 15);

/// Downloads the text of a chapters file; [cancel] stops it.
typedef ChaptersFetcher = Future<String> Function(String url, CancelToken cancel);

ChaptersFetcher dioChaptersFetcher({Dio? dio, int maxBytes = kMaxChaptersBytes, Duration timeout = kChaptersTimeout}) {
  final client = dio ??
      newDio(
        connect: const Duration(seconds: 10),
        receive: const Duration(seconds: 10),
        userAgent: DioWebClient.userAgent,
        validateStatus: acceptAnyStatus,
      );
  return (url, cancel) async {
    final limit = Timer(timeout, () => cancel.cancel('too slow'));
    try {
      return await _download(client, url,
          maxBytes: maxBytes, label: '${Uri.tryParse(url)?.host}', logError: false, cancel: cancel);
    } finally {
      limit.cancel();
    }
  };
}

Future<String> _download(Dio client, String url,
    {required int maxBytes, required String label, required bool logError, CancelToken? cancel}) async {
  final Response<ResponseBody> res;
  try {
    res = await client.get<ResponseBody>(url,
        cancelToken: cancel, options: Options(responseType: ResponseType.stream));
  } on DioException catch (e, st) {
    AppLog.w('request failed: $label', logError ? e : e.type, st);
    throw PodcastException(podcastNetKind(e), e.message);
  }
  final code = res.statusCode ?? 0;
  final body = res.data;
  if (code != 200 || body == null) {
    throw PodcastException(PodcastErrorKind.network, 'HTTP $code');
  }
  final declared = int.tryParse(res.headers.value('content-length') ?? '');
  if (declared != null && declared > maxBytes) {
    throw PodcastException(PodcastErrorKind.tooLarge, '$declared bytes');
  }
  final bytes = <int>[];
  try {
    await for (final chunk in body.stream) {
      bytes.addAll(chunk);
      if (bytes.length > maxBytes) {
        throw PodcastException(PodcastErrorKind.tooLarge, '> $maxBytes bytes');
      }
    }
  } on DioException catch (e, st) {
    AppLog.w('download failed: $label', logError ? e : e.type, st);
    throw PodcastException(podcastNetKind(e), e.message);
  }
  return utf8.decode(bytes, allowMalformed: true);
}
