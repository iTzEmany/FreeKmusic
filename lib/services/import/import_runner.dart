import 'dart:async';

import 'package:drift/drift.dart' show Value;

import '../../core/app_log.dart';
import '../../core/import_row.dart';
import '../../core/online/yt_types.dart';
import '../../data/db/app_database.dart';
import '../../data/library/track_matcher.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/stream_key.dart' show isStreamKey, keyOfStreamPath, streamResultOf;
import '../online/search/row_search.dart';
import '../online/ytdlp/download_queue.dart';
import 'import_candidate.dart';
import 'import_chain.dart';
import 'import_crash.dart';
import 'import_downloads.dart';
import 'import_events.dart';
import 'import_matching.dart';
import 'import_options.dart' show ImportNote;
import 'import_progress.dart';
import 'import_waits.dart';

/// What one pass over the running imports did.
enum _Pass { worked, waitingForDownloads, idle }

/// The engine: goes over the running imports one row at a time (link, search,
/// queue), handles the downloads that settle, waits out rate limits and
/// network errors, and finishes an import (or starts the next block).
class ImportRunner {
  ImportRunner({
    required this.imports,
    required this.matching,
    required this.downloads,
    required this.waits,
    required this.steps,
    required this.etas,
    required this.nextBlock,
    required this.settled,
    required this.emit,
    required this.resume,
    this.forgetSearches,
    this.youtubeEnabled = true,
    this.searchGap = const Duration(milliseconds: 1500),
    this.pollDelay = const Duration(milliseconds: 400),
    this.maxInFlight = 3,
  }) {
    _sub = settled.listen((i) => unawaited(_onSettled(i)));
  }

  final ImportRepository imports;
  final ImportMatching matching;
  final ImportDownloads downloads;
  final ImportWaits waits;
  final ImportStepTracker steps;
  final ImportEtas etas;

  /// Import -> the block that starts when it finishes.
  final Map<int, int> nextBlock;
  final Stream<DownloadItem> settled;
  final void Function(ImportEvent event) emit;

  /// Starts the next block of a chain (the same as the user's «Riprendi»).
  final Future<void> Function(int importId) resume;
  final void Function(List<String> queries)? forgetSearches;
  final bool youtubeEnabled;
  final Duration searchGap, pollDelay;

  /// Downloads of one import allowed to wait in the queue at the same time.
  final int maxInFlight;

  late final StreamSubscription<DownloadItem> _sub;
  bool _looping = false;
  bool _again = false;
  bool _disposed = false;
  int _failStreak = 0;

  void dispose() {
    _disposed = true;
    waits.wakeUp();
    _sub.cancel();
  }

  void kick() {
    if (_disposed) return;
    // A loop about to end may have read the imports before this change: it
    // goes round once more instead of leaving a resumed import waiting.
    if (_looping) {
      _again = true;
      return;
    }
    unawaited(_loop());
  }

  Future<List<PlaylistImport>> runningImports() async {
    final all = await imports.watchUnfinished().first;
    return [
      for (final i in all)
        if (i.state == ImportStatus.running) i,
    ];
  }

  Future<void> _loop() async {
    if (_looping) return;
    _looping = true;
    try {
      final library = await matching.loadIndex();
      while (!_disposed) {
        final wait = waits.current;
        if (wait != null) {
          await waits.sleepUntil(wait.until);
          waits.set(null);
          continue;
        }
        final running = await runningImports();
        if (running.isEmpty) break;
        final pass = await _pass(running, library);
        if (pass == _Pass.idle) break;
        // Only waiting for downloads to leave the queue: look again soon.
        if (pass == _Pass.waitingForDownloads) await Future<void>.delayed(pollDelay);
      }
    } on Object catch (e, st) {
      await pauseAfterCrash(e, st, runningImports, imports, (id) => emit(ImportEvent(ImportEventKind.failing, id)));
    } finally {
      _looping = false;
      if (_again) {
        _again = false;
        kick();
      }
    }
  }

  /// Does one row of the first running import that has work to do.
  Future<_Pass> _pass(List<PlaylistImport> running, LibraryIndex library) async {
    var worked = false, waiting = false;
    for (final imp in running) {
      final item = await imports.nextPending(imp.id);
      if (item == null) {
        // A finished import may have woken the next block: look again.
        if (await checkFinished(imp.id)) worked = true;
        continue;
      }
      final counts = await imports.counts(imp.id);
      if ((counts[ImportItemStatus.queued] ?? 0) >= maxInFlight) {
        waiting = true;
        continue;
      }
      await _processSafely(imp.id, item, library);
      worked = true;
      break;
    }
    return worked ? _Pass.worked : (waiting ? _Pass.waitingForDownloads : _Pass.idle);
  }

  Future<void> _processSafely(int importId, PlaylistImportItem item, LibraryIndex library) async {
    try {
      await _process(importId, item, library);
    } on Object catch (e, st) {
      // One row that goes wrong must not stop the whole import.
      AppLog.e('import: row ${item.rowIndex} of $importId failed', e, st);
      await imports.setItem(importId, item.rowIndex, status: ImportItemStatus.failed);
    }
  }

  Future<void> _process(int importId, PlaylistImportItem item, LibraryIndex library) async {
    final row = item.toRow();
    final hit = library.find(row);
    if (hit != null) {
      await downloads.link(importId, row, hit.id);
      return;
    }
    final imp = await imports.get(importId);
    if (!youtubeEnabled || (imp?.linkOnly ?? false)) {
      await _markNotSearched(importId, row);
      return;
    }
    if (await _queueDecided(importId, item, row)) return;
    try {
      final decision = await _search(importId, row);
      await _apply(importId, row, decision, planFirst: imp?.planFirst ?? false);
    } on YtException catch (e, st) {
      AppLog.w('import search failed for "${row.title}"', e, st);
      await _onSearchError(importId, row, e);
      return;
    }
    await Future<void>.delayed(searchGap);
  }

  Future<void> _markNotSearched(int importId, ImportRow row) => imports.setItem(
    importId,
    row.index,
    status: ImportItemStatus.notFound,
    note: Value(youtubeEnabled ? ImportNote.linkOnly : ImportNote.youtubeOff),
  );

  /// A row whose video is already known goes to the downloads without a search:
  /// an export of this app names the stream (`stream:<key>`), a plan screen
  /// approved a choice. False when the row still has to be searched.
  Future<bool> _queueDecided(int importId, PlaylistImportItem item, ImportRow row) async {
    final key = item.location == null ? null : keyOfStreamPath(item.location!);
    if (key != null && isStreamKey(key)) {
      await downloads.queue(
        row,
        importId,
        streamResultOf(
          key,
          title: row.title,
          artist: row.artists.isEmpty ? null : row.artists.join(', '),
          album: row.album,
          durationMs: row.durationMs ?? 0,
        ),
      );
      return true;
    }
    final approved = matching.approvedChoice(item);
    if (approved == null) return false;
    await downloads.queue(row, importId, approved.toYtResult(), score: item.score);
    return true;
  }

  Future<MatchDecision> _search(int importId, ImportRow row) async {
    steps.set(importId, row.index, ImportStepKind.searching);
    final MatchDecision decision;
    try {
      decision = await matching.search(importId, row);
    } finally {
      steps.set(importId, row.index, null);
    }
    _failStreak = 0;
    waits.resetRetries();
    return decision;
  }

  Future<void> _apply(int importId, ImportRow row, MatchDecision decision, {required bool planFirst}) async {
    switch (decision.kind) {
      case MatchKind.sure when planFirst:
        etas.of(importId).rowDone();
        await imports.setItem(
          importId,
          row.index,
          status: ImportItemStatus.planned,
          videoId: Value(decision.best!.result.id),
          candidates: Value(encodeCandidates(decision.top)),
          score: Value(decision.best!.score),
        );
      case MatchKind.sure:
        await downloads.queue(row, importId, decision.best!.result, score: decision.best!.score);
      case MatchKind.review:
        etas.of(importId).rowDone();
        await imports.setItem(
          importId,
          row.index,
          status: ImportItemStatus.review,
          candidates: Value(encodeCandidates(decision.top)),
          score: Value(decision.best!.score),
          note: const Value(ImportNote.lowScore),
        );
      case MatchKind.notFound:
        etas.of(importId).rowDone();
        await imports.setItem(
          importId,
          row.index,
          status: ImportItemStatus.notFound,
          note: const Value(ImportNote.noResults),
        );
    }
  }

  Future<void> _onSearchError(int importId, ImportRow row, YtException e) async {
    ImportEventKind? stop;
    switch (e.kind) {
      // The row stays to do: the engine waits and searches it again.
      case YtErrorKind.rateLimited:
        if (waits.beforeRetry(ImportEventKind.rateLimited)) return;
        stop = ImportEventKind.rateLimited;
      case YtErrorKind.network:
        if (waits.beforeRetry(ImportEventKind.network)) return;
        stop = ImportEventKind.network;
      case YtErrorKind.toolMissing:
        stop = ImportEventKind.toolMissing;
      case YtErrorKind.toolOutdated:
        stop = ImportEventKind.toolOutdated;
      case YtErrorKind.unavailable:
      case YtErrorKind.changed:
      case YtErrorKind.internal:
        _failStreak++;
        await imports.setItem(importId, row.index, status: ImportItemStatus.failed);
        if (_failStreak >= 3) {
          _failStreak = 0;
          stop = ImportEventKind.failing;
        }
    }
    if (stop != null) {
      await imports.setStatus(importId, ImportStatus.paused);
      etas.pause(importId);
      emit(ImportEvent(stop, importId));
    }
  }

  Future<void> _onSettled(DownloadItem item) async {
    final ref = parseImportTag(item.tag);
    if (ref == null || _disposed) return;
    final (importId, rowIndex) = ref;
    try {
      final imp = await imports.get(importId);
      final it = await imports.item(importId, rowIndex);
      if (imp == null || it == null) return;
      if (imp.state == ImportStatus.cancelled) return;
      if (!await _settle(item, imp, it)) return;
      await checkFinished(importId);
      kick();
    } on Object catch (e, st) {
      AppLog.e('import: handling a finished download failed', e, st);
    }
  }

  /// Records how a download ended; false while it is still going on.
  Future<bool> _settle(DownloadItem item, PlaylistImport imp, PlaylistImportItem it) async {
    final importId = imp.id, rowIndex = it.rowIndex;
    switch (item.status) {
      case DownloadStatus.done:
        waits.resetRetries();
        etas.of(importId).rowDone();
        await downloads.finish(imp, it, item.path);
      case DownloadStatus.failed
          when item.error == YtErrorKind.rateLimited &&
              waits.beforeRetry(ImportEventKind.rateLimited):
        // YouTube asked to slow down: the song is done again after the wait.
        await imports.setItem(importId, rowIndex, status: ImportItemStatus.pending);
      case DownloadStatus.failed:
        etas.of(importId).rowDone();
        await _downloadFailed(item, importId, it);
      case DownloadStatus.cancelled:
        await imports.setItem(importId, rowIndex, status: ImportItemStatus.failed);
      case DownloadStatus.queued:
      case DownloadStatus.downloading:
      case DownloadStatus.waitingRetry:
        return false;
    }
    return true;
  }

  Future<void> _downloadFailed(DownloadItem item, int importId, PlaylistImportItem it) async {
    await imports.setItem(
      importId,
      it.rowIndex,
      status: ImportItemStatus.failed,
      note: const Value(ImportNote.downloadFailed),
    );
    if (item.error == YtErrorKind.unavailable) {
      forgetSearches?.call(searchQueries(it.toRow()));
    }
    if (item.error == YtErrorKind.rateLimited) {
      await imports.setStatus(importId, ImportStatus.paused);
      etas.pause(importId);
      emit(ImportEvent(ImportEventKind.rateLimited, importId));
    }
  }

  /// Finishes (or pauses for planning) an import with nothing left to do;
  /// true when its state changed.
  Future<bool> checkFinished(int importId) async {
    final imp = await imports.get(importId);
    if (imp == null || imp.state != ImportStatus.running) return false;
    final c = await imports.counts(importId);
    if ((c[ImportItemStatus.pending] ?? 0) != 0 ||
        (c[ImportItemStatus.queued] ?? 0) != 0) {
      return false;
    }
    if ((c[ImportItemStatus.planned] ?? 0) > 0) {
      await imports.setStatus(importId, ImportStatus.paused);
      etas.pause(importId);
      emit(ImportEvent(ImportEventKind.planned, importId));
      return true;
    }
    await imports.setStatus(importId, ImportStatus.finished);
    matching.forgetAlbums(importId);
    // In memory while the app stays open; from the blocks' names after a
    // restart, so the chain goes on without the user resuming every block.
    final next = nextBlock.remove(importId) ?? await _nextBlockOf(importId);
    if (next != null) {
      await resume(next);
    } else {
      // Once for the whole import, not for every block.
      emit(ImportEvent(ImportEventKind.completed, importId));
    }
    return true;
  }

  Future<int?> _nextBlockOf(int importId) async {
    final imp = await imports.get(importId);
    if (imp == null) return null;
    return nextBlockAfter(imp, await imports.forPlaylist(imp.playlistId))?.id;
  }
}
