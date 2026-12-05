// Architecture ratchet (181.10): layers, cycles, sizes, mute catches, unawaited, SharedPreferences.
// Every finding of tool/import_cycles.dart must match its line in ratchet_exceptions.txt exactly:
// new or grown = red; fixed or lowered but still listed = red (the list cannot rot).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/import_cycles.dart';

Map<String, int> _exceptions() {
  final out = <String, int>{};
  for (final raw in File('test/architecture/ratchet_exceptions.txt').readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final i = line.lastIndexOf(' ');
    out[line.substring(0, i)] = int.parse(line.substring(i + 1));
  }
  return out;
}

void main() {
  final found = scan();
  final listed = _exceptions();

  void check(String rule, String hint) {
    test('$rule: findings match the exceptions list', () {
      bool mine(String k) => k.startsWith('$rule ');
      final grown = [
        for (final e in found.entries)
          if (mine(e.key) && e.value > (listed[e.key] ?? 0)) '${e.key} ${listed[e.key] ?? 0} -> ${e.value}',
      ];
      final stale = [
        for (final e in listed.entries)
          if (mine(e.key) && e.value > (found[e.key] ?? 0)) '${e.key} ${e.value} -> ${found[e.key] ?? 0}',
      ];
      expect(grown, isEmpty, reason: 'new or bigger: $hint');
      expect(stale, isEmpty, reason: 'fixed in code: remove or lower these lines in ratchet_exceptions.txt');
    });
  }

  check('layer', 'a lower layer imports a higher one (core < data < services < providers < ui)');
  check('cycles-files', 'file import cycles grew; break the cycle instead');
  check('cycles-folders', 'services/ folders import each other in a loop');
  check('size', 'non-generated file over 600 lines (D-873): split it');
  check('build', 'build method over 150 lines (D-873): extract widgets');
  check('mute-catch', 'empty catch: log it with AppLog');
  check('unawaited', 'unawaited(...) without catchError that logs');
  check('prefs', 'SharedPreferences.getInstance() outside lib/data/settings/');

  test('every exception line uses a known rule', () {
    const rules = {'layer', 'cycles-files', 'cycles-folders', 'size', 'build', 'mute-catch', 'unawaited', 'prefs'};
    expect([for (final k in listed.keys) if (!rules.contains(k.split(' ').first)) k], isEmpty);
  });
}
