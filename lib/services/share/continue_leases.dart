import 'dart:math';

import 'continue_limits.dart';

/// The files of a queue the departure lets one arrival fetch over the LAN (D-779): a lease per arrival peer,
/// with a random secret, valid for the paths of one snapshot until it expires or is revoked.
class ContinueLeases {
  ContinueLeases({DateTime Function()? now, this.ttl = kContinueLeaseTtl}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration ttl;
  final _rng = Random.secure();
  final _byId = <String, _Lease>{};

  /// Called with the lease id at each file served (172.2 starts the Android notice at the first one).
  void Function(String leaseId)? onServed;

  /// A lease for the arrival [peerId]. [paths]: file of each snapshot track by index, null where it cannot be
  /// served (online, missing). The peer's live lease for the same [paths] is reused (a second tap must not
  /// 403 the first attempt, and the ttl restarts); one for other paths is replaced.
  ({String id, String secret}) grant({required List<String?> paths, String? peerId}) {
    // A null peer is one peer too: its lease is reused or replaced like any other (F-1310).
    for (final e in _byId.entries.toList()) {
      final l = e.value;
      if (l.peerId != peerId) continue;
      if (_now().isBefore(l.expires) && _sameList(l.paths, paths)) {
        l.expires = _now().add(ttl);
        l.grantedAt = _now(); // a second tap restarts the first-fetch window: revokeStale must not drop it 1 s later
        return (id: e.key, secret: l.secret);
      }
      _byId.remove(e.key);
    }
    final id = _token(kLeaseHexLength ~/ 2), secret = _token(kSecretHexLength ~/ 2);
    _byId[id] = _Lease(peerId, secret, List.unmodifiable(paths), _now().add(ttl), _now());
    onGranted?.call();
    return (id: id, secret: secret);
  }

  /// The file of track [n] if [id] is live and [secret] is its secret. [LeaseDenied] says why not.
  LeaseLookup lookup(String id, String? secret, int n) {
    final l = _live(id);
    if (l == null || !_same(l.secret, secret)) return LeaseLookup.denied;
    l.expires = _now().add(ttl); // in use (a seek, the next file, a long pause): it must not die under the arrival
    if (n < 0 || n >= l.paths.length || l.paths[n] == null) return LeaseLookup.notFound;
    return LeaseLookup.file(l.paths[n]!);
  }

  /// Files served so far.
  int servedCount = 0;

  /// Counts a served file of [id].
  void served(String id) {
    servedCount++;
    final l = _live(id); // an expired lease is not revived
    if (l != null) {
      l.served = true;
      l.expires = _now().add(ttl); // being fetched from: a lost release must not leave it alive for long (F-1309)
    }
    onServed?.call(id);
  }

  /// Called after a lease was granted (the hub starts looking for expiry).
  void Function()? onGranted;

  /// Called after a lease was revoked (172.2 stops the Android notice when none is left).
  void Function()? onRevoked;

  /// The arrival peer [id] was granted to, null when unknown or expired.
  String? peerOf(String id) => _live(id)?.peerId;

  void revoke(String id) {
    if (_byId.remove(id) != null) onRevoked?.call();
  }

  void revokePeer(String peerId) {
    final n = _byId.length;
    _byId.removeWhere((_, l) => l.peerId == peerId);
    if (_byId.length != n) onRevoked?.call();
  }

  /// Revokes the leases nobody fetched from within [kContinueFirstFetch] (a handoff that never happened).
  void revokeStale() {
    final now = _now();
    final n = _byId.length;
    _byId.removeWhere((_, l) => !l.served && now.difference(l.grantedAt) >= kContinueFirstFetch);
    if (_byId.length != n) onRevoked?.call();
  }

  void revokeAll() {
    if (_byId.isEmpty) return;
    _byId.clear();
    onRevoked?.call();
  }

  /// Live leases; 0 means nothing is being served.
  int get active {
    _byId.removeWhere((_, l) => !_now().isBefore(l.expires));
    return _byId.length;
  }

  bool get isEmpty => active == 0;

  /// A live lease nobody fetched from yet, granted less than [kContinueFirstFetch] ago: the arrival is about to
  /// call, so the hub stays up (bounded: it cannot pin the hub for the whole ttl).
  bool get hasPending {
    final now = _now();
    return _byId.values.any((l) => !l.served && now.isBefore(l.expires) && now.difference(l.grantedAt) < kContinueFirstFetch);
  }

  _Lease? _live(String id) {
    final l = _byId[id];
    if (l == null) return null;
    if (!_now().isBefore(l.expires)) {
      _byId.remove(id);
      return null;
    }
    return l;
  }

  static bool _sameList(List<String?> a, List<String?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  String _token(int bytes) => [for (var i = 0; i < bytes; i++) _rng.nextInt(256).toRadixString(16).padLeft(2, '0')].join();

  /// Constant time on the length of the secret; an empty one never matches.
  static bool _same(String expected, String? given) {
    if (given == null || given.length != expected.length || expected.isEmpty) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ given.codeUnitAt(i);
    }
    return diff == 0;
  }
}

class _Lease {
  _Lease(this.peerId, this.secret, this.paths, this.expires, this.grantedAt);

  final String? peerId;
  final String secret;
  final List<String?> paths;
  DateTime expires, grantedAt;
  bool served = false;
}

/// Answer of [ContinueLeases.lookup]: a file, or why there is none.
class LeaseLookup {
  const LeaseLookup._(this.path, this.status);

  const LeaseLookup.file(String path) : this._(path, 200);

  /// Wrong, expired or unknown lease: 403.
  static const denied = LeaseLookup._(null, 403);

  /// Out of range or not servable: 404.
  static const notFound = LeaseLookup._(null, 404);

  final String? path;
  final int status;
}
