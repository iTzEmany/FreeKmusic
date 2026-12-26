import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/online/yt_types.dart' show YtResult;
import '../data/playlist_ref.dart';
import '../services/online/search/merge_results.dart' show libraryMatchOf;
import '../services/shuffle_plus/shuffle_mode.dart';
import 'library_providers.dart' show libraryIndexProvider;
import 'settings_providers.dart';

export '../services/shuffle_plus/shuffle_mode.dart' show ShuffleMode;

/// The library track an online song already is by title and artist, for the
/// similar songs of a Search pick (null: none, or the index is not ready).
final libraryMatchIdProvider = Provider<Future<int?> Function(YtResult r)>((
  ref,
) {
  return (r) async =>
      libraryMatchOf(r, await ref.read(libraryIndexProvider.future))?.id;
});

/// The key of a playlist's «Casuale» (a normal one by id, or a smart one): its mode is saved in the settings.
class PlaylistShuffleKey {
  const PlaylistShuffleKey(this.id, {this.smart = false});
  final int id;
  final bool smart;

  String get storeKey => PlaylistRef(smart ? PlaylistKind.smart : PlaylistKind.normal, id).settingsKey;

  @override
  bool operator ==(Object other) =>
      other is PlaylistShuffleKey && other.id == id && other.smart == smart;
  @override
  int get hashCode => Object.hash(id, smart);
}

/// The key of a genre page's «Casuale»: its name as the genres are grouped, so a scan or a deletion keeps the mode.
/// Its control shows its own mode also while its queue plays (R-18 turns Shuffle+ off for a genre mix); the player
/// writes into it the changes the user makes meanwhile.
class GenreShuffleKey {
  GenreShuffleKey(String name) : name = name.trim().toLowerCase();
  final String name;

  @override
  bool operator ==(Object other) => other is GenreShuffleKey && other.name == name;
  @override
  int get hashCode => name.hashCode;
}

/// The mode a list page's «Casuale» control holds for the list's own next Play
/// (D-534): saved in the settings for a playlist ([PlaylistShuffleKey]), in
/// memory (off by default) for any other key.
class ListShuffle extends Notifier<ShuffleMode> {
  ListShuffle(this.key);
  final Object key;
  @override
  ShuffleMode build() {
    final k = key;
    // The Home's list is never off (D-767): shuffle until the user picks Shuffle+.
    if (k == libraryListKey) return ShuffleMode.shuffle;
    if (k is! PlaylistShuffleKey) return ShuffleMode.off;
    return ref.watch(settingsProvider.select((s) => s.playlistShuffles[k.storeKey])) ?? ShuffleMode.off;
  }

  void set(ShuffleMode m) {
    if (key == libraryListKey && m == ShuffleMode.off) m = ShuffleMode.shuffle;
    state = m;
    final k = key;
    if (k is! PlaylistShuffleKey) return;
    ref.read(settingsProvider.notifier).update((s) {
      final map = {...s.playlistShuffles};
      if (m == ShuffleMode.off) {
        map.remove(k.storeKey);
      } else {
        map[k.storeKey] = m;
      }
      return s.copyWith(playlistShuffles: map);
    });
  }
}

final listShuffleProvider =
    NotifierProvider.family<ListShuffle, ShuffleMode, Object>(ListShuffle.new);

/// The key of a list identified by its ids (a collection page).
int listKeyOf(List<int> ids) => Object.hashAll(ids);

/// The key of the whole library's list (Home, «Riproduci tutta la libreria»).
const libraryListKey = 'library';

