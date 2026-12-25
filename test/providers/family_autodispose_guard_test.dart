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

/// Non-autoDispose `.family` Stream/FutureProviders in lib/providers and lib/ui/theme, as name -> file.
Map<String, String> _plainFamilies() {
  final decl = RegExp(r'final\s+(\w+)\s*=\s*(?:Stream|Future)Provider\s*(\.autoDispose)?\s*\.family');
  final out = <String, String>{};
  for (final dir in ['lib/providers', 'lib/ui/theme']) {
    for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      for (final m in decl.allMatches(f.readAsStringSync())) {
        if (m[2] == null) out[m[1]!] = f.path;
      }
    }
  }
  return out;
}

void main() {
  test('every .family Stream/FutureProvider is autoDispose or allow-listed', () {
    final offenders = [
      for (final e in _plainFamilies().entries)
        if (!_allowed.containsKey(e.key)) '${e.value}: ${e.key}',
    ];
    expect(offenders, isEmpty, reason: 'add .autoDispose or list it in _allowed with a reason');
  });

  test('every allow-listed provider still exists and is not autoDispose', () {
    final plain = _plainFamilies();
    expect(_allowed.keys.where((k) => !plain.containsKey(k)), isEmpty,
        reason: 'gone or now autoDispose: remove from _allowed');
  });
}
