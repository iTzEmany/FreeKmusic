import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../core/fire_and_log.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/free_space_providers.dart';
import '../../providers/library_add_providers.dart';
import '../../providers/library_mark_providers.dart';
import '../../providers/settings_providers.dart' show settingsProvider;
import '../../providers/track_ops.dart';
import '../../providers/youtube_providers.dart' show downloadIndexProvider, downloadsProvider;
import '../../services/online/ytdlp/download_queue.dart' show DownloadStatus;
import 'confirm.dart';
import 'show_msg.dart';

/// «+»: saves [subjects] (all of them outside the library) with one «Annulla». A single song keeps what
/// «Salva in libreria» did (a download in device mode); a whole album or playlist saves without files.
/// Everything is read from the container: the row or the page may be gone when it ends.
Future<void> saveToLibraryMark(BuildContext context, List<MarkSubject> subjects) async {
  final c = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final flags = c.read(markFlagsProvider.notifier);
  final todo = [for (final s in subjects) if (!c.read(markFlagsProvider).busy.contains(s.id)) s];
  if (todo.isEmpty) return;
  flags.start([for (final s in todo) s.id]);
  final done = <String>[], failed = <String>[];
  var downloads = 0;
  for (final s in todo) {
    try {
      final adder = c.read(libraryAdderProvider);
      final r = s.result;
      final bool? now;
      if (s.add case final add?) {
        now = await add();
      } else if (r == null) {
        now = null;
      } else if (subjects.length == 1 && kEnableYoutube) {
        now = await adder.add(r);
      } else {
        now = await adder.saveStreamNow(r) == null ? null : true;
      }
      if (now == null) {
        failed.add(s.id);
      } else {
        done.add(s.id);
        if (!now) downloads++;
      }
    } on Object catch (e, st) {
      AppLog.w('library mark: could not save ${s.id}', e, st);
      failed.add(s.id);
    }
  }
  flags.end([for (final s in todo) s.id], failed: failed);
  final many = subjects.length > 1;
  final text = failed.isNotEmpty
      ? (done.isEmpty ? l.libraryAddFailed : l.libraryAddedSomeFailed(done.length, failed.length))
      : downloads > 0
      ? (many ? l.ytDownloadsStarted(downloads) : l.suggestionDownloadStarted)
      : many
      ? l.libraryAddedMany(done.length)
      : l.addedToLibrary;
  final undo = done.isNotEmpty && c.read(settingsProvider).showUndoSnackbar;
  if (!messenger.mounted) return;
  showMsgOn(
    messenger,
    text,
    action: undo ? SnackBarAction(label: l.undo, onPressed: () => fireAndLog(_undoSave(c, done), 'undo save')) : null,
  );
}

Future<void> _undoSave(ProviderContainer c, List<String> keys) async {
  for (final d in c.read(downloadsProvider)) {
    if (keys.contains(d.result.indexKey) && d.status != DownloadStatus.done) {
      c.read(downloadsProvider.notifier).cancel(d.id);
    }
  }
  await _drop(c, keys);
}

/// The check: takes [subjects] out of the library (streams lose «saved», so playlists, plays and heart
/// stay) with «Annulla». A file the app downloaded goes only after «Rimuovere anche il file?».
Future<void> removeFromLibraryMark(BuildContext context, List<MarkSubject> subjects) async {
  final c = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final flags = c.read(markFlagsProvider.notifier);
  if (subjects.any((s) => c.read(markFlagsProvider).busy.contains(s.id))) return;
  final ids = [for (final s in subjects) s.id];
  flags.start(ids);
  try {
    final index = await c.read(downloadIndexProvider.future);
    final keys = <String>[];
    for (final s in subjects) {
      if (s.path case final path?) {
        final e = index.entries.where((e) => e.value == path).firstOrNull;
        if (e != null) keys.add(e.key);
      } else if (!s.owned || s.keys.any((k) => index.pathForKey(k) != null)) {
        keys.add(s.keys.firstWhere((k) => index.pathForKey(k) != null, orElse: () => s.keys.first));
      }
    }
    if (keys.isEmpty) return;
    final files = keys.where((k) => index.pathForKey(k) != null).length;
    if (files > 0) {
      if (!context.mounted) return;
      final ok = await showConfirm(
        context,
        title: l.markRemoveFileTitle,
        body: l.markRemoveFileBody(files),
        confirmLabel: l.removeFromList,
        destructive: true,
      );
      if (!ok) return;
    }
    final r = await _drop(c, keys);
    if (!messenger.mounted) return;
    if (r.kept > 0) return showMsgOn(messenger, l.markFileKept);
    final undo = r.removed.isNotEmpty && c.read(settingsProvider).showUndoSnackbar;
    showMsgOn(
      messenger,
      l.removedManyFromLibrary(r.removed.length),
      action: undo
          ? SnackBarAction(
              label: l.undo,
              onPressed: () => fireAndLog(() async {
                final ops = c.read(trackOpsProvider);
                for (final k in r.removed) {
                  await ops.setStreamSaved(k, true);
                }
              }(), 'undo remove from library'),
            )
          : null,
    );
  } on Object catch (e, st) {
    AppLog.w('library mark: could not remove $ids', e, st);
    if (messenger.mounted) showMsgOn(messenger, l.loadFailed);
  } finally {
    flags.end(ids);
  }
}

/// Files first («Libera spazio», which only takes a file the app downloaded and nobody is playing), then
/// the «saved» flag. [kept] counts the files that stayed: those songs are left as they were.
Future<({List<String> removed, int kept})> _drop(ProviderContainer c, List<String> keys) async {
  final index = await c.read(downloadIndexProvider.future);
  final rows = <String, int>{};
  final kept = <String>{};
  for (final k in keys) {
    final path = index.pathForKey(k);
    if (path == null) continue;
    final id = await c.read(trackOpsProvider).idAtPath(path);
    if (id == null) {
      kept.add(k);
    } else {
      rows[k] = id;
    }
  }
  if (rows.isNotEmpty) {
    final report = await (await c.read(freeSpaceServiceProvider.future)).freeSpace(rows.values);
    kept.addAll([for (final e in rows.entries) if (!report.freedIds.contains(e.value)) e.key]);
  }
  final ops = c.read(trackOpsProvider);
  final removed = <String>[];
  for (final k in keys) {
    if (!kept.contains(k) && await ops.setStreamSaved(k, false) > 0) removed.add(k);
  }
  return (removed: removed, kept: kept.length);
}
