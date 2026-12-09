import 'dart:math' show min;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio/online_entries.dart';
import '../core/online/yt_types.dart';
import '../services/shuffle_plus/dislike_store.dart';
import '../services/shuffle_plus/suggestion_log.dart';
import '../services/shuffle_plus/suggestion_pool.dart' show suggestionArtistKey;
import 'dislike_store_provider.dart';
import 'library_add_providers.dart';
import 'pending_playlist_adds.dart';
import 'player_streams.dart' show audioHandlerProvider, onlineEntriesProvider;
import 'shuffle_plus_providers.dart';
import '../core/audio/queue_id.dart';

/// What [SuggestionActions.undo] needs to put a «Non mi piace» back.
class DislikeUndo {
  DislikeUndo({
    this.trackId,
    this.artistKey,
    this.loggedId,
    this.outcomeBefore,
    this.wasBlocked = false,
    this.removed = const [],
  });

  final String? trackId, artistKey;

  /// The song whose log outcome was set to disliked (it goes back to [outcomeBefore]).
  final String? loggedId;

  /// Set by the first [SuggestionActions.undo]; a second one does nothing.
  bool used = false;
  final SuggestionOutcome? outcomeBefore;

  /// Already blocked before: Annulla must not unblock it.
  final bool wasBlocked;

  /// Entries taken out of the queue, ascending by their old index.
  final List<({int index, int id, bool wasCurrent, OnlineEntry? entry})>
  removed;
}

/// What the user can do with a streamed (suggested) entry of the queue.
class SuggestionActions {
  SuggestionActions({
    required this.online,
    required this.log,
    required this.store,
    required this.download,
    required this.removeQueueId,
    required this.queueIds,
    required this.currentQueueId,
    required this.insertAt,
    required this.playIndex,
  });

  final OnlineEntries? online;
  final SuggestionLog log;
  final Future<bool?> Function(YtResult result, {String? tag}) download;
  final DislikeStore store;
  final Future<void> Function(int id) removeQueueId;
  final List<int> Function() queueIds;
  final int? Function() currentQueueId;
  final void Function(int index, int id) insertAt;
  final Future<void> Function(int index) playIndex;

  /// Starts the download (the song joins the library when it arrives) or, with
  /// the file already cached, adds it at once. Null: no such entry; true: added at once.
  Future<bool?> downloadEntry(int id) async {
    final r = online?[QueueId(id)]?.result;
    if (r == null) return null;
    log.setOutcome(r.id, SuggestionOutcome.downloaded);
    return download(r);
  }

  /// Downloads it and adds it to every playlist of [playlistIds] when the file is ready (at once
  /// if cached). Null: no such entry; true: added at once.
  Future<bool?> addToPlaylist(int id, List<int> playlistIds) async {
    final r = online?[QueueId(id)]?.result;
    if (r == null) return null;
    log.setOutcome(r.id, SuggestionOutcome.downloaded);
    return download(r, tag: addToPlaylistTag(playlistIds));
  }

  /// «Non mi piace» on the queue entry [queueId]: see [dislikeResult].
  Future<DislikeUndo> dislikeTrack(int queueId) async {
    final r = online?[QueueId(queueId)]?.result;
    return r == null
        ? DislikeUndo()
        : dislikeResult(r, artist: false, queueId: queueId);
  }

  Future<DislikeUndo> dislikeArtist(int queueId) async {
    final r = online?[QueueId(queueId)]?.result;
    return r == null
        ? DislikeUndo()
        : dislikeResult(r, artist: true, queueId: queueId);
  }

  /// «Non mi piace» on [r] ([artist]: the whole artist): blocked
  /// (SuggestionGate), logged as disliked, and [queueId] plus every suggested
  /// song of the same id (or, for the artist, the same artist) leave the queue
  /// (D-469); the user's own stay. The next song plays if it was the current one.
  Future<DislikeUndo> dislikeResult(
    YtResult r, {
    required bool artist,
    int? queueId,
  }) async {
    final key = suggestionArtistKey(r);
    // A nameless artist: blocking it would block every one.
    if (artist && key.isEmpty) return DislikeUndo();
    final before = log.latest(r.id)?.outcome;
    final was = artist ? store.artistBlocked(key) : store.trackBlocked(r.id);
    log.setOutcome(r.id, SuggestionOutcome.disliked);
    if (artist) {
      store.blockArtist(
        DislikedArtist(
          key: key,
          name: r.artists.isEmpty ? r.channel : r.artists.first,
        ),
      );
    } else {
      store.blockTrack(
        DislikedTrack(
          videoId: r.id,
          title: r.title,
          artist: r.artists.isEmpty ? r.channel : r.artists.join(', '),
        ),
      );
    }
    final ids = {
      ?queueId,
      for (final id in queueIds())
        if (online?[QueueId(id)] case final e?
            when e.suggested &&
                (artist
                    ? suggestionArtistKey(e.result) == key
                    : e.result.id == r.id))
          id,
    };
    return DislikeUndo(
      trackId: artist ? null : r.id,
      artistKey: artist ? key : null,
      loggedId: r.id,
      outcomeBefore: before,
      wasBlocked: was,
      removed: await _take(ids),
    );
  }

  /// Unblocks and puts the removed entries back where they were; the song
  /// that was playing starts again (D-446).
  Future<void> undo(DislikeUndo u) async {
    if (u.used) return;
    u.used = true;
    if (u.trackId case final id?) {
      if (!u.wasBlocked) store.unblockTrack(id);
    }
    if (u.loggedId case final id? when u.outcomeBefore != null) {
      log.setOutcome(id, u.outcomeBefore!);
    }
    if (u.artistKey case final key? when !u.wasBlocked) {
      store.unblockArtist(key);
    }
    final back = <int>[]; // the id each entry has now
    for (final e in u.removed) {
      var id = e.id;
      // Shuffle+ forgets entries the user took out: register the song again
      // (a new id, same data and suggested flag).
      final en = e.entry;
      if (online != null && en != null && online![QueueId(id)] == null) {
        id = online!.register(
          en.result,
          seedTitle: en.seedTitle,
          suggested: en.suggested,
        ).value;
      }
      back.add(id);
      // The queue may have shrunk meanwhile.
      insertAt(min(e.index, queueIds().length), id);
    }
    for (var k = 0; k < back.length; k++) {
      if (!u.removed[k].wasCurrent) continue;
      final i = queueIds().indexOf(
        back[k],
      ); // where it is now, not where it was
      if (i >= 0) await playIndex(i);
    }
  }

  /// Takes [ids] out of the queue, the playing one last; returns where they were.
  Future<List<({int index, int id, bool wasCurrent, OnlineEntry? entry})>>
  _take(Set<int> ids) async {
    final queue = queueIds();
    final current = currentQueueId();
    final removed = [
      for (var i = 0; i < queue.length; i++)
        if (ids.contains(queue[i]))
          (
            index: i,
            id: queue[i],
            wasCurrent: queue[i] == current,
            entry: online?[QueueId(queue[i])],
          ),
    ];
    for (final e in removed.where((e) => !e.wasCurrent)) {
      await removeQueueId(e.id);
    }
    for (final e in removed.where((e) => e.wasCurrent)) {
      await removeQueueId(e.id);
    }
    return removed;
  }

  Future<void> remove(int id) => removeQueueId(id);
}

final suggestionActionsProvider = Provider<SuggestionActions>((ref) {
  final handler = ref.read(audioHandlerProvider);
  return SuggestionActions(
    online: ref.watch(onlineEntriesProvider),
    log: ref.watch(suggestionLogProvider),
    store: ref.watch(dislikeStoreProvider),
    download: (r, {tag}) =>
        ref.read(libraryAdderProvider).add(r, tag: tag),
    removeQueueId: (id) => handler.removeQueueId(QueueId(id)),
    queueIds: () => [for (final q in handler.queueIds) q.value],
    currentQueueId: () => handler.currentQueueId?.value,
    insertAt: (index, id) => handler.insertAt(index, QueueId(id)),
    playIndex: handler.skipToQueueItem,
  );
});
