part of 'jam_wire.dart';

/// One direction pair of a host-guest session: counters, keys, envelopes.
class JamChannel {
  JamChannel._(this._p, this.keys, {required bool host})
    : _host = host,
      _sendKey = host ? keys.kH2g : keys.kG2h,
      _recvKey = host ? keys.kG2h : keys.kH2g;

  final JamProtocol _p;
  final JamPairKeys keys;
  final bool _host;
  final JamKey _sendKey, _recvKey;
  int _sent = 0, _received = 0;

  String get _sendDir => _host ? 'h2g' : 'g2h';
  String get _recvDir => _host ? 'g2h' : 'h2g';

  /// Topic this side publishes to / listens on.
  String get sendTopic => JamProtocol.pairTopic(keys.tp, toGuest: _host);
  String get recvTopic => JamProtocol.pairTopic(keys.tp, toGuest: !_host);

  /// After this, [seal] and [open] throw [StateError].
  void dispose() => keys.dispose();

  void _live() {
    if (keys.kReq.isDisposed) throw StateError('JamChannel used after dispose');
  }

  /// Null when the envelope would pass [JamWire.maxEnvelope]; the counter is
  /// then not consumed.
  Uint8List? seal(int type, Object? body) {
    _live();
    return _finishSeal(type, _pack(body));
  }

  /// Seals a body already framed by [packState]: only the cheap AEAD runs here.
  /// Null when the envelope would be too big (the counter is then not consumed).
  Uint8List? sealPacked(int type, Uint8List packed) {
    _live();
    return _finishSeal(type, packed);
  }

  Uint8List? _finishSeal(int type, Uint8List plain) {
    final ctr = _sent + 1;
    final sealed = _p.crypto.aeadEncrypt(
      key: _sendKey,
      message: _p.crypto.pad(plain, JamWire.padBlock),
      additionalData: _ad(type, ctr, _sendDir),
    );
    final head = _header(type, ctr);
    final out = Uint8List(head.length + sealed.length)
      ..setAll(0, head)
      ..setAll(head.length, sealed);
    if (out.length > JamWire.maxEnvelope) return null;
    _sent = ctr;
    return out;
  }

  /// Receive order (R-132): size, version and type, AEAD, counter, schema.
  JamMessage? open(Uint8List bytes) {
    _live();
    final drops = _p.drops;
    if (bytes.length > JamWire.maxEnvelope || bytes.length < 10 + 24 + 16) {
      drops.drop('size');
      return null;
    }
    final allowed = _host ? JamMsg.g2h : JamMsg.h2g;
    if (bytes[0] != JamWire.version) {
      drops.drop('version');
      return null;
    }
    final type = bytes[1];
    if (!allowed.contains(type)) {
      drops.drop('type');
      return null;
    }
    final ctr = ByteData.sublistView(bytes).getUint64(2);
    final plain = _p.crypto.aeadDecrypt(
      key: _recvKey,
      nonceAndCipher: Uint8List.sublistView(bytes, 10),
      additionalData: _ad(type, ctr, _recvDir),
    );
    if (plain == null) {
      drops.drop('auth');
      return null;
    }
    if (ctr <= _received) {
      drops.drop('counter');
      return null;
    }
    final msg = _p._parseBody(plain, type);
    if (msg == null) return null;
    _received = ctr;
    return msg;
  }

  Uint8List _ad(int type, int ctr, String dir) => Uint8List.fromList([
    ...ascii.encode('ccj1'),
    JamWire.version,
    type,
    ..._u64(ctr),
    ...ascii.encode(dir),
  ]);

  Uint8List _header(int type, int ctr) =>
      Uint8List.fromList([JamWire.version, type, ..._u64(ctr)]);
}
