import 'dart:async';

import '../../core/audio/queue_id.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import 'audio_backend.dart';
import 'online_entries.dart';

/// What the loading of the current entry shares between the handler, the loader and
/// the failure policy: the token that tells a stale load, the waiting flags and the stream session.
class LoadState {
  LoadState({Timer Function(Duration, void Function())? timer}) : _timer = timer ?? Timer.new;
  final Timer Function(Duration, void Function()) _timer;
  Timer? _pendingTimer;

  /// Told when [playPending] outlived its bound (the backend never said `playing` nor `paused`).
  void Function()? onPendingExpired;
  static const pendingBound = Duration(seconds: 5);

  /// Bumped by each load (and by what ends a track): a late step of an older load sees it is stale.
  int token = 0;

  /// A streamed track is being fetched: the old one is paused, the backend's
  /// events and positions are not the new track's. `play`/`pause` only set
  /// [playWhenReady] meanwhile.
  bool waitingStream = false;
  bool playWhenReady = true;

  /// A load is under way; a pause meanwhile must stick (the old track is not the one to pause).
  bool loadBusy = false, loadPaused = false;

  /// `backend.play()` was called after a load and the backend has not said `playing` yet (247.10):
  /// the stale `paused` of the load must not publish `playing: false` in between.
  bool get playPending => _playPending;
  set playPending(bool v) {
    _playPending = v;
    _pendingTimer?.cancel(); // setting it again restarts the bound
    _pendingTimer = null;
    if (v) {
      _pendingTimer = _timer(pendingBound, () {
        _pendingTimer = null;
        if (!_playPending) return;
        _playPending = false;
        onPendingExpired?.call();
      });
    }
  }

  bool _playPending = false;

  /// A newer seek or load makes the older seek's wait give way.
  int seekGen = 0;
  bool seekHold = false;

  /// Shadow row of the online entry now playing, once the preparer made it.
  int? shadowId;
  Duration? loadStartAt; // startAt of the load in flight
  bool loadSameTrack = false;

  /// The current streamed track plays from its address (not the cached file): an
  /// error there asks the preparer for a new start (R-76).
  UrlSession? url;
  bool recoverOnPlay = false, errorWhileLoading = false;

  /// The token of a start-up restore load (D-679); -1 when the last load was not one.
  int coldToken = -1;

  /// The part of the file the current load plays (null: all of it); set by the loader, read by the stream loads.
  Clip? clip;

  /// The skip that loads the next track goes backwards (Previous).
  bool skipBack = false;

  /// A play() found nothing loaded: the queue about to be restored starts playing.
  bool playOnRestore = false;

  /// Hosts (uri authority) that failed a LAN load in this queue: their entries fail at once from then on.
  final deadLanHosts = <String>{};

  /// Where a seek on a remote episode asked to go, until the player is there.
  Duration? seekTo;
  Duration lastResumeSave = Duration.zero;
  bool handlingCompleted = false;

  /// A cold restore that fails is only logged, unless a ▶ came meanwhile (D-679).
  bool isQuiet(int token) => coldToken == token && !playWhenReady;
}

/// What one load works on, from the queue entry to the start (phases of [TrackLoader.loadCurrent]).
class LoadPlan {
  LoadPlan(this.token, this.play, this.startAt, this.ended, this.sameTrack, this.cold, this.back)
    : playNow = play;
  final int token;
  final bool play, sameTrack, cold, back;
  final Duration? startAt;
  final DateTime? ended;
  late DateTime t0; // taken once the track is known
  bool playNow;
  late int id;
  late bool isOnline;
  late Track track;
  Track? libTrack;
  OnlineEntry? entry;
  RadioEntry? radio;
  LanSource? lan;
  String? streamKey;
  bool directUrl = false;
  bool baseLoaded = false;
  Duration? start;
  Clip? clip;
  late Future<void> synced;

  LoadTiming timingOf(String key, String from) => (
    token: token,
    key: key,
    from: from,
    t0: t0,
    pos0: startAt ?? Duration.zero,
    ended: ended,
  );
}

typedef LoadTiming = ({
  int token,
  String key,
  String from,
  DateTime t0,
  Duration pos0,
  DateTime? ended,
});

/// The streamed track plays from its address: what a recovery (R-76) needs.
class UrlSession {
  UrlSession(this.key, this.res, this.entry);
  final String key;
  final YtResult res;
  final QueueId? entry;
  int recoveries = 0; // after two the file is waited for
  bool recovering = false;
}
