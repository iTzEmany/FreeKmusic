import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart' show Track;
import 'podcast_providers.dart';

/// An episode's database id. A type of its own so an episode id cannot be handed to the
/// track bulk actions (R109): the compiler refuses the swap.
extension type const EpisodeId(int value) {}

/// The episodes picked in one podcast page, in the order they were picked.
class EpisodeSelection {
  const EpisodeSelection({this.ids = const {}, this.anchor});

  static const empty = EpisodeSelection();

  final Set<EpisodeId> ids;
  final EpisodeId? anchor;

  bool get active => ids.isNotEmpty;
  int get count => ids.length;
  bool contains(EpisodeId id) => ids.contains(id);

  EpisodeSelection toggle(EpisodeId id) {
    final next = {...ids};
    if (!next.remove(id)) next.add(id);
    return next.isEmpty ? empty : EpisodeSelection(ids: next, anchor: id);
  }

  /// Adds every episode between the anchor and [id] ([visible] is the list as shown).
  EpisodeSelection selectRange(List<EpisodeId> visible, EpisodeId id) {
    final from = anchor == null ? -1 : visible.indexOf(anchor!);
    final to = visible.indexOf(id);
    if (from < 0 || to < 0) return toggle(id);
    final span = from <= to
        ? visible.sublist(from, to + 1)
        : visible.sublist(to, from + 1);
    return EpisodeSelection(ids: {...ids, ...span}, anchor: anchor);
  }

  EpisodeSelection selectAll(List<EpisodeId> visible) => visible.isEmpty
      ? empty
      : EpisodeSelection(ids: visible.toSet(), anchor: visible.first);

  /// Drops what a filter or a search has hidden.
  EpisodeSelection retainWhere(Set<EpisodeId> stillVisible) {
    final kept = ids.where(stillVisible.contains).toSet();
    if (kept.length == ids.length) return this;
    return kept.isEmpty
        ? empty
        : EpisodeSelection(
            ids: kept,
            anchor: kept.contains(anchor) ? anchor : null,
          );
  }
}

class EpisodeSelectionNotifier extends Notifier<EpisodeSelection> {
  EpisodeSelectionNotifier(this.podcastId);
  final int podcastId;

  @override
  EpisodeSelection build() => EpisodeSelection.empty;

  void toggle(EpisodeId id) => state = state.toggle(id);
  void selectRange(List<EpisodeId> visible, EpisodeId id) =>
      state = state.selectRange(visible, id);
  void selectAll(List<EpisodeId> visible) => state = state.selectAll(visible);
  void retainWhere(Set<EpisodeId> stillVisible) =>
      state = state.retainWhere(stillVisible);
  void clear() => state = EpisodeSelection.empty;
}

/// One selection per podcast page, forgotten when the page goes away.
final episodeSelectionProvider = NotifierProvider.autoDispose
    .family<EpisodeSelectionNotifier, EpisodeSelection, int>(
      EpisodeSelectionNotifier.new,
    );

/// The queue entries of episodes (a file, or a streaming row made on the spot), in the order given and in one
/// transaction; an episode with nothing to play is left out. The UI reaches the repository only through here.
final playableEpisodesProvider =
    Provider<Future<List<Track>> Function(List<int>)>(
      (ref) =>
          (ids) => ref.read(podcastRepositoryProvider).playableTracks(ids),
    );
