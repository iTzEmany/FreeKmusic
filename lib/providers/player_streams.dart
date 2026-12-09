import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/queue_id.dart';
import '../data/db/app_database.dart';
import '../data/play_context_kind.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/audio/online_entries.dart';
import '../services/audio/play_queue.dart';
import '../services/audio/playback_persistence.dart';
import '../services/stream/stream_preparer.dart' show StreamPhase;
import 'database_providers.dart';
import 'queue_tracks.dart';

/// Overridden in `main` once the handler has been created (and, on Android,
/// registered with `AudioService.init`).
final audioHandlerProvider = Provider<CodecoreAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider not overridden'),
);

/// The streamed entries of the queue (negative ids); null where there are none.
final onlineEntriesProvider = Provider<OnlineEntries?>(
  (ref) => ref.watch(audioHandlerProvider).online,
);

final playbackPersistenceProvider = Provider<PlaybackPersistence?>(
  (ref) => null,
);

final playerErrorsProvider = Provider<Stream<PlaybackFailure>>(
  (ref) => const Stream<PlaybackFailure>.empty(),
);

/// Where the current queue came from, shown as «In riproduzione da».
class PlayContext {
  const PlayContext(this.kind, [this.name, this.uuid]);

  final PlayContextKind kind;

  /// Uuid of the playlist it is, so «Riprendi» survives a rename (F-313).
  final String? uuid;

  /// Album / playlist / artist name; null for the fixed kinds.
  final String? name;
}

/// The context the handler holds (saved with the queue); null for none, `library` for a kind from a newer version.
PlayContext? playContextOf(CodecoreAudioHandler h) {
  final c = h.playContext;
  if (c == null) return null;
  return PlayContext(PlayContextKind.fromIndex(c.kind), c.name, h.playContextUuid);
}

/// The handler's context, followed live (restore, a list started, Android Auto clearing it).
final playContextProvider = Provider<PlayContext?>((ref) {
  final h = ref.watch(audioHandlerProvider);
  final l = h.playContextListenable;
  void changed() => ref.invalidateSelf();
  l.addListener(changed);
  ref.onDispose(() => l.removeListener(changed));
  return playContextOf(h);
});

/// What the cards of a streamed track wait for: its row, or nothing now.
enum ShadowWait { waiting, unavailable }

/// Past this the preparer's word is not enough: a job still queued or
/// downloading counts as stuck (it exposes no download progress). 60 s in all,
/// the first 20 s waited by `StreamCardsWait` before it first watches this.
const shadowWaitCap = Duration(seconds: 40);

/// Whether the cards of the streamed queue [id] still wait for their row: emits
/// now and on each phase change; unavailable once the job failed, is unknown,
/// or [shadowWaitCap] passed since first watched (autoDispose: it restarts then).
final shadowWaitProvider = StreamProvider.autoDispose.family<ShadowWait, int>((
  ref,
  id,
) {
  final h = ref.watch(audioHandlerProvider);
  final phases = h.preparer?.phases;
  final key = h.online?.entryOf(QueueId(id))?.result.indexKey;
  final c = StreamController<ShadowWait>();
  var capped = false;
  void emit() {
    final phase = phases?.value[key];
    c.add(
      capped || phase == null || phase == StreamPhase.failed
          ? ShadowWait.unavailable
          : ShadowWait.waiting,
    );
  }

  phases?.addListener(emit);
  final cap = Timer(shadowWaitCap, () {
    capped = true;
    emit();
  });
  ref.onDispose(() {
    phases?.removeListener(emit);
    cap.cancel();
    c.close();
  });
  emit();
  return c.stream;
});

final currentTrackProvider = StreamProvider<Track?>((ref) async* {
  final h = ref.watch(audioHandlerProvider);
  yield h.currentTrack;
  yield* h.currentTrackStream;
});

final isPlayingProvider = StreamProvider<bool>((ref) {
  final h = ref.watch(audioHandlerProvider);
  return h.playbackState.map((s) => s.playing).distinct();
});

/// Playback rate as published by the handler (1 for a radio).
final playbackSpeedProvider = StreamProvider<double>((ref) {
  final h = ref.watch(audioHandlerProvider);
  return h.playbackState.map((s) => s.speed).distinct();
});

/// A stream is loading (R-02): a bool of its own, so nothing rebuilds for the download progress (K-03).
final streamLoadingProvider = StreamProvider<bool>((ref) {
  final h = ref.watch(audioHandlerProvider);
  return h.playbackState.map((_) => h.loadingStream).distinct();
});

final shuffleProvider = StreamProvider<bool>((ref) {
  final h = ref.watch(audioHandlerProvider);
  return h.playbackState
      .map((s) => s.shuffleMode != AudioServiceShuffleMode.none)
      .distinct();
});

final repeatProvider = StreamProvider<PlayRepeat>((ref) {
  final h = ref.watch(audioHandlerProvider);
  return h.playbackState
      .map(
        (s) => switch (s.repeatMode) {
          AudioServiceRepeatMode.one => PlayRepeat.one,
          AudioServiceRepeatMode.all ||
          AudioServiceRepeatMode.group => PlayRepeat.all,
          AudioServiceRepeatMode.none => PlayRepeat.off,
        },
      )
      .distinct();
});

/// Separate from everything else so only the slider rebuilds on each tick.
final positionProvider = StreamProvider<Duration>(
  (ref) => ref.watch(audioHandlerProvider).positionStream,
);

final durationProvider = StreamProvider<Duration?>(
  (ref) => ref.watch(audioHandlerProvider).durationStream,
);

final queueProvider = StreamProvider<List<Track>>((ref) async* {
  final h = ref.watch(audioHandlerProvider);
  final repo = ref.watch(trackRepositoryProvider);
  final online = ref.watch(onlineEntriesProvider);
  yield await queueTracks(h.queueIds, repo, online);
  await for (final _ in h.queueChanges) {
    yield await queueTracks(h.queueIds, repo, online);
  }
});

final playerFailuresProvider = StreamProvider<PlaybackFailure>(
  (ref) => ref.watch(playerErrorsProvider),
);

/// The shadow row id of the playing stream entry: now, and again whenever the
/// entry is (re)bound (a download merges the row into a library track).
final _shadowRowId = StreamProvider<int?>((ref) async* {
  final id = ref.watch(currentTrackProvider.select((t) => t.value?.id));
  final entries = ref.watch(onlineEntriesProvider);
  if (entries == null || id == null || !QueueId(id).isOnline) {
    yield null;
    return;
  }
  if (entries.entryOf(QueueId(id)) == null) {
    yield null;
    return;
  }
  // Listen before the first yield: a bind in between must not be lost.
  final out = StreamController<int?>()..add(entries.entryOf(QueueId(id))?.trackId);
  final sub = entries.bound
      .where((i) => i == id)
      .listen((_) => out.add(entries.entryOf(QueueId(id))?.trackId));
  ref.onDispose(() {
    sub.cancel();
    out.close();
  });
  yield* out.stream;
});

final _shadowRowStream = StreamProvider<Track?>((ref) async* {
  final rowId = ref.watch(_shadowRowId).value;
  if (rowId == null) {
    yield null;
    return;
  }
  yield* ref.watch(trackRepositoryProvider).watchById(rowId);
});

/// The shadow row (real id) of the streamed track now playing, kept in sync
/// with the DB; null for a library track, a radio, or before the row exists.
/// A row left over from the previous track is dropped (the stream keeps its
/// last value while loading).
final currentShadowRowProvider = Provider<Track?>((ref) {
  final id = ref.watch(currentTrackProvider.select((t) => t.value?.id));
  final row = ref.watch(_shadowRowStream).value;
  final rowId = id == null
      ? null
      : ref.watch(onlineEntriesProvider)?.entryOf(QueueId(id))?.trackId;
  return row != null && row.id == rowId ? row : null;
});

/// Current track kept in sync with DB edits (favourite flag, title, ...).
final liveCurrentTrackProvider = StreamProvider<Track?>((ref) async* {
  final id = ref.watch(currentTrackProvider.select((t) => t.value?.id));
  if (id == null) {
    yield null;
    return;
  }
  if (!QueueId(id).isOnline) {
    yield* ref.watch(trackRepositoryProvider).watchById(id);
    return;
  }
  // A streamed entry shows its synthetic track until the preparer makes the
  // shadow row; then the row's data (lyrics and trivia appear as enrichment
  // ends) under the entry's own negative id, so the online menus and cover keep working.
  final row = ref.watch(currentShadowRowProvider);
  yield row?.copyWith(id: id) ?? ref.read(onlineEntriesProvider)?.trackOf(QueueId(id));
});
