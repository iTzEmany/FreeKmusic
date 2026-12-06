import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/text_utils.dart';
import '../data/repositories/podcast_repository.dart';
import '../data/settings/settings_store.dart' show EpisodeOrder;
import 'podcast_providers.dart';
import 'settings_providers.dart';

/// Which episodes of a podcast to show (D-788); the page keeps it, nothing is saved.
enum EpisodeFilter { unplayed, downloaded, started }

class EpisodeView {
  const EpisodeView({this.query = '', this.filters = const {}});

  final String query;
  final Set<EpisodeFilter> filters;

  EpisodeView copyWith({String? query, Set<EpisodeFilter>? filters}) =>
      EpisodeView(query: query ?? this.query, filters: filters ?? this.filters);
}

/// Query and filters of one podcast page: from zero at each opening (autoDispose).
class EpisodeViewNotifier extends Notifier<EpisodeView> {
  EpisodeViewNotifier(this.podcastId);
  final int podcastId;

  @override
  EpisodeView build() => const EpisodeView();

  void set(EpisodeView Function(EpisodeView) change) => state = change(state);

  /// Saves the order for this podcast's feed (kept across openings, D-788).
  Future<void> setNewestFirst(bool newest) async {
    final feedUrl = (await ref.read(podcastRepositoryProvider).byId(podcastId))?.feedUrl;
    if (feedUrl == null) return;
    ref.read(settingsProvider.notifier).update(
      (s) => s.copyWith(podcastEpisodeOrder: {...s.podcastEpisodeOrder, feedUrl: newest ? EpisodeOrder.newest : EpisodeOrder.oldest}),
    );
  }
}

final episodeViewProvider = NotifierProvider.autoDispose
    .family<EpisodeViewNotifier, EpisodeView, int>(EpisodeViewNotifier.new);

const _isolateAbove = 500;

// Title and description are folded apart and joined with a NUL a query cannot hold, so a match never spans both.
List<String> _foldAll(List<(String, String)> texts) => [for (final t in texts) '${searchFold(t.$1)}\u0000${searchFold(t.$2)}'];

/// Searchable text of each episode (title + description, folded), made once per list received.
final _episodeTexts = FutureProvider.autoDispose.family<List<String>, int>((ref, id) async {
  final rows = await ref.watch(podcastEpisodesProvider(id).future);
  final raw = [for (final r in rows) (r.episode.title, r.episode.description ?? '')];
  return raw.length > _isolateAbove ? Isolate.run(() => _foldAll(raw)) : _foldAll(raw);
});

/// The episodes to show for [podcastId] after search, filters and order. The
/// queue of a tapped episode is this list from it onwards (R110).
/// The saved episode order of the podcast with this feed: newest first unless `oldest` was chosen (D-788).
final newestFirstProvider = Provider.family<bool, String>(
  (ref, feedUrl) => ref.watch(settingsProvider.select((s) => s.podcastEpisodeOrder[feedUrl])) != EpisodeOrder.oldest,
);

final visibleEpisodesProvider = FutureProvider.autoDispose.family<List<EpisodeRow>, int>((ref, id) async {
  final rows = await ref.watch(podcastEpisodesProvider(id).future);
  final view = ref.watch(episodeViewProvider(id));
  final feedUrl = (await ref.watch(podcastProvider(id).future))?.feedUrl;
  final newestFirst = feedUrl == null ? true : ref.watch(newestFirstProvider(feedUrl));
  final q = searchFold(view.query);
  final texts = q.isEmpty ? null : await ref.watch(_episodeTexts(id).future);
  final out = <EpisodeRow>[];
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    if (texts != null && !texts[i].contains(q)) continue;
    final f = view.filters;
    if (f.contains(EpisodeFilter.unplayed) && r.episode.played) continue;
    if (f.contains(EpisodeFilter.downloaded) && !r.downloaded) continue;
    if (f.contains(EpisodeFilter.started) &&
        !((r.track?.resumePositionMs ?? 0) > 0 && !r.episode.played)) {
      continue;
    }
    out.add(r);
  }
  // Null dates sort as oldest; the id breaks ties so the order is stable (List.sort is not).
  int date(EpisodeRow r) => r.episode.publishedAt ?? 0;
  int cmp(EpisodeRow a, EpisodeRow b) {
    final d = date(a).compareTo(date(b));
    return d != 0 ? d : a.episode.id.compareTo(b.episode.id);
  }
  out.sort((a, b) => newestFirst ? cmp(b, a) : cmp(a, b));
  return out;
});
