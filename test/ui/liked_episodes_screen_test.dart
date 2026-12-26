import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/ui/screens/podcast/liked_episodes_screen.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// [title] on the liked page, not on the one under it.
Finder _row(String title) => find.descendant(of: find.byType(LikedEpisodesScreen), matching: find.text(title));

/// Lets the database and the streams answer until [shown] is on screen.
Future<void> _see(WidgetTester tester, Finder shown) => pumpUntil(
  tester,
  () => shown.evaluate().isNotEmpty,
  step: const Duration(milliseconds: 300),
  reason: '$shown',
);

void main() {
  late Harness h;

  /// Two hearted episodes of «Alpha», which is no longer followed when [followed] is false.
  Future<void> open(WidgetTester tester, {bool liked = true, bool followed = true}) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 1);
    final repo = PodcastRepository(h.db);
    final id = await repo.subscribe(
      'https://x/a',
      PodcastFeed(
        title: 'Alpha',
        episodes: [
          for (final (i, t) in ['Zeta', 'Ara'].indexed)
            PodcastEpisodeInfo(guid: t, title: t, audioUrl: 'https://x/$t.mp3', publishedAt: DateTime.utc(2026, 5, 1 + i)),
        ],
      ),
      now: 1,
      followed: followed,
    );
    if (liked) {
      for (final (i, guid) in ['Zeta', 'Ara'].indexed) {
        final e = (await repo.episodeByGuid(id, guid))!;
        final t = (await repo.playableTrack(e.id))!;
        await (h.db.update(h.db.tracks)..where((x) => x.id.equals(t.id))).write(
          TracksCompanion(isFavorite: const Value(true), favoritedAt: Value(100 - i)),
        );
      }
    }
    await h.pump(tester, const PodcastsScreen());
    final entry = find.byKey(const ValueKey('liked-entry'));
    await _see(tester, find.descendant(of: entry, matching: find.text(liked ? '2' : '0')));
    await tester.tap(entry);
    await _see(tester, find.text(liked ? '2 episodi' : 'Nessun episodio con il cuore'));
  }

  testWidgets('one tap from the page, a second plays; the newest heart first', (tester) async {
    await open(tester);
    expect(find.byType(LikedEpisodesScreen), findsOneWidget);
    expect(find.text('2 episodi'), findsOneWidget);
    expect(tester.getTopLeft(_row('Zeta')).dy, lessThan(tester.getTopLeft(_row('Ara')).dy));
    await tester.tap(_row('Ara'));
    await pumpUntil(tester, () => h.backend.loadedUris.isNotEmpty);
    expect(h.backend.loadedUris.single.uri.toString(), contains('Ara'));
    await h.dispose(tester);
  });

  testWidgets('a podcast no longer followed keeps its episodes and says so', (tester) async {
    await open(tester, followed: false);
    expect(find.textContaining('Podcast che non segui più'), findsNWidgets(2));
    await h.dispose(tester);
  });

  testWidgets('the search and the heart button', (tester) async {
    await open(tester);
    await tester.enterText(
      find.descendant(of: find.byType(LikedEpisodesScreen), matching: find.byType(TextField)),
      'ara',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _see(tester, find.text('1 episodio'));
    expect(_row('Zeta'), findsNothing);
    await tester.tap(find.byTooltip('Rimuovi dai preferiti'));
    await pumpUntil(tester, () => _row('Ara').evaluate().isEmpty);
    expect(_row('Ara'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('none: it says how to get one', (tester) async {
    await open(tester, liked: false);
    expect(find.text('Nessun episodio con il cuore'), findsOneWidget);
    expect(find.byType(LikedEpisodesScreen), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('every order of the sheet', (tester) async {
    h = await Harness.create(tester, tracks: 1);
    final base = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    LikedEpisode e(int id, String title, int heart) =>
        LikedEpisode(base.copyWith(id: id, title: title, favoritedAt: Value(heart)), null, null);
    final rows = [e(1, 'b', 2), e(2, 'a', 1)];
    for (final key in ListScreen.likedEpisodes.keys) {
      expect(sortLiked(rows, SortSpec(key, key.ascendingByDefault)), hasLength(2), reason: key.name);
    }
    expect(sortLiked(rows, SortSpec.title).first.track.id, 2);
    expect(sortLiked(rows, const SortSpec(SortKey.favorited, false)).first.track.id, 1);
    await h.dispose(tester);
  });
}
