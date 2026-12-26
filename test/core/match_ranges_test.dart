import 'package:codecore/core/text_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> marked(String text, String query) => [for (final (a, b) in matchRanges(text, query)) text.substring(a, b)];

  test('accents, case and every occurrence', () {
    expect(marked('Lùce di LUNA', 'lu'), ['Lù', 'LU']);
    expect(marked('Luce', 'xx'), isEmpty);
    expect(marked('Luce', '  '), isEmpty);
  });

  test('a letter that expands is marked whole, offsets stay on the original', () {
    expect(marked('Straße nera', 'ass'), ['aß']);
    expect(marked('Straße nera', 'nera'), ['nera']);
    expect(marked('Æon', 'e'), ['Æ']);
    expect(marked('Cafe\u0301 blu', 'cafe'), ['Cafe\u0301']);
    expect(marked('Due   parole', 'due parole'), ['Due   parole']);
    expect(marked('🎵 Luna', 'luna'), ['Luna']);
  });

  test('words apart, as the track search finds them', () {
    expect(marked('Blu di Marta', 'marta blu'), ['Blu', 'Marta']);
  });
}
