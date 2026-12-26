part of 'jam_bridge_host.dart';

/// What the host says on the CODE and lobby topics, and when.
extension _JamBridgePublish on JamBridgeHost {
  /// [gap] has passed since [sent]; a clock moved back counts as passed.
  bool _due(DateTime? sent, Duration gap) {
    if (sent == null) return true;
    final d = _now().difference(sent);
    return d.isNegative || d >= gap;
  }

  /// While a code exists, both are said again every [_repeatEvery]; with no code, the lobby alone while
  /// announcing over Bluetooth: a 1.9.x guest only subscribes, and a broker may keep nothing.
  void _repeat() {
    final c = _code;
    final ended = host.state?.ended == true;
    if (c != null && !ended && _due(_codeSentAt, _repeatEvery)) {
      _publishCode(c, gone: false);
      _publishLobby();
    } else if (c == null && _advOn && !ended && _due(_lobbySentAt, _advRepeatEvery)) {
      _publishLobby();
    } else if (_lobbyWanted) {
      _wake();
    }
  }

  /// A guest asked for the lobby: at most one answer per [_lobbyGap], none lost.
  void _wake() {
    _lobbyWanted = !_due(_lobbySentAt, _lobbyGap);
    if (!_lobbyWanted) _publishLobby();
  }

  void _publishLobby() {
    final s = _s;
    if (s == null) return;
    _lobbySentAt = _now();
    _lobbyWanted = false;
    _retain(JamProtocol.lobbyTopic(s.jamId), protocol.lobby(s.hpk));
  }

  void _dropCode({required bool clear}) {
    final c = _code;
    if (c == null) return;
    if (clear) _retain(c.topic, Uint8List(0));
    c.keys.dispose();
    _code = null;
  }

  void _dropPrev() {
    _prev?.keys.dispose();
    _prev = null;
    _prevUntil = null;
  }

  void _clearGone() {
    final t = _goneTopic;
    if (t != null) _retain(t, Uint8List(0));
    _goneTopic = null;
  }

  void _publishCode(_Code c, {required bool gone}) {
    final s = _s;
    if (s == null) return;
    if (!gone) _codeSentAt = _now();
    _retain(
      c.topic,
      protocol.sealCode(
        c.keys.kc,
        JamCodeInfo(
          jamId: s.jamId,
          hpk: s.hpk,
          // The same at every repeat; «gone» is still readable after it.
          expMs: (gone ? _now() : c.madeAt).add(_codeLife).millisecondsSinceEpoch,
          brokers: _brokers(),
          gone: gone,
        ),
      ),
    );
  }

  void _retain(String topic, Uint8List bytes) =>
      bridge.publish(topic, bytes, retain: true);
}
