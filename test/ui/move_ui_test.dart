import 'dart:async';
import 'dart:io';

import 'package:codecore/data/repositories/backup_merge.dart' show MergeReport;
import 'package:codecore/providers/move_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/move/move_screens.dart';
import 'package:codecore/ui/screens/onboarding/onboarding_gate.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/widgets/format_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _old = TrustedDevice(id: 'old', name: 'Redmi', fingerprint: 'a1f309bc77d24e10ffee0011', pairedAt: 1);
const _peer = Peer(id: 'old', name: 'Redmi', host: '10.0.0.2', port: 5000, platform: 'android', tlsPort: 5001);

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => const ShareHubState(peers: [_peer]);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class _Client implements MoveClient {
  _Client({this.capable_ = true});
  final bool capable_;
  bool ended = false;
  @override
  Future<bool> capable() async => capable_;
  @override
  Future<MoveSession> start({int? ownSchemaVersion}) async =>
      const MoveSession(token: 't', schemaVersion: 1, appVersion: '1', flavor: 'full');
  @override
  Future<MoveManifest> manifest() async =>
      const MoveManifest(schemaVersion: 1, appVersion: '1', flavor: 'full', folders: [], files: []);
  @override
  Future<void> downloadBackup(File dest) async {}
  @override
  Future<void> end() async => ended = true;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Copy implements MoveCopy {
  _Copy(this.result);
  final MoveCopyResult result;
  @override
  String get musicRoot => '/m';
  @override
  String get podcastsDir => '/p';
  @override
  Future<MoveCopyResult> run(MoveManifest m, {MoveProgress? onProgress, MoveCancel? cancel}) async => result;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Apply implements MoveApply {
  _Apply({required this.empty});
  final bool empty;
  final modes = <MoveMode>[];
  @override
  Future<bool> isEmptyLibrary() async => empty;
  @override
  Future<MergeReport?> apply({required File backupZip, required Map<String, String> folderMap, required String podcastsDir, required MoveMode mode}) async {
    modes.add(mode);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Rig {
  _Rig({bool capable = true, bool empty = true, MoveCopyResult? copy})
      : client = _Client(capable_: capable),
        apply = _Apply(empty: empty),
        copy = copy ?? const MoveCopyResult();
  final _Client client;
  final _Apply apply;
  final MoveCopyResult copy;
  int restarts = 0;

  List<Override> get overrides => [
        shareHubProvider.overrideWith(_Hub.new),
        moveClientFactoryProvider.overrideWithValue((_, _) => client),
        moveCopyFactoryProvider.overrideWithValue((_) async => _Copy(copy)),
        moveApplyProvider.overrideWith((_) async => apply),
        moveRestartProvider.overrideWithValue(() async {
          restarts++;
          return true;
        }),
      ];
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _runMove(WidgetTester tester, Harness h, _Rig rig) async {
  await h.pump(tester, const MoveReceiveScreen(), extraOverrides: rig.overrides);
  final c = ProviderScope.containerOf(tester.element(find.byType(MoveReceiveScreen)));
  unawaited(c.read(moveProvider.notifier).startWith(_old)); // it waits for the tap at the choice
  await _settle(tester);
  await _settle(tester);
}

void main() {
  testWidgets('first run: the offer, Salta, and it does not come back (R-367)', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(tester, const OnboardingGate(offerMove: true, child: Scaffold(body: Text('APP'))));
    await _settle(tester);
    expect(find.text('Vieni da un altro dispositivo?'), findsOneWidget);
    await tester.tap(find.text('Salta'));
    await _settle(tester);
    expect(find.text('Vieni da un altro dispositivo?'), findsNothing);
    expect(h.store.moveOfferSeen, isTrue);
    await h.dispose(tester);

    final h2 = await Harness.create(tester);
    await h2.pump(tester, const OnboardingGate(offerMove: true, child: Scaffold(body: Text('APP'))));
    await _settle(tester);
    expect(find.text('Vieni da un altro dispositivo?'), findsOneWidget, reason: 'a fresh install asks again');
    await h2.store.markMoveOfferSeen();
    await h2.pump(tester, const OnboardingGate(offerMove: true, child: Scaffold(body: Text('APP'))));
    await _settle(tester);
    expect(find.text('Vieni da un altro dispositivo?'), findsNothing);
    await h2.dispose(tester);
  });

  testWidgets('settings: the Trasloco entry leads to the two roles (R-367)', (tester) async {
    tester.view.physicalSize = const Size(500, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(tester, const Scaffold(body: SettingsScreen(initial: SettingsPage.backup)));
    await tester.ensureVisible(find.text('Trasloco').last);
    await tester.tap(find.text('Trasloco').last);
    await tester.pumpAndSettle();
    expect(find.text('Manda da qui'), findsOneWidget);
    expect(find.text('Ricevi qui'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('new library with tracks: Sostituisci / Unisci is asked; Unisci merges (R-373)', (tester) async {
    final h = await Harness.create(tester, tracks: 5);
    final rig = _Rig(empty: false);
    await _runMove(tester, h, rig);
    expect(find.text('Qui ci sono già dei brani'), findsOneWidget);
    expect(find.text('Sostituisci'), findsOneWidget);
    await tester.tap(find.text('Unisci'));
    await _settle(tester);
    expect(rig.apply.modes, [MoveMode.merge]);
    expect(find.text('Trasloco finito'), findsOneWidget);
    expect(rig.restarts, 0);
    expect(rig.client.ended, isTrue);
    await h.dispose(tester);
  });

  testWidgets('empty new library: no question, replaced and restarted (R-373)', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    await _runMove(tester, h, rig);
    expect(find.text('Qui ci sono già dei brani'), findsNothing);
    expect(rig.apply.modes, [MoveMode.replace]);
    expect(rig.restarts, 1);
    await h.dispose(tester);
  });

  testWidgets('the old device without the capability: «Aggiorna l’app per il trasloco» (R-379)', (tester) async {
    final h = await Harness.create(tester);
    await _runMove(tester, h, _Rig(capable: false));
    expect(find.text('Aggiorna l’app per il trasloco'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('not enough space: the message carries the two numbers, nothing applied', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig(copy: const MoveCopyResult(needed: 21400000000, free: 18200000000));
    await _runMove(tester, h, rig);
    expect(find.text('Spazio non sufficiente'), findsOneWidget);
    expect(find.textContaining(formatBytes(21400000000)), findsOneWidget);
    expect(find.textContaining(formatBytes(18200000000)), findsOneWidget);
    expect(rig.apply.modes, isEmpty);
    await h.dispose(tester);
  });

  testWidgets('the old device: «Mandare tutto a …?» denies unless «Manda» is tapped; gone with the screen', (tester) async {
    final h = await Harness.create(tester);
    await h.pump(tester, const MoveSendScreen(), extraOverrides: [shareHubProvider.overrideWith(_Hub.new)]);
    final c = ProviderScope.containerOf(tester.element(find.byType(MoveSendScreen)));
    final hub = c.read(shareHubProvider.notifier);

    var answer = hub.onMoveConfirm!('Pixel');
    await tester.pumpAndSettle();
    expect(find.text('Mandare tutto a Pixel?'), findsOneWidget);
    await tester.tap(find.text('Annulla').last);
    await tester.pumpAndSettle();
    expect(await answer, isFalse);

    answer = hub.onMoveConfirm!('Pixel');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manda'));
    await tester.pumpAndSettle();
    expect(await answer, isTrue);

    await tester.pumpWidget(const SizedBox());
    expect(hub.onMoveConfirm, isNull, reason: 'no screen, no question: the server denies');
    await h.dispose(tester);
  });
}
