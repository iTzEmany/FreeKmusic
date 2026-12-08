import 'dart:convert';
import 'dart:io' show ZLibCodec, ZLibDecoder;
import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/app_log.dart';
import '../jam_models.dart';
import 'broker_entry.dart';
import 'jam_crypto.dart';

part 'jam_channel.dart';
part 'jam_handshake.dart';
part 'jam_codes.dart';
part 'jam_schema.dart';

/// Remote Jam wire protocol, pure (no I/O). Formulas, labels and sizes follow
/// `docs/storico/feature/feature-jam-distanza.md` §Protocollo di sicurezza to the letter: a change
/// is a new decision (K-JD-03).
abstract final class JamWire {
  static const version = 1;
  static const tLobby = 1, tRequest = 2, tCode = 3;
  static const maxEnvelope = 65536, maxRequest = 2048, maxCode = 2048;
  static const lobbyLength = 34;
  static const maxInflated = 512 * 1024;

  /// Brokers in a QR, a CODE or an ACCEPT: encoders cut to it, decoders refuse more.
  static const maxBrokers = 4;

  /// Compressed state above this is shrunk (titles cut, played items dropped).
  static const stateBudget = 60 * 1024;
  static const windowMs = 30000;
  static const padBlock = 256;
  static const codeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const codeSalt = 'codecore-jam-c1!';
}

/// Message types inside a session envelope.
abstract final class JamMsg {
  static const accept = 0x10, state = 0x11, result = 0x12, ping = 0x13;
  static const no = 0x14, bye = 0x15, time = 0x16;
  static const cmd = 0x20, gPing = 0x21, sync = 0x22, leave = 0x23;
  static const friend = 0x24, gTime = 0x25;
  static const h2g = {accept, state, result, ping, no, bye, time};
  static const g2h = {cmd, gPing, sync, leave, friend, gTime};
}

/// Counts dropped messages by reason and writes one line per minute (R-134).
/// The first drop writes at once; later ones accumulate until a drop arrives a
/// minute after the last line (shortcut: no timer, so counts of a quiet end
/// stay unwritten).
class JamDropLog {
  JamDropLog({DateTime Function()? now, void Function(String)? sink})
    : _now = now ?? DateTime.now,
      _sink = sink ?? AppLog.w;

  final DateTime Function() _now;
  final void Function(String) _sink;
  final _counts = <String, int>{};
  DateTime? _last;

  void drop(String reason) {
    _counts[reason] = (_counts[reason] ?? 0) + 1;
    final now = _now();
    final last = _last;
    if (last != null && now.difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _last = now;
    _sink(
      'jam bridge dropped: ${_counts.entries.map((e) => '${e.key}=${e.value}').join(' ')}',
    );
    _counts.clear();
  }
}

String b64u(List<int> b) => base64Url.encode(b).replaceAll('=', '');

Uint8List? unb64u(Object? s) {
  if (s is! String) return null;
  try {
    return base64Url.decode(base64Url.normalize(s));
  } on FormatException {
    return null;
  }
}

/// Everything a host creates when the bridge turns on (one per switch-on).
class JamHostSecrets {
  JamHostSecrets._(this._s, this.hk, this.jamId, this.kt);

  final JamKey _s;
  final JamKeyPair hk;
  final Uint8List jamId;
  final JamKey kt;

  /// `Gpk` already used for a request in this switch-on (R-132).
  final seenGpk = <String>{};

  Uint8List get hpk => hk.publicKey;

  /// After this, [JamProtocol.token] / `openRequest` throw [StateError].
  void dispose() {
    _s.dispose();
    hk.dispose();
    kt.dispose();
  }
}

/// A message that passed every check. [state] / [command] are set for the
/// types that carry them.
class JamMessage {
  const JamMessage(
    this.type,
    this.body, {
    this.state,
    this.command,
    this.brokers = const [],
  });

  final int type;
  final Map<String, Object?> body;
  final JamState? state;
  final JamCommand? command;

  /// Validated brokers of an ACCEPT, empty for the other types.
  final List<BrokerEntry> brokers;
}

Uint8List _u64(int v) => (ByteData(8)..setUint64(0, v)).buffer.asUint8List();

Uint8List _cat(List<List<int>> parts) =>
    Uint8List.fromList([for (final p in parts) ...p]);

class JamProtocol {
  JamProtocol(this.crypto, {JamDropLog? drops}) : drops = drops ?? JamDropLog();

  final JamCrypto crypto;
  final JamDropLog drops;

  // ---- derivations -------------------------------------------------------

  JamHostSecrets newHostSecrets() {
    final s = JamKey.adopt(crypto.randomBytes(32));
    final hk = crypto.kxKeyPair();
    final prk = crypto.hkdfExtract(ikm: s.bytes);
    final jamId = crypto.hkdfExpand(
      prk: prk,
      context: 'ccj1 jam-id',
      outLen: 32,
    );
    final kt = crypto.hkdfExpand(prk: prk, context: 'ccj1 token', outLen: 32);
    prk.dispose();
    final id = Uint8List.fromList(jamId.bytes.sublist(0, 6));
    jamId.dispose();
    return JamHostSecrets._(s, hk, id, kt);
  }

  static int windowOf(int hostMs) => hostMs ~/ JamWire.windowMs;

  Uint8List _tag(JamKey key, String label, List<int> data, int len) =>
      Uint8List.fromList(
        crypto
            .mac(key: key, message: _cat([ascii.encode(label), data]))
            .sublist(0, len),
      );

  /// `T_w` (6 B) of the window holding [hostMs].
  Uint8List token(JamHostSecrets h, int hostMs) =>
      _tag(h.kt, 'ccj1-tok', _u64(windowOf(hostMs)), 6);

  /// `T_w` and `T_(w-1)`: at most 60 s of validity (R-139).
  List<Uint8List> acceptedTokens(JamHostSecrets h, int hostMs) => [
    for (final w in [windowOf(hostMs), windowOf(hostMs) - 1])
      _tag(h.kt, 'ccj1-tok', _u64(w), 6),
  ];

  /// 4 B label of the friends' announcement for window [w], bound to the Jam
  /// by its fingerprint [fpH]: a label copied into another Jam matches nothing.
  Uint8List friendLabel(JamKey ak, int w, Uint8List fpH) =>
      _tag(ak, 'ccj1-ft', _cat([_u64(w), fpH]), 4);

  /// The label to announce at [ms] (host clock) for the announce key [ak] and the Jam [fpH].
  Uint8List friendLabelAt(Uint8List ak, int ms, Uint8List fpH) {
    final k = JamKey(ak);
    try {
      return friendLabel(k, windowOf(ms), fpH);
    } finally {
      k.dispose();
    }
  }

  /// Index of the first key in [aks] whose label for `w-1`, `w` or `w+1` of
  /// [nowMs] (the guest's clock) for the Jam [fpH] equals [label]; null for a stranger.
  int? matchFriendLabel(List<Uint8List> aks, Uint8List label, int nowMs, Uint8List fpH) {
    if (label.length != 4) return null;
    final w = windowOf(nowMs);
    for (var i = 0; i < aks.length; i++) {
      final k = JamKey(aks[i]);
      try {
        for (final d in [0, -1, 1]) {
          final l = friendLabel(k, w + d, fpH);
          if (l[0] == label[0] && l[1] == label[1] && l[2] == label[2] && l[3] == label[3]) {
            return i;
          }
        }
      } finally {
        k.dispose();
      }
    }
    return null;
  }

  Uint8List fingerprint(Uint8List hpk) =>
      Uint8List.fromList(crypto.genericHash(hpk, outLen: 16).sublist(0, 8));

  Uint8List friendProof(JamKey fkp, Uint8List jamId, Uint8List gpk) =>
      _tag(fkp, 'ccj1-fp', _cat([jamId, gpk]), 32);

  bool friendProofValid(
    JamKey savedFkp,
    Uint8List jamId,
    Uint8List gpk,
    Uint8List proof,
  ) => crypto.macVerify(
    key: savedFkp,
    message: _cat([ascii.encode('ccj1-fp'), jamId, gpk]),
    tag: proof,
  );

  // ---- topics ------------------------------------------------------------

  static String lobbyTopic(Uint8List jamId) => 'ccj1/${b64u(jamId)}/l';
  static String requestTopic(Uint8List jamId) => 'ccj1/${b64u(jamId)}/r';
  static String codeTopic(Uint8List topicId) => 'ccj1/c/${b64u(topicId)}';
  static String pairTopic(Uint8List tp, {required bool toGuest}) =>
      'ccj1/${b64u(tp)}/${toGuest ? 'h' : 'g'}';

  static String formatCode(String code) =>
      '${code.substring(0, 4)}-${code.substring(4)}';

  /// Null when the length or a character is wrong ("Codice non valido").
  static String? normalizeCode(String input) {
    // Before toUpperCase: it maps some Unicode letters (ı, ß, ſ) into the alphabet.
    if (RegExp(r'[^A-Za-z0-9\s-]').hasMatch(input)) return null;
    final c = input
        .toUpperCase()
        .replaceAll(RegExp(r'[\s-]'), '')
        .replaceAll('O', '0')
        .replaceAll(RegExp('[IL]'), '1');
    if (c.length != 8) return null;
    for (final u in c.codeUnits) {
      if (!JamWire.codeAlphabet.codeUnits.contains(u)) return null;
    }
    return c;
  }

  /// Wire form of the brokers of a CODE or an ACCEPT, cut to [JamWire.maxBrokers].
  static List<Map<String, Object>> brokersJson(List<BrokerEntry> l) => [
    for (final b in l.take(JamWire.maxBrokers)) b.toJson(),
  ];

  /// Null when [raw] is not a list of at most [JamWire.maxBrokers] valid entries.
  static List<BrokerEntry>? _parseBrokers(Object? raw) {
    if (raw is! List || raw.length > JamWire.maxBrokers) return null;
    final out = <BrokerEntry>[];
    for (final r in raw) {
      if (r is! Map || r['host'] is! String || r['port'] is! int) return null;
      final b = BrokerEntry(
        host: r['host'] as String,
        port: r['port'] as int,
        tls: r['tls'] is bool ? r['tls'] as bool : true,
      );
      if (!b.isValid) return null;
      out.add(b);
    }
    return out;
  }

}

