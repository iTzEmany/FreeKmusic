import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/chunked.dart';

/// The Registro on disk: one row per thing that ended, kept for [keep].
class ActivityLogRepository {
  ActivityLogRepository(this._db);

  static const keep = Duration(days: 30);

  final AppDatabase _db;

  Future<int> add({
    required int at,
    required String kind,
    required String name,
    int done = 0,
    int total = 0,
    bool failed = false,
    String? detail,
  }) => _db
      .into(_db.activityLogRows)
      .insert(
        ActivityLogRowsCompanion.insert(
          at: at,
          kind: kind,
          name: name,
          done: Value(done),
          total: Value(total),
          failed: Value(failed ? 1 : 0),
          detail: Value(detail),
        ),
      );

  /// Rewrites the row [id] (an import line that goes on until its end).
  Future<void> update(int id, {required int at, required int done, required int total, required bool failed, String? detail}) =>
      (_db.update(_db.activityLogRows)..where((r) => r.id.equals(id))).write(ActivityLogRowsCompanion(
        at: Value(at),
        done: Value(done),
        total: Value(total),
        failed: Value(failed ? 1 : 0),
        detail: Value(detail),
      ));

  /// Rewrites only the `detail` of row [id].
  Future<void> setDetail(int id, String detail) =>
      (_db.update(_db.activityLogRows)..where((r) => r.id.equals(id))).write(ActivityLogRowsCompanion(detail: Value(detail)));

  /// The retry of row [id] has its own line: the mark stays for good.
  Future<void> settleRetry(int id) => _db.customUpdate(
        'UPDATE ${_db.activityLogRows.actualTableName} '
        r"SET detail = json_remove(detail, '$.pending') WHERE id = ? AND json_valid(detail)",
        variables: [Variable.withInt(id)],
        updates: {_db.activityLogRows},
        updateKind: UpdateKind.update,
      );

  /// A retry still `pending` never ran to its end: row [id] (cancelled), or every one at start
  /// (the queues live in memory).
  Future<void> releaseRetries({int? id}) => _db.customUpdate(
        'UPDATE ${_db.activityLogRows.actualTableName} '
        r"SET detail = json_remove(detail, '$.retried', '$.retriedAt', '$.pending') "
        r"WHERE CASE WHEN json_valid(detail) THEN json_extract(detail, '$.pending') END = 1"
        '${id == null ? '' : ' AND id = ?'}',
        variables: [if (id != null) Variable.withInt(id)],
        updates: {_db.activityLogRows},
        updateKind: UpdateKind.update,
      );

  /// The lines to look at since [sinceMs], newest first: failed, stopped, unanswered or with songs
  /// not found; never a retried one or a running count. Keep in step with `outcomeOf`.
  Future<List<ActivityLogRow>> attention({required int sinceMs}) => (_db.select(_db.activityLogRows)
        ..where((r) => r.at.isBiggerOrEqualValue(sinceMs) & const CustomExpression<bool>(
              "CASE WHEN json_valid(detail) THEN json_extract(detail, '\$.retried') IS NOT 1 "
              "AND json_extract(detail, '\$.progress') IS NOT 1 "
              "AND (failed <> 0 OR json_extract(detail, '\$.stopped') IS 1 OR json_extract(detail, '\$.noAnswer') IS 1 "
              "OR (kind = 'enrich' AND COALESCE(json_extract(detail, '\$.notFound'), 0) > 0)) "
              'ELSE failed <> 0 END',
            ))
        ..orderBy([(r) => OrderingTerm.desc(r.at), (r) => OrderingTerm.desc(r.id)]))
      .get();

  /// The newest line of [kind].
  Future<ActivityLogRow?> lastOfKind(String kind) => (_db.select(_db.activityLogRows)
        ..where((r) => r.kind.equals(kind))
        ..orderBy([(r) => OrderingTerm.desc(r.at), (r) => OrderingTerm.desc(r.id)])
        ..limit(1))
      .getSingleOrNull();

  /// The import line whose detail carries [key] (null = none yet).
  Future<int?> idOfImport(String key) async {
    final r = await (_db.select(_db.activityLogRows)
          ..where((r) => r.kind.equals('import') & r.detail.like('%"key":"$key"%'))
          ..limit(1))
        .getSingleOrNull();
    return r?.id;
  }

  /// Drops the progress line of import [key] (an import that was cancelled or deleted).
  Future<void> dropImportProgress(String key) => (_db.delete(_db.activityLogRows)
        ..where((r) => r.kind.equals('import') & r.detail.like('%"progress":true%"key":"$key"%')))
      .go();

  /// Newest first. With [before] (the last row seen) only the older ones come,
  /// so rows added meanwhile do not shift the page.
  Future<List<ActivityLogRow>> page({required int limit, ({int at, int id})? before}) =>
      (_db.select(_db.activityLogRows)
            ..where((r) => before == null
                ? const Constant(true)
                : r.at.isSmallerThanValue(before.at) | (r.at.equals(before.at) & r.id.isSmallerThanValue(before.id)))
            ..orderBy([
              (r) => OrderingTerm.desc(r.at),
              (r) => OrderingTerm.desc(r.id),
            ])
            ..limit(limit))
          .get();

  /// The rows added after row [id] (a bigger id), newest first.
  Future<List<ActivityLogRow>> newerThan(int id) =>
      (_db.select(_db.activityLogRows)
            ..where((r) => r.id.isBiggerThanValue(id))
            ..orderBy([(r) => OrderingTerm.desc(r.at), (r) => OrderingTerm.desc(r.id)]))
          .get();

  /// The rows with these [ids], [chunk] at a time (SQLite caps the variables of a query).
  Future<List<ActivityLogRow>> byIds(List<int> ids, {int chunk = 500}) async {
    return inChunks(ids, (part) => (_db.select(_db.activityLogRows)..where((r) => r.id.isIn(part))).get(), chunk);
  }

  /// Fires when the table changes (a row added, dropped or cleared).
  Stream<void> changes() => _db.tableUpdates(TableUpdateQuery.onTable(_db.activityLogRows));

  Future<int> count() async {
    final n = _db.activityLogRows.id.count();
    final q = _db.selectOnly(_db.activityLogRows)..addColumns([n]);
    return (await q.getSingle()).read(n) ?? 0;
  }

  /// How many rows there are per kind, outcome and «nobody answered» (the
  /// detail of a stopped completion), for the counts of the Registro filters.
  Future<List<({String kind, bool failed, bool noAnswer, int n})>> countsByKind() async {
    final rows = await _db.customSelect(
      'SELECT kind, failed, COALESCE(CASE WHEN json_valid(detail) THEN json_extract(detail, \'\$.noAnswer\') END = 1, 0) AS na, COUNT(*) AS n '
      'FROM ${_db.activityLogRows.actualTableName} GROUP BY kind, failed, na',
      readsFrom: {_db.activityLogRows},
    ).get();
    return [
      for (final r in rows)
        (
          kind: r.read<String>('kind'),
          failed: r.read<int>('failed') != 0,
          noAnswer: r.read<int>('na') != 0,
          n: r.read<int>('n'),
        ),
    ];
  }

  /// Drops the rows older than [keep] (run at start).
  Future<int> prune(int nowMs) => (_db.delete(
    _db.activityLogRows,
  )..where((r) => r.at.isSmallerThanValue(nowMs - keep.inMilliseconds))).go();

  Future<void> clear() => _db.delete(_db.activityLogRows).go();
}
