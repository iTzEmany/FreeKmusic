import 'package:codecore/l10n/l10n_for.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('«end for everyone» with no guest does not count zero of them', () {
    for (final lang in ['it', 'en', 'de', 'es', 'fr', 'pt']) {
      final none = l10nFor(lang).jamEndConfirmBody(0);
      expect(none, isNot(contains('0')), reason: lang);
      expect(none, isNot(l10nFor(lang).jamEndConfirmBody(2)), reason: lang);
    }
  });
}
