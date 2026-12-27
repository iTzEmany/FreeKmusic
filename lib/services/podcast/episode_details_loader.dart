import 'package:dio/dio.dart' show CancelToken;

import '../../core/app_log.dart';
import '../../core/podcast/episode_details.dart';
import '../../data/podcast/episode_info_store.dart';
import 'episode_extras.dart';
import 'feed_fetcher.dart' show ChaptersFetcher;

/// The extras of one episode, asked when it is opened in the player. The feed's own chapters win; else
/// the chapters file is read from the copy on disk, else downloaded once ([cancel] stops it). A failed
/// download gives no chapters and is tried again at the next opening.
Future<EpisodeDetails> loadEpisodeDetails({
  required EpisodeInfoStore store,
  required ChaptersFetcher fetch,
  required int podcastId,
  required String guid,
  required Duration? duration,
  required CancelToken cancel,
}) async {
  final info = await store.read(podcastId, guid);
  if (info == null) return const EpisodeDetails();
  var chapters = info.chapters;
  final url = info.chaptersUrl;
  if (chapters.isEmpty && url != null && isWebAddress(url)) {
    final copy = await store.readChapters(podcastId, guid, url);
    if (copy != null) {
      chapters = copy;
    } else if (!cancel.isCancelled) {
      try {
        chapters = parseJsonChapters(await fetch(url, cancel));
        await store.writeChapters(podcastId, guid, url, chapters);
      } on Object catch (e, st) {
        // Never the whole address: it may carry a token.
        AppLog.w('chapters not read from ${Uri.tryParse(url)?.host}: ${e.runtimeType}', null, st);
      }
    }
  }
  return EpisodeDetails(chapters: normalizeChapters(chapters, duration: duration), links: info.links);
}
