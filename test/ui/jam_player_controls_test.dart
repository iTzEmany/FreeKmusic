import 'dart:async';

import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_clock.dart';
import 'package:codecore/services/jam/jam_guest.dart';
import 'package:codecore/services/jam/jam_guest_link.dart';
import 'package:codecore/services/jam/jam_host.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

/// Only answers the time probe: [alive] false is a dead link or an ended session.
class _Link extends JamGuest {
  _Link(this.alive) : super(local: JamHost(deviceId: 'peer', deviceName: 'PC'));
  bool alive;

  @override
  Future<JamTimeSample?> probeHostTime(int Function() localNow) async => alive ? (t0: 0, hostMs: 0, t1: 0) : null;
}

/// The real controller, with the host's answer and the link stubbed.
class _Jam extends JamController {
  _Jam(this.initial, {this.answer, this.alive = true});
  final JamUiState initial;
  final JamError? answer;
  final bool alive;
  final sent = <JamCommand>[];
  late final link = _Link(alive);

  /// Set: the answer comes when the test completes it.
  Completer<JamError?>? held;

  void put(JamUiState s) => state = s;

  @override
  JamGuestLink? get guestLink => link;

  @override
  JamUiState build() => initial;

  @override
  Future<JamError?> send(JamCommand cmd) async {
    sent.add(cmd);
    return held == null ? answer : held!.future;
  }
}

JamUiState _jam({bool remote = false, JamMode mode = JamMode.host, JamRepeat rep = JamRepeat.off}) => JamUiState(
  phase: JamPhase.active,
  role: JamRole.guest,
  remote: remote,
  jam: JamState(
    version: 1,
    items: const [JamItem(id: 1, ownerDeviceId: 'host', title: 'Prima', ext: 'mp3', durationMs: 180000)],
    currentIndex: 0,
    hostDeviceId: 'host',
    outputDeviceId: 'host',
    mode: mode,
    rep: rep,
  ),
);

Future<Harness> _open(WidgetTester tester, _Jam jam) async {
  tester.view.physicalSize = const Size(411, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester);
  await h.pump(tester, const JamScreen(), extraOverrides: [jamProvider.overrideWith(() => jam)]);
  await tester.pump(const Duration(milliseconds: 100));
  return h;
}

/// The answer arrives and its message slides in (it must not be waited out).
Future<void> _answer(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _close(WidgetTester tester, Harness h) async {
  await tester.pumpWidget(const SizedBox());
  await h.dispose(tester);
}

const _gone = 'Chi ospita ha un’app più vecchia: tasto nascosto';

void main() {
  testWidgets('shuffle sends one seeded command and never stays lit', (tester) async {
    final jam = _Jam(_jam());
    final h = await _open(tester, jam);
    await tester.tap(find.byTooltip('Casuale'));
    await tester.pump();
    expect(jam.sent.single.type, JamCommandType.shuffle);
    expect(jam.sent.single.seed, isNotNull);
    expect(find.byTooltip('Casuale'), findsOneWidget);
    await _close(tester, h);
  });

  for (final (mode, rep, tooltip, next) in [
    (JamMode.host, JamRepeat.off, 'Ripeti: spenta', JamRepeat.all),
    (JamMode.host, JamRepeat.all, 'Ripeti: tutto', JamRepeat.one),
    (JamMode.host, JamRepeat.one, 'Ripeti: brano', JamRepeat.off),
    (JamMode.together, JamRepeat.off, 'Ripeti: spenta', JamRepeat.one),
    (JamMode.together, JamRepeat.one, 'Ripeti: brano', JamRepeat.off),
  ]) {
    testWidgets('repeat in ${mode.name}: ${rep.name} -> ${next.name}', (tester) async {
      final jam = _Jam(_jam(mode: mode, rep: rep));
      final h = await _open(tester, jam);
      await tester.tap(find.byTooltip(tooltip));
      await tester.pump();
      expect(jam.sent.single.rep, next);
      await _close(tester, h);
    });
  }

  testWidgets('«Insieme»: shuffle is off, crossed, and says why', (tester) async {
    final jam = _Jam(_jam(mode: JamMode.together));
    final h = await _open(tester, jam);
    await tester.tap(find.byTooltip('Casuale: spento in «Coda insieme»'));
    await tester.pump();
    expect(jam.sent, isEmpty);
    expect(find.byKey(const ValueKey('jam-shuffle-off')), findsOneWidget);
    expect(find.textContaining('il casuale è spento'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester, h);
  });

  for (final (name, remote, answer, alive, gone) in [
    ('LAN host answers invalid', false, JamError.invalid, true, true),
    ('remote host stays silent', true, JamError.notFound, true, true),
    ('remote silence because the link dropped', true, JamError.notFound, false, false),
    ('invalid from an ended session', false, JamError.invalid, false, false),
    ('LAN host unreachable', false, JamError.unreachable, true, false),
    ('LAN not found', false, JamError.notFound, true, false),
    ('forbidden', false, JamError.forbidden, true, false),
  ]) {
    testWidgets('$name: ${gone ? 'that button goes, the other stays' : 'the buttons stay'}', (tester) async {
      final jam = _Jam(_jam(remote: remote), answer: answer, alive: alive);
      final h = await _open(tester, jam);
      await tester.tap(find.byTooltip('Casuale'));
      await _answer(tester);
      expect(find.byTooltip('Casuale'), gone ? findsNothing : findsOneWidget);
      expect(find.text(_gone), gone ? findsOneWidget : findsNothing);
      expect(find.byTooltip('Ripeti: spenta'), findsOneWidget);
      if (gone) {
        await tester.tap(find.byTooltip('Ripeti: spenta'));
        await _answer(tester);
        expect(find.byTooltip('Ripeti: spenta'), findsNothing);
        expect(find.byTooltip('Brano successivo'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await _close(tester, h);
    });
  }

  testWidgets('remote: the link was down when the command left and is back when it gives up: the button stays', (tester) async {
    final jam = _Jam(_jam(remote: true), alive: false)..held = Completer<JamError?>();
    final h = await _open(tester, jam);
    await tester.tap(find.byTooltip('Casuale'));
    await tester.pump();
    jam.link.alive = true;
    jam.held!.complete(JamError.notFound);
    await _answer(tester);
    expect(find.byTooltip('Casuale'), findsOneWidget);
    expect(find.text(_gone), findsNothing);
    await _close(tester, h);
  });

  testWidgets('remote: the result was lost but the command worked: the button stays', (tester) async {
    final jam = _Jam(_jam(remote: true))..held = Completer<JamError?>();
    final h = await _open(tester, jam);
    await tester.tap(find.byTooltip('Ripeti: spenta'));
    await tester.pump();
    jam.put(_jam(remote: true, rep: JamRepeat.all));
    await tester.pump();
    jam.held!.complete(JamError.notFound);
    await _answer(tester);
    expect(find.byTooltip('Ripeti: tutto'), findsOneWidget);
    expect(find.text(_gone), findsNothing);
    await _close(tester, h);
  });

  testWidgets('a second refusal of the same button says nothing again', (tester) async {
    final jam = _Jam(_jam(), answer: JamError.invalid);
    final h = await _open(tester, jam);
    expect((await jam.sendMode(const JamCommand.shuffle(1))).gone, isTrue);
    expect((await jam.sendMode(const JamCommand.shuffle(2))).gone, isFalse);
    await _close(tester, h);
  });

  testWidgets('remote: repeat turned off with a lost answer keeps the button', (tester) async {
    final jam = _Jam(_jam(remote: true, rep: JamRepeat.one))..held = Completer<JamError?>();
    final h = await _open(tester, jam);
    await tester.tap(find.byTooltip('Ripeti: brano'));
    await tester.pump();
    jam.put(_jam(remote: true));
    await tester.pump();
    jam.held!.complete(JamError.notFound);
    await _answer(tester);
    expect(find.byTooltip('Ripeti: spenta'), findsOneWidget);
    expect(find.text(_gone), findsNothing);
    await _close(tester, h);
  });

}
