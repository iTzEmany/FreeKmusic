import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _langs = ['it', 'en', 'de', 'es', 'fr', 'pt'];

Map<String, String> _values(String lang) {
  final json =
      jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map;
  return {
    for (final e in json.entries)
      if (!(e.key as String).startsWith('@') && e.value is String)
        e.key as String: e.value as String,
  };
}

void main() {
  for (final lang in _langs) {
    test('$lang: typographic apostrophes only (’, never \')', () {
      // A straight ' next to { or } is ICU quoting and stays.
      final bad = _values(lang).entries.where(
            (e) => RegExp(r"(?<![{}])'(?![{}])").hasMatch(e.value),
          );
      expect(bad.map((e) => '${e.key}: ${e.value}'), isEmpty);
    });
  }

  test('no U+2011: the bundled fonts have no glyph for it', () {
    for (final lang in _langs) {
      final bad = _values(lang).entries.where((e) => e.value.contains('\u2011'));
      expect(bad.map((e) => '$lang ${e.key}'), isEmpty);
    }
  });

  test('fr: no-break space before : ; ? ! » and after «', () {
    final bad = _values('fr').entries.where(
          (e) => RegExp(r'\S [:;?!»]|« ').hasMatch(e.value),
        );
    expect(bad.map((e) => '${e.key}: ${e.value}'), isEmpty);
  });
}
