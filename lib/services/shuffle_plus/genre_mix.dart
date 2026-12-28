import 'dart:math';

import '../../core/app_log.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/genre_pick_repository.dart' show ShownGenre;
import '../../data/library/track_matcher.dart' show LibraryIndex;
import '../online/ytdlp/download_index.dart';
import '../../core/online/yt_types.dart';
import '../online/catalog/ytm_radio_parser.dart';
import 'radio_fill.dart';
import 'radio_gate.dart';
import 'seed_resolver.dart';
import 'suggestion_gate.dart';
import 'suggestion_log.dart';
import 'suggestion_pool.dart';

/// Why a genre page shows the library only (D-380).
enum GenreMixOff { jam, metered, offline, noTool, rateLimited }

/// A suggested song and the library song it came from.
typedef MixSuggestion = ({YtResult result, String seedTitle});

/// The online songs of a genre mix: [suggested] are ready, [incoming] still
/// on their way (skeleton rows); [off] says why there are none.
class GenreMixState {
  const GenreMixState({this.suggested = const [], this.incoming = 0, this.off});

  static const none = GenreMixState();

  final List<MixSuggestion> suggested;
  final int incoming;
  final GenreMixOff? off;
}

/// A row of the mix: a library track, a suggested song, or the placeholder of
/// one still on its way (both null).
typedef MixRow<T> = ({T? track, MixSuggestion? suggestion});

/// The library [tracks] with one online slot after every [genreMixEvery]: the
/// suggestions that have arrived, then placeholders for those on their way.
List<MixRow<T>> interleave<T>(List<T> tracks, GenreMixState mix) {
  final slots = mix.suggested.length + mix.incoming;
  final rows = <MixRow<T>>[];
  var k = 0;
  for (var i = 0; i < tracks.length; i++) {
    rows.add((track: tracks[i], suggestion: null));
    if ((i + 1) % genreMixEvery == 0 && k < slots) {
      rows.add((
        track: null,
        suggestion: k < mix.suggested.length ? mix.suggested[k] : null,
      ));
      k++;
    }
  }
  return rows;
}

/// One online song every [genreMixEvery] library songs.
const genreMixEvery = 2;

/// Most suggestions of a page: the radio is asked a few times, not per row.
const genreMixMax = 9;

/// Radio and search requests at most; the [RadioGate] still allows one radio
/// request a minute and none while it is tripped.
const _maxRequests = 4;

/// Suggestions for the genre page, the way Shuffle+ makes them (seeds from
/// the genre's songs, their radios, the same pool rules) but outside the
/// queue: emits [GenreMixState.incoming] first, then each song as it is found.
/// A failure keeps what was found and stops (it goes to `AppLog`).
/// [unwatched]: null while someone watches; else completes when someone does
/// again, and nothing is asked meanwhile.
Stream<GenreMixState> genreMix({
  required List<Track> tracks,
  required Future<GenreMixOff?> Function() offReason,
  required SeedResolver resolver,
  required Future<RadioPage> Function(String videoId, {String? continuation})
  radioPage,
  required SuggestionLog log,
  required SuggestionGate filter,
  required RadioGate gate,
  required Future<bool Function(YtResult r)> Function() loadInLibrary,
  bool Function()? cancelled,
  Future<void>? Function()? unwatched,
  bool Function(SuggestionCandidate c)? accept,
  Random? random,
  SuggestionPool? pool,
  Future<Map<int, ShownGenre>> Function(List<int> ids)? loadGenres,
}) async* {
  final want = min(genreMixMax, tracks.length ~/ genreMixEvery);
  if (want == 0) {
    yield const GenreMixState(); // an answer: too few songs to suggest from
    return;
  }
  GenreMixOff? off;
  try {
    off = await offReason();
  } on Object catch (e, st) {
    // Not silent: an error here would end the stream before the first state and the page would show nothing.
    AppLog.w('genre mix off reason failed', e, st);
    off = GenreMixOff.offline;
  }
  if (off != null) {
    yield GenreMixState(off: off);
    return;
  }
  yield GenreMixState(incoming: want);
  final found = <MixSuggestion>[];
  GenreMixOff? stopped;
  var asked = 0;
  try {
    await log.load();
    await filter.load();
    var genres = const <int, ShownGenre>{};
    try {
      genres = await loadGenres?.call([for (final t in tracks) t.id]) ?? const {};
    } on Object catch (e, st) {
      AppLog.w('genre mix genres not read, seeds by tag', e, st);
    }
    final fill = RadioFill(
      seeds: [
        for (final t in chooseSeeds(tracks, random: random, genres: genres)) RadioSeed(t),
      ],
      resolver: resolver,
      radioPage: (id, {continuation}) {
        asked++;
        return radioPage(id, continuation: continuation);
      },
      log: log,
      filter: filter,
      gate: gate,
      inLibrary: await loadInLibrary(),
      pool: pool,
    );
    while (true) {
      await for (final c in fill.take(
        want - found.length,
        inQueue: (id) => found.any((s) => s.result.id == id),
        cancelled: () => (cancelled?.call() ?? false) || unwatched?.call() != null,
        maxRequests: max(0, _maxRequests - asked),
        accept: accept,
      )) {
        found.add((result: c.result, seedTitle: c.seedTitle));
        yield GenreMixState(
          suggested: List.of(found),
          incoming: want - found.length,
        );
      }
      final back = unwatched?.call();
      if (back == null || found.length >= want) break;
      await back;
      if (cancelled?.call() ?? false) break;
    }
  } on YtException catch (e, st) {
    AppLog.w('genre mix stopped', e, st);
    if (e.kind == YtErrorKind.rateLimited) {
      gate.trip();
      stopped = GenreMixOff.rateLimited;
    } else if (found.isEmpty) {
      stopped = GenreMixOff.offline; // failed, not «nothing found»
    }
  } on Object catch (e, st) {
    AppLog.w('genre mix stopped', e, st);
    if (found.isEmpty) stopped = GenreMixOff.offline;
  }
  yield GenreMixState(suggested: List.of(found), off: stopped);
}

/// [genreMix] for a genre page, from what the providers hold: the library
/// songs of the genre, the downloads and the library index (read only once
/// the radio is going to be asked).
Stream<GenreMixState> genreMixOf({
  required Future<List<Track>> tracks,
  required Future<SeedResolver> resolver,
  required Future<DownloadIndex> downloads,
  required Future<RadioPage> Function(String videoId, {String? continuation})
  radioPage,
  required SuggestionLog log,
  required SuggestionGate filter,
  required RadioGate gate,
  required Future<GenreMixOff?> Function() offReason,
  required Future<LibraryIndex> Function() library,
  required bool Function() cancelled,
  Future<void>? Function()? unwatched,
  bool Function(SuggestionCandidate c)? accept,
  Future<Map<int, ShownGenre>> Function(List<int> ids)? loadGenres,
}) async* {
  final List<Track> list;
  final DownloadIndex index;
  final SeedResolver seeds;
  try {
    list = await tracks;
    if (list.length < genreMixEvery) {
      yield const GenreMixState();
      return;
    }
    index = await downloads;
    seeds = await resolver;
  } on Object catch (e, st) {
    // Same as in [genreMix]: a failed dependency ends in a stop text, not in nothing.
    AppLog.w('genre mix could not start', e, st);
    yield const GenreMixState(off: GenreMixOff.offline);
    return;
  }
  yield* genreMix(
    tracks: list,
    resolver: seeds,
    radioPage: radioPage,
    log: log,
    filter: filter,
    gate: gate,
    cancelled: cancelled,
    unwatched: unwatched,
    accept: accept,
    loadGenres: loadGenres,
    offReason: offReason,
    loadInLibrary: () async =>
        inLibraryTest(hasDownload: index.contains, library: await library()),
  );
}
