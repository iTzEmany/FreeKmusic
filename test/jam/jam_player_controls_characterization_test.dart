// Flipped by F-1551/F-1555/F-1557 (fase 250..252): the Jam gets shuffle, repeat, heart; the timer follows the Jam.
// Characterization test (phase 243.4): the controls of the Jam player today.
// - `NpControls` on a `JamNpSource`: its own one-shot shuffle (not the player's) and repeat (251.2);
// - no heart (favourite) on the Jam screen;
// - the sleep timer chip is there on an output and stops only this phone's Jam player (251.6).
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_np_source.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart';
import 'package:codecore/providers/sleep_timer_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _FakeJam extends JamController {
  _FakeJam(this.initial);

  @override
  String get ownId => 'host';

  final JamUiState initial;

  @override
  JamUiState build() => initial;

  @override
  Future<JamError?> send(JamCommand cmd) async => null;
}

JamUiState _active({required bool host}) => JamUiState(
  phase: JamPhase.active,
  role: host ? JamRole.host : JamRole.guest,
  peerName: 'Telefono',
  peerId: 'peer',
  jam: const JamState(
    version: 3,
    items: [
      JamItem(id: 1, ownerDeviceId: 'host', title: 'Prima', ext: 'mp3', artist: 'Band', durationMs: 180000),
      JamItem(id: 2, ownerDeviceId: 'peer', title: 'Seconda', ext: 'mp3', durationMs: 200000),
    ],
    currentIndex: 0,
    playing: true,
    hostDeviceId: 'host',
    outputDeviceId: 'host',
  ),
);

Future<Harness> _open(WidgetTester tester, {required bool host}) async {
  tester.view.physicalSize = const Size(411, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  await h.pump(
    tester,
    const JamScreen(),
    extraOverrides: [jamProvider.overrideWith(() => _FakeJam(_active(host: host)))],
  );
  await tester.pump(const Duration(milliseconds: 100));
  return h;
}

void main() {
  for (final host in [true, false]) {
    testWidgets('${host ? 'host' : 'guest'}: shuffle and repeat of the Jam, no heart; previous, play, next are there', (tester) async {
      final h = await _open(tester, host: host);
      expect(find.byType(NpControls), findsOneWidget);
      expect(tester.widget<NpControls>(find.byType(NpControls)).source, isA<JamNpSource>());
      expect(find.byType(ShuffleModeButton), findsNothing);
      expect(find.byTooltip('Casuale'), findsOneWidget);
      expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.byTooltip('Brano precedente'), findsOneWidget);
      expect(find.byTooltip('Brano successivo'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await h.dispose(tester);
    });
  }

  testWidgets('the sleep timer chip of an output sets this phone\'s Jam timer, not the local player\'s', (tester) async {
    final h = await _open(tester, host: true);
    expect(find.byKey(const Key('np-sleep-chip')), findsOneWidget);
    expect(h.handler.pauseAtTrackEnd, isFalse);
    await tester.tap(find.byKey(const Key('np-sleep-chip')));
    await tester.pumpAndSettle();
    expect(find.text('Si ferma solo il tuo telefono.'), findsOneWidget);
    await tester.tap(find.text('A fine brano'));
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(tester.element(find.byType(JamScreen)));
    expect(c.read(sleepTimerProvider).atTrackEnd, isTrue);
    expect(h.handler.pauseAtTrackEnd, isFalse); // the local player is not the one playing
    await tester.pumpWidget(const SizedBox());
    await h.dispose(tester);
  });
}
