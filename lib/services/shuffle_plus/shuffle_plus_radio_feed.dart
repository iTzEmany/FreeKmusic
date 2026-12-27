part of 'shuffle_plus_controller.dart';

/// The radio side of the engine: seeds, one request at a time, pages into the pool.
class _RadioFeed {
  _RadioFeed(this._c);

  final ShufflePlusController _c;

  /// One radio request, at most once a minute, for the next seed that has no
  /// page yet (or the next page of one that ran dry).
  Future<void> fill() async {
    final src = _c._source;
    final next = _c.gate.nextAsk;
    if (next != null) {
      _c._retryAt = next;
      _c._wakeAt(next);
      return;
    }
    try {
      // Cached by whoever provides it (`libraryIndexProvider`).
      _c._library = await _c.loadLibrary();
      if (_c._changedSince(src)) return;
      if (_c._seeds.isEmpty || _c._suggestedWithSeeds >= ShufflePlusController.seedsLifetime) newSeeds();
      var searches = 0;
      for (final seed in _c._seeds) {
        if (seed.dead) continue;
        if (!seed.needsPage(_c.pool)) continue;
        if (seed.videoId == null) {
          if (searches >= 3) break;
          searches++;
          seed.videoId = await _c.resolver.resolve(
            seed.track,
            searchOnly: seed.searchOnly,
          );
          if (_c._changedSince(src)) return;
          if (seed.videoId == null) {
            seed.dead = true;
            continue;
          }
        }
        await askPage(seed, src);
        return;
      }
      // Every seed is dry or unknown: other seeds next time.
      _c._seeds = [];
      _c._retryAt = _c._now().add(ShufflePlusController.retryAfterError);
      _c._wakeAt(_c._retryAt!);
    } on YtException catch (e) {
      onError(e);
    }
  }

  /// Asks the radio for the page of [seed] (its id is known) and pools it.
  Future<void> askPage(RadioSeed seed, List<int>? src) async {
    _c.gate.asked();
    final page = await _c.radio.page(
      seed.videoId!,
      continuation: seed.fetched ? _c.pool.continuationOf(seed.key) : null,
    );
    if (_c._changedSince(src)) return;
    final hasSong = page.items.any(
      (i) => i.isSeed && i.kind == RadioKind.song,
    );
    if (!seed.fetched && !hasSong && !seed.searchOnly && seed.source != null) {
      // The id was a video clip's: look the song up and ask again later.
      seed.searchOnly = true;
      seed.videoId = null;
      _c._retryAt =
          _c.gate.nextAsk ?? _c._now(); // null: a slow request outlasted the gap
      _c._wakeAt(_c._retryAt!);
      return;
    }
    seed.fetched = true;
    _c.pool.addPage(seed.key, seed.title, page);
  }

  void onError(YtException e) {
    if (e.kind == YtErrorKind.rateLimited) {
      _c.gate.trip();
      _c._wakeAt(_c.gate.pausedUntil!);
      if (!_c._rateNoticeShown) {
        _c._rateNoticeShown = true;
        _c._notices.add(ShufflePlusNotice.rateLimited);
      }
    } else {
      AppLog.w('shuffle+ request failed: $e');
      _c._retryAt = _c._now().add(ShufflePlusController.retryAfterError);
      _c._wakeAt(_c._retryAt!);
    }
  }

  void newSeeds() {
    _c.pool.clear();
    _c._suggestedWithSeeds = 0;
    _c._seeds = chooseMixedSeeds(
      _c._sourceTracks,
      sourceOnline(_c._source!, _c.online),
      random: _c._random,
      genres: _c._sourceGenres,
    );
  }
}
