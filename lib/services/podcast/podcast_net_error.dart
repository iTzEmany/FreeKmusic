import 'dart:io' show SocketException;

import 'package:dio/dio.dart';

import '../../core/podcast/podcast_models.dart';

/// Which kind a failed request is: [PodcastErrorKind.offline] when it never reached a
/// server (connection error / socket), any other failure `network`.
// shortcut: a DNS failure of a dead host with working internet looks the same as no
// connection, so the offline text only says "cannot connect"; upgrade with a real signal.
PodcastErrorKind podcastNetKind(Object e) => switch (e) {
  DioException(type: DioExceptionType.connectionError) => PodcastErrorKind.offline,
  SocketException() => PodcastErrorKind.offline,
  _ => PodcastErrorKind.network,
};
