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
    bool str(String k, int max, {int min = 0}) =>
        b[k] is String &&
        (b[k] as String).length >= min &&
        (b[k] as String).length <= max;
    bool integer(String k) => b[k] is int;
    bool key(String k) => unb64u(b[k])?.length == 32;
    switch (type) {
      case JamMsg.accept:
        final s = JamState.tryParse(b['state']);
        final brokers = JamProtocol._parseBrokers(b['brokers']);
        return s != null &&
                str('host', 64, min: 1) &&
                str('name', 60) &&
                key('ak') &&
                integer('t') &&
                brokers != null
            ? JamMessage(type, b, state: s, brokers: brokers)
            : null;
      case JamMsg.state:
        final s = JamState.tryParse(b['state']);
        return s == null ? null : JamMessage(type, b, state: s);
      case JamMsg.result:
        return str('req', 64, min: 1) &&
                (integer('v') || str('err', 60, min: 1))
            ? JamMessage(type, b)
            : null;
      case JamMsg.ping:
        return integer('v') && integer('t') ? JamMessage(type, b) : null;
      case JamMsg.no:
        return b['why'] == 'busy' || b['why'] == 'declined'
            ? JamMessage(type, b)
            : null;
      case JamMsg.bye:
        return b['why'] == 'removed' || b['why'] == 'ended'
            ? JamMessage(type, b)
            : null;
      case JamMsg.time:
        return integer('t0') && integer('t') ? JamMessage(type, b) : null;
      case JamMsg.cmd:
        final c = JamCommand.tryParse(b['cmd']);
        return c != null && str('req', 64, min: 1)
            ? JamMessage(type, b, command: c)
            : null;
      case JamMsg.sync:
        return integer('v') ? JamMessage(type, b) : null;
      case JamMsg.gPing:
      case JamMsg.leave:
        return JamMessage(type, b);
      case JamMsg.friend:
        return key('ak') ? JamMessage(type, b) : null;
      case JamMsg.gTime:
        return integer('t0') ? JamMessage(type, b) : null;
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
