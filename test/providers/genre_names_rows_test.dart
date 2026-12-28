// Phase 273.7, review items: the style rows add up, translated style names, the plural, names already taken.
import 'package:codecore/l10n/genre_names.dart';
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/genre_list_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final it = l10nFor('it'), en = l10nFor('en');

  test('a chosen style under 3 songs has its row and is not counted in «Altro» too', () {
    const genre = (
      id: 'pop',
      count: 10,
      coverKey: null,
      styles: [(id: 'pop.indie', count: 5), (id: 'pop.art', count: 1)],
    );
    final rows = genreStyleRows(genre, chosen: 'pop.art');
    expect(rows, [(id: 'pop.indie', count: 5), (id: 'pop.art', count: 1), (id: kRestStyle, count: 4)]);
    expect(rows.fold<int>(0, (sum, r) => sum + r.count), genre.count);
  });

  test('styles with a name of their own are translated, the international ones are not', () {
    expect(genreLabelOf(it, 'classical.romantic'), 'Romantica');
    expect(genreLabelOf(en, 'classical.baroque'), 'Baroque');
    expect(genreLabelOf(it, 'pop.indie'), genreLabelOf(en, 'pop.indie'));
    // A rule saved with the table's own name still finds the style.
    expect(genreIdsNamed('Romantic classical'), contains('classical.romantic'));
    expect(genreIdsNamed('Romantik'), contains('classical.romantic'));
  });

  test('one song is «1 brano»', () {
    expect(it.genreStyleBar('Altro', 1, 10), 'Altro, 1 brano su 10');
    expect(it.genreStyleBar('Altro', 2, 10), 'Altro, 2 brani su 10');
  });

  test('a genre cannot take another genre\'s name, nor a style another style\'s', () {
    expect(genreNameTaken(it, 'pop', 'rock', const {}, const []), isTrue);
    expect(genreNameTaken(it, 'pop', 'Canzoni', const {'rock': 'Canzoni'}, const []), isTrue);
    expect(genreNameTaken(it, 'pop', 'Canzoni', const {}, const []), isFalse);
    expect(genreNameTaken(it, 'pop', 'Pop', const {}, const []), isFalse);
    expect(genreNameTaken(it, 'pop.art', 'Indie pop', const {}, const []), isTrue);
    expect(genreNameTaken(it, 'pop.art', 'Mio', const {}, const ['pop.u:Mio']), isTrue);
    // A style of another genre, or a genre, does not look like it in the list.
    expect(genreNameTaken(it, 'pop.art', 'Rock', const {}, const []), isFalse);
  });
}
