import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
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
  });

  final bool done;
  final int size;
  final String? sha256, dest, reason;

  Map<String, Object?> toJson() => {
    'outcome': done ? 'done' : 'skipped',
    'size': size,
    'sha256': ?sha256,
    'dest': ?dest,
    'reason': ?reason,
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
    );
  }
}

/// Resume journal of a move, `<appSupportDir>/move/journal.json` on the new device (outside the backup, R-376).
/// Entries are keyed by `folder path|relPath`, not by the manifest index, so a changed manifest still matches.
class MoveJournal {
  MoveJournal(this.file);

  final File file;
  final entries = <String, MoveJournalEntry>{};

  /// `copying` while files are being copied, `copied` when the series ended without a stop.
  String phase = 'copying';
  String manifestHash = '';

  /// The old device this journal belongs to: a resume is offered only for the same one.
  String peerId = '', peerName = '';

  /// Where the journal lives under the app support folder.
  static File fileIn(String appSupportDir) =>
      File(p.join(appSupportDir, 'move', 'journal.json'));

  static String keyOf(MoveManifest m, MoveFile f) =>
      '${m.folders[f.folder]}|${f.relPath}';

  /// Fingerprint of what the manifest lists (keys and sizes): a different one means the old device changed.
  static String hashOf(MoveManifest m) => sha256
      .convert(
        utf8.encode(
          (m.files.map((f) => '${keyOf(m, f)}|${f.size}').toList()..sort())
              .join('\n'),
        ),
      )
      .toString();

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
      j.manifestHash = d['manifestHash'] is String
          ? d['manifestHash'] as String
          : '';
      j.peerId = d['peerId'] is String ? d['peerId'] as String : '';
      j.peerName = d['peerName'] is String ? d['peerName'] as String : '';
    } on Object catch (e, st) {
      AppLog.w('move: journal unreadable, starting from an empty one', e, st);
      j.entries.clear();
    }
    return j;
  }

  /// Write-to-temp then atomic rename; a failure is logged (the copy goes on, the next save retries).
  Future<void> save() async {
    try {
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'phase': phase,
          'manifestHash': manifestHash,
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
