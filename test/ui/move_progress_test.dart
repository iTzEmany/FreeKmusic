import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:codecore/providers/settings_providers.dart' show settingsProvider;
import 'package:codecore/data/repositories/backup_merge.dart' show MergeReport;
import 'package:codecore/providers/move_providers.dart';
import 'package:codecore/providers/share_hub.dart';
import 'package:codecore/services/share/discovery.dart';
import 'package:codecore/services/share/move_apply.dart';
import 'package:codecore/services/share/move_client.dart';
import 'package:codecore/services/share/move_copy.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_keepalive.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/trusted_devices.dart';
import 'package:codecore/providers/share_providers.dart';
import 'package:codecore/ui/screens/move/move_progress.dart';
import 'package:codecore/ui/screens/move/move_screens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';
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

const _manifest = MoveManifest(
  schemaVersion: 1,
  appVersion: '1',
  flavor: 'full',
  folders: ['/old/Music'],
  files: [
    MoveFile(n: 0, folder: 0, relPath: 'a.mp3', size: 40),
    MoveFile(n: 1, folder: 0, relPath: 'b.mp3', size: 30),
    MoveFile(n: 2, folder: 0, relPath: 'c.mp3', size: 30),
  ],
);

class _Paired extends TrustedDevicesNotifier {
  @override
  TrustedDevices build() => TrustedDevices([_old]);
}

var _peers = const [_peer];

class _Hub extends ShareHubNotifier {
  @override
  ShareHubState build() => ShareHubState(peers: _peers);
  @override
  Future<void> enter() async {}
  @override
  Future<void> leave() async {}
}

class _Client implements MoveClient {
  int starts = 0, ends = 0;
  @override
  Future<bool> capable() async => true;
  @override
  Future<MoveSession> start({int? ownSchemaVersion}) async {
    starts++;
    return const MoveSession(
      token: 't',
      schemaVersion: 1,
      appVersion: '1',
      flavor: 'full',
    );
  }

  @override
  Future<MoveManifest> manifest() async => _manifest;
  @override
  Future<void> downloadBackup(File dest) async {}
  @override
  Future<void> end() async => ends++;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Reports [steps] (done bytes, file n), then waits for [gate] and returns what [cancel] says.
class _Copy implements MoveCopy {
  _Copy(this.steps, this.gate);
  final List<(int, int)> steps;
  final Completer<void> gate;
  int runs = 0;
  MoveJournal? seen;
  MoveFailure? fails;
  int? skipN;

  /// Files the fake "copied" (real, so a test can see whether they survive).
  List<String> dests = const [];
  @override
  int verifiedBytes = 0;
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
  }) async {
    runs++;
    seen = journal;
    for (final (done, n) in steps) {
      onProgress?.call(done, m.totalBytes, m.files[n]);
    }
    await gate.future;
    if (fails != null) throw MoveException(fails!);
    return MoveCopyResult(
      files: cancel?.cancelled == true
          ? const []
          : [
              for (final f in m.files)
                if (f.n == skipN)
                  MoveFileResult(f.n, skip: MoveSkip.unreadable)
                else
                  MoveFileResult(
                    f.n,
                    dest: dests.isEmpty ? '/m/${f.relPath}' : dests[f.n],
                  ),
            ],
      cancelled: cancel?.cancelled == true,
    );
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Apply implements MoveApply {
  int applies = 0;
  bool fails = false, empty = true;
  /// What «Unisci» writes into the preferences, as the real merge does.
  Future<void> Function()? merge;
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
    applies++;
    if (fails) throw StateError('apply failed');
    if (mode == MoveMode.merge && merge != null) {
      await merge!();
      return MergeReport();
    }
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Rig {
  _Rig({this.lite = false, List<(int, int)> steps = const []})
    : copy = _Copy(steps, Completer());
  final bool lite;
  final client = _Client();
  final _Copy copy;
  final apply = _Apply();
  final dir = tempDir('move-progress');
  File get journalFile => File('${dir.path}/move/journal.json');
  final keep = MoveKeepAlive(isAndroid: true);

  List<Override> get overrides => [
    trustedDevicesProvider.overrideWith(_Paired.new),
    shareHubProvider.overrideWith(_Hub.new),
    moveClientFactoryProvider.overrideWithValue((_, _) => client),
    moveCopyFactoryProvider.overrideWithValue((_) async => copy),
    moveApplyProvider.overrideWith((_) async => apply),
    moveJournalFileProvider.overrideWithValue(() async => journalFile),
    moveIsLiteProvider.overrideWithValue(lite),
    moveRestartProvider.overrideWithValue(() async => true),
    moveKeepAliveProvider.overrideWithValue(keep),
    moveRootsProvider.overrideWithValue(
      () async => (music: '${dir.path}/m', podcasts: '${dir.path}/p'),
    ),
  ];
}

/// Real file reads finish outside the fake clock: wait for what they lead to, never for a fixed time.
Future<void> _until(WidgetTester tester, bool Function() condition, String reason) =>
    pumpUntil(tester, condition, step: const Duration(milliseconds: 100), reason: reason);

bool _shows(String text) => find.text(text).evaluate().isNotEmpty;

Future<ProviderContainer> _start(
  WidgetTester tester,
  Harness h,
  _Rig rig, {
  bool receive = false,
}) async {
  await h.pump(
    tester,
    const MoveReceiveScreen(),
    extraOverrides: rig.overrides,
  );
  final c = ProviderScope.containerOf(
    tester.element(find.byType(MoveReceiveScreen)),
  );
  if (!receive) unawaited(c.read(moveProvider.notifier).startWith(_old));
  return c;
}

void main() {
  final calls = <String>[];
  setUp(() {
    moveProgressInterval = Duration.zero;
    _peers = const [_peer];
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('codecore/share'), (
          c,
        ) async {
          calls.add(c.method);
          return null;
        });
  });
  tearDown(() {
    moveProgressInterval = const Duration(milliseconds: 250);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('codecore/share'), null);
  });

  testWidgets(
    'progress: stage, percent, N of M, bytes and the file now follow the transfer; no lite warning on full (R-375, R-374)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(steps: [(40, 0), (50, 1)]);
      final c = await _start(tester, h, rig);
      await _until(tester, () => _shows('Ora: b.mp3'), 'the progress is shown');
      expect(find.text('Versione lite'), findsNothing);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('2 di 3 file'), findsOneWidget);
      expect(find.text('Ora: b.mp3'), findsOneWidget);
      expect(find.text('Dati'), findsOneWidget);
      expect(find.text('Annulla'), findsOneWidget);
      rig.copy.gate.complete();
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
      await h.dispose(tester);
    },
  );

  testWidgets(
    'Annulla: the transfer stops, the journal stays, the token ends, nothing is applied (R-375)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(steps: [(40, 0)]);
      rig.journalFile.parent.createSync(recursive: true);
      rig.journalFile.writeAsStringSync(
        '{"phase":"copying","manifestHash":"x","entries":{}}',
      );
      final c = await _start(tester, h, rig);
      await _until(tester, () => rig.copy.runs == 1 && _shows('Annulla'), 'copying');
      await tester.tap(find.text('Annulla'));
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.idle && rig.client.ends >= 1, 'cancelled');
      rig.copy.gate.complete();
      await tester.pump(); // the released copy returns and the flow sees the cancel
      expect(rig.client.ends, greaterThanOrEqualTo(1));
      expect(c.read(moveProvider).phase, MovePhase.idle);
      expect(rig.apply.applies, 0);
      expect(rig.journalFile.existsSync(), isTrue, reason: 'a resume needs it');
      await h.dispose(tester);
    },
  );

  testWidgets(
    'lite: the warning comes before copying and Continua starts it (R-374)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig(lite: true);
      final c = await _start(tester, h, rig);
      await _until(tester, () => _shows('Versione lite'), 'the warning');
      expect(find.text('Versione lite'), findsOneWidget);
      expect(
        find.text('I brani in streaming non suoneranno su questa versione.'),
        findsOneWidget,
      );
      expect(rig.copy.runs, 0);
      await tester.tap(find.text('Continua'));
      await _until(tester, () => rig.copy.runs == 1 && !_shows('Versione lite'), 'copying');
      expect(rig.copy.runs, 1);
      expect(find.text('Versione lite'), findsNothing);
      rig.copy.gate.complete();
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
      await h.dispose(tester);
    },
  );

  testWidgets('lite: Indietro ends the move before any copy', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig(lite: true);
    final c = await _start(tester, h, rig);
    await _until(tester, () => _shows('Indietro'), 'the warning');
    await tester.tap(find.text('Indietro'));
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.idle && rig.client.ends >= 1, 'ended');
    expect(rig.copy.runs, 0);
    expect(rig.client.ends, greaterThanOrEqualTo(1));
    expect(c.read(moveProvider).phase, MovePhase.idle);
    await h.dispose(tester);
  });

  testWidgets(
    'resume: an interrupted move of a paired device offers Riprendi and continues with the journal',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig();
      rig.journalFile.parent.createSync(recursive: true);
      rig.journalFile.writeAsStringSync(
        '{"phase":"copying","manifestHash":"x","peerId":"old","peerName":"Redmi",'
        '"entries":{"[\\"/old/Music\\",\\"a.mp3\\"]":{"outcome":"done","size":40,"sha256":"ab","dest":"/m/a.mp3"}}}',
      );
      final c = await _start(tester, h, rig, receive: true);
      await _until(tester, () => _shows('Riprendere il trasloco?'), 'the offer');
      expect(find.text('Riprendere il trasloco?'), findsOneWidget);
      await tester.tap(find.text('Riprendi'));
      await _until(tester, () => rig.copy.runs == 1, 'copying again');
      expect(rig.client.starts, 1, reason: 'a new token from the same device');
      expect(rig.copy.seen!.entries.keys, ['["/old/Music","a.mp3"]']);
      rig.copy.gate.complete();
      // the move still runs after the journal is dropped: wait for its last step (keep-alive stop in finally)
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
      expect(
        rig.journalFile.existsSync(),
        isFalse,
        reason: 'a finished move leaves no journal',
      );
      await h.dispose(tester);
    },
  );

  testWidgets('resume: Ricomincia da capo drops the journal', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    rig.journalFile.parent.createSync(recursive: true);
    rig.journalFile.writeAsStringSync(
      '{"phase":"copying","manifestHash":"x","peerId":"old","entries":{"k":{"outcome":"done","size":1}}}',
    );
    final c = await _start(tester, h, rig, receive: true);
    await _until(tester, () => _shows('Ricomincia da capo'), 'the offer');
    await tester.tap(find.text('Ricomincia da capo'));
    await pumpUntil(tester, () => !rig.journalFile.existsSync() && c.read(moveProvider).phase == MovePhase.pairing, reason: 'the journal is dropped and the flow restarts');
    expect(rig.journalFile.existsSync(), isFalse);
    expect(c.read(moveProvider).phase, MovePhase.pairing);
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    await h.dispose(tester);
  });

  testWidgets('keep-alive: started with the move, stopped when it finishes', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    final c = await _start(tester, h, rig);
    await _until(tester, () => rig.copy.runs == 1, 'copying');
    expect(calls, ['startMove']);
    rig.copy.gate.complete();
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
    expect(calls, ['startMove', 'stopMove']);
    await h.dispose(tester);
  });

  testWidgets('the old device ended the move mid-copy: its own message, not «non abbinati»', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig()..copy.fails = MoveFailure.stopped;
    rig.copy.gate.complete();
    final c = await _start(tester, h, rig);
    await _until(tester, () => c.read(moveProvider).problem == MoveProblem.stopped && calls.contains('stopMove'), 'stopped');
    expect(c.read(moveProvider).problem, MoveProblem.stopped);
    expect(find.text('Questi due dispositivi non sono associati.'), findsNothing);
    expect(find.textContaining('ha fermato il trasloco'), findsOneWidget);
    expect(rig.apply.applies, 0);
    await h.dispose(tester);
  });

  testWidgets('the summary counts the tracks that arrived, not the old library', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig()..copy.skipN = 1;
    rig.copy.gate.complete();
    final c = await _start(tester, h, rig);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
    expect(c.read(moveProvider).phase, MovePhase.done);
    expect(c.read(moveProvider).tracks, 2);
    await h.dispose(tester);
  });

  testWidgets('keep-alive is released while waiting at Sostituisci/Unisci and taken again after', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    rig.apply.empty = false;
    rig.copy.gate.complete();
    final c = await _start(tester, h, rig);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.choosing && calls.contains('stopMove'), 'the choice');
    expect(c.read(moveProvider).phase, MovePhase.choosing);
    expect(calls, ['startMove', 'stopMove']);
    c.read(moveProvider.notifier).choose(MoveMode.merge);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.where((e) => e == 'stopMove').length == 2, 'the move ends');
    expect(calls.where((e) => e == 'startMove').length, 2);
    expect(calls.last, 'stopMove');
    await h.dispose(tester);
  });

  testWidgets('after «Unisci» the settings in memory are read again', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    rig.apply.empty = false;
    rig.apply.merge = () async => (await SharedPreferences.getInstance()).setString('accent', 'rosa');
    rig.copy.gate.complete();
    final c = await _start(tester, h, rig);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.choosing && calls.contains('stopMove'), 'the choice');
    expect(c.read(settingsProvider).accent, 'viola');
    c.read(moveProvider.notifier).choose(MoveMode.merge);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
    expect(c.read(settingsProvider).accent, 'rosa');
    await h.dispose(tester);
  });

  testWidgets('Riprendi before the old is ready: waits with a hint instead of failing at once', (tester) async {
    final h = await Harness.create(tester);
    _peers = const [];
    final rig = _Rig();
    final c = await _start(tester, h, rig, receive: true);
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.pairing, 'the screen is ready');
    unawaited(c.read(moveProvider.notifier).startWith(_old, resuming: true));
    await tester.pump(const Duration(seconds: 12));
    await _until(tester, () => c.read(moveProvider).waiting && find.textContaining('apri «Manda da qui»').evaluate().isNotEmpty, 'the hint');
    expect(c.read(moveProvider).phase, MovePhase.confirming);
    expect(c.read(moveProvider).waiting, isTrue);
    expect(find.textContaining('apri «Manda da qui»'), findsOneWidget);
    await c.read(moveProvider.notifier).cancel();
    await tester.pump(const Duration(seconds: 1)); // the pending peer lookup sees the cancel
    await h.dispose(tester);
  });

  testWidgets('keep-alive: Annulla stops it', (tester) async {
    final h = await Harness.create(tester);
    final rig = _Rig(steps: [(40, 0)]);
    await _start(tester, h, rig);
    await _until(tester, () => rig.copy.runs == 1 && _shows('Annulla'), 'copying');
    await tester.tap(find.text('Annulla'));
    await _until(tester, () => calls.contains('stopMove'), 'cancelled');
    expect(calls, ['startMove', 'stopMove']);
    rig.copy.gate.complete();
    await tester.pump();
    await h.dispose(tester);
  });

  testWidgets(
    'keep-alive: an old device that never shows up does not leave it on',
    (tester) async {
      final h = await Harness.create(tester);
      _peers = const [];
      final rig = _Rig();
      final c = await _start(tester, h, rig);
      await tester.pump(const Duration(seconds: 6));
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.error && calls.contains('stopMove'), 'unreachable');
      expect(c.read(moveProvider).problem, MoveProblem.unreachable);
      expect(calls, ['startMove', 'stopMove']);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'a failure after the copy keeps the copied files (the journal counts them)',
    (tester) async {
      final h = await Harness.create(tester);
      final rig = _Rig();
      rig.apply.fails = true;
      final files = [
        for (final n in ['a', 'b', 'c']) File('${rig.dir.path}/m/$n.mp3'),
      ];
      rig.copy.dests = [for (final f in files) f.path];
      for (final f in files) {
        f.createSync(recursive: true);
      }
      rig.copy.gate.complete();
      final c = await _start(tester, h, rig);
      await _until(tester, () => c.read(moveProvider).phase == MovePhase.error && calls.contains('stopMove'), 'failed');
      expect(c.read(moveProvider).problem, MoveProblem.failed);
      expect(files.every((f) => f.existsSync()), isTrue);
      await h.dispose(tester);
    },
  );

  testWidgets('Riprendi or Continua pressed twice does not throw', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    rig.journalFile.parent.createSync(recursive: true);
    rig.journalFile.writeAsStringSync(
      '{"phase":"copying","peerId":"old","entries":{"k":{"outcome":"done","size":1}}}',
    );
    final c = await _start(tester, h, rig, receive: true);
    await _until(tester, () => _shows('Riprendere il trasloco?'), 'the offer');
    final n = c.read(moveProvider.notifier);
    n
      ..resume(true)
      ..resume(true)
      ..acknowledge()
      ..acknowledge();
    await _until(tester, () => rig.copy.runs == 1, 'copying');
    rig.copy.gate.complete();
    await _until(tester, () => c.read(moveProvider).phase == MovePhase.done && calls.contains('stopMove'), 'the move ends');
    await h.dispose(tester);
  });

  testWidgets('Ricomincia da capo deletes the copies the journal records', (
    tester,
  ) async {
    final h = await Harness.create(tester);
    final rig = _Rig();
    final f = File('${rig.dir.path}/m/a.mp3')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    rig.journalFile.parent.createSync(recursive: true);
    rig.journalFile.writeAsStringSync(
      jsonEncode({
        'phase': 'copying',
        'peerId': 'old',
        'entries': {
          'k': {'outcome': 'done', 'size': 1, 'sha256': 'x', 'dest': f.path},
        },
      }),
    );
    final c = await _start(tester, h, rig, receive: true);
    await _until(tester, () => _shows('Ricomincia da capo'), 'the offer');
    await tester.tap(find.text('Ricomincia da capo'));
    await pumpUntil(tester, () => !f.existsSync() && !rig.journalFile.existsSync(), reason: 'copies and journal are deleted');
    expect(f.existsSync(), isFalse);
    expect(rig.journalFile.existsSync(), isFalse);
    await tester.runAsync(() => c.read(moveProvider.notifier).cancel());
    await h.dispose(tester);
  });

  testWidgets(
    'announcements every 25%: 25, 50, 75 and 100, each once (R-380)',
    (tester) async {
      final h = await Harness.create(tester);
      Widget at(int done) => Scaffold(
        body: MoveProgressView(
          doneBytes: done,
          totalBytes: 100,
          fileNo: 1,
          totalFiles: 4,
        ),
      );
      await h.pump(tester, at(0));
      tester.takeAnnouncements();
      for (final d in [10, 24, 25, 30, 49, 50, 80, 100, 100]) {
        await h.pump(tester, at(d));
      }
      expect(
        [for (final a in tester.takeAnnouncements()) a.message],
        ['Trasloco: 25%', 'Trasloco: 50%', 'Trasloco: 75%', 'Trasloco: 100%'],
      );
      await h.dispose(tester);
    },
  );
}
