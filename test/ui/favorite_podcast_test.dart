// 270.13: a heart for podcasts, a fact apart from «Segui».
import 'dart:async';

import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/backup/user_data.dart';
import 'package:codecore/data/repositories/favorite_collections_repository.dart';
import 'package:codecore/data/repositories/playlist_sync_repository.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/sync/collection_sync.dart';
import 'package:codecore/ui/screens/podcast/podcast_detail_screen.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/ui/screens/podcast/podcast_preview_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _feed = 'https://example.org/feed.xml';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<int> _save(Harness h, {required bool followed}) => PodcastRepository(h.db).subscribe(
      _feed,
      const PodcastFeed(title: 'Storie di confine', episodes: []),
      now: DateTime(2026, 12, 20).millisecondsSinceEpoch,
      followed: followed,
    );

void main() {
  testWidgets('a hearted show not followed is in Library › Podcast, and «Elimina» takes the heart with it', (tester) async {
    final h = await Harness.create(tester);
    final repo = FavoriteCollectionsRepository(h.db);
    final id = (await tester.runAsync(() => _save(h, followed: false)))!;
    await tester.runAsync(() => repo.add(FavoriteCollectionsRepository.podcast, _feed));
    await h.pump(tester, const PodcastsScreen());
    await _settle(tester);
    expect(find.text('Preferiti'), findsOneWidget);
    expect(find.byKey(ValueKey('favorite-podcast-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('podcast-$id')), findsNothing, reason: 'not followed');

    await tester.runAsync(() => PodcastRepository(h.db).unsubscribe(id));
    await _settle(tester);
    expect(find.byKey(ValueKey('favorite-podcast-$id')), findsNothing);
    final left = (await tester.runAsync(() => h.db.select(h.db.favoriteCollections).get()))!;
    expect(left, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('the heart of the show page saves and removes it, «Segui» stays as it was', (tester) async {
    final h = await Harness.create(tester);
    final id = (await tester.runAsync(() => _save(h, followed: true)))!;
    await h.pump(tester, PodcastDetailScreen(podcastId: id));
    await _settle(tester);
    Future<bool> hearted() async => (await tester.runAsync(
        () => FavoriteCollectionsRepository(h.db).isFavoriteNow(FavoriteCollectionsRepository.podcast, _feed)))!;
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await _settle(tester);
    expect(await hearted(), isTrue);
    await tester.tap(find.byKey(const ValueKey('collection-favorite')));
    await _settle(tester);
    expect(await hearted(), isFalse);
    final followed = (await tester.runAsync(() => PodcastRepository(h.db).byId(id)))!.followed;
    expect(followed, isTrue);
    await h.dispose(tester);
  });

  testWidgets('a hearted show that is not followed can be followed from its page', (tester) async {
    final h = await Harness.create(tester);
    final id = (await tester.runAsync(() => _save(h, followed: false)))!;
    await h.pump(tester, PodcastDetailScreen(podcastId: id));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('follow')));
    await _settle(tester);
    expect((await tester.runAsync(() => PodcastRepository(h.db).byId(id)))!.followed, isTrue);
    expect(find.byKey(const ValueKey('follow')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the heart of a preview saves the show unfollowed and favourites it; a second tap takes it back', (tester) async {
    final h = await Harness.create(tester);
    const preview = PodcastPreview(feedUrl: _feed, feed: PodcastFeed(title: 'Storie di confine', episodes: []));
    await h.pump(
      tester,
      const PodcastPreviewScreen(listing: PodcastListing(origin: PodcastOrigin.apple, title: 'Storie di confine', feedUrl: _feed)),
      extraOverrides: [
        podcastPreviewProvider.overrideWith((ref, key) async => preview),
        podcastCoverSaverProvider.overrideWithValue((id, url) async => null),
      ],
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('podcast-favorite')));
    await _settle(tester);
    final shows = (await tester.runAsync(() => h.db.select(h.db.podcasts).get()))!;
    expect(shows.single.followed, isFalse);
    expect((await tester.runAsync(() => h.db.select(h.db.favoriteCollections).get()))!, hasLength(1));
    await tester.tap(find.byKey(const ValueKey('podcast-favorite')));
    await _settle(tester);
    expect((await tester.runAsync(() => h.db.select(h.db.favoriteCollections).get()))!, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('«Annulla» of the heart still works once the preview is gone', (tester) async {
    final h = await Harness.create(tester);
    const preview = PodcastPreview(feedUrl: _feed, feed: PodcastFeed(title: 'Storie di confine', episodes: []));
    await h.pump(
      tester,
      const Scaffold(),
      extraOverrides: [
        podcastPreviewProvider.overrideWith((ref, key) async => preview),
        podcastCoverSaverProvider.overrideWithValue((id, url) async => null),
      ],
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
      builder: (_) => const PodcastPreviewScreen(
          listing: PodcastListing(origin: PodcastOrigin.apple, title: 'Storie di confine', feedUrl: _feed)),
    )));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('podcast-favorite')));
    await _settle(tester);
    navigator.pop();
    await _settle(tester);
    expect(find.byType(PodcastPreviewScreen), findsNothing);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect((await tester.runAsync(() => h.db.select(h.db.favoriteCollections).get()))!, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('the search of Library › Podcast shows a hearted show once, followed or not', (tester) async {
    final h = await Harness.create(tester);
    final repo = FavoriteCollectionsRepository(h.db);
    final followed = (await tester.runAsync(() => _save(h, followed: true)))!;
    const other = 'https://example.org/other.xml';
    final unfollowed = (await tester.runAsync(() => PodcastRepository(h.db).subscribe(
          other,
          const PodcastFeed(title: 'Storie di mare', episodes: []),
          now: 1,
          followed: false,
        )))!;
    await tester.runAsync(() => repo.add(FavoriteCollectionsRepository.podcast, _feed));
    await tester.runAsync(() => repo.add(FavoriteCollectionsRepository.podcast, other));
    await h.pump(tester, const PodcastsScreen());
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'Storie');
    await _settle(tester);
    for (final id in [followed, unfollowed]) {
      expect(find.byKey(ValueKey('podcast-$id')), findsOneWidget);
      expect(find.byKey(ValueKey('favorite-podcast-$id')), findsNothing);
    }
    await h.dispose(tester);
  });

  testWidgets('removing the heart of a podcast leaves no sync tombstone', (tester) async {
    final h = await Harness.create(tester);
    final repo = FavoriteCollectionsRepository(h.db);
    await tester.runAsync(() => repo.add(FavoriteCollectionsRepository.podcast, _feed));
    await tester.runAsync(() => repo.remove(FavoriteCollectionsRepository.podcast, _feed));
    expect((await tester.runAsync(() => h.db.select(h.db.syncTombstones).get()))!, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('the backup keeps it; a sync between devices neither sends nor takes it', (tester) async {
    final h = await Harness.create(tester);
    final repo = FavoriteCollectionsRepository(h.db);
    await tester.runAsync(() => repo.add(FavoriteCollectionsRepository.podcast, _feed, addedAt: 5));
    final sent = (await tester.runAsync(() => PlaylistSyncRepository(h.db).favorites()))!;
    expect(sent, isEmpty);
    await h.dispose(tester);

    const data = FavoriteCollectionData(kind: 'podcast', key: _feed, addedAt: 5);
    final read = FavoriteCollectionData.tryParse(data.toJson())!;
    expect((read.kind, read.key, read.addedAt), ('podcast', _feed, 5));
    final plan = planCollections(const SyncSide(), const SyncSide(favorites: [data]), mine: true);
    expect(plan.favoriteAdds, isEmpty);
  });
}
