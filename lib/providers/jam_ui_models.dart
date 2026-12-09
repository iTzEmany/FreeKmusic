import '../services/jam/jam_guest.dart' show JamJoinOutcome;
import '../services/jam/jam_guest_link.dart' show JamLinkState;
import '../services/jam/jam_models.dart' show JamState;

enum JamPhase { idle, requesting, active, ended }

enum JamRole { host, guest }

class JamUiState {
  const JamUiState({
    this.phase = JamPhase.idle,
    this.role,
    this.jam,
    this.peerName = '',
    this.peerId = '',
    this.outcome,
    this.lost = false,
    this.left = false,
    this.syncErrorMs,
    this.link = JamLinkState.ok,
    this.remote = false,
    this.inviting = false,
    this.unreachable = const [],
  });

  /// A request is out (a remote one has no peer yet).
  const JamUiState.requesting({String peerName = '', String peerId = '', bool remote = false})
    : this(phase: JamPhase.requesting, peerName: peerName, peerId: peerId, remote: remote);

  /// The last request got [outcome] and no Jam started.
  const JamUiState.refused(JamJoinOutcome outcome, {String peerName = '', String peerId = ''})
    : this(outcome: outcome, peerName: peerName, peerId: peerId);

  final JamPhase phase;
  final JamRole? role;
  final JamState? jam;
  final String peerName, peerId;

  /// Result of the last request (declined, busy, unreachable...).
  final JamJoinOutcome? outcome;
  final bool lost;

  /// A guest that left by itself (D-266): the Jam goes on for the others.
  final bool left;

  /// Last measured offset from the shared position while synchronised (ms).
  final int? syncErrorMs;

  /// State of the guest's connection to the host (always ok in LAN).
  final JamLinkState link;

  /// This device is a remote guest (joined through the bridge, no LAN files).
  final bool remote;

  /// «Invita chi è vicino» is on: the bridge runs for this host.
  final bool inviting;

  /// Ids of the guests the host cannot reach right now (host only).
  final List<String> unreachable;

  bool get active => phase == JamPhase.active;
  bool get isHost => role == JamRole.host;

  /// A Jam with remote guests, seen from any device: [remote] is the remote guest
  /// itself, the inviting host and the LAN devices only see it in the roster.
  bool get remoteJam => remote || inviting || (jam?.participants.any((p) => p.remote) ?? false);

  JamUiState copyWith({
    JamPhase? phase,
    JamRole? role,
    JamState? jam,
    String? peerName,
    String? peerId,
    JamJoinOutcome? outcome,
    bool? lost,
    bool? left,
    int? syncErrorMs,
    JamLinkState? link,
    bool? remote,
    bool? inviting,
    List<String>? unreachable,
    bool clearOutcome = false,
    bool clearSyncError = false,
  }) => JamUiState(
    phase: phase ?? this.phase,
    role: role ?? this.role,
    jam: jam ?? this.jam,
    peerName: peerName ?? this.peerName,
    peerId: peerId ?? this.peerId,
    outcome: clearOutcome ? null : outcome ?? this.outcome,
    lost: lost ?? this.lost,
    left: left ?? this.left,
    syncErrorMs: clearSyncError ? null : syncErrorMs ?? this.syncErrorMs,
    link: link ?? this.link,
    remote: remote ?? this.remote,
    inviting: inviting ?? this.inviting,
    unreachable: unreachable ?? this.unreachable,
  );
}
