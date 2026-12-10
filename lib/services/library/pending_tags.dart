import 'dart:convert';
import 'dart:io';

import '../../core/app_log.dart';
import '../../core/files/atomic_file.dart';

/// Paths of downloaded files whose tags are not written yet, kept on disk so a
/// killed app can finish them at the next start. A path leaves the set when
/// its tagging ends (written or refused), so a failure never loops.
class PendingTags {
  PendingTags(this._file);

  final Future<File> Function() _file;
  Set<String>? _paths;
  // One read shared by every caller: they resume in call order, so an add and
  // a remove of the same path are applied in the order they were asked.
  Future<Set<String>>? _loading;
  // Saves run one after another: two writers on one file would interleave.
  Future<void> _writing = Future.value();

  Future<Set<String>> _load() => _loading ??= _read();

  Future<Set<String>> _read() async {
    final s = <String>{};
    try {
      final f = await _file();
      if (await f.exists()) {
        s.addAll((jsonDecode(await f.readAsString()) as List).map((e) => '$e'));
      }
    } on Object catch (e, st) {
      AppLog.w('pending tags unreadable', e, st);
    }
    return _paths = s;
  }

  Future<List<String>> paths() async => (await _load()).toList();

  Future<void> add(String path) async {
    if ((await _load()).add(path)) await _save();
  }

  Future<void> remove(String path) async {
    if ((await _load()).remove(path)) await _save();
  }

  // A save still waiting its turn covers later changes too (it snapshots _paths when it starts):
  // a burst of N changes costs a few fsyncs, not N, so a loaded disk cannot stall it.
  Future<void>? _queued;

  Future<void> _save() => _queued ??= _writing = _writing.then((_) {
        _queued = null;
        return _write();
      });

  Future<void> _write() async {
    try {
      final f = await _file();
      await f.parent.create(recursive: true);
      // Written aside and renamed: a kill mid-write never leaves half a file.
      await writeAtomic(f, utf8.encode(jsonEncode(_paths!.toList())));
    } on Object catch (e, st) {
      AppLog.w('pending tags write failed', e, st);
    }
  }
}
