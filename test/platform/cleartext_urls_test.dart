import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// F-804: dart:io ignores Android's network security config, so the Internet side is pinned here:
/// the only `http://` literals in lib/ are LAN addresses built from a host variable, or prose.
void main() {
  test('no fixed http:// URL in lib/ (LAN ones are built from a host)', () {
    final lan = RegExp(r'http://\$\{?(host|owner\.host|info\.host)\b');
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll('\\', '/'); // Windows lists lib\l10n\...
      if (!path.endsWith('.dart') || path.contains('l10n/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        final built = l.contains('Uri.http(') || RegExp(r'''scheme:\s*['"]http['"]''').hasMatch(l);
        if (!(l.contains('http://') || built) || l.trimLeft().startsWith('//')) continue;
        if (built && RegExp(r'host|Host').hasMatch(l)) continue; // LAN builders take the host from a variable
        if (lan.hasMatch(l) || l.contains("startsWith('http://')") || l.contains('https?://')) continue;
        bad.add('${f.path}:${i + 1}: ${l.trim()}');
      }
    }
    expect(bad, isEmpty, reason: 'Internet URLs must be https; LAN ones need an entry here');
  });
}
