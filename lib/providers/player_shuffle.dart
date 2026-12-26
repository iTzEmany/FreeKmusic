part of 'player_controller.dart';

/// The shuffle button and its cycles (Shuffle+ and the lists' «Casuale»).
mixin _PlayerShuffle {
  CodecoreAudioHandler get _handler;
  bool Function()? get shufflePlus;
  void Function(bool)? get setShufflePlus;
  Future<ShufflePlusBlock?> Function(List<int>? ids)? get plusBlock;
  ShuffleMode Function(Object key)? get listMode;
  void Function(Object key, ShuffleMode mode)? get setListMode;
  bool isPlayingList(Object key);
  Future<void> get _cycle;
  set _cycle(Future<void> v);

  /// The shuffle button of a list: on or off, never starts playback.
  /// The system's Shuffle property (MPRIS): the buttons' rule, so a turn-off
  /// on the Home queue is refused (D-767).
  Future<void> setShuffleFromSystem(bool on) async {
    if (on != _handler.shuffleEnabled) await toggleShuffle();
  }

  /// Never off on the Home queue (D-767): a turn-off request keeps Shuffle.
  Future<void> toggleShuffle() async {
    final cur = _realMode;
    final next = nextShuffleMode(
      cur,
      plusAllowed: false,
      neverOff: isPlayingList(libraryListKey),
    );
    if (next == ShuffleMode.off || cur == ShuffleMode.plus) {
      setShufflePlus?.call(false);
    }
    if ((next == ShuffleMode.off) != (cur == ShuffleMode.off)) {
      await setShuffle(next != ShuffleMode.off);
    }
  }

  /// The «Casuale» control of the list page [key] (D-534): the list playing
  /// takes it like the player's button; any other list only changes the mode
  /// its next Play applies. [plus] false: off and shuffle only (online lists).
  Future<ShufflePlusBlock?> cycleListShuffle(
    Object key, {
    List<int>? ids,
    bool plus = true,
  }) {
    // Serialized like [cycleShuffle]: a second tap reads what the first left.
    final run = _cycle.then((_) => _cycleList(key, ids, plus));
    _cycle = run.then<void>(
      (_) {},
      onError: (Object e) {
        AppLog.w('list shuffle cycle failed', e);
      },
    );
    return run;
  }

  ShuffleMode get _realMode => !_handler.shuffleEnabled
      ? ShuffleMode.off
      : (shufflePlus?.call() ?? false)
      ? ShuffleMode.plus
      : ShuffleMode.shuffle;

  Future<ShufflePlusBlock?> _cycleList(
    Object key,
    List<int>? ids,
    bool plus,
  ) async {
    final locked = key == libraryListKey;
    if (isPlayingList(key)) {
      ShufflePlusBlock? block;
      if (key is GenreShuffleKey) {
        // From what its control shows, which may not be what the player does.
        block = await _cycleShuffle(ids, from: listMode?.call(key));
      } else if (plus) {
        block = await _cycleShuffle(ids);
      } else {
        await toggleShuffle();
      }
      setListMode?.call(key, _realMode);
      return block;
    }
    final mode = listMode?.call(key) ?? ShuffleMode.off;
    final block = mode == ShuffleMode.shuffle && plus
        ? await plusBlock?.call(ids)
        : null;
    final next = nextShuffleMode(
      mode,
      plusAllowed: plus && block == null,
      neverOff: locked,
    );
    setListMode?.call(key, next);
    return block;
  }

  /// The shuffle button: off, shuffle, Shuffle+, off. Returns why it skipped
  /// Shuffle+ (then: off, shuffle, off), else null.
  /// [ids]: the list this button plays (D-137); null: the current queue.
  Future<ShufflePlusBlock?> cycleShuffle({List<int>? ids}) {
    // Serialized: a second tap reads the state the first one left.
    final run = _cycle.then((_) => _cycleShuffle(ids));
    _cycle = run.then<void>(
      (_) {},
      onError: (Object e) {
        AppLog.w('shuffle cycle failed', e);
      },
    );
    return run;
  }

  Future<ShufflePlusBlock?> _cycleShuffle(List<int>? ids, {ShuffleMode? from}) async {
    final cur = from ?? _realMode;
    final block = cur == ShuffleMode.shuffle ? await plusBlock?.call(ids) : null;
    final next = nextShuffleMode(
      cur,
      plusAllowed: block == null,
      neverOff: isPlayingList(libraryListKey),
    );
    setShufflePlus?.call(next == ShuffleMode.plus);
    if ((next != ShuffleMode.off) != _handler.shuffleEnabled) {
      await setShuffle(next != ShuffleMode.off);
    }
    return block; // null when a stored plus goes off: no skip
  }

  Future<void> setShuffle(bool on) => _handler.setShuffleMode(
    on ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
  );

  Future<void> cycleRepeat() =>
      _handler.setRepeatMode(switch (_handler.repeatMode) {
        PlayRepeat.off => AudioServiceRepeatMode.all,
        PlayRepeat.all => AudioServiceRepeatMode.one,
        PlayRepeat.one => AudioServiceRepeatMode.none,
      });
}
