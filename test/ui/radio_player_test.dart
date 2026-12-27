// Phase 272.3, 272.4 and the radio share of 272.5: the radio player.
import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/core/radio/radio_station.dart';
import 'package:codecore/data/repositories/radio_repository.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/player_panels.dart';
import 'package:codecore/ui/screens/now_playing/radio_player.dart';
import 'package:codecore/ui/shell/desktop_player_bar.dart';
import 'package:codecore/ui/widgets/mini_player.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/station_disc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_ytm.dart';
import '../support/radio_fixture.dart';
import '../support/temp_dir.dart';

const _song = 'Queen - Radio Ga Ga';
const _add = 'Aggiungi alla libreria';
const _screen = NowPlayingScreen();

Future<RadioFixture> _open(
  WidgetTester t, {
  String? onAir = _song,
  Widget screen = _screen,
  bool music = true,
  Size size = const Size(411, 850),
  double textScale = 1,
}) async {
  final f = await RadioFixture.create(t, tempDir().path, music: music);
  await f.open(t, screen, onAir: onAir, size: size, textScale: textScale);
  return f;
}

Future<void> _panel(WidgetTester t, RadioFixture f, PlayerPanel panel) async {
  showPlayerPanels(t.element(find.byType(NowPlayingScreen)), panel).ignore();
  await f.settle(t);
}

Finder _inShell(String text) => find.descendant(of: find.byType(PanelShell), matching: find.text(text));

/// Past the pause between the two searches, and the save.
Future<void> _searched(WidgetTester t, RadioFixture f) async {
  await f.settle(t);
  await t.pump(const Duration(seconds: 2));
  await f.settle(t);
}

void main() {
  testWidgets('station, quality and heart; the song on air with search and «+»', (t) async {
    final f = await _open(t);
    // Under the disc and, without a logo, on it.
    expect(find.text('Radio Onda'), findsNWidgets(2));
    expect(find.text('AAC, 128 kbps'), findsOneWidget);
    expect(find.text('In diretta'), findsOneWidget);
    expect(find.text('In onda ora'), findsOneWidget);
    expect(find.text('Radio Ga Ga'), findsOneWidget);
    expect(find.text('Queen'), findsOneWidget);
    expect(find.byTooltip(_add), findsOneWidget);
    expect(find.byTooltip('Cerca questo brano'), findsOneWidget);
    expect(find.byTooltip('Sito della radio'), findsOneWidget);
    expect(find.byTooltip('Brano precedente'), findsOneWidget);
    expect(find.byIcon(Icons.repeat_rounded), findsNothing);
    expect(f.youtube.calls, isEmpty);
    expect(f.similarRequests, 0);
    await f.h.dispose(t);
  });

  testWidgets('no title, the station as title, an advert: no «+»', (t) async {
    final f = await _open(t, onAir: null);
    for (final text in [null, 'Radio Onda', 'Pubblicità']) {
      if (text != null) f.h.backend.titleC.add(text);
      await f.settle(t);
      expect(find.text('Brano in onda'), findsOneWidget, reason: '$text');
      expect(find.text('La radio non dice cosa sta suonando.'), findsOneWidget);
      expect(find.byTooltip(_add), findsNothing);
    }
    await f.h.dispose(t);
  });

  testWidgets('«+» saves the song tapped, once, even if the radio moves on', (t) async {
    final f = await _open(t);
    f.youtube.gate = Completer<void>();
    await t.tap(find.byTooltip(_add));
    await t.tap(find.byTooltip(_add), warnIfMissed: false);
    await t.pump();
    f.h.backend.titleC.add('Toto - Africa');
    await f.settle(t);
    expect(find.text('Africa'), findsOneWidget);
    expect(find.byTooltip(_add), findsOneWidget, reason: 'the new song has its own «+»');
    f.youtube.gate!.complete();
    await _searched(t, f);
    // One search despite the double tap (a sure match asks once).
    expect(f.youtube.calls, ['music:queen radio ga ga']);
    expect(find.text('Annulla'), findsOneWidget);
    final rows = await t.runAsync(() => f.h.db.select(f.h.db.tracks).get());
    expect([for (final r in rows!) r.title], ['Radio Ga Ga']);
    // Back on the air: the check, not «+».
    f.h.backend.titleC.add(_song);
    await f.settle(t);
    expect(find.byTooltip(_add), findsNothing);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('«Annulla» forgets the match: «+» searches again', (t) async {
    final f = await _open(t);
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    await t.tap(find.text('Annulla'));
    await _searched(t, f);
    expect(find.byTooltip(_add), findsOneWidget);
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    expect(f.youtube.calls, hasLength(2));
    await f.h.dispose(t);
  });

  testWidgets('a homepage that is not a web address is neither offered nor shared', (t) async {
    final f = await RadioFixture.create(t, tempDir().path);
    const bad = RadioStation(id: 'bad', name: 'Radio Bad', streamUrl: 'http://radio.test/bad', homepage: 'file:///etc/passwd');
    await f.open(t, _screen, stations: const [bad]);
    expect(find.byTooltip('Sito della radio'), findsNothing);
    await t.tap(find.byIcon(Icons.more_vert_rounded));
    await f.settle(t);
    expect(find.text('Sito della radio'), findsNothing);
    await t.tap(find.text('Condividi'));
    await f.settle(t);
    expect(f.share.texts, ['Radio Bad\nhttp://radio.test/bad']);
    await f.h.dispose(t);
  });

  testWidgets('a doubtful title: the user picks among the results', (t) async {
    final f = await _open(t, onAir: 'Radio Ga Ga');
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    final rows = await t.runAsync(() => f.h.db.select(f.h.db.tracks).get());
    expect(rows, isEmpty);
    expect(find.text('Quale brano?'), findsOneWidget);
    await t.tap(find.text('Queen, 5:40'));
    await _searched(t, f);
    expect((await t.runAsync(() => f.h.db.select(f.h.db.tracks).get()))!.length, 1);
    await f.h.dispose(t);
  });

  testWidgets('no good match: nothing saved, the search is offered', (t) async {
    final f = await _open(t);
    f.youtube.songs = [ytmSong('x', 'Something else', artist: 'Nobody', seconds: 100)];
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    expect(find.text('Nessun risultato sicuro'), findsOneWidget);
    expect(find.text('Cerca questo brano'), findsOneWidget);
    expect(await t.runAsync(() => f.h.db.select(f.h.db.tracks).get()), isEmpty);
    await f.h.dispose(t);
  });

  testWidgets('offline: says so and offers to try again', (t) async {
    final f = await _open(t);
    f.youtube.offline = true;
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    expect(find.text('La ricerca non è riuscita: controlla la connessione.'), findsOneWidget);
    expect(find.byTooltip(_add), findsOneWidget);
    f.youtube.offline = false;
    await t.tap(find.text('Riprova'));
    await _searched(t, f);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('lite: no «+» and no search, also in «Appena passati»', (t) async {
    final f = await _open(t, music: false);
    expect(find.text('Radio Ga Ga'), findsOneWidget);
    expect(find.byTooltip(_add), findsNothing);
    expect(find.byTooltip('Cerca questo brano'), findsNothing);
    await t.runAsync(() async {
      f.store.record(kOnda, _song);
      await f.store.all();
    });
    await _panel(t, f, PlayerPanel.aired);
    expect(_inShell('Radio Ga Ga'), findsOneWidget);
    expect(find.byTooltip(_add), findsNothing);
    expect(find.byTooltip('Cerca questo brano'), findsNothing);
    await f.h.dispose(t);
  });

  testWidgets('connecting, lost with the real wait, «Riprova» connects again', (t) async {
    final f = await _open(t);
    f.h.backend.stateC.add(BackendState.loading);
    await f.settle(t);
    expect(find.text('Mi collego…'), findsOneWidget);
    expect(find.text('Appena arriva il suono vedrai qui il brano.'), findsOneWidget);
    f.h.backend.failing.add(kOnda.streamUrl);
    f.h.backend.stateC.add(BackendState.error);
    await f.settle(t);
    expect(find.text('Connessione persa'), findsWidgets);
    expect(find.textContaining('Riprovo fra'), findsOneWidget);
    await t.pump(const Duration(seconds: 2)); // 2 s, then 5 s
    await f.settle(t);
    await t.pump(const Duration(seconds: 5));
    await f.settle(t);
    expect(find.text('La radio si è fermata. Riprovo fra 15 secondi.'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    expect(find.text('La radio si è fermata. Riprovo fra 11 secondi.'), findsOneWidget);
    // The player reopened 10 s into the wait: what is left, not the full delay.
    f.advance(const Duration(seconds: 10));
    await f.h.pump(t, const SizedBox(), extraOverrides: f.overrides);
    await f.h.pump(t, _screen, extraOverrides: f.overrides);
    await f.settle(t);
    expect(find.text('La radio si è fermata. Riprovo fra 5 secondi.'), findsOneWidget);
    f.h.backend.failing.clear();
    final loads = f.h.backend.loadedUris.length;
    await t.tap(find.byTooltip('Riprova'));
    await f.settle(t);
    expect(f.h.backend.loadedUris.length, loads + 1);
    expect(find.text('In diretta'), findsOneWidget);
    expect(find.byTooltip('Riprova'), findsNothing);
    await f.h.dispose(t);
  });

  for (final (where, size) in [('mini player', const Size(411, 850)), ('desktop bar', const Size(1280, 800))]) {
    testWidgets('$where: connecting and lost as the full player, its button tries again', (t) async {
      final bar = where == 'desktop bar';
      final f = await RadioFixture.create(t, tempDir().path);
      debugIsDesktopOverride = bar;
      await f.open(t, Scaffold(body: Align(alignment: Alignment.bottomCenter, child: bar ? const DesktopPlayerBar() : const MiniPlayer())),
          onAir: _song, size: size);
      f.h.backend.stateC.add(BackendState.loading);
      await f.settle(t);
      expect(find.text('Mi collego…'), findsWidgets);
      expect(find.textContaining('n diretta'), findsNothing);
      f.h.backend.failing.add(kOnda.streamUrl);
      f.h.backend.stateC.add(BackendState.error);
      await f.settle(t);
      expect(find.text('Connessione persa'), findsWidgets);
      expect(find.textContaining('n diretta'), findsNothing);
      f.h.backend.failing.clear();
      final loads = f.h.backend.loadedUris.length;
      await t.tap(find.byTooltip('Riprova'));
      await f.settle(t);
      expect(f.h.backend.loadedUris.length, loads + 1);
      expect(find.byTooltip('Riprova'), findsNothing);
      await f.h.dispose(t);
    });
  }

  testWidgets('pause during the wait of a lost radio: paused, no new attempt', (t) async {
    final f = await _open(t);
    for (final viaButton in [false, true]) {
      f.h.backend.stateC.add(BackendState.playing);
      await f.settle(t);
      f.h.backend.stateC.add(BackendState.error);
      await f.settle(t);
      expect(find.textContaining('Riprovo fra'), findsOneWidget);
      // The notification calls pause, the mini player the toggle.
      await t.runAsync(viaButton ? f.h.handler.togglePlayPause : f.h.handler.pause);
      await f.settle(t);
      final loads = f.h.backend.loadedUris.length;
      await t.pump(const Duration(seconds: 30));
      await f.settle(t);
      expect(f.h.backend.loadedUris.length, loads);
      expect(find.textContaining('Riprovo fra'), findsNothing);
      expect(find.text('Connessione persa'), findsNothing);
      expect(f.h.handler.playbackState.value.playing, isFalse);
      await t.runAsync(f.h.handler.play);
      await f.settle(t);
      expect(f.h.backend.loadedUris.length, loads + 1);
    }
    await f.h.dispose(t);
  });

  testWidgets('the four panels; «Appena passati» with «Ora», older days and «Svuota»', (t) async {
    final f = await _open(t);
    await t.runAsync(() async {
      f.store.record(kFaro, 'Toto - Africa');
      f.store.record(kOnda, _song);
      await f.store.all();
    });
    await _panel(t, f, PlayerPanel.lyrics); // no such panel: the first one
    for (final label in ['Appena passati', 'Radio salvate', 'Simili', 'Coda']) {
      expect(_inShell(label), findsWidgets, reason: label);
    }
    expect(_inShell('Testo'), findsNothing);
    expect(_inShell('Ora'), findsOneWidget);
    expect(_inShell('Toto, Faro FM'), findsOneWidget);
    expect(f.youtube.calls, isEmpty);
    expect(f.similarRequests, 0);
    await t.tap(_inShell('Svuota'));
    await f.settle(t);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Svuota')));
    await f.settle(t);
    expect(_inShell('Ancora nessun brano'), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('with the history off the panel says nothing is saved', (t) async {
    final f = await RadioFixture.create(t, tempDir().path);
    await t.runAsync(() => f.h.store.writeSettings(f.h.store.readSettings().copyWith(recordHistory: false)));
    await f.open(t, _screen);
    await _panel(t, f, PlayerPanel.aired);
    expect(_inShell('La cronologia degli ascolti è spenta: qui non si salva nulla.'), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('similar radios: one request, only when the panel opens', (t) async {
    final f = await _open(t);
    expect(f.similarRequests, 0);
    await _panel(t, f, PlayerPanel.similar);
    expect(_inShell('Città 88'), findsOneWidget);
    expect(_inShell('Radio Onda'), findsNothing);
    expect(_inShell('Stesso genere (Pop) e stessa zona (Italia).'), findsOneWidget);
    await t.tap(_inShell('Coda'));
    await f.settle(t);
    await t.tap(_inShell('Simili'));
    await f.settle(t);
    expect(f.similarRequests, 1);
    await f.h.dispose(t);
  });

  testWidgets('another station from «Radio salvate», under the open panel', (t) async {
    final f = await RadioFixture.create(t, tempDir().path);
    await t.runAsync(() async {
      final repo = RadioRepository(f.h.db);
      await repo.save(kOnda);
      await repo.save(kFaro);
    });
    await f.open(t, _screen, onAir: _song);
    await _panel(t, f, PlayerPanel.mine);
    expect(_inShell('In ascolto'), findsOneWidget);
    await t.tap(_inShell('Faro FM'));
    await f.settle(t);
    expect(f.h.handler.currentTrack?.title, 'Faro FM');
    expect(find.byType(PanelShell), findsOneWidget);
    Navigator.of(t.element(find.byType(PanelShell))).pop();
    await f.settle(t);
    expect(find.text('Radio Ga Ga'), findsNothing);
    expect(find.text('Brano in onda'), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('radio to song and back leaves nothing stale', (t) async {
    final f = await _open(t);
    await t.runAsync(() async {
      final id = await f.h.db.customInsert(
        "INSERT INTO tracks (path, title, album_key, format, size_bytes, mtime_ms, added_at, duration_ms) "
        "VALUES ('/m/a.mp3', 'A song', 'a|b', 'mp3', 1, 1, 1, 1000)",
      );
      await f.h.handler.playQueue([QueueId(id)], 0);
    });
    await f.settle(t);
    expect(find.byType(RadioCover), findsNothing);
    expect(find.text('In onda ora'), findsNothing);
    expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);
    await _panel(t, f, PlayerPanel.aired);
    expect(_inShell('Appena passati'), findsNothing);
    expect(_inShell('Testo'), findsWidgets);
    await t.runAsync(() => f.h.handler.playStations([kOnda], 0));
    await f.settle(t);
    expect(_inShell('Appena passati'), findsWidgets);
    expect(_inShell('Testo'), findsNothing);
    await f.h.dispose(t);
  });

  testWidgets('the menu: site, share, station details', (t) async {
    final f = await _open(t);
    await t.tap(find.byIcon(Icons.more_vert_rounded));
    await f.settle(t);
    // The head of the sheet says where the station is from and how it sounds.
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.textContaining('AAC, 128 kbps')), findsOneWidget);
    for (final label in ['Cerca questo brano', 'Sito della radio', 'Informazioni sulla radio', 'Rimuovi dalla coda']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    await t.tap(find.text('Condividi'));
    await f.settle(t);
    expect(f.share.texts, ['Radio Onda\nhttp://onda.test']);
    await f.h.dispose(t);
  });

  testWidgets('mini player: song, station, «+» and pause', (t) async {
    final f = await _open(t, screen: const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: MiniPlayer())));
    expect(find.textContaining('Radio Ga Ga'), findsWidgets);
    expect(find.text('Radio Onda, in diretta'), findsOneWidget);
    expect(find.byTooltip(_add), findsOneWidget);
    expect(find.byIcon(Icons.devices_rounded), findsNothing);
    await t.tap(find.byTooltip(_add));
    await _searched(t, f);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    await f.h.dispose(t);
  });

  testWidgets('desktop bar: «+» and the heart', (t) async {
    final f = await RadioFixture.create(t, tempDir().path);
    debugIsDesktopOverride = true;
    await f.open(
      t,
      const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: DesktopPlayerBar())),
      onAir: _song,
      size: const Size(1200, 800),
    );
    expect(find.byTooltip(_add), findsOneWidget);
    expect(find.byTooltip('Salva la radio'), findsOneWidget);
    await f.h.dispose(t);
  });

  for (final (name, size, scale) in [
    ('200 %', const Size(411, 850), 2.0),
    ('360x640', const Size(360, 640), 1.0),
    ('360x640 at 200 %', const Size(360, 640), 2.0),
    ('desktop', const Size(1200, 800), 1.0),
  ]) {
    testWidgets('no overflow: $name', (t) async {
      final f = await _open(t, size: size, textScale: scale, screen: NowPlayingScreen(desktop: name == 'desktop'));
      expect(t.takeException(), isNull);
      // Large text hides the disc; the state is then written under the name.
      expect(find.byType(RadioCover), scale > 1 || name == 'desktop' ? findsNothing : findsOneWidget);
      expect(find.textContaining('In diretta'), findsOneWidget);
      if (name == 'desktop') expect(find.byType(StationDisc), findsOneWidget);
      await f.h.dispose(t);
    });
  }
}
