/// What goes in and out of the daylist builder.
library;

import 'dart:math';

import '../../core/artist_key.dart' show matchKey;
import '../../core/daylist/daylist_filters.dart';
import '../../core/daylist/daylist_slots.dart';
import '../../data/db/app_database.dart' show Track;
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import '../shuffle_plus/suggestion_pool.dart' show SuggestionCandidate;
import 'daylist_genres.dart' show GenreShown;

/// Songs of a full daylist, and the fewest that make one (D-473).
const kDaylistSize = 50;
const kDaylistMinTracks = 15;

/// Suggestions of the radios of [seeds]: at most [want], each only if
/// [accept] says so (it is applied before a row counts, see RadioFill.take).
typedef DaylistSuggest = Stream<SuggestionCandidate> Function(
  List<Track> seeds,
  int want,
  bool Function(SuggestionCandidate c) accept,
  bool Function(String videoId) inQueue,
);

/// BPM and year of a suggested song (each null when unknown); null when the
/// song is not found.
typedef DaylistLookup = Future<({double? bpm, int? year})?> Function(
  SuggestionCandidate c,
);

class DaylistInputs {
  DaylistInputs({
    required this.config,
    required this.now,
    required this.random,
    required this.library,
    this.sounds = const {},
    this.suggest,
    this.lookup,
    this.genresOfSuggestion,
    this.genresOf,
    this.picks = const {},
    this.recent = const [],
  });

  final DaylistConfig config;
  final DateTime Function() now;
  final Random random;
  final List<Track> library;
  /// Measured data by track id, for the slot's filters.
  final Map<int, SongSound> sounds;
  final DaylistSuggest? suggest;
  final DaylistLookup? lookup;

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

/// What the pure part of the builder works out (suitable songs, their order,
/// seeds): plain data, so it can be made in an isolate (see
/// [DaylistBuilder.planInIsolate]) and finished on the main one, where the
/// suggestions are asked.
class DaylistPlan {
  const DaylistPlan({
    required this.slotIndex,
    required this.slot,
    required this.off,
    this.seeds = const [],
    this.candidates = const [],
    this.ageOf = const {},
    this.groupsOf = const {},
    this.groups = const [],
    this.genreOf = const {},
    this.shownOf = const {},
    this.artistShown = const {},
    this.artistGenres = const {},
    this.libraryKeys = const {},
    this.spelled = const {},
  });

  final int slotIndex;
  final DaylistSlot slot;
  final bool off;

  /// Some suitable songs at random; [candidates] are all of them, in random order.
  final List<Track> seeds, candidates;

  /// By track id, only for the songs of the last daylists: the newest one
  /// holding it (0 = the previous daylist).
  final Map<int, int> ageOf;

  /// The genres each candidate can take a place for, and all of them in the
  /// order the places are given.
  final Map<int, List<String>> groupsOf;
  final List<String> groups;

  /// Tags by track, for suggestions; [shownOf] is what each song shows.
  final Map<int, List<String>> genreOf;
  final Map<int, List<GenreShown>> shownOf;
  final Map<String, Set<GenreShown>> artistShown;
  final Map<String, Set<String>> artistGenres;
  final Set<String> libraryKeys;
  final Map<String, String> spelled;

  Set<String> get avoid => {for (final g in slot.avoid) matchKey(g)};

  bool passes(Iterable<String> genres) => daylistGenreRule(slot)(genres);
}

/// The genre rule of a slot, its keys made once for a whole pass. Avoided genre: out. Else one of the preferred
/// genres; none chosen = everything (a genre-less song too).
bool Function(Iterable<String> genres) daylistGenreRule(DaylistSlot slot) {
  final prefer = {for (final g in slot.prefer) matchKey(g)};
  final avoid = {for (final g in slot.avoid) matchKey(g)};
  return (genres) => !genres.any(avoid.contains) && (prefer.isEmpty || genres.any(prefer.contains));
}
