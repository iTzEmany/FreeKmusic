// Perf rule (F-200): a widget watches the fields it uses (`settingsProvider.select`),
// never the whole settings object, or it rebuilds on every unrelated change.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Files that really use many fields, each with the reason.
const _allowed = <String, String>{
  'lib/app.dart': 'app root: theme, locale, scale and more come from the same settings',
  'lib/ui/screens/onboarding/onboarding_pages.dart': 'onboarding pages read and write many fields',
  'lib/ui/screens/settings/advanced_section.dart': 'settings screen: many advanced fields',
  'lib/ui/screens/settings/equalizer_screen.dart': 'equalizer reads all bands, preset and flags',
  'lib/ui/screens/settings/mobile_data_tiles.dart': 'settings screen: mobile data fields',
  'lib/ui/screens/settings/offline_tiles.dart': 'settings screen: offline fields',
  'lib/ui/screens/settings/settings_summaries.dart': 'summaries of many sections in one place',
  'lib/ui/screens/settings/shuffle_plus_tiles.dart': 'settings screen: shuffle+ fields',
  'lib/ui/screens/settings/theme_tiles.dart': 'settings screen: theme fields',
  'lib/ui/screens/settings/transition_settings_tiles.dart': 'settings screen: transition fields',
};

final _bare = RegExp(r'watch\(\s*settingsProvider\s*,?\s*\)');

void main() {
  test('no bare watch(settingsProvider) outside the allow-list', () {
    final offenders = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !_allowed.containsKey(f.path.replaceAll(r'\', '/')) &&
            _bare.hasMatch(f.readAsStringSync()))
          f.path.replaceAll(r'\', '/'),
    ]..sort();
    expect(offenders, isEmpty);
  });

  test('every allow-listed file still exists and has a bare watch', () {
    final stale = [
      for (final path in _allowed.keys)
        if (!File(path).existsSync() || !_bare.hasMatch(File(path).readAsStringSync())) path,
    ];
    expect(stale, isEmpty, reason: 'remove these from _allowed');
  });
}
