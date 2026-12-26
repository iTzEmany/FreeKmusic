import '../../core/audio/queue_id.dart';
import 'episode_bookmarks.dart';
import 'listen_tracker.dart';
import 'queue_editor.dart';
import 'play_queue.dart';
import 'package:flutter/foundation.dart' show ValueListenable, protected;

/// The handler's queue edits, listening context and episode marks: plain forwards to their collaborators.
mixin HandlerQueueEdits {
  @protected
  QueueEditor get queueEditor;
  @protected
  ListenTracker get listenTracker;
  @protected
  EpisodeBookmarks get episodeBookmarks;

  /// The user marked the episode [trackId] as heard by hand (see [EpisodeBookmarks.heardByHand]).
  void episodeHeardByHand(int trackId) => episodeBookmarks.heardByHand(trackId);

  /// The user took the heard mark off [trackId].
  void episodeUnheardByHand(int trackId) => episodeBookmarks.unheardByHand(trackId);

  Future<void> removeFromQueue(int index) => queueEditor.removeFromQueue(index);
  Future<void> removeTracks(Set<int> ids) => queueEditor.removeTracks(ids);
  int insertAt(int index, QueueId id) => queueEditor.insertAt(index, id);
  bool replaceQueueId(QueueId old, QueueId replacement) => queueEditor.replaceQueueId(old, replacement);
  Future<void> removeQueueId(QueueId id) => queueEditor.removeQueueId(id);
  void moveInQueue(int from, int to) => queueEditor.moveInQueue(from, to);

  /// «Svuota»: everything after the current track is dropped (D-865).
  /// Returns the queue as it was, for an undo; null with nothing playing.
  QueueState? clearUpcoming() => queueEditor.clearUpcoming();

  /// Undoes [clearUpcoming] while the same track still plays.
  void restoreQueue(QueueState state) => queueEditor.restoreQueue(state);

  /// Undo of a queue removal: see [PlayQueue.putBack].
  void putBackInQueue(int index, QueueId id, {required bool user}) => queueEditor.putBackInQueue(index, id, user: user);
  void addToQueue(QueueId id) => queueEditor.addToQueue(id);

  /// Where the listen being recorded came from (`PlayContextKind.index`).
  void setPlayContext(int? kind, String? name, [String? uuid]) => listenTracker.setContext(kind, name, uuid);

  /// Uuid of the playlist the context is (F-313), when it is one.
  String? get playContextUuid => listenTracker.contextUuid;

  /// The context of the list started last (null: none).
  ({int kind, String? name})? get playContext => listenTracker.context;

  /// [playContext] as a listenable, for the providers that follow it.
  ValueListenable<({int kind, String? name})?> get playContextListenable => listenTracker.contextListenable;
}
