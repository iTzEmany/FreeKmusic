import 'dart:convert';
import 'dart:typed_data';

/// Minimal DER writer/reader and PEM armor: only what the device identity needs
/// (EC P-256 key, self-signed X.509 certificate, ECDSA signature).
const kTagInteger = 0x02, kTagBitString = 0x03, kTagOctetString = 0x04, kTagNull = 0x05, kTagOid = 0x06;
const kTagPrintable = 0x13, kTagUtcTime = 0x17, kTagGeneralizedTime = 0x18, kTagSequence = 0x30, kTagSet = 0x31;

/// Tag-length-value with the shortest (definite) length form.
Uint8List derTlv(int tag, List<int> content) {
  final n = content.length;
  if (n > 0xffffffff) throw ArgumentError('DER: too long');
  var k = 0; // number of length bytes
  while (n >> (8 * k) > 0) {
    k++;
  }
  final len = n < 128 ? [n] : [0x80 | k, for (var j = k - 1; j >= 0; j--) (n >> (8 * j)) & 0xff];
  return Uint8List.fromList([tag, ...len, ...content]);
}

Uint8List derSeq(Iterable<List<int>> items) => derTlv(kTagSequence, [for (final i in items) ...i]);
Uint8List derSet(Iterable<List<int>> items) => derTlv(kTagSet, [for (final i in items) ...i]);
Uint8List derNull() => derTlv(kTagNull, const []);
Uint8List derOctets(List<int> b) => derTlv(kTagOctetString, b);
Uint8List derPrintable(String s) => derTlv(kTagPrintable, ascii.encode(s));

/// Context-specific tag [n]; [constructed] is the usual case (EXPLICIT).
Uint8List derContext(int n, List<int> content, {bool constructed = true}) =>
    derTlv((constructed ? 0xA0 : 0x80) | n, content);

/// BIT STRING of whole bytes (no unused bits).
Uint8List derBitString(List<int> b) => derTlv(kTagBitString, [0, ...b]);

/// Non-negative INTEGER, minimal two's complement.
Uint8List derInt(BigInt v) {
  if (v.isNegative) throw ArgumentError('DER: negative INTEGER');
  var bytes = <int>[];
  for (var x = v; x > BigInt.zero; x >>= 8) {
    bytes.insert(0, (x & BigInt.from(0xff)).toInt());
  }
  if (bytes.isEmpty || bytes.first & 0x80 != 0) bytes = [0, ...bytes];
  return derTlv(kTagInteger, bytes);
}

Uint8List derOid(String dotted) {
  final a = dotted.split('.').map(int.parse).toList();
  final out = <int>[a[0] * 40 + a[1]];
  for (final n in a.skip(2)) {
    final chunk = [n & 0x7f];
    for (var x = n >> 7; x > 0; x >>= 7) {
      chunk.insert(0, (x & 0x7f) | 0x80);
    }
    out.addAll(chunk);
  }
  return derTlv(kTagOid, out);
}

/// UTCTime for 1950..2049, GeneralizedTime otherwise (RFC 5280).
Uint8List derTime(DateTime t) {
  final u = t.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  final tail = '${two(u.month)}${two(u.day)}${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  return u.year >= 1950 && u.year < 2050
      ? derTlv(kTagUtcTime, ascii.encode('${two(u.year % 100)}$tail'))
      : derTlv(kTagGeneralizedTime, ascii.encode('${u.year}$tail'));
}

/// One parsed TLV: [tag], its [content] and the whole encoding in [bytes].
class DerNode {
  DerNode(this.tag, this.content, this.bytes);
  final int tag;
  final Uint8List content, bytes;

  /// The nodes inside a constructed value.
  List<DerNode> get children => _parseAll(content);

  /// INTEGER value (non-negative).
  BigInt get intValue => content.fold(BigInt.zero, (a, b) => (a << 8) | BigInt.from(b));
}

DerNode parseDer(List<int> data) {
  final all = _parseAll(Uint8List.fromList(data));
  if (all.length != 1) throw const FormatException('DER: expected exactly one value');
  return all.single;
}

List<DerNode> _parseAll(Uint8List d) {
  final out = <DerNode>[];
  var i = 0;
  while (i < d.length) {
    if (i + 2 > d.length) throw const FormatException('DER: truncated');
    final tag = d[i], first = d[i + 1];
    if (tag & 0x1f == 0x1f) throw const FormatException('DER: high tag number');
    var p = i + 2, len = first;
    if (first & 0x80 != 0) {
      final k = first & 0x7f;
      if (k == 0 || k > 4 || p + k > d.length || d[p] == 0) throw const FormatException('DER: bad length');
      len = 0;
      for (var j = 0; j < k; j++) {
        len = (len << 8) | d[p++];
      }
    }
    if (first & 0x80 != 0 && len < 128) throw const FormatException('DER: non-minimal length');
    if (p + len > d.length) throw const FormatException('DER: truncated');
    out.add(DerNode(tag, Uint8List.sublistView(d, p, p + len), Uint8List.sublistView(d, i, p + len)));
    i = p + len;
  }
  return out;
}

String pemEncode(String label, List<int> der) {
  final b64 = base64.encode(der);
  final lines = [for (var i = 0; i < b64.length; i += 64) b64.substring(i, i + 64 > b64.length ? b64.length : i + 64)];
  return '-----BEGIN $label-----\n${lines.join('\n')}\n-----END $label-----';
}

/// The DER bytes of the first PEM block, and its label.
(String label, Uint8List der) pemDecode(String pem) {
  final m = RegExp(r'-----BEGIN ([A-Z ]+)-----([^-]*)-----END \1-----').firstMatch(pem);
  if (m == null) throw const FormatException('PEM: no block');
  return (m.group(1)!, base64.decode(m.group(2)!.replaceAll(RegExp(r'\s'), '')));
}
