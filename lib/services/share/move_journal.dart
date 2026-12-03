import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/app_log.dart';
import 'move_manifest.dart';

/// One file of a move on the new device: [done] (copied to [dest], hash [sha256]) or skipped with a [reason].
class MoveJournalEntry {
  const MoveJournalEntry({
    required this.done,
    required this.size,
    this.sha256,
    this.dest,
    this.reason,
    this.note,
  });

  final bool done;
  final int size;
  final String? sha256, dest, reason;

  /// The copy's rename note (`renamedExists`…), kept so a resume still lists it in the summary (R135).
  final String? note;

  Map<String, Object?> toJson() => {
    'outcome': done ? 'done' : 'skipped',
    'size': size,
    'sha256': ?sha256,
    'dest': ?dest,
    'reason': ?reason,
    'note': ?note,
  };

  static MoveJournalEntry? fromJson(Object? j) {
    if (j is! Map || j['size'] is! int) return null;
    final o = j['outcome'];
    if (o != 'done' && o != 'skipped') return null;
    String? s(String k) => j[k] is String ? j[k] as String : null;
    return MoveJournalEntry(
      done: o == 'done',
      size: j['size'] as int,
      sha256: s('sha256'),
      dest: s('dest'),
      reason: s('reason'),
      note: s('note'),
    );
  }
}

/// Resume journal of a move, `<appSupportDir>/move/journal.json` on the new device (outside the backup, R-376).
/// Entries are keyed by the folder path and relPath (see [keyOf]), not by the manifest index, so a changed manifest still matches.
class MoveJournal {
  MoveJournal(this.file);

  final File file;
  final entries = <String, MoveJournalEntry>{};

  /// `copying` while files are being copied, `copied` when the series ended without a stop.
  String phase = 'copying';

  /// The old device this journal belongs to: a resume is offered only for the same one.
  String peerId = '', peerName = '';

  /// Where the journal lives under the app support folder.
  static File fileIn(String appSupportDir) =>
      File(p.join(appSupportDir, 'move', 'journal.json'));

  /// Unambiguous: a folder or file name may contain any separator.
  static String keyOf(MoveManifest m, MoveFile f) =>
      jsonEncode([m.folders[f.folder], f.relPath]);

  /// A missing, unreadable or corrupted file gives an empty journal (the files are then verified one by one).
  static Future<MoveJournal> load(File file) async {
    final j = MoveJournal(file);
    try {
      if (!await file.exists()) return j;
      final d = jsonDecode(await file.readAsString());
      if (d is! Map || d['entries'] is! Map) {
        throw const FormatException('shape');
      }
      for (final e in (d['entries'] as Map).entries) {
        final v = MoveJournalEntry.fromJson(e.value);
        if (e.key is String && v != null) j.entries[e.key as String] = v;
      }
      j.phase = d['phase'] is String ? d['phase'] as String : 'copying';
      j.peerId = d['peerId'] is String ? d['peerId'] as String : '';
      j.peerName = d['peerName'] is String ? d['peerName'] as String : '';
    } on Object catch (e, st) {
      AppLog.w('move: journal unreadable, starting from an empty one', e, st);
      j.entries.clear();
    }
    return j;
  }

  final _clock = Stopwatch()..start();
  int _lastSaveMs = -1 << 30, _unsaved = 0;

  /// [save] at most every 2 s or 50 changes (the whole JSON is rewritten each time); the end of a run saves for real.
  Future<void> saveThrottled() async {
    _unsaved++;
    final recent = _clock.elapsedMilliseconds - _lastSaveMs < 2000;
    if (_unsaved >= 50 || !recent) await save();
  }

  /// Write-to-temp then atomic rename; a failure is logged (the copy goes on, the next save retries).
  Future<void> save() async {
    _unsaved = 0;
    _lastSaveMs = _clock.elapsedMilliseconds;
    try {
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'phase': phase,
          'peerId': peerId,
          'peerName': peerName,
          'entries': {for (final e in entries.entries) e.key: e.value.toJson()},
        }),
        flush: true,
      );
      await tmp.rename(file.path);
    } on FileSystemException catch (e, st) {
      AppLog.w('move: journal not saved', e, st);
    }
  }
}

/// Deletes the files a journal records as copied that still lie under [roots] and have the recorded size.
/// Used when a move is started over: they are ours and nothing else refers to them.
Future<void> deleteJournalCopies(MoveJournal j, Iterable<String> roots) async {
  for (final e in j.entries.values) {
    final d = e.dest;
    if (!e.done || d == null || !roots.any((r) => p.isWithin(r, d))) continue;
    try {
      final f = File(d);
      if (await f.exists() && await f.length() == e.size) await f.delete();
      await _dropEmptyParents(d, roots);
    } on FileSystemException catch (err, st) {
      AppLog.w('move: copied file not removed: $d', err, st);
    }
  }
}

/// Removes the folders [path] left empty, up to (never including) a root.
Future<void> _dropEmptyParents(String path, Iterable<String> roots) async {
  var dir = Directory(p.dirname(path));
  while (roots.any((r) => p.isWithin(r, dir.path)) &&
      await dir.exists() &&
      await dir.list().isEmpty) {
    await dir.delete();
    dir = dir.parent;
  }
}
