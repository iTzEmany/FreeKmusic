import 'dart:io';

import 'package:codecore/core/files/file_hash.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('hash_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('an empty file hashes like empty bytes', () async {
    final f = File('${dir.path}/e')..writeAsBytesSync([]);
    expect(await sha256OfFile(f.path), sha256.convert(const <int>[]).toString());
  });

  test('a large file (several stream chunks) equals the hash of its bytes, in and out of an isolate', () async {
    final bytes = List<int>.generate(5 * 1024 * 1024 + 7, (i) => (i * 31) & 0xff);
    final f = File('${dir.path}/big')..writeAsBytesSync(bytes);
    final want = sha256.convert(bytes).toString();
    expect(await sha256OfFile(f.path), want);
    expect(await sha256OfFileInIsolate(f.path), want);
  });

  test('a missing file throws', () async {
    await expectLater(sha256OfFile('${dir.path}/nope'), throwsA(isA<FileSystemException>()));
  });
}
