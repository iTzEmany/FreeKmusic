part of 'activity_log_providers.dart';

/// One line of the Registro: something that ended, and when.
class LogEntry {
  const LogEntry({
    required this.at,
    this.id,
    this.item,
    this.importName,
    this.event,
    this.detail,
    this.correction,
    this.storedKind,
  });

  final DateTime at;

  /// The id of the stored row; null for a line not stored yet.
  final int? id;

  /// A download, an episode, a transfer or a background job that ended.
  final ActivityItem? item;

  /// An import that ended or stopped, with why.
  final String? importName;
  final ImportEventKind? event;

  /// Optional JSON-encodable extras kept with the row (e.g. the song ids of an
  /// enrichment round).
  final Map<String, Object?>? detail;

  /// The stored row of a title/artist correction (D-308), for «Ripristina».
  final ActivityLogRow? correction;

  /// A job that left `running` before its work was done (see [ActivityLogNotifier]).
  bool get stopped => detail?['stopped'] == true || noAnswer;

  /// A completion that stopped for lack of answers.
  bool get noAnswer => detail?['noAnswer'] == true;

  /// An import line still counting (it turns into its ending when it ends).
  bool get progress => detail?['progress'] == true;

  /// Why the file of a correction was not written (a [TagWriteReason] name).
  String? get file => detail?['file'] is String ? detail!['file'] as String : null;

  /// The title and artist a correction replaced, and the ones it put.
  ({String title, String? artist})? get oldIdent => _ident(detail?['old']);
  ({String title, String? artist})? get newIdent => _ident(detail?['new']);

  static ({String title, String? artist})? _ident(Object? m) =>
      m is Map ? (title: '${m['title'] ?? ''}', artist: m['artist'] is String ? m['artist'] as String : null) : null;

  /// The `kind` as stored, kept to tell a line written by a newer app apart.
  final String? storedKind;

  String get kind => storedKind ?? (correction != null ? _correctionKind : item?.kind.name ?? _importKind);

  /// The filter this line belongs to.
  LogArea get area => areaOfKind(kind);

  /// Written by a newer version of the app: shown as such.
  bool get unknownKind => !isKnownLogKind(kind);

  /// A correction that can be put back (the failed file write of «Accetta
  /// tutte» is a correction row without old/new).
  bool get revertible => correction != null && oldIdent != null;

  bool get failed => isLogError(stored: storedFailed, noAnswer: noAnswer);

  /// What the `failed` column holds: the counts in the DB tell «stopped» apart by the detail.
  bool get storedFailed =>
      (item?.failed ?? false) ||
      (correction != null && correction!.failed != 0) ||
      (event != null &&
          event != ImportEventKind.completed &&
          event != ImportEventKind.planned);

  static const _importKind = 'import';
  static const _correctionKind = 'correction';

  LogEntry.fromRow(ActivityLogRow r)
    : id = r.id,
      storedKind = r.kind,
      at = DateTime.fromMillisecondsSinceEpoch(r.at),
      detail = _decode(r.detail),
      correction = r.kind == _correctionKind ? r : null,
      importName = r.kind == _importKind && _decode(r.detail)?['progress'] != true ? r.name : null,
      event = r.kind == _importKind && _decode(r.detail)?['progress'] != true
          ? ImportEventKind.values.asNameMap()[_decode(r.detail)?['event']] ??
                (r.failed != 0 ? ImportEventKind.failing : ImportEventKind.completed)
          : null,
      item = (r.kind == _importKind && _decode(r.detail)?['progress'] != true) || r.kind == _correctionKind
          ? null
          : ActivityItem(
              kind: _kindOf(r.kind),
              key: 'log-${r.id}',
              name: r.name.isEmpty ? null : r.name,
              done: r.done,
              total: r.total,
              running: false,
              failed: r.failed != 0,
            );

  /// An unknown kind (a newer app wrote it) is shown as a plain scan line.
  static ActivityKind _kindOf(String name) {
    final k = ActivityKind.values.asNameMap()[name];
    if (k == null) AppLog.w('unknown activity_log kind $name');
    return k ?? ActivityKind.scan;
  }

  static Map<String, Object?>? _decode(String? s) {
    if (s == null) return null;
    try {
      final j = jsonDecode(s);
      if (j is Map<String, Object?>) return j;
    } on FormatException catch (e, st) {
      AppLog.w('bad activity_log detail', e, st);
    }
    return null;
  }

  Future<int> save(ActivityLogRepository repo) {
    final i = item;
    final d = {if (event != null) 'event': event!.name, ...?detail};
    return repo.add(
      at: at.millisecondsSinceEpoch,
      kind: i?.kind.name ?? _importKind,
      name: i?.name ?? importName ?? '',
      done: i?.done ?? 0,
      total: i?.total ?? 0,
      failed: storedFailed,
      detail: d.isEmpty ? null : jsonEncode(d),
    );
  }
}

/// Whether a line counts as failed: not a completion saved as failed but shown as stopped.
bool isLogError({required bool stored, required bool noAnswer}) => stored && !noAnswer;

/// One row of a day: a line, or the finished downloads of that day in
/// [group] (newest first, [entry] is the first of them).
class LogRow {
  const LogRow(this.entry, [this.group = const []]);

  final LogEntry entry;
  final List<LogEntry> group;
}

class LogDay {
  const LogDay(this.day, this.rows);

  final DateTime day;
  final List<LogRow> rows;
}

bool _doneDownload(LogEntry e) =>
    e.item?.kind == ActivityKind.download && !e.failed;

bool _inArea(LogEntry e, LogArea a) => a == LogArea.all || e.area == a;

/// How many lines each area would show.
Map<LogArea, int> logCounts(List<LogEntry> entries) => {
  for (final a in LogArea.values) a: entries.where((e) => _inArea(e, a)).length,
};

/// What the Registro lists: «Da guardare» first, then the days.
class LogSections {
  const LogSections(this.attention, this.days);

  /// Failed, stopped or with a warning in the last 7 days, never grouped; newest first.
  final List<LogRow> attention;
  final List<LogDay> days;
}

/// [entries] (newest first) and [attention] under [area]. A line in [attention] is not repeated in
/// its day. Two or more finished downloads of one day become one row, where the first sits.
LogSections groupLogSections(List<LogEntry> entries, LogArea area, [List<LogEntry> attention = const []]) {
  final top = {for (final e in attention) e.id ?? e};
  final byDay = <DateTime, List<LogEntry>>{};
  for (final e in entries.where((e) => _inArea(e, area) && !top.contains(e.id ?? e))) {
    byDay.putIfAbsent(DateTime(e.at.year, e.at.month, e.at.day), () => []).add(e);
  }
  return LogSections(
    [for (final e in attention) if (_inArea(e, area)) LogRow(e)],
    [
      for (final d in byDay.entries)
        LogDay(d.key, () {
          final downloads = d.value.where(_doneDownload).toList();
          var placed = false;
          return [
            for (final e in d.value)
              if (downloads.length < 2 || !_doneDownload(e))
                LogRow(e)
              else if (!placed && (placed = true))
                LogRow(e, downloads),
          ];
        }()),
    ],
  );
}

/// The loaded pages of the Registro (newest first) and how many rows exist.
class ActivityLogState {
  const ActivityLogState(this.entries, this.total, [this.dbCounts, this.attention = const []])
      : loaded = true,
        error = null;

  const ActivityLogState._(this.entries, this.total, this.dbCounts, this.attention, this.loaded, this.error);

  /// Before the first read ends: the screen shows a skeleton, not «empty».
  const ActivityLogState.loading() : this._(const [], 0, null, const [], false, null);

  /// False until the first read ends (well or badly).
  final bool loaded;

  /// The last read failed; any later state change clears it.
  final Object? error;

  ActivityLogState copyWith(
          {List<LogEntry>? entries, int? total, List<LogEntry>? attention, bool? loaded, Object? error}) =>
      ActivityLogState._(entries ?? this.entries, total ?? this.total, dbCounts, attention ?? this.attention,
          loaded ?? this.loaded, error);

  final List<LogEntry> entries;
  final int total;

  /// Per area over the whole Registro; without it, over the loaded [entries].
  final Map<LogArea, int>? dbCounts;

  /// The «Da guardare» lines (read from the database, also those beyond the loaded pages).
  final List<LogEntry> attention;

  int get attentionCount => attention.length;

  Map<LogArea, int> get counts => dbCounts ?? logCounts(entries);

  bool get hasMore => entries.length < total;
}

