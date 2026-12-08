part of 'jam_wire.dart';

extension JamProtocolSchema on JamProtocol {
  // ---- body: unpad, inflate, JSON, schema --------------------------------

  Object? _unpadJson(Uint8List padded) {
    final plain = crypto.unpad(padded, JamWire.padBlock);
    if (plain == null) return null;
    try {
      return jsonDecode(utf8.decode(plain));
    } on FormatException {
      return null;
    }
  }

  JamMessage? _parseBody(Uint8List padded, int type) {
    final plain = crypto.unpad(padded, JamWire.padBlock);
    if (plain == null || plain.isEmpty) {
      drops.drop('padding');
      return null;
    }
    var raw = Uint8List.sublistView(plain, 1);
    if (plain[0] & 1 == 1) {
      final inflated = _inflate(raw);
      if (inflated == null) {
        drops.drop('inflate');
        return null;
      }
      raw = inflated;
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(raw));
    } on FormatException {
      drops.drop('json');
      return null;
    }
    final msg = json is Map<String, Object?> ? _schema(type, json) : null;
    if (msg == null) drops.drop('schema');
    return msg;
  }

  /// Zlib inflate that stops at [JamWire.maxInflated]; null when over or invalid.
  Uint8List? _inflate(Uint8List z) {
    final out = BytesBuilder();
    try {
      final conv = ZLibDecoder().startChunkedConversion(_CapSink(out));
      conv.add(z);
      conv.close();
    } on _TooBig {
      return null;
    } on Exception {
      return null; // bad zlib data: the caller drops and counts it
    }
    return out.toBytes();
  }

  JamMessage? _schema(int type, Map<String, Object?> b) {
    String? str(String k, int max, {int min = 0}) {
      final v = b[k];
      return v is String && v.length >= min && v.length <= max ? v : null;
    }

    int? integer(String k) => b[k] is int ? b[k] as int : null;
    Uint8List? key(String k) {
      final v = unb64u(b[k]);
      return v?.length == 32 ? v : null;
    }

    switch (type) {
      case JamMsg.accept:
        final s = JamState.tryParse(b['state']);
        final brokers = JamProtocol._parseBrokers(b['brokers']);
        final host = str('host', 64, min: 1), name = str('name', 60);
        final ak = key('ak'), t = integer('t');
        return s != null &&
                host != null &&
                name != null &&
                ak != null &&
                t != null &&
                brokers != null
            ? JamAcceptMsg(
                b,
                state: s,
                host: host,
                name: name,
                ak: ak,
                t: t,
                brokers: brokers,
              )
            : null;
      case JamMsg.state:
        final s = JamState.tryParse(b['state']);
        return s == null ? null : JamStateMsg(b, state: s);
      case JamMsg.result:
        final req = str('req', 64, min: 1), v = integer('v');
        return req != null && (v != null || str('err', 60, min: 1) != null)
            ? JamResultMsg(
                b,
                req: req,
                v: v,
                err: b['err'] is String ? b['err'] as String : null,
              )
            : null;
      case JamMsg.ping:
        final v = integer('v'), t = integer('t');
        return v != null && t != null ? JamPingMsg(b, v: v, t: t) : null;
      case JamMsg.no:
        return b['why'] == 'busy' || b['why'] == 'declined'
            ? JamNoMsg(b, busy: b['why'] == 'busy')
            : null;
      case JamMsg.bye:
        return b['why'] == 'removed' || b['why'] == 'ended'
            ? JamByeMsg(b, removed: b['why'] == 'removed')
            : null;
      case JamMsg.time:
        final t0 = integer('t0'), t = integer('t');
        return t0 != null && t != null ? JamTimeMsg(b, t0: t0, t: t) : null;
      case JamMsg.cmd:
        final c = JamCommand.tryParse(b['cmd']);
        final req = str('req', 64, min: 1);
        return c != null && req != null
            ? JamCmdMsg(b, command: c, req: req)
            : null;
      case JamMsg.sync:
        final v = integer('v');
        return v != null ? JamSyncMsg(b, v: v) : null;
      case JamMsg.gPing:
        return JamGPingMsg(b);
      case JamMsg.leave:
        return JamLeaveMsg(b);
      case JamMsg.friend:
        final ak = key('ak');
        return ak != null ? JamFriendMsg(b, ak: ak) : null;
      case JamMsg.gTime:
        final t0 = integer('t0');
        return t0 != null ? JamGTimeMsg(b, t0: t0) : null;
    }
    return null;
  }

  // ---- state size (RNF-14) ------------------------------------------------

  /// The state as JSON that fits an envelope: if it is over the budget once
  /// compressed, titles, artists and albums are cut to 64 characters, and if
  /// that is not enough the already played items go (`current` recomputed).
  /// Null when it still does not fit: the caller must not send that state.
  Map<String, Object?>? fitState(JamState s) => _fit(s)?.json;
}

/// Flag byte (1 = zlib) followed by the JSON of [body], compressed when that
/// pays; top level so that it can run in an isolate.
Uint8List _pack(Object? body) =>
    _frame(Uint8List.fromList(utf8.encode(jsonEncode(body))));

/// The one framing of a body: [raw] as is, or its zlib ([z] when already
/// known) when it is over 256 B and that is smaller.
Uint8List _frame(Uint8List raw, [Uint8List? z]) {
  if (raw.length > 256) {
    z ??= Uint8List.fromList(ZLibCodec().encode(raw));
    if (z.length < raw.length) {
      return Uint8List(z.length + 1)
        ..[0] = 1
        ..setAll(1, z);
    }
  }
  return Uint8List(raw.length + 1)..setAll(1, raw);
}

/// Items from which a STATE is packed in an isolate (K-JD-09).
const _isolateItems = 40;

/// The STATE body framed as [JamChannel.sealPacked] wants it (flag byte, then
/// JSON, zlib when that pays), fitted to the budget; null when it does not
/// fit. JSON and zlib run once. Pure, so it can run in an isolate.
Uint8List? packState(JamState s) {
  final f = _fit(s);
  return f == null ? null : _frame(f.raw, f.z);
}

/// [packState] off the UI thread for a big list (a short one costs less than
/// the isolate does). Errors reach the caller as a failed future.
Future<Uint8List?> packStateOffThread(JamState s) =>
    s.items.length < _isolateItems
    ? Future.sync(() => packState(s))
    : Isolate.run(() => packState(s));

/// [z] is null when the JSON is so small that it surely fits (not computed).
typedef _Fitted = ({Map<String, Object?> json, Uint8List raw, Uint8List? z});

/// [s] as JSON that fits the budget once compressed, with its bytes.
_Fitted? _fit(JamState s) {
  _Fitted? fits(Map<String, Object?> j) {
    final raw = Uint8List.fromList(utf8.encode(jsonEncode({'state': j})));
    // Deflate adds a few bytes at worst: well under the budget needs no zlib.
    if (raw.length <= JamWire.stateBudget - 1024) {
      return (json: j, raw: raw, z: null);
    }
    final z = Uint8List.fromList(ZLibCodec().encode(raw));
    return z.length <= JamWire.stateBudget ? (json: j, raw: raw, z: z) : null;
  }

  final j = s.toJson();
  final a = fits(j);
  if (a != null) return a;
  final items = (j['items'] as List).cast<Map<String, Object?>>();
  for (final it in items) {
    for (final k in const ['title', 'artist', 'album']) {
      final v = it[k];
      if (v is String && v.length > 64) it[k] = v.substring(0, 64);
    }
  }
  final b = fits(j);
  if (b != null) return b;
  final cur = j['current'] as int;
  if (cur > 0) {
    items.removeRange(0, cur);
    j['current'] = 0;
  }
  return fits(j);
}

class _TooBig implements Exception {}

class _CapSink implements Sink<List<int>> {
  _CapSink(this._out);

  final BytesBuilder _out;

  @override
  void add(List<int> chunk) {
    _out.add(chunk);
    if (_out.length > JamWire.maxInflated) throw _TooBig();
  }

  @override
  void close() {}
}
