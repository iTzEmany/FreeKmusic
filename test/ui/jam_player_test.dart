import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/external_share_provider.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_guest.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/jam/remote/jam_invite.dart';
import 'package:codecore/services/share/external_share.dart';
import 'package:codecore/ui/screens/jam/jam_player.dart';
import 'package:codecore/ui/screens/jam/jam_queue_sheet.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/np_source_local.dart';
import 'package:codecore/ui/screens/now_playing/panel_ids.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/ring_progress.dart';
import 'package:codecore/ui/widgets/speed_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _FakeJam extends JamController {
  _FakeJam(this.initial);
  final JamUiState initial;
  final sent = <JamCommand>[];
  int previousCalls = 0;
  JamError? sendError;
  int metaCalls = 0;
  TrackMeta meta = const TrackMeta();

  @override
  Future<TrackMeta> fetchMeta(JamItem item) async {
    metaCalls++;
    return meta;
  }

  void set(JamUiState s) => state = s;

  @override
  JamUiState build() => initial;

  @override
  Future<JamError?> send(JamCommand cmd) async {
    sent.add(cmd);
    return sendError;
  }

  /// The limiter's synchronous refusal of a remote request.
  @override
  Future<void> requestRemote(JamInvite? invite) async =>
      state = const JamUiState.refused(JamJoinOutcome.tooSoon);

  @override
  Future<JamError?> previous() async {
    previousCalls++;
    return null;
  }
}

class _NoShare extends ExternalShare {
  @override
  Future<void> shareText(String text, {String? subject, Rect? origin}) async => throw UnsupportedError('no share sheet');

  @override
  Future<void> shareFile(String path, {String? text, Rect? origin}) async {}
}

/// «''» is this device in tests (the hub has no id).
JamUiState _jam({bool host = true, List<String> outputs = const [''], int? syncErrorMs}) => JamUiState(
  phase: JamPhase.active,
  role: host ? JamRole.host : JamRole.guest,
  syncErrorMs: syncErrorMs,
  jam: JamState(
    version: 1,
    items: const [
      JamItem(id: 1, ownerDeviceId: 'marco', title: 'Prima', ext: 'mp3', artist: 'Band', durationMs: 180000),
    ],
    currentIndex: 0,
    hostDeviceId: 'giulia',
    outputDeviceId: outputs.first,
    outputDeviceIds: outputs,
    participants: const [
      JamParticipant(id: 'giulia', name: 'Giulia'),
      JamParticipant(id: 'marco', name: 'Marco'),
    ],
  ),
);

Future<(_FakeJam, Harness)> _open(
  WidgetTester tester,
  JamUiState s, {
  int tracks = 0,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = const Size(500, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: tracks);
  final fake = _FakeJam(s);
  await h.pump(tester, const JamScreen(), extraOverrides: [jamProvider.overrideWith(() => fake), ...extra]);
  return (fake, h);
}

void main() {
  /// The Jam screen over another page, which must survive whatever closes the Jam.
  Future<(_FakeJam, Harness)> overPage(WidgetTester tester, JamUiState s) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    final fake = _FakeJam(s);
    await h.pump(tester, const Scaffold(body: Text('sotto')), extraOverrides: [jamProvider.overrideWith(() => fake)]);
    unawaited(
      Navigator.of(tester.element(find.text('sotto'))).push(MaterialPageRoute<void>(builder: (_) => const JamScreen())),
    );
    await tester.pumpAndSettle();
    return (fake, h);
  }

  testWidgets('the controls command the Jam, never the local player', (tester) async {
    final (fake, h) = await _open(tester, _jam(), tracks: 3);
    final ids = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!.map((t) => t.id).toList();
    await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
    final before = h.handler.queueIds.toList();
    await tester.tap(find.byTooltip('Brano successivo'));
    await tester.tap(find.byTooltip('Brano precedente'));
    await tester.tap(find.byTooltip('Riproduci'));
    await tester.pump();
    expect(fake.sent.map((c) => c.type), [JamCommandType.next, JamCommandType.play]);
    expect(fake.previousCalls, 1);
    expect(h.handler.queueIds, before);
    expect(find.byType(SpeedButton), findsNothing);
    await h.dispose(tester);
  });

  for (final host in [true, false]) {
    testWidgets('${host ? 'host' : 'guest'}: «aggiunto da», outputs row, invite and end/leave', (tester) async {
      final (_, h) = await _open(tester, _jam(host: host, outputs: host ? ['', 'marco'] : ['giulia'], syncErrorMs: -40));
      expect(find.text('Aggiunto da Marco'), findsOneWidget);
      expect(
        find.text(
          host ? 'Suona da qui e Marco, ritardo 40 ms' : 'Non suona da qui: il suono esce da Giulia',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Jam di Giulia'), findsOneWidget);
      expect(find.text('Invita'), host ? findsOneWidget : findsNothing);
      expect(find.text('Aspetti qualcuno?'), findsNothing);
      await tester.tap(find.byTooltip('Altre azioni'));
      await tester.pumpAndSettle();
      expect(find.text('Dettagli del brano'), findsOneWidget);
      expect(find.text('Vai all’artista'), findsOneWidget);
      // Not a YouTube item: nothing to share.
      expect(find.text('Condividi il link'), findsNothing);
      expect(find.text('Termina la Jam per tutti'), host ? findsOneWidget : findsNothing);
      expect(find.text('Esci dalla Jam'), host ? findsNothing : findsOneWidget);
      await h.dispose(tester);
    });
  }

  testWidgets('the delay goes with the synchronisation: here alone, none', (tester) async {
    final (_, h) = await _open(tester, _jam(syncErrorMs: -40));
    expect(find.text('Suona da qui', findRichText: true), findsOneWidget);
    expect(find.textContaining('ritardo', findRichText: true), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('desktop 1440: the Jam cover is round too (D-1548)', (tester) async {
    final (_, h) = await _open(tester, _jam());
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.descendant(of: find.byType(JamScreen), matching: find.byType(RingProgress)), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('swiping the cover: left is next, right is previous', (tester) async {
    final (fake, h) = await _open(tester, _jam());
    await tester.fling(find.byType(JamPlayerCover), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(fake.sent.single.type, JamCommandType.next);
    expect(fake.previousCalls, 0);
    await tester.fling(find.byType(JamPlayerCover), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(fake.previousCalls, 1);
    expect(fake.sent, hasLength(1));
    await h.dispose(tester);
  });

  testWidgets('dragging the cover down closes the Jam screen', (tester) async {
    final (_, h) = await overPage(tester, _jam());
    await tester.drag(find.byType(JamPlayerCover), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(find.byType(JamScreen), findsNothing);
    expect(find.text('sotto'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('«Condividi il link» of a YouTube item: without a share sheet it is copied', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final s = _jam();
    const online = JamItem(id: 1, ownerDeviceId: 'marco', title: 'Web', ext: 'm4a',
        ref: 'yt:youtube:abcdefghijk', videoId: 'abcdefghijk');
    final (_, h) = await _open(
      tester,
      s.copyWith(jam: s.jam!.copyWith(items: const [online])),
      extra: [externalShareProvider.overrideWithValue(_NoShare())],
    );
    await tester.tap(find.byTooltip('Altre azioni'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Condividi il link'));
    await tester.pumpAndSettle();
    expect(copied, 'https://music.youtube.com/watch?v=abcdefghijk');
    await h.dispose(tester);
  });

  testWidgets('«Coda» opens the same panels as the player, on the queue', (tester) async {
    final (_, h) = await _open(tester, _jam());
    await tester.tap(find.text('Coda'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(PanelShell), matching: find.byType(JamQueueSheet)), findsOneWidget);
    expect(find.byTooltip('Chiudi'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('a failed seek from a lyrics line is told inside the sheet', (tester) async {
    final (fake, h) = await _open(tester, _jam());
    fake
      ..meta = const TrackMeta(lyricsSynced: '[00:05.00]riga da toccare')
      ..sendError = JamError.unreachable;
    await tester.tap(find.byType(LyricsEdge));
    await tester.pumpAndSettle();
    // No title in the meta: the item's own is shown.
    expect(find.descendant(of: find.byType(JamPanels), matching: find.text('Prima')), findsOneWidget);
    expect(find.descendant(of: find.byType(JamPanels), matching: find.text('Band')), findsOneWidget);
    await tester.tap(find.text('riga da toccare'));
    await tester.pump();
    await tester.pump();
    final sheet = find.ancestor(of: find.byType(JamPanels), matching: find.byType(Scaffold)).first;
    expect(find.descendant(of: sheet, matching: find.byType(SnackBar)), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the received info survives a change of tab', (tester) async {
    final (fake, h) = await _open(tester, _jam());
    await tester.tap(find.byType(LyricsEdge));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(PanelShell), matching: find.text('Coda')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(PanelShell), matching: find.text('Testo')));
    await tester.pumpAndSettle();
    expect(fake.metaCalls, 1);
    await h.dispose(tester);
  });

  testWidgets('a host on their own is offered «Invita»; a guest never is', (tester) async {
    JamUiState alone(bool host) {
      final s = _jam(host: host);
      return s.copyWith(jam: s.jam!.copyWith(participants: const [JamParticipant(id: 'giulia', name: 'Giulia')]));
    }

    final (fake, h) = await _open(tester, alone(true));
    expect(find.text('Aspetti qualcuno?'), findsOneWidget);
    expect(find.text('Invita'), findsNWidgets(2));
    fake.set(alone(false));
    await tester.pump();
    expect(find.text('Aspetti qualcuno?'), findsNothing);
    expect(find.text('Invita'), findsNothing);
    await h.dispose(tester);
  });

  for (final host in [true, false]) {
    testWidgets('empty queue, ${host ? 'host' : 'guest'}: «Aggiungi brani», «Invita» for the host', (tester) async {
      final s = _jam(host: host);
      final (_, h) = await _open(tester, s.copyWith(jam: s.jam!.copyWith(items: const [], currentIndex: -1)));
      expect(find.widgetWithText(FilledButton, 'Aggiungi brani'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Invita'), host ? findsWidgets : findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('empty queue without Music: «Aggiungi brani» leads to the Library, not to Podcast', (tester) async {
    final s = _jam();
    final (_, h) = await _open(tester, s.copyWith(jam: s.jam!.copyWith(items: const [], currentIndex: -1)),
        extra: [searchHasMusicProvider.overrideWithValue(false)]);
    final container = ProviderScope.containerOf(tester.element(find.byType(JamScreen)));
    await tester.tap(find.widgetWithText(FilledButton, 'Aggiungi brani'));
    await tester.pumpAndSettle();
    expect(container.read(navIndexProvider), NavTab.library.index);
    await h.dispose(tester);
  });

  testWidgets('no Jam: «Entra con un codice» and «Invita»', (tester) async {
    final (_, h) = await _open(tester, const JamUiState());
    expect(find.text('Nessuna Jam in corso'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entra con un codice'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Invita'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('leaving closes the Jam and its sheet: the player below is the local one', (tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 2);
    final ids = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!.map((t) => t.id).toList();
    await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
    final fake = _FakeJam(_jam(host: false));
    await h.pump(tester, const NowPlayingScreen(), extraOverrides: [jamProvider.overrideWith(() => fake)]);
    unawaited(
      Navigator.of(tester.element(find.byType(NowPlayingScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const JamScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coda'));
    await tester.pumpAndSettle();
    fake.set(fake.state.copyWith(phase: JamPhase.ended, left: true));
    await tester.pumpAndSettle();
    expect(find.byType(JamScreen), findsNothing);
    expect(find.text('Coda condivisa'), findsNothing);
    expect(tester.widget<NpControls>(find.byType(NpControls)).source, isA<LocalNpSource>());
    await h.dispose(tester);
  });

  testWidgets('«ended» during the exit animation: the page below survives', (tester) async {
    final (fake, h) = await overPage(tester, _jam(host: false));
    Navigator.of(tester.element(find.byType(JamScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    fake.set(fake.state.copyWith(phase: JamPhase.ended, left: true));
    await tester.pumpAndSettle();
    expect(find.text('sotto'), findsOneWidget);
    expect(find.byType(JamScreen), findsNothing);
    expect(fake.state.phase, JamPhase.idle);
    await h.dispose(tester);
  });

  testWidgets('a code refused at once leaves the page below', (tester) async {
    final (_, h) = await overPage(tester, const JamUiState());
    await tester.tap(find.text('Entra con un codice'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abcd-2345');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    // «Wait a moment» stays, with «Riprova»; «Chiudi» leaves.
    expect(find.text('Riprova'), findsOneWidget);
    await tester.tap(find.text('Chiudi'));
    await tester.pumpAndSettle();
    expect(find.text('sotto'), findsOneWidget);
    expect(find.byType(JamScreen), findsNothing);
    await h.dispose(tester);
  });

  group('panels', () {
    Future<Harness> panel(WidgetTester tester, PlayerPanel p, Future<TrackMeta> Function() meta) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        Scaffold(body: JamPanels(panel: p, onPanel: (_) {}, position: ValueNotifier(Duration.zero))),
        extraOverrides: [
          jamProvider.overrideWith(() => _FakeJam(_jam())),
          jamTrackMetaProvider.overrideWith((ref, id) => meta()),
        ],
      );
      return h;
    }

    testWidgets('loading, then the received lyrics', (tester) async {
      final done = Completer<TrackMeta>();
      final h = await panel(tester, PlayerPanel.lyrics, () => done.future);
      expect(find.text('Carico le informazioni…'), findsOneWidget);
      done.complete(const TrackMeta(title: 'Prima', lyricsSynced: '[00:00.00]prima riga'));
      await tester.pump();
      await tester.pump();
      expect(find.text('prima riga'), findsOneWidget);
      expect(find.text('Carico le informazioni…'), findsNothing);
      await h.dispose(tester);
    });

    for (final (p, text) in [
      (PlayerPanel.curiosity, 'Nessuna pagina dedicata a questo brano'),
      (PlayerPanel.credits, 'Nessun credito per questo brano'),
    ]) {
      testWidgets('nothing received: $p says so, with no search', (tester) async {
        final h = await panel(tester, p, () async => const TrackMeta());
        await tester.pump();
        expect(find.text('Carico le informazioni…'), findsNothing);
        expect(find.text(text), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsNothing);
        await h.dispose(tester);
      });
    }
  });
}
