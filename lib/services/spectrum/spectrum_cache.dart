import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';
import 'spectrum_codec.dart';

const spectrumCacheCapBytes = 150 * 1024 * 1024;

/// What a cached analysis is tied to: another size or time means another file.
typedef SpectrumStamp = ({int size, int mtimeMs});

final _name = RegExp(r'^(\d+)-\d+-\d+\.bin$');

/// The analyses on disk, `<trackId>-<size>-<mtimeMs>.bin` (never in the backup). The modification
/// time of a `.bin` is its last use: over [capBytes] the least recently used go first. Files of
/// tracks no longer in the library are removed on the first use (an empty library is not trusted).
class SpectrumCache {
  SpectrumCache({required this.dir, this.liveIds, this.capBytes = spectrumCacheCapBytes, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Future<Directory> Function() dir;
  final Future<Set<int>> Function()? liveIds;
  final int capBytes;
  final DateTime Function() _now;

  Future<void>? _pruned;
  Future<void> _tail = Future.value();

  Future<File> _file(int id, SpectrumStamp s) async => File(p.join((await dir()).path, '$id-${s.size}-${s.mtimeMs}.bin'));

  Future<SpectrumData?> get(int id, SpectrumStamp stamp) async {
    await (_pruned ??= _prune());
    try {
      final f = await _file(id, stamp);
      if (!await f.exists() || await f.length() > maxSpectrumBytes) return null;
      final data = decodeSpectrum(await f.readAsBytes());
      if (data != null) await _touch(f);
      return data;
    } on Object catch (e, st) {
      AppLog.w('spectrum not read', e, st);
      return null;
    }
  }

  /// Writes one analysis at a time; returns the bytes written, 0 when it failed.
  Future<int> put(int id, SpectrumStamp stamp, SpectrumData data) {
    final done = _tail.then((_) => _put(id, stamp, data));
    _tail = done;
    return done;
  }

  Future<int> _put(int id, SpectrumStamp stamp, SpectrumData data) async {
    await (_pruned ??= _prune());
    try {
      final f = await _file(id, stamp);
      await f.parent.create(recursive: true);
      final bytes = encodeSpectrum(data);
      await writeAtomic(f, bytes);
      await _touch(f);
      await _trim(f, id);
      return bytes.length;
    } on Object catch (e, st) {
      AppLog.w('spectrum not saved', e, st);
      return 0;
    }
  }

  /// Marks the last use; a file system that refuses it loses only the rotation order.
  Future<void> _touch(File f) async {
    try {
      await f.setLastModified(_now());
    } on Object catch (e, st) {
      AppLog.w('spectrum: time of last use not set', e, st);
    }
  }

  /// Removes the older analyses of [id], then the least recently used ones over the cap.
  Future<void> _trim(File kept, int id) async {
    final files = <(File, FileStat)>[];
    var total = 0;
    await for (final e in kept.parent.list()) {
      final m = e is File ? _name.firstMatch(p.basename(e.path)) : null;
      if (e is! File || m == null) continue;
      if (int.tryParse(m[1]!) == id && !p.equals(e.path, kept.path)) {
        await e.delete();
        continue;
      }
      final stat = await e.stat();
      total += stat.size;
      if (!p.equals(e.path, kept.path)) files.add((e, stat));
    }
    files.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    for (final (file, stat) in files) {
      if (total <= capBytes) break;
      await file.delete();
      total -= stat.size;
    }
  }

  Future<void> _prune() async {
    try {
      final d = await dir();
      if (!await d.exists()) return;
      final live = await liveIds?.call();
      await for (final e in d.list()) {
        if (e is! File) continue;
        final id = int.tryParse(_name.firstMatch(p.basename(e.path))?[1] ?? '');
        final gone = id != null && live != null && live.isNotEmpty && !live.contains(id);
        // A `.tmp` is a write cut short by a kill: nothing writes before this run's prune ends.
        if (gone || e.path.endsWith('.bin.tmp')) await e.delete();
      }
    } on Object catch (e, st) {
      AppLog.w('spectrum cache not pruned', e, st);
    }
  }
}
