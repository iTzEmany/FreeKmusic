import 'package:codecore/providers/traits_providers.dart';
import 'package:codecore/ui/screens/settings/daylist_settings.dart';
import 'package:codecore/ui/screens/settings/daylist_settings/daylist_measure_card.dart';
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
    state = (running: true, manual: true, paused: false);
  }

  @override
  void pause() => state = (running: false, manual: false, paused: true);
}

const _idle = (running: false, manual: false, paused: false);

Future<(Harness, _FakeRunner)> _open(
  WidgetTester tester,
  MeasureProgress progress, {
  TraitsRunnerState state = _idle,
  Widget child = const DaylistMeasureCard(),
  double scale = 1,
}) async {
  final h = await Harness.create(tester);
  final runner = _FakeRunner(state);
  await h.pump(
    tester,
    Scaffold(body: SingleChildScrollView(child: child)),
    textScale: scale,
    extraOverrides: [
      traitsRunnerProvider.overrideWith(() => runner),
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

  testWidgets('in the Daylist settings, at 360 dp and text scale 2.0, with a 48 dp button', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (h, _) = await _open(tester, _some, child: const DaylistSlotsTiles(), scale: 2);
    expect(find.byType(DaylistMeasureCard), findsOneWidget);
    expect(find.text('800 di 2400'), findsOneWidget);
    expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
