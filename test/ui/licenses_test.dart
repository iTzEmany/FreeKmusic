import 'package:codecore/core/native_licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bundled native component has a registered license (F-857)', () async {
    registerNativeLicenses();
    final entries = <String, String>{};
    await for (final l in LicenseRegistry.licenses) {
      final text = l.paragraphs.map((p) => p.text).join('\n');
      for (final p in l.packages) {
        entries[p] = text;
      }
    }
    for (final c in nativeLicenseComponents.keys) {
      expect(entries[c], isNotNull, reason: 'missing license entry: $c');
      expect(entries[c]!.length, greaterThan(200), reason: c);
      // The component's own notice (before the shared text) must name it and not be a stub.
      final own = (await rootBundle.loadString('assets/licenses/$c.txt')).toLowerCase();
      expect(own, contains(c.toLowerCase()), reason: '$c notice');
      expect(own.length, greaterThan(80), reason: '$c notice');
    }
  });
}
