// Fase 266 (266.5): every Apple category has its own name in the six languages.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/theme/palette.dart' show categoryColor, contrastRatio;
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart' show PodcastGenre;
import 'package:codecore/ui/screens/podcast/podcast_texts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Colors;

void main() {
  test('white text reads on every category tile', () {
    for (var i = 0; i < 19; i++) {
      expect(contrastRatio(Colors.white, categoryColor(i)), greaterThanOrEqualTo(4.5), reason: 'tile $i');
    }
  });

  test('every id of the Apple list is translated in every language', () {
    final json = jsonDecode(File('test/fixtures/podcast/apple_genres.json').readAsStringSync()) as Map<String, dynamic>;
    final genres = ((json['26'] as Map)['subgenres'] as Map).keys.cast<String>().toList();
    expect(genres, hasLength(19));
    expect(AppLocalizations.supportedLocales, hasLength(6));
    for (final locale in AppLocalizations.supportedLocales) {
      final l = lookupAppLocalizations(locale);
      final names = [for (final id in genres) podcastGenreName(l, PodcastGenre(id, '#$id'))];
      expect(names.where((n) => n.startsWith('#')), isEmpty, reason: '$locale: left with Apple name');
      expect(names.toSet(), hasLength(genres.length), reason: '$locale: two categories with one name');
    }
  });
}
