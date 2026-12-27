// Fase 263.1: what the Library page and its lens did before the buttons, updated where the phase changed it.
// Flows of test/ui/flows, declared taps before the phase: flow 1 = 3, flow 3 = 5, flow 4 = 3, flow 6 = 2.
import 'package:codecore/data/repositories/genre_pick_repository.dart';
import 'package:codecore/core/online/credits.dart' show creditNameKey;
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/permission_providers.dart';
import 'package:codecore/services/scanner/library_scanner.dart' show ScanProgress;
import 'package:codecore/ui/screens/library/library_results.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/library/scan_status.dart';
import 'package:codecore/ui/widgets/activity_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/search_input.dart';
import '../support/wait_until.dart';

class _Denied extends AudioPermission {
  @override
  bool build() => false;
}

class _Scanning extends ScanNotifier {
  @override
  ScanState build() => const ScanState(running: true, progress: ScanProgress(done: 3, total: 10));
}

// Changed by 270.8: the read error names the diagnostics file.
void main() {
  Future<Harness> pumpLibrary(WidgetTester t, {int tracks = 2, double width = 400}) async {
    t.view.physicalSize = Size(width, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    return Harness.create(t, tracks: tracks);
  }

  // F-1741: the words of the mockup, and the buttons under the message.
  testWidgets('permission denied: the explanation and «Apri impostazioni» above the buttons', (t) async {
    final h = await pumpLibrary(t);
    await h.pump(t, const LibraryScreen(), extraOverrides: [audioPermissionProvider.overrideWith(_Denied.new)]);
    await pumpUntil(t, () => find.text('Apri impostazioni').evaluate().isNotEmpty, reason: 'permission state');
    expect(find.text('Serve il permesso di leggere la musica'), findsOneWidget);
    expect(find.text('Consenti l’accesso'), findsOneWidget);
    await pumpUntil(t, () => find.text('Radio').evaluate().isNotEmpty, reason: 'buttons');
    expect(t.getRect(find.text('Podcast')).top, greaterThan(t.getRect(find.text('Apri impostazioni')).bottom));
    await h.dispose(t);
  });

  testWidgets('no folder: «Aggiungi cartella» and the default folder', (t) async {
    final h = await pumpLibrary(t, tracks: 0);
    await h.pump(t, const LibraryScreen());
    await pumpUntil(t, () => find.text('Aggiungi cartella').evaluate().isNotEmpty, reason: 'first run');
    expect(find.text('Usa la cartella Musica del dispositivo'), findsOneWidget);
    expect(find.text('Nessuna cartella di musica'), findsOneWidget);
    await pumpUntil(t, () => find.text('0 salvate').evaluate().isNotEmpty, reason: 'buttons at 0');
    expect(find.text('0 seguiti'), findsOneWidget);
    expect(t.getRect(find.text('Radio')).top, greaterThan(t.getRect(find.text('Aggiungi cartella')).bottom));
    await h.dispose(t);
  });

  testWidgets('a read error: «Riprova» and the log in the place of the buttons', (t) async {
    final h = await pumpLibrary(t);
    await h.pump(t, const LibraryScreen(),
        extraOverrides: [albumsProvider.overrideWith((_) => Stream.error(StateError('boom')))]);
    await pumpUntil(t, () => find.text('Riprova').evaluate().isNotEmpty, reason: 'error state');
    expect(find.text('Non riesco a leggere la libreria'), findsOneWidget);
    expect(find.text('Tutti i brani'), findsNothing);
    expect(find.text('Il database non risponde. Il problema è stato annotato nel File di diagnostica.'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a scan running: ScanStatus and the activity indicator, the page stays', (t) async {
    final h = await pumpLibrary(t);
    await h.pump(t, const LibraryScreen(), extraOverrides: [scanStateProvider.overrideWith(_Scanning.new)]);
    await pumpUntil(t, () => find.text('Tutti i brani').evaluate().isNotEmpty, reason: 'page loaded');
    expect(find.byType(ScanStatus), findsOneWidget);
    // F-1741: the running scan has its card above the buttons.
    expect(find.text('Scansione della musica'), findsOneWidget);
    expect(find.descendant(of: find.byType(ActivityButton), matching: find.text('1')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a running scan announces its title, not every batch of files', (t) async {
    final sem = t.ensureSemantics();
    final h = await pumpLibrary(t);
    await h.pump(t, const LibraryScreen(), extraOverrides: [scanStateProvider.overrideWith(_Scanning.new)]);
    await pumpUntil(t, () => find.text('Scansione della musica').evaluate().isNotEmpty, reason: 'scan card');
    bool live(Finder f) => t.getSemantics(f).flagsCollection.isLiveRegion;
    expect(live(find.text('Scansione della musica')), isTrue);
    expect(live(find.textContaining('3 di circa 10')), isFalse);
    await h.dispose(t);
    sem.dispose();
  });

  testWidgets('the lens finds everything saved', (t) async {
    final h = await pumpLibrary(t, width: 900);
    final db = h.db;
    await db.into(db.tracks).insert(TracksCompanion.insert(
        path: '/m/z.mp3', title: 'Zeta Song', albumKey: 'zeta artist|zeta album', format: 'mp3',
        sizeBytes: 1, mtimeMs: 1, addedAt: 9, artist: const Value('Zeta Artist'),
        album: const Value('Zeta Album'), genre: const Value('Jazz')));
    // The lens searches the computed genres: jazz renamed by the user.
    final picks = GenrePickRepository(db);
    await picks.refresh();
    await picks.rename('jazz', 'Zetacore');
    await db.into(db.trackCredits).insert(TrackCreditsCompanion.insert(
        trackId: 1, name: 'Zeta Producer', nameKey: creditNameKey('Zeta Producer'), role: 'producer', source: 'deezer'));
    await db.into(db.playlists).insert(PlaylistsCompanion.insert(name: 'Zeta Mix', createdAt: 1));
    await SmartPlaylistRepository(db, TrackRepository(db)).create(name: 'Zeta Smart', rules: 'anno:2000');
    await PodcastRepository(db).subscribe('https://example.test/feed',
        const PodcastFeed(title: 'Zeta Cast', author: 'A', episodes: []), now: 0);
    await RadioRepository(db).save(const RadioStation(id: 'z', name: 'Zeta FM', streamUrl: 'http://radio.test/z'));
    await h.pump(t, const LibraryScreen());
    await t.tap(find.byIcon(Icons.search_rounded));
    await t.pump();
    await t.enterText(find.byType(TextField), 'Zeta');
    await t.pump(const Duration(milliseconds: 300));
    await indexReady(t);
    Finder inResults(String s, {bool skipOffstage = true}) => find.descendant(
        of: find.byType(LibraryResults), matching: find.text(s, skipOffstage: skipOffstage), skipOffstage: skipOffstage);
    await pumpUntil(
        t,
        () => ['Zeta Song', 'Zeta Album', 'Zeta Artist', 'Zeta Mix', 'Song 0']
            .every((s) => inResults(s).evaluate().isNotEmpty),
        reason: 'track, album, artist, playlist and credited track');
    await t.scrollUntilVisible(inResults('Zeta FM'), 200,
        scrollable: find.descendant(of: find.byType(LibraryResults), matching: find.byType(Scrollable)).first);
    for (final s in ['Zeta Smart', 'Zeta Cast', 'Zeta FM', 'Zetacore']) {
      expect(inResults(s, skipOffstage: false), findsOneWidget, reason: s);
    }
    await h.dispose(t);
  });
}
