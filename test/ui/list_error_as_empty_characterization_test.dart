// Flipped by F-1791 (fase 262)
// Today a list whose read fails looks like an empty list (two screens differ: see each test).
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

Future<void> _open(WidgetTester tester, Widget screen, Override Function(Harness h) broken,
    Future<void> Function() check) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  final checks = FakeChecks(h.db, h.store);
  await h.pump(tester, screen, extraOverrides: [checks.override, broken(h)]);
  await check();
  await h.dispose(tester);
  checks.dispose();
}

Future<void> _empty(WidgetTester tester, Widget screen, Override broken, String text) =>
    _open(tester, screen, (_) => broken, () async {
      await pumpUntil(tester, () => find.byType(EmptyState).evaluate().isNotEmpty);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.textContaining(text), findsOneWidget);
    });

void main() {
  testWidgets('Generi', (t) => _empty(t, const LibraryGenresScreen(),
      genresProvider.overrideWith((ref) => Stream.error(_broken())), 'Nessun risultato'));

  testWidgets('Nuove uscite', (t) => _empty(t, const NewReleasesScreen(),
      recentReleasesProvider.overrideWith((ref, _) => Stream.error(_broken())), 'Nessuna nuova uscita'));

  testWidgets('Brani nascosti', (t) => _empty(t, const HiddenTracksScreen(),
      hiddenTracksProvider.overrideWith((ref) => Stream.error(_broken())), 'Nessun brano nascosto'));

  testWidgets('Copie dei tag', (t) => _empty(t, const TagBackupsScreen(),
      tagBackupsProvider.overrideWith((ref) async => throw _broken()), 'Nessun backup'));

  // Not an empty text: the loading bar stays.
  testWidgets('Artisti seguiti: a loading bar, for good', (t) => _open(t, const FollowedArtistsScreen(),
      (_) => followedArtistsProvider.overrideWith((ref) => Stream.error(_broken())), () async {
        await pumpUntil(t, () => find.byType(LinearProgressIndicator).evaluate().isNotEmpty);
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // negative wait: the error arrives
        await t.pump();
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.byType(EmptyState), findsNothing);
      }));

  // Already right: AsyncBody never shows the empty text. It waits through Riverpod's automatic retries (no «Riprova»
  // yet), then shows the error.
  testWidgets('Mai ascoltati: loading through the retries, then the error', (t) => _open(t, const NeverPlayedScreen(),
      (_) => neverPlayedTracksProvider.overrideWith((ref) => Stream.error(_broken())), () async {
        expect(find.textContaining('Hai ascoltato tutta'), findsNothing);
        expect(find.text('Riprova'), findsNothing);
        for (var i = 0; i < 12; i++) {
          await t.pump(const Duration(seconds: 7)); // the longest wait between two retries is 6.4 s
        }
        expect(find.textContaining('Hai ascoltato tutta'), findsNothing);
        expect(find.text('Riprova'), findsOneWidget);
      }));
}
