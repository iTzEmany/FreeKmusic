import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_log.dart';
import '../core/text_utils.dart';
import '../data/db/app_database.dart';
import '../data/db/chunked.dart';
import '../data/repositories/history_queries.dart';
import '../data/repositories/play_history_repository.dart';
import 'cache_for.dart' show shortRetry;
import 'database_providers.dart';

final historyQueriesProvider = Provider<HistoryQueries>(
  (ref) => HistoryQueries(ref.watch(databaseProvider)),
);

/// How long typing must pause before the history is searched (zero in tests).
final historyDebounceProvider = Provider<Duration>((_) => const Duration(milliseconds: 250));

/// The listens loaded so far, newest first.
class HistoryBlocks {
  const HistoryBlocks(this.entries,
      {this.atEnd = false, this.loadingMore = false, this.moreError, this.query = '', this.until, this.matched});

  final List<HistoryEntry> entries;

  /// Nothing older is left.
  final bool atEnd;
  final bool loadingMore;

  /// The next block failed; [entries] stay.
  final Object? moreError;

  /// The search these entries answer ('' = none).
  final String query;

  /// Set after a jump: only listens before this moment.
  final DateTime? until;

  /// The tracks that match [query] (null = all).
  final List<int>? matched;

  HistoryBlocks _copy(
          {List<HistoryEntry>? entries, bool? atEnd, bool loadingMore = false, Object? moreError, List<int>? matched}) =>
      HistoryBlocks(entries ?? this.entries,
          atEnd: atEnd ?? this.atEnd,
          loadingMore: loadingMore,
          moreError: moreError,
          query: query,
          until: until,
          matched: matched ?? this.matched);
}

/// The History list. [loadMore] reads one block; [jumpToDay]/[jumpToMonth] restart from the end of that period and
/// [toNewest] from today; [search] filters by title, artist and album. The list follows the database by itself (new,
/// removed and restored listens, edited tracks) without reading again what it holds.
final historyBlocksProvider =
    AsyncNotifierProvider.autoDispose<HistoryBlocksNotifier, HistoryBlocks>(HistoryBlocksNotifier.new, retry: shortRetry);

class HistoryBlocksNotifier extends AsyncNotifier<HistoryBlocks> {
  late HistoryQueries _queries;
  late AppDatabase _db;
  Timer? _debounce;
  String _typed = '', _query = '';
  DateTime? _until;
  var _generation = 0; // a reload makes the jobs queued before it stale
  var _loading = false, _refreshQueued = false, _tracksDirty = false;
  Future<void> _queue = Future.value(); // one job at a time, in order

  @override
  Future<HistoryBlocks> build() {
    _queries = ref.watch(historyQueriesProvider);
    _db = ref.watch(databaseProvider);
    _typed = _query = '';
    _until = null;
    _generation++;
    _loading = _refreshQueued = _tracksDirty = false;
    final sub = _db.tableUpdates(TableUpdateQuery.onAllTables([_db.plays, _db.tracks])).listen(_changed);
    ref.onDispose(() {
      _debounce?.cancel();
      sub.cancel();
    });
    final first = _first();
    _queue = first.then((_) {}, onError: (Object e, StackTrace st) => AppLog.e('history: first block failed', e, st));
    return first;
  }

  bool _stale(int generation) => !ref.mounted || generation != _generation;

  /// [background]: a failure is only logged, what is shown stays and the next change reads everything again.
  Future<void> _run(Future<void> Function(int generation) job, {bool background = false}) {
    final generation = _generation;
    return _queue = _queue.then((_) async {
      if (_stale(generation)) return;
      try {
        await job(generation);
      } on Object catch (e, st) {
        AppLog.e('history: read failed', e, st);
        if (background) {
          _tracksDirty = true;
        } else if (!_stale(generation)) {
          state = AsyncError(e, st);
        }
      }
    });
  }

  HistoryCursor? get _start => _until == null ? null : historyCursorBefore(_until!);

  Future<List<int>?> _matches(String query) async {
    if (query.isEmpty) return null;
    final all = await _queries.listenedTracks();
    Iterable<String?> fields(ListenedTrack t) => [t.title, t.artist, t.album];
    if (all.length > 5000) await primeHaystacks(all, fields); // off the UI isolate
    return [for (final t in filterByText(all, query, fields)) t.id];
  }

  Future<HistoryBlocks> _first() async {
    final query = _query, until = _until, start = _start;
    final matched = await _matches(query);
    final page = await _queries.page(before: start, trackIds: matched);
    return HistoryBlocks(page, atEnd: page.length < kHistoryBlock, query: query, until: until, matched: matched);
  }

  /// Reads the list again from its start.
  Future<void> reload() {
    _generation++;
    _loading = _refreshQueued = false;
    return _run((generation) async {
      final next = await _first();
      // A search typed over while it ran is dropped.
      if (!_stale(generation) && next.query == _typed) state = AsyncData(next);
    });
  }

  Future<void> jumpToDay(DateTime day) => _jump(DateTime(day.year, day.month, day.day + 1));

  Future<void> jumpToMonth(int year, int month) => _jump(DateTime(year, month + 1));

  Future<void> toNewest() => _jump(null);

  Future<void> _jump(DateTime? until) {
    _until = until;
    return reload();
  }

  void search(String text) {
    _typed = text.trim();
    _debounce?.cancel();
    _debounce = Timer(ref.read(historyDebounceProvider), () {
      final shown = ref.mounted ? state.value : null;
      // [until] too: the answer of a jump made while typing was dropped.
      if (!ref.mounted || (_typed == _query && shown?.query == _typed && shown?.until == _until)) return;
      _query = _typed;
      reload();
    });
  }

  /// The next block. After a failure only [retry] asks again.
  Future<void> loadMore({bool retry = false}) {
    final now = state.value;
    if (now == null || state.hasError || now.atEnd || _loading || (now.moreError != null && !retry)) return _queue;
    _loading = true;
    state = AsyncData(now._copy(loadingMore: true));
    return _run((generation) async {
      try {
        if (state.hasError) return; // a jump failed meanwhile: only [reload] goes on
        final held = state.requireValue.entries;
        final page = await _queries.page(
            before: held.isEmpty ? _start : historyCursorOf(held.last), trackIds: state.requireValue.matched);
        if (_stale(generation)) return;
        state = AsyncData(state.requireValue._copy(entries: [...held, ...page], atEnd: page.length < kHistoryBlock));
      } on Object catch (e, st) {
        AppLog.e('history: next block failed', e, st);
        if (!_stale(generation)) state = AsyncData(state.requireValue._copy(moreError: e));
      } finally {
        if (generation == _generation) _loading = false;
      }
    });
  }

  void _changed(Set<TableUpdate> updates) {
    if (updates.any((u) => u.table == _db.tracks.actualTableName)) _tracksDirty = true;
    if (_refreshQueued) return;
    _refreshQueued = true;
    _run(_refresh, background: true);
  }

  /// Compares the ids of the loaded stretch (up to the newest) with what is held: only listens that are new
  /// or moved to another track (a download, a merge of copies) are read with it, and held tracks are read again by id
  /// only when the tracks changed.
  Future<void> _refresh(int generation) async {
    _refreshQueued = false;
    final tracksDirty = _tracksDirty;
    _tracksDirty = false;
    final now = state.value;
    if (now == null || state.hasError) return; // a failed jump or search waits for [reload]
    final matched = await _matches(now.query);
    final ids = await _queries.ids(
      from: now.atEnd || now.entries.isEmpty ? null : historyCursorOf(now.entries.last),
      to: _start,
      trackIds: matched,
    );
    final held = {for (final e in now.entries) e.play.id: e};
    final added = [for (final MapEntry(:key, :value) in ids.entries) if (held[key]?.track.id != value) key];
    if (added.where((id) => !held.containsKey(id)).length > kHistoryBlock || (ids.isEmpty && !now.atEnd)) {
      // A merge brought more than a block, or all that was loaded is gone and older listens are left: start over.
      final next = await _first();
      if (!_stale(generation)) state = AsyncData(next);
      return;
    }
    if (tracksDirty) {
      final wanted = {for (final e in now.entries) e.track.id}.toList();
      final tracks = {
        for (final t in await inChunks(wanted, (c) => (_db.select(_db.tracks)..where((t) => t.id.isIn(c))).get()))
          t.id: t,
      };
      for (final e in now.entries) {
        final t = tracks[e.track.id];
        if (t != null) held[e.play.id] = HistoryEntry(e.play, t);
      }
    }
    for (final e in await _queries.byIds(added)) {
      held[e.play.id] = e;
    }
    if (_stale(generation)) return;
    final entries = [for (final id in ids.keys) ?held[id]];
    final current = state.requireValue;
    state = AsyncData(current._copy(
        entries: entries, loadingMore: current.loadingMore, moreError: current.moreError, matched: matched));
  }
}
