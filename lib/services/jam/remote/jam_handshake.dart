part of 'jam_wire.dart';

/// Keys of one host-guest pair. [tp] names the pair's two channels.
class JamPairKeys {
  JamPairKeys(this.kReq, this.kG2h, this.kH2g, this.fkp, this.tp);

  final JamKey kReq, kG2h, kH2g, fkp;
  final Uint8List tp;

  void dispose() {
    for (final k in [kReq, kG2h, kH2g, fkp]) {
      k.dispose();
    }
  }
}

class JamHostRequest {
  const JamHostRequest({
    required this.id,
    required this.name,
    required this.gpk,
    required this.channel,
    required this.viaCode,
    this.friendProof,
  });

  final String id, name;
  final Uint8List gpk;
  final Uint8List? friendProof;
  final JamChannel channel;
  final bool viaCode;
}

class JamGuestRequest {
  const JamGuestRequest(this.bytes, this.channel);

  final Uint8List bytes;
  final JamChannel channel;
}

extension JamProtocolHandshake on JamProtocol {
  // ---- request (guest -> host) -------------------------------------------

  /// [proof] is `T_w` (Bluetooth, QR) or `KC` (code). Null when [hpk] is not a
  /// usable key. `Gsk` is wiped here; the keys of the pair live in the channel.
  JamGuestRequest? buildRequest({
    required Uint8List jamId,
    required Uint8List hpk,
    required Uint8List proof,
    required String id,
    required String name,
    Uint8List? friendProof,
    JamKey? friendKey,
  }) {
    final gk = crypto.kxKeyPair();
    final session = crypto.kxClientSessionKeys(
      clientPublicKey: gk.publicKey,
      clientSecretKey: gk.secretKey,
      serverPublicKey: hpk,
    );
    gk.dispose();
    if (session == null) return null;
    final ikm = _cat([session.tx.bytes, session.rx.bytes]);
    session.dispose();
    final keys = _pairKeys(ikm, proof);
    ikm.fillRange(0, ikm.length, 0);
    // [friendKey] is the saved `FKp` of the host recognised from its label.
    final fp =
        friendProof ??
        (friendKey == null ? null : this.friendProof(friendKey, jamId, gk.publicKey));
    final json = jsonEncode({
      'id': id,
      'name': name,
      if (fp != null) 'fp': b64u(fp),
    });
    final sealed = crypto.aeadEncrypt(
      key: keys.kReq,
      message: crypto.pad(
        Uint8List.fromList(utf8.encode(json)),
        JamWire.padBlock,
      ),
      additionalData: _requestAd(jamId, gk.publicKey),
    );
    final bytes = _cat([
      [JamWire.version, JamWire.tRequest],
      gk.publicKey,
      sealed,
    ]);
    return JamGuestRequest(bytes, JamChannel._(this, keys, host: false));
  }

  /// Tries `T_w`, `T_(w-1)` and (if given) the code's [kc]: three attempts at most.
  JamHostRequest? openRequest(
    Uint8List bytes,
    JamHostSecrets h, {
    required int hostMs,
    JamKey? kc,
  }) {
    if (bytes.length > JamWire.maxRequest || bytes.length < 2 + 32 + 24 + 16) {
      drops.drop('size');
      return null;
    }
    if (bytes[0] != JamWire.version) {
      drops.drop('version');
      return null;
    }
    if (bytes[1] != JamWire.tRequest) {
      drops.drop('type');
      return null;
    }
    final gpk = Uint8List.fromList(bytes.sublist(2, 34));
    final session = crypto.kxServerSessionKeys(
      serverPublicKey: h.hpk,
      serverSecretKey: h.hk.secretKey,
      clientPublicKey: gpk,
    );
    if (session == null) {
      drops.drop('kx');
      return null;
    }
    final ikm = _cat([session.rx.bytes, session.tx.bytes]);
    session.dispose();
    try {
      return _openWithProofs(bytes, h, gpk, ikm, hostMs, kc);
    } finally {
      ikm.fillRange(0, ikm.length, 0);
    }
  }

  JamHostRequest? _openWithProofs(
    Uint8List bytes,
    JamHostSecrets h,
    Uint8List gpk,
    Uint8List ikm,
    int hostMs,
    JamKey? kc,
  ) {
    final proofs = [
      ...acceptedTokens(h, hostMs).map((t) => (t, false)),
      if (kc != null) (kc.bytes, true),
    ];
    final ad = _requestAd(h.jamId, gpk);
    final sealed = Uint8List.sublistView(bytes, 34);
    for (final (p, viaCode) in proofs) {
      final keys = _pairKeys(ikm, p);
      final plain = crypto.aeadDecrypt(
        key: keys.kReq,
        nonceAndCipher: sealed,
        additionalData: ad,
      );
      if (plain == null) {
        keys.dispose();
        continue;
      }
      final g = b64u(gpk);
      if (h.seenGpk.contains(g)) {
        keys.dispose();
        drops.drop('replay');
        return null;
      }
      final j = _unpadJson(plain);
      final id = j is Map ? j['id'] : null, name = j is Map ? j['name'] : null;
      final fpRaw = j is Map ? j['fp'] : null;
      final fp = fpRaw == null ? null : unb64u(fpRaw);
      if (id is String &&
          id.isNotEmpty &&
          id.length <= 64 &&
          name is String &&
          name.length <= 60 &&
          (fpRaw == null || fp?.length == 32)) {
        h.seenGpk.add(g);
        return JamHostRequest(
          id: id,
          name: name,
          gpk: gpk,
          friendProof: fp,
          viaCode: viaCode,
          channel: JamChannel._(this, keys, host: true),
        );
      }
      keys.dispose();
      drops.drop('schema');
      return null;
    }
    drops.drop('auth');
    return null;
  }

  Uint8List _requestAd(Uint8List jamId, Uint8List gpk) => _cat([
    ascii.encode('ccj1'),
    [JamWire.version, JamWire.tRequest],
    jamId,
    gpk,
  ]);

  JamPairKeys _pairKeys(Uint8List ikm, Uint8List proof) {
    final prk = crypto.hkdfExtract(salt: proof, ikm: ikm);
    JamKey ex(String label) =>
        crypto.hkdfExpand(prk: prk, context: 'ccj1 $label', outLen: 32);
    final topic = ex('topic');
    final keys = JamPairKeys(
      ex('req'),
      ex('g2h'),
      ex('h2g'),
      ex('friend'),
      topic.bytes.sublist(0, 16),
    );
    topic.dispose();
    prk.dispose();
    return keys;
  }
}
