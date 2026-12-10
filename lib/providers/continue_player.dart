import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../data/backup/user_data.dart';
import '../data/repositories/backup_queries.dart' show trackRefFor;
import '../data/repositories/playlist_sync_repository.dart';
import '../data/repositories/stream_key.dart' show displayArtist, isStreamKey, keyOfStreamPath, streamResultOf;
import '../data/repositories/track_kinds.dart' show kMusicKind, kStreamKind, QueueId;
import '../services/audio/online_entries.dart' show LanSource;
import '../services/online/ytdlp/download_index.dart' show DownloadIndex;
import 'continue_models.dart';
import 'database_providers.dart';
import 'player_streams.dart' show audioHandlerProvider, onlineEntriesProvider, playbackPersistenceProvider;
import 'shuffle_plus_providers.dart' show networkProbeProvider;
import 'youtube_providers.dart' show downloadIndexProvider;

/// [ContinuePlayer] over the audio handler, the library and the online registry.
class HandlerContinuePlayer implements ContinuePlayer {
  HandlerContinuePlayer(this._ref);

  final Ref _ref;

  @override
  PlayerState read() {
    final h = _ref.read(audioHandlerProvider);
    return PlayerState(
      ids: [for (final q in h.queueIds) q.value],
      index: h.currentIndex < 0 ? 0 : h.currentIndex,
      position: h.playbackState.value.position,
      playing: h.isPlaying,
      userAhead: h.userAhead,
      shuffle: h.shuffleEnabled,
      repeat: h.repeatMode,
      context: h.playContext,
      volume: h.volume,
    );
  }

  @override
  Future<Map<int, TrackRef>> refsOf(List<int> ids) async {
    final out = <int, TrackRef>{};
    final online = _ref.read(onlineEntriesProvider);
    final local = <int>[];
    for (final id in ids) {
      if (!QueueId(id).isOnline) {
        local.add(id);
        continue;
      }
      final lan = online?.lanOf(QueueId(id));
      if (lan != null) {
        // Arrived over LAN: described again by the reference it came with, else by what is known of it.
        out[id] = lan.ref ?? TrackRef(title: lan.title, artist: lan.artist, durationMs: lan.durationMs);
        continue;
      }
      final r = online?.entryOf(QueueId(id))?.result; // a radio station has none
      if (r != null) {
        out[id] = TrackRef(
            streamKey: r.indexKey, title: r.title, artist: displayArtist(r), durationMs: r.duration?.inMilliseconds ?? 0);
      }
    }
    final tracks = _ref.read(trackRepositoryProvider);
    final folders = await _ref.read(folderRepositoryProvider).pathsById();
    for (final t in await tracks.getByIdsLight(local)) {
      out[t.id] = trackRefFor(t, folders);
    }
    return out;
  }

  @override
  Future<Map<int, String>> pathsOf(List<int> ids) async {
    final out = <int, String>{};
    final online = _ref.read(onlineEntriesProvider);
    DownloadIndex? index;
    try {
      index = kEnableYoutube ? await _ref.read(downloadIndexProvider.future) : null;
    } on Object catch (e, st) {
      AppLog.w('continue: download index not available, streams are not served', e, st);
    }
    // Downloaded streams: a saved stream row, or an online entry, whose video is in the download index.
    Future<void> addStream(int id, String? key) async {
      final path = key == null ? null : await index?.existingPathForKey(key);
      if (path != null) out[id] = path;
    }
    final streams = <Future<void>>[
      for (final id in ids)
        if (QueueId(id).isOnline) addStream(id, online?.entryOf(QueueId(id))?.result.indexKey),
    ];
    final rows = await _ref.read(trackRepositoryProvider).getByIdsLight([for (final i in ids) if (!QueueId(i).isOnline) i]);
    // Music files (kind 0) are served as they are; a saved stream only when downloaded; an episode never.
    for (final t in rows) {
      if (t.kind == kStreamKind) streams.add(addStream(t.id, keyOfStreamPath(t.path)));
    }
    final music = [for (final t in rows) if (t.kind == kMusicKind) t];
    final there = await Future.wait([for (final t in music) File(t.path).exists()]);
    await Future.wait(streams);
    return {for (var i = 0; i < music.length; i++) if (there[i]) music[i].id: music[i].path, ...out};
  }

  @override
  int registerLan(LanSource s) => _ref.read(onlineEntriesProvider)!.registerLan(s).value;

  @override
  void forgetLan(int id) => _ref.read(onlineEntriesProvider)?.forget(QueueId(id));

  @override
  set onLanFailed(void Function(int id)? f) => _ref.read(audioHandlerProvider).onLanFailed = f == null ? null : (id) => f(id.value);

  @override
  Future<List<ContinueTrack>> resolve(List<TrackRef> refs) async {
    final resolver = await PlaylistSyncRepository(_ref.read(databaseProvider)).resolver();
    final local = await resolveContinueRefs(refs, resolver, (ids) async => {
          for (final t in await _ref.read(trackRepositoryProvider).getByIdsLight(ids.toList())) t.id: t.durationMs,
        });
    final online = _ref.read(onlineEntriesProvider);
    // Streams need yt-dlp (not in the lite flavor) and a network.
    final canStream = kEnableYoutube && online != null && (await _ref.read(networkProbeProvider).current()).online;
    return [
      for (var i = 0; i < refs.length; i++)
        if (refs[i].streamKey case final key? when canStream && isStreamKey(key))
          ContinueOnline(online.register(streamResultOf(key,
              title: refs[i].title, artist: refs[i].artist, durationMs: refs[i].durationMs)).value)
        else if (local[i] case final id?)
          ContinueLocal(id)
        else
          const ContinueSkipped(),
    ];
  }

  @override
  Future<void> write(PlayerState s, {required bool play}) async {
    final h = _ref.read(audioHandlerProvider);
    if (s.ids.isEmpty) return h.stop();
    await h.setVolume(s.volume);
    _ref.read(playbackPersistenceProvider)?.setVolume(s.volume);
    h.setShuffleAndRepeat(shuffle: s.shuffle, repeat: s.repeat);
    h.setPlayContext(s.context?.kind, s.context?.name);
    h.forgetPlayOnRestore(); // a play() from before the start-up restore must not fire here
    // restore() sets the queue at once, then waits for the current item to load; an online one resolves its
    // stream (seconds) and must not hold the handover: the queue is ours, the item starts by itself.
    final loaded = h.restore([for (final i in s.ids) QueueId(i)], s.index, s.position, userAhead: s.userAhead).then((_) async {
      if (play) await h.play();
    });
    if (!QueueId(s.ids[s.index.clamp(0, s.ids.length - 1)]).isOnline) return loaded;
    unawaited(loaded.catchError((Object e, StackTrace st) => AppLog.w('continue: online item did not start', e, st)));
  }

  @override
  Future<void> pause() => _ref.read(audioHandlerProvider).pause();

  @override
  Future<void> play() => _ref.read(audioHandlerProvider).play();
}

