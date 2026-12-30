import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/app_log.dart';
import '../../core/fire_and_log.dart';
import '../../core/files/file_hash.dart';
import '../net/http_factory.dart';
import '../online/net/update_checker.dart' show UpdateAsset;
import 'update_signature.dart';

enum UpdateFailure { interrupted, corrupt, cancelled, installFailed, badSignature }

/// Biggest update file accepted (the largest asset today is well under 300 MB).
const kMaxUpdateBytes = 600 * 1024 * 1024;

const _maxSigBytes = 1024;

class UpdateException implements Exception {
  const UpdateException(this.kind);

  final UpdateFailure kind;

  @override
  String toString() => 'UpdateException($kind)';
}

/// [file] is set on the last event only: downloaded and verified.
class UpdateProgress {
  const UpdateProgress(this.received, this.total, {this.file});

  final int received;
  final int total;
  final File? file;
}

/// In the Flatpak sandbox (and on Linux) the temporary folder is a private /tmp the host cannot see; the cache
/// folder maps to `~/.var/app/ID/cache/ID` there, so the pasted `flatpak install` finds the file.
Future<Directory> updatesDir({Map<String, String>? env, Future<Directory> Function()? tmp, Future<Directory> Function()? cache, bool? linux}) async {
  final flatpak = ((env ?? Platform.environment)['FLATPAK_ID'] ?? '').isNotEmpty;
  // /tmp is shared on Linux: another user could pre-create the folder, so it uses the per-user cache.
  final base = flatpak || (linux ?? Platform.isLinux) ? await (cache ?? getApplicationCacheDirectory)() : await (tmp ?? getTemporaryDirectory)();
  return Directory(p.join(base.path, 'updates'));
}

/// Empties the downloads folder (what is left of an earlier update).
Future<void> clearUpdatesDir([Future<Directory> Function()? dir]) async {
  try {
    final d = await (dir ?? updatesDir)();
    if (await d.exists()) await d.delete(recursive: true);
  } on Object catch (e, st) {
    AppLog.w('could not clear the updates folder', e, st);
  }
}

class UpdateInstaller {
  UpdateInstaller({Dio? dio, Future<Directory> Function()? dir, List<int>? publicKey, int maxBytes = kMaxUpdateBytes})
    : _dio = dio ?? newDio(connect: const Duration(seconds: 30), receive: const Duration(seconds: 30)),
      _dir = dir ?? updatesDir,
      _key = publicKey,
      _max = maxBytes;

  final Dio _dio;
  final Future<Directory> Function() _dir;
  final List<int>? _key;
  final int _max;

  /// Downloads [asset] to `<name>.part`, checks its SHA-256 and, when [signed], the Ed25519
  /// signature in [sig] (the `<name>.sig` asset); only then is it renamed to its final name, so
  /// the `.part` file is never run. Errors on the stream are [UpdateException]; nothing is left
  /// on any of them. [signed] with no [sig]: refused before any download.
  Stream<UpdateProgress> download(UpdateAsset asset, CancelToken cancel, {UpdateAsset? sig, bool signed = false}) {
    final out = StreamController<UpdateProgress>();
    unawaited(() async {
      File? part;
      try {
        if (signed && sig == null) {
          AppLog.w('update refused: no .sig asset for ${asset.name}');
          throw const UpdateException(UpdateFailure.badSignature);
        }
        if (asset.size > _max) throw const UpdateException(UpdateFailure.corrupt);
        final d = await _dir();
        await d.create(recursive: true);
        await _lockDir(d);
        final name = p.basename(asset.name);
        part = File(p.join(d.path, '$name.part'));
        await _fetch(asset.url, part, cancel, _max, UpdateFailure.corrupt, (got, total) {
          out.add(UpdateProgress(got, total > 0 ? total : asset.size));
        });
        // A release without a digest cannot be verified: not installed.
        final want = asset.sha256;
        if (want == null || await sha256OfFileInIsolate(part.path) != want.trim().toLowerCase()) {
          throw const UpdateException(UpdateFailure.corrupt);
        }
        if (signed) await _checkSignature(part, sig!, cancel, d);
        if (cancel.isCancelled) throw const UpdateException(UpdateFailure.cancelled);
        final file = await part.rename(p.join(d.path, name));
        part = null;
        out.add(UpdateProgress(asset.size, asset.size, file: file));
      } on Object catch (e, st) {
        if (part != null) await _discard(part);
        final kind = e is UpdateException
            ? e.kind
            : e is DioException && CancelToken.isCancel(e)
            ? UpdateFailure.cancelled
            : UpdateFailure.interrupted;
        if (kind == UpdateFailure.interrupted) AppLog.w('update download failed', e, st);
        out.addError(UpdateException(kind), st);
      } finally {
        await out.close();
      }
    }());
    return out.stream;
  }

  /// Deletes a leftover file, never throwing: after a cancel dio closes and deletes it on its own, not awaited, so
  /// here it can vanish under us, or still be open (Windows refuses to delete it). A throw would replace the real error.
  Future<void> _discard(File f) async {
    for (var i = 0;; i++) {
      try {
        if (await f.exists()) await f.delete();
        return;
      } on FileSystemException catch (e, st) {
        if (i == 50) return AppLog.w('update: ${p.basename(f.path)} not deleted', e, st);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
  }

  /// Downloads [url] to [dest]; more than [max] bytes (counted while streaming) throws [over].
  Future<void> _fetch(Uri url, File dest, CancelToken cancel, int max, UpdateFailure over, void Function(int, int)? progress) async {
    var tooBig = false;
    final limit = CancelToken();
    fireAndLog(cancel.whenCancel.then((_) => limit.cancel()), 'update cancel');
    try {
      await _dio.download(
        url.toString(),
        dest.path,
        cancelToken: limit,
        onReceiveProgress: (got, total) {
          if (got > max && !tooBig) {
            tooBig = true;
            limit.cancel();
          }
          progress?.call(got, total);
        },
      );
    } on DioException {
      if (tooBig) throw UpdateException(over);
      rethrow;
    }
    if (tooBig) throw UpdateException(over); // the over-cap body ended in the same chunk: no cancel error
  }

  /// Mode 700 where POSIX modes exist; a failure is logged, the folder is per-user anyway.
  Future<void> _lockDir(Directory d) async {
    if (!(Platform.isLinux || Platform.isMacOS)) return;
    try {
      final r = await Process.run('chmod', ['700', d.path]);
      if (r.exitCode != 0) AppLog.w('chmod 700 of the updates folder failed: ${r.stderr}');
    } on Object catch (e, st) {
      AppLog.w('chmod 700 of the updates folder failed', e, st);
    }
  }

  Future<void> _checkSignature(File part, UpdateAsset sig, CancelToken cancel, Directory d) async {
    final sigFile = File(p.join(d.path, '${p.basename(sig.name)}.part'));
    try {
      if (sig.size > _maxSigBytes) throw const UpdateException(UpdateFailure.badSignature);
      await _fetch(sig.url, sigFile, cancel, _maxSigBytes, UpdateFailure.badSignature, null);
      final bytes = Uint8List.fromList(await sigFile.readAsBytes());
      if (!await verifyUpdateSignature(part, bytes, publicKey: _key)) {
        AppLog.w('update refused: the signature of ${p.basename(part.path)} is not valid');
        throw const UpdateException(UpdateFailure.badSignature);
      }
    } finally {
      await _discard(sigFile);
    }
  }
}
