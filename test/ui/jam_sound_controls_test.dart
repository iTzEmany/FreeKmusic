// 251.5/251.6: the equalizer and the sleep timer are there only on a phone that plays.
import 'package:codecore/providers/equalizer_providers.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/audio/equalizer.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_equalizer.dart';

class _Jam extends JamController {
  final eq = FakeEq();

  @override
  String get ownId => 'me';

  @override
  Equalizer? get equalizer => eq;

  @override
  JamUiState build() => _ui(['me']);

  void outputs(List<String> ids) => state = _ui(ids);

  void finish() => state = const JamUiState(phase: JamPhase.ended);
}

JamUiState _ui(List<String> outputs) => JamUiState(
  phase: JamPhase.active,
  role: JamRole.guest,
  jam: JamState(
    version: 1,
    items: const [JamItem(id: 1, ownerDeviceId: 'host', title: 'Prima', ext: 'mp3', durationMs: 180000)],
    currentIndex: 0,
    hostDeviceId: 'host',
    outputDeviceId: outputs.first,
  ),
);

void main() {
  testWidgets('equalizer entry, equalizer and timer follow the outputs', (tester) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final jam = _Jam();
    final h = await Harness.create(tester);
    await h.pump(tester, const JamScreen(), extraOverrides: [jamProvider.overrideWith(() => jam)]);
    await tester.pump(const Duration(milliseconds: 100));
    final c = ProviderScope.containerOf(tester.element(find.byType(JamScreen)));
    c.listen(equalizerProvider, (_, _) {});
    c.listen(equalizerApplierProvider, (_, _) {});
    await tester.pump();
    expect(jam.eq.gainCalls, isNotEmpty); // the curve went to the Jam's player

    Future<void> menu() async {
      await tester.tap(find.byTooltip('Altre azioni'));
      await tester.pumpAndSettle();
    }

    expect(c.read(equalizerProvider), same(jam.eq));
    expect(find.byKey(const Key('np-sleep-chip')), findsOneWidget);
    await menu();
    expect(find.text('Equalizzatore'), findsOneWidget);
    Navigator.of(tester.element(find.text('Equalizzatore'))).pop();
    await tester.pumpAndSettle();

    jam.outputs(['host']);
    await tester.pumpAndSettle();
    expect(c.read(equalizerProvider), isNot(same(jam.eq)));
    expect(find.byKey(const Key('np-sleep-chip')), findsNothing);
    await menu();
    expect(find.text('Equalizzatore'), findsNothing);
    Navigator.of(tester.element(find.text('Esci dalla Jam'))).pop();
    await tester.pumpAndSettle();

    jam.outputs(['me']);
    jam.finish();
    await tester.pump();
    expect(c.read(equalizerProvider), isNot(same(jam.eq)));
    await tester.pumpWidget(const SizedBox());
    await h.dispose(tester);
  });

  testWidgets('not an output: no equalizer row even where the player has one', (tester) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final jam = _Jam();
    final h = await Harness.create(tester);
    await h.pump(tester, const JamScreen(), extraOverrides: [
      jamProvider.overrideWith(() => jam),
      equalizerProvider.overrideWithValue(FakeEq()), // the main player's
    ]);
    jam.outputs(['host']);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Altre azioni'));
    await tester.pumpAndSettle();
    expect(find.text('Equalizzatore'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await h.dispose(tester);
  });

}
