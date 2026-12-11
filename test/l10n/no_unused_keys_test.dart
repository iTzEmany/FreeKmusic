import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// key -> reason, for keys looked up dynamically (none today).
const _dynamicLookups = <String, String>{};

void main() {
  test('every ARB key is referenced under lib/', () {
    final arb = jsonDecode(File('lib/l10n/app_it.arb').readAsStringSync()) as Map<String, dynamic>;
    final src = StringBuffer();
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (f.path.endsWith('.dart') && !name.startsWith('app_localizations')) src.writeln(f.readAsStringSync());
    }
    final words = RegExp(r'[A-Za-z_]\w*').allMatches(src.toString()).map((m) => m.group(0)!).toSet();
    final unused = arb.keys.where((k) => !k.startsWith('@') && !words.contains(k) && !_dynamicLookups.containsKey(k));
    expect(unused, isEmpty, reason: 'remove with scripts/arb_unused.py --remove');
  });
}
