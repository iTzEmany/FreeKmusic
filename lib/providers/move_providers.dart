import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_log.dart';
import '../core/paths.dart';
import '../core/platform.dart' show isAndroid, resolveDefaultFolders;
import '../services/online/media_publisher.dart';
import '../services/share/move_apply.dart';
import '../services/share/move_client.dart';
import '../services/share/move_copy.dart';
import '../services/share/discovery.dart';
import '../services/share/pairing.dart';
import '../services/share/trusted_devices.dart';
import 'backup_ops.dart';
import 'database_providers.dart';
import 'dislike_store_provider.dart';
import 'library_providers.dart';
import 'podcast_providers.dart';
import 'share_hub.dart';
import 'share_providers.dart';
import 'youtube_providers.dart';

/// Where the move is, on the new device (the old one only answers [ShareHubNotifier.onMoveConfirm]).
enum MovePhase { idle, pairing, checking, confirming, copying, choosing, applying, done, error }

/// Why the move stopped: «needsUpdate» and «updateThisDevice» are answers, not errors (R-379, R132).
enum MoveProblem { needsUpdate, updateThisDevice, declined, refused, busy, failed, unreachable, insufficientSpace }

class MoveState {
  const MoveState({
    this.phase = MovePhase.idle,
    this.pin,
    this.peerName,
    this.doneBytes = 0,
    this.totalBytes = 0,
    this.current,
    this.problem,
    this.needed,
    this.free,
    this.copied = 0,
    this.skipped = 0,
  });

  final MovePhase phase;

  /// The PIN the old device types (pairing).
  final String? pin;
  final String? peerName, current;
  final int doneBytes, totalBytes, copied, skipped;
  final MoveProblem? problem;
  final int? needed, free;

  MoveState copyWith({
    MovePhase? phase,
    String? pin,
    String? peerName,
    int? doneBytes,
    int? totalBytes,
    String? current,
    MoveProblem? problem,
    int? needed,
    int? free,
    int? copied,
    int? skipped,
  }) =>
      MoveState(
        phase: phase ?? this.phase,
        pin: pin ?? this.pin,
        peerName: peerName ?? this.peerName,
        doneBytes: doneBytes ?? this.doneBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        current: current ?? this.current,
        problem: problem ?? this.problem,
        needed: needed ?? this.needed,
        free: free ?? this.free,
        copied: copied ?? this.copied,
        skipped: skipped ?? this.skipped,
      );
}

/// The three services of the move, as providers so tests can fake them.
final moveClientFactoryProvider = Provider<MoveClient Function(Peer, TrustedDevice)>(
  (ref) => (peer, device) => MoveClient(
        Uri(scheme: 'http', host: peer.host, port: peer.port),
        ref.read(lanClientProvider),
        tlsPort: peer.tlsPort!,
        pin: device.fingerprint,
      ),
);

final moveCopyFactoryProvider = Provider<Future<MoveCopy> Function(MoveClient)>((ref) => (client) async {
      final through = isAndroid && await publishesToMediaStore();
      return MoveCopy(
        sha: client.sha,
        openFile: client.openFile,
        musicRoot: (await resolveDefaultFolders()).library,
        podcastsDir: await ref.read(podcastsDirProvider.future),
        publishAs: through ? ref.read(mediaPublisherProvider).publishAs : null,
        workDir: through ? (await downloadWorkDir()).path : null,
      );
    });

final moveApplyProvider = FutureProvider<MoveApply>((ref) async {
  final scanner = ref.read(libraryScannerProvider);
  return MoveApply(
    db: ref.read(databaseProvider),
    staging: await restoreStagingDir(),
    coversDir: Directory(await coversDir()),
    themeDir: await themeDir(),
    prefs: await SharedPreferences.getInstance(),
    dislikes: ref.read(dislikeStoreProvider),
    scanFolder: (f) => scanner.scan(f).drain<void>(),
  );
}, retry: (_, _) => null);

final moveRestartProvider = Provider<Future<bool> Function()>((ref) => ref.read(backupOpsProvider).restartAfterRestore);

class MoveController extends Notifier<MoveState> {
  MoveClient? _client;
  final _cancel = MoveCancel();
  Completer<MoveMode>? _choice;
  bool _live = false;

  @override
  MoveState build() {
    ref.onDispose(() => _live = false);
    return const MoveState();
  }

  /// «Ricevi qui»: shows the PIN, waits for the old device to type it, then runs the move.
  Future<void> receive() async {
    if (_live) return;
    _begin();
    final paired = _pairedC = Completer();
    state = const MoveState(phase: MovePhase.pairing);
    final hub = ref.read(shareHubProvider.notifier);
    await hub.enter();
    final sub = hub.pairRequests.listen((r) {
      if (state.phase == MovePhase.pairing) state = state.copyWith(pin: r.pin, peerName: r.name);
      unawaited(_pair(r));
    });
    try {
      final device = await paired.future;
      if (device != null) await startWith(device);
    } finally {
      await sub.cancel();
      await hub.leave();
    }
  }

  Completer<TrustedDevice?>? _pairedC;

  Future<void> _pair(PairRequest r) async {
    final hub = ref.read(shareHubProvider.notifier);
    while (_live && state.phase == MovePhase.pairing) {
      if (r.state == PairState.pinOk) hub.acceptPairing(r);
      final d = ref.read(trustedDevicesProvider).byFingerprint(r.fingerprint);
      if (d != null) return _pairedC?.complete(d);
      if (r.state == PairState.rejected || r.state == PairState.expired || r.state == PairState.blocked) {
        _fail(MoveProblem.refused);
        return _pairedC?.complete(null);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (_pairedC?.isCompleted == false) _pairedC!.complete(null);
  }

  void _begin() {
    _live = true;
    _cancel.cancelled = false;
  }

  void _fail(MoveProblem p) {
    if (_live) state = state.copyWith(phase: MovePhase.error, problem: p);
    _live = false;
  }

  /// The move with an already paired old device [device]: marks it `mine`, checks, asks, copies, applies.
  Future<void> startWith(TrustedDevice device) async {
    _begin();
    ref.read(trustedDevicesProvider.notifier).setMine(device.id, true);
    final peer = ref.read(shareHubProvider).peers.where((x) => x.id == device.id).firstOrNull;
    if (peer?.tlsPort == null) return _fail(MoveProblem.unreachable);
    final client = _client = ref.read(moveClientFactoryProvider)(peer!, device);
    Directory? tmp;
    try {
      state = MoveState(phase: MovePhase.checking, peerName: device.name);
      if (!await client.capable()) return _fail(MoveProblem.needsUpdate);
      state = state.copyWith(phase: MovePhase.confirming);
      await client.start(ownSchemaVersion: ref.read(schemaVersionProvider));
      final manifest = await client.manifest();
      final copy = await ref.read(moveCopyFactoryProvider)(client);
      state = state.copyWith(phase: MovePhase.copying, totalBytes: manifest.totalBytes);
      final res = await copy.run(
        manifest,
        cancel: _cancel,
        onProgress: (done, total, cur) {
          if (_live) state = state.copyWith(doneBytes: done, totalBytes: total, current: p.basename(cur.relPath));
        },
      );
      if (res.insufficientSpace) {
        state = state.copyWith(phase: MovePhase.error, problem: MoveProblem.insufficientSpace, needed: res.needed, free: res.free);
        _live = false;
        return;
      }
      if (res.cancelled || _cancel.cancelled) return;
      final apply = await ref.read(moveApplyProvider.future);
      tmp = await Directory.systemTemp.createTemp('freekmusic-move');
      final zip = File(p.join(tmp.path, 'backup.zip'));
      await client.downloadBackup(zip);
      var mode = MoveMode.replace;
      if (!await apply.isEmptyLibrary()) {
        state = state.copyWith(phase: MovePhase.choosing);
        mode = await (_choice = Completer()).future;
      }
      state = state.copyWith(phase: MovePhase.applying);
      await apply.apply(
        backupZip: zip,
        folderMap: MoveCopy.plan(manifest, musicRoot: copy.musicRoot, podcastsDir: copy.podcastsDir),
        podcastsDir: copy.podcastsDir,
        mode: mode,
      );
      state = state.copyWith(phase: MovePhase.done, copied: res.copied.length, skipped: res.skipped.length);
      _live = false;
      _client = null;
      await client.end();
      if (mode == MoveMode.replace) await ref.read(moveRestartProvider)();
    } on MoveException catch (e) {
      _fail(switch (e.failure) {
        MoveFailure.needsUpdate => MoveProblem.needsUpdate,
        MoveFailure.updateThisDevice => MoveProblem.updateThisDevice,
        MoveFailure.declined => MoveProblem.declined,
        MoveFailure.refused => MoveProblem.refused,
        MoveFailure.busy => MoveProblem.busy,
        MoveFailure.unreachable => MoveProblem.unreachable,
        MoveFailure.failed => MoveProblem.failed,
      });
    } on Object catch (e, st) {
      AppLog.e('move failed', e, st);
      _fail(MoveProblem.failed);
    } finally {
      if (tmp != null) {
        unawaited(tmp.delete(recursive: true).then<void>((_) {}, onError: (Object e) => AppLog.w('move: temp folder not deleted', e)));
      }
    }
  }

  /// The answer to «Sostituisci» / «Unisci».
  void choose(MoveMode mode) => _choice?.complete(mode);

  /// Cancel at any step: the old device's token stops working.
  Future<void> cancel() async {
    _live = false;
    _cancel.cancelled = true;
    if (_pairedC?.isCompleted == false) _pairedC!.complete(null);
    if (_choice?.isCompleted == false) _choice!.completeError(const MoveException(MoveFailure.failed));
    final c = _client;
    _client = null;
    if (ref.mounted) state = const MoveState();
    await c?.end();
  }
}

final moveProvider = NotifierProvider<MoveController, MoveState>(MoveController.new);
