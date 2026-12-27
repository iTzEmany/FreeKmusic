// What the provider passes in [DaylistInputs]: the user's non-missing library
// tracks ([library]), every play with its time ([plays], from `plays` joined
// by track id), the slots and mood table from SettingsStore, the clock, and
// [suggest]: a closure over a RadioFill (already under SuggestionGate and
// RadioGate) that calls `fill.take(want, inQueue: .., accept: ..)` for the
// given seed tracks, or null when offline. Optional: [DaylistInputs.genresOf]
// (track id -> genres, from track_genres) replaces the tag in Track.genre.
// The builder does no I/O and asks for no suggestions when the slot is off.
import 'dart:isolate';
import 'dart:math';

import '../../core/app_log.dart';
import '../../core/artist_key.dart' show artistKey, matchKey;
import '../../data/db/app_database.dart' show Track;
import '../shuffle_plus/suggestion_pool.dart'
    show SuggestionCandidate, suggestionArtistKey;
import '../../core/tags/tag_reader.dart' show splitGenres;
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import 'daylist_taste.dart';
import '../../core/daylist/daylist_slots.dart';
import '../../core/daylist/mood_table.dart';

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
/// [slotIndex] make the name: the UI joins the slot name and the genres.
/// [tooFew] (D-473): fewer than [DaylistBuilder.minTracks] songs, no daylist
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

  bool get isShort => !tooFew && items.length < DaylistBuilder.size;
}

/// What the pure part of the builder works out (ranking, seeds, candidates):
/// plain data, so it can be made in an isolate (see [DaylistBuilder.planInIsolate])
/// and finished on the main one, where the suggestions are asked.
class DaylistPlan {
  DaylistPlan._({
    required this.slotIndex,
    required this.slot,
    required this.moods,
    required this.off,
    this.seeds = const [],
    this.candidates = const [],
    this.extra = const [],
    this.genreOf = const {},
    this.artistGenres = const {},
    this.libraryKeys = const {},
    this.spelled = const {},
  });

  final int slotIndex;
  final DaylistSlot slot;
  final MoodTable moods;
  final bool off;
  final List<Track> seeds, candidates, extra;
  final Map<int, List<String>> genreOf;
  final Map<String, Set<String>> artistGenres;
  final Set<String> libraryKeys;
  final Map<String, String> spelled;

  Set<String> get avoid => {for (final g in slot.avoid) matchKey(g)};

  /// Avoided genre: out. Else the slot's taste: preferred genre or a mood of
  /// the slot (no taste set = everything). A genre-less song only passes then.
  /// [computed]: the moods of the song's style or genre; else those of [genres].
  bool passes(Iterable<String> genres, [Set<Mood>? computed]) {
    if (genres.any(avoid.contains)) return false;
    final prefer = {for (final g in slot.prefer) matchKey(g)};
    if (prefer.isEmpty && slot.moods.isEmpty) return true;
    return genres.any(prefer.contains) ||
        (computed ?? moods.moodsOfAll(genres)).any(slot.moods.contains);
  }
}

class DaylistBuilder {
  static const size = 50;
  static const minTracks = 15;
  static const _seedCount = 5;

  /// Seeds are drawn among this many top songs, so the radio is not always
  /// asked for the same five.
  static const _seedPool = 20;

  /// The draw looks at the first `_poolFactor * size` ranked songs; the rest
  /// only fills in when the pool is not enough.
  static const _poolFactor = 3;

  /// Share of the own songs that are «rediscoveries» (liked once, idle now).
  static const _rediscoveryPercent = 15;

  /// A song idle for this long (60 days: about two months) can be rediscovered.
  static const _rediscoveryIdleDays = 60;

  /// Weight factor of a song of the last daylists, by the age of the newest
  /// set holding it (0 = the previous daylist). Strongest on the newest; a flat
  /// factor would saturate once every pool song sits in some kept set.
  /// The first step is steep so that a small library (90 songs, 50 own) still
  /// reuses little more than it must.
  static const _recentPenalty = [0.002, 0.1, 0.3, 0.55, 0.8];
  static const _minGenres = 3;
  static const _maxNameGenres = 3;

  /// Genres of a tag value like «Rock; Pop»: normalized with [matchKey].
  static List<String> genresOf(String? tag) => [
    for (final g in splitGenres([tag]))
      if (matchKey(g).isNotEmpty) matchKey(g),
  ];

  static String _key(String title, String artistKey) =>
      '${matchKey(title)}|$artistKey';

  Future<DaylistResult> build(DaylistInputs inp) => finish(
    plan(
      config: inp.config,
      moods: inp.moods,
      now: inp.now(),
      random: inp.random,
      library: inp.library,
      plays: inp.plays,
      genresOf: inp.genresOf,
      picks: inp.picks,
      recent: inp.recent,
    ),
    suggest: inp.suggest,
    genresOfSuggestion: inp.genresOfSuggestion,
  );

  /// [plan] in a worker isolate: the sorting of a whole library stays off the
  /// UI thread. Only plain data goes in (the arguments are copied).
  static Future<DaylistPlan> planInIsolate({
    required DaylistConfig config,
    required MoodTable moods,
    required DateTime now,
    required int randomSeed,
    required List<Track> library,
    required List<DaylistPlay> plays,
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks = const {},
    List<Set<int>> recent = const [],
  }) => Isolate.run(
    () => plan(
      config: config,
      moods: moods,
      now: now,
      random: Random(randomSeed),
      library: library,
      plays: plays,
      genresOf: genresOf,
      picks: picks,
      recent: recent,
    ),
  );

  /// The pure part: which songs may be in the slot's daylist and in what order.
  static DaylistPlan plan({
    required DaylistConfig config,
    required MoodTable moods,
    required DateTime now,
    required Random random,
    required List<Track> library,
    required List<DaylistPlay> plays,
    Map<int, List<String>>? genresOf,
    Map<int, ShownGenre> picks = const {},
    List<Set<int>> recent = const [],
  }) {
    final slotIndex = config.slotAt(now);
    final slot = config.slots[slotIndex];
    if (!slot.enabled) {
      return DaylistPlan._(
        slotIndex: slotIndex,
        slot: slot,
        moods: moods,
        off: true,
      );
    }
    final pl = DaylistPlan._(
      slotIndex: slotIndex,
      slot: slot,
      moods: moods,
      off: false,
    );

    final genreOf = {
      for (final t in library)
        t.id: switch (genresOf?[t.id]) {
          final l? when l.isNotEmpty => [for (final g in l) matchKey(g)],
          _ => DaylistBuilder.genresOf(t.genre),
        },
    };
    final taste = {for (final t in library) t.id: tasteOf(genreOf[t.id]!, picks[t.id], moods)};
    final artistGenres = <String, Set<String>>{};
    final libraryKeys = <String>{};
    final spelled = <String, String>{};
    for (final t in library) {
      artistGenres
          .putIfAbsent(artistKey(t.artist), () => {})
          .addAll(taste[t.id]!.genres);
      libraryKeys.add(_key(t.title, artistKey(t.artist)));
      for (final g in splitGenres([t.genre])) {
        spelled.putIfAbsent(matchKey(g), () => g);
      }
    }
    final ok = [
      for (final t in library)
        if (pl.passes(taste[t.id]!.genres, taste[t.id]!.moods)) t,
    ];

    // Plays in the slot's hours, per track.
    final inSlot = <int, int>{};
    for (final p in plays) {
      if (config.slotAt(p.playedAt) == slotIndex) {
        inSlot[p.trackId] = (inSlot[p.trackId] ?? 0) + 1;
      }
    }
    // Every random key depends only on the seed and the track id (not on how
    // many songs or plays came before), so a play or a new song does not
    // reshuffle the whole daylist (D-474, unsaved daylists).
    final salt = random.nextInt(1 << 30);
    double unit(int id, int purpose) =>
        Random((salt * 31 + purpose) * 1000003 + id).nextDouble();
    final noise = {for (final t in ok) t.id: unit(t.id, 0)};
    int rank(Track a, Track b, int Function(Track) score) {
      final c = score(b).compareTo(score(a));
      return c != 0 ? c : noise[a.id]!.compareTo(noise[b.id]!);
    }

    final played = [
      for (final t in ok)
        if ((inSlot[t.id] ?? 0) > 0) t,
    ]..sort((a, b) => rank(a, b, (t) => inSlot[t.id]!));
    final hasHistory = played.isNotEmpty;
    final overall = [...ok]..sort((a, b) => rank(a, b, (t) => t.playCount));

    // Seeds: drawn among the most played here (without history, anywhere).
    final seeds = ((hasHistory ? played : overall).take(_seedPool).toList()
          ..sort((a, b) => unit(a.id, 1).compareTo(unit(b.id, 1))))
        .take(_seedCount)
        .toList();

    // Own songs: played here, then the seeds' artists and genres; without
    // history, everything the slot's taste allows.
    final seedArtists = {for (final s in seeds) artistKey(s.artist)};
    final seedGenres = {for (final s in seeds) ...genreOf[s.id]!};
    final playedIds = {for (final t in played) t.id};
    final related = [
      for (final t in overall)
        if (!playedIds.contains(t.id) &&
            (seedArtists.contains(artistKey(t.artist)) ||
                genreOf[t.id]!.any(seedGenres.contains)))
          t,
    ];

    // Weighted draw without replacement (key u^(1/w), as a
    // logarithm because it underflows with small weights; biggest first). sqrt of
    // the plays: the favourites stay likely but do not crowd out the rest.
    double penalty(int id) {
      final age = recent.indexWhere((s) => s.contains(id));
      return age < 0 ? 1 : _recentPenalty[min(age, _recentPenalty.length - 1)];
    }

    List<Track> draw(List<Track> pool, double Function(Track) weight) {
      final key = {
        for (final t in pool)
          t.id: log(1 - unit(t.id, 2)) / weight(t),
      };
      return [...pool]..sort((a, b) => key[b.id]!.compareTo(key[a.id]!));
    }

    // Rediscovery: songs of the slot's taste, played once but idle for a while.
    final cutoff = now
        .subtract(const Duration(days: _rediscoveryIdleDays))
        .millisecondsSinceEpoch;
    final idle = draw([
      for (final t in overall)
        if (t.playCount > 0 && (t.lastPlayedAt ?? cutoff) < cutoff) t,
    ], (t) => penalty(t.id));
    final idleIds = {for (final t in idle) t.id};
    double weight(Track t) =>
        sqrt((hasHistory ? inSlot[t.id] ?? 0 : t.playCount) + 1) *
        penalty(t.id);
    final base = [
      for (final t in hasHistory ? [...played, ...related] : overall)
        if (!idleIds.contains(t.id)) t,
    ];
    final poolSize = _poolFactor * size;
    final drawn = [
      ...draw(base.take(poolSize).toList(), weight),
      ...base.skip(poolSize),
    ];
    // One list for the whole daylist: a title|artist twice (idle copy and
    // base copy) keeps only its first place.
    final candidates = _distinct(_withRediscovery(drawn, idle));
    return DaylistPlan._(
      slotIndex: slotIndex,
      slot: slot,
      moods: moods,
      off: false,
      seeds: seeds,
      candidates: candidates,
      extra: _distinct(draw(overall, weight)),
      genreOf: genreOf,
      artistGenres: artistGenres,
      libraryKeys: libraryKeys,
      spelled: spelled,
    );
  }

  /// [main] with the [idle] songs spread in, so any prefix keeps the share.
  static List<Track> _withRediscovery(List<Track> main, List<Track> idle) {
    final out = <Track>[];
    var m = 0, r = 0;
    while (m < main.length || r < idle.length) {
      final i = out.length;
      final wantIdle =
          r < idle.length &&
          (m >= main.length ||
              (i + 1) * _rediscoveryPercent ~/ 100 >
                  i * _rediscoveryPercent ~/ 100);
      out.add(wantIdle ? idle[r++] : main[m++]);
    }
    return out;
  }

  /// The suggestions and the final pick, on the isolate that holds [suggest].
  Future<DaylistResult> finish(
    DaylistPlan pl, {
    DaylistSuggest? suggest,
    Iterable<String> Function(SuggestionCandidate c)? genresOfSuggestion,
  }) async {
    if (pl.off) {
      return DaylistResult(
        slotIndex: pl.slotIndex,
        items: const [],
        genres: const [],
        tooFew: true,
        off: true,
      );
    }
    final wantSuggested = (size * pl.slot.sharePercent / 100).round();
    final suggested = await _suggestions(
      pl,
      suggest,
      genresOfSuggestion,
      wantSuggested,
    );
    final own = _pickOwn(
      pl.candidates,
      pl.extra,
      pl.genreOf,
      size - suggested.length,
    );
    final items = _spread(own, suggested);
    if (items.length < minTracks) {
      return DaylistResult(
        slotIndex: pl.slotIndex,
        items: const [],
        genres: const [],
        tooFew: true,
      );
    }
    return DaylistResult(
      slotIndex: pl.slotIndex,
      items: items,
      genres: _topGenres([
        for (final t in own) ...pl.genreOf[t.id]!,
        for (final c in suggested)
          // An artist's computed genres filter, but name no daylist: only the tags do.
          ..._suggestionGenres(pl, genresOfSuggestion, c)
              .genres
              .where((g) => genresOfSuggestion != null || pl.spelled.containsKey(g)),
      ], pl.spelled),
      tooFew: false,
    );
  }

  /// [tracks] without a second copy of the same title and artist.
  static List<Track> _distinct(List<Track> tracks) {
    final seen = <String>{};
    return [
      for (final t in tracks)
        if (seen.add(_key(t.title, artistKey(t.artist)))) t,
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

  Future<List<SuggestionCandidate>> _suggestions(
    DaylistPlan pl,
    DaylistSuggest? suggest,
    Iterable<String> Function(SuggestionCandidate c)? genresOfSuggestion,
    int want,
  ) async {
    if (suggest == null || want <= 0 || pl.seeds.isEmpty) return const [];
    final avoid = pl.avoid;
    final taken = <String>{};
    final keys = <String>{};
    String keyOf(SuggestionCandidate c) =>
        _key(c.result.title, suggestionArtistKey(c.result));
    bool accept(SuggestionCandidate c) {
      final key = keyOf(c);
      if (pl.libraryKeys.contains(key) || keys.contains(key)) return false;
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
      if (ok) keys.add(key);
      return ok;
    }

    final out = <SuggestionCandidate>[];
    try {
      await for (final c in suggest(pl.seeds, want, accept, taken.contains)) {
        if (!taken.add(c.result.id)) continue;
        out.add(c);
        if (out.length >= want) break;
      }
    } on Object catch (e, st) {
      // Offline or the radio failed: the daylist is made of the user's songs.
      AppLog.w('daylist suggestions failed, own songs only', e, st);
    }
    return out;
  }

  /// [want] songs from [ranked], covering at least [_minGenres] genres when
  /// the candidates have them.
  List<Track> _pickOwn(
    List<Track> ranked,
    List<Track> extra,
    Map<int, List<String>> genreOf,
    int want,
  ) {
    final chosen = <Track>[];
    final used = <int>{};
    final genres = <String>{};
    // New genres first from the ranked songs, then from any song the slot allows.
    for (final t in [...ranked, ...extra]) {
      if (genres.length >= _minGenres || chosen.length >= want) break;
      if (used.contains(t.id)) continue;
      if (genreOf[t.id]!.any((g) => !genres.contains(g))) {
        chosen.add(t);
        used.add(t.id);
        genres.addAll(genreOf[t.id]!);
      }
    }
    for (final t in ranked) {
      if (chosen.length >= want) break;
      if (used.add(t.id)) chosen.add(t);
    }
    return chosen;
  }

  /// Suggestions evenly among the own songs.
  List<DaylistItem> _spread(List<Track> own, List<SuggestionCandidate> sug) {
    final total = own.length + sug.length;
    final items = <DaylistItem>[];
    var o = 0, s = 0;
    for (var i = 0; i < total; i++) {
      final wantSug =
          s < sug.length &&
          (o >= own.length || (i + 1) * sug.length >= (s + 1) * total);
      items.add(
        wantSug ? DaylistItem.suggested(sug[s++]) : DaylistItem.own(own[o++]),
      );
    }
    return items;
  }

  /// Up to 3 most present genres, spelled as in the library ([spelled]).
  List<String> _topGenres(List<String> all, Map<String, String> spelled) {
    final count = <String, int>{};
    for (final g in all) {
      count[g] = (count[g] ?? 0) + 1;
    }
    final top = count.keys.toList()
      ..sort((a, b) => count[b]!.compareTo(count[a]!));
    return [for (final g in top.take(_maxNameGenres)) spelled[g] ?? g];
  }
}
