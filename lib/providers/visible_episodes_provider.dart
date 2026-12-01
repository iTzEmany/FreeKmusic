import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/text_utils.dart';
import '../data/repositories/podcast_repository.dart';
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
    final feedUrl = (await ref.read(podcastProvider(podcastId).future))?.feedUrl;
    if (feedUrl == null) return;
    ref.read(settingsProvider.notifier).update(
      (s) => s.copyWith(podcastEpisodeOrder: {...s.podcastEpisodeOrder, feedUrl: newest ? 'newest' : 'oldest'}),
    );
  }
}

final episodeViewProvider = NotifierProvider.autoDispose
    .family<EpisodeViewNotifier, EpisodeView, int>(EpisodeViewNotifier.new);

const _isolateAbove = 500;

List<String> _foldAll(List<String> texts) => [for (final t in texts) searchFold(t)];

/// Searchable text of each episode (title + description, folded), made once per list received.
final _episodeTexts = FutureProvider.autoDispose.family<List<String>, int>((ref, id) async {
  final rows = await ref.watch(podcastEpisodesProvider(id).future);
  final raw = [for (final r in rows) '${r.episode.title}\n${r.episode.description ?? ''}'];
  return raw.length > _isolateAbove ? Isolate.run(() => _foldAll(raw)) : _foldAll(raw);
});

/// The episodes to show for [podcastId] after search, filters and order. The
/// queue of a tapped episode is this list from it onwards (R110).
final visibleEpisodesProvider = FutureProvider.autoDispose.family<List<EpisodeRow>, int>((ref, id) async {
  final rows = await ref.watch(podcastEpisodesProvider(id).future);
  final view = ref.watch(episodeViewProvider(id));
  final feedUrl = (await ref.watch(podcastProvider(id).future))?.feedUrl;
  final newestFirst = ref.watch(settingsProvider.select((s) => s.podcastEpisodeOrder[feedUrl])) != 'oldest';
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
  // The repository order is newest first; null dates sort as oldest.
  int date(EpisodeRow r) => r.episode.publishedAt ?? 0;
  out.sort((a, b) => newestFirst ? date(b).compareTo(date(a)) : date(a).compareTo(date(b)));
  return out;
});
