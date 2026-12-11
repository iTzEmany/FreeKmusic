// Perf rule (F-224): a `.family` stream/future provider is autoDispose, or it keeps
// one live stream per key forever. The exceptions are listed with the reason.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowed = <String, String>{
  'libraryCheckRowsProvider': 'read through .future by the check service, 4 keys only',
  'smartTracksProvider': 'read once through .future outside widgets (offline, menu)',
  'playlistImportProvider': 'import notification / background progress watch it',
  'importCountsProvider': 'import notification keeps the counters watched',
};

void main() {
  test('every .family Stream/FutureProvider is autoDispose or allow-listed', () {
    final decl = RegExp(r'final\s+(\w+)\s*=\s*(?:Stream|Future)Provider\s*(\.autoDispose)?\s*\.family');
    final offenders = <String>[];
    for (final f in Directory('lib/providers').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      for (final m in decl.allMatches(f.readAsStringSync())) {
        if (m[2] == null && !_allowed.containsKey(m[1])) offenders.add('${f.path}: ${m[1]}');
      }
    }
    expect(offenders, isEmpty, reason: 'add .autoDispose or list it in _allowed with a reason');
  });
}
