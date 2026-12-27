import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Variants replaced by the approved glossary (D-878..D-881), per language.
/// Matched against ARB values (never keys), case-sensitive unless noted.
final _banned = <String, List<RegExp>>{
  'it': [
    RegExp(r'Vicino a te', caseSensitive: false), // the region is the user's choice: «near me»
    RegExp(r'\btol[tg]', caseSensitive: false), // Rimuovi (tolto, togli...)
    RegExp(r'\bcancell', caseSensitive: false), // Elimina / Svuota (Cancella only for text fields)
    RegExp(r'Pulisci registro'),
    RegExp(r'Svuota registro'), // «Svuota il Registro» or «Svuota suggeriti»
    RegExp(r'Esporta log'), // Esporta diagnostica
    RegExp(r'\blog\b', caseSensitive: false), // File di diagnostica
    RegExp(r'Riprendi qui'),
    RegExp(r'Centro Attività'),
    RegExp(r'Rendi visibile'),
    RegExp(r'Speaker Jam'),
    RegExp(r'\bPC\b'),
    RegExp(r'\bLAN\b'),
    RegExp(r'rete a consumo'),
    RegExp(r'\bIscri(viti|tt)', caseSensitive: false), // Segui, Già seguito
  ],
  // D-880: «track» everywhere, Shazam included.
  'en': [
    RegExp(r'Near you', caseSensitive: false), // the region is the user's choice: «near me»
    RegExp(r'\bsongs?\b', caseSensitive: false),
    RegExp(r'Resume here'), // Continue here
    RegExp(r'subscri', caseSensitive: false), // Follow
    RegExp(r'Clear history', caseSensitive: false), // the suggestions are «Clear suggestions»
  ],
  // de/es/fr/pt: only «follow» is pinned; the other bans per language are a recorded follow-up.
  'de': [RegExp(r'In deiner Nähe', caseSensitive: false), RegExp(r'abonn', caseSensitive: false)],
  'es': [RegExp(r'Cerca de ti', caseSensitive: false), RegExp(r'suscri', caseSensitive: false)],
  'fr': [RegExp(r'Près de (chez )?(vous|toi)\b', caseSensitive: false), RegExp(r'abonn', caseSensitive: false)],
  'pt': [RegExp(r'Perto de (você|ti)\b', caseSensitive: false), RegExp(r'subscr', caseSensitive: false)],
};

/// key -> reason, per language. May only shrink.
const _exceptions = <String, Map<String, String>>{
  'it': {
    'clearSearch': 'clears a text field',
  },
  'en': {
    'historyClear': 'the listening history, not the suggestions',
  },
  'de': {},
  'es': {},
  'fr': {},
  'pt': {},
};

void main() {
  for (final lang in _banned.keys) {
    test('no banned glossary variants in $lang', () {
      final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
          as Map<String, dynamic>;
      final allowed = _exceptions[lang]!;
      final violations = <String>[];
      final usedExceptions = <String>{};
      for (final e in arb.entries) {
        final v = e.value;
        if (e.key.startsWith('@') || v is! String) continue;
        // The search synonyms are what users type, not UI text: «PC», «computer», «song» are fine.
        if (e.key.startsWith('settingsKw')) continue;
        for (final re in _banned[lang]!) {
          if (!re.hasMatch(v)) continue;
          if (allowed.containsKey(e.key)) {
            usedExceptions.add(e.key);
          } else {
            violations.add('${e.key}: «$v» matches /${re.pattern}/');
          }
        }
      }
      final stale = allowed.keys.toSet().difference(usedExceptions);
      expect(stale, isEmpty, reason: 'stale exceptions in $lang: $stale');
      expect(violations, isEmpty,
          reason: '${violations.length} violations in $lang:\n'
              '${violations.join('\n')}');
    });
  }
}
