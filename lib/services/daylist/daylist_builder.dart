// What the provider passes in [DaylistInputs]: the user's non-missing library
// tracks ([library]), their measured data ([sounds], needed only when the slot
// has filters), the slots from SettingsStore, the clock, and
// [suggest]: a closure over a RadioFill (already under SuggestionGate and
// RadioGate) that calls `fill.take(want, inQueue: .., accept: ..)` for the
// given seed tracks, or null when offline. Optional: [DaylistInputs.genresOf]
// (track id -> genres, from track_genres) replaces the tag in Track.genre.
// Own songs are drawn at random among the suitable ones (R-419…R-422): the
// order of the places is in docs/architettura/libreria-e-dati.md, «Estrazione».
// The builder does no I/O and asks for no suggestions when the slot is off.
import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import '../../core/app_log.dart';
import '../../core/artist_key.dart' show artistKey, matchKey;
import '../../data/db/app_database.dart' show Track;
import '../shuffle_plus/suggestion_pool.dart'
    show SuggestionCandidate, suggestionArtistKey;
import '../../core/tags/tag_reader.dart' show splitGenres;
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import 'daylist_genres.dart';
import '../../core/daylist/daylist_filters.dart';
import 'daylist_models.dart';
import 'daylist_pick.dart';
import 'daylist_taste.dart';
import '../../core/daylist/daylist_slots.dart';

export 'daylist_models.dart';

/// What the pure part of the builder works out (suitable songs, their order,
/// seeds): plain data, so it can be made in an isolate (see
/// [DaylistBuilder.planInIsolate]) and finished on the main one, where the
/// suggestions are asked.
class DaylistPlan {
  DaylistPlan._({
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

  bool passes(Iterable<String> genres) => DaylistBuilder.passes(slot, genres);
}

class DaylistBuilder {
  static const size = kDaylistSize;
  static const minTracks = kDaylistMinTracks;
  static const _seedCount = 5;

  /// The time all the checks of the suggestions may take.
  static const suggestionCheckLimit = Duration(seconds: 20);

  /// Genres of a tag value like «Rock; Pop»: normalized with [matchKey].
  static List<String> genresOf(String? tag) => [
    for (final g in splitGenres([tag]))
      if (matchKey(g).isNotEmpty) matchKey(g),
  ];

  /// Same title and artist = one song, for the draw and for the count of suitable songs.
  static String songKey(String title, String artistKey) =>
      '${matchKey(title)}|$artistKey';

  /// Avoided genre: out. Else one of the preferred genres; none chosen = everything (a genre-less song too).
  static bool passes(DaylistSlot slot, Iterable<String> genres) {
    if (slot.avoid.any((g) => genres.contains(matchKey(g)))) return false;
    return slot.prefer.isEmpty ||
        slot.prefer.any((g) => genres.contains(matchKey(g)));
  }

  /// The songs a daylist of [slot] can be made of: in the library, of its
  /// genres, passing its filters, each title and artist once.
  static List<Track> suitable({
    required DaylistSlot slot,
    required List<Track> library,
    Map<int, SongSound> sounds = const {},
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks = const {},
  }) => _suitable(slot, library, _taste(library, genresOf, picks), sounds);

  static const SongSound _unknown = (
    bpm: null,
    level: null,
    year: null,
    sung: null,
    langs: [],
  );

  /// By track id: the tags and what «preferiti» and «evitati» compare.
  static Map<int, ({List<String> tags, List<String> taste})> _taste(
    List<Track> library,
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks,
  ) => {
    for (final t in library)
      t.id: () {
        final tags = switch (genresOf?[t.id]) {
          final l? when l.isNotEmpty => [for (final g in l) matchKey(g)],
          _ => DaylistBuilder.genresOf(t.genre),
        };
        return (tags: tags, taste: tasteOf(tags, picks[t.id]));
      }(),
  };

  static List<Track> _suitable(
    DaylistSlot slot,
    List<Track> library,
    Map<int, ({List<String> tags, List<String> taste})> taste,
    Map<int, SongSound> sounds,
  ) {
    bool sounded(Track t) {
      final m = slot.filters.match(sounds[t.id] ?? _unknown);
      return !m.out && m.missing.isEmpty;
    }

    return _distinct([
      for (final t in library)
        if (!t.missing &&
            !t.ignored &&
            !t.hiddenByFolder &&
            passes(slot, taste[t.id]!.taste) &&
            sounded(t))
          t,
    ]);
  }

  Future<DaylistResult> build(DaylistInputs inp) => finish(
    plan(
      config: inp.config,
      now: inp.now(),
      random: inp.random,
      library: inp.library,
      sounds: inp.sounds,
      genresOf: inp.genresOf,
      picks: inp.picks,
      recent: inp.recent,
    ),
    suggest: inp.suggest,
    genresOfSuggestion: inp.genresOfSuggestion,
    lookup: inp.lookup,
    now: inp.now,
  );

  /// [plan] in a worker isolate: going through a whole library stays off the
  /// UI thread. Only plain data goes in (the arguments are copied).
  static Future<DaylistPlan> planInIsolate({
    required DaylistConfig config,
    required DateTime now,
    required int randomSeed,
    required List<Track> library,
    Map<int, SongSound> sounds = const {},
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks = const {},
    List<Set<int>> recent = const [],
  }) => Isolate.run(
    () => plan(
      config: config,
      now: now,
      random: Random(randomSeed),
      library: library,
      sounds: sounds,
      genresOf: genresOf,
      picks: picks,
      recent: recent,
    ),
  );

  /// The pure part: which songs may be in the slot's daylist and in what order.
  static DaylistPlan plan({
    required DaylistConfig config,
    required DateTime now,
    required Random random,
    required List<Track> library,
    Map<int, SongSound> sounds = const {},
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks = const {},
    List<Set<int>> recent = const [],
  }) {
    final slotIndex = config.slotAt(now);
    final slot = config.slots[slotIndex];
    if (!slot.enabled) {
      return DaylistPlan._(slotIndex: slotIndex, slot: slot, off: true);
    }

    final taste = _taste(library, genresOf, picks);
    final canonical = canonicalGenreKeys(picks.values);
    final shownOf = {
      for (final t in library)
        t.id: shownGenresOf(picks[t.id], taste[t.id]!.tags, canonical),
    };
    final artistShown = <String, Set<GenreShown>>{};
    final artistGenres = <String, Set<String>>{};
    final libraryKeys = <String>{};
    final spelled = <String, String>{};
    // Newest of the last daylists holding a song, whichever copy it was.
    final keyAge = <String, int>{};
    for (final t in library) {
      final artist = artistKey(t.artist);
      final key = songKey(t.title, artist);
      artistGenres.putIfAbsent(artist, () => {}).addAll(taste[t.id]!.taste);
      artistShown.putIfAbsent(artist, () => {}).addAll(shownOf[t.id]!);
      libraryKeys.add(key);
      for (final g in splitGenres([t.genre])) {
        spelled.putIfAbsent(matchKey(g), () => g);
      }
      final age = recent.indexWhere((s) => s.contains(t.id));
      if (age >= 0) keyAge[key] = min(age, keyAge[key] ?? age);
    }

    // Every random key depends only on the seed and the track id (not on how
    // many songs came before), so a new song does not reshuffle the whole
    // daylist (D-474, unsaved daylists).
    final salt = random.nextInt(1 << 30);
    double unit(int id, int purpose) =>
        Random((salt * 31 + purpose) * 1000003 + id).nextDouble();
    List<Track> shuffled(List<Track> tracks, int purpose) {
      final key = {for (final t in tracks) t.id: unit(t.id, purpose)};
      return [...tracks]..sort((a, b) => key[a.id]!.compareTo(key[b.id]!));
    }

    final candidates = shuffled(_suitable(slot, library, taste, sounds), 0);
    final prefer = {for (final g in slot.prefer) matchKey(g)};
    final groupsOf = {
      for (final t in candidates)
        t.id: prefer.isNotEmpty
            ? [
                for (final g in prefer)
                  if (taste[t.id]!.taste.contains(g)) g,
              ]
            // Songs without a genre share one.
            : shownOf[t.id]!.isEmpty
            ? const ['']
            : [for (final g in shownOf[t.id]!) g.genre],
    };
    final groups = {for (final l in groupsOf.values) ...l}.toList()
      ..sort()
      ..shuffle(Random(salt));
    return DaylistPlan._(
      slotIndex: slotIndex,
      slot: slot,
      off: false,
      seeds: shuffled(candidates, 1).take(_seedCount).toList(),
      candidates: candidates,
      ageOf: {
        if (keyAge.isNotEmpty)
          for (final t in candidates)
            t.id: ?keyAge[songKey(t.title, artistKey(t.artist))],
      },
      groupsOf: groupsOf,
      groups: groups,
      genreOf: {for (final t in library) t.id: taste[t.id]!.tags},
      shownOf: shownOf,
      artistShown: artistShown,
      artistGenres: artistGenres,
      libraryKeys: libraryKeys,
      spelled: spelled,
    );
  }

  /// The suggestions and the final pick, on the isolate that holds [suggest].
  /// [lookup] checks them against the tempo and era filters; [now] times it.
  Future<DaylistResult> finish(
    DaylistPlan pl, {
    DaylistSuggest? suggest,
    Iterable<String> Function(SuggestionCandidate c)? genresOfSuggestion,
    DaylistLookup? lookup,
    DateTime Function() now = DateTime.now,
  }) async {
    if (pl.off || pl.candidates.length < minTracks) {
      return DaylistResult(
        slotIndex: pl.slotIndex,
        items: const [],
        genres: const [],
        tooFew: true,
        off: pl.off,
      );
    }
    final wantSuggested = (size * pl.slot.sharePercent / 100).round();
    final suggested = await _suggestions(
      pl,
      suggest,
      genresOfSuggestion,
      wantSuggested,
      lookup,
      now,
    );
    final own = pickOwnSongs(pl, size - suggested.length, suggested);
    return DaylistResult(
      slotIndex: pl.slotIndex,
      items: daylistOrder(own, suggested),
      genres: [
        for (final g in daylistNameGenres([
          for (final t in own) pl.shownOf[t.id]!,
          for (final c in suggested) _shownOfSuggestion(pl, genresOfSuggestion, c),
        ]))
          pl.spelled[g] ?? g,
      ],
      tooFew: false,
    );
  }

  /// [tracks] without a second copy of the same title and artist.
  static List<Track> _distinct(List<Track> tracks) {
    final seen = <String>{};
    return [
      for (final t in tracks)
        if (seen.add(songKey(t.title, artistKey(t.artist)))) t,
    ];
  }

  /// Genres of a suggestion: the caller's, else those of the artist's songs in
  /// the library, else (new artist) those of the seed it came from; empty when
  /// all are unknown. [inherited] tells which of the last two it was.
  ({List<String> genres, bool inherited}) _suggestionGenres(
    DaylistPlan pl,
    Iterable<String> Function(SuggestionCandidate c)? own,
    SuggestionCandidate c,
  ) {
    if (own != null) {
      return (genres: [for (final g in own(c)) matchKey(g)], inherited: false);
    }
    final known = pl.artistGenres[suggestionArtistKey(c.result)];
    if (known != null) return (genres: [...known], inherited: false);
    return (
      genres: [
        for (final s in pl.seeds)
          if (s.title == c.seedTitle) ...pl.genreOf[s.id]!,
      ],
      inherited: true,
    );
  }

  /// What a suggestion shows, for the name: like [_suggestionGenres], from the shown genres.
  Iterable<GenreShown> _shownOfSuggestion(
    DaylistPlan pl,
    Iterable<String> Function(SuggestionCandidate c)? own,
    SuggestionCandidate c,
  ) {
    if (own != null) return [for (final g in own(c)) (genre: matchKey(g), style: null)];
    return pl.artistShown[suggestionArtistKey(c.result)] ??
        {
          for (final s in pl.seeds)
            if (s.title == c.seedTitle) ...pl.shownOf[s.id]!,
        };
  }

  Future<List<SuggestionCandidate>> _suggestions(
    DaylistPlan pl,
    DaylistSuggest? suggest,
    Iterable<String> Function(SuggestionCandidate c)? genresOfSuggestion,
    int want,
    DaylistLookup? lookup,
    DateTime Function() now,
  ) async {
    if (suggest == null || want <= 0 || pl.seeds.isEmpty) return const [];
    final avoid = pl.avoid;
    final taken = <String>{};
    final keys = <String>{};
    final artists = <String, int>{};
    String keyOf(SuggestionCandidate c) =>
        songKey(c.result.title, suggestionArtistKey(c.result));
    bool accept(SuggestionCandidate c) {
      final key = keyOf(c);
      final artist = suggestionArtistKey(c.result);
      if (pl.libraryKeys.contains(key) ||
          keys.contains(key) ||
          (artist.isNotEmpty && (artists[artist] ?? 0) >= daylistPerArtist)) {
        return false;
      }
      final (:genres, :inherited) = _suggestionGenres(
        pl,
        genresOfSuggestion,
        c,
      );
      final left = [
        for (final x in genres)
          if (!avoid.contains(x)) x,
      ];
      if (genres.isNotEmpty && left.isEmpty) {
        return false; // only avoided genres
      }
      // A new artist takes its seed's genres (the seed passed the slot's taste): only avoided
      // ones exclude it. Unknown genres follow a song without genre: only a slot without taste.
      final ok = inherited && genres.isNotEmpty
          ? left.length == genres.length
          : pl.passes(left);
      if (ok) {
        keys.add(key);
        artists[artist] = (artists[artist] ?? 0) + 1;
      }
      return ok;
    }

    final filters = pl.slot.filters;
    final check =
        filters.isActive(DaylistFilter.tempo) ||
            filters.isActive(DaylistFilter.era)
        ? lookup
        : null;
    // With a check, twice as many are asked: some will be refused.
    final ask = check == null ? want : want * 2;
    final out = <SuggestionCandidate>[];
    var checked = 0;
    DateTime? deadline;
    try {
      await for (final c in suggest(pl.seeds, ask, accept, taken.contains)) {
        if (!taken.add(c.result.id)) continue;
        if (check != null) {
          deadline ??= now().add(suggestionCheckLimit);
          final left = deadline.difference(now());
          if (left <= Duration.zero || ++checked > ask) break;
          try {
            final d = await check(c).timeout(left);
            if (d != null &&
                filters.match((
                  bpm: d.bpm,
                  level: null,
                  year: d.year,
                  sung: null,
                  langs: const [],
                )).out) {
              final artist = suggestionArtistKey(c.result);
              artists[artist] = (artists[artist] ?? 1) - 1;
              continue;
            }
          } on TimeoutException catch (e, st) {
            AppLog.w('daylist suggestion check over time', e, st);
            break;
          } on Object catch (e, st) {
            // Offline or a 429: in without a check.
            AppLog.w('daylist suggestion not checked', e, st);
          }
        }
        out.add(c);
        if (out.length >= want) break;
      }
    } on Object catch (e, st) {
      // Offline or the radio failed: the daylist is made of the user's songs.
      AppLog.w('daylist suggestions failed, own songs only', e, st);
    }
    return out;
  }
}
