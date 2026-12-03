import 'dart:io';

import '../../core/app_log.dart';
import 'lan_client.dart';
import 'move_manifest.dart';
import 'move_routes.dart' show kMoveConfirmTimeout;

enum MoveFailure {
  unreachable,

  /// The old device has no move: «Aggiorna l'app per il trasloco» (not an error).
  needsUpdate,

  /// The old device's data is newer than this app's: «Aggiorna l'app su questo dispositivo» before any copy (R132).
  updateThisDevice,

  /// Not paired, or not one of my devices.
  refused,

  /// The person at the old device said no.
  declined,
  busy,
  failed,

  /// The old device ended the move on purpose (Annulla there) while files were being copied.
  stopped,
}

class MoveException implements Exception {
  const MoveException(this.failure);

  final MoveFailure failure;

  @override
  String toString() => 'MoveException($failure)';
}

class MoveSession {
  const MoveSession({required this.token, required this.schemaVersion, required this.appVersion, required this.flavor});

  final String token, appVersion, flavor;
  final int schemaVersion;
}

/// The new device's transport to the old one: `/move/*` over HTTPS pinned to [pin] (the old device's saved
/// fingerprint), the audio in clear with the token. [baseUri] is the old device's plain `http://host:port`
/// (from discovery), [tlsPort] its HTTPS port. No copy logic here.
class MoveClient {
  MoveClient(this.baseUri, this.http, {required this.tlsPort, required this.pin});

  final Uri baseUri;
  final LanClient http;
  final int tlsPort;
  final String pin;
  String? _token;

  String get _host => baseUri.host;

  /// Whether the old device announces the move in `/hello`; false = «needs update».
  Future<bool> capable() async {
    try {
      return (await http.hello(_host, baseUri.port)).moveHere;
    } on LanException {
      throw const MoveException(MoveFailure.unreachable);
    }
  }

  Future<SecureReply> _call(Future<SecureReply> Function() f) async {
    try {
      return await f();
    } on LanException {
      throw const MoveException(MoveFailure.unreachable);
    }
  }

  MoveException _status(SecureReply r) => switch (r.status) {
        403 => MoveException(r.json?['error'] == 'declined' ? MoveFailure.declined : MoveFailure.refused),
        404 => const MoveException(MoveFailure.needsUpdate),
        409 => const MoveException(MoveFailure.busy),
        _ => const MoveException(MoveFailure.failed),
      };

  /// Asks the old device to start the move; it shows its question and answers when the person does. With
  /// [ownSchemaVersion] a newer old schema throws [MoveFailure.updateThisDevice] (and the move is ended there).
  Future<MoveSession> start({int? ownSchemaVersion}) async {
    final r = await _call(() =>
        http.securePost(_host, tlsPort, '/move/start', const {}, pin: pin, receiveTimeout: kMoveConfirmTimeout + const Duration(seconds: 30)));
    final j = r.json;
    if (r.status != 200 || j == null) throw _status(r);
    final t = j['token'], s = j['schemaVersion'], a = j['appVersion'], f = j['flavor'];
    if (t is! String || s is! int || a is! String || f is! String) throw const MoveException(MoveFailure.failed);
    _token = t;
    final session = MoveSession(token: t, schemaVersion: s, appVersion: a, flavor: f);
    if (ownSchemaVersion != null && s > ownSchemaVersion) {
      await end();
      throw const MoveException(MoveFailure.updateThisDevice);
    }
    return session;
  }

  Future<MoveManifest> manifest() async {
    final r = await _call(() => http.secureGet(_host, tlsPort, '/move/manifest', pin: pin));
    final m = r.status == 200 ? MoveManifest.fromJson(r.json) : null;
    if (m == null) throw r.status == 200 ? const MoveException(MoveFailure.failed) : _status(r);
    return m;
  }

  /// The old device's backup zip (built there on request) saved to [dest].
  Future<void> downloadBackup(File dest) async {
    try {
      final status = await http.secureDownload(_host, tlsPort, '/move/backup', dest, pin: pin);
      if (status != 200) throw _status(SecureReply(status, null, null));
    } on LanException {
      throw const MoveException(MoveFailure.unreachable);
    }
  }

  /// SHA-256 (hex) of file [n] as the old device reads it now.
  Future<String> sha(int n) async {
    final r = await _call(() => http.secureGet(_host, tlsPort, '/move/sha/$n', pin: pin));
    final s = r.json?['sha256'];
    if (r.status != 200 || s is! String) throw r.status == 200 ? const MoveException(MoveFailure.failed) : _status(r);
    return s;
  }

  /// The bytes of file [n] over plain HTTP with the token; [from] resumes at that byte.
  Stream<List<int>> openFile(int n, {int from = 0}) async* {
    final token = _token;
    if (token == null) throw const MoveException(MoveFailure.refused);
    try {
      final r = await http.getStream(baseUri.replace(path: '/move/$token/file/$n'),
          headers: {if (from > 0) 'range': 'bytes=$from-'});
      // A 200 to a ranged request is the whole file: appending it after the partial bytes would corrupt it.
      if (r.status != (from > 0 ? 206 : 200)) {
        throw MoveException(r.status == 403 ? MoveFailure.refused : MoveFailure.failed);
      }
      yield* r.body;
    } on LanException {
      throw const MoveException(MoveFailure.unreachable);
    } on IOException {
      throw const MoveException(MoveFailure.unreachable); // the connection dropped mid-file
    }
  }

  /// Cancel or end of the move: the token stops working on the old device.
  Future<void> end() async {
    _token = null;
    try {
      await http.securePost(_host, tlsPort, '/move/end', const {}, pin: pin);
    } on LanException catch (e) {
      AppLog.w('move: the end did not reach the old device (the token expires by itself)', e);
    }
  }
}
