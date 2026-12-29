import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/artist_merge_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/import_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/recognition_providers.dart';
import 'package:codecore/providers/smart_playlist_providers.dart';
import 'package:codecore/ui/screens/activity/proposals_screen.dart';
import 'package:codecore/ui/screens/import/import_plan_screen.dart';
import 'package:codecore/ui/screens/import/import_review_screen.dart';
import 'package:codecore/ui/screens/library/search_tracks_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/settings/merged_artists_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_screen.dart';
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:codecore/ui/widgets/error_state.dart';
import 'package:codecore/ui/widgets/skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

// Phase 270.5: a failed or pending read is never «there is nothing here».
// An Exception, not an Error: Riverpod retries it, as it would a database failure.
Stream<List<T>> _never<T>() => Stream.fromFuture(Completer<List<T>>().future);
Stream<List<T>> _fail<T>() => Stream.error(Exception('db'));

typedef _Source = Stream<List<T>> Function<T>();
typedef _Case = (Widget Function(Harness, int), Override Function(_Source));

final _cases = <String, _Case>{
  'proposals': ((h, id) => const ProposalsScreen(), (s) => proposalsProvider.overrideWith((ref) => s())),
  'import plan': ((h, id) => ImportPlanScreen(importId: 1, reviewPage: (_) => const SizedBox()), (s) => importItemsProvider.overrideWith((ref, i) => s<PlaylistImportItem>())),
  'import review': ((h, id) => const ImportReviewScreen(importId: 1), (s) => importItemsProvider.overrideWith((ref, i) => s<PlaylistImportItem>())),
  'merged artists': ((h, id) => const MergedArtistsScreen(), (s) => mergedGroupsProvider.overrideWith((ref) => s<List<String>>())),
  'search tracks': (
    (h, id) => const SearchTracksScreen(text: 'a'),
    (s) => searchTracksProvider.overrideWith((ref, text) =>
        identical(s, _never) ? const AsyncLoading<List<Track>>() : AsyncError<List<Track>>(Exception('db'), StackTrace.empty)),
  ),
  'playlist': (
    (h, id) => PlaylistDetailScreen(playlist: Playlist(id: id, name: 'Mix', createdAt: 0, updatedAt: 0)),
    (s) => playlistTracksProvider.overrideWith((ref, i) => s<Track>()),
  ),
  'smart playlist': (
    (h, id) => SmartPlaylistScreen(id: id),
    (s) => smartTracksProvider.overrideWith((ref, i) => s<Track>()),
  ),
};

/// The database answers on real time: waits for [shown], then lets the transition end.
Future<void> _settle(WidgetTester tester, Finder shown) async {
  await pumpUntil(tester, () => shown.evaluate().isNotEmpty, reason: '$shown', step: const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final e in _cases.entries) {
    final (screen, override) = e.value;

    Future<Harness> open(WidgetTester tester, _Source source, Finder shown) async {
      final h = await Harness.create(tester);
      var id = 1;
      if (e.key == 'smart playlist') {
        await tester.runAsync(() async => id = await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Smart', rules: ''));
      }
      await h.pump(tester, screen(h, id), extraOverrides: [override(source)]);
      await _settle(tester, shown);
      return h;
    }

    testWidgets('${e.key}: loading is a skeleton, not the empty state', (tester) async {
      final h = await open(tester, _never, find.byType(Skeleton));
      expect(find.byType(Skeleton), findsWidgets);
      expect(find.byType(EmptyState), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('${e.key}: an error offers to retry, not the empty state', (tester) async {
      final h = await open(tester, _fail, find.byWidgetPredicate((w) => w is Skeleton || w is ErrorState));
      // Past the automatic retries.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 7));
      }
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Riprova'), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
      await h.dispose(tester);
    });
  }
}
