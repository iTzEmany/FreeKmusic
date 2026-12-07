import 'package:codecore/services/shuffle_plus/shuffle_mode.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/playlist_delete_providers.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/playlists/playlist_dialogs.dart' show deletePlaylistWithUndo;
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/smart/smart_playlist_screen.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/menu_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 300));
  // The page pops and the sheet closes; pumpAndSettle would run the 10 s snackbar out.
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  tearDown(() => debugIsDesktopOverride = null);

  Future<(Harness, int, List<int>)> setup(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    debugIsDesktopOverride = false;
    final h = await Harness.create(tester, tracks: 20);
    final ids = <int>[];
    final id = (await tester.runAsync(() async {
      final id = await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      for (var i = 1; i <= 20; i++) {
        await h.db.into(h.db.playlistTracks).insert(PlaylistTracksCompanion.insert(playlistId: id, trackId: i, position: i));
      }
      return id;
    }))!;
    ids.add(id);
    await h.pump(tester, const PlaylistsScreen());
    await _settle(tester);
    return (h, id, ids);
  }

  testWidgets('delete from the page: no dialog, gone from the list, snackbar for 10 s, then the row is deleted', (tester) async {
    final (h, id, _) = await setup(tester);
    await tester.tap(find.text('Rock'));
    await _settle(tester);
    await tester.tap(find.descendant(of: find.byType(PlaylistDetailScreen), matching: menuButton()).first);
    await _settle(tester);
    await tester.tap(find.text('Elimina'));
    await _settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Rock'), findsNothing);
    expect(find.text('Playlist eliminata'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    expect(await tester.runAsync(() => h.db.select(h.db.playlists).get()), hasLength(1));
    await tester.pump(const Duration(seconds: 11));
    await _settle(tester);
    expect(find.text('Playlist eliminata'), findsNothing);
    expect(await tester.runAsync(() => h.db.select(h.db.playlists).get()), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('«Annulla» brings everything back identical (20 tracks, heart, sort, shuffle)', (tester) async {
    final (h, id, _) = await setup(tester);
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    c.read(settingsProvider.notifier).update((s) => s.copyWith(playlistSorts: {'$id': 'title'}, playlistShuffles: {'$id': ShuffleMode.plus}));
    Future<List<Object?>> snapshot() async => (await tester.runAsync(() async => [
          await h.db.select(h.db.playlists).get(),
          await (h.db.select(h.db.playlistTracks)..orderBy([(t) => OrderingTerm(expression: t.position)])).get(),
        ]))!;
    final before = await snapshot();
    await tester.tap(find.text('Rock'));
    await _settle(tester);
    await tester.tap(find.descendant(of: find.byType(PlaylistDetailScreen), matching: menuButton()).first);
    await _settle(tester);
    await tester.tap(find.text('Elimina'));
    await _settle(tester);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(find.text('Rock'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await _settle(tester);
    expect(await snapshot(), before);
    expect(c.read(settingsProvider).playlistSorts, {'$id': 'title'});
    expect(c.read(settingsProvider).playlistShuffles, {'$id': ShuffleMode.plus});
    await h.dispose(tester);
  });

  testWidgets('smart playlist: delete from the page, «Annulla» keeps the same rules', (tester) async {
    final (h, _, _) = await setup(tester);
    final repo = SmartPlaylistRepository(h.db, TrackRepository(h.db));
    await tester.runAsync(() => repo.create(name: 'Via', rules: 'artist:Artist', sort: SmartSort.title, limit: 5));
    final before = (await tester.runAsync(() => repo.getAll()))!.single;
    await h.pump(tester, const PlaylistsScreen());
    await _settle(tester);
    await tester.tap(find.text('Via'));
    await _settle(tester);
    await tester.tap(find.descendant(of: find.byType(SmartPlaylistScreen), matching: find.byTooltip('Altre azioni')).first);
    await _settle(tester);
    await tester.tap(find.text('Elimina'));
    await _settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Via'), findsNothing);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(find.text('Via'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await _settle(tester);
    expect((await tester.runAsync(() => repo.getAll()))!.single, before);
    await h.dispose(tester);
  });

  Future<int> secondPlaylist(WidgetTester tester, Harness h) async => (await tester.runAsync(
      () => h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Jazz', createdAt: 2))))!;

  Future<void> deleteFromMenu(WidgetTester tester, String name) async {
    await tester.longPress(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elimina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('another snackbar wipes the «Annulla»: the first playlist is deleted at once, not silently later', (tester) async {
    final (h, _, _) = await setup(tester);
    await secondPlaylist(tester, h);
    await h.pump(tester, const PlaylistsScreen());
    await _settle(tester);
    await deleteFromMenu(tester, 'Rock');
    expect(await tester.runAsync(() => h.db.select(h.db.playlists).get()), hasLength(2));
    await deleteFromMenu(tester, 'Jazz');
    await _settle(tester);
    final left = (await tester.runAsync(() => h.db.select(h.db.playlists).get()))!;
    expect(left.map((p) => p.name), ['Jazz'], reason: 'Rock is gone for good, Jazz still waits');
    expect(find.text('Playlist eliminata'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('when the delete is committed the notice closes (no dead «Annulla»)', (tester) async {
    final (h, _, _) = await setup(tester);
    await deleteFromMenu(tester, 'Rock');
    expect(find.text('Annulla'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await _settle(tester);
    expect(find.text('Annulla'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a page open on a playlist deleted from a list leaves at once', (tester) async {
    final (h, id, _) = await setup(tester);
    await tester.tap(find.text('Rock'));
    await _settle(tester);
    expect(find.byType(PlaylistDetailScreen), findsOneWidget);
    final c = ProviderScope.containerOf(tester.element(find.byType(PlaylistDetailScreen)));
    c.read(pendingPlaylistDeletesProvider.notifier).request(PlaylistRef(PlaylistKind.normal, id));
    await _settle(tester);
    expect(find.byType(PlaylistDetailScreen), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('deleting the same playlist twice shows one notice', (tester) async {
    final (h, id, _) = await setup(tester);
    await h.pump(tester, Consumer(builder: (context, wr, _) => Scaffold(body: TextButton(
        onPressed: () {
          final r = PlaylistRef(PlaylistKind.normal, id);
          deletePlaylistWithUndo(context, wr, r);
          deletePlaylistWithUndo(context, wr, r);
        },
        child: const Text('go')))));
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Playlist eliminata'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    await h.dispose(tester);
  });
}
