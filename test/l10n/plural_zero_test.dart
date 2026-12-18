import 'dart:convert';
import 'dart:io';

import 'package:codecore/l10n/app_localizations_fr.dart';
import 'package:codecore/l10n/app_localizations_pt.dart';
import 'package:flutter_test/flutter_test.dart';

// fr and pt count 0 as «one» (CLDR) and gen-l10n maps `=1` to `one`: a `one{…}` with a literal
// number prints «1 …» for 0 unless the plural has its own `=0{…}`.
final _one = RegExp(r'(?<![=\w])one\{([^{}]*)\}');

void main() {
  for (final lang in ['fr', 'pt']) {
    test('$lang plurals with a literal number in one{} have =0{}', () {
      final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
      final bad = <String>[];
      arb.forEach((k, v) {
        if (k.startsWith('@') || v is! String) return;
        // Each plural block is checked on its own: split at every «, plural,».
        final parts = v.split(RegExp(r'\w+, plural, ')).skip(1);
        for (final p in parts) {
          final m = _one.firstMatch(p);
          if (m != null && RegExp(r'\d').hasMatch(m.group(1)!) && !p.contains('=0{')) bad.add(k);
        }
      });
      expect(bad, isEmpty);
    });
  }

  test('zero prints 0, one prints 1', () {
    final fr = AppLocalizationsFr(), pt = AppLocalizationsPt();
    expect(fr.summaryLibrary(0, 0), '0 dossier, 0 titre');
    expect(fr.summaryLibrary(1, 1), '1 dossier, 1 titre');
    expect(pt.summaryLibrary(0, 0), '0 pasta, 0 faixa');
    expect(pt.summaryLibrary(3, 5), '3 pastas, 5 faixas');
    expect(fr.bulkTrimResult(0, 3), '0 coupés, 3 ignorés');
    expect(pt.bulkTrimResult(0, 3), '0 cortadas, 3 ignoradas');
    expect(fr.bulkTrimResult(1, 1), '1 coupé, 1 ignoré');
  });
}
