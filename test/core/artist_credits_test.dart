import 'package:codecore/core/artist_credits.dart';
import 'package:codecore/services/online/catalog/artist_link_resolver.dart';
import 'package:codecore/services/online/search/query_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> names(String? credit, [List<String> others = const []]) =>
      LibraryCredits([...others, credit]).namesOf(credit);

  test('comma, semicolon and feat. always split', () {
    expect(names('Andrea Bocelli, Giorgia'), ['Andrea Bocelli', 'Giorgia']);
    expect(names('A; B feat. C ft D'), ['A', 'B', 'C', 'D']);
  });

  test('real names with a comma stay whole, also inside a longer credit', () {
    for (final band in [
      'Earth, Wind & Fire',
      'Tyler, The Creator',
      'Crosby, Stills & Nash',
      'Crosby, Stills, Nash & Young',
      'Emerson, Lake & Palmer',
      'Blood, Sweat & Tears',
      'Peter, Paul and Mary',
      'Peter, Paul & Mary',
    ]) {
      expect(names(band, ['Earth', 'Peter', 'Tyler']), [band]);
      expect(names('X, $band feat. Y'), ['X', band, 'Y']);
    }
  });

  test('a thousands comma is part of the name, for the list and for the links', () {
    for (final band in ['10,000 Maniacs', '1,000 Gecs']) {
      expect(names(band), [band]);
      expect(names('X, $band'), ['X', band]);
      expect(splitArtists(band).map((a) => a.name), [band]);
      expect(creditedArtists(band).map((a) => a.name), [band]);
    }
    expect(names('Blink 182, 311'), ['Blink 182', '311']);
    expect(names('Blink 182,3110'), ['Blink 182', '3110']);
  });

  test('& and / split only when a piece exists on its own', () {
    expect(names('Simon & Garfunkel'), ['Simon & Garfunkel']);
    expect(names('AC/DC'), ['AC/DC']);
    expect(names('Buddy Guy & Bonnie Raitt'), ['Buddy Guy & Bonnie Raitt']);
    expect(names('Buddy Guy & Bonnie Raitt', ['buddy guy']), ['Buddy Guy', 'Bonnie Raitt']);
    expect(names('Nick Cave & The Bad Seeds', ['Nick Cave']), ['Nick Cave & The Bad Seeds']);
    expect(names('Ray & his Orchestra', ['Ray']), ['Ray & his Orchestra']);
    expect(names('Foo/Bar', ['Foo']), ['Foo', 'Bar']);
  });

  test('a name freed by one split frees another, whatever the order', () {
    final c = LibraryCredits(['B & C', 'A & B', 'A']);
    expect(c.namesOf('B & C'), ['B', 'C']);
  });

  test('accents are kept, keys lower-case ASCII only', () {
    expect(names('Édith Piaf, Måneskin'), ['Édith Piaf', 'Måneskin']);
    expect(creditKey('  Édith PIAF '), 'Édith piaf');
  });

  test('empty, null and repeated', () {
    expect(names(null), ['']);
    expect(names('  '), ['']);
    expect(names(','), [',']);
    expect(names('Mina, mina feat. MINA'), ['Mina']);
  });
}
