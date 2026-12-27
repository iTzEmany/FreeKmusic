import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 270.4: a screen takes its width from `PageFrame` (960 for lists, 1136 for grids), never a literal.
/// Forms keep their own 760/640/880.
void main() {
  test('no literal 960 or 1136 in lib/ui/screens', () {
    final literal = RegExp(r'maxWidth:[^,)]*\b(960|1136)\b');
    final bad = <String>[
      for (final f in Directory('lib/ui/screens').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart'))
          for (final line in f.readAsLinesSync())
            if (literal.hasMatch(line)) '${f.path}: ${line.trim()}',
    ];
    expect(bad, isEmpty);
  });
}
