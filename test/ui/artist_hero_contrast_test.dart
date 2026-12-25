import 'package:codecore/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  test('the name and values of the hero keep 4.5:1 over a white and a black picture', () {
    for (final scrim in [CcOnPicture.scrim, CcOnPicture.scrimLight]) {
      for (final picture in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
        expect(_ratio(CcOnPicture.text, Color.alphaBlend(scrim, picture)), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
