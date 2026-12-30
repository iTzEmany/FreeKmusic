import 'package:codecore/core/platform.dart';
import 'package:codecore/providers/traits_providers.dart';
import 'package:codecore/ui/screens/settings/daylist_settings.dart';
import 'package:codecore/ui/screens/settings/daylist_settings/daylist_measure_card.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _FakeRunner extends TraitsRunnerNotifier {
  _FakeRunner(this.initial);
  final TraitsRunnerState initial;
  var measured = 0;

  @override
  TraitsRunnerState build() => initial;

  @override
  void measureNow() {
    measured++;
    state = (running: true, manual: true, paused: false, waiting: false);
  }

  @override
  void pause() => state = (running: false, manual: false, paused: true, waiting: false);
}

class _Unreachable extends UnreachableSongs {
  _Unreachable(this.initial);
  final int initial;

  @override
  int build() => initial;
}

const _idle = (running: false, manual: false, paused: false, waiting: false);

Future<(Harness, _FakeRunner)> _open(
  WidgetTester tester,
  MeasureProgress progress, {
  TraitsRunnerState state = _idle,
  bool page = false,
  double scale = 1,
  int unreachable = 0,
}) async {
  final h = await Harness.create(tester);
  final runner = _FakeRunner(state);
  await h.pump(
    tester,
    Scaffold(
      body: page ? const SettingsPageView(SettingsPage.daylist) : const SingleChildScrollView(child: DaylistMeasureCard()),
    ),
    textScale: scale,
    extraOverrides: [
      traitsRunnerProvider.overrideWith(() => runner),
      unreachableSongsProvider.overrideWith(() => _Unreachable(unreachable)),
      measureProgressProvider.overrideWith((ref) => Stream.value(progress)),
    ],
  );
  return (h, runner);
}

const _some = (done: 800, total: 2400, unsupported: 129, unreadable: 17);

void main() {
  testWidgets('«Misura ora» starts with the progress shown, «Pausa» stops and keeps the count', (tester) async {
    final (h, runner) = await _open(tester, _some);
    expect(find.text('800 di 2400'), findsOneWidget);
    expect(find.textContaining('in carica'), findsOneWidget);
    await tester.tap(find.text('Misura ora'));
    await tester.pump();
    expect(runner.measured, 1);
    expect(find.text('Misura in corso.'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, closeTo(1 / 3, 0.001));
    await tester.tap(find.text('Pausa'));
    await tester.pump();
    expect(find.text('In pausa. Il conto resta.'), findsOneWidget);
    expect(find.text('800 di 2400'), findsOneWidget);
    expect(find.text('Misura ora'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the reasons are shown only when above 0', (tester) async {
    var (h, _) = await _open(tester, _some);
    for (final t in ['146 brani non si possono misurare', 'Formato non supportato (Opus, WebM)', '129', 'File non leggibile', '17']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await h.dispose(tester);
    (h, _) = await _open(tester, (done: 1, total: 2, unsupported: 0, unreadable: 1));
    expect(find.text('1 brano non si può misurare'), findsOneWidget);
    expect(find.textContaining('Formato non supportato'), findsNothing);
    await h.dispose(tester);
    (h, _) = await _open(tester, (done: 1, total: 2, unsupported: 0, unreadable: 0));
    expect(find.textContaining('si può misurare'), findsNothing);
    expect(find.textContaining('File non leggibile'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('all measured or nothing to measure: no button', (tester) async {
    var (h, _) = await _open(tester, (done: 5, total: 5, unsupported: 0, unreadable: 0));
    expect(find.text('Tutti i brani misurabili sono misurati.'), findsOneWidget);
    expect(find.text('Misura ora'), findsNothing);
    expect(find.text('Pausa'), findsNothing);
    await h.dispose(tester);
    (h, _) = await _open(tester, (done: 0, total: 0, unsupported: 0, unreadable: 0));
    expect(find.text('Non ci sono brani da misurare.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Misura ora'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('waiting for the user to stop: it says so and offers «Misura ora», no «Pausa»', (tester) async {
    const waiting = (running: true, manual: false, paused: false, waiting: true);
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    var (h, runner) = await _open(tester, _some, state: waiting);
    expect(find.textContaining('lasci stare il telefono'), findsOneWidget);
    expect(find.text('Pausa'), findsNothing);
    await tester.tap(find.text('Misura ora'));
    await tester.pump();
    expect(runner.measured, 1);
    expect(find.text('Pausa'), findsOneWidget);
    await h.dispose(tester);
    debugIsDesktopOverride = true;
    (h, _) = await _open(tester, _some, state: waiting);
    expect(find.textContaining('non usi il computer'), findsOneWidget);
    await h.dispose(tester);
    debugIsDesktopOverride = null;
  });

  testWidgets('only unreachable files left: how many, and no button', (tester) async {
    final (h, _) = await _open(tester, (done: 5, total: 8, unsupported: 0, unreadable: 0), unreachable: 3);
    expect(find.text('3 file non sono raggiungibili ora.'), findsOneWidget);
    expect(find.text('Misura ora'), findsNothing);
    expect(find.text('Pausa'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('first in the Daylist settings, at 360 dp and text scale 2.0, with a 48 dp button', (tester) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (h, _) = await _open(tester, _some, page: true, scale: 2);
    expect(find.text('Misura di ritmo e intensità'), findsWidgets);
    expect(find.text('800 di 2400'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(DaylistMeasureCard)).dy,
        lessThan(tester.getTopLeft(find.byType(DaylistSlotsTiles)).dy));
    expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
