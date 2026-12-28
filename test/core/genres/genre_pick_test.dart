import 'package:codecore/core/genres/genre_pick.dart';
import 'package:flutter_test/flutter_test.dart';

GenreLabel _file(String n) => GenreLabel(n, GenreSource.file, GenreLevel.file);
GenreLabel _artist(String n, [int votes = 1]) => GenreLabel(n, GenreSource.musicbrainz, GenreLevel.artist, votes);
GenreLabel _album(String n, [GenreSource s = GenreSource.discogs]) => GenreLabel(n, s, GenreLevel.album);
GenreLabel _song(String n, [int votes = 1, GenreSource s = GenreSource.musicbrainz]) =>
    GenreLabel(n, s, GenreLevel.song, votes);

(String?, String?) _pick(List<GenreLabel> l, {bool hand = false}) {
  final p = pickGenre(l, handEdited: hand);
  return (p.genre, p.style);
}

void main() {
  test('nothing and words that are no genre give nothing; an unknown label gives «other»', () {
    expect(_pick([]), (null, null));
    expect(_pick([_file('Italiano'), _file('Worldwide'), _file('2000s')]), (null, null));
    expect(_pick([_file('Musica da camera dei nonni')]), ('other', null));
    expect(_pick([_file('Qualcosa'), _file('Jazz')]), ('jazz', null));
  });

  test('a specific style beats a generic genre of the same song', () {
    expect(_pick([_file('Pop'), _file('Trap')]), ('hiphop', 'hiphop.trap'));
    expect(_pick([_file('Rock'), _file('Trap')]), ('hiphop', 'hiphop.trap'));
    expect(_pick([_file('Pop'), _file('Indie pop')]), ('pop', 'pop.indie'));
  });

  test('«Pop» in the file gives way to the artist', () {
    expect(_pick([_file('Pop'), _artist('trap', 5), _artist('pop', 1)]), ('hiphop', 'hiphop.trap'));
    expect(_pick([_file('Pop'), _artist('pop', 5), _artist('trap', 1)]), ('pop', null));
    expect(_pick([_file('Pop')]), ('pop', null));
    expect(_pick([_file('Pop'), _artist('mai sentito', 3)]), ('pop', null));
  });

  test('«Musica italiana» is as vague as «Pop»', () {
    expect(_pick([_file('Musica italiana'), _artist('trap', 3)]), ('hiphop', 'hiphop.trap'));
    expect(_pick([_file('Musica italiana')]), ('italian', null));
  });

  test('the artist never covers what the song or the album say, it only adds a style inside', () {
    expect(_pick([_file('Rock'), _artist('trap', 9)]), ('rock', null));
    expect(_pick([_file('Rock'), _artist('grunge', 2), _artist('trap', 9)]), ('rock', 'rock.grunge'));
    expect(_pick([_album('Techno'), _artist('jazz', 9)]), ('electronic', 'electronic.techno'));
    expect(_pick([_artist('indie pop', 2)]), ('pop', 'pop.indie'));
  });

  test('contradictory sources: the song and the file count more than the album', () {
    expect(_pick([_file('Rock'), _album('Synth-pop')]), ('rock', null));
    expect(_pick([_file('Metal'), _album('Synth-pop', GenreSource.musicbrainz)]), ('metal', null));
    expect(_pick([_file('Dance'), _album('House')]), ('electronic', 'electronic.house'));
    expect(_pick([_file('Rock'), _song('grunge')]), ('rock', 'rock.grunge'));
  });

  test('an album with several styles: the most voted, then the written order', () {
    expect(_pick([_album('House'), _album('Techno'), _album('Techno', GenreSource.musicbrainz)]),
        ('electronic', 'electronic.techno'));
    expect(_pick([_album('Techno'), _album('House')]), ('electronic', 'electronic.house'));
    expect(_pick([_album('House'), _album('Techno')]), ('electronic', 'electronic.house'));
    // Downvoted tags do not count.
    expect(_pick([_song('trap', 0), _song('jazz', 1)]), ('jazz', null));
  });

  test('a hand-edited file genre stays; a style inside it may still be added', () {
    expect(_pick([_file('Rock'), _song('trap', 3)], hand: true), ('rock', null));
    expect(_pick([_file('Rock'), _song('grunge', 3)], hand: true), ('rock', 'rock.grunge'));
    expect(_pick([_file('Pop'), _song('trap', 3)], hand: true), ('hiphop', 'hiphop.trap'));
  });

  test('the deciding label and the order of the input', () {
    final labels = [_file('Pop'), _song('indie pop', 2), _album('Trap')];
    final a = pickGenre(labels), b = pickGenre(labels.reversed);
    expect((a.genre, a.style, a.label?.name), (b.genre, b.style, b.label?.name));
    expect(a.label?.name, 'indie pop');
  });

  test('merges: chains, styles moving genre, no loops, no genre inside a style', () {
    const into = {'soundtrack': 'classical', 'classical': 'jazz', 'hiphop.drill': 'hiphop.trap', 'rnb.funk': 'pop'};
    expect(mergedGenre('soundtrack', null, into), (genre: 'jazz', style: null));
    expect(mergedGenre('soundtrack', 'soundtrack.anime', into), (genre: 'jazz', style: 'soundtrack.anime'));
    expect(mergedGenre('hiphop', 'hiphop.drill', into), (genre: 'hiphop', style: 'hiphop.trap'));
    expect(mergedGenre('rnb', 'rnb.funk', into), (genre: 'pop', style: null));
    expect(mergedGenre(null, null, into), isNull);
    expect(canMergeGenre('jazz', 'soundtrack', into), isFalse);
    expect(canMergeGenre('jazz', 'jazz', into), isFalse);
    expect(canMergeGenre('jazz', 'hiphop.trap', into), isFalse);
    expect(canMergeGenre('hiphop.trap', 'hiphop.drill', into), isFalse);
    expect(canMergeGenre('hiphop.trap', 'pop', into), isTrue);
  });
}
