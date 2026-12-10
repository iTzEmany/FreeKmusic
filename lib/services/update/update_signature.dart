import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

import '../../core/app_info.dart' show kUpdatePublicKey;
import '../../core/app_log.dart';

const _sigLength = 64;

/// True only when [signature] (64 raw bytes, pure Ed25519 as made by `openssl pkeyutl -sign
/// -rawin`) is valid for the whole content of [file] under [publicKey] (default: [kUpdatePublicKey]).
/// A wrong length, a wrong key or any changed byte gives false; never throws on bad input.
/// The comparison is libsodium's `crypto_sign_verify_detached` (constant time), in an isolate.
// shortcut: the whole file is read into memory (Ed25519 has no streaming form); the caller caps the size.
Future<bool> verifyUpdateSignature(File file, List<int> signature, {List<int>? publicKey}) {
  final key = Uint8List.fromList(publicKey ?? base64Decode(kUpdatePublicKey));
  final sig = Uint8List.fromList(signature);
  if (sig.length != _sigLength || key.length != 32) return Future.value(false);
  final path = file.path;
  return Isolate.run(() async {
    final sodium = await SodiumSumoInit.init();
    return sodium.crypto.sign.verifyDetached(message: await File(path).readAsBytes(), signature: sig, publicKey: key);
  }).onError<Object>((e, st) {
    AppLog.w('update signature check could not run', e, st);
    return false;
  });
}
