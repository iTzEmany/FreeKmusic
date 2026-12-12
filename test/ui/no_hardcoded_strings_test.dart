import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Everything the user reads comes from the ARB files (lib/l10n), in the six
/// languages. A widget does not hold a visible string of its own: brand names,
/// units and input formats that must stay as typed are listed below, with the
/// reason. The list can only shrink: an entry whose literal is gone fails.
void main() {
  // `path|literal` -> reason.
  const allowed = <String, String>{
    'lib/ui/screens/now_playing/now_playing_cards.dart|A': 'text measuring sample, never drawn',
    'lib/app.dart|FreeKmusic': 'app name (brand), task switcher title',
    'lib/ui/screens/jam/jam_outputs_sheet.dart|-50 ms': 'unit, same in every language',
    'lib/ui/screens/jam/jam_outputs_sheet.dart|+50 ms': 'unit, same in every language',
    'lib/ui/screens/jam/jam_remote_sheets.dart|XXXX-XXXX': 'input format of the join code',
    'lib/ui/screens/radio/add_station_dialog.dart|https://': 'input format of a URL',
    'lib/ui/screens/settings/settings_pages/advanced_page.dart|CC-CEDICT': 'name of the dictionary',
    r'lib/ui/screens/settings/equalizer_screen.dart|${gains[i].round()} dB': 'unit, same in every language',
    r'lib/ui/screens/settings/transition_settings_tiles.dart|${s.crossfadeSeconds} s': 'unit, same in every language',
  };

  // A quoted literal (either quote, escapes allowed), then the places that show text to the user:
  // Text(…), TextSpan(text:) (so Text.rich too) and the named arguments below.
  const q = r"""(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")""";
  final literal = RegExp(
    '(?:\\bText|\\bSelectableText)\\(\\s*$q'
    '|\\bTextSpan\\(\\s*text\\s*:\\s*$q'
    '|\\b(?:tooltip|semanticsLabel|label|hintText|labelText|helperText|errorText|message|title|subtitle|content)'
    '\\s*:\\s*(?:const\\s+)?(?:Text\\(\\s*)?$q',
  );

  Map<String, int> scan() {
    final found = <String, int>{};
    final files = [
      for (final dir in ['lib/ui', 'lib/services/android', 'lib/services/window', 'lib/services/audio', 'lib/services/platform', 'lib/services/notifications'])
        if (Directory(dir).existsSync()) ...Directory(dir).listSync(recursive: true).whereType<File>(),
      File('lib/app.dart'),
    ];
    for (final f in files) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart')) continue;
      final code = f.readAsLinesSync().where((l) => !l.trimLeft().startsWith('//')).join('\n');
      for (final m in literal.allMatches(code)) {
        final text = [for (var i = 1; i <= m.groupCount; i++) m[i]].firstWhere((g) => g != null)!;
        // Interpolations (even cut short by a nested quote) are not text.
        final bare = text.replaceAll(RegExp(r'\$\{[^}]*(\}|$)|\$\w+|\\[nrt]'), '');
        if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(bare)) continue;
        found['$path|$text'] = (found['$path|$text'] ?? 0) + 1;
      }
    }
    return found;
  }

  test('no visible string literal in lib/ui or the user-facing services (bar the listed exceptions)', () {
    final offenders = scan().keys.where((k) => !allowed.containsKey(k));
    expect(offenders, isEmpty, reason: 'move the text to lib/l10n/*.arb (scripts/arb_add.py), or list it with a reason:\n${offenders.join('\n')}');
  });

  test('the allowed literals really still exist', () {
    final found = scan();
    for (final k in allowed.keys) {
      expect(found, contains(k), reason: '$k is gone: drop it from the list');
    }
  });
}
