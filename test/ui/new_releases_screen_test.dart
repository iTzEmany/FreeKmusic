import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/online/online_album_screen.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:codecore/ui/screens/releases/new_releases_screen.dart';
import 'package:codecore/data/db/app_database.dart' show ArtistRelease;
import 'package:codecore/data/repositories/release_repository.dart' show RecentRelease;
import 'package:codecore/providers/clock_provider.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/screens/releases/release_labels.dart';
import 'package:codecore/ui/screens/releases/release_tiles.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/net_thumbnail.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/releases_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

const _lucio = YtmArtistRef(id: 'UCl', name: 'Lucio Corsi');
const _muse = YtmArtistRef(id: 'UCm', name: 'Muse');

final _now = DateTime(2026, 12, 28, 0, 1);

RecentRelease _release(String id, String title,
        {bool isNew = true, String artistId = 'UCl', String artist = 'Lucio Corsi', DateTime? seen}) =>
    RecentRelease(
      ArtistRelease(
          browseId: id,
          artistId: artistId,
          title: title,
          kind: 0,
          firstSeenAt: (seen ?? DateTime(2026, 12, 27, 23, 59)).millisecondsSinceEpoch,
          isNew: isNew,
          groupKey: title),
      artist,
      false,
      0,
    );

final _hero = find.byType(ReleaseHero);
Finder _cell(String id) => find.byKey(ValueKey('release-cell-$id'));
Finder _row(String id) => find.byKey(ValueKey('release-row-$id'));

void main() {
  late Harness h;
  late FakeChecks checks;

  Future<void> open(WidgetTester tester,
      {Future<void> Function()? seed, Future<YtmArtistPage> Function(String)? fetch}) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    checks = FakeChecks(h.db, h.store, fetch: fetch);
    if (seed != null) await tester.runAsync(seed);
    await h.pump(tester, const NewReleasesScreen(), extraOverrides: [
      checks.override,
      onlineAlbumProvider.overrideWith((ref, id) async => CatalogResult(
            YtmAlbum(browseId: id, title: 'Volevo', artist: _lucio, year: '2026', kindLabel: 'Album', tracks: const []),
            DateTime(2026, 10, 22),
          )),
    ]);
    await _settle(tester);
  }

  /// The page on a fixed list and a fixed clock.
  Future<void> openWith(WidgetTester tester, List<RecentRelease> items,
      {double textScale = 1, Size size = const Size(400, 1400), Future<void> Function()? seed}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    checks = FakeChecks(h.db, h.store);
    if (seed != null) await tester.runAsync(seed);
    await h.pump(tester, const NewReleasesScreen(), textScale: textScale, extraOverrides: [
      checks.override,
      clockProvider.overrideWithValue(() => _now),
      recentReleasesProvider.overrideWith((ref, days) => Stream.value(items)),
    ]);
    await _settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await h.dispose(tester);
    checks.dispose();
  }

  testWidgets('without releases: the empty state, «Mai controllato» and the followed artists',
      (tester) async {
    await open(tester);
    expect(find.textContaining('Nessuna nuova uscita negli ultimi 90 giorni'), findsOneWidget);
    expect(find.text('Mai controllato'), findsOneWidget);
    expect(find.byTooltip('Artisti seguiti'), findsOneWidget);
    expect(find.byTooltip('Controlla ora'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('followed-artists-link')));
    await _settle(tester);
    expect(find.byType(FollowedArtistsScreen), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.textContaining('Non segui ancora nessun artista'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cerca'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerca'));
    await _settle(tester);
    // F-1866: the Search tab, not a second Search page (search_entry_points_test has the shell).
    expect(find.byType(SearchScreen), findsNothing);
    final container = ProviderScope.containerOf(tester.element(find.byType(NewReleasesScreen, skipOffstage: false)));
    expect(container.read(navIndexProvider), NavTab.search.index);
    expect(container.read(searchSectionProvider), SearchSection.music);
    await close(tester);
  });

  testWidgets('a new release opens the online album and moves to «Già viste»', (tester) async {
    await open(tester, seed: () => seedNewRelease(h.db, _lucio, 'MPREb_1', 'Volevo'));
    expect(_hero, findsOneWidget);
    expect(find.text('Già viste'), findsNothing);
    await tester.tap(_hero);
    await _settle(tester);
    expect(find.byType(OnlineAlbumScreen), findsOneWidget);
    expect(await tester.runAsync(() => checks.releases.countNew()), 0);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(tester);
    expect(_hero, findsNothing);
    expect(find.text('Già viste'), findsOneWidget);
    expect(_row('MPREb_1'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the first new one is large, the other new ones in the grid, the opened in rows', (tester) async {
    await openWith(tester, [
      _release('a', 'Alba sul molo'),
      _release('b', 'Fuori stagione'),
      _release('c', 'Ritorno a casa', isNew: false, seen: DateTime(2026, 12, 12)),
    ]);
    expect(find.descendant(of: _hero, matching: find.text('Alba sul molo')), findsOneWidget);
    expect(find.text('Lucio Corsi, album, trovata ieri'), findsOneWidget);
    expect(find.text('Da ascoltare'), findsOneWidget);
    expect(_cell('a'), findsNothing);
    expect(_cell('b'), findsOneWidget);
    expect(find.text('Già viste'), findsOneWidget);
    expect(find.text('Lucio Corsi, album, trovata: 12 dicembre'), findsOneWidget);
    expect(_row('c'), findsOneWidget);
    // One artist: no filter.
    expect(find.byType(ArtistFilterRow), findsNothing);
    await close(tester);
  });

  testWidgets('nothing new: no large one and no «Da ascoltare»', (tester) async {
    await openWith(tester, [_release('c', 'Ritorno a casa', isNew: false)]);
    expect(_hero, findsNothing);
    expect(find.text('Da ascoltare'), findsNothing);
    expect(_row('c'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the artist photos filter and announce the selection', (tester) async {
    await openWith(tester, [
      _release('a', 'Volevo'),
      _release('b', 'Will of the People', artistId: 'UCm', artist: 'Muse'),
    ]);
    final muse = find.byKey(const ValueKey('release-artist-UCm'));
    final all = find.byKey(const ValueKey('release-artist-all'));
    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(all), isSemantics(label: 'Tutti', isButton: true, isSelected: true));
    await tester.tap(muse);
    await _settle(tester);
    expect(tester.getSemantics(muse), isSemantics(label: 'Muse', isSelected: true));
    expect(find.descendant(of: _hero, matching: find.text('Will of the People')), findsOneWidget);
    expect(find.text('Volevo'), findsNothing);
    await tester.tap(all);
    await _settle(tester);
    expect(find.text('Volevo'), findsOneWidget);
    handle.dispose();
    await close(tester);
  });

  testWidgets('the pause asked by YouTube shows above the releases', (tester) async {
    await openWith(tester, [_release('a', 'Volevo')],
        seed: () => h.store.writeReleasesRetryAt(_now.add(const Duration(hours: 1)).millisecondsSinceEpoch));
    final pause = find.byKey(const ValueKey('check-pause'));
    expect(pause, findsOneWidget);
    expect(tester.getTopLeft(pause).dy, lessThan(tester.getTopLeft(_hero).dy));
    expect(tester.getTopLeft(find.byKey(const ValueKey('last-check'))).dy, greaterThan(tester.getBottomLeft(_hero).dy));
    await close(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('grid covers are equal squares on the page margin, text at $scale', (tester) async {
      await openWith(tester, [
        _release('a', 'Alba'),
        _release('b', 'Corta'),
        _release('c', 'Un disco dal titolo molto lungo davvero', artist: 'La Rappresentante di Lista'),
      ], textScale: scale, size: const Size(390, 1800));
      Rect cover(String id) => tester.getRect(find.descendant(of: _cell(id), matching: find.byType(NetThumbnail)));
      expect(cover('b').width, closeTo(cover('b').height, 0.01));
      expect(cover('c').size, cover('b').size);
      expect(cover('c').top, cover('b').top);
      expect(cover('b').left, CcDims.margin);
      expect(cover('c').right, closeTo(390 - CcDims.margin, 0.01));
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }

  testWidgets('a word wider than the box is cut with an ellipsis, never split', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Center(child: SizedBox(width: 100, child: WholeWordsText('La Rappresentante di Lista', maxLines: 3)))));
    final shown = tester.widget<Text>(find.byType(Text));
    expect(shown.data, matches(RegExp('^La R[a-z]*\u2026\$')));
    expect(shown.semanticsLabel, 'La Rappresentante di Lista');
  });

  testWidgets('wide page: the large cover is at the left, the text beside it', (tester) async {
    await openWith(tester, [_release('a', 'Alba sul molo')], size: const Size(1280, 800));
    final cover = tester.getRect(find.descendant(of: _hero, matching: find.byType(NetThumbnail)));
    final title = tester.getRect(find.text('Alba sul molo'));
    final when = tester.getRect(find.text('Album, trovata ieri'));
    expect(cover.width, ReleaseHero.sideCover);
    expect(title.left, greaterThan(cover.right));
    expect((title.top + when.bottom) / 2, closeTo(cover.center.dy, 1));
    await close(tester);
  });

  testWidgets('200% text on 360 dp: no overflow', (tester) async {
    const long = 'Un disco dal titolo molto lungo davvero';
    await openWith(
      tester,
      [
        _release('a', long),
        _release('b', long, artistId: 'UCm', artist: 'Un artista dal nome lunghissimo'),
        _release('c', long),
        _release('d', long, isNew: false),
      ],
      textScale: 2,
      size: const Size(360, 800),
    );
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await _settle(tester);
    }
    expect(tester.takeException(), isNull);
    expect(_row('d'), findsOneWidget);
    await close(tester);
  });

  test('when it was found: calendar days, then the date', () async {
    await initializeDateFormatting('it');
    final l = lookupAppLocalizations(const Locale('it'));
    String label(DateTime seen) => releaseFoundLabel(l, 'it', seen.millisecondsSinceEpoch, _now);
    expect(label(DateTime(2026, 12, 28, 0, 0)), 'trovata oggi');
    expect(label(DateTime(2026, 12, 27, 23, 59)), 'trovata ieri');
    expect(label(DateTime(2026, 12, 26, 23, 59)), 'trovata 2 giorni fa');
    expect(label(DateTime(2026, 12, 22)), 'trovata 6 giorni fa');
    expect(label(DateTime(2026, 12, 21)), 'trovata: 21 dicembre');
    expect(label(DateTime(2025, 11, 3)), 'trovata: 3 novembre 2025');
  });

  testWidgets('«Controlla ora» with YouTube answering 429 says when it will try again', (tester) async {
    await open(
      tester,
      seed: () => checks.follows.follow(_lucio),
      fetch: (_) async => throw const YtException(YtErrorKind.rateLimited, 'HTTP 429'),
    );
    await tester.tap(find.byKey(const ValueKey('check-now')));
    await _settle(tester);
    expect(checks.asked, ['UCl']);
    expect(find.textContaining('YouTube chiede una pausa: riprovo alle'), findsWidgets);
    expect(find.byKey(const ValueKey('check-pause')), findsOneWidget);
    expect(h.store.releasesRetryAt, isNotNull);
    await close(tester);
  });

  testWidgets('«Controlla ora» with nothing new says so and stores the time', (tester) async {
    await open(tester, seed: () => checks.follows.follow(_lucio));
    await tester.tap(find.byKey(const ValueKey('check-now')));
    await _settle(tester);
    expect(find.text('Nessuna nuova uscita'), findsOneWidget);
    expect(find.textContaining('Ultimo controllo:'), findsOneWidget);
    expect(find.text('Mai controllato'), findsNothing);
    await close(tester);
  });

  testWidgets('the library has an «Artisti seguiti» entry that opens the list', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 4);
    checks = FakeChecks(h.db, h.store);
    await tester.runAsync(() => checks.follows.follow(_muse));
    await h.pump(tester, const LibraryScreen(), extraOverrides: [checks.override]);
    await _settle(tester);
    expect(find.text('Artisti seguiti'), findsOneWidget);
    expect(find.bySemanticsLabel('Artisti seguiti, 1 artista'), findsOneWidget);
    await tester.tap(find.text('Artisti seguiti'));
    await _settle(tester);
    expect(find.byType(FollowedArtistsScreen), findsOneWidget);
    expect(find.text('Muse'), findsOneWidget);
    await close(tester);
  });

  testWidgets('300 releases build only the visible rows, 960 wide on a big screen', (tester) async {
    final many = [
      for (var i = 0; i < 300; i++)
        RecentRelease(
          ArtistRelease(browseId: 'MPREb_$i', artistId: 'UCl', title: 'Disco $i', kind: 0, firstSeenAt: 0, isNew: false, groupKey: 'disco $i'),
          'Lucio Corsi',
          false,
          0,
        ),
    ];
    tester.view.physicalSize = const Size(1920, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester);
    checks = FakeChecks(h.db, h.store);
    await h.pump(tester, const NewReleasesScreen(),
        extraOverrides: [checks.override, recentReleasesProvider.overrideWith((ref, days) => Stream.value(many))]);
    await _settle(tester);
    final rows = find.byWidgetPredicate((w) => w is ListTile && '${w.key}'.contains('release-row-'), skipOffstage: false);
    expect(rows, findsWidgets);
    expect(rows.evaluate().length, lessThan(30));
    expect(tester.getSize(rows.first).width, 960);
    expect(_hero, findsNothing);
    await close(tester);
  });
}
