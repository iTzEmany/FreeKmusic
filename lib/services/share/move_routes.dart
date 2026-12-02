import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../core/app_log.dart';
import 'lan_server.dart' show RangeResult, parseRange;
import 'move_manifest.dart';
import 'offer_node.dart' show callerFingerprint;

/// Key of `/hello` that says a device speaks the move; absent on older versions.
const kMoveCapability = 'move';

/// How long the secret of a move lives at most.
const kMoveTokenTtl = Duration(hours: 12);

/// How long the person at the old device has to answer «Mandare tutto a …?».
const kMoveConfirmTimeout = Duration(minutes: 3);

final _canonicalN = RegExp(r'^(0|[1-9]\d{0,6})$');

/// What the old device has served so far, for its progress screen (R-375): [files] is the index of the file
/// being sent plus one, [bytes] the high-water mark of each file served; [backup] once the data zip is asked for.
class MoveServed {
  const MoveServed({this.files = 0, this.totalFiles = 0, this.bytes = 0, this.totalBytes = 0, this.backup = false});

  final int files, totalFiles, bytes, totalBytes;
  final bool backup;
}

/// The one secret of the move under way: random, gone on [revoke] (cancel, end of the move) or after [ttl].
class MoveTokens {
  MoveTokens({this.ttl = kMoveTokenTtl, DateTime Function()? now}) : _now = now ?? _monotonic();

  // A wall-clock jump back must not revive an expired token: time runs on a Stopwatch.
  static DateTime Function() _monotonic() {
    final base = DateTime.now(), sw = Stopwatch()..start();
    return () => base.add(sw.elapsed);
  }

  final Duration ttl;
  final DateTime Function() _now;
  String? _token;
  DateTime? _expires;

  /// A new token; the previous one stops working.
  String grant() {
    final r = Random.secure();
    _token = List.generate(24, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    _expires = _now().add(ttl);
    return _token!;
  }

  bool valid(String? candidate) {
    final t = _token;
    if (t == null || candidate == null || candidate.length != t.length || !_now().isBefore(_expires!)) return false;
    var diff = 0;
    for (var i = 0; i < t.length; i++) {
      diff |= t.codeUnitAt(i) ^ candidate.codeUnitAt(i);
    }
    return diff == 0;
  }

  bool get active => _token != null && _now().isBefore(_expires!);

  void revoke() {
    _token = null;
    _expires = null;
  }
}

/// The old device's side of the move: `/move/*` over HTTPS ([secureRouter], caller signed and one of my
/// devices) and the audio files in clear with the token ([fileRouter], like `/jam/<sid>/file/<n>`).
/// It only reads: the library DB and the files are never written (R-377).
class MoveServer {
  MoveServer({
    required this.isTrusted,
    required this.isMine,
    required this.markMine,
    required this.nameOf,
    required this.confirm,
    required this.snapshot,
    required this.backup,
    required this.tempDir,
    required this.appVersion,
    required this.flavor,
    required this.schemaVersion,
    MoveTokens? tokens,
  }) : tokens = tokens ?? MoveTokens();

  final bool Function(String fp) isTrusted, isMine;
  final void Function(String fp) markMine;
  final String Function(String fp) nameOf;

  /// Asks the person here «Mandare tutto a NAME?»; the answer.
  final Future<bool> Function(String deviceName) confirm;
  final Future<MoveSnapshot> Function() snapshot;

  /// Writes the same zip as «Esporta backup» to the given path.
  final Future<void> Function(String outPath) backup;
  final Future<Directory> Function() tempDir;
  final String appVersion, flavor;
  final int schemaVersion;
  final MoveTokens tokens;

  /// Called when a started move ends (new side done, cancelled, failed, or the node going down).
  void Function()? onEnded;

  /// Called (at most every 250 ms) with the bytes served so far; no new route, the old device sees what it sends.
  void Function(MoveServed)? onServed;
  final _served = <int, int>{};
  int _servedBytes = 0, _servedFiles = 0;
  final _tick = Stopwatch()..start();

  void _serve(int n, int upTo, {bool force = false}) {
    final s = _snap;
    if (s == null) return;
    final prev = _served[n] ?? 0;
    if (upTo > prev) {
      _servedBytes += upTo - prev;
      _served[n] = upTo;
    }
    if (n + 1 > _servedFiles) _servedFiles = n + 1;
    if (!force && _tick.elapsedMilliseconds < 250) return;
    _tick.reset();
    onServed?.call(MoveServed(
      files: _servedFiles,
      totalFiles: s.manifest.files.length,
      bytes: _servedBytes,
      totalBytes: s.manifest.totalBytes,
    ));
  }

  Stream<List<int>> _counted(int n, int from, Stream<List<int>> body) async* {
    var at = from;
    await for (final c in body) {
      at += c.length;
      _serve(n, at);
      yield c;
    }
    _serve(n, at, force: true);
  }

  MoveSnapshot? _snap;
  int _gen = 0; // bumped by end(): a /start that began before it is void
  String? _owner; // fingerprint of the device that started the move under way
  final _backupDirs = <Directory>{};
  bool _asking = false;
  final _shaCache = <int, ({int size, int mtime, String sha})>{};

  Response _json(int code, Object body) =>
      Response(code, body: jsonEncode(body), headers: {'content-type': 'application/json'});

  /// 403 unless the caller is a trusted device that is mine and, while a move is under way, the one that started it.
  Response? _deny(Request r) {
    final fp = callerFingerprint(r);
    if (fp == null || !isTrusted(fp) || !isMine(fp) || (_owner != null && fp != _owner)) {
      return _json(403, {'error': 'not mine'});
    }
    return null;
  }

  Handler get secureRouter {
    final router = Router();
    router.post('/start', (Request r) async {
      final fp = callerFingerprint(r);
      if (fp == null || !isTrusted(fp)) return _json(403, {'error': 'not trusted'});
      // The device that owns the move may start again (a resume after its own crash); another one gets 409.
      final resume = tokens.active && fp == _owner;
      final gen = _gen;
      if (_asking || (tokens.active && !resume)) return _json(409, {'error': 'busy'});
      _asking = true;
      final bool ok;
      try {
        ok = resume || await confirm(nameOf(fp)).timeout(kMoveConfirmTimeout, onTimeout: () => false);
      } catch (e, st) {
        AppLog.w('move: the question failed', e, st);
        return _json(500, {'error': 'failed'});
      } finally {
        _asking = false;
      }
      if (!ok || gen != _gen) return _json(403, {'error': 'declined'});
      // The listing is fixed here: its numbers are the ones /sha and /file use for the whole move.
      final MoveSnapshot snap;
      try {
        snap = await snapshot();
      } catch (e, st) {
        AppLog.w('move: listing failed', e, st);
        return _json(500, {'error': 'failed'});
      }
      // end() while the listing was being made: the move was cancelled, it must not come back.
      if (gen != _gen) return _json(403, {'error': 'declined'});
      _snap = snap;
      markMine(fp);
      _owner = fp;
      _shaCache.clear();
      if (!resume) {
        _served.clear();
        _servedBytes = _servedFiles = 0;
      }
      return _json(200, {
        'token': tokens.grant(),
        'schemaVersion': schemaVersion,
        'appVersion': appVersion,
        'flavor': flavor,
      });
    });
    router.post('/end', (Request r) {
      final denied = _deny(r);
      if (denied != null) return denied;
      end();
      return _json(200, {'ok': true});
    });
    router.get('/manifest', (Request r) async {
      final denied = _deny(r);
      if (denied != null) return denied;
      if (!tokens.active) return _json(403, {'error': 'no move'});
      final s = _snap;
      return s == null ? _json(403, {'error': 'no move'}) : _json(200, s.manifest.toJson());
    });
    router.get('/backup', (Request r) async {
      final denied = _deny(r);
      if (denied != null) return denied;
      if (!tokens.active) return _json(403, {'error': 'no move'});
      Directory? dir;
      try {
        await _dropBackups();
        dir = await tempDir();
        _backupDirs.add(dir);
        final zip = File(p.join(dir.path, 'move-backup.zip'));
        await backup(zip.path);
        final size = await zip.length();
        final d = dir;
        final sn = _snap;
        if (sn != null) {
          onServed?.call(MoveServed(
            files: sn.manifest.files.length,
            totalFiles: sn.manifest.files.length,
            bytes: sn.manifest.totalBytes,
            totalBytes: sn.manifest.totalBytes,
            backup: true,
          ));
        }
        Stream<List<int>> body() async* {
          try {
            yield* zip.openRead();
          } finally {
            await _drop(d);
          }
        }

        return Response.ok(body(), headers: {'content-type': 'application/zip', 'content-length': '$size'});
      } catch (e, st) {
        AppLog.w('move: backup failed', e, st);
        if (dir != null) await _drop(dir);
        return _json(500, {'error': 'failed'});
      }
    });
    router.get('/sha/<n>', (Request r, String n) async {
      final denied = _deny(r);
      if (denied != null) return denied;
      if (!tokens.active) return _json(403, {'error': 'no move'});
      final file = _fileOf(n);
      if (file == null) return _json(404, {'error': 'not found'});
      try {
        return _json(200, {'sha256': await _sha(int.parse(n), file)});
      } on FileSystemException catch (e) {
        AppLog.w('move: cannot read $n', e);
        return _json(404, {'error': 'unreadable'});
      }
    });
    return router.call;
  }

  /// `GET /TOKEN/file/N` on the plain HTTP node, with `Range`. Wrong or expired token 403; unknown `n` or gone
  /// file 404.
  Handler get fileRouter {
    final router = Router();
    router.get('/<token>/file/<n>', (Request r, String token, String n) async {
      if (!tokens.valid(token)) return Response.forbidden('forbidden');
      final file = _fileOf(n);
      if (file == null || !await file.exists()) return Response.notFound('not found');
      final size = await file.length();
      final range = parseRange(r.headers['range'], size);
      if (identical(range, RangeResult.invalid)) return Response(416, headers: {'content-range': 'bytes */$size'});
      final base = {'content-type': 'application/octet-stream', 'accept-ranges': 'bytes'};
      final idx = int.parse(n);
      if (range.isFull) return Response.ok(_counted(idx, 0, file.openRead()), headers: {...base, 'content-length': '$size'});
      return Response(206, body: _counted(idx, range.start, file.openRead(range.start, range.end + 1)), headers: {
        ...base,
        'content-length': '${range.end - range.start + 1}',
        'content-range': 'bytes ${range.start}-${range.end}/$size',
      });
    });
    return router.call;
  }

  /// The move is over or was cancelled: the token stops working and the listing is forgotten.
  void end() {
    _gen++;
    final was = _owner != null || tokens.active;
    tokens.revoke();
    _snap = null;
    _owner = null;
    _shaCache.clear();
    unawaited(_dropBackups());
    if (was) onEnded?.call();
  }

  Future<void> _dropBackups() async {
    final all = _backupDirs.toList();
    _backupDirs.clear();
    for (final d in all) {
      await _drop(d);
    }
  }

  File? _fileOf(String n) {
    final s = _snap;
    if (s == null || !_canonicalN.hasMatch(n)) return null;
    final i = int.parse(n);
    return i < s.paths.length ? File(s.paths[i]) : null;
  }

  Future<String> _sha(int n, File f) async {
    final stat = await f.stat();
    final c = _shaCache[n];
    if (c != null && c.size == stat.size && c.mtime == stat.modified.millisecondsSinceEpoch) return c.sha;
    final sha = (await crypto.sha256.bind(f.openRead()).first).toString();
    _shaCache[n] = (size: stat.size, mtime: stat.modified.millisecondsSinceEpoch, sha: sha);
    return sha;
  }

  Future<void> _drop(Directory d) async {
    _backupDirs.remove(d);
    // Windows refuses to delete a file a closing stream still holds: retry once.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        if (d.existsSync()) await d.delete(recursive: true);
        return;
      } on FileSystemException catch (e) {
        AppLog.w('move: temp folder not removed (attempt ${attempt + 1})', e);
        if (attempt == 0) await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }
}
