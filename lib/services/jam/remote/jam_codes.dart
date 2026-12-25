part of 'jam_wire.dart';

class JamCodeInfo {
  const JamCodeInfo({
    required this.jamId,
    required this.hpk,
    required this.expMs,
    required this.brokers,
    required this.gone,
  });

  final Uint8List jamId, hpk;
  final int expMs;
  final List<BrokerEntry> brokers;
  final bool gone;
}

class JamCodeKeys {
  const JamCodeKeys(this.topicId, this.kc);

  final Uint8List topicId;
  final JamKey kc;

  void dispose() => kc.dispose();
}

class JamQr {
  const JamQr({
    required this.jamId,
    required this.token,
    required this.hpk,
    required this.friendLabel,
    required this.brokers,
  });

  final Uint8List jamId, token, hpk, friendLabel;
  final List<BrokerEntry> brokers;
}

class JamAdvert {
  const JamAdvert({
    required this.jamId,
    required this.token,
    required this.fingerprint,
    required this.friendLabel,
    required this.broker,
  });

  final Uint8List jamId, token, fingerprint, friendLabel;

  /// Index into `kDefaultJamBrokers`, `0xFF` = custom broker.
  final int broker;
}

extension JamProtocolCodes on JamProtocol {
  // ---- code (D-257) ------------------------------------------------------

  /// 8 Crockford base32 characters = 40 random bits.
  String generateCode() {
    final r = crypto.randomBytes(8);
    return String.fromCharCodes([
      for (final b in r) JamWire.codeAlphabet.codeUnitAt(b & 31),
    ]);
  }
  /// Argon2id in an isolate; [code] must already be normalized.
  Future<JamCodeKeys> deriveCode(String code) async {
    final x = await crypto.pwhash(
      password: code,
      salt: Uint8List.fromList(ascii.encode(JamWire.codeSalt)),
      outLen: 64,
    );
    final keys = JamCodeKeys(
      x.bytes.sublist(0, 16),
      JamKey.adopt(x.bytes.sublist(32, 64)), // sublist copies: x is wiped next
    );
    x.dispose();
    return keys;
  }
  // ---- QR and announcement ----------------------------------------------

  /// At most [JamWire.maxBrokers] brokers; one whose host does not fit the
  /// 1-byte length is skipped, not cut.
  String encodeQr(JamQr q) {
    final brokers = [
      for (final b in q.brokers)
        if (utf8.encode(b.host).length <= 255) b,
    ].take(JamWire.maxBrokers).toList();
    final out = BytesBuilder()
      ..addByte(JamWire.version)
      ..add(q.jamId)
      ..add(q.token)
      ..add(q.hpk)
      ..add(q.friendLabel)
      ..addByte(brokers.length);
    for (final b in brokers) {
      final host = utf8.encode(b.host);
      out
        ..addByte(b.tls ? 1 : 0)
        ..add((ByteData(2)..setUint16(0, b.port)).buffer.asUint8List())
        ..addByte(host.length)
        ..add(host);
    }
    return 'CCJ1:${b64u(out.toBytes())}';
  }

  /// Null for anything that is not a well-formed QR.
  JamQr? decodeQr(String text) {
    if (!text.startsWith('CCJ1:')) return null;
    final b = unb64u(text.substring(5));
    if (b == null || b.length < 50 || b[0] != JamWire.version) return null;
    final n = b[49];
    if (n < 1 || n > JamWire.maxBrokers) return null;
    final brokers = <BrokerEntry>[];
    var i = 50;
    for (var k = 0; k < n; k++) {
      if (i + 4 > b.length) return null;
      final tls = b[i];
      final port = ByteData.sublistView(b).getUint16(i + 1);
      final len = b[i + 3];
      i += 4;
      if (tls > 1 || i + len > b.length) return null;
      final String host;
      try {
        host = utf8.decode(b.sublist(i, i + len));
      } on FormatException {
        return null;
      }
      i += len;
      final e = BrokerEntry(host: host, port: port, tls: tls == 1);
      if (!e.isValid) return null;
      brokers.add(e);
    }
    if (i != b.length) return null;
    return JamQr(
      jamId: b.sublist(1, 7),
      token: b.sublist(7, 13),
      hpk: b.sublist(13, 45),
      friendLabel: b.sublist(45, 49),
      brokers: brokers,
    );
  }

  /// 26 B Bluetooth service data.
  Uint8List encodeAdvert(JamAdvert a) => _cat([
    [JamWire.version],
    a.jamId,
    a.token,
    a.fingerprint,
    a.friendLabel,
    [a.broker],
  ]);

  /// The announcement of [s] for the window of [hostMs]: this window's token
  /// and `fpH`, the friends' label of [ak] and the broker index (`0xFF` = custom).
  /// Nothing in it outlives the switch-on, bar the label of [ak] (R-133, R-136).
  Uint8List advertAt(
    JamHostSecrets s,
    int hostMs, {
    required Uint8List ak,
    required int broker,
  }) => encodeAdvert(
    JamAdvert(
      jamId: s.jamId,
      token: token(s, hostMs),
      fingerprint: fingerprint(s.hpk),
      friendLabel: friendLabelAt(ak, hostMs, fingerprint(s.hpk)),
      broker: broker,
    ),
  );

  JamAdvert? decodeAdvert(Uint8List b) {
    if (b.length != 26 || b[0] != JamWire.version) return null;
    return JamAdvert(
      jamId: b.sublist(1, 7),
      token: b.sublist(7, 13),
      fingerprint: b.sublist(13, 21),
      friendLabel: b.sublist(21, 25),
      broker: b[25],
    );
  }

  // ---- lobby and code messages -------------------------------------------

  Uint8List lobby(Uint8List hpk) => _cat([
    [JamWire.version, JamWire.tLobby],
    hpk,
  ]);

  /// A guest asks the host to say the lobby again (brokers that keep no retained
  /// message). Never retained; older peers drop it by its length.
  Uint8List lobbyWake() => _cat([
    [JamWire.version, JamWire.tWake],
  ]);

  bool isLobbyWake(Uint8List b) => b.length == 2 && b[0] == JamWire.version && b[1] == JamWire.tWake;

  /// `Hpk`, or null for a cleared lobby (empty payload, not a drop), a bad one,
  /// or one whose fingerprint is not [fpH] (the Hpk the guest was told about).
  Uint8List? parseLobby(Uint8List bytes, {required Uint8List fpH}) {
    if (bytes.isEmpty) return null;
    if (bytes.length != JamWire.lobbyLength) {
      drops.drop('size');
      return null;
    }
    if (bytes[0] != JamWire.version) {
      drops.drop('version');
      return null;
    }
    if (bytes[1] != JamWire.tLobby) {
      drops.drop('type');
      return null;
    }
    final hpk = bytes.sublist(2);
    final fp = fingerprint(hpk);
    var diff = fp.length ^ fpH.length; // constant time over the fingerprint
    for (var i = 0; i < fp.length && i < fpH.length; i++) {
      diff |= fp[i] ^ fpH[i];
    }
    if (diff != 0) {
      drops.drop('hpk');
      return null;
    }
    return hpk;
  }
  Uint8List sealCode(JamKey kc, JamCodeInfo c) {
    final json = jsonEncode({
      'jam': b64u(c.jamId),
      'hpk': b64u(c.hpk),
      'exp': c.expMs,
      'brokers': JamProtocol.brokersJson(c.brokers),
      'gone': c.gone,
    });
    return _cat([
      [JamWire.version, JamWire.tCode],
      crypto.aeadEncrypt(
        key: kc,
        message: crypto.pad(
          Uint8List.fromList(utf8.encode(json)),
          JamWire.padBlock,
        ),
        additionalData: _cat([
          ascii.encode('ccj1'),
          [JamWire.version, JamWire.tCode],
        ]),
      ),
    ]);
  }

  /// Null (and a drop) too when the code expired: `exp <= nowMs`.
  JamCodeInfo? openCode(Uint8List bytes, JamKey kc, {required int nowMs}) {
    if (bytes.length > JamWire.maxCode || bytes.length < 2 + 24 + 16) {
      drops.drop('size');
      return null;
    }
    if (bytes[0] != JamWire.version) {
      drops.drop('version');
      return null;
    }
    if (bytes[1] != JamWire.tCode) {
      drops.drop('type');
      return null;
    }
    final plain = crypto.aeadDecrypt(
      key: kc,
      nonceAndCipher: Uint8List.sublistView(bytes, 2),
      additionalData: _cat([
        ascii.encode('ccj1'),
        [JamWire.version, JamWire.tCode],
      ]),
    );
    if (plain == null) {
      drops.drop('auth');
      return null;
    }
    final j = _unpadJson(plain);
    if (j is Map) {
      final jam = unb64u(j['jam']), hpk = unb64u(j['hpk']);
      final exp = j['exp'], gone = j['gone'];
      final brokers = JamProtocol._parseBrokers(j['brokers']);
      if (jam?.length == 6 &&
          hpk?.length == 32 &&
          exp is int &&
          gone is bool &&
          brokers != null) {
        if (exp <= nowMs) {
          drops.drop('expired');
          return null;
        }
        return JamCodeInfo(
          jamId: jam!,
          hpk: hpk!,
          expMs: exp,
          brokers: brokers,
          gone: gone,
        );
      }
    }
    drops.drop('schema');
    return null;
  }
}
