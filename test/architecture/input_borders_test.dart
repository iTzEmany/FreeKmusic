import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// F-1604 (fase 254): the shape of a text box lives in the theme, the search pill
// in searchInputDecoration; no screen draws its own.
void main() {
  test('no OutlineInputBorder outside the theme and the search decoration', () {
    const allowed = ['app_theme.dart', 'search_input_decoration.dart'];
    final offenders = [
      for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart') &&
            !allowed.contains(f.uri.pathSegments.last) &&
            f.readAsStringSync().contains('OutlineInputBorder('))
          f.path,
    ];
    expect(offenders, isEmpty);
  });
}
