import 'dart:async';
import 'dart:math';

import '../core/app_log.dart';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, listEquals;
import 'package:permission_handler/permission_handler.dart';

import '../core/platform.dart';
import '../data/play_context_kind.dart';
import '../data/repositories/track_kinds.dart';
import '../data/db/app_database.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/audio/play_queue.dart';
import '../core/radio/radio_station.dart';
import '../services/audio/playback_persistence.dart';
import '../services/online/net/source_cooldown.dart' show SourceCooldown;
import '../core/online/yt_types.dart';
import '../services/jam/jam_models.dart' show JamAddResult;
import 'player_streams.dart';
import '../services/shuffle_plus/next_shuffle_mode.dart';
import '../services/shuffle_plus/plus_allowed.dart';
import '../services/shuffle_plus/radio_fill.dart';
import '../services/shuffle_plus/suggestion_pool.dart' show RadioSeed;
import 'list_shuffle_providers.dart';
import 'similar_session.dart';

part 'play_from_search.dart';
part 'player_shuffle.dart';


/// One entry of a mixed list: a library [track] or an [online] song. A
/// [seedTitle] marks the online song as a Shuffle+ suggestion made from that
/// song (it shows «Suggerito» in the queue).
typedef MixItem = ({Track? track, YtResult? online, String? seedTitle});

class PlayerController with _PlayFromSearch, _PlayerShuffle {
  PlayerController(
    this._handler,
    this._persistence, {
    this.shufflePlus,
    this.setShufflePlus,
    this.libraryIdOf,
    this.jamActive,
    this.addToJam,
    this.jamQueueFullNow,
    this.addOnlineToJam,
    this.plusBlock,
    this.listMode,
    this.setListMode,
    this.onSuggested,
    Future<RadioFill?> Function(RadioSeed seed)? similarFill,
    Future<RadioSeed?> Function(YtResult karaoke)? karaokeOriginal,
    Future<YtResult?> Function(YtResult similar)? karaokeSwap,
    SourceCooldown? karaokeCooldown,
    Future<int?> Function(YtResult)? libraryMatchIdOf,
    DateTime Function()? similarNow,
    Timer Function(Duration, void Function())? similarSchedule,
    Duration similarRetryAfter = const Duration(minutes: 1),
    Random? random,
  }) : _random = random ?? Random() {
    _similar = SimilarSession(
      handler: _handler,
      inJam: () => inJam,
      libraryIdOf: libraryIdOf,
      libraryMatchIdOf: libraryMatchIdOf,
      fill: similarFill,
      karaokeOriginal: karaokeOriginal,
      karaokeSwap: karaokeSwap,
      karaokeCooldown: karaokeCooldown,
      onSuggested: onSuggested,
      now: similarNow,
      schedule: similarSchedule,
      retryAfter: similarRetryAfter,
    );
    _persistence?.listKey = () =>
        isPlayingList(libraryListKey) ? libraryListKey : null;
  }

  final Random _random;

  /// The Shuffle+ flag of the settings, and a way to change it.
  @override
  final bool Function()? shufflePlus;
  @override
  final void Function(bool)? setShufflePlus;

  /// The library track already holding [YtResult] (a download), if any.
  final Future<int?> Function(YtResult)? libraryIdOf;

  /// With a Jam active queueing goes to the shared queue (D-89): library ids
  /// to [addToJam], online results to [addOnlineToJam] (true = accepted).
  final bool Function()? jamActive;

  /// Returns how many of the ids got in (a full Jam refuses).
  @override
  final Future<JamAddResult> Function(List<int>)? addToJam;

  /// The shared queue refuses every add now (online adds cannot tell later).
  final bool Function()? jamQueueFullNow;
  bool get jamQueueFull => inJam && (jamQueueFullNow?.call() ?? false);
  final bool Function(YtResult)? addOnlineToJam;

  /// Why Shuffle+ is out of the cycle for [ids] (the list the button plays) or,
  /// without ids, for the current queue (null: it is in).
  @override
  final Future<ShufflePlusBlock?> Function(List<int>? ids)? plusBlock;

  /// The mode chosen on the page of the list [key] for its own next Play, and
  /// a way to change it (D-534); without them every list is «off».
  @override
  final ShuffleMode Function(Object key)? listMode;
  @override
  final void Function(Object key, ShuffleMode mode)? setListMode;

  /// The list started last through a keyed Play and the queue it made.
  Object? _listKey;
  List<int>? _listKeySource;

  /// The genre page whose queue plays, and the player's mode last seen for it.
  GenreShuffleKey? _followed;
  ShuffleMode? _seen;

  /// The player's shuffle or Shuffle+ may have changed (button, notification, MPRIS):
  /// while a genre page's queue plays, the change is that page's choice too.
  void followShuffle() {
    final key = _followed;
    if (key == null) return;
    final mode = _realMode;
    if (mode == _seen || !isPlayingList(key)) return;
    _seen = mode;
    setListMode?.call(key, mode);
  }

  /// The saved queue of the Home's list is back: its lock with it (D-767).
  /// Only for the queue that was restored: [ids] must still be the source (the
  /// user may have started another one while it loaded).
  void restoreListKey(String key, List<int> ids) {
    if (key != libraryListKey || !listEquals(_handler.sourceIds?.map((q) => q.value).toList(), ids)) return;
    _listKey = key;
    _listKeySource = _handler.sourceIds?.map((q) => q.value).toList();
  }

  /// Is the list [key] the one playing? A key is the page's own (a Play that
  /// passed it, also a row tap of a playlist page) or the hash of the list's
  /// ids ([listKeyOf]), so a row tap of the other pages counts too (D-534).
  @override
  bool isPlayingList(Object key) {
    final src = _handler.sourceIds?.map((q) => q.value).toList();
    if (src == null) return false;
    // The Home's lock survives what only shrinks or reorders its queue (a track
    // removed, the queue given back after a Jam): the same logical queue.
    if (key == libraryListKey && _listKey == key) {
      final base = _listKeySource?.toSet() ?? const <int>{};
      return src.every(base.contains);
    }
    return (_listKey == key && listEquals(src, _listKeySource)) ||
        listKeyOf(src) == key;
  }

  /// A suggested song entered the queue (it goes to the suggestions log).
  final void Function(YtResult r, String seedTitle)? onSuggested;

  /// The similar-songs session of a Search pick (D-429, D-467).
  @override
  late final SimilarSession _similar;

  /// The title of the song whose similar songs keep filling the queue; null
  /// when no such session runs.
  ValueNotifier<String?> get similarTitle => _similar.title;

  /// True while the first block of similar songs is still being asked.
  ValueNotifier<bool> get similarLoading => _similar.loading;

  @override
  bool get inJam => jamActive?.call() ?? false;

  void dispose() => _similar.dispose();

  @override
  final CodecoreAudioHandler _handler;
  final PlaybackPersistence? _persistence;
  bool _askedNotifications = false;

  /// The context of the list started last, read from the handler.
  PlayContext? get _context => playContextOf(_handler);

  /// The one way a list starts: context, notification permission, then the
  /// queue from [at]. [plus] / [shuffle] set Shuffle+ / plain shuffle once the
  /// queue is set (null: leave it), without waiting for the first track: a
  /// stream takes minutes to load, and the new queue must not be shuffled twice.
  @override
  Future<void> _start(
    List<int> ids,
    int at,
    PlayContext? context, {
    bool? plus,
    bool? shuffle,
    Object? listKey,
  }) async {
    _similar.stop();
    _followed = null; // the modes set below are this start's, not the user's
    _handler.setPlayContext(context?.kind.index, context?.name, context?.uuid);
    _requestNotificationPermissionOnce();
    final load = _handler.playQueue([for (final i in ids) QueueId(i)], at);
    _listKey = listKey;
    _listKeySource = _handler.sourceIds?.map((q) => q.value).toList();
    if (plus != null) setShufflePlus?.call(plus);
    if (shuffle != null) await setShuffle(shuffle);
    _followed = listKey is GenreShuffleKey ? listKey : null;
    _seen = _realMode;
    await load;
  }

  /// Only the ids travel to the player; it resolves tracks via the repository.
  /// In a Jam a tap queues the track in the shared queue, like a swipe (D-89).
  Future<void> playFromList(
    List<Track> snapshot,
    int index, {
    PlayContext? context,
    Object? listKey,
  }) => playMixed(
    [for (final t in snapshot) (track: t, online: null, seedTitle: null)],
    index: index,
    context: context,
    listKey: listKey,
  );

  /// The list's Play button: from a random track when shuffle is on (the
  /// queue keeps it first and shuffles the rest), else from the first.
  /// [listKey]: the Play of a list page, which applies the mode chosen on its
  /// control instead of the player's (D-534).
  Future<void> playAll(
    List<Track> snapshot, {
    PlayContext? context,
    Object? listKey,
  }) => listKey != null
      ? playMixed(
          [for (final t in snapshot) (track: t, online: null, seedTitle: null)],
          context: context,
          listKey: listKey,
        )
      : playFromList(
        snapshot,
        _handler.shuffleEnabled && snapshot.isNotEmpty
            ? _random.nextInt(snapshot.length)
            : 0,
        context: context,
      );

  /// Play of a list that mixes library tracks and online songs (a genre page):
  /// from item [index], else like [playAll] (a random item when shuffle is on,
  /// else the first). Shuffle+ goes off for a genre mix (R-18: it brings its own
  /// suggestions); other lists, online songs included, seed it. The online ones enter the queue as every streamed song does; those with a
  /// seed title as Shuffle+ suggestions. [shuffle]: sets plain shuffle on or
  /// off. In a Jam only the picked item joins the shared queue (D-89).
  Future<void> playMixed(
    List<MixItem> items, {
    int? index,
    PlayContext? context,
    bool? shuffle,
    Object? listKey,
  }) async {
    if (items.isEmpty) return;
    // An explicit [shuffle] or a row tap keeps the player's shuffle; the list
    // that plays keeps what is really applied, not an older stored mode.
    final mode = listKey == null || shuffle != null || index != null
        ? null
        : isPlayingList(listKey) && listKey is! GenreShuffleKey
        ? _realMode
        : (listMode?.call(listKey) ?? ShuffleMode.off);
    if (mode != null) shuffle = mode != ShuffleMode.off;
    final at =
        (index ??
                ((shuffle ?? _handler.shuffleEnabled)
                    ? _random.nextInt(items.length)
                    : 0))
            .clamp(0, items.length - 1);
    if (inJam) {
      final t = items[at].track, r = items[at].online;
      if (t != null) await addToJam?.call([t.id]);
      if (r != null) _onlineToJam(r);
      return;
    }
    final ids = <int>[];
    final suggested = <(YtResult, String)>[];
    try {
      for (final i in items) {
        final id =
            i.track?.id ?? (await _idOf(i.online!, seedTitle: i.seedTitle))!;
        ids.add(id);
        final seed = i.seedTitle;
        if (i.track == null && seed != null && QueueId(id).isOnline) {
          suggested.add((i.online!, seed));
        }
      }
    } on Object catch (e, st) {
      AppLog.w('mixed list not played', e, st);
      return;
    }
    await _start(
      ids,
      at,
      context,
      plus: suggested.isNotEmpty
          ? false
          : mode == null
          ? null
          : mode == ShuffleMode.plus && await plusBlock?.call(ids) == null,
      shuffle: shuffle,
      listKey: listKey,
    );
    // Logged once the list plays: a failed lookup must not spend the 30-day memory.
    for (final (r, seed) in suggested) {
      onSuggested?.call(r, seed);
    }
  }

  /// «Shuffle+ della libreria»: [ids] from a random one, shuffle on and
  /// Shuffle+ with it where the list allows it (D-137).
  Future<void> playShufflePlus(
    List<int> ids, {
    PlayContext? context,
    Object? listKey,
  }) async {
    if (ids.isEmpty || inJam) return;
    final block = await plusBlock?.call(ids);
    await _start(
      ids,
      _random.nextInt(ids.length),
      context,
      plus: block == null,
      shuffle: true,
      listKey: listKey,
    );
  }

  /// Plays the queue that ended again, from its first song, with its context;
  /// false when there is none (D-364). A failure is logged and still answers
  /// true: something was there to play, so the caller must not start another.
  Future<bool> resumeLastQueue() async {
    final ids = [for (final q in _handler.queueIds) q.value];
    if (ids.isEmpty) return false;
    if (inJam) return true; // the Jam queue is shared (D-89)
    try {
      final stations = [
        for (final i in ids) _handler.online?.radioOf(QueueId(i))?.station,
      ];
      if (stations.every((s) => s != null)) {
        await playStations(
          [for (final s in stations) s!],
          0,
          context: _context,
        );
      } else {
        await _start(
          ids,
          0,
          _context,
          listKey: isPlayingList(libraryListKey) ? libraryListKey : null,
        );
      }
    } on Object catch (e, st) {
      AppLog.w('last queue not resumed', e, st);
    }
    return true;
  }

  /// Plays a list of radio stations from [index]; next and previous move
  /// between them. Radio leaves no history and no statistics.
  Future<void> playStations(
    List<RadioStation> stations,
    int index, {
    PlayContext? context,
  }) async {
    if (stations.isEmpty) return;
    _similar.stop();
    final ctx = context ?? const PlayContext(PlayContextKind.radio);
    _handler.setPlayContext(ctx.kind.index, ctx.name);
    _requestNotificationPermissionOnce();
    await _handler.playStations(stations, index);
  }

  /// The player's «Riprova» on a streamed track still without its row.
  Future<void> retryShadow() => _handler.retryShadow();

  Future<void> togglePlayPause() => _handler.togglePlayPause();
  Future<void> pause() => _handler.pause();
  Future<void> next() => _handler.skipToNext();
  bool get hasNext => _handler.hasNext;
  Future<void> previous() => _handler.skipToPrevious();
  Future<void> seek(Duration position) => _handler.seek(position);
  Future<void> jumpToQueueIndex(int index) => _handler.skipToQueueItem(index);
  Future<void> removeFromQueue(int index) => _handler.removeFromQueue(index);
  Future<void> removeTracks(Set<int> ids) => _handler.removeTracks(ids);
  void putBackInQueue(int index, int id, {required bool user}) =>
      _handler.putBackInQueue(index, QueueId(id), user: user);
  void reorderQueue(int from, int to) {
    _handler.moveInQueue(from, to);
  }

  /// «Svuota»: see [CodecoreAudioHandler.clearUpcoming].
  QueueState? clearUpcoming() {
    _similar.stop(); // the user emptied what follows: no refill
    return _handler.clearUpcoming();
  }

  void restoreQueue(QueueState state) => _handler.restoreQueue(state);

  Future<JamAddResult?> addToQueue(int trackId) async {
    if (inJam) return addToJam?.call([trackId]);
    _handler.addToQueue(QueueId(trackId));
    return null;
  }

  /// The queue id of [r]: its library track when downloaded (D-81), else a
  /// new online entry; null without an online registry.
  /// With a [seedTitle] the entry is a Shuffle+ suggestion (badge, «mai più»).
  Future<int?> _idOf(YtResult r, {String? seedTitle}) async {
    final lib = await libraryIdOf?.call(r);
    if (lib != null) return lib;
    return _handler.online?.register(
      r,
      seedTitle: seedTitle,
      suggested: seedTitle != null,
    )?.value;
  }

  /// Plays [id] alone, with the search context (empty queue, or radio: no stations to insert among).
  Future<void> _playAlone(int id) =>
      _start([id], 0, const PlayContext(PlayContextKind.search));

  @override
  Future<int?> _idOrLog(YtResult r) async {
    int? id;
    try {
      id = await _idOf(r);
      if (id == null) AppLog.w('online play ignored: no online registry');
    } on Object catch (e, st) {
      AppLog.w('online play ignored: lookup failed for ${r.indexKey}', e, st);
    }
    if (id == null) _handler.onError(PlaybackFailure(r.title, PlaybackFailureReason.onlineUnavailable)); // the tap says why nothing plays
    return id;
  }

  /// Tap on an online result: plays it right after the current track (R-01).
  /// A library id already in the queue appears twice (accepted).
  Future<void> playOnline(YtResult r) async {
    if (inJam) return _onlineToJam(r);
    final id = await _idOrLog(r);
    if (id == null) return;
    if (_handler.queueIds.isEmpty || _handler.isRadio) return _playAlone(id);
    _requestNotificationPermissionOnce();
    // insertAt puts it past the user block; the jump then keeps the block right after it.
    final at = _handler.insertAt(_handler.currentIndex + 1, QueueId(id));
    await _handler.skipToQueueItem(at);
  }

  /// In a Jam: before any id lookup (library and negative ids mean nothing to guests); returns once accepted.
  @override
  void _onlineToJam(YtResult r) {
    if (addOnlineToJam?.call(r) != true) {
      AppLog.w('jam: ${r.indexKey} not accepted');
    }
  }

  Future<void> _appendTail = Future.value();

  /// Continuation of a list already playing (D-525): at the END of the queue, never in the
  /// user block, in call order (the id lookups of [appendOnline] would interleave otherwise).
  Future<void> _append(Future<int?> Function() id) => _appendTail = _appendTail.then((_) async {
        final n = await id();
        if (n != null) _handler.insertAt(_handler.queueIds.length, QueueId(n));
      });

  Future<void> appendTrack(int trackId) async {
    if (inJam) {
      await addToJam?.call([trackId]);
      return;
    }
    return _append(() async => trackId);
  }

  Future<void> appendOnline(YtResult r) async {
    if (inJam) return _onlineToJam(r);
    return _append(() => _idOrLog(r));
  }

  Future<void> enqueueOnline(YtResult r) async {
    if (inJam) return _onlineToJam(r);
    final id = await _idOrLog(r);
    if (id == null) return;
    if (_handler.isRadio) return _playAlone(id);
    _handler.addToQueue(QueueId(id));
  }

  Future<void> setVolume(double v) {
    _persistence?.setVolume(v);
    return _handler.setVolume(v);
  }

  @override
  Future<void> _cycle = Future<void>.value();

  void _requestNotificationPermissionOnce() {
    if (_askedNotifications || !isAndroid) return;
    _askedNotifications = true;
    // No activity (the player was started by a widget or a key): no dialog.
    unawaited(
      Permission.notification.request().then<void>(
        (_) {},
        onError: (Object e) {
          AppLog.d('notification permission not asked', e);
        },
      ),
    );
  }
}

