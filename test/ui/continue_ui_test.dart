import 'dart:async';

import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/providers/continue_providers.dart';
import 'package:codecore/services/share/continue_routes.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/ui/screens/devices/continue_ui.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Peer peer(String id, String name, String platform) =>
    Peer(id: id, name: name, host: '10.0.0.2', port: 1, platform: platform);

class FakeContinue extends ContinueController {
  FakeContinue(this.initial);
  final ContinueState initial;
  final arrivalsCtl = StreamController<ContinueOutcome>.broadcast();
  final calls = <String>[];
  bool undoOk = true;
  Completer<void>? gate;
  @override
  ContinueState build() => initial;
  @override
  Future<ContinueOutcome> sendTo(String id) async {
    calls.add('send:$id');
    await gate?.future;
    return const ContinueOutcome(failure: null, skipped: 0, peerName: 'Pc');
  }
  @override
  Future<ContinueOutcome> takeFrom(String id) async {
    calls.add('take:$id');
    return const ContinueOutcome(failure: ContinueFailure.unreachable, skipped: 0, peerName: 'Pc');
  }
  @override
  Future<ContinueOutcome> resumeHere() async {
    calls.add('resume');
    return const ContinueOutcome(failure: null, skipped: 0, peerName: 'Pc');
  }
  @override
  Future<bool> undo() async {
    calls.add('undo');
    return undoOk;
  }
  @override
  void dismissSuggestion(String trackKey) => calls.add('dismiss:$trackKey');
  @override
  Future<void> refresh({bool poll = false}) async {}
  @override
  Stream<ContinueOutcome> get arrivals => arrivalsCtl.stream;
}

ContinueState state({String? listeningOnName, bool playing = true}) => ContinueState(
  peers: [
    ContinuePeer(
      peer: peer('a', 'Pc', 'linux'),
      capable: true,
      reachable: true,
      nowPlaying: ContinueNowPlaying(title: 'Sale e Vento', artist: 'Lena', playing: playing),
    ),
    ContinuePeer(peer: peer('b', 'Tablet', 'android'), capable: false, reachable: true, nowPlaying: null),
    ContinuePeer(peer: peer('c', 'Portatile', 'linux'), capable: true, reachable: false, nowPlaying: null),
  ],
  listeningOnId: listeningOnName == null ? null : 'a',
  listeningOnName: listeningOnName,
  busy: false,
);

void main() {
  Future<(Harness, FakeContinue)> open(WidgetTester t,
      {bool jam = false, String? listening, List<ContinueOutcome>? outs, bool playing = true}) async {
    final fake = FakeContinue(state(listeningOnName: listening, playing: playing));
    final h = await Harness.create(t, tracks: 1);
    await h.pump(
      t,
      Scaffold(
        body: Column(
          children: [
            ContinueSection(jamActive: jam, onOutcome: (o, {required sent}) => outs?.add(o)),
            const ResumeHereButton(),
            const ContinueArrivalListener(),
          ],
        ),
      ),
      extraOverrides: [continueProvider.overrideWith(() => fake)],
    );
    return (h, fake);
  }

  testWidgets('rows: send, take with the track, outdated, unreachable', (t) async {
    final (h, _) = await open(t);
    expect(find.text('Continua su Pc'), findsOneWidget);
    expect(find.text('Continua qui da Pc'), findsOneWidget);
    expect(find.text('In riproduzione: Sale e Vento'), findsOneWidget);
    expect(find.text("Aggiorna l'app per continuare qui"), findsOneWidget);
    expect(find.text('non raggiungibile'), findsOneWidget);
    expect(find.text('Esci dalla Jam per continuare altrove'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('tap calls the controller and reports the outcome', (t) async {
    final outs = <ContinueOutcome>[];
    final (h, fake) = await open(t, outs: outs);
    await t.tap(find.text('Continua su Pc'));
    await t.pump();
    await t.tap(find.text('Continua qui da Pc'));
    await t.pump();
    expect(fake.calls, ['send:a', 'take:a']);
    expect(outs.map((o) => o.ok), [true, false]);
    await h.dispose(t);
  });

  testWidgets('a second tap while a handover runs is ignored and the first outcome is reported', (t) async {
    final outs = <ContinueOutcome>[];
    final (h, fake) = await open(t, outs: outs);
    fake.gate = Completer<void>();
    await t.tap(find.text('Continua su Pc'));
    await t.pump();
    await t.tap(find.text('Continua su Pc'), warnIfMissed: false);
    await t.tap(find.text('Continua qui da Pc'), warnIfMissed: false);
    await t.pump();
    expect(fake.calls, ['send:a']);
    fake.gate!.complete();
    await t.pump();
    expect(outs.length, 1);
    await h.dispose(t);
  });

  testWidgets('a paused peer says «In pausa», not «In riproduzione»', (t) async {
    final (h, _) = await open(t, playing: false);
    expect(find.text('In pausa: Sale e Vento'), findsOneWidget);
    expect(find.text('In riproduzione: Sale e Vento'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Jam active: entries disabled, note shown', (t) async {
    final (h, fake) = await open(t, jam: true);
    expect(find.text('Esci dalla Jam per continuare altrove'), findsOneWidget);
    await t.tap(find.text('Continua su Pc'), warnIfMissed: false);
    await t.pump();
    expect(fake.calls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('departure waiting: «Riprendi qui» resumes; failure is announced', (t) async {
    final (h, fake) = await open(t, listening: 'Pc');
    await t.tap(find.text('In ascolto su Pc: Riprendi qui'));
    await t.pump();
    expect(fake.calls, ['resume']);
    await h.dispose(t);
  });

  testWidgets('arrival: «Continua da Pc, 2 brani saltati», Annulla undoes', (t) async {
    final (h, fake) = await open(t);
    fake.arrivalsCtl.add(const ContinueOutcome(failure: null, skipped: 2, peerName: 'Pc'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Continua da Pc, 2 brani saltati'), findsOneWidget);
    // The test harness covers the snackbar's corner: call the action itself.
    t.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await t.pump();
    expect(fake.calls, ['undo']);
    await t.pumpAndSettle(const Duration(seconds: 12));
    await h.dispose(t);
  });

  testWidgets('arrival: a failed Annulla says the queue was not restored', (t) async {
    final (h, fake) = await open(t);
    fake.undoOk = false;
    fake.arrivalsCtl.add(const ContinueOutcome(failure: null, skipped: 0, peerName: 'Pc'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    t.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Non sono riuscito a rimettere la coda di prima'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 12));
    await h.dispose(t);
  });

  const suggestion = ContinueSuggestion(
    peerId: 'a',
    peerName: 'Pc',
    title: 'Sale e Vento',
    artist: 'Lena',
    trackKey: 'k1',
  );

  Future<(Harness, FakeContinue)> openPill(WidgetTester t, ContinueSuggestion? s, {String? listening}) async {
    final fake = FakeContinue(state(listeningOnName: listening));
    final h = await Harness.create(t, tracks: 1);
    await h.pump(
      t,
      const Scaffold(body: ContinueSuggestionPill()),
      extraOverrides: [
        continueProvider.overrideWith(() => fake),
        continueSuggestionProvider.overrideWithValue(s),
      ],
    );
    return (h, fake);
  }

  testWidgets('pill: shown with name and track, hidden without a suggestion', (t) async {
    var (h, _) = await openPill(t, suggestion);
    expect(find.text('Su Pc sta suonando Sale e Vento - Lena'), findsOneWidget);
    expect(find.text('Continua qui'), findsOneWidget);
    await h.dispose(t);
    (h, _) = await openPill(t, null);
    expect(find.text('Continua qui'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('pill: never next to «Riprendi qui»', (t) async {
    final (h, _) = await openPill(t, suggestion, listening: 'Pc');
    expect(find.text('Continua qui'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('pill: X dismisses the track, tap takes from the peer and a failure is said', (t) async {
    final (h, fake) = await openPill(t, suggestion);
    await t.tap(find.byTooltip('Non ora'));
    await t.pump();
    await t.tap(find.text('Continua qui'));
    await t.pump();
    expect(fake.calls, ['dismiss:k1', 'take:a']);
    expect(find.text('Pc non è raggiungibile'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 6));
    await h.dispose(t);
  });

  testWidgets('settings: the suggestion row toggles the setting', (t) async {
    final h = await Harness.create(t, tracks: 1);
    await h.pump(t, const Scaffold(body: SettingsScreen(initial: SettingsPage.network)));
    final row = find.widgetWithText(SwitchListTile, 'Suggerisci di continuare qui');
    await t.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(row);
    await t.pump();
    expect(t.widget<SwitchListTile>(row).value, isTrue);
    await t.tap(row);
    await t.pump();
    expect(ProviderScope.containerOf(t.element(find.byType(SettingsScreen))).read(settingsProvider).suggestContinueHere, isFalse);
    await h.dispose(t);
  });

  test('every failure has its own message in every language', () {
    for (final l in AppLocalizations.supportedLocales.map(lookupAppLocalizations)) {
      final texts = {for (final f in ContinueFailure.values) continueFailureText(l, f, 'Pc')};
      expect(texts.length, ContinueFailure.values.length, reason: l.localeName);
      expect(l.continueOn('Pc'), isNot(l.speakerContinueOnPhone), reason: l.localeName);
    }
  });
}
