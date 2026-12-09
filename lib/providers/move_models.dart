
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

  /// An interrupted move whose old device is known: «Riprendi» or start over.
  const MoveState.resumable(String peerName)
    : this(phase: MovePhase.resumable, peerName: peerName);

  /// Waiting for the old device to type the PIN (none yet: [pin] and [peerName] null).
  const MoveState.pairing({String? pin, String? peerName})
    : this(phase: MovePhase.pairing, pin: pin, peerName: peerName);

  const MoveState.checking(String peerName)
    : this(phase: MovePhase.checking, peerName: peerName);

  /// Resuming before the old device is ready: «open «Manda da qui» there».
  const MoveState.awaitingOldDevice(String peerName)
    : this(phase: MovePhase.confirming, peerName: peerName, waiting: true);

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
    bool clearPin = false,
    bool clearProblem = false,
  }) => MoveState(
    phase: phase ?? this.phase,
    pin: clearPin ? null : pin ?? this.pin,
    peerName: peerName ?? this.peerName,
    doneBytes: doneBytes ?? this.doneBytes,
    verifiedBytes: verifiedBytes ?? this.verifiedBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    current: current ?? this.current,
    problem: clearProblem ? null : problem ?? this.problem,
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
