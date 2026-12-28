/// What goes in and out of the daylist builder.
library;

import 'dart:math';

import '../../core/daylist/daylist_slots.dart';
import '../../core/daylist/mood_table.dart';
import '../../data/db/app_database.dart' show Track;
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import '../shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;

/// Songs of a full daylist, and the fewest that make one (D-473).
const kDaylistSize = 50;
const kDaylistMinTracks = 15;

typedef DaylistPlay = ({int trackId, DateTime playedAt});

/// Suggestions of the radios of [seeds]: at most [want], each only if
/// [accept] says so (it is applied before a row counts, see RadioFill.take).
typedef DaylistSuggest = Stream<SuggestionCandidate> Function(
  List<Track> seeds,
  int want,
  bool Function(SuggestionCandidate c) accept,
  bool Function(String videoId) inQueue,
);

class DaylistInputs {
  DaylistInputs({
    required this.config,
    required this.moods,
    required this.now,
    required this.random,
    required this.library,
    required this.plays,
    this.suggest,
    this.genresOfSuggestion,
    this.genresOf,
    this.picks = const {},
    this.recent = const [],
  });

  final DaylistConfig config;
  final MoodTable moods;
  final DateTime Function() now;
  final Random random;
  final List<Track> library;
  final List<DaylistPlay> plays;
  final DaylistSuggest? suggest;

  /// Genres of a suggested song when the caller knows them; by default those
  /// of the library songs by the same artist (none if the artist is unknown).
  final Iterable<String> Function(SuggestionCandidate c)? genresOfSuggestion;

  /// Genres per library track id (track_genres); a track missing here or with
  /// an empty list uses its `genre` tag.
  final Map<int, List<String>>? genresOf;

  /// The computed genre and style by track id (phase 273), read with the tags.
  final Map<int, ShownGenre> picks;

  /// Own track ids of the last daylists, newest first (DaylistStore.recent).
  final List<Set<int>> recent;
}

/// One row of the daylist: a library track or a suggested song.
class DaylistItem {
  const DaylistItem.own(Track this.track) : suggestion = null;
  const DaylistItem.suggested(SuggestionCandidate this.suggestion)
    : track = null;

  final Track? track;
  final SuggestionCandidate? suggestion;
}

/// The daylist of a slot. [genres] (at most 3, most present first) and
/// [slotIndex] make the name: the UI joins the slot name and the genres. A
/// genre is `g:<genre or style id>` when computed, else the tag as spelled.
/// [tooFew] (D-473): fewer than [kDaylistMinTracks] songs, no daylist
/// ([items] is empty). [isShort]: created, but with fewer than 50 songs.
class DaylistResult {
  const DaylistResult({
    required this.slotIndex,
    required this.items,
    required this.genres,
    required this.tooFew,
    this.off = false,
  });

  final int slotIndex;
  final List<DaylistItem> items;
  final List<String> genres;
  final bool tooFew;

  /// The slot is switched off: nothing was built ([tooFew] is true too).
  final bool off;

  bool get isShort => !tooFew && items.length < kDaylistSize;
}
