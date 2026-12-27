import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _langs = ['it', 'en', 'de', 'es', 'fr', 'pt'];

/// Keys that are status or token labels, not messages: no action fits.
const _labels = {
  'creditsRefreshFailed': 'title of an error state that has its help line and «Riprova»',
  'offerFailed': 'status chip of a transfer offer',
  'importStatusFailed': 'status chip of an import row',
  'tokenError': 'name of the error colour in the theme editor',
  'logBackupFailed': 'line of the activity log (past event, not a message)',
  'logBgFailed': 'line of the activity log (past event, not a message)',
  'logDlFailed': 'line of the activity log (past event, not a message)',
  'logStateFailed': 'outcome word of a Registro line',
  'logImportFailed': 'line of the activity log (past event, not a message)',
  'logPlayFailed': 'line of the activity log (past event, not a message)',
  'logScanFailed': 'line of the activity log (past event, not a message)',
  'logSecondOpinionFailed': 'line of the activity log (past event, not a message)',
  'logTaskFailed': 'line of the activity log (past event, not a message)',
  'logTransferFailed': 'line of the activity log (past event, not a message)',
  'moveReasonWriteFailed': 'reason fragment appended to another message',
  'tagReasonIoError': 'reason fragment appended to another message',
  'importNoteDownloadFailed': 'note label in an import row',
  'scanFailed': 'the cause comes in the {error} placeholder',
  'tagBackupRestoreFailed': 'the cause comes in the {reason} placeholder',
};

// \b is ASCII-only in Dart («Öffne» would not match): a letter lookaround instead.
final _action = RegExp(
  r'(?<![\p{L}])(riprova|controlla|apri|try again|check|open|versuche|prüfe|öffne|'
  r'inténtalo|revisa|abre|réessaie|réessayez|vérifie|vérifiez|ouvre|tenta|'
  r'tente|verifica|verifique)(?![\p{L}])',
  caseSensitive: false,
  unicode: true,
);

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
  test('allow-listed labels still exist', () {
    final keys = _values('it').keys.toSet();
    expect(_labels.keys.where((k) => !keys.contains(k)), isEmpty);
  });

  test('every allow-listed label is still needed (a short *Failed/*Error string with no action)', () {
    final needed = {
      for (final lang in _langs)
        for (final e in _values(lang).entries)
          if (RegExp(r'(Failed|Error)$').hasMatch(e.key) &&
              e.value.split(RegExp(r'\s+')).length <= 3 &&
              !_action.hasMatch(e.value))
            e.key,
    };
    expect(_labels.keys.toSet().difference(needed), isEmpty, reason: 'remove from _labels');
  });

  test('the action pattern sees an accented German verb', () {
    expect(_action.hasMatch('Öffne die Einstellungen'), isTrue);
  });

  for (final lang in _langs) {
    test('$lang: *Failed / *Error strings give a reason or an action', () {
      final bad = _values(lang).entries.where((e) {
        if (!RegExp(r'(Failed|Error)$').hasMatch(e.key)) return false;
        if (_labels.containsKey(e.key)) return false;
        final words = e.value.split(RegExp(r'\s+')).length;
        return words <= 3 && !_action.hasMatch(e.value);
      });
      expect(bad.map((e) => '${e.key}: ${e.value}'), isEmpty);
    });
  }
}
