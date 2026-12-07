import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';
import 'package:codecore/services/net/ranged_file_response.dart';

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ranged');
    file = File('${dir.path}/f.bin')..writeAsBytesSync(List.generate(100, (i) => i));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Response> get([String? range, void Function()? onServe]) => rangedFileResponse(
      Request('GET', Uri.parse('http://x/f'), headers: {'range': ?range}), file,
      onServe: onServe);
  Future<List<int>> bytes(Response r) async => [for (final c in await r.read().toList()) ...c];

  test('200 without Range, legacy headers', () async {
    final r = await get();
    expect(r.statusCode, 200);
    expect(r.headers, {'content-type': 'application/octet-stream', 'accept-ranges': 'bytes', 'content-length': '100'});
    expect((await bytes(r)).length, 100);
  });

  test('206 with a range', () async {
    final r = await get('bytes=10-19');
    expect(r.statusCode, 206);
    expect(r.headers['content-length'], '10');
    expect(r.headers['content-range'], 'bytes 10-19/100');
    expect(r.headers['accept-ranges'], 'bytes');
    expect(await bytes(r), List.generate(10, (i) => i + 10));
  });

  test('open-ended and suffix ranges', () async {
    final open = await get('bytes=90-');
    expect(open.headers['content-range'], 'bytes 90-99/100');
    expect((await bytes(open)).length, 10);
    expect((await get('bytes=-5')).headers['content-range'], 'bytes 95-99/100');
    expect((await get('bytes=50-999')).headers['content-range'], 'bytes 50-99/100');
  });

  test('416 when unsatisfiable, onServe not called', () async {
    var served = false;
    for (final h in ['bytes=100-', 'bytes=20-10', 'bytes=-0', 'bytes=-', 'items=0-1']) {
      final r = await get(h, () => served = true);
      expect(r.statusCode, 416, reason: h);
      expect(r.headers, {'content-range': 'bytes */100', 'content-length': '0'}); // shelf adds the empty body's length
    }
    expect(served, isFalse);
  });

  test('numbers beyond 2^53 and beyond int are 416, never a crash', () async {
    for (final h in ['bytes=9007199254740993-', 'bytes=0-99999999999999999999', 'bytes=99999999999999999999-']) {
      expect((await get(h)).statusCode, 416, reason: h);
    }
  });

  test('file changed during the read: length stays the one measured first', () async {
    final r = await get('bytes=0-49');
    file.writeAsBytesSync(List.filled(10, 1)); // shrinks after the size was read
    expect(r.headers['content-length'], '50');
    expect((await bytes(r)).length, lessThanOrEqualTo(50));
  });

  test('file changed during the read: a full response body is exactly what is left', () async {
    final r = await get();
    file.writeAsBytesSync(List.filled(10, 1));
    expect(r.headers['content-length'], '100');
    expect((await bytes(r)).length, 10);
  });

  test('one-byte ranges are 206 with one byte; several ranges are 416', () async {
    final first = await get('bytes=0-0');
    expect((first.statusCode, first.headers['content-range'], first.headers['content-length']), (206, 'bytes 0-0/100', '1'));
    expect(await bytes(first), [0]);
    final last = await get('bytes=99-99');
    expect((last.statusCode, last.headers['content-range']), (206, 'bytes 99-99/100'));
    expect(await bytes(last), [99]);
    expect((await get('bytes=0-1,5-6')).statusCode, 416);
  });

  test('wrap receives offset 0 on a full response', () async {
    int? from;
    await rangedFileResponse(Request('GET', Uri.parse('http://x/f')), file, wrap: (f, s) {
      from = f;
      return s;
    });
    expect(from, 0);
  });

  test('wrap receives the offset', () async {
    int? from;
    final r = await rangedFileResponse(
        Request('GET', Uri.parse('http://x/f'), headers: {'range': 'bytes=5-9'}), file,
        wrap: (f, s) {
      from = f;
      return s;
    });
    expect(from, 5);
    expect((await bytes(r)).length, 5);
  });
}
