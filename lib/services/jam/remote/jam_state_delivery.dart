import 'dart:async';
import 'dart:typed_data';

import '../../../core/app_log.dart';
import '../jam_host.dart';
import '../jam_models.dart';
import 'jam_bridge.dart';
import 'jam_protocol.dart';

/// STATE delivery of [JamBridgeHost] (K-JD-09). One pack at a time, of the
/// latest version, shared by every channel; the cheap AEAD is then done per
/// channel on this thread.
class JamStateDelivery {
  JamStateDelivery({
    required this.host,
    required this.bridge,
    required this.pack,
    required this.secrets,
    required this.members,
    required this.unsent,
  });

  final JamHost host;
  final JamBridge bridge;
  final Future<Uint8List?> Function(JamState) pack;
  final JamHostSecrets? Function() secrets;

  /// Owned by the bridge host: member id -> channel, and ACCEPTs not published.
  final Map<String, JamChannel> members;
  final Map<String, Uint8List> unsent;

  int delivered = -1; // latest version sealed and published to the channels
  Object? _packToken; // set while a pack is in flight (identifies it)
  int _packedV = -1;
  Uint8List? _packedBytes; // the pack of [_packedV]
  final want = <String, JamChannel>{}; // member id -> channel owed the latest STATE
  final has = <String, int>{}; // member id -> latest version sent to it
  final waiting = <(int, void Function())>[]; // RESULTs waiting for their STATE

  /// The pack of version [v] when it is the one already packed.
  Uint8List? packedFor(int v) => _packedV == v ? _packedBytes : null;

  void reset() {
    delivered = -1;
    _packToken = null; // a pack still in flight is ignored when it ends
    _packedV = -1;
    _packedBytes = null;
    want.clear();
    has.clear();
    waiting.clear();
  }

  /// Owes the latest STATE to the members [ids] (their channels now: a member
  /// that rejoins meanwhile has another one and is skipped).
  void sendState(Iterable<String> ids) {
    for (final id in ids) {
      final ch = members[id];
      if (ch != null) want[id] = ch;
    }
    pump();
  }

  /// Delivers what is owed, packing the latest version if needed. At most one
  /// pack runs; versions that pile up meanwhile cost one more pack, not one
  /// each.
  void pump() {
    final s = secrets(), st = host.state;
    if (s == null || st == null || _packToken != null) return;
    want.removeWhere((id, _) => (has[id] ?? -1) >= st.version);
    if (want.isEmpty && !waiting.any((w) => w.$1 > delivered)) return;
    final bytes = _packedBytes;
    if (_packedV == st.version && bytes != null) {
      _deliver(st.version, bytes);
    } else {
      unawaited(_runPack(s, st));
    }
  }

  Future<void> _runPack(JamHostSecrets s, JamState st) async {
    final token = _packToken = Object();
    var again = false;
    try {
      Uint8List? bytes;
      var failed = false;
      try {
        bytes = await pack(st);
      } on Object catch (e, t) {
        AppLog.w('jam bridge: state pack failed', e, t);
        failed = true;
      }
      if (secrets() != s || !identical(_packToken, token)) {
        AppLog.d('jam bridge: state ${st.version} packed after stop, dropped');
        return;
      }
      final cur = host.state;
      if (cur == null) return;
      if (cur.version != st.version) {
        AppLog.d('jam bridge: state ${st.version} superseded, packing ${cur.version}');
        again = true;
        return;
      }
      if (failed) bytes = packInline(cur); // RESULTs must not wait for ever
      if (bytes != null) {
        _packedV = cur.version;
        _packedBytes = bytes;
      }
      _deliver(cur.version, bytes);
    } on Object catch (e, t) {
      AppLog.w('jam bridge: state delivery failed', e, t);
    } finally {
      if (identical(_packToken, token)) _packToken = null;
      if (again && secrets() == s) pump();
    }
  }

  Uint8List? packInline(JamState st) {
    try {
      return packState(st);
    } on Object catch (e, t) {
      AppLog.w('jam bridge: inline state pack failed', e, t);
      return null;
    }
  }

  /// Seals and publishes [bytes] (version [v]) to the members owed it, then
  /// lets the RESULTs that waited for it go out. [bytes] null: too big or not
  /// packable, nothing is sent but the RESULTs are not held back.
  void _deliver(int v, Uint8List? bytes) {
    final owed = {...want};
    want.clear();
    if (bytes == null) {
      AppLog.w('jam bridge: state $v too big or not packed, not sent');
    } else {
      for (final e in owed.entries) {
        final ch = members[e.key];
        if (ch != e.value || unsent.containsKey(e.key)) {
          AppLog.d('jam bridge: member ${e.key} changed, state $v skipped');
        } else if (sealState(ch!, bytes)) {
          has[e.key] = v;
        }
      }
    }
    if (v > delivered) delivered = v;
    final due = waiting.where((w) => w.$1 <= delivered).toList();
    waiting.removeWhere((w) => w.$1 <= delivered);
    for (final w in due) {
      w.$2();
    }
  }

  bool sealState(JamChannel ch, Uint8List bytes) {
    try {
      final b = ch.sealPacked(JamMsg.state, bytes);
      if (b == null) {
        AppLog.w('jam bridge: state too big, not sent');
        return false;
      }
      return bridge.publish(ch.sendTopic, b);
    } on StateError catch (e, t) {
      AppLog.w('jam bridge: state not sent, channel released', e, t);
      return false;
    }
  }
}
