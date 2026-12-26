// F-1791: a list whose read fails shows the error with «Riprova», never the empty text.
import 'package:codecore/data/repositories/library_queries.dart' show GenreSummary;
import 'package:codecore/providers/duplicate_providers.dart' show hiddenTracksProvider;
import 'package:codecore/providers/library_providers.dart' show genresProvider;
import 'package:codecore/providers/memory_providers.dart' show neverPlayedTracksProvider;
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/providers/tag_backup_providers.dart';
import 'package:codecore/ui/screens/cleanup/hidden_tracks_screen.dart';
import 'package:codecore/ui/screens/cleanup/tag_backups_screen.dart';
import 'package:codecore/ui/screens/library/library_genres_screen.dart';
import 'package:codecore/ui/screens/memory/never_played_screen.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:codecore/ui/screens/releases/new_releases_screen.dart';
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/releases_support.dart';
import '../support/wait_until.dart';

Exception _broken() => Exception('db broken');

/// 2 s of fake time: the short automatic retries (1.4 s in all) are over.
Future<void> _retries(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Runs [body] with the app on [screen]; [body] gets the `AppLog` lines of failed loads.
Future<void> _open(WidgetTester tester, Widget screen, Override broken,
    Future<void> Function(List<String> logged) body) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  final checks = FakeChecks(h.db, h.store);
  final logged = <String>[];
  final print = debugPrint;
  debugPrint = (m, {wrapWidth}) {
    if (m != null && m.contains('load failed')) logged.add(m);
  };
  try {
    await h.pump(tester, screen, extraOverrides: [checks.override, broken]);
    await body(logged);
  } finally {
    debugPrint = print; // the binding wants it back before the test body ends
  }
  await h.dispose(tester);
  checks.dispose();
}

/// Error (one log line), then «Riprova» that works and finds really nothing.
/// [broken] gets `fails`: true until «Riprova» is tapped.
Future<void> _errorRetryEmpty(WidgetTester tester, Widget screen,
    Override Function(bool Function() fails) broken, String emptyText) {
  var fails = true;
  return _open(tester, screen, broken(() => fails), (logged) async {
    expect(find.textContaining(emptyText), findsNothing);
    await _retries(tester);
    expect(find.text('Riprova'), findsOneWidget);
    expect(find.textContaining(emptyText), findsNothing);
    expect(logged, hasLength(1));
    fails = false;
    await tester.tap(find.text('Riprova'));
    await pumpUntil(tester, () => find.byType(EmptyState).evaluate().isNotEmpty);
    expect(find.textContaining(emptyText), findsOneWidget);
    expect(find.text('Riprova'), findsNothing);
  });
}

Stream<List<T>> _stream<T>(bool fails) => fails ? Stream.error(_broken()) : Stream.value(<T>[]);

void main() {
  testWidgets('Generi', (t) => _errorRetryEmpty(t, const LibraryGenresScreen(),
      (fails) => genresProvider.overrideWith((ref) => _stream(fails())), 'Nessun risultato'));

  testWidgets('Nuove uscite', (t) => _errorRetryEmpty(t, const NewReleasesScreen(),
      (fails) => recentReleasesProvider.overrideWith((ref, _) => _stream(fails())), 'Nessuna nuova uscita'));

  testWidgets('Brani nascosti', (t) => _errorRetryEmpty(t, const HiddenTracksScreen(),
      (fails) => hiddenTracksProvider.overrideWith((ref) => _stream(fails())), 'Nessun brano nascosto'));

  testWidgets('Copie dei tag', (t) => _errorRetryEmpty(t, const TagBackupsScreen(),
      (fails) => tagBackupsProvider.overrideWith((ref) async => fails() ? throw _broken() : []), 'Nessun backup'));

  testWidgets('Artisti seguiti', (t) => _errorRetryEmpty(t, const FollowedArtistsScreen(),
      (fails) => followedArtistsProvider.overrideWith((ref) => _stream(fails())), 'Non segui ancora'));

  testWidgets('Mai ascoltati', (t) => _errorRetryEmpty(t, const NeverPlayedScreen(),
      (fails) => neverPlayedTracksProvider.overrideWith((ref) => _stream(fails())), 'Hai ascoltato tutta'));

  testWidgets('Artisti seguiti: the names to confirm fail, logged once', (t) {
    final logged = <String>[];
    return _open(t, const FollowedArtistsScreen(),
        pendingArtistsProvider.overrideWith((ref) async => throw _broken()), (_) async {
      final outer = debugPrint;
      debugPrint = (m, {wrapWidth}) {
        if (m != null && m.contains('pending artists failed')) logged.add(m);
      };
      await _retries(t);
      debugPrint = outer;
      expect(logged, hasLength(1));
    });
  });

  testWidgets('a failed refresh keeps the data on screen, and is logged once', (t) {
    var calls = 0;
    return _open(t, const LibraryGenresScreen(), genresProvider.overrideWith((ref) async* {
      if (calls++ == 0) yield const [GenreSummary('Folk', 2)];
      throw _broken();
    }), (logged) async {
      await pumpUntil(t, () => find.text('Folk').evaluate().isNotEmpty);
      await _retries(t);
      expect(calls, greaterThan(1));
      expect(find.text('Folk'), findsOneWidget);
      expect(find.text('Riprova'), findsNothing);
      expect(logged, hasLength(1));
    });
  });
}
