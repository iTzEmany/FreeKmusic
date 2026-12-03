import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_log.dart';
import '../core/constants.dart' show kEnableYoutube;
import '../core/paths.dart';
import '../l10n/app_localizations.dart' show lookupAppLocalizations;
import '../core/platform.dart' show isAndroid, resolveDefaultFolders;
import '../services/online/media_publisher.dart';
import '../services/share/move_apply.dart';
import '../services/share/move_client.dart';
import '../services/share/move_copy.dart';
import '../services/share/move_journal.dart';
import '../services/share/move_keepalive.dart';
import '../services/share/move_manifest.dart';
import '../services/share/discovery.dart';
import '../services/share/pairing.dart';
import '../services/share/trusted_devices.dart';
import 'backup_ops.dart';
import 'database_providers.dart';
import 'dislike_store_provider.dart';
import 'library_providers.dart';
import 'podcast_providers.dart';
import 'settings_providers.dart';
import 'share_hub.dart';
import 'share_providers.dart';
import 'youtube_providers.dart';

/// Where the move is, on the new device (the old one only answers [ShareHubNotifier.onMoveConfirm]).
enum MovePhase {
  idle,

  /// A journal of an interrupted move with a known old device: «Riprendi» or start over.
  resumable,
  pairing,
  checking,
  confirming,

  /// This device is the lite flavor: streaming tracks will not play here (R-374).
  warning,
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

  /// The old device ended the move (Annulla there) while the files were arriving.
  stopped,
}

/// A file not copied or renamed: [code] is a skip name or a rename note code of the copy.
typedef MoveIssue = ({String name, String code});

/// The old device may still be storing the new one as trusted right after pairing: «start» is retried this long.
Duration moveStartRetryDelay = const Duration(seconds: 1);

/// The progress shown at most this often (tests set it to zero).
Duration moveProgressInterval = const Duration(milliseconds: 250);
const kMoveStartRetryWindow = Duration(seconds: 10);

/// «Riprendi» before the old device is on «Manda da qui»: wait this long for it.
const kMoveResumeWaitWindow = Duration(minutes: 2);

class MoveState {
  const MoveState({
    this.phase = MovePhase.idle,
    this.pin,
    this.peerName,
    this.doneBytes = 0,
    this.verifiedBytes = 0,
    this.totalBytes = 0,
    this.current,
    this.problem,
    this.needed,
    this.free,
    this.copied = 0,
    this.skipped = 0,
    this.fileNo = 0,
    this.totalFiles = 0,
    this.tracks = 0,
    this.playlists = 0,
    this.issues = const [],
    this.waiting = false,
  });

  final MovePhase phase;

  /// Resuming and the old device is not ready yet: «open «Manda da qui» there».
  final bool waiting;

  /// The PIN the old device types (pairing).
  final String? pin;
  final String? peerName, current;
  final int doneBytes, totalBytes, copied, skipped;

  /// Part of [doneBytes] that was only verified (copied before an interruption), not transferred.
  final int verifiedBytes;

  /// The file being copied (1-based) of [totalFiles]; [tracks] and [playlists] of the old library, for the summary.
  final int fileNo, totalFiles, tracks, playlists;

  /// Files not copied or renamed, one line each (name and why), for the done page.
  final List<MoveIssue> issues;
  final MoveProblem? problem;
  final int? needed, free;

  MoveState copyWith({
    MovePhase? phase,
    String? pin,
    String? peerName,
    int? doneBytes,
    int? verifiedBytes,
    int? totalBytes,
    String? current,
    MoveProblem? problem,
    int? needed,
    int? free,
    int? copied,
    int? skipped,
    int? fileNo,
    int? totalFiles,
    int? tracks,
    int? playlists,
    List<MoveIssue>? issues,
    bool? waiting,
  }) => MoveState(
    phase: phase ?? this.phase,
    pin: pin ?? this.pin,
    peerName: peerName ?? this.peerName,
    doneBytes: doneBytes ?? this.doneBytes,
    verifiedBytes: verifiedBytes ?? this.verifiedBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    current: current ?? this.current,
    problem: problem ?? this.problem,
    needed: needed ?? this.needed,
    free: free ?? this.free,
    copied: copied ?? this.copied,
    skipped: skipped ?? this.skipped,
    fileNo: fileNo ?? this.fileNo,
    totalFiles: totalFiles ?? this.totalFiles,
    tracks: tracks ?? this.tracks,
    playlists: playlists ?? this.playlists,
    issues: issues ?? this.issues,
    waiting: waiting ?? this.waiting,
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

/// Where a move puts the music and the podcasts.
final moveRootsProvider =
    Provider<Future<({String music, String podcasts})> Function()>(
      (ref) =>
          () async => (
            music: (await resolveDefaultFolders()).library,
            podcasts: await ref.read(podcastsDirProvider.future),
          ),
    );

final moveCopyFactoryProvider = Provider<Future<MoveCopy> Function(MoveClient)>(
  (ref) => (client) async {
    final through = isAndroid && await publishesToMediaStore();
    final roots = await ref.read(moveRootsProvider)();
    return MoveCopy(
      sha: client.sha,
      openFile: client.openFile,
      musicRoot: roots.music,
      podcastsDir: roots.podcasts,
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

/// Whether this build is the lite flavor (no YouTube): tests override it.
final moveIsLiteProvider = Provider<bool>((_) => !kEnableYoutube);

/// `<appSupportDir>/move/journal.json`, outside the backup.
final moveJournalFileProvider = Provider<Future<File> Function()>(
  (_) =>
      () async => MoveJournal.fileIn(await appSupportDir()),
);

final moveRestartProvider = Provider<Future<bool> Function()>(
  (ref) => ref.read(backupOpsProvider).restartAfterRestore,
);

class MoveController extends Notifier<MoveState> {
  MoveClient? _client;
  MoveCancel _cancel = MoveCancel();
  Completer<MoveMode>? _choice;
  Completer<TrustedDevice?>? _pairedC;
  Completer<bool>? _resumeC, _ackC;

  /// The one request whose PIN is on screen: later ones are refused, not shown.
  PairRequest? _shown;
  bool _live = false;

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
    state = const MoveState(phase: MovePhase.pairing);
    final again = await _offerResume();
    if (_stop) return;
    final paired = _pairedC = Completer<TrustedDevice?>();
    if (state.phase == MovePhase.resumable) {
      state = const MoveState(phase: MovePhase.pairing);
    }
    final hub = ref.read(shareHubProvider.notifier);
    await hub.enter();
    final sub = again == null ? hub.pairRequests.listen(_onRequest) : null;
    try {
      final device = again ?? await paired.future;
      if (device != null && _live) await startWith(device, resuming: again != null);
    } finally {
      await sub?.cancel();
      await hub.leave();
    }
  }

  /// An interrupted move of a device still paired: asks «Riprendi» or start over; the device to resume with, or null.
  Future<TrustedDevice?> _offerResume() async {
    final j = await MoveJournal.load(await ref.read(moveJournalFileProvider)());
    final dev = j.peerId.isEmpty
        ? null
        : ref.read(trustedDevicesProvider).byId(j.peerId);
    if (_stop || dev == null || j.entries.isEmpty) return null;
    _put(MoveState(phase: MovePhase.resumable, peerName: dev.name));
    final yes = await (_resumeC = Completer<bool>()).future;
    if (_stop) return null;
    if (yes) return dev;
    // Starting over: the copies the journal records are ours, they would only become « (2)» duplicates.
    final roots = await ref.read(moveRootsProvider)();
    await deleteJournalCopies(j, [roots.music, roots.podcasts]);
    await _dropJournal();
    return null;
  }

  Future<void> _dropJournal() async {
    try {
      final f = await ref.read(moveJournalFileProvider)();
      if (await f.exists()) await f.delete();
    } on Object catch (e, st) {
      AppLog.w('move: journal not removed', e, st);
    }
  }

  /// The answer to «Riprendi» (true) or «Ricomincia» (false).
  void resume(bool again) {
    if (_resumeC?.isCompleted == false) _resumeC!.complete(again);
  }

  /// «Continua» at the lite warning.
  void acknowledge() {
    if (_ackC?.isCompleted == false) _ackC!.complete(true);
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
    _stopAwake();
  }

  void _stopAwake() {
    if (ref.mounted) unawaited(ref.read(moveKeepAliveProvider).stop());
  }

  Future<void> _endQuietly(MoveClient c) async {
    try {
      await c.end();
    } on Object catch (e, st) {
      AppLog.w('move: end failed', e, st);
    }
  }

  /// The old device may not be listed yet right after pairing: look for a few seconds.
  Future<Peer?> _findPeer(String id, Duration window) async {
    for (var i = 0; i < window.inMilliseconds ~/ 500; i++) {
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
  Future<void> _startRetrying(MoveClient client, Duration window) async {
    final until = DateTime.now().add(window);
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

  /// The move with an already paired old device [device]: checks, asks, copies, applies; it is marked `mine` only once the old one confirmed.
  Future<void> startWith(TrustedDevice device, {bool resuming = false}) async {
    if (!_live) _begin();
    unawaited(_keepAwake());
    final window = resuming ? kMoveResumeWaitWindow : kMoveStartRetryWindow;
    if (resuming) {
      _put(
        MoveState(
          phase: MovePhase.confirming,
          peerName: device.name,
          waiting: true,
        ),
      );
    }
    final peer = await _findPeer(
      device.id,
      resuming ? window : const Duration(seconds: 5),
    );
    if (_stop) return;
    if (peer == null) return _fail(MoveProblem.unreachable);
    final client = _client = ref.read(moveClientFactoryProvider)(peer, device);
    Directory? tmp;
    try {
      _put(MoveState(phase: MovePhase.checking, peerName: device.name));
      final capable = await client.capable();
      if (_stop) return;
      if (!capable) return _fail(MoveProblem.needsUpdate);
      _put(state.copyWith(phase: MovePhase.confirming, waiting: resuming));
      await _startRetrying(client, window);
      _put(state.copyWith(waiting: false));
      if (_stop) {
        // Cancelled while the old device was answering: its token exists now, end it.
        if (!identical(_client, client)) await _endQuietly(client);
        return;
      }
      await ref.read(trustedDevicesProvider.notifier).setMine(device.id, true);
      final manifest = await client.manifest();
      if (_stop) return;
      if (ref.read(moveIsLiteProvider)) {
        _put(state.copyWith(phase: MovePhase.warning));
        await (_ackC = Completer<bool>()).future;
        if (_stop) return;
      }
      final copy = await ref.read(moveCopyFactoryProvider)(client);
      if (_stop) return;
      final journal = await _journalFor(device);
      _put(
        state.copyWith(
          phase: MovePhase.copying,
          totalBytes: manifest.totalBytes,
          totalFiles: manifest.files.length,
        ),
      );
      final tick = Stopwatch()..start();
      final res = await copy.run(
        manifest,
        cancel: _cancel,
        journal: journal,
        onProgress: (done, total, cur) {
          if (tick.elapsed < moveProgressInterval && done < total) return;
          tick.reset();
          _put(
            state.copyWith(
              doneBytes: done,
              totalBytes: total,
              current: p.basename(cur.relPath),
              verifiedBytes: copy.verifiedBytes,
              fileNo: cur.n + 1,
            ),
          );
        },
      );
      // Whatever the copy wrote stays: the journal records it and a resume skips it, whatever stops the move later.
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
        _stopAwake(); // waiting for a person: no wake lock without a timeout
        mode = await (_choice = Completer()).future;
        if (_stop) return;
        unawaited(_keepAwake());
      }
      _put(state.copyWith(phase: MovePhase.applying));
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
          tracks: _arrivedTracks(manifest, res),
          playlists: manifest.playlists,
          issues: _issues(manifest, res),
        ),
      );
      await _dropJournal();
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
        MoveFailure.stopped => MoveProblem.stopped,
      });
    } on Object catch (e, st) {
      AppLog.e('move failed', e, st);
      _fail(MoveProblem.failed);
    } finally {
      _stopAwake();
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

  /// «Trasloco in corso» in the notification, in the language of the app (R-376).
  Future<void> _keepAwake() {
    final l = lookupAppLocalizations(
      Locale(ref.read(settingsProvider).language),
    );
    return ref
        .read(moveKeepAliveProvider)
        .start(
          title: l.moveKeepTitle,
          text: l.moveKeepText,
          disable: l.moveKeepStop,
        );
  }

  /// The journal of this old device: the file's entries on a resume, empty for another device (R-376).
  Future<MoveJournal> _journalFor(TrustedDevice device) async {
    final j = await MoveJournal.load(await ref.read(moveJournalFileProvider)());
    if (j.peerId != device.id) j.entries.clear();
    j.peerId = device.id;
    j.peerName = device.name;
    return j;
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

  /// Music files that really arrived (not the old library's count: a skipped one is not there).
  static int _arrivedTracks(MoveManifest m, MoveCopyResult res) {
    final ok = {for (final r in res.copied) r.n};
    return m.files.where((f) => !f.podcast && ok.contains(f.n)).length;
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
    if (_resumeC?.isCompleted == false) _resumeC!.complete(false);
    if (_ackC?.isCompleted == false) _ackC!.complete(false);
    _stopAwake();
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
