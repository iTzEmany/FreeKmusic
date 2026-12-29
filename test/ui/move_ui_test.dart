import 'dart:async';
import 'dart:io';

import 'package:codecore/data/repositories/backup_merge.dart' show MergeReport;
import 'package:codecore/providers/move_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/pairing.dart';
import 'package:codecore/services/share/pairing_client.dart' show PairedPeer;
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/ui/screens/move/move_screens.dart';
import 'package:codecore/ui/screens/onboarding/onboarding_gate.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/core/text/format_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

const _old = TrustedDevice(
  id: 'old',
  name: 'Redmi',
  fingerprint: 'a1f309bc77d24e10ffee0011',
  pairedAt: 1,
);
const _peer = Peer(
  id: 'old',
  name: 'Redmi',
  host: '10.0.0.2',
  port: 5000,
  platform: 'android',
  tlsPort: 5001,
);

class _Hub extends ShareHubNotifier {
  final requests = StreamController<PairRequest>.broadcast();
  final rejected = <PairRequest>[];
  @override
  Stream<PairRequest> get pairRequests => requests.stream;
  @override
  bool acceptPairing(PairRequest r) {
    r.state = PairState.accepted;
    return true;
  }

  @override
  void rejectPairing(PairRequest r) => rejected.add(r);
  int pairCalls = 0;
  @override
  Future<PairedPeer> pairWith(
    Peer peer,
    Future<String?> Function(String, int?) askPin,
  ) async {
    pairCalls++;
    return PairedPeer(id: peer.id, name: peer.name, fingerprint: 'fp');
  }

  @override
  ShareHubState build() => const ShareHubState(peers: [_peer]);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class _Client implements MoveClient {
  _Client({
    this.capable_ = true,
    this.manifest_,
    this.startGate,
    this.downloadGate,
    this.startFails = 0,
  });
  int startFails;
  int starts = 0;
  final bool capable_;
  final MoveManifest? manifest_;
  final Completer<void>? startGate, downloadGate;
  int ends = 0;
  bool get ended => ends > 0;
  @override
  Future<bool> capable() async => capable_;
  @override
  Future<MoveSession> start({int? ownSchemaVersion}) async {
    await startGate?.future;
    starts++;
    if (startFails > 0) {
      startFails--;
      throw const MoveException(MoveFailure.refused);
    }
    return const MoveSession(
      token: 't',
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'full',
    );
  }

  @override
  Future<MoveManifest> manifest() async =>
      manifest_ ??
      const MoveManifest(
        schemaVersion: 1,
        appVersion: '1',
        flavor: 'full',
        folders: [],
        files: [],
      );
  @override
  Future<void> downloadBackup(File dest) async => await downloadGate?.future;
  @override
  Future<void> end() async => ends++;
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
  Future<MoveCopyResult> run(
    MoveManifest m, {
    MoveProgress? onProgress,
    MoveCancel? cancel,
    MoveJournal? journal,
  }) async => result;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Apply implements MoveApply {
  _Apply({required this.empty, this.gate});
  final bool empty;
  final Completer<void>? gate;
  final modes = <MoveMode>[];
  final fileMaps = <Map<String, String>>[];
  @override
  Future<bool> isEmptyLibrary() async => empty;
  @override
  Future<MergeReport?> apply({
    required File backupZip,
    required Map<String, String> folderMap,
    Map<String, String> fileMap = const {},
    required String podcastsDir,
    required MoveMode mode,
  }) async {
    modes.add(mode);
    fileMaps.add(fileMap);
    await gate?.future;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Rig {
  _Rig({
    bool capable = true,
    bool empty = true,
    MoveCopyResult? copy,
    MoveManifest? manifest,
    Completer<void>? startGate,
    Completer<void>? downloadGate,
    Completer<void>? applyGate,
    int startFails = 0,
  }) : client = _Client(
         startFails: startFails,
         capable_: capable,
         manifest_: manifest,
         startGate: startGate,
         downloadGate: downloadGate,
       ),
       apply = _Apply(empty: empty, gate: applyGate),
       copy = copy ?? const MoveCopyResult();
  final _Client client;
  final _Apply apply;
  late final hub = _Hub();
  final MoveCopyResult copy;
  int restarts = 0;

  List<Override> get overrides => [
    shareHubProvider.overrideWith(() => hub),
    moveClientFactoryProvider.overrideWithValue((_, _) => client),
    moveCopyFactoryProvider.overrideWithValue((_) async => _Copy(copy)),
    moveApplyProvider.overrideWith((_) async => apply),
    moveJournalFileProvider.overrideWithValue(
      () async =>
          File('${Directory.systemTemp.path}/move-ui-none/journal.json'),
    ),
    moveRestartProvider.overrideWithValue(() async {
      restarts++;
      return true;
    }),
  ];
}

Future<void> _settle(WidgetTester tester) async {
  // The journal is a real file: each read finishes outside the fake clock and needs a pump.
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<ProviderContainer> _runMove(
  WidgetTester tester,
  Harness h,
  _Rig rig,
) async {
  await h.pump(
    tester,
    const MoveReceiveScreen(),
    extraOverrides: rig.overrides,
  );
  final c = ProviderScope.containerOf(
    tester.element(find.byType(MoveReceiveScreen)),
  );
  unawaited(
    c.read(moveProvider.notifier).startWith(_old),
  ); // it waits for the tap at the choice
  await _settle(tester);
  await _settle(tester);
  return c;
}

const _oneFile = MoveManifest(
  schemaVersion: 1,
  appVersion: '1',
  flavor: 'full',
  folders: ['/old/Music'],
  files: [MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 1)],
);

void main() {
  testWidgets(
    'first run: the offer, Salta, and it does not come back (R-367)',
    (tester) async {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const OnboardingGate(
          offerMove: true,
          child: Scaffold(body: Text('APP')),
        ),
      );
      await _settle(tester);
      expect(find.text('Vieni da un altro dispositivo?'), findsOneWidget);
      await tester.tap(find.text('Salta'));
      await _settle(tester);
      expect(find.text('Vieni da un altro dispositivo?'), findsNothing);
      expect(h.store.moveOfferSeen, isTrue);
      await h.dispose(tester);

      final h2 = await Harness.create(tester);
      await h2.pump(
        tester,
        const OnboardingGate(
          offerMove: true,
          child: Scaffold(body: Text('APP')),
        ),
      );
      await _settle(tester);
      expect(
        find.text('Vieni da un altro dispositivo?'),
        findsOneWidget,
        reason: 'a fresh install asks again',
      );
      await h2.store.markMoveOfferSeen();
      await h2.pump(
        tester,
        const OnboardingGate(
          offerMove: true,
          child: Scaffold(body: Text('APP')),
        ),
      );
      await _settle(tester);
      expect(find.text('Vieni da un altro dispositivo?'), findsNothing);
      await h2.dispose(tester);
    },
  );

  testWidgets('settings: the Trasloco entry leads to the two roles (R-367)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester);
    await h.pump(
      tester,
      const Scaffold(body: SettingsScreen(initial: SettingsPage.backup)),
    );
    await tester.ensureVisible(find.text('Sposta tutto su un altro dispositivo').last);
    await tester.tap(find.text('Sposta tutto su un altro dispositivo').last);
    await tester.pumpAndSettle();
    expect(find.text('Manda da qui'), findsOneWidget);
    expect(find.text('Ricevi qui'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets(
    'new library with tracks: Sostituisci / Unisci is asked; Unisci merges (R-373)',
    (tester) async {
      final h = await Harness.create(tester, tracks: 5);
      final rig = _Rig(empty: false);
      await _runMove(tester, h, rig);
      await pumpUntil(tester, () => find.text('Unisci').evaluate().isNotEmpty, reason: 'the question', step: const Duration(milliseconds: 100));
      expect(find.text('Qui ci sono già dei brani'), findsOneWidget);
      expect(find.text('Sostituisci'), findsOneWidget);
      await tester.tap(find.text('Unisci'));
      await pumpUntil(tester, () => find.text('Trasloco finito').evaluate().isNotEmpty, reason: 'merged', step: const Duration(milliseconds: 100));
      expect(rig.apply.modes, [MoveMode.merge]);
      expect(find.text('Trasloco finito'), findsOneWidget);
      expect(rig.restarts, 0);
      expect(rig.client.ended, isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'empty new library: no question, replaced and restarted (R-373)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig();
      await _runMove(tester, h, rig);
      await pumpUntil(tester, () => rig.restarts == 1, reason: 'applied and restarted', step: const Duration(milliseconds: 100));
      expect(find.text('Qui ci sono già dei brani'), findsNothing);
      expect(rig.apply.modes, [MoveMode.replace]);
      expect(rig.restarts, 1);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'the old device without the capability: «Aggiorna l’app per il trasloco» (R-379)',
    (tester) async {
      final h = await Harness.create(tester);
      await _runMove(tester, h, _Rig(capable: false));
      expect(find.text('Aggiorna l’app per il trasloco'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'not enough space: the message carries the two numbers, nothing applied',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(
        copy: const MoveCopyResult(needed: 21400000000, free: 18200000000),
      );
      await _runMove(tester, h, rig);
      expect(find.text('Spazio non sufficiente'), findsOneWidget);
      expect(find.textContaining(formatBytes(21400000000)), findsOneWidget);
      expect(find.textContaining(formatBytes(18200000000)), findsOneWidget);
      expect(rig.apply.modes, isEmpty);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'the old device: «Mandare tutto a …?» denies unless «Manda» is tapped; gone with the screen',
    (tester) async {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const MoveSendScreen(),
        extraOverrides: [shareHubProvider.overrideWith(_Hub.new)],
      );
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MoveSendScreen)),
      );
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
      expect(
        hub.onMoveConfirm,
        isNull,
        reason: 'no screen, no question: the server denies',
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'the apply gets the real destination of each copied file (a renamed one included)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(
        manifest: _oneFile,
        copy: const MoveCopyResult(
          files: [
            MoveFileResult(0, dest: '/m/a (2).mp3', note: 'renamedExists'),
          ],
        ),
      );
      await _runMove(tester, h, rig);
      expect(rig.apply.fileMaps, [
        {'/old/Music/a.mp3': '/m/a (2).mp3'},
      ]);
      expect(
        find.textContaining('a.mp3: rinominato: il nome esisteva già'),
        findsOneWidget,
        reason: 'the done page lists what changed',
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'every file skipped: an error, nothing applied, no restart, the token ended',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(
        manifest: _oneFile,
        copy: const MoveCopyResult(
          files: [MoveFileResult(0, skip: MoveSkip.unreadable)],
        ),
      );
      await _runMove(tester, h, rig);
      expect(rig.apply.modes, isEmpty);
      expect(rig.restarts, 0);
      expect(rig.client.ended, isTrue);
      expect(find.text('Trasloco finito'), findsNothing);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'cancel while the old device has not answered: late accept ends the token, nothing runs',
    (tester) async {
      final h = await Harness.create(tester);
      final gate = Completer<void>();
      final rig = _Rig(startGate: gate);
      final c = await _runMove(tester, h, rig);
      expect(c.read(moveProvider).phase, MovePhase.confirming);
      await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
      expect(rig.client.ends, 1);
      gate.complete();
      await _settle(tester);
      expect(
        rig.client.ends,
        2,
        reason: 'the token granted after the cancel is ended too',
      );
      expect(c.read(moveProvider).phase, MovePhase.idle);
      expect(rig.apply.modes, isEmpty);
      expect(rig.restarts, 0);
      await h.dispose(tester);
    },
  );

  testWidgets('cancel during the backup download: no apply, no restart', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    final gate = Completer<void>();
    final rig = _Rig(downloadGate: gate);
    final c = await _runMove(tester, h, rig);
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    gate.complete();
    await _settle(tester);
    expect(rig.client.ended, isTrue);
    expect(c.read(moveProvider).phase, MovePhase.idle);
    expect(rig.apply.modes, isEmpty);
    expect(rig.restarts, 0);
    await h.dispose(tester);
  });

  testWidgets('cancel at «Sostituisci / Unisci»: ended, no apply, no restart', (
    tester,
  ) async {
    final h = await Harness.create(tester, tracks: 5);
    final rig = _Rig(empty: false);
    final c = await _runMove(tester, h, rig);
    expect(find.text('Qui ci sono già dei brani'), findsOneWidget);
    expect(
      find.text('Annulla'),
      findsOneWidget,
      reason: 'Cancel is there while choosing',
    );
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    await _settle(tester);
    expect(rig.client.ended, isTrue);
    expect(rig.apply.modes, isEmpty);
    expect(rig.restarts, 0);
    await h.dispose(tester);
  });

  testWidgets('cancel while applying: no restart, state back to idle', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    final gate = Completer<void>();
    final rig = _Rig(applyGate: gate);
    final c = await _runMove(tester, h, rig);
    expect(c.read(moveProvider).phase, MovePhase.applying);
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    gate.complete();
    await _settle(tester);
    expect(rig.restarts, 0);
    expect(rig.client.ended, isTrue);
    expect(c.read(moveProvider).phase, MovePhase.idle);
    await h.dispose(tester);
  });

  testWidgets(
    'pairing: a second request neither replaces the PIN nor fails the move; only our accept after the PIN completes it',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig();
      await h.pump(
        tester,
        const MoveReceiveScreen(),
        extraOverrides: rig.overrides,
      );
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MoveReceiveScreen)),
      );
      await _settle(tester);
      c
          .read(trustedDevicesProvider.notifier)
          .add(_old); // already trusted: still needs the PIN and our accept
      PairRequest req(String id, String pin) => PairRequest(
        id: id,
        deviceId: 'old',
        name: 'Redmi $id',
        fingerprint: _old.fingerprint,
        pin: pin,
        expiresAt: DateTime(2100),
      );
      final first = req('1', '111111'), second = req('2', '222222');
      await tester.runAsync(() async {
        rig.hub.requests.add(first);
        rig.hub.requests.add(second);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      expect(c.read(moveProvider).pin, '111111');
      expect(rig.hub.rejected, [second]);
      second.state =
          PairState.expired; // a stale/foreign one does not fail the move
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      expect(c.read(moveProvider).phase, MovePhase.pairing);
      expect(
        rig.client.ended,
        isFalse,
        reason: 'trusted fingerprint but no PIN yet: nothing started',
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.textContaining('Redmi 1'),
        findsOneWidget,
        reason: 'the requester is named',
      );
      first.state = PairState.pinOk;
      await _settle(tester);
      await _settle(tester);
      expect(rig.apply.modes, [MoveMode.replace]);
      expect(c.read(trustedDevicesProvider).byId('old')!.mine, isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'right after pairing: «not trusted» is retried, then the move goes on',
    (tester) async {
      moveStartRetryDelay = const Duration(milliseconds: 20);
      addTearDown(() => moveStartRetryDelay = const Duration(seconds: 1));
      final h = await Harness.create(tester);
      final rig = _Rig(startFails: 2);
      await _runMove(tester, h, rig);
      await pumpUntil(tester, () => rig.restarts == 1, step: const Duration(milliseconds: 100), reason: 'the move ends');
      expect(rig.client.starts, 3);
      expect(rig.apply.modes, [MoveMode.replace]);
      await h.dispose(tester);
    },
  );

  testWidgets('a start that keeps being refused: cancel stops the retries', (
    tester,
  ) async {
    moveStartRetryDelay = const Duration(milliseconds: 20);
    addTearDown(() => moveStartRetryDelay = const Duration(seconds: 1));
    final h = await Harness.create(tester);
    final rig = _Rig(startFails: 1000);
    final c = await _runMove(tester, h, rig);
    await pumpUntil(tester, () => rig.client.starts > 1, step: const Duration(milliseconds: 100), reason: 'retrying');
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    await _settle(tester);
    final n = rig.client.starts;
    expect(n, greaterThan(1));
    await _settle(tester);
    expect(rig.client.starts, n);
    expect(rig.apply.modes, isEmpty);
    await h.dispose(tester);
  });

  testWidgets(
    'cancel at «Sostituisci / Unisci» keeps the copied files (the journal lists them for a resume)',
    (tester) async {
      final h = await Harness.create(tester, tracks: 5);
      final dir = tempDir();
      final mine = File('${dir.path}/a (2).mp3')..writeAsBytesSync([1]);
      final other = File('${dir.path}/a.mp3')..writeAsBytesSync([2]);
      final rig = _Rig(
        empty: false,
        manifest: _oneFile,
        copy: MoveCopyResult(files: [MoveFileResult(0, dest: mine.path)]),
      );
      final c = await _runMove(tester, h, rig);
      expect(c.read(moveProvider).phase, MovePhase.choosing);
      await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
      await _settle(tester);
      expect(mine.existsSync(), isTrue);
      expect(other.existsSync(), isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets('a move that completes keeps the copied files', (tester) async {
    final h = await Harness.create(tester);
    final dir = tempDir();
    final mine = File('${dir.path}/a.mp3')..writeAsBytesSync([1]);
    final rig = _Rig(
      manifest: _oneFile,
      copy: MoveCopyResult(files: [MoveFileResult(0, dest: mine.path)]),
    );
    await _runMove(tester, h, rig);
    expect(rig.apply.modes, [MoveMode.replace]);
    expect(mine.existsSync(), isTrue);
    await h.dispose(tester);
  });

  testWidgets(
    'the old device: a paired new device is paired again; the end of the move is shown',
    (tester) async {
      final h = await Harness.create(tester);
      await h.pump(
        tester,
        const MoveSendScreen(),
        extraOverrides: [shareHubProvider.overrideWith(_Hub.new)],
      );
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MoveSendScreen)),
      );
      c.read(trustedDevicesProvider.notifier).add(_old);
      final hub = c.read(shareHubProvider.notifier) as _Hub;
      await tester.tap(find.text('Redmi'));
      await _settle(tester);
      expect(hub.pairCalls, 1, reason: 'the new side waits for a pair request');

      final answer = hub.onMoveConfirm!('Redmi');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manda'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
      expect(find.text('Sto mandando la libreria'), findsOneWidget);
      hub.onMoveEnd!();
      await tester.pumpAndSettle();
      expect(find.text('Il trasloco è finito'), findsOneWidget);
      expect(find.text('Chiudi'), findsOneWidget);
      await h.dispose(tester);
    },
  );
}
