import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_log.dart';
import '../../core/constants.dart' show kEnableYoutube;
import '../../core/fire_and_log.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/free_space_providers.dart';
import '../../providers/library_add_providers.dart';
import '../../providers/library_mark_providers.dart';
import '../../providers/library_providers.dart' show scanStateProvider;
import '../../providers/settings_providers.dart' show settingsProvider;
import '../../providers/track_ops.dart';
import '../../providers/youtube_providers.dart' show downloadIndexProvider, downloadsProvider;
import '../../services/online/ytdlp/download_queue.dart' show DownloadStatus;
import 'confirm.dart';
import 'show_msg.dart';

/// «+»: saves [subjects] (all of them outside the library) with one «Annulla». A single song keeps what
/// «Salva in libreria» did (a download in device mode); a [collection] (an album or playlist header, even
/// with one song missing) saves without files.
/// Everything is read from the container: the row or the page may be gone when it ends.
/// [missing] songs of the list had no match online: the message counts them.
Future<void> saveToLibraryMark(
  BuildContext context,
  List<MarkSubject> subjects, {
  bool collection = false,
  int missing = 0,
  VoidCallback? onUndo,
}) async {
  final c = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final flags = c.read(markFlagsProvider.notifier);
  final todo = [for (final s in subjects) if (!c.read(markFlagsProvider).busy.contains(s.id)) s];
  if (todo.isEmpty) {
    if (missing > 0) showMsgOn(messenger, l.markNotFound(missing));
    return;
  }
  flags.start([for (final s in todo) s.id]);
  final done = <String>[], failed = <String>[], retried = <String>[];
  var downloads = 0;
  for (final s in todo) {
    try {
      final adder = c.read(libraryAdderProvider);
      final r = s.result;
      final bool? now;
      // A failed download is tried again, also from a header; «Annulla» then only stops it.
      // The latest item of each key, as the mark reads it: an old failure left in the queue does not count.
      final retry = r != null && s.keys.any((k) => c.read(markSourcesProvider).downloads[k]?.status == DownloadStatus.failed);
      if (retry) {
        now = await adder.download(r);
      } else if (s.add case final add?) {
        now = await add();
      } else if (r == null) {
        now = null;
      } else if (!collection && kEnableYoutube) {
        now = await adder.add(r);
      } else {
        now = await adder.saveStreamNow(r) == null ? null : true;
      }
      if (now == null) {
        failed.add(s.id);
      } else {
        (retry ? retried : done).add(s.id);
        if (!now) downloads++;
      }
    } on Object catch (e, st) {
      AppLog.w('library mark: could not save ${s.id}', e, st);
      failed.add(s.id);
    }
  }
  flags.end([for (final s in todo) s.id], failed: failed);
  final many = collection || subjects.length > 1;
  final added = done.length + retried.length;
  final text = failed.isNotEmpty
      ? (added == 0 ? l.libraryAddFailed : l.libraryAddedSomeFailed(added, failed.length))
      : downloads > 0
      ? (many ? l.ytDownloadsStarted(downloads) : l.suggestionDownloadStarted)
      : many
      ? l.libraryAddedMany(added)
      : l.addedToLibrary;
  final undo = added > 0 && c.read(settingsProvider).showUndoSnackbar;
  if (!messenger.mounted) return;
  showMsgOn(
    messenger,
    [text, if (missing > 0) l.markNotFound(missing)].join('\n'),
    action: undo
        ? SnackBarAction(
            label: l.undo,
            onPressed: () {
              onUndo?.call();
              fireAndLog(_undoSave(c, done, retried, messenger, l), 'undo save');
            },
          )
        : null,
  );
}

Future<void> _undoSave(
  ProviderContainer c,
  List<String> keys,
  List<String> retried,
  ScaffoldMessengerState messenger,
  AppLocalizations l,
) async {
  for (final d in c.read(downloadsProvider)) {
    final key = d.result.indexKey;
    if ((keys.contains(key) || retried.contains(key)) && d.status != DownloadStatus.done) {
      c.read(downloadsProvider.notifier).cancel(d.id);
    }
  }
  final r = await _drop(c, keys);
  if (r.kept > 0 && messenger.mounted) showMsgOn(messenger, _keptText(l, r.scanning));
}

String _keptText(AppLocalizations l, bool scanning) => scanning ? l.freeSpaceBusy : l.markFileKept;

/// The check: takes [subjects] out of the library (streams lose «saved», so playlists, plays and heart
/// stay) with «Annulla». It asks first when a downloaded file goes too («Rimuovere anche il file?»), when
/// more than one song goes, or when there is no «Annulla» (its snackbars are off).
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
    final saved = await c.read(savedStreamKeysProvider.future);
    // Per song, every key that is saved or downloaded (a search row may group several videos).
    final songs = <List<String>>[];
    for (final s in subjects) {
      final keys = s.path == null
          ? [for (final k in s.keys) if (saved.contains(k) || index.pathForKey(k) != null) k]
          : [for (final e in index.entries) if (e.value == s.path) e.key];
      if (keys.isNotEmpty) songs.add(keys);
    }
    if (songs.isEmpty) return;
    final files = songs.where((keys) => keys.any((k) => index.pathForKey(k) != null)).length;
    final showUndo = c.read(settingsProvider).showUndoSnackbar;
    if (files > 0 || songs.length > 1 || !showUndo) {
      if (!context.mounted) return;
      final ok = await showConfirm(
        context,
        title: files > 0 && files == songs.length ? l.markRemoveFileTitle : l.removeManyFromLibraryTitle(songs.length),
        body: files > 0 ? l.markRemoveFileBody(files) : null,
        confirmLabel: l.removeFromList,
        destructive: true,
      );
      if (!ok) return;
    }
    final r = await _drop(c, [for (final keys in songs) ...keys]);
    // A removed song starts again from «+», not from its old failed download.
    c.read(downloadsProvider.notifier).forgetFailed(r.removed.toSet());
    if (!messenger.mounted) return;
    final gone = songs.where((keys) => keys.any(r.removed.contains)).length;
    final text = [
      if (gone > 0 || r.kept == 0) l.removedManyFromLibrary(gone),
      if (r.kept > 0) _keptText(l, r.scanning),
    ].join('\n');
    showMsgOn(
      messenger,
      text,
      // What stayed never takes «Annulla» away from what went.
      action: showUndo && r.removed.isNotEmpty
          ? SnackBarAction(
              label: l.undo,
              onPressed: () => fireAndLog(() async {
                for (final undo in r.undo) {
                  await undo();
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
Future<({List<String> removed, List<Future<void> Function()> undo, int kept, bool scanning})> _drop(ProviderContainer c, List<String> keys) async {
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
  final scanning = rows.isNotEmpty && c.read(scanStateProvider).running;
  if (scanning) {
    kept.addAll(rows.keys);
  } else if (rows.isNotEmpty) {
    final report = await (await c.read(freeSpaceServiceProvider.future)).freeSpace(rows.values);
    kept.addAll([for (final e in rows.entries) if (!report.freedIds.contains(e.value)) e.key]);
  }
  final ops = c.read(trackOpsProvider);
  final removed = <String>[];
  final undo = <Future<void> Function()>[];
  for (final k in keys) {
    if (kept.contains(k)) continue;
    final back = await ops.removeStream(k);
    if (back == null) continue;
    removed.add(k);
    undo.add(back);
  }
  return (removed: removed, undo: undo, kept: kept.length, scanning: scanning);
}
