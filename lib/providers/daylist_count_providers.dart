import 'dart:async';
import 'dart:isolate';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/daylist/daylist_filters.dart' show SongSound;
import '../core/daylist/daylist_slots.dart';
import '../core/fire_and_log.dart';
import '../data/db/app_database.dart' show Track;
import '../data/repositories/genre_pick_repository.dart' show ShownGenre;
import '../services/daylist/daylist_count.dart';
import 'cache_for.dart';
import 'database_providers.dart';
import 'traits_providers.dart';

export '../services/daylist/daylist_count.dart' show CountSong, DaylistCount, DaylistCountResult;

/// The library as the editor needs it: the rows, the decades (ascending) and languages (most frequent first) in it.
typedef DaylistCountLibrary = ({List<CountSong> songs, List<int> decades, List<String> langs});

/// While writes keep coming (a measure in progress) the rows are read once in this time: a read of a large library
/// takes a while (a test overrides it).
final daylistCountSettleProvider = Provider<Duration>((_) => const Duration(seconds: 3));

/// From this many songs the rows are prepared in a worker isolate.
const _isolateFrom = 5000;

/// Apart, so that the isolate's closure holds plain data only.
Future<List<CountSong>> _prepare(
  List<Track> tracks,
  Map<int, List<String>> genresOf,
  Map<int, ShownGenre> picks,
  Map<int, SongSound> sounds,
) async {
  List<CountSong> run() => countSongs(tracks: tracks, genresOf: genresOf, picks: picks, sounds: sounds);
  return tracks.length < _isolateFrom ? run() : Isolate.run(run);
}

/// Read once and kept while something listens (the slot editor), read again after writes.
final daylistCountLibraryProvider = StreamProvider.autoDispose<DaylistCountLibrary>((ref) {
  final db = ref.watch(databaseProvider);
  final tracks = ref.watch(trackRepositoryProvider);
  final genres = ref.watch(trackGenreRepositoryProvider);
  final picks = ref.watch(genrePickRepositoryProvider);
  final traits = ref.watch(trackTraitsRepositoryProvider);
  final settle = ref.watch(daylistCountSettleProvider);
  final out = StreamController<DaylistCountLibrary>();

  Future<void> read() async {
    try {
      final rows = await tracks.musicLight();
      final tags = await genres.musicGenres();
      final shown = await picks.shownGenres();
      final sounds = await traits.allSounds();
      if (out.isClosed) return;
      final songs = await _prepare(rows, tags, shown, sounds);
      if (!out.isClosed) out.add((songs: songs, decades: countDecades(songs), langs: countLangs(songs)));
    } on Object catch (e, st) {
      AppLog.w('daylist count not read', e, st);
      if (!out.isClosed) out.addError(e, st);
    }
  }

  // One read at a time, so that an older one never arrives after a newer one; the writes of its time ask for
  // one more, not one each.
  var reading = false, again = false;
  void refresh() {
    if (out.isClosed) return;
    if (reading) {
      again = true;
      return;
    }
    reading = true;
    fireAndLog(
      read().whenComplete(() {
        reading = false;
        if (again) {
          again = false;
          refresh();
        }
      }),
      'daylist count read',
    );
  }

  refresh();
  Timer? timer;
  final writes = db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.tracks,
          db.trackGenres,
          db.trackTraitsTable,
          db.trackEnrich,
          db.genrePicks,
          db.genreRules,
        ]),
      )
      .listen((_) => timer ??= Timer(settle, () {
        timer = null;
        refresh();
      }));
  ref.onDispose(() {
    timer?.cancel();
    fireAndLog(writes.cancel(), 'daylist count writes');
    fireAndLog(out.close(), 'daylist count close');
  });
  return out.stream;
});

/// The suitable songs of a slot: a new choice is counted at once from the rows in memory.
final daylistCountProvider = Provider.autoDispose.family<AsyncValue<DaylistCountResult>, DaylistSlot>((ref, slot) {
  ref.cacheFor(kFamilyCache);
  return ref.watch(daylistCountLibraryProvider).whenData((l) => countSuitable(l.songs, slot));
});

typedef DaylistSuitableRows = List<({Track track, CountSong song})>;

/// The list rows of the suitable songs, read in one go (in chunks); a song gone meanwhile is left out.
/// Null while the count is being made.
final daylistSuitableRowsProvider = FutureProvider.autoDispose.family<DaylistSuitableRows?, DaylistSlot>((ref, slot) async {
  final count = ref.watch(daylistCountProvider(slot));
  final tracks = ref.watch(trackRepositoryProvider);
  final songs = count.value?.songs;
  if (songs == null) {
    if (count.hasError) Error.throwWithStackTrace(count.error!, count.stackTrace!);
    return null;
  }
  final byId = {for (final t in await tracks.getByIdsLight([for (final s in songs) s.id])) t.id: t};
  return [
    for (final s in songs)
      if (byId[s.id] case final track?) (track: track, song: s),
  ];
});
