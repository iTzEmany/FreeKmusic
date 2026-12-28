import 'package:codecore/data/repositories/smart_playlist_repository.dart' show SmartSort;
import 'package:codecore/data/sort_spec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encode and parse: the «criterion:asc|desc» of the playlists, alpha is title', () {
    for (final key in SortKey.values) {
      for (final asc in [true, false]) {
        expect(SortSpec.parse(SortSpec(key, asc).encode()), SortSpec(key, asc));
      }
    }
    expect(SortSpec.parse('title:desc')!.encode(), 'title:desc');
    expect(SortSpec.parse('alpha'), SortSpec.title);
    expect(SortSpec.parse('alpha:desc'), const SortSpec(SortKey.title, false));
  });

  test('an unknown value is null, never an exception', () {
    for (final raw in [null, '', ':', 'bogus', 'bogus:asc', 'TITLE']) {
      expect(SortSpec.parse(raw), isNull, reason: '$raw');
    }
  });

  test('the criteria of each screen are the table of phase 261', () {
    const tracks = 'personal title artist album year added recent plays duration';
    expect({for (final s in ListScreen.values) s.name: s.keys.map((k) => k.name).join(' ')}, {
      'playlists': 'title added recent plays duration trackCount',
      'albums': 'title artist year added recent plays duration trackCount',
      'artists': 'title added recent plays duration albumCount trackCount',
      'tracks': tracks,
      'downloaded': tracks,
      'genre': tracks,
      'artistTracks': 'plays title album added',
      'favorites': '$tracks favorited',
      'followed': 'title followed',
      'genres': 'title trackCount',
      'podcasts': 'title lastEpisode toListen',
      'likedEpisodes': 'favorited title album published duration',
      'radios': 'personal title added',
    });
  });

  test('a smart playlist saved order translates into a SortSpec', () {
    expect({for (final s in SmartSort.values) s.name: s.sortSpec.encode()}, {
      'defaultOrder': 'personal:asc',
      'title': 'title:asc',
      'artist': 'artist:asc',
      'album': 'album:asc',
      'year': 'year:desc',
      'addedAt': 'added:desc',
      'duration': 'duration:desc',
      'mostPlayed': 'personal:asc',
      'random': 'personal:asc',
    });
  });
}
