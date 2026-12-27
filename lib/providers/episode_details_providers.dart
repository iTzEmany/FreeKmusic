import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/podcast/episode_details.dart';
import '../data/db/app_database.dart';
import '../services/podcast/episode_details_loader.dart';
import '../services/podcast/feed_fetcher.dart';
import 'podcast_providers.dart';

/// How a chapters file is downloaded (faked in tests).
final chaptersFetcherProvider = Provider<ChaptersFetcher>((ref) => dioChaptersFetcher());

/// The episode behind a library track id (the one playing), or null when it is not an episode.
final episodeOfTrackProvider = StreamProvider.autoDispose.family<PodcastEpisode?, int>(
  (ref, trackId) => ref.watch(podcastRepositoryProvider).watchByTrack(trackId),
);

/// Chapters and links of an episode (by episode id). Watch it only from the episode player: the first
/// watch may download the chapters file; when nothing watches it any more the download is cancelled.
/// No `cacheFor` on purpose: the disk copy is the cache.
final episodeDetailsProvider = FutureProvider.autoDispose.family<EpisodeDetails, int>((ref, episodeId) async {
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final repo = ref.watch(podcastRepositoryProvider);
  final store = ref.watch(episodeInfoStoreProvider);
  final fetch = ref.watch(chaptersFetcherProvider);
  final e = await repo.episodeById(episodeId);
  if (e == null) return const EpisodeDetails();
  final ms = e.durationMs;
  return loadEpisodeDetails(
    store: store,
    fetch: fetch,
    podcastId: e.podcastId,
    guid: e.guid,
    duration: ms == null ? null : Duration(milliseconds: ms),
    cancel: cancel,
  );
}, retry: (_, _) => null);
