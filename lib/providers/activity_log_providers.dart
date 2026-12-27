import 'dart:async';
import 'dart:convert';
import 'dart:math' show max;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/clock.dart';
import '../core/constants.dart';
import '../data/db/app_database.dart';
import '../data/repositories/activity_log_repository.dart';
import '../data/repositories/import_repository.dart';
import '../services/audio/codecore_audio_handler.dart' show PlaybackFailure;
import '../services/import/import_chain.dart';
import '../services/import/playlist_import_service.dart';
import '../services/online/ytdlp/download_queue.dart' show DownloadStatus;
import 'activity_log_areas.dart';
import 'activity_providers.dart';
import 'backup_providers.dart';
import 'database_providers.dart';
import 'download_log_detail.dart';
import 'import_providers.dart';
import 'library_providers.dart';
import 'online_providers.dart';
import 'player_streams.dart' show playerFailuresProvider;
import 'podcast_providers.dart';
import 'second_opinion_providers.dart';
import 'youtube_providers.dart';

export 'activity_log_areas.dart';

part 'activity_log_model.dart';
part 'activity_log_outcome.dart';
part 'activity_log_retry.dart';

/// What ended in the background, kept in the database for 30 days. Kept alive
/// from the app's root, so the times are the real ones also while the Activity
/// centre is closed. Other code adds a line with [add].
class ActivityLogNotifier extends Notifier<ActivityLogState> with _Retry {
  static const pageSize = 50;

  /// How far back «Da guardare» looks.
  static const attentionSpan = Duration(days: 7);

  /// Jobs that leave one line when they leave `running` (the others write
  /// their own: downloads, episodes, transfers, imports, second opinion, the
  /// podcast refresh and radio check, and the background completion, which
  /// know how they went).
  static const _oneLine = {
    ActivityKind.scan,
    ActivityKind.enrich,
    ActivityKind.cleanup,
    ActivityKind.releases,
  };

  final _logged = <String>{};
  final _importRow = <String, int>{}; // import item key -> its Registro row
  final _lastCount = <String, (int, int)>{}; // import item key -> the N/M its row last got
  final _ended = <String>{}; // finished imports whose item may still tick once
  Future<void> _tail = Future.value();
  bool _paging = false;

  bool _refreshQueued = false;
  bool _released = false;

  List<ActivityLogRow> _attention = const [];

  @override
  ActivityLogRepository get _repo => ref.read(activityLogRepositoryProvider);

  static DateTime _now() => DateTime.fromMillisecondsSinceEpoch(nowMs());

  @override
  ActivityLogState build() {
    ref.listen<ActivityState>(activityProvider, (prev, s) => _record(prev, s));
    ref.listen<AsyncValue<ImportEvent>>(importEventsProvider, (_, e) {
      final event = e.value;
      if (event != null) unawaited(_recordImport(event));
    });
    ref.listen<SecondOpinionState>(secondOpinionJobProvider, (prev, s) {
      if (prev == null || !prev.running || s.running) return;
      add(
        LogEntry(
          at: _now(),
          item: ActivityItem(
            kind: ActivityKind.secondOpinion,
            key: 'secondOpinion-${_now().microsecondsSinceEpoch}',
            name: null,
            done: s.done,
            total: s.total,
            running: false,
            failed: s.throttled,
          ),
        ),
      );
    });
    ref.listen<AsyncValue<PlaybackFailure>>(playerFailuresProvider, (_, e) {
      final f = e.value;
      if (f != null) _recordPlayFailure(f);
    });
    final promoted = ref.read(downloadsProvider.notifier).promoted.listen((r) {
      final now = _now();
      add(
        LogEntry(
          at: now,
          item: ActivityItem(
            kind: ActivityKind.download,
            key: 'dl-promoted-${now.microsecondsSinceEpoch}',
            name: r.title,
            running: false,
          ),
        ),
      );
    });
    ref.onDispose(promoted.cancel);
    // Corrections are written straight to the database: the table tells when to read again.
    final sub = _repo.changes().listen((_) => unawaited(_refresh()));
    ref.onDispose(sub.cancel);
    unawaited(prune());
    return const ActivityLogState.loading();
  }

  /// Drops what is older than 30 days (at start and when the Registro opens); the loaded pages are read again if rows went.
  Future<void> prune() => _run(() async {
    if (!_released) {
      _released = true;
      try {
        await _repo.releaseRetries();
      } on Object catch (e, st) {
        AppLog.w('stale retry marks not released', e, st);
      }
    }
    var gone = 0;
    try {
      gone = await _repo.prune(nowMs());
    } on Object catch (e, st) {
      AppLog.w('activity log prune failed', e, st); // the reading still has to happen
    }
    if (gone > 0 || state.entries.isEmpty || state.error != null) return _reloadPages();
    // A line may have aged out of «Da guardare» with nothing else changing.
    if (await _readAttention() && ref.mounted) state = state.copyWith(attention: _attentionLines);
  });

  /// «Riprova» after a failed read.
  Future<void> reload() {
    state = state.copyWith(loaded: state.entries.isNotEmpty);
    return _run(_reloadPages);
  }

  void _readFailed(Object e, StackTrace st) {
    AppLog.e('activity log read failed', e, st);
    if (ref.mounted) state = state.copyWith(loaded: true, error: e);
  }

  /// Reads the pages loaded so far again (at least the first).
  @override
  Future<void> _reloadPages() async {
    try {
      final rows = await _repo.page(limit: max(pageSize, state.entries.length));
      final total = await _repo.count();
      final counts = await _counts(total);
      await _readAttention();
      if (ref.mounted) state = ActivityLogState([for (final r in rows) LogEntry.fromRow(r)], total, counts, _attentionLines);
    } on Object catch (e, st) {
      _readFailed(e, st);
    }
  }

  List<LogEntry> get _attentionLines => [for (final r in _attention) LogEntry.fromRow(r)];

  /// Reads «Da guardare» again; true when it changed.
  Future<bool> _readAttention() async {
    final rows = await _repo.attention(sinceMs: nowMs() - attentionSpan.inMilliseconds);
    final same = const ListEquality<ActivityLogRow>().equals(rows, _attention);
    _attention = rows;
    return !same;
  }

  /// Reads only the rows written since the newest one loaded and puts them in place; the
  /// counts are read once for the lot. A call while one is waiting joins it.
  Future<void> _refresh() {
    if (_refreshQueued) return _tail;
    _refreshQueued = true;
    return _run(() async {
      _refreshQueued = false;
      final known = state.entries;
      if (known.isEmpty) return _reloadPages(); // not the whole table: only a page
      try {
        await _appendNew(known);
      } on Object catch (e, st) {
        _readFailed(e, st);
      }
    });
  }

  Future<void> _appendNew(List<LogEntry> known) async {
    final fresh = await _repo.newerThan(known.map((e) => e.id!).fold(0, max));
    final total = await _repo.count();
    if (total < state.total + fresh.length) return _reloadPages(); // rows went: a cancelled import
    final changed = await _readAttention(); // a row rewritten in place moves it too
    if (fresh.isEmpty) {
      if (changed && ref.mounted) {
        state = ActivityLogState(state.entries, state.total, state.dbCounts, _attentionLines);
      }
      return;
    }
    final counts = await _counts(total);
    if (!ref.mounted) return;
    final all = [...known, for (final r in fresh) LogEntry.fromRow(r)]..sort(_newestFirst);
    state = ActivityLogState(all, total, counts, _attentionLines);
  }

  /// The order of the pages.
  static int _newestFirst(LogEntry a, LogEntry b) =>
      b.at != a.at ? b.at.compareTo(a.at) : b.id!.compareTo(a.id!);

  /// What each area shows, over every row (not only the loaded pages).
  Future<Map<LogArea, int>> _counts(int total) async {
    final c = {for (final a in LogArea.values) a: 0, LogArea.all: total};
    for (final r in await _repo.countsByKind()) {
      c.update(areaOfKind(r.kind), (v) => v + r.n);
    }
    return c;
  }

  /// Database jobs one after the other, so the lines keep their order.
  @override
  Future<T?> _run<T>(Future<T> Function() job) {
    final done = _tail.then((_) async {
      try {
        return await job();
      } on Object catch (e, st) {
        AppLog.w('activity log write failed', e, st);
        return null;
      }
    });
    _tail = done;
    return done;
  }

  void _record(ActivityState? prev, ActivityState s) {
    final now = _now();
    for (final c in s.completed) {
      if (!_logged.add(c.key)) continue;
      add(LogEntry(at: now, item: c, detail: c.failed ? _failureDetail(c) : null));
      _settleRetry(c);
    }
    for (final r in s.running.where((r) => r.kind == ActivityKind.import)) {
      unawaited(_importProgress(r));
    }
    final still = {for (final r in s.running) r.key};
    final ended = {for (final c in s.completed) c.key};
    _ended.removeWhere((k) => !still.contains(k));
    for (final r in prev?.running ?? const <ActivityItem>[]) {
      if (!still.contains(r.key) && !ended.contains(r.key)) _releaseRetry(r);
      if (r.kind == ActivityKind.import && !still.contains(r.key)) unawaited(_dropIfCancelled(r.key));
      if (_oneLine.contains(r.kind) && !still.contains(r.key)) {
        // The last snapshot seen may be the one before the end: the batch
        // enrichment knows how it ended, so that is read instead.
        final end = r.kind == ActivityKind.enrich
            ? ref.read(enrichJobProvider).result
            : null;
        // Likewise the scan: its state keeps the last progress, which says «all done».
        final scanned = r.kind == ActivityKind.scan ? ref.read(scanStateProvider).progress : null;
        final done = end?.done ?? scanned?.done ?? r.done;
        final total = end?.total ?? scanned?.total ?? r.total;
        final failed = end?.failed ?? false;
        add(
          LogEntry(
            at: now,
            detail: end == null
                ? (total > 0 && done < total ? const {'stopped': true} : null)
                : end.logDetail,
            item: ActivityItem(
              kind: r.kind,
              key: r.key,
              name: r.name,
              done: done,
              total: total,
              running: false,
              // A scan that ended on an error says so in its line.
              failed:
                  failed ||
                  r.kind == ActivityKind.scan &&
                      ref.read(scanStateProvider).error != null,
            ),
          ),
        );
      }
    }
  }

  /// The cause (and what «Riprova» needs) of a failed download; null when its item is gone.
  Map<String, Object?>? _failureDetail(ActivityItem c) {
    switch (c.ref) {
      case DownloadRef(:final id):
        final d = ref.read(downloadsProvider).firstWhereOrNull((d) => d.id == id);
        return d == null ? null : downloadDetail(d);
      case PodcastDownloadRef(:final episodeId):
        final d = ref.read(podcastDownloadsProvider).firstWhereOrNull((d) => d.episodeId == episodeId);
        return d == null ? null : episodeDetail(d);
      case ImportRef() || TransferRef() || null:
        return null;
    }
  }

  (String?, String)? _lastFailure;

  /// One line per track that fails to play; the same track failing again in a row adds none.
  void _recordPlayFailure(PlaybackFailure f) {
    final key = (f.title, f.reason.name);
    // Untitled failures can be different tracks: never merged.
    if (f.title != null && _lastFailure == key) return;
    _lastFailure = key;
    add(
      LogEntry(
        at: _now(),
        detail: {'reason': f.reason.name},
        item: ActivityItem(
          kind: ActivityKind.playbackFailed,
          key: 'playbackFailed-${DateTime.now().microsecondsSinceEpoch}',
          name: f.title,
          running: false,
          failed: true,
        ),
      ),
    );
  }

  /// The one line of a running import: written once, then rewritten with the count.
  Future<void> _importProgress(ActivityItem r) => _run(() async {
    if (_ended.contains(r.key) || _lastCount[r.key] == (r.done, r.total)) return; // an event row stays until N/M move
    final row = _importRow[r.key] ?? await _repo.idOfImport(r.key);
    final detail = jsonEncode({'progress': true, 'key': r.key});
    _lastCount[r.key] = (r.done, r.total);
    if (row == null) {
      _importRow[r.key] = await _repo.add(
          at: _now().millisecondsSinceEpoch, kind: 'import', name: r.name ?? '', done: r.done, total: r.total, detail: detail);
      return; // the table change reads it
    }
    _importRow[r.key] = row;
    await _repo.update(row, at: _now().millisecondsSinceEpoch, done: r.done, total: r.total, failed: false, detail: detail);
    return _replace(row);
  });

  /// A cancelled or deleted import never gets an ending event: its progress line goes away.
  Future<void> _dropIfCancelled(String key) async {
    final imp = await ref.read(importRepositoryProvider).get(int.parse(key.substring(4)));
    if (!ref.mounted || imp != null && imp.state != ImportStatus.cancelled) return;
    _importRow.remove(key);
    _lastCount.remove(key);
    await _run(() => _repo.dropImportProgress(key));
  }

  /// Puts the stored row [id] back in the loaded lists (it changed in place).
  @override
  Future<void> _replace(int id) async {
    final fresh = (await _repo.byIds([id])).firstOrNull;
    if (fresh == null || !ref.mounted) return;
    final entry = LogEntry.fromRow(fresh);
    final retried = entry.detail?['retried'] == true; // leaves «Da guardare» at once
    final known = state.entries;
    // An older row its import moved on top joins the pages: left out, no page would ever hold it.
    final shown = known.any((e) => e.id == id) ||
        (known.isNotEmpty && !entry.at.isBefore(known.last.at) && known.any((e) => e.id! > id));
    if (!shown && !(retried && state.attention.any((e) => e.id == id))) return;
    state = state.copyWith(
      entries: shown ? ([for (final e in known) if (e.id != id) e, entry]..sort(_newestFirst)) : null,
      attention: retried ? [for (final e in state.attention) if (e.id != id) e] : null,
    );
  }

  /// The ending of an import takes the place of its progress line (or is a new line when it never had one).
  Future<void> _recordImport(ImportEvent e) async {
    final repo = ref.read(importRepositoryProvider);
    final imp = await repo.get(e.importId);
    if (imp == null) AppLog.w('import ${e.importId} not found for its Registro line');
    final chain = await ref.read(playlistImportServiceProvider).chainOf(e.importId);
    if (!ref.mounted) return;
    final entry = LogEntry(
      at: _now(),
      importName: imp == null ? null : importLabel(imp.sourceName),
      event: e.kind,
    );
    final key = 'imp-${chain.isEmpty ? e.importId : chain.first.id}';
    if (e.kind == ImportEventKind.completed) _ended.add(key);
    final row = await _run(() async => _importRow[key] ?? await _repo.idOfImport(key));
    if (row == null) return add(entry);
    await _run(() async {
      final d = jsonEncode({'event': e.kind.name, 'key': key});
      await _repo.update(row, at: entry.at.millisecondsSinceEpoch, done: 0, total: 0, failed: entry.storedFailed, detail: d);
      await _reloadPages();
    });
  }

  /// Writes [e] to the database (off the UI thread); it then shows where its time puts it.
  Future<void> add(LogEntry e) async {
    await _run(() async {
      if (!await _moveBackupFailure(e)) await e.save(_repo);
    });
    await _refresh();
  }

  /// A backup that keeps failing for the same reason is one line, moved to the latest try;
  /// a success in between ends the series.
  Future<bool> _moveBackupFailure(LogEntry e) async {
    if (e.item?.kind != ActivityKind.backup || !e.storedFailed) return false;
    final last = await _repo.lastOfKind(e.kind);
    if (last == null || last.failed == 0) return false;
    final ok = ref.read(backupLastAtProvider);
    if (ok != null && ok.millisecondsSinceEpoch >= last.at) return false;
    // The file of the day is in some messages: the date does not make another reason.
    String cause(Map<String, Object?>? d) => '${d?['error']}'.replaceAll(RegExp(r'\d{4}-\d{2}-\d{2}'), '');
    if (cause(LogEntry.fromRow(last).detail) != cause(e.detail)) return false;
    await _repo.update(last.id,
        at: e.at.millisecondsSinceEpoch, done: 0, total: 0, failed: true, detail: jsonEncode(e.detail));
    await _reloadPages(); // the line moves on top
    return true;
  }

  /// The next page, when the list reaches its end.
  Future<void> loadMore() async {
    if (_paging || !state.hasMore) return;
    _paging = true;
    await _run(() async {
      if (!state.hasMore || state.entries.isEmpty) return; // «Svuota» may have run first
      try {
        final last = state.entries.last; // the rows after the last one seen: a row added meanwhile shifts nothing
        final rows = await _repo.page(
          limit: pageSize,
          before: (at: last.at.millisecondsSinceEpoch, id: last.id!),
        );
        if (ref.mounted) {
          final have = {for (final e in state.entries) e.id};
          final entries = [...state.entries, for (final r in rows) if (!have.contains(r.id)) LogEntry.fromRow(r)];
          // A short page is the last one: paging ends whatever the count says.
          state = state.copyWith(entries: entries, total: rows.length < pageSize ? entries.length : null);
        }
      } on Object catch (e, st) {
        _readFailed(e, st);
      }
    });
    _paging = false;
  }

  /// Empties the Registro and forgets the finished downloads behind it.
  Future<void> clear() {
    ref.read(downloadsProvider.notifier).clearFinished();
    ref.read(podcastDownloadsProvider.notifier).clearFinished();
    return _run(() async {
      await _repo.clear();
      _attention = const [];
      _retried.clear();
      _pending.clear();
      // A running import starts a new line: its old row is gone.
      _importRow.clear();
      _lastCount.clear();
      if (ref.mounted) state = const ActivityLogState([], 0);
    });
  }
}

final activityLogProvider =
    NotifierProvider<ActivityLogNotifier, ActivityLogState>(
      ActivityLogNotifier.new,
    );
