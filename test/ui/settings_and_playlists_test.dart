import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/settings/settings_store.dart' show StorageMode;
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/library/library_check_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/menu_support.dart';

void main() {
  testWidgets('settings builds (with a Backup group) and theme choice is persisted in state',
      (tester) async {
    tester.view.physicalSize = const Size(500, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: SettingsScreen(initial: SettingsPage.appearance)));
    expect(find.text('Tema'), findsOneWidget);
    expect(find.text('Italiano'), findsOneWidget);
    expect(find.text('Notte viola'), findsOneWidget);
    await tester.tap(find.text('Nero puro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(h.store.readSettings().theme, 'oled');
    await h.dispose(tester);
  });

  testWidgets('the blurred dock switch is off, labelled, at least 48 dp tall, and the tap saves it', (tester) async {
    tester.view.physicalSize = const Size(500, 3400);
    tester.view.devicePixelRatio = 1;
    debugIsDesktopOverride = false;
    addTearDown(() {
      tester.view.reset();
      debugIsDesktopOverride = null;
    });
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: SettingsPageView(SettingsPage.appearance, advanced: SettingsAdvanced.av1)));
    final row = find.byKey(const ValueKey('blurred-chrome'));
    expect(h.store.readSettings().blurredChrome, isFalse);
    expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(row).label,
      'Dock e intestazioni sfocati\nPuò rallentare sui telefoni meno potenti',
    );
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(h.store.readSettings().blurredChrome, isTrue);
    await h.dispose(tester);
  });

  testWidgets('the pause-on-zero-volume switch is off by default and a tap is remembered', (tester) async {
    tester.view.physicalSize = const Size(500, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: SettingsPageView(SettingsPage.playback, advanced: SettingsAdvanced.av2)));
    expect(h.store.readSettings().pauseOnZeroVolume, isFalse);
    await tester.tap(find.byKey(const ValueKey('pause-on-zero-volume')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(h.store.readSettings().pauseOnZeroVolume, isTrue);
    await h.dispose(tester);
  });

  testWidgets('library settings: one library check entry opens it, hidden tracks are counted',
      (tester) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    await tester.runAsync(() => h.db.customUpdate("UPDATE tracks SET ignored = 1 WHERE title = 'Song 0'"));
    await h.pump(tester, const Scaffold(body: SettingsScreen(initial: SettingsPage.library)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('settings-more-av3')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100))); // fixed wait: the hidden tracks query needs real time
    await tester.pumpAndSettle();
    expect(find.text('Brani nascosti (1)'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SettingsPageView).last)).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Controllo libreria'));
    await tester.tap(find.text('Controllo libreria'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LibraryCheckScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Duplicati'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('«Dove tieni la musica» picks on the root navigator, above the dock', (tester) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    // A tab navigator under an opaque dock that covers the screen's middle.
    await h.pump(
      tester,
      Stack(
        children: [
          Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: SettingsScreen(initial: SettingsPage.library)),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 800,
            height: 1200,
            child: AbsorbPointer(child: ColoredBox(color: Colors.black)),
          ),
        ],
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Dove tieni la musica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In streaming').last);
    await tester.pumpAndSettle();
    expect(h.store.readSettings().storageMode, StorageMode.stream);
    await h.dispose(tester);
  });

  testWidgets('playlists empty state has no creation buttons (the «+» lives in the Library)', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(tester, const PlaylistsScreen());
    expect(find.text('Nessuna playlist. Creane una.'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('rename dialog is titled «Rinomina playlist»; delete does not ask (D-784)',
      (tester) async {
    final h = await Harness.create(tester);
    final id = (await tester.runAsync(
        () => h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(
            name: 'Rock', createdAt: 1))))!;
    final pl = Playlist(id: id, name: 'Rock', createdAt: 1, updatedAt: 1);
    await h.pump(tester, PlaylistDetailScreen(playlist: pl));
    await tester.tap(menuButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rinomina'));
    await tester.pumpAndSettle();
    expect(find.text('Rinomina playlist'), findsOneWidget);
    expect(find.text('Nuova playlist'), findsNothing);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();

    await tester.tap(menuButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elimina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Eliminare la playlist?'), findsNothing);
    // The row goes only when the «Annulla» notice expires.
    final left = await tester.runAsync(() => h.db.select(h.db.playlists).get());
    expect(left, hasLength(1));
    await h.dispose(tester);
  });

  testWidgets('«Cambia copertina» of a playlist opens the picker with the covers of its tracks, no online', (tester) async {
    final h = await Harness.create(tester, tracks: 2);
    await tester.runAsync(() async {
      final tracks = await h.db.select(h.db.tracks).get();
      await (h.db.update(h.db.tracks)..where((t) => t.id.equals(tracks[0].id)))
          .write(const TracksCompanion(coverKey: Value('cov-a')));
      final id = await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      for (var i = 0; i < tracks.length; i++) {
        await h.db.into(h.db.playlistTracks).insert(
            PlaylistTracksCompanion.insert(playlistId: id, trackId: tracks[i].id, position: i));
      }
    });
    final id = (await tester.runAsync(() => h.db.select(h.db.playlists).get()))!.single.id;
    await h.pump(tester, PlaylistDetailScreen(playlist: Playlist(id: id, name: 'Rock', createdAt: 1, updatedAt: 1)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Altre azioni').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambia copertina'));
    await tester.pumpAndSettle();
    expect(find.text('Dal dispositivo'), findsOneWidget);
    expect(find.byKey(const ValueKey('library-cover-cov-a')), findsOneWidget);
    expect(find.text('Online'), findsNothing);
    await h.dispose(tester);
  });
}
