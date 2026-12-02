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
import '../services/share/move_manifest.dart';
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
enum MovePhase {
  idle,
  pairing,
  checking,
  confirming,
  copying,
  choosing,
  applying,
  done,
  error,
}

/// Why the move stopped: «needsUpdate» and «updateThisDevice» are answers, not errors (R-379, R132).
enum MoveProblem {
  needsUpdate,
  updateThisDevice,
  declined,
  refused,
  busy,
  failed,
  unreachable,
  insufficientSpace,
}

/// A file not copied or renamed: [code] is a skip name or a rename note code of the copy.
typedef MoveIssue = ({String name, String code});

/// The old device may still be storing the new one as trusted right after pairing: «start» is retried this long.
Duration moveStartRetryDelay = const Duration(seconds: 1);
const kMoveStartRetryWindow = Duration(seconds: 10);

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
    this.issues = const [],
  });

  final MovePhase phase;

  /// The PIN the old device types (pairing).
  final String? pin;
  final String? peerName, current;
  final int doneBytes, totalBytes, copied, skipped;

  /// Files not copied or renamed, one line each (name and why), for the done page.
  final List<MoveIssue> issues;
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
    List<MoveIssue>? issues,
  }) => MoveState(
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
    issues: issues ?? this.issues,
  );
}

/// The three services of the move, as providers so tests can fake them.
final moveClientFactoryProvider =
    Provider<MoveClient Function(Peer, TrustedDevice)>(
      (ref) =>
          (peer, device) => MoveClient(
            Uri(scheme: 'http', host: peer.host, port: peer.port),
            ref.read(lanClientProvider),
            tlsPort: peer.tlsPort!,
            pin: device.fingerprint,
          ),
    );

final moveCopyFactoryProvider = Provider<Future<MoveCopy> Function(MoveClient)>(
  (ref) => (client) async {
    final through = isAndroid && await publishesToMediaStore();
    return MoveCopy(
      sha: client.sha,
      openFile: client.openFile,
      musicRoot: (await resolveDefaultFolders()).library,
      podcastsDir: await ref.read(podcastsDirProvider.future),
      publishAs: through ? ref.read(mediaPublisherProvider).publishAs : null,
      workDir: through ? (await downloadWorkDir()).path : null,
    );
  },
);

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

final moveRestartProvider = Provider<Future<bool> Function()>(
  (ref) => ref.read(backupOpsProvider).restartAfterRestore,
);

class MoveController extends Notifier<MoveState> {
  MoveClient? _client;
  MoveCancel _cancel = MoveCancel();
  Completer<MoveMode>? _choice;
  Completer<TrustedDevice?>? _pairedC;

  /// The one request whose PIN is on screen: later ones are refused, not shown.
  PairRequest? _shown;
  bool _live = false;

  /// Files this move wrote and the library does not know yet: deleted if the move stops before the apply.
  List<String> _created = [];

  @override
  MoveState build() {
    ref.onDispose(() => _live = false);
    return const MoveState();
  }

  bool get _stop => !_live || _cancel.cancelled;

  void _put(MoveState s) {
    if (_live && ref.mounted) state = s;
  }

  /// «Ricevi qui»: shows the PIN, waits for the old device to type it, then runs the move.
  Future<void> receive() async {
    if (_live) return;
    _begin();
    final paired = _pairedC = Completer<TrustedDevice?>();
    state = const MoveState(phase: MovePhase.pairing);
    final hub = ref.read(shareHubProvider.notifier);
    await hub.enter();
    final sub = hub.pairRequests.listen(_onRequest);
    try {
      final device = await paired.future;
      if (device != null && _live) await startWith(device);
    } finally {
      await sub.cancel();
      await hub.leave();
    }
  }

  void _onRequest(PairRequest r) {
    if (!_live || state.phase != MovePhase.pairing) return;
    if (_shown != null) {
      ref
          .read(shareHubProvider.notifier)
          .rejectPairing(r); // the PIN on screen stays the one to type
      return;
    }
    _shown = r;
    _put(MoveState(phase: MovePhase.pairing, pin: r.pin, peerName: r.name));
    unawaited(_pair(r));
  }

  /// Follows the shown request only: our own accept after the PIN, then done once it is paired.
  Future<void> _pair(PairRequest r) async {
    final hub = ref.read(shareHubProvider.notifier);
    while (_live && state.phase == MovePhase.pairing && identical(_shown, r)) {
      if (r.state == PairState.pinOk) hub.acceptPairing(r);
      if (r.state == PairState.accepted) {
        final d = ref.read(trustedDevicesProvider).byFingerprint(r.fingerprint);
        if (d != null) return _pairedC?.complete(d);
      }
      if (r.state == PairState.rejected ||
          r.state == PairState.expired ||
          r.state == PairState.blocked) {
        _shown = null; // a later request may take its place; the move goes on waiting
        _put(const MoveState(phase: MovePhase.pairing));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (!_live && _pairedC?.isCompleted == false) _pairedC!.complete(null);
  }

  void _begin() {
    _live = true;
    _cancel = MoveCancel();
  }

  void _fail(MoveProblem p) {
    _put(state.copyWith(phase: MovePhase.error, problem: p));
    _live = false;
  }

  Future<void> _endQuietly(MoveClient c) async {
    try {
      await c.end();
    } on Object catch (e, st) {
      AppLog.w('move: end failed', e, st);
    }
  }

  /// The old device may not be listed yet right after pairing: look for a few seconds.
  Future<Peer?> _findPeer(String id) async {
    for (var i = 0; i < 10; i++) {
      final peer = ref
          .read(shareHubProvider)
          .peers
          .where((x) => x.id == id && x.tlsPort != null)
          .firstOrNull;
      if (peer != null) return peer;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (_stop) return null;
    }
    return null;
  }

  /// Right after pairing the old device may answer «not trusted» (403) or not be reachable yet: try again for a while.
  Future<void> _startRetrying(MoveClient client) async {
    final until = DateTime.now().add(kMoveStartRetryWindow);
    while (true) {
      try {
        await client.start(ownSchemaVersion: ref.read(schemaVersionProvider));
        return;
      } on MoveException catch (e) {
        final transient =
            e.failure == MoveFailure.refused ||
            e.failure == MoveFailure.unreachable;
        if (!transient || _stop || DateTime.now().isAfter(until)) rethrow;
      }
      await Future<void>.delayed(moveStartRetryDelay);
      if (_stop) return;
    }
  }

  Future<void> _deleteCreated() async {
    final all = _created;
    _created = [];
    for (final f in all) {
      try {
        final file = File(f);
        if (await file.exists()) await file.delete();
      } on Object catch (e, st) {
        AppLog.w('move: copied file not removed: $f', e, st);
      }
    }
  }

  /// The move with an already paired old device [device]: checks, asks, copies, applies; it is marked `mine` only once the old one confirmed.
  Future<void> startWith(TrustedDevice device) async {
    if (!_live) _begin();
    final peer = await _findPeer(device.id);
    if (_stop) return;
    if (peer == null) return _fail(MoveProblem.unreachable);
    final client = _client = ref.read(moveClientFactoryProvider)(peer, device);
    Directory? tmp;
    try {
      _put(MoveState(phase: MovePhase.checking, peerName: device.name));
      final capable = await client.capable();
      if (_stop) return;
      if (!capable) return _fail(MoveProblem.needsUpdate);
      _put(state.copyWith(phase: MovePhase.confirming));
      await _startRetrying(client);
      if (_stop) {
        // Cancelled while the old device was answering: its token exists now, end it.
        if (!identical(_client, client)) await _endQuietly(client);
        return;
      }
      await ref.read(trustedDevicesProvider.notifier).setMine(device.id, true);
      final manifest = await client.manifest();
      if (_stop) return;
      final copy = await ref.read(moveCopyFactoryProvider)(client);
      if (_stop) return;
      _put(
        state.copyWith(
          phase: MovePhase.copying,
          totalBytes: manifest.totalBytes,
        ),
      );
      final tick = Stopwatch()..start();
      final res = await copy.run(
        manifest,
        cancel: _cancel,
        onProgress: (done, total, cur) {
          if (tick.elapsedMilliseconds < 250 && done < total) return;
          tick.reset();
          _put(
            state.copyWith(
              doneBytes: done,
              totalBytes: total,
              current: p.basename(cur.relPath),
            ),
          );
        },
      );
      _created = [for (final r in res.copied) ?r.dest];
      if (_stop) return;
      if (res.insufficientSpace) {
        _put(
          state.copyWith(
            phase: MovePhase.error,
            problem: MoveProblem.insufficientSpace,
            needed: res.needed,
            free: res.free,
          ),
        );
        _live = false;
        return;
      }
      // Nothing arrived (revoked token, unreadable files): replacing the library would leave it without files.
      if (manifest.files.isNotEmpty && res.copied.isEmpty) {
        return _fail(MoveProblem.failed);
      }
      final apply = await ref.read(moveApplyProvider.future);
      if (_stop) return;
      tmp = await Directory.systemTemp.createTemp('freekmusic-move');
      final zip = File(p.join(tmp.path, 'backup.zip'));
      await client.downloadBackup(zip);
      if (_stop) return;
      var mode = MoveMode.replace;
      final empty = await apply.isEmptyLibrary();
      if (_stop) return;
      if (!empty) {
        _put(state.copyWith(phase: MovePhase.choosing));
        mode = await (_choice = Completer()).future;
        if (_stop) return;
      }
      _put(state.copyWith(phase: MovePhase.applying));
      _created = []; // from here the library may refer to them
      await apply.apply(
        backupZip: zip,
        folderMap: MoveCopy.plan(
          manifest,
          musicRoot: copy.musicRoot,
          podcastsDir: copy.podcastsDir,
        ),
        fileMap: _fileMap(manifest, res),
        podcastsDir: copy.podcastsDir,
        mode: mode,
      );
      if (_stop) return;
      _put(
        state.copyWith(
          phase: MovePhase.done,
          copied: res.copied.length,
          skipped: res.skipped.length,
          issues: _issues(manifest, res),
        ),
      );
      _live = false;
      _client = null;
      await _endQuietly(client);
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
      await _deleteCreated();
      // Any way out but success and cancel: the old device's token stops here, not at the next close.
      if (identical(_client, client)) {
        _client = null;
        await _endQuietly(client);
      }
      if (tmp != null) {
        unawaited(
          tmp
              .delete(recursive: true)
              .then<void>(
                (_) {},
                onError: (Object e) =>
                    AppLog.w('move: temp folder not deleted', e),
              ),
        );
      }
    }
  }

  /// Old absolute path to the path the copy really wrote, for the files that arrived.
  static Map<String, String> _fileMap(MoveManifest m, MoveCopyResult res) {
    final byN = {for (final f in m.files) f.n: f};
    final map = <String, String>{};
    for (final r in res.copied) {
      final f = byN[r.n];
      if (f == null ||
          r.dest == null ||
          f.folder < 0 ||
          f.folder >= m.folders.length) {
        continue;
      }
      map[oldPathOf(m.folders[f.folder], f.relPath)] = r.dest!;
    }
    return map;
  }

  /// Skipped or renamed files, with the copy's reason; the first 50.
  static List<MoveIssue> _issues(MoveManifest m, MoveCopyResult res) {
    final byN = {for (final f in m.files) f.n: f};
    return [
      for (final r in res.files)
        if (r.skip != null || r.note != null)
          (
            name: p.basename(byN[r.n]?.relPath ?? '#${r.n}'),
            code: (r.note ?? '').contains(kNoteRenamedExists)
                ? kNoteRenamedExists
                : (r.note ?? '').contains(kNoteRenamedRefused)
                ? kNoteRenamedRefused
                : r.skip?.name ?? 'writeFailed',
          ),
    ].take(50).toList();
  }

  /// The answer to «Sostituisci» / «Unisci».
  void choose(MoveMode mode) => _choice?.complete(mode);

  /// Cancel at any step: the old device's token stops working and nothing more is applied.
  Future<void> cancel() async {
    _live = false;
    _cancel.cancelled = true;
    _shown = null;
    if (_pairedC?.isCompleted == false) _pairedC!.complete(null);
    if (_choice?.isCompleted == false) {
      _choice!.completeError(const MoveException(MoveFailure.failed));
    }
    final c = _client;
    _client = null;
    if (ref.mounted) state = const MoveState();
    if (c != null) await _endQuietly(c);
  }
}

final moveProvider = NotifierProvider<MoveController, MoveState>(
  MoveController.new,
);
