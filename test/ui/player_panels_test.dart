// Phase 248.2/248.3: the lyrics edge of the player and the panel sheet / docked column.
import 'package:codecore/ui/widgets/karaoke_sheet.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/theme/cover_tint.dart' show coverTintProvider;
import 'package:codecore/providers/karaoke_providers.dart' show karaokeButtonVisibleProvider;
import 'dart:async';
import 'dart:io';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/credits_repository.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/data/repositories/track_identity.dart';
import 'package:codecore/providers/player_providers.dart' show playerControllerProvider;
import 'package:codecore/providers/youtube_providers.dart' show downloadIndexProvider;
import 'package:codecore/services/online/ytdlp/download_index.dart';
import 'package:codecore/ui/screens/now_playing/proposal_card.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_cards.dart' show StreamCardsWait;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart' show NpBottomRow, SleepChip;
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/player_panels.dart';
import 'package:codecore/ui/screens/now_playing/queue_sheet.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_stream_preparer.dart';
import '../support/temp_dir.dart';

Future<void> _settle(WidgetTester t) async {
  // DB answers come in a few event-queue turns; the pumps run the sheet animation.
  for (var i = 0; i < 10; i++) {
    await t.runAsync(pumpEventQueue);
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(
  WidgetTester t, {
  Size size = const Size(411, 800),
  double textScale = 1,
  bool? desktop,
  double top = 0,
  double bottom = 0,
}) async {
  // A phone by default: the host is Linux.
  debugIsDesktopOverride ??= desktop ?? false;
  addTearDown(() => debugIsDesktopOverride = null);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  _insets(t, top, bottom);
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 3);
  // Long enough to need the whole panel body.
  await t.runAsync(() => h.db.update(h.db.tracks).write(
    TracksCompanion(lyricsPlain: Value(List.generate(30, (i) => 'riga $i').join('\n'))),
  ));
  final rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
  await t.runAsync(() => h.handler.playQueue([for (final r in rows) QueueId(r.id)], 0));
  await h.pump(t, NowPlayingScreen(desktop: desktop), textScale: textScale);
  await _settle(t);
  return h;
}

final _edge = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_LyricsEdge', skipOffstage: false);
final _queueButton = find.descendant(of: find.byType(NpBottomRow), matching: find.text('Coda'));
Finder _tab(String label) => find.descendant(of: find.byType(PanelShell), matching: find.text(label)).last;
PlayerPanel _selected(WidgetTester t) => t.widget<PlayerPanels>(find.byType(PlayerPanels)).panel;

void _insets(WidgetTester t, double top, double bottom) {
  t.view.padding = FakeViewPadding(top: top, bottom: bottom);
  t.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
}

/// How much of the 26 dp strip is on the first screen.
double _peek(WidgetTester t, double safeBottom) =>
    (safeBottom - t.getRect(_edge).top - 22).clamp(0.0, 26.0);

const _online = YtResult(id: 'v1', title: 'Online song', channel: 'Chan', artists: ['Ann'], duration: Duration(minutes: 3));
const _online2 = YtResult(id: 'v2', title: 'Second song', channel: 'Chan', artists: ['Bob'], duration: Duration(minutes: 3));

/// The player on a stream that waits for its row until the returned gates complete.
Future<(Harness, Map<String, Completer<void>>, Future<void> Function(YtResult))> _openStream(
  WidgetTester t, {
  Size size = const Size(411, 800),
  double top = 0,
  double bottom = 0,
  bool wait = true,
}) async {
  debugIsDesktopOverride = false;
  addTearDown(() => debugIsDesktopOverride = null);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  _insets(t, top, bottom);
  addTearDown(t.view.reset);
  final h = await Harness.create(t, radio: true);
  final dir = tempDir();
  final preparer = FakeStreamPreparer(StreamRowRepository(h.db), dir);
  h.handler.preparer = preparer;
  if (wait) preparer.gates['youtube:v1'] = Completer<void>();
  await h.pump(
    t,
    const NowPlayingScreen(),
    extraOverrides: [downloadIndexProvider.overrideWith((ref) async => DownloadIndex(File('${dir.path}/idx.json')))],
  );
  Future<void> play(YtResult r) async {
    final c = ProviderScope.containerOf(t.element(find.byType(NowPlayingScreen)));
    unawaited(c.read(playerControllerProvider).playOnline(r));
    await _settle(t);
  }

  await play(_online);
  return (h, preparer.gates, play);
}

Future<void> _openOn(WidgetTester t, PlayerPanel panel) async {
  showPlayerPanels(t.element(find.byType(NowPlayingScreen)), panel).ignore();
  await _settle(t);
}

Future<void> _tapEdge(WidgetTester t) async {
  // The visible strip is the lower part of the target.
  await t.tapAt(t.getRect(_edge).bottomCenter - const Offset(0, 10));
  await _settle(t);
}

void main() {
  testWidgets('the edge (tap and drag up) opens on «Testo», «Coda» on the queue', (t) async {
    final sem = t.ensureSemantics();
    final h = await _open(t);
    expect(
      t.getSemantics(_edge),
      isSemantics(isButton: true, label: 'Testo del brano', hint: 'Tocca o trascina in su per aprire', hasTapAction: true),
    );
    await _tapEdge(t);
    expect(_selected(t), PlayerPanel.lyrics);
    expect(find.byType(LyricsPanel), findsOneWidget);
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);

    await t.drag(_edge, const Offset(0, -120));
    await _settle(t);
    expect(_selected(t), PlayerPanel.lyrics);
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);

    await t.tap(_queueButton);
    await _settle(t);
    expect(_selected(t), PlayerPanel.queue);
    expect(find.byType(QueueSheet), findsOneWidget);
    sem.dispose();
    await h.dispose(t);
  });

  testWidgets('a tab change keeps the sheet; header, handle, outside tap, «Chiudi» and Back close it', (t) async {
    final h = await _open(t);
    final closers = <String, Future<void> Function()>{
      'header drag': () => t.drag(find.descendant(of: find.byType(PanelShell), matching: find.text('Curiosità')).first, const Offset(0, 700)),
      'handle drag': () => t.dragFrom(t.getRect(find.byType(PanelShell)).topCenter + const Offset(0, 16), const Offset(0, 700)),
      'outside tap': () => t.tapAt(const Offset(200, 10)),
      '«Chiudi»': () => t.tap(find.byTooltip('Chiudi')),
      'Back': () => t.binding.handlePopRoute(),
    };
    for (final close in closers.entries) {
      await _tapEdge(t);
      expect(t.getRect(find.byType(PanelShell)).top, 36, reason: 'player left above the sheet');
      for (final (label, panel) in [('Crediti', PlayerPanel.credits), ('Coda', PlayerPanel.queue), ('Curiosità', PlayerPanel.curiosity)]) {
        await t.tap(_tab(label));
        await _settle(t);
        expect(_selected(t), panel);
      }
      await close.value();
      await _settle(t);
      expect(find.byType(PlayerPanels), findsNothing, reason: close.key);
      expect(find.byType(NowPlayingScreen), findsOneWidget, reason: close.key);
    }
    await h.dispose(t);
  });

  for (final size in [const Size(360, 640), const Size(411, 800)]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()}: 26 dp of edge, its 48 dp target over no button', (t) async {
      final h = await _open(t, size: size);
      final edge = t.getRect(_edge);
      expect(edge.height, 48);
      expect(edge.bottom, size.height);
      for (final button in [find.bySubtype<ButtonStyleButton>(), find.byType(IconButton)]) {
        for (final e in find.descendant(of: find.byType(NpBottomRow), matching: button).evaluate()) {
          final r = t.getRect(find.byElementPredicate((x) => x == e));
          expect(r.bottom, lessThanOrEqualTo(edge.top), reason: '${e.widget} under the edge');
        }
      }
      await h.dispose(t);
    });
  }

  testWidgets('below 560 dp no edge on the first screen: it is reached by scrolling', (t) async {
    final h = await _open(t, size: const Size(360, 520));
    expect(t.getRect(_edge).top + 22, greaterThanOrEqualTo(520));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await _settle(t);
    expect(t.getRect(_edge).bottom, lessThanOrEqualTo(520));
    await h.dispose(t);
  });

  for (final (width, column) in [(1280.0, 520.0), (1000.0, 400.0)]) {
    testWidgets('docked at ${width.toInt()}: a ${column.toInt()} dp column, «Coda» selects its tab', (t) async {
      // 520 is the desktop window's; a landscape tablet keeps 400.
      final h = await _open(t, size: Size(width, 800), desktop: width >= 1100);
      expect(_edge, findsNothing);
      expect(t.getSize(find.byType(PlayerPanels)).width, column);
      expect(_selected(t), PlayerPanel.lyrics);
      expect(find.byTooltip('Chiudi'), findsNothing);
      await t.tap(_queueButton);
      await _settle(t);
      expect(_selected(t), PlayerPanel.queue);
      expect(find.byType(QueueSheet), findsOneWidget);
      await h.dispose(t);
    });
  }

  testWidgets('the edge of a radio opens its own panels, none of a song', (t) async {
    t.view.physicalSize = const Size(411, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, radio: true);
    await t.runAsync(() => h.handler.playStations(
      const [RadioStation(id: 'a', name: 'Radio Alfa', streamUrl: 'http://radio.test/a')],
      0,
    ));
    await h.pump(t, const NowPlayingScreen());
    await _settle(t);
    await _tapEdge(t);
    await _settle(t);
    for (final label in ['Appena passati', 'Radio salvate', 'Simili']) {
      expect(_tab(label), findsOneWidget, reason: label);
    }
    for (final label in ['Testo', 'Curiosità', 'Crediti']) {
      expect(find.descendant(of: find.byType(PanelShell), matching: find.text(label)), findsNothing, reason: label);
    }
    await t.tap(_tab('Coda'));
    await _settle(t);
    expect(find.byType(QueueSheet), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the open sheet follows a track change', (t) async {
    final h = await _open(t);
    await _tapEdge(t);
    expect(t.widget<LyricsPanel>(find.byType(LyricsPanel)).track.title, 'Song 0');
    await t.runAsync(() => h.handler.skipToNext());
    await _settle(t);
    expect(t.widget<LyricsPanel>(find.byType(LyricsPanel)).track.title, 'Song 1');
    await h.dispose(t);
  });

  testWidgets('reduce motion: the sheet is there in one frame', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await _open(t);
    await t.tap(_queueButton);
    await t.pump();
    await t.pump();
    expect(t.getRect(find.byType(PanelShell)).top, 36);
    await h.dispose(t);
  });

  for (final size in [const Size(360, 640), const Size(900, 420)]) {
    testWidgets('text 200 % at ${size.width.toInt()}x${size.height.toInt()}: every tab without overflow', (t) async {
      final h = await _open(t, size: size, textScale: 2);
      if (size.width < 900) {
        await t.scrollUntilVisible(_queueButton, 100, scrollable: find.byType(Scrollable).first);
        await t.tap(_queueButton);
        await _settle(t);
      }
      for (final label in ['Testo', 'Curiosità', 'Crediti', 'Coda']) {
        await t.tap(_tab(label));
        await _settle(t);
        expect(t.takeException(), isNull, reason: label);
      }
      await h.dispose(t);
    });
  }

  testWidgets('desktop: Esc closes the sheet first, not the player', (t) async {
    final h = await _open(t, size: const Size(700, 800), desktop: true);
    await _tapEdge(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t);
    expect(find.byType(PlayerPanels), findsNothing);
    expect(find.byType(NowPlayingScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('wide desktop window: the queue opens as a dialog that lays out', (t) async {
    debugIsDesktopOverride = true;
    final h = await _open(t, size: const Size(1280, 800), desktop: true);
    // As the search notice «Vedi coda» does.
    showPlayerPanels(t.element(find.byType(NowPlayingScreen)), PlayerPanel.queue).ignore();
    await _settle(t);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.descendant(of: find.byType(Dialog), matching: find.byType(QueueSheet)), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(find.byWidgetPredicate((w) => w is Container && w.constraints?.maxWidth == 40), findsNothing, reason: 'no handle');
    await t.tap(find.byTooltip('Chiudi'));
    await _settle(t);
    expect(find.byType(Dialog), findsNothing);
    await h.dispose(t);
  });

  // Short windows: the panel goes compact, the body keeps its room.
  for (final size in [const Size(800, 360), const Size(568, 320)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('short window ${size.width.toInt()}x${size.height.toInt()} @$scale: every tab fits', (t) async {
        final h = await _open(t, size: size, textScale: scale, top: 24);
        await _openOn(t, PlayerPanel.lyrics);
        for (final label in ['Testo', 'Curiosità', 'Crediti', 'Coda']) {
          await t.tap(_tab(label));
          await _settle(t);
          expect(t.takeException(), isNull, reason: label);
          expect(t.getSize(find.byKey(PanelPage.bodyKey)).height, greaterThanOrEqualTo(96), reason: label);
          expect(t.getSize(find.widgetWithIcon(IconButton, Icons.close_rounded)).height, greaterThanOrEqualTo(48));
          expect(t.getSize(find.ancestor(of: _tab(label), matching: find.byType(InkWell)).first).height, greaterThanOrEqualTo(48), reason: label);
        }
        await h.dispose(t);
      });
    }
  }

  testWidgets('docked 900x360 with insets, text 200 %: every tab fits', (t) async {
    final h = await _open(t, size: const Size(900, 360), textScale: 2, top: 24, bottom: 24);
    for (final label in ['Testo', 'Curiosità', 'Crediti', 'Coda']) {
      await t.tap(_tab(label));
      await _settle(t);
      expect(t.takeException(), isNull, reason: label);
      expect(t.getSize(find.byKey(PanelPage.bodyKey)).height, greaterThanOrEqualTo(96), reason: label);
    }
    await h.dispose(t);
  });

  testWidgets('the sheet stays under the status bar', (t) async {
    final h = await _open(t, top: 24);
    await _openOn(t, PlayerPanel.lyrics);
    expect(t.getRect(find.byType(PanelShell)).top, 24 + 36);
    await h.dispose(t);
  });

  // 568 dp between the insets: the edge is whole, the cover gives the room.
  for (final size in [const Size(360, 640), const Size(360, 660)]) {
    testWidgets('${size.height.toInt()} dp with system bars: 26 dp of edge', (t) async {
      final h = await _open(t, size: size, top: 24, bottom: 48);
      expect(t.takeException(), isNull);
      expect(_peek(t, size.height - 48), 26);
      await h.dispose(t);
    });
  }

  testWidgets('a streamed track at 640 with system bars: 26 dp of edge, no overflow', (t) async {
    final (h, _, _) = await _openStream(t, size: const Size(360, 640), top: 24, bottom: 48, wait: false);
    expect(t.takeException(), isNull);
    expect(_peek(t, 592), 26);
    await t.pumpWidget(const SizedBox());
    await h.dispose(t);
  });

  for (final (height, scale) in [(550.0, 1.0), (600.0, 1.5), (640.0, 2.0)]) {
    testWidgets('no room at ${height.toInt()} @$scale: the edge is wholly below the fold', (t) async {
      final h = await _open(t, size: Size(360, height), textScale: scale);
      expect(t.takeException(), isNull);
      expect(_peek(t, height), 0);
      await h.dispose(t);
    });
  }

  testWidgets('an edge drag downward opens nothing; a following drag up does', (t) async {
    final h = await _open(t);
    await t.drag(_edge, const Offset(0, 120));
    await _settle(t);
    expect(find.byType(PlayerPanels), findsNothing);
    await t.drag(_edge, const Offset(0, -40));
    await _settle(t);
    expect(find.byType(PlayerPanels), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a desktop window under 1100 keeps the 400 dp column', (t) async {
    final h = await _open(t, size: const Size(1000, 800), desktop: true);
    expect(t.getSize(find.byType(PlayerPanels)).width, 400);
    await h.dispose(t);
  });

  testWidgets('a track change gives the panel a fresh state', (t) async {
    final h = await _open(t);
    await _openOn(t, PlayerPanel.lyrics);
    final before = t.element(find.byType(LyricsPanel));
    await t.runAsync(() => h.handler.skipToNext());
    await _settle(t);
    expect(t.element(find.byType(LyricsPanel)), isNot(same(before)));
    await h.dispose(t);
  });

  testWidgets('«Svuota» in the open sheet: «Annulla» is tappable there and restores the queue', (t) async {
    final h = await _open(t);
    await _openOn(t, PlayerPanel.queue);
    final before = [...h.handler.queueIds];
    await t.tap(find.text('Svuota'));
    await _settle(t);
    expect(h.handler.queueIds.length, 1);
    await t.tap(find.text('Annulla'));
    await _settle(t);
    expect(h.handler.queueIds, before);
    expect(find.byType(PlayerPanels), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('an open proposal shows in «Curiosità»', (t) async {
    final h = await _open(t);
    const rec = Recognition(at: 1, sure: true, identity: TrackIdentity(title: 'Nuovo', artist: 'Band'), prop: 'open');
    await t.runAsync(() => h.db.into(h.db.trackEnrich).insertOnConflictUpdate(TrackEnrichCompanion(
      trackId: Value(h.handler.currentTrack!.id),
      details: Value(mergeDetails(null, rec: rec)),
    )));
    await _openOn(t, PlayerPanel.curiosity);
    expect(find.byType(ProposalCard), findsOneWidget);
    expect(find.text('Proposta: Nuovo – Band'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a waiting stream: each tab has its own wait, the queue is never remounted', (t) async {
    final (h, gates, play) = await _openStream(t);
    await _openOn(t, PlayerPanel.queue);
    final queue = t.element(find.byType(QueueSheet));
    for (final (label, panel) in [('Testo', PlayerPanel.lyrics), ('Curiosità', PlayerPanel.curiosity), ('Crediti', PlayerPanel.credits)]) {
      await t.tap(_tab(label));
      await _settle(t);
      expect(t.widget<StreamCardsWait>(find.byType(StreamCardsWait)).panel, panel);
    }
    await t.tap(_tab('Coda'));
    await _settle(t);
    final kept = t.element(find.byType(QueueSheet));

    gates['youtube:v1']!.complete();
    await _settle(t);
    expect(find.byType(StreamCardsWait, skipOffstage: false), findsNothing);
    expect(t.element(find.byType(QueueSheet)), same(kept), reason: 'the row arrived');

    gates['youtube:v2'] = Completer<void>();
    await play(_online2);
    expect(find.byType(StreamCardsWait, skipOffstage: false), findsOneWidget);
    expect(t.element(find.byType(QueueSheet)), same(kept), reason: 'a new wait started');
    expect(queue.mounted, isFalse, reason: 'left for another tab: a new one');

    // A second waiting stream restarts its own timeout.
    final wait = t.element(find.byType(StreamCardsWait, skipOffstage: false));
    gates['youtube:v1'] = Completer<void>();
    await play(_online);
    expect(t.element(find.byType(StreamCardsWait, skipOffstage: false)), isNot(same(wait)));
    await t.pumpWidget(const SizedBox());
    await h.dispose(t);
  });

  testWidgets('«Testo» has the labelled karaoke chip', (t) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    t.view.physicalSize = const Size(411, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    final rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await t.runAsync(() => h.handler.playQueue([QueueId(rows.single.id)], 0));
    await h.pump(t, const NowPlayingScreen(), extraOverrides: [karaokeButtonVisibleProvider.overrideWithValue(true)]);
    await _settle(t);
    await _tapEdge(t);
    final chip = find.descendant(of: find.byType(PanelShell), matching: find.byType(KaraokeButton));
    expect(find.descendant(of: chip, matching: find.text('Karaoke')), findsOneWidget);
    expect(t.getSize(chip).height, greaterThanOrEqualTo(48));
    await h.dispose(t);
  });

  testWidgets('the cover tint colours the lyrics edge and the sheet', (t) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    t.view.physicalSize = const Size(411, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    await t.runAsync(() => h.db.update(h.db.tracks).write(const TracksCompanion(coverKey: Value('k'))));
    final rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await t.runAsync(() => h.handler.playQueue([QueueId(rows.single.id)], 0));
    await h.pump(
      t,
      const NowPlayingScreen(),
      extraOverrides: [coverTintProvider.overrideWith((ref, key) async => const Color(0xFF2D5A8C))],
    );
    await _settle(t);
    final plain = t.element(find.byType(NowPlayingScreen)).cc;
    final edge = find.descendant(of: _edge, matching: find.byType(DecoratedBox)).first;
    final colour = (t.widget<DecoratedBox>(edge).decoration as BoxDecoration).color!;
    expect(colour, isNot(plain.surface1));
    await _tapEdge(t);
    expect(t.element(find.byType(PanelShell)).cc.surface1, colour);
    await h.dispose(t);
  });

  testWidgets('with the karaoke mic the four bottom items are spread evenly', (t) async {
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    t.view.physicalSize = const Size(411, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: 1);
    final rows = (await t.runAsync(() => h.db.select(h.db.tracks).get()))!;
    await t.runAsync(() => h.handler.playQueue([QueueId(rows.single.id)], 0));
    await h.pump(t, const NowPlayingScreen(), extraOverrides: [karaokeButtonVisibleProvider.overrideWithValue(true)]);
    await _settle(t);
    final row = find.byType(NpBottomRow);
    final rects = [
      for (final f in [
        find.ancestor(of: find.text('Dispositivi'), matching: find.bySubtype<TextButton>()),
        find.descendant(of: row, matching: find.byType(KaraokeButton)),
        find.descendant(of: row, matching: find.byType(SleepChip)),
        find.ancestor(of: find.descendant(of: row, matching: find.text('Coda')), matching: find.bySubtype<TextButton>()),
      ])
        t.getRect(f.first),
    ];
    final gaps = [for (var i = 1; i < rects.length; i++) rects[i].left - rects[i - 1].right];
    expect(gaps[1], closeTo(gaps[0], 1));
    expect(gaps[2], closeTo(gaps[0], 1));
    await h.dispose(t);
  });

}
