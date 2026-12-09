import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier;

import '../core/app_log.dart';
import '../core/online/yt_types.dart';
import '../data/db/app_database.dart';
import '../services/audio/codecore_audio_handler.dart';
import '../services/online/net/source_cooldown.dart' show SourceCooldown;
import '../services/online/search/karaoke_filter.dart' show isKaraokeTitle;
import '../services/shuffle_plus/radio_fill.dart';
import '../services/shuffle_plus/similar_queue.dart';
import '../services/shuffle_plus/suggestion_pool.dart' show RadioSeed;

/// The similar-songs session of a Search pick (D-429, D-467): the radio that
/// keeps filling the queue after the pick. One at a time; every way of
/// starting another queue calls [stop] first.
class SimilarSession {
  SimilarSession({
    required this.handler,
    required this.inJam,
    this.libraryIdOf,
    this.libraryMatchIdOf,
    this.fill,
    this.karaokeOriginal,
    this.karaokeSwap,
    this.karaokeCooldown,
    this.onSuggested,
    this.now,
    this.schedule,
    this.retryAfter = const Duration(minutes: 1),
  });

  final CodecoreAudioHandler handler;
  final bool Function() inJam;

  /// The library track already holding a [YtResult] (a download), if any.
  final Future<int?> Function(YtResult)? libraryIdOf;

  /// The library track an online song already is (same title and artist,
  /// not a download), for the similar songs.
  final Future<int?> Function(YtResult)? libraryMatchIdOf;

  /// The radio of [RadioSeed]; null when the source is off (Jam, metered or no
  /// network, no yt-dlp, 429).
  final Future<RadioFill?> Function(RadioSeed seed)? fill;

  /// For a karaoke pick: the original song as the seed of the radio (null:
  /// not found, no session), and the karaoke video of each similar song (null:
  /// none, the song is dropped). [karaokeCooldown] pauses the video source on
  /// a 429 of the swap.
  final Future<RadioSeed?> Function(YtResult karaoke)? karaokeOriginal;
  final Future<YtResult?> Function(YtResult similar)? karaokeSwap;
  final SourceCooldown? karaokeCooldown;

  /// A suggested song entered the queue (it goes to the suggestions log).
  final void Function(YtResult r, String seedTitle)? onSuggested;

  /// Clock, timer and failure wait (tests).
  final DateTime Function()? now;
  final Timer Function(Duration, void Function())? schedule;
  final Duration retryAfter;

  /// The title of the song whose similar songs keep filling the queue; null
  /// when no such session runs.
  final title = ValueNotifier<String?>(null);

  /// True while the first block of similar songs is still being asked.
  final loading = ValueNotifier<bool>(false);

  SimilarQueue? _queue;
  int _epoch = 0;
  bool _disposed = false;

  /// Ends the session.
  void stop() {
    _epoch++;
    _queue?.close();
    _queue = null;
    _set(null);
  }

  void _set(String? t, {bool loading = false}) {
    if (_disposed) return;
    title.value = t;
    this.loading.value = loading;
  }

  void dispose() {
    if (_disposed) return;
    stop();
    _disposed = true;
    title.dispose();
    loading.dispose();
  }

  /// Fills the queue with songs similar to the pick [id] ([track] or [online])
  /// once it was started. True when similar songs came; false: only the pick
  /// plays; null: another pick or queue took over meanwhile.
  Future<bool?> run({required int id, Track? track, YtResult? online}) async {
    final epoch = _epoch; // after the start of the pick, which ended the old session
    final karaoke = online != null &&
        online.source == MediaSource.youtube &&
        isKaraokeTitle(online.title) &&
        karaokeOriginal != null &&
        karaokeSwap != null;
    var seed = track != null
        ? RadioSeed(track)
        : RadioSeed.online(online!.id, online.title);
    _set(seed.title, loading: true);
    try {
      if (karaoke) {
        final original = await karaokeOriginal!(online);
        if (epoch != _epoch) return null;
        if (original == null) {
          _set(null);
          return false;
        }
        seed = original;
        _set(seed.title, loading: true);
      }
      final radio = await fill?.call(seed);
      if (epoch != _epoch) return null;
      if (radio == null || inJam()) {
        _set(null);
        return false;
      }
      final session = _queue = SimilarQueue(
        handler: handler,
        fill: radio,
        seedId: id,
        seedVideoId: online?.id,
        register: _idOf,
        onSuggested: (r, t) => onSuggested?.call(r, t),
        onClosed: () {
          if (epoch != _epoch) return; // stopped from outside: already reset
          _queue = null;
          _set(null);
        },
        blocked: inJam,
        retryAfter: retryAfter,
        swap: karaoke ? karaokeSwap : null,
        cooldown: karaokeCooldown,
        now: now,
        schedule: schedule,
      );
      final found = await session.start();
      if (epoch != _epoch) return null;
      if (found) _set(seed.title);
      return found;
    } on Object catch (e, st) {
      AppLog.w('similar songs not queued', e, st);
      if (epoch != _epoch) return null;
      stop();
      return false;
    }
  }

  /// The queue id of a similar song: its library track (a download, or the
  /// same song by title and artist), else a new online entry.
  Future<int?> _idOf(YtResult r, String seedTitle) async {
    final lib = await libraryIdOf?.call(r) ?? await libraryMatchIdOf?.call(r);
    return lib ??
        handler.online?.register(r, seedTitle: seedTitle, suggested: true).value;
  }
}
