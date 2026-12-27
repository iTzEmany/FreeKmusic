import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/import_row.dart';
import '../core/online/yt_types.dart';
import '../core/radio/radio_station.dart';
import '../services/radio/icy_title.dart';
import 'cache_for.dart';
import 'library_add_providers.dart';
import 'library_mark_providers.dart';
import 'library_providers.dart' show libraryIndexProvider;
import 'radio_providers.dart';
import 'smart_search_providers.dart' show collectionMatcherProvider;

/// From this score the first match is taken without asking: no length to compare, so title alone
/// (0.575) is not enough, title and artist (0.775) are.
const kRadioSureScore = 0.70;

/// What the search of a song heard on a radio found.
sealed class RadioFound {
  const RadioFound();
}

/// In the library already: [subject] draws its check.
class RadioAlready extends RadioFound {
  const RadioAlready(this.subject);
  final MarkSubject? subject;
}

class RadioSure extends RadioFound {
  const RadioSure(this.result);
  final YtResult result;
}

/// Doubtful title or no good match: the user picks (the list may be empty).
class RadioChoose extends RadioFound {
  const RadioChoose(this.results);
  final List<YtResult> results;
}

class RadioFailed extends RadioFound {
  const RadioFailed();
}

String radioSongKey(IcySong s) => '${s.artist}\n${s.title}'.toLowerCase();

/// The songs «+» was tapped on, by [radioSongKey]: null while searching, else what its mark stands on.
class RadioSongSaves extends Notifier<Map<String, MarkSubject?>> {
  @override
  Map<String, MarkSubject?> build() => const {};

  void remember(String key, MarkSubject subject) => state = {...state, key: subject};

  void _forget(String key) => state = {...state}..remove(key);

  /// The only request a radio song costs, made by a tap. Null: that song is already being searched.
  Future<RadioFound?> search(IcySong song) async {
    final key = radioSongKey(song);
    if (state.containsKey(key) && state[key] == null) return null;
    state = {...state, key: null};
    // autoDispose family: held while the search runs. The other two are listened to as well: an
    // unwatched provider is paused and its future would never end.
    final sub = ref.listen(collectionMatcherProvider(Object()), (_, _) {});
    final library = ref.listen(libraryIndexProvider.future, (_, _) {});
    final saved = ref.listen(savedStreamKeysProvider.future, (_, _) {});
    try {
      await library.read();
      final (track, decision) = await sub.read().candidates(
        ImportRow(index: 0, title: song.title, artists: [if (song.artist.isNotEmpty) song.artist]),
      );
      if (track != null) {
        final subject = MarkSubject.of(track);
        subject == null ? _forget(key) : remember(key, subject);
        return RadioAlready(subject);
      }
      _forget(key);
      final top = decision!.top;
      if (song.doubtful || top.isEmpty || top.first.score < kRadioSureScore) {
        return RadioChoose([for (final c in top) c.result]);
      }
      final r = top.first.result;
      await saved.read();
      // Saving it again would give «Annulla» the power to take it out.
      if (ref.read(inLibraryOfProvider)(r.id, r.source)) {
        final subject = MarkSubject.online(r);
        remember(key, subject);
        return RadioAlready(subject);
      }
      return RadioSure(r);
    } on Object catch (e, st) {
      AppLog.w('radio: song search failed', e, st);
      _forget(key);
      return const RadioFailed();
    } finally {
      sub.close();
      library.close();
      saved.close();
    }
  }
}

final radioSongSavesProvider = NotifierProvider<RadioSongSaves, Map<String, MarkSubject?>>(RadioSongSaves.new);

/// «Radio simili»: same genre and country, asked when the panel opens; the catalog keeps the
/// answer 10 minutes.
final similarRadiosProvider = FutureProvider.autoDispose.family<List<RadioStation>, ({String tag, String country, String self})>((
  ref,
  q,
) async {
  ref.cacheFor(kFamilyCache);
  final catalog = await ref.watch(radioCatalogProvider.future);
  final page = await catalog.byGenre(q.tag, countryCode: q.country.isEmpty ? null : q.country);
  return [for (final s in page.stations) if (s.id != q.self) s].take(30).toList();
}, retry: (_, _) => null);
