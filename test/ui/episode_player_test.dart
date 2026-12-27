// Phase 272.2 and the episode share of 272.5: the episode player.
import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/services/audio/remote_transport.dart';
import 'package:codecore/services/audio/episode_skips.dart';
import 'package:codecore/ui/screens/now_playing/episode_panels.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/player_panels.dart';
import 'package:codecore/providers/nav_providers.dart' show SidePanel;
import 'package:codecore/ui/shell/side_panel.dart';
import 'package:codecore/ui/widgets/chapter_track_shape.dart';
import 'package:codecore/ui/widgets/mini_player.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/skip_icon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/ui/widgets/track_art.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/episode_fixture.dart';
import '../support/temp_dir.dart';

class _Jam implements RemoteTransport {
  final seeks = <Duration>[];
  @override
  RemoteStatus get status => const RemoteStatus(title: 'Jam song', duration: Duration(minutes: 4), position: Duration(minutes: 2), playing: true);
  @override
  Stream<RemoteStatus> get changes => const Stream.empty();
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> next() async {}
  @override
  Future<void> previous() async {}
  @override
  Future<void> seek(Duration position) async => seeks.add(position);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    // The chapters come from a file: real time, then a frame.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _until(WidgetTester t, Finder f) async {
  // Ends as soon as it is there: the bound only matters on a loaded machine.
  for (var i = 0; i < 300 && f.evaluate().isEmpty; i++) {
    await _settle(t);
  }
}

Future<(Harness, EpisodeFixture)> _open(
  WidgetTester t, {
  bool chapters = true,
  bool description = true,
  bool many = false,
  Widget screen = const NowPlayingScreen(),
  Size size = const Size(411, 850),
  double textScale = 1,
}) async {
  debugIsDesktopOverride = false;
  addTearDown(() => debugIsDesktopOverride = null);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 2);
  final f = await EpisodeFixture.create(t, h, tempDir(), chapters: chapters, description: description, many: many);
  await t.runAsync(() => h.handler.playQueue([QueueId(f.track.id)], 0));
  await h.pump(t, screen, textScale: textScale, extraOverrides: f.overrides);
  h.backend.durC.add(const Duration(minutes: 45, seconds: 36));
  await _settle(t);
  // The store's file is read on real time: wait for the chip, not for a number of turns.
  if (chapters && screen is NowPlayingScreen) await _until(t, find.text('1 di 6'));
  return (h, f);
}

Future<void> _panels(WidgetTester t, PlayerPanel panel) async {
  showPlayerPanels(t.element(find.byType(NowPlayingScreen)), panel).ignore();
  await _settle(t);
}

Finder _inShell(String label) => find.descendant(of: find.byType(PanelShell), matching: find.text(label));

void main() {
  test('skips stay inside the episode', () {
    const length = Duration(minutes: 10);
    const s = Duration(seconds: 1);
    expect(skipTarget(s * 5, -kEpisodeSkipBack, length), Duration.zero);
    expect(skipTarget(s * 100, kEpisodeSkipAhead, length), s * 130);
    expect(skipTarget(s * 590, kEpisodeSkipAhead, length), length - s);
    // Already in the last second: «Avanti» does not go back.
    expect(skipTarget(length, kEpisodeSkipAhead, length), length);
    expect(skipTarget(s * 100, kEpisodeSkipAhead, null), s * 130);
    expect(skipTarget(const Duration(hours: 2, minutes: 59), kEpisodeSkipAhead, const Duration(hours: 3)), const Duration(hours: 2, minutes: 59, seconds: 30));
  });

  test('the bar is cut only where a chapter begins inside it', () {
    expect(ChapterTrackShape.segments(const [0, 0.25, 1.2]), const [(0.0, 0.25), (0.25, 1.0)]);
    expect(ChapterTrackShape.segments(const [0]), const [(0.0, 1.0)]);
  });

  test('the episode tabs follow the chapters', () {
    expect(episodePanels(chapters: false), isNot(contains(PlayerPanel.chapters)));
    expect(episodePanels(chapters: true).length, 4);
  });

  testWidgets('heading, chapter, skips; no shuffle, repeat, karaoke or lyrics', (t) async {
    final (h, _) = await _open(t);
    expect(find.text(kTestEpisodeTitle), findsOneWidget);
    expect(find.textContaining('Voci di costa, 3 dic'), findsOneWidget);
    expect(find.text('Prima di cominciare'), findsOneWidget);
    expect(find.text('1 di 6'), findsOneWidget);
    expect(find.byTooltip('Indietro di 15 secondi'), findsOneWidget);
    expect(find.byTooltip('Avanti di 30 secondi'), findsOneWidget);
    expect(find.byTooltip('Brano precedente'), findsOneWidget);
    expect(find.byTooltip('Brano successivo'), findsOneWidget);
    expect(find.byIcon(Icons.repeat_rounded), findsNothing);
    expect(find.byIcon(Icons.shuffle_rounded), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the two skips seek, from the buttons and from Shift+arrows', (t) async {
    final (h, _) = await _open(t);
    await t.tap(find.byTooltip('Avanti di 30 secondi'));
    await t.tap(find.byTooltip('Avanti di 30 secondi'));
    await _settle(t);
    expect(h.handler.place.at, const Duration(seconds: 60));
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _settle(t);
    expect(h.handler.place.at, const Duration(seconds: 45));
    await h.dispose(t);
  });

  testWidgets('the panels of an episode; a time can be taken back', (t) async {
    final (h, _) = await _open(t);
    await _panels(t, PlayerPanel.lyrics); // no such panel: the first one
    for (final label in ['Episodio', 'Capitoli', 'Altri episodi', 'Coda']) {
      expect(_inShell(label), findsWidgets, reason: label);
    }
    expect(_inShell('Testo'), findsNothing);
    expect(_inShell('Curiosità'), findsNothing);
    expect(_inShell('Crediti'), findsNothing);
    expect(find.byType(EpisodeInfoPanel), findsOneWidget);
    await t.tapOnText(find.textRange.ofSubstring('11:45'));
    await _settle(t);
    expect(h.handler.place.at, const Duration(minutes: 11, seconds: 45));
    expect(find.text('Spostato a 11:45'), findsOneWidget);
    await t.tap(find.text('Annulla'));
    await _settle(t);
    expect(h.handler.place.at, Duration.zero);

    await t.tap(_inShell('Capitoli').last);
    await _settle(t);
    await t.tap(find.descendant(of: find.byType(ChaptersPanel), matching: find.text('Il guardiano')));
    await _settle(t);
    expect(h.handler.place.at, const Duration(minutes: 20, seconds: 15));

    await t.tap(_inShell('Altri episodi').last);
    await _settle(t);
    expect(find.descendant(of: find.byType(OtherEpisodesPanel), matching: find.text('Miami, seconda parte')), findsOneWidget);
    expect(find.textContaining('Il prossimo'), findsOneWidget);
    expect(find.descendant(of: find.byType(OtherEpisodesPanel), matching: find.text(kTestEpisodeTitle)), findsNothing);
    expect(find.text('Vai al podcast'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('«Altri episodi»: the next, the older ones, then the other newer', (t) async {
    final (h, _) = await _open(t, many: true);
    await _panels(t, PlayerPanel.others);
    final titles = ['Miami, seconda parte', 'Milano, 14 maggio 1977', 'Il più vecchio', 'Il più nuovo'];
    final tops = [
      for (final title in titles)
        t.getTopLeft(find.descendant(of: find.byType(OtherEpisodesPanel), matching: find.text(title))).dy,
    ];
    expect(tops, [...tops]..sort());
    await h.dispose(t);
  });

  testWidgets('a chapter tapped while paused plays', (t) async {
    final (h, _) = await _open(t);
    await t.runAsync(h.handler.pause);
    await _panels(t, PlayerPanel.chapters);
    expect(h.backend.playing, isFalse);
    await t.tap(find.descendant(of: find.byType(ChaptersPanel), matching: find.text('Il guardiano')));
    await _settle(t);
    expect(h.backend.playing, isTrue);
    await h.dispose(t);
  });

  testWidgets('«Annulla» after another episode started leaves its place alone', (t) async {
    final (h, _) = await _open(t);
    await _panels(t, PlayerPanel.episode);
    await t.tapOnText(find.textRange.ofSubstring('11:45'));
    await _settle(t);
    final other = await t.runAsync(() async {
      final repo = PodcastRepository(h.db);
      final id = (await h.db.select(h.db.podcasts).get()).single.id;
      return repo.playableTrack((await repo.episodeByGuid(id, 'old'))!.id);
    });
    await t.runAsync(() => h.handler.playQueue([QueueId(other!.id)], 0));
    await t.runAsync(() => h.handler.seek(const Duration(minutes: 3)));
    await _settle(t);
    await t.tap(find.text('Annulla'));
    await _settle(t);
    expect(h.handler.place.at, const Duration(minutes: 3));
    await h.dispose(t);
  });

  testWidgets('in a Jam the skips do nothing: never a seek from the local place', (t) async {
    final (h, _) = await _open(t);
    final jam = _Jam();
    h.handler.attachRemote(jam);
    await t.runAsync(h.handler.fastForward);
    await t.runAsync(h.handler.rewind);
    expect(jam.seeks, isEmpty);
    h.handler.attachRemote(null);
    await h.dispose(t);
  });

  testWidgets('computer side panel: one «Episodio» heading', (t) async {
    final (h, _) = await _open(t, screen: const Scaffold(body: SidePanelView(panel: SidePanel.info)));
    expect(find.byType(EpisodeInfoPanel), findsOneWidget);
    expect(find.text('Episodio'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('many chapters on a narrow bar: the track is still drawn', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: SliderTheme(
              data: SliderThemeData(trackShape: ChapterTrackShape([for (var i = 1; i < 200; i++) i / 200])),
              child: Slider(value: 0.5, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    ));
    expect(
      find.byType(Slider),
      paints..something((method, args) => method == #drawRRect && (args.first as RRect).width > 250),
    );
  });

  testWidgets('without chapters nor description', (t) async {
    final (h, _) = await _open(t, chapters: false, description: false);
    expect(find.byIcon(Icons.format_list_bulleted_rounded), findsNothing);
    expect(t.widget<SliderTheme>(find.ancestor(of: find.byType(Slider), matching: find.byType(SliderTheme)).first).data.trackShape,
        isNot(isA<ChapterTrackShape>()));
    await _panels(t, PlayerPanel.chapters);
    expect(_inShell('Capitoli'), findsNothing);
    expect(find.text('Nessuna descrizione'), findsOneWidget);
    expect(find.text('Pagina dell’episodio'), findsOneWidget);
    expect(find.textContaining('in streaming'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a song after an episode and back: panels, buttons and notification follow', (t) async {
    final (h, f) = await _open(t);
    List<String> actions() => [for (final c in h.handler.playbackState.value.controls) c.action.name];
    expect(actions(), ['skipToPrevious', 'rewind', anything, 'fastForward', 'skipToNext']);
    expect(h.handler.playbackState.value.androidCompactActionIndices, [1, 2, 3]);
    await _panels(t, PlayerPanel.chapters);
    final song = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!.firstWhere((r) => r.id != f.track.id);
    await t.runAsync(() => h.handler.playQueue([QueueId(song.id)], 0));
    await _settle(t);
    expect(actions(), ['skipToPrevious', anything, 'skipToNext']);
    expect(_inShell('Testo'), findsWidgets);
    expect(_inShell('Capitoli'), findsNothing);
    expect(find.byType(SkipIcon, skipOffstage: false), findsNothing);
    await t.runAsync(() => h.handler.playQueue([QueueId(f.track.id)], 0));
    await _settle(t);
    expect(_inShell('Episodio'), findsWidgets);
    expect(_inShell('Testo'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('the menu of an episode', (t) async {
    final (h, _) = await _open(t);
    await t.tap(find.byTooltip('Altre azioni'));
    await _settle(t);
    for (final label in [
      'Modalità in auto',
      'Ricomincia dall’inizio',
      'Segna come ascoltato',
      'Scarica',
      'Aggiungi a playlist…',
      'Vai al podcast',
      'Pagina dell’episodio',
      'Condividi',
      'Dettagli',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // The head of the sheet: cover, title and podcast.
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.text('Voci di costa')), findsOneWidget);
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.byType(TrackArt)), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('mini player: pause and «Avanti 30», no heart', (t) async {
    final (h, _) = await _open(t, screen: const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: MiniPlayer())));
    expect(find.byTooltip('Avanti di 30 secondi'), findsOneWidget);
    expect(find.byTooltip('Aggiungi ai preferiti'), findsNothing);
    await t.tap(find.byTooltip('Avanti di 30 secondi'));
    await _settle(t);
    expect(h.handler.place.at, const Duration(seconds: 30));
    await h.dispose(t);
  });

  for (final (name, size, scale) in [
    ('360 x 640', const Size(360, 640), 1.0),
    ('200 %', const Size(411, 850), 2.0),
    ('200 % small', const Size(360, 640), 2.0),
    ('landscape', const Size(800, 360), 1.0),
  ]) {
    testWidgets('no overflow at $name', (t) async {
      final (h, _) = await _open(t, size: size, textScale: scale);
      expect(t.takeException(), isNull);
      expect(find.byTooltip('Avanti di 30 secondi'), findsOneWidget);
      await _panels(t, PlayerPanel.episode);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  }
}
