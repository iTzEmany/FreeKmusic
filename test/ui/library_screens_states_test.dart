import 'dart:async';

import 'package:codecore/providers/genre_list_providers.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:codecore/ui/screens/search/genre_screen.dart';
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:codecore/ui/widgets/error_state.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:codecore/ui/widgets/sort_bar.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

// Phase 264.6: no screen is ever blank while loading, on error or with nothing to show.
Stream<List<T>> _never<T>() => Stream.fromFuture(Completer<List<T>>().future);
Stream<List<T>> _fail<T>() => Stream.error(StateError('db'));
Stream<List<T>> _none<T>() => Stream.value(<T>[]);

typedef _Source = Stream<List<T>> Function<T>();

final _screens = <String, (Widget, Override Function(_Source), String)>{
  'all tracks': (const AllTracksScreen(), (s) => tracksProvider.overrideWith((ref, q) => s<Track>()), 'Aggiungi cartella'),
  'downloaded': (
    const AllTracksScreen(downloadedNoPlaylist: true),
    (s) => downloadedNoPlaylistProvider.overrideWith((ref, q) => s<Track>()),
    'Tutti i brani scaricati stanno già in una playlist',
  ),
  'favorites': (const FavoritesScreen(), (s) => tracksProvider.overrideWith((ref, q) => s<Track>()), 'Nessun preferito, per ora'),
  'followed': (const FollowedArtistsScreen(), (s) => followedArtistsProvider.overrideWith((ref) => s<FollowedArtist>()), 'Cerca'),
  'genres': (const LibraryGenresScreen(), (s) => genreListProvider.overrideWith((ref) => s()), 'Nessun genere'),
  'genre': (const GenreScreen(genre: 'rock'), (s) => genreTracksProvider.overrideWith((ref, g) => s<Track>()), 'Indietro'),
};

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150))); // fixed wait: the database answers on real time
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final e in _screens.entries) {
    final (screen, override, text) = e.value;

    testWidgets('${e.key}: loading shows a skeleton', (tester) async {
      final h = await Harness.create(tester);
      await h.pump(tester, screen, extraOverrides: [override(_never)]);
      await _settle(tester);
      expect(find.byType(Skeleton), findsWidgets);
      expect(find.byType(EmptyState), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('${e.key}: an error offers to retry', (tester) async {
      final h = await Harness.create(tester);
      await h.pump(tester, screen, extraOverrides: [override(_fail)]);
      // Past the automatic retries.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 7));
      }
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Riprova'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('${e.key}: nothing saved is the empty state alone', (tester) async {
      final h = await Harness.create(tester);
      await h.pump(tester, screen, extraOverrides: [override(_none)]);
      await _settle(tester);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(text), findsWidgets);
      expect(find.byType(SortBar), findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('no result: «Cancella ricerca» brings the list back and the same text searches again', (tester) async {
    final h = await Harness.create(tester, tracks: 2);
    await h.pump(tester, const AllTracksScreen());
    await _settle(tester);
    Future<void> type(String v) async {
      await tester.enterText(find.byType(TextField), v);
      await tester.pump(const Duration(seconds: 1));
      await _settle(tester);
    }

    await type('zzz');
    expect(find.text('Nessun risultato per “zzz”'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Cancella ricerca'));
    await _settle(tester);
    expect(find.text('Song 0'), findsOneWidget);
    await type('zzz');
    expect(find.text('Nessun risultato per “zzz”'), findsOneWidget);
    await h.dispose(tester);
  });
}
