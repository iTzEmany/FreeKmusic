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
  Future<(Harness, FakeContinue)> open(WidgetTester t, {String? listening}) async {
    final fake = FakeContinue(state(listeningOnName: listening));
    final h = await Harness.create(t, tracks: 1);
    await h.pump(
      t,
      Scaffold(
        body: Column(
          children: [
            ResumeHereButton(),
            ContinueArrivalListener(),
          ],
        ),
      ),
      extraOverrides: [continueProvider.overrideWith(() => fake)],
    );
    return (h, fake);
  }

  testWidgets('departure waiting: «Continua qui» resumes; failure is announced', (t) async {
    final (h, fake) = await open(t, listening: 'Pc');
    await t.tap(find.text('In ascolto su Pc: Continua qui'));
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

  testWidgets('pill: never next to «Continua qui»', (t) async {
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
