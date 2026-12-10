import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/services/update/update_signature.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sodium/sodium_sumo.dart';

void main() {
  late Directory tmp;
  late File file;
  late Uint8List pub;
  late Uint8List sig;
  late Uint8List otherPub;

  setUpAll(() async {
    final s = await SodiumSumoInit.init();
    final kp = s.crypto.sign.keyPair();
    pub = kp.publicKey;
    otherPub = s.crypto.sign.keyPair().publicKey;
    sig = s.crypto.sign.detached(message: Uint8List.fromList(List.generate(5000, (i) => i % 251)), secretKey: kp.secretKey);
  });

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('upd_sig');
    file = File('${tmp.path}/a.bin')..writeAsBytesSync(List.generate(5000, (i) => i % 251));
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('valid signature is accepted', () async {
    expect(await verifyUpdateSignature(file, sig, publicKey: pub), isTrue);
  });

  test('one flipped byte in the file is refused', () async {
    final b = file.readAsBytesSync()..[2500] ^= 1;
    file.writeAsBytesSync(b);
    expect(await verifyUpdateSignature(file, sig, publicKey: pub), isFalse);
  });

  test('one flipped byte in the signature is refused', () async {
    expect(await verifyUpdateSignature(file, Uint8List.fromList(sig)..[10] ^= 1, publicKey: pub), isFalse);
  });

  test('another key is refused, and so is the built-in key', () async {
    expect(await verifyUpdateSignature(file, sig, publicKey: otherPub), isFalse);
    expect(await verifyUpdateSignature(file, sig), isFalse);
  });

  test('empty, truncated or oversized signatures are refused', () async {
    for (final s in [Uint8List(0), sig.sublist(0, 63), Uint8List.fromList([...sig, 0])]) {
      expect(await verifyUpdateSignature(file, s, publicKey: pub), isFalse);
    }
  });

  test('a bad public key length is refused', () async {
    expect(await verifyUpdateSignature(file, sig, publicKey: pub.sublist(0, 31)), isFalse);
  });
}
