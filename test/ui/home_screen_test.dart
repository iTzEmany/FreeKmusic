import 'dart:async';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/clock.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/data/repositories/track_repository.dart' show TrackRepository;
import 'package:codecore/data/repositories/smart_playlist_repository.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/page_frame.dart';
import 'package:codecore/ui/widgets/play_buttons.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:codecore/ui/widgets/shelf_scroller.dart';
import 'package:codecore/ui/screens/home/home_blocks.dart' show ShortcutsRow;
import 'package:codecore/ui/screens/home/highlights_top.dart';
import 'package:codecore/ui/screens/home/home_row.dart';
import 'package:codecore/ui/screens/home/home_screen.dart';
import 'package:codecore/ui/widgets/marquee_text.dart';
import 'package:codecore/ui/screens/library/album_detail_screen.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/favorites_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/radio_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/providers/list_shuffle_providers.dart' show libraryListKey, listShuffleProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Finder _inShortcuts(String label) =>
    find.descendant(of: find.byType(ShortcutsRow), matching: find.text(label));

void main() {
  testWidgets('home without music: empty state with add folder', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    expect(find.text('Aggiungi la tua cartella musicale'), findsOneWidget);
    await h.dispose(tester);
  });

  Future<Harness> openHome(WidgetTester tester, {int tracks = 4}) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: tracks);
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    return h;
  }

  testWidgets('Play is reachable by a semantic tap (TalkBack)', (tester) async {
    final h = await openHome(tester);
    final handle = tester.ensureSemantics();
    tester.semantics.tap(find.semantics.byLabel('Riproduci'));
    await _settle(tester);
    expect(h.handler.queueIds, hasLength(4));
    handle.dispose();
    await h.dispose(tester);
  });

  testWidgets('at rest the Home runs no ticker (F-702)', (tester) async {
    final h = await openHome(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.binding.transientCallbackCount, 0);
    await h.dispose(tester);
  });

  testWidgets('a long Riprendi title wraps under the wheel: no marquee, no ticker', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(
      () => (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 2'))).write(
        const TracksCompanion(
          title: Value('A very long title that cannot fit under a small cover at all'),
          resumePositionMs: Value(60000),
          lastPlayedAt: Value(1000),
        ),
      ),
    );
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MarqueeText), findsNothing);
    await tester.pump(const Duration(minutes: 1));
    expect(tester.binding.transientCallbackCount, 0);
    await h.dispose(tester);
  });

  testWidgets('the header has no Registro and no Impostazioni: both live in the settings tab', (tester) async {
    final h = await openHome(tester);
    expect(find.byTooltip('Registro'), findsNothing);
    expect(find.byTooltip('Impostazioni'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('the shuffle title fits at text scale 2.0', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const HomeScreen(), textScale: 2);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(PlayCircleButton), findsOneWidget);
    // displaySmall is 36 sp: at 2.0 one line is ~86 px, so >100 means it wrapped.
    expect(
      tester.getSize(find.text('Casuale su tutto')).height,
      greaterThan(100),
    );
    await h.dispose(tester);
  });

  testWidgets('home with music: shuffle hero, shortcuts, fan, no Riprendi', (
    tester,
  ) async {
    final h = await openHome(tester);
    expect(find.text('Casuale su tutto'), findsOneWidget);
    expect(find.textContaining('4 brani'), findsOneWidget);
    expect(find.textContaining('Preferiti'), findsOneWidget);
    expect(find.text('Aggiunti da poco'), findsOneWidget);
    expect(find.text('Riprendi'), findsNothing);
    expect(find.textContaining(' · '), findsNothing);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the shuffle button in Home only changes the mode', (
    tester,
  ) async {
    final h = await openHome(tester);
    await tester.tap(find.text('Casuale su tutto'));
    await _settle(tester);
    expect(
      h.handler.shuffleEnabled,
      isFalse,
      reason: 'the title is not a button',
    );
    await tester.tap(find.byIcon(Icons.shuffle_rounded));
    await _settle(tester);
    expect(
      h.handler.shuffleEnabled,
      isFalse,
      reason: 'the library is not playing: only its own mode changes (D-534)',
    );
    expect(h.handler.queueIds, isEmpty, reason: 'nothing starts');
    expect(find.textContaining('almeno 5 brani'), findsOneWidget, reason: 'the reason shows');
    final c = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    expect(c.read(listShuffleProvider(libraryListKey)), ShuffleMode.shuffle);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    expect(h.handler.shuffleEnabled, isTrue, reason: 'Play applies the mode');
    // Now the library plays: the button changes the real queue.
    await tester.tap(find.byIcon(Icons.shuffle_rounded));
    await _settle(tester);
    // 4 tracks are too few for Shuffle+: the Home's list stays on shuffle (D-767).
    expect(h.handler.shuffleEnabled, isTrue);
    expect(c.read(listShuffleProvider(libraryListKey)), ShuffleMode.shuffle);
    await h.dispose(tester);
  });

  testWidgets('the Shuffle+ reason shows at every tap on the Home, not on another list (D-768, D-770)', (
    tester,
  ) async {
    final h = await openHome(tester); // 4 tracks: Shuffle+ is out
    final reason = find.textContaining('almeno 5 brani');
    final messenger = ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byIcon(Icons.shuffle_rounded));
      await _settle(tester);
      expect(reason, findsOneWidget, reason: 'tap $i');
      messenger.hideCurrentSnackBar();
      await _settle(tester);
      expect(reason, findsNothing);
    }
    // The library plays now; another list's pill keeps the once-per-session rule.
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    await h.pump(tester, const Scaffold(body: ShufflePill(ids: [1, 2, 3])));
    await tester.tap(find.byType(ShufflePill)); // shuffle
    await _settle(tester);
    await tester.tap(find.byType(ShufflePill)); // off, with a reason already given
    await _settle(tester);
    expect(reason, findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'the Home shuffle button reaches Shuffle+ on a library of 6 while 2 tracks play (D-137)',
    (tester) async {
      final h = await openHome(tester, tracks: 6);
      final ids = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
          .map((t) => t.id)
          .toList();
      // Only 2 tracks are in the queue, but the button works on the library.
      await tester.runAsync(() => h.handler.playQueue([for (final i in ids.take(2).toList()) QueueId(i)], 0));
      final c = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      // The Home's list starts on shuffle: one tap reaches Shuffle+.
      await tester.tap(find.byIcon(Icons.shuffle_rounded));
      await _settle(tester);
      expect(c.read(listShuffleProvider(libraryListKey)), ShuffleMode.plus);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await _settle(tester);
      expect(c.read(settingsProvider).shufflePlus, isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets('the Playlist tile counts what the Playlist page lists: normal and smart', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await tester.runAsync(() async {
      await h.db.into(h.db.playlists).insert(PlaylistsCompanion.insert(name: 'Rock', createdAt: 1));
      await SmartPlaylistRepository(h.db, TrackRepository(h.db)).create(name: 'Via', rules: '', sort: SmartSort.title, limit: null);
    });
    final handle = tester.ensureSemantics();
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    expect(find.bySemanticsLabel('Playlist, 2 playlist'), findsOneWidget);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('each shortcut is one box with one spoken label', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await openHome(tester);
    for (final label in [
      'Preferiti, 0 brani',
      'Playlist, 0 playlist',
      'Radio, In diretta',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('at 360 dp Favorites, Playlist and Radio share one row', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    final tops = {for (final l in ['Preferiti', 'Playlist', 'Radio']) tester.getRect(_inShortcuts(l)).top};
    expect(tops.length, 1);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('Play starts the library on shuffle (D-767)', (
    tester,
  ) async {
    final h = await openHome(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    expect(h.handler.shuffleEnabled, isTrue);
    expect(h.handler.queueIds, hasLength(4));
    await h.dispose(tester);
  });

  testWidgets('Play with shuffle on keeps shuffle on and starts the library', (
    tester,
  ) async {
    final h = await openHome(tester);
    await tester.tap(find.byIcon(Icons.shuffle_rounded));
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    expect(h.handler.shuffleEnabled, isTrue);
    expect(h.handler.queueIds, hasLength(4));
    await h.dispose(tester);
  });

  testWidgets(
    'the fan opens on the first tap and opens the album on the second',
    (tester) async {
      final h = await openHome(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('fan-cover-0')));
      await tester.tap(
        find.byKey(const ValueKey('fan-cover-1')),
        warnIfMissed: false,
      );
      await _settle(tester);
      expect(find.byType(AlbumDetailScreen), findsNothing);
      await tester.tap(find.byKey(const ValueKey('fan-cover-0')));
      await _settle(tester);
      expect(find.byType(AlbumDetailScreen), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('the closed fan opens from the accessibility tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = await openHome(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('fan-cover-0')));
    await tester.pump();
    tester.semantics.performAction(
      find.semantics.byLabel(RegExp('Mostra i brani aggiunti da poco')),
      SemanticsAction.tap,
    );
    await _settle(tester);
    expect(
      find.bySemanticsLabel(RegExp('Mostra i brani aggiunti da poco')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('fan-cover-0')));
    await _settle(tester);
    expect(find.byType(AlbumDetailScreen), findsOneWidget);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets(
    'Riprendi shows a track left in the middle with the minutes left',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4);
      await tester.runAsync(
        () => (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 2')))
            .write(
              const TracksCompanion(
                resumePositionMs: Value(60000),
                lastPlayedAt: Value(1000),
              ),
            ),
      );
      await h.pump(tester, const HomeScreen());
      await _settle(tester);
      expect(find.text('Riprendi'), findsWidgets);
      expect(find.text('Song 2'), findsOneWidget);
      // 185 s long, 60 s in: 125 s left rounds up to 3 minutes.
      expect(find.text('Mancano 3 minuti'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets('Riprendi shows the playing queue as «brano n di m»', (
    tester,
  ) async {
    final h = await openHome(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    final row = find.byKey(const ValueKey('resume-track'));
    expect(row, findsOneWidget);
    // The playing item is the big one in the middle: its subtitle is under the ring.
    expect(find.textContaining(RegExp(r'rano \d di 4')), findsOneWidget);
    await h.dispose(tester);
  });

  /// Plays/idle times far in the past, so the albums count as «da riscoprire».
  Future<Harness> openRanked(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    nowMsOverride = () => DateTime(2026, 12, 15, 9).millisecondsSinceEpoch;
    addTearDown(() => nowMsOverride = null);
    final h = await Harness.create(tester, tracks: 4);
    final plays = {'Song 3': 9, 'Song 1': 5, 'Song 0': 2, 'Song 2': 1};
    await tester.runAsync(() async {
      for (final e in plays.entries) {
        await (h.db.update(
          h.db.tracks,
        )..where((t) => t.title.equals(e.key))).write(
          TracksCompanion(
            playCount: Value(e.value),
            lastPlayedAt: const Value(1000),
          ),
        );
      }
      // This month's listens (the ranking): 9, 5, 2 and 1, on the 1st at noon.
      final rows = await h.db.select(h.db.tracks).get();
      final repo = PlayHistoryRepository(h.db);
      var n = 0;
      for (final e in plays.entries) {
        final id = rows.firstWhere((t) => t.title == e.key).id;
        for (var k = 0; k < e.value; k++) {
          await repo.start(id, DateTime(2026, 12, 1, 12, n++).millisecondsSinceEpoch, msPlayed: 60000);
        }
      }
      // Song 2 is also left in the middle.
      await (h.db.update(h.db.tracks)..where((t) => t.title.equals('Song 2')))
          .write(const TracksCompanion(resumePositionMs: Value(60000)));
    });
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    return h;
  }

  double y(WidgetTester t, Finder f) => t.getTopLeft(f.first).dy;

  testWidgets('shortcut titles stay whole at 360 dp and text scale 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const HomeScreen(), textScale: 2);
    await _settle(tester);
    expect(find.text('Preferiti'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  testWidgets('the blocks have no dividers and merge each row', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await openRanked(tester);
    expect(find.byType(HomeBlock), findsNWidgets(6)); // month, ranking, artists, rediscover + 2
    expect(find.byType(Divider), findsNothing);
    expect(
      find.descendant(
        of: find.byType(HomeBlock),
        matching: find.text('I più ascoltati  Dicembre', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'^1, Song 3, .*, 9 ascolti$')), findsOneWidget);
    await h.dispose(tester);
    handle.dispose();
  });

  testWidgets('«I più ascoltati» lists the month\'s top 3, most listened first', (
    tester,
  ) async {
    final h = await openRanked(tester);
    final header = y(tester, find.text('I più ascoltati  Dicembre', findRichText: true));
    final rediscover = y(tester, find.text('Da riscoprire'));
    double row(String title) => tester
        .getTopLeft(
          find
              .descendant(of: find.byType(HighlightsTop), matching: find.text(title))
              .last,
        )
        .dy;
    expect(row('Song 3'), greaterThan(header));
    expect(row('Song 1'), greaterThan(row('Song 3')));
    expect(row('Song 0'), greaterThan(row('Song 1')));
    expect(row('Song 0'), lessThan(rediscover));
    // The fourth is cut: Song 2 shows only in «Riprendi», above the header.
    expect(find.text('Song 2'), findsOneWidget);
    expect(y(tester, find.text('Song 2')), lessThan(header));
    await h.dispose(tester);
  });

  testWidgets(
    '«Da riscoprire» lists old, often played albums, most played first',
    (tester) async {
      final h = await openRanked(tester);
      final header = y(tester, find.text('Da riscoprire'));
      // Album 1 = Songs 1+3 (14 plays), Album 0 = Songs 0+2 (3 plays).
      final a1 = tester.getTopLeft(find.text('Album 1').last).dy;
      final a0 = tester.getTopLeft(find.text('Album 0').last).dy;
      expect(a1, greaterThan(header));
      expect(a0, greaterThan(a1));
      await h.dispose(tester);
    },
  );

  testWidgets('«Riprendi» keeps the queue item and the album', (tester) async {
    final h = await openRanked(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await _settle(tester);
    expect(find.byKey(const ValueKey('resume-track')), findsOneWidget);
    expect(find.byKey(const ValueKey('resume-album')), findsOneWidget);
    expect(find.byKey(const ValueKey('resume-podcast')), findsNothing);
    expect(find.byKey(const ValueKey('resume-radio')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('wide window: Home uses the width, shelves of covers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 4);
    await h.pump(tester, const HomeScreen());
    await _settle(tester);
    expect(
      tester.getSize(find.byType(ListView).first).width,
      PageFrame.maxWidth - 32, // from 1168 px the frame adds 16 px a side
    );
    expect(find.byType(ShelfScroller), findsWidgets, reason: 'shelves, not the fan');
    expect(find.byKey(const ValueKey('fan-cover-0')), findsNothing);
    await h.dispose(tester);
  });

  for (final w in [1000.0, 1100.0]) {
    testWidgets('window $w px with the sidebar: the shelf keeps full-size tiles', (tester) async {
      tester.view.physicalSize = Size(w, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4);
      await h.pump(
        tester,
        const Row(children: [
          SizedBox(width: CcDims.sidebarWidth),
          Expanded(child: HomeScreen()),
        ]),
      );
      await _settle(tester);
      expect(find.byKey(const ValueKey('fan-cover-0')), findsNothing);
      final covers = find.descendant(
        of: find.byType(ShelfScroller).last,
        matching: find.byType(InkWell),
      );
      expect(covers, findsWidgets);
      Rect r(int i) => tester.getRect(covers.at(i));
      for (var i = 0; i < covers.evaluate().length; i++) {
        expect(r(i).width, greaterThanOrEqualTo(96));
        if (i > 0) expect(r(i).left, greaterThanOrEqualTo(r(i - 1).right));
      }
      await h.dispose(tester);
    });
  }

  for (final (label, page) in <(String, Type)>[
    ('Preferiti', FavoritesScreen),
    ('Playlist', PlaylistsScreen),
  ]) {
    testWidgets('the «$label» shortcut opens its page', (tester) async {
      final h = await openHome(tester);
      await tester.tap(_inShortcuts(label));
      await _settle(tester);
      expect(
        find.byWidgetPredicate((w) => w.runtimeType == page),
        findsOneWidget,
      );
      await h.dispose(tester);
    });
  }

  for (final saved in [0, 3]) {
    testWidgets('the «Radio» shortcut with $saved saved opens ${saved == 0 ? 'Search › Radio' : 'its page'}', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4, radio: true);
      await tester.runAsync(() async {
        for (var i = 0; i < saved; i++) {
          await RadioRepository(h.db).save(RadioStation(id: 's$i', name: 'Radio $i', streamUrl: 'http://radio.test/$i'));
        }
      });
      await h.pump(
        tester,
        const HomeScreen(),
        extraOverrides: [radioRefreshProvider.overrideWithValue(() async => false)],
      );
      await _settle(tester);
      await tester.tap(_inShortcuts('Radio'));
      await _settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      expect(find.byType(RadioScreen), saved == 0 ? findsNothing : findsOneWidget);
      if (saved == 0) expect(container.read(searchSectionProvider), SearchSection.radio);
      await h.dispose(tester);
    });
  }

  for (final (what, stations) in <(String, Stream<List<SavedRadio>> Function())>[
    ('not read yet', () => Stream.fromFuture(Completer<List<SavedRadio>>().future)),
    ('unreadable', () => Stream.error(StateError('db'))),
  ]) {
    testWidgets('the «Radio» shortcut with the saved list $what opens its page', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester, tracks: 4, radio: true);
      await h.pump(tester, const HomeScreen(), extraOverrides: [
        savedRadiosProvider.overrideWith((ref) => stations()),
        radioRefreshProvider.overrideWithValue(() async => false),
      ]);
      await _settle(tester);
      await tester.tap(_inShortcuts('Radio'));
      await _settle(tester);
      expect(find.byType(RadioScreen), findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('«Tutti» in «Aggiunti da poco» opens all tracks by date', (
    tester,
  ) async {
    final h = await openHome(tester);
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Aggiunti da poco'),
          matching: find.byType(HomeBlock),
        ),
        matching: find.text('Tutti'),
      ),
    );
    await _settle(tester);
    final screen = tester.widget<AllTracksScreen>(find.byType(AllTracksScreen));
    expect(screen.initialSort, SortSpec.added);
    await h.dispose(tester);
  });

  testWidgets('a «I più ascoltati» row plays the ranked list from that row', (
    tester,
  ) async {
    final h = await openRanked(tester);
    final song1 = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!
        .firstWhere((t) => t.title == 'Song 1')
        .id;
    await tester.tap(
      find.descendant(of: find.byType(HighlightsTop), matching: find.text('Song 1')),
    );
    await _settle(tester);
    expect(h.handler.queueIds, hasLength(4));
    expect(h.handler.queueIds[h.handler.currentIndex], song1);
    await h.dispose(tester);
  });

  testWidgets('a «Da riscoprire» row opens that album', (tester) async {
    final h = await openRanked(tester);
    await tester.tap(find.text('Album 1').last);
    await _settle(tester);
    expect(find.byType(AlbumDetailScreen), findsOneWidget);
    await h.dispose(tester);
  });
}
