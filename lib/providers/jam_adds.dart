import 'dart:async';
import 'dart:io' show File;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/online/yt_types.dart' show YtResult;
import '../data/db/app_database.dart';
import '../data/repositories/stream_key.dart';
import '../data/repositories/track_kinds.dart';
import '../services/jam/jam_host.dart';
import '../services/jam/jam_models.dart';
import '../services/jam/jam_online_adder.dart';
import '../services/jam/jam_part_feeder.dart';
import '../services/jam/jam_state.dart';
import '../services/jam/remote/jam_remote_items.dart';
import 'database_providers.dart';
import 'jam_part.dart';
import 'jam_ui_models.dart';
import '../services/stream/stream_cache.dart';

/// What the Jam's queue takes in from this device: library tracks and online results, in the
/// order of the calls. Owns the online adder and the stream of online tracks that failed.
class JamAdds {
  JamAdds(this._ref, this._ownId, this._state, this._host, this._part, this._send, this._cache, this._ready);

  /// A getter, not the Ref: a rebuilt provider gets a new Ref and the first goes unmounted.
  final Ref Function() _ref;
  final String Function() _ownId;
  final JamUiState Function() _state;
  final JamHost? Function() _host;
  final JamPart _part;
  final Future<JamError?> Function(JamCommand) _send;
  final StreamCache Function() _cache;
  final Future<File> Function(String key, YtResult r) _ready;

  final _onlineFailed = StreamController<YtResult>.broadcast();
  JamOnlineAdder? _adder;

  /// Online tracks whose download failed after [addOnline] had accepted them.
  Stream<YtResult> get onlineFailures => _onlineFailed.stream;

  /// A new state of the Jam: the adder sees which of its items arrived.
  void seen(List<JamItem> items) => _adder?.seen(items);

  /// The Jam ends: pending online adds are dropped.
  void endJam() {
    _adder?.dispose();
    _adder = null;
  }

  Future<void> close() => _onlineFailed.close();

  /// Library ids to the shared queue; a shadow row (`stream:` path, no extension) goes as an online result.
  /// Online ones count once accepted.
  Future<JamAddResult> addLibraryIds(
    List<int> ids,
    bool Function(YtResult) addOnline,
    Future<JamAddResult> Function(List<Track>) addTracks,
    bool Function() queueFull,
  ) async {
    try {
      var online = 0, full = false;
      final files = <Track>[];
      for (final t in await _ref().read(trackRepositoryProvider).getByIds(ids)) {
        final key = t.kind == kStreamKind ? keyOfStreamPath(t.path) : null;
        if (key == null) {
          files.add(t);
        } else {
          if (addOnline(streamResultOfRow(key, t))) {
            online++;
          } else if (queueFull()) {
            full = true;
          }
        }
      }
      final r = await addTracks(files);
      return (added: online + r.added, full: full || r.full);
    } on Object catch (e, st) {
      AppLog.w('jam: could not queue $ids', e, st);
      return (added: 0, full: false);
    }
  }

  /// Adds library tracks, owned by this device, to the shared queue.
  /// [keyed]: each track carries its part key (the host's seed, see [jamPartKeys]).
  Future<JamAddResult> addTracks(List<Track> tracks, {bool inherited = false, bool keyed = false}) async {
    var added = 0, full = false;
    final remote = _state().remote;
    lastNotFound = 0;
    final keys = keyed ? jamPartKeys(tracks.map((t) => t.id)) : null;
    for (final (n, t) in tracks.indexed) {
      // The rest of the seed stays in the feeder, the last seats are for hand-made adds (D-264).
      final hs = _host()?.state;
      if (keyed && hs != null && hs.mode == JamMode.together && jamQueueFull(hs, reserve: jamManualSeats)) break;
      final item = await _part.itemOfTrack(t, partKey: keys?[n], inherited: inherited, remote: remote);
      if (item == null) {
        if (remote) lastNotFound++;
        if (keys != null) _part.feeder?.forget(keys[n]); // never in the Jam: no restart point waits for it
        continue;
      }
      final err = await _send(JamCommand.add(item));
      if (err == null) added++;
      if (err == JamError.full) {
        full = true;
        break;
      }
    }
    return (added: added, full: full);
  }

  /// Tracks of the last [addTracks] a remote guest could not find online (D-240).
  int lastNotFound = 0;

  /// «Coda insieme» is full from the current track back: the reducer refuses every add (D-194).
  bool get queueFull {
    final s = (_state().isHost ? _host()?.state : null) ?? _state().jam; // the host's own state is the freshest
    return s != null && s.mode == JamMode.together && jamQueueFull(s);
  }

  /// Accepts [r] for the shared queue right away (false: no Jam). It is added when its
  /// file is ready, in the order of the calls; a failed download goes to [onlineFailures].
  bool addOnline(YtResult r) {
    if (!_state().active || queueFull) return false;
    if (_state().remote) {
      // The host downloads or streams it itself: only the video id travels (R-151).
      // A SoundCloud result has no id the reducer accepts from a remote guest.
      if (!r.indexKey.startsWith('youtube:')) return false;
      unawaited(
        _send(
          JamCommand.add(
            jamYtItem(
              ownId: _ownId(),
              vid: r.id,
              title: r.title,
              artist: displayArtist(r),
              album: r.album,
              durationMs: r.duration?.inMilliseconds ?? 0,
            ),
          ),
        ).then((err) {
          if (err != null) _onlineFailed.add(r);
        }),
      );
      return true;
    }
    (_adder ??= JamOnlineAdder(
      ownId: _ownId(),
      cache: _cache(),
      ready: _ready,
      send: _send,
      onFailed: _onlineFailed.add,
    )).add(r);
    return true;
  }
}
