import 'dart:async';

import 'continue_leases.dart';

/// The «Continua qui» leases of this device plus the one-minute look at their expiry and the «sharing with»
/// notice (172.2). Port style: the owner passes functions, never the notifier.
class LeaseSweep {
  LeaseSweep({
    required this.mounted,
    required this.nameOf,
    required this.noticeChanged,
    required this.idle,
  }) {
    leases
      ..onServed = served
      ..onGranted = granted
      ..onRevoked = revoked;
  }

  /// False once the owner is disposed: no callback then does anything.
  final bool Function() mounted;

  /// Name of the device holding the lease of fingerprint [fp] ('' when unknown).
  final String Function(String? fp) nameOf;

  /// [sharingWith] changed: the Android notice must follow.
  final void Function() noticeChanged;

  /// A lease went and none is left: the hub may idle-stop.
  final void Function() idle;

  /// Files this device lets an arrival fetch over the LAN (`/continue/<lease>/file/<n>`).
  final leases = ContinueLeases();

  /// Name of the device fetching files from this one (172.2), null when none does; '' when it is unknown (the
  /// receiving text stays, but the node is kept up).
  String? sharingWith;

  Timer? _timer;
  bool _revokingAll = false;

  /// Lease expiry has no event: look every minute while one is live.
  void granted() {
    if (!mounted()) return;
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) => revoked());
  }

  void served(String id) {
    if (!mounted() || sharingWith != null) return;
    sharingWith = nameOf(leases.peerOf(id));
    noticeChanged();
  }

  /// A lease was revoked or expired: with none left, the sharing notice goes and the hub may idle-stop.
  void revoked() {
    if (_revokingAll || !mounted() || !leases.isEmpty) return;
    _timer?.cancel();
    _timer = null;
    if (sharingWith != null) {
      sharingWith = null;
      noticeChanged();
    }
    idle();
  }

  /// Teardown: timer off, notice gone, every lease revoked without a second teardown.
  void reset() {
    _timer?.cancel();
    _timer = null;
    sharingWith = null;
    _revokingAll = true;
    try {
      leases.revokeAll();
    } finally {
      _revokingAll = false;
    }
  }
}
