// Perf rule (F-200): a widget watches the fields it uses (`settingsProvider.select`),
// never the whole settings object, or it rebuilds on every unrelated change.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Files that really use many fields: the app root, the settings screens, onboarding.
const _allowed = <String>{
  'lib/app.dart',
  'lib/ui/screens/onboarding/onboarding_pages.dart',
  'lib/ui/screens/settings/advanced_section.dart',
  'lib/ui/screens/settings/equalizer_screen.dart',
  'lib/ui/screens/settings/mobile_data_tiles.dart',
  'lib/ui/screens/settings/offline_tiles.dart',
  'lib/ui/screens/settings/settings_summaries.dart',
  'lib/ui/screens/settings/shuffle_plus_tiles.dart',
  'lib/ui/screens/settings/theme_tiles.dart',
  'lib/ui/screens/settings/transition_settings_tiles.dart',
};

void main() {
  test('no bare watch(settingsProvider) outside the allow-list', () {
    final bare = RegExp(r'watch\(\s*settingsProvider\s*,?\s*\)');
    final offenders = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !_allowed.contains(f.path.replaceAll(r'\', '/')) &&
            bare.hasMatch(f.readAsStringSync()))
          f.path.replaceAll(r'\', '/'),
    ]..sort();
    expect(offenders, isEmpty);
  });
}
