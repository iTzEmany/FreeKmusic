/// A request to join a Jam, as [JamHost] keeps it.
library;

const jamRequestTtl = Duration(minutes: 5);

/// A remote request nobody answers ends after this (R-150).
const jamRemoteRequestTtl = Duration(seconds: 60);

/// Requests waiting at once before a stranger is told to wait (muted ones do not count).
const jamMaxPendingRequests = 8;

/// After this, the asker is no longer told about a request that got no answer.
const jamOutcomeFresh = Duration(minutes: 6);

enum JamRequestStatus { pending, accepted, declined, expired, cancelled }

class JamRequest {
  JamRequest({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.fromHost,
    required this.fromPort,
    required this.token,
    required this.receivedAt,
    this.silent = false,
    this.remote = false,
    this.friend = false,
    this.ttl = jamRequestTtl,
  });

  final String id, fromId, fromName, fromHost, token;
  final int fromPort;
  final DateTime receivedAt;

  /// Came through the remote bridge (no address, no token of its own).
  final bool remote;

  /// The requester proved to be a saved friend.
  final bool friend;

  /// Unanswered, the request expires after this.
  final Duration ttl;

  /// Sender is blocked or suspended: kept only so it expires unanswered.
  final bool silent;
  JamRequestStatus status = JamRequestStatus.pending;

  /// Credentials handed to the requester once accepted.
  String? sessionId, sessionToken, fileToken;

  /// Where the requester must connect (set when a guest accepted for the host).
  String? base;
}

enum JamAdmitStatus { accepted, full, tooMany, bad }

/// Outcome of [JamHost.admitRequest]; [request] is set when accepted.
typedef JamAdmission = ({JamAdmitStatus status, JamRequest? request});
