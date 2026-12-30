import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/daylist/daylist_filters.dart' show SongSound;
import '../../core/clock.dart';
import '../../core/fire_and_log.dart';
import '../db/app_database.dart';
import '../manual_traits.dart';
import 'enrich_filter_queries.dart';
import 'track_kinds.dart';

/// Bump when `measure` gives different numbers: every song is measured again.
const kMeasureVersion = 1;

/// Bump when the language recognition changes: every text is read again.
const kTextVersion = 1;

/// `text_version` of a row handed out by [TrackTraitsRepository.staleTexts].
const _inFlight = -1;

/// A song to measure, with the size and date its file had when asked.
typedef PendingMeasure = ({int id, String path, int sizeBytes, int mtimeMs});

/// [total] = library songs in a measurable format, [done] = those with nothing left to do ([unreadable] included).
typedef MeasureProgress = ({int done, int total, int unsupported, int unreadable});

/// Where an effective value comes from.
enum TraitSource { manual, measured, deezer, lyrics, flag }

/// The effective values of a song; null (empty [langs]) = unknown.
class TrackTraits {
  const TrackTraits({
    this.bpm,
    this.bpmSource,
    this.level,
    this.levelSource,
    this.sung,
    this.voiceSource,
    this.langs = const [],
    this.langsSource,
  });

  final double? bpm;
  final TraitSource? bpmSource;

  /// Intensity level: 0, 1 or 2, a third of the measured library each.
  final int? level;
  final TraitSource? levelSource;

  /// False = instrumental.
  final bool? sung;
  final TraitSource? voiceSource;

  /// ISO 639-1, main first.
  final List<String> langs;
  final TraitSource? langsSource;
}

/// A song of the library with its file on this device; [a] is the alias of `tracks`.
String _librarySongSql(String a) =>
    '${libraryRowSql(a, LibraryFilter.device)} AND $a.missing = 0 AND $a.ignored = 0 AND $a.hidden_by_folder = 0';

/// The SQL of `Fingerprinter.supports` (same decoder): a test keeps the two in step.
const _measurableSql = "(t.path NOT LIKE '%.opus' AND t.path NOT LIKE '%.webm')";

/// The songs a correction can be written on: library and streamed ones, never episodes.
const _correctableSql = 't.kind IN ($kMusicKind, $kStreamKind)';

/// Needs a `LEFT JOIN track_traits r`. NULL-safe: no row, or a row made by the text part only, is stale.
/// `mtime_ms = 0` = unknown until the next scan («Svuota cache copertine»): not compared then.
const _staleMeasureSql =
    '(r.measured_size IS NOT t.size_bytes OR (t.mtime_ms <> 0 AND r.measured_mtime IS NOT t.mtime_ms) '
    'OR COALESCE(r.measure_version, 0) < $kMeasureVersion)';

String _hasTextSql(String a) => "(COALESCE($a.lyrics_plain, '') <> '' OR COALESCE($a.lyrics_synced, '') <> '')";

/// The level of `r.intensity` against the measured library songs, computed at every read, never saved: with n of
/// them sorted and k = max(n / 3, 1), up to item k - 1 is low, from item n - k up is high; NULL with none.
String _levelSql() {
  final from = 'FROM track_traits m JOIN tracks s ON s.id = m.track_id '
      'WHERE m.intensity IS NOT NULL AND ${_librarySongSql('s')}';
  String item(String offset) => '(SELECT m.intensity $from ORDER BY m.intensity LIMIT 1 OFFSET (SELECT $offset $from))';
  final low = item('MAX(COUNT(*) / 3, 1) - 1');
  final high = item('COUNT(*) - MAX(COUNT(*) / 3, 1)');
  return 'CASE WHEN r.intensity IS NULL THEN NULL WHEN r.intensity <= $low THEN 0 '
      'WHEN r.intensity >= $high THEN 2 WHEN $low IS NOT NULL THEN 1 END';
}

/// The tables [traitsSql] reads, with the aliases it expects.
const traitsFromSql =
    'tracks t LEFT JOIN track_traits r ON r.track_id = t.id LEFT JOIN track_enrich e ON e.track_id = t.id';

/// The effective values as SQL over [traitsFromSql]: the one place with precedence (hand, then measure, then
/// Deezer), voice and levels. `voice` is 0 instrumental, 1 sung; a hand `lang` replaces the whole pair.
final traitsSql = (
  bpm: "COALESCE(r.my_bpm, r.bpm, ${bpmSql()})",
  level: 'COALESCE(r.my_level, ${_levelSql()})',
  voice: 'COALESCE(r.my_voice, CASE WHEN ${_hasTextSql('t')} THEN 1 WHEN e.instrumental = 1 THEN 0 END)',
  lang: 'CASE WHEN r.my_lang IS NULL THEN r.lang ELSE r.my_lang END',
  lang2: 'CASE WHEN r.my_lang IS NULL THEN r.lang2 ELSE r.my_lang2 END',
);

/// `track_traits` (v34): what to measure and read, the writes of the two automatic groups, the effective values.
class TrackTraitsRepository {
  TrackTraitsRepository(this._db);

  final AppDatabase _db;

  /// While writes keep coming the watched values are read once in this time.
  static const _refresh = Duration(seconds: 1);

  static final _pendingFrom = 'FROM tracks t LEFT JOIN track_traits r ON r.track_id = t.id '
      'WHERE ${_librarySongSql('t')} AND $_measurableSql '
      // Size 0 too = the scan could not read the file: tried once, so that it is listed as unreadable.
      'AND (t.mtime_ms <> 0 OR t.size_bytes = 0) AND $_staleMeasureSql';

  Future<int> pendingCount() async =>
      (await _db.customSelect('SELECT COUNT(*) AS n $_pendingFrom').getSingle()).read<int>('n');

  /// The first [limit] songs to measure that are not in [skip].
  Future<List<PendingMeasure>> pendingSongs({int limit = 50, Set<int> skip = const {}}) async {
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.path, t.size_bytes, t.mtime_ms $_pendingFrom '
          // One variable whatever the size of [skip].
          'AND t.id NOT IN (SELECT value FROM json_each(?1)) ORDER BY t.id LIMIT ?2',
          variables: [Variable<String>(jsonEncode([...skip])), Variable<int>(limit)],
        )
        .get();
    return [
      for (final r in rows)
        (
          id: r.read<int>('id'),
          path: r.read<String>('path'),
          sizeBytes: r.read<int>('size_bytes'),
          mtimeMs: r.read<int>('mtime_ms'),
        ),
    ];
  }

  /// [query] now, then after the writes of [tables], at most once every [_refresh]; the last write is always read.
  Stream<T> _watchSlowly<T>(Future<T> Function() query, List<ResultSetImplementation> tables) {
    late final StreamController<T> out;
    StreamSubscription<Object?>? writes;
    Timer? cooling;
    var dirty = false;

    Future<void> read() async {
      cooling = Timer(_refresh, () {
        cooling = null;
        if (!dirty) return;
        dirty = false;
        fireAndLog(read(), 'traits watch');
      });
      try {
        final value = await query();
        if (!out.isClosed && out.hasListener) out.add(value);
      } on Object catch (e, st) {
        if (!out.isClosed && out.hasListener) out.addError(e, st);
      }
    }

    out = StreamController<T>(
      onListen: () {
        writes = _db.tableUpdates(TableUpdateQuery.onAllTables(tables)).listen((_) {
          if (cooling != null) {
            dirty = true;
          } else {
            fireAndLog(read(), 'traits watch');
          }
        });
        fireAndLog(read(), 'traits watch');
      },
      onCancel: () async {
        cooling?.cancel();
        await writes?.cancel();
      },
    );
    return out.stream;
  }

  Future<void> saveMeasure(PendingMeasure t, {required double? bpm, required double intensity}) =>
      _saveMeasure(t, bpm, intensity, null);

  /// Not retried until the file changes.
  Future<void> saveMeasureError(PendingMeasure t, String error) => _saveMeasure(t, null, null, error);

  Future<void> _saveMeasure(PendingMeasure t, double? bpm, double? intensity, String? error) => _db.customInsert(
    'INSERT INTO track_traits (track_id, bpm, intensity, measured_size, measured_mtime, measure_version, measure_error) '
    'SELECT ?1, ?2, ?3, ?4, ?5, $kMeasureVersion, ?6 WHERE EXISTS (SELECT 1 FROM tracks WHERE id = ?1) '
    'ON CONFLICT(track_id) DO UPDATE SET bpm = excluded.bpm, intensity = excluded.intensity, '
    'measured_size = excluded.measured_size, measured_mtime = excluded.measured_mtime, '
    'measure_version = excluded.measure_version, measure_error = excluded.measure_error',
    variables: [
      Variable<int>(t.id),
      Variable<double>(bpm),
      Variable<double>(intensity),
      Variable<int>(t.sizeBytes),
      Variable<int>(t.mtimeMs),
      Variable<String>(error),
    ],
    updates: {_db.trackTraitsTable},
  );

  /// The tags of [path] were rewritten: a measure of the old file is now one of the new. Call before updating
  /// `tracks`; a measure that was already stale stays stale.
  Future<void> restamp(String path, {required int sizeBytes, required int mtimeMs}) => _db.customUpdate(
    'UPDATE track_traits SET measured_size = ?2, measured_mtime = ?3 '
    // Both lookups by key: `tracks.path` and the primary key.
    'WHERE track_id IN (SELECT id FROM tracks WHERE path = ?1) '
    'AND measured_size = (SELECT size_bytes FROM tracks WHERE id = track_traits.track_id) '
    'AND measured_mtime = (SELECT CASE WHEN mtime_ms = 0 THEN track_traits.measured_mtime ELSE mtime_ms END '
    'FROM tracks WHERE id = track_traits.track_id)',
    variables: [Variable<String>(path), Variable<int>(sizeBytes), Variable<int>(mtimeMs)],
    updates: {_db.trackTraitsTable},
    updateKind: UpdateKind.update,
  );

  /// The effective values of every library song, in one statement: the level bounds in [traitsSql] do not depend
  /// on the row, so SQLite works them out once.
  Future<Map<int, SongSound>> allSounds() async {
    final rows = await _db
        .customSelect(
          'SELECT t.id, t.year, ${traitsSql.bpm} AS bpm, ${traitsSql.level} AS level, ${traitsSql.voice} AS voice, '
          '${traitsSql.lang} AS lang, ${traitsSql.lang2} AS lang2 FROM $traitsFromSql '
          'WHERE ${libraryRowSql('t')} AND t.missing = 0 AND t.ignored = 0',
        )
        .get();
    return {
      for (final r in rows)
        r.read<int>('id'): (
          bpm: r.readNullable<double>('bpm'),
          level: r.readNullable<int>('level'),
          year: r.readNullable<int>('year'),
          sung: switch (r.readNullable<int>('voice')) {
            null => null,
            final v => v == 1,
          },
          langs: [?r.readNullable<String>('lang'), ?r.readNullable<String>('lang2')],
        ),
    };
  }

  Stream<MeasureProgress> watchProgress() => _watchSlowly(() async {
    final r = await _db
        .customSelect(
          'SELECT COUNT(CASE WHEN $_measurableSql THEN 1 END) AS total, '
          'COUNT(CASE WHEN $_measurableSql AND NOT $_staleMeasureSql THEN 1 END) AS done, '
          'COUNT(CASE WHEN NOT $_measurableSql THEN 1 END) AS unsupported, '
          'COUNT(CASE WHEN $_measurableSql AND NOT $_staleMeasureSql AND r.measure_error IS NOT NULL THEN 1 END) '
          'AS unreadable FROM tracks t LEFT JOIN track_traits r ON r.track_id = t.id WHERE ${_librarySongSql('t')}',
        )
        .getSingle();
    return (
      done: r.read<int>('done'),
      total: r.read<int>('total'),
      unsupported: r.read<int>('unsupported'),
      unreadable: r.read<int>('unreadable'),
    );
  }, [_db.tracks, _db.trackTraitsTable]);

  /// The texts whose languages are to compute (empty = removed). Each row is marked, so that a text changed
  /// before [saveLanguages] loses the mark (the trigger) and stays stale.
  Future<List<({int id, String text})>> staleTexts({int block = 200}) => _db.transaction(() async {
    final rows = await _db
        .customSelect(
          "SELECT t.id, COALESCE(NULLIF(t.lyrics_plain, ''), t.lyrics_synced, '') AS text "
          'FROM tracks t LEFT JOIN track_traits r ON r.track_id = t.id '
          'WHERE (r.track_id IS NULL AND ${_hasTextSql('t')}) OR r.text_version < $kTextVersion '
          'ORDER BY t.id LIMIT ?1',
          variables: [Variable<int>(block)],
        )
        .get();
    final out = [for (final r in rows) (id: r.read<int>('id'), text: r.read<String>('text'))];
    for (final t in out) {
      await _db.customInsert(
        'INSERT INTO track_traits (track_id, text_version) VALUES (?1, $_inFlight) '
        'ON CONFLICT(track_id) DO UPDATE SET text_version = $_inFlight',
        variables: [Variable<int>(t.id)],
        updates: {_db.trackTraitsTable},
      );
    }
    return out;
  });

  /// Results for ids returned by [staleTexts].
  Future<void> saveLanguages(Map<int, ({String? main, String? second})> langs) => _db.transaction(() async {
    for (final MapEntry(key: id, value: l) in langs.entries) {
      await _db.customUpdate(
        'UPDATE track_traits SET lang = ?2, lang2 = ?3, text_version = $kTextVersion '
        'WHERE track_id = ?1 AND text_version = $_inFlight',
        variables: [Variable<int>(id), Variable<String>(l.main), Variable<String>(l.second)],
        updates: {_db.trackTraitsTable},
        updateKind: UpdateKind.update,
      );
    }
  });

  Stream<TrackTraits> watchTraits(int trackId) => _watchSlowly(
    () => _db.customSelect(
        'SELECT ${traitsSql.bpm} AS bpm, r.my_bpm, r.bpm AS measured_bpm, ${traitsSql.level} AS level, r.my_level, '
        '${traitsSql.voice} AS voice, r.my_voice, ${_hasTextSql('t')} AS has_text, '
        '${traitsSql.lang} AS lang, ${traitsSql.lang2} AS lang2, r.my_lang FROM $traitsFromSql WHERE t.id = ?1',
        variables: [Variable<int>(trackId)],
      ).getSingleOrNull(),
    [_db.tracks, _db.trackTraitsTable, _db.trackEnrich],
  ).map((r) {
        if (r == null) return const TrackTraits();
        final bpm = r.readNullable<double>('bpm');
        final level = r.readNullable<int>('level');
        final voice = r.readNullable<int>('voice');
        final langs = [?r.readNullable<String>('lang'), ?r.readNullable<String>('lang2')];
        return TrackTraits(
          bpm: bpm,
          bpmSource: bpm == null
              ? null
              : r.data['my_bpm'] != null
              ? TraitSource.manual
              : r.data['measured_bpm'] != null
              ? TraitSource.measured
              : TraitSource.deezer,
          level: level,
          levelSource: level == null ? null : (r.data['my_level'] != null ? TraitSource.manual : TraitSource.measured),
          sung: voice == null ? null : voice == 1,
          voiceSource: voice == null
              ? null
              : r.data['my_voice'] != null
              ? TraitSource.manual
              : r.read<bool>('has_text')
              ? TraitSource.lyrics
              : TraitSource.flag,
          langs: langs,
          langsSource: langs.isEmpty ? null : (r.data['my_lang'] != null ? TraitSource.manual : TraitSource.lyrics),
        );
      });

  /// Writes the touched columns of [edit] and `my_updated_at` on the songs among [trackIds] (episodes are left
  /// out), creating the missing rows. One statement for any number of songs. Throws on an invalid value.
  Future<void> editManual(Iterable<int> trackIds, ManualEdit edit, {required int now}) async {
    final (:bpm, :level, :sung, :langs) = edit;
    if (checkManual(bpm: bpm?.$1, level: level?.$1, lang: langs?.$1, lang2: langs?.$2, updatedAt: 1) == null) {
      throw ArgumentError.value(edit, 'edit');
    }
    final touched = <String, Variable>{
      if (bpm != null) 'my_bpm': Variable<double>(bpm.$1),
      if (level != null) 'my_level': Variable<int>(level.$1),
      if (sung != null) 'my_voice': Variable<int>(switch (sung.$1) { null => null, final v => v ? 1 : 0 }),
      if (langs != null) ...{'my_lang': Variable<String>(langs.$1), 'my_lang2': Variable<String>(langs.$2)},
    };
    if (touched.isEmpty) return;
    await _db.customUpdate(
      'INSERT INTO track_traits (track_id, my_updated_at, ${touched.keys.join(', ')}) '
      'SELECT t.id, ?, ${List.filled(touched.length, '?').join(', ')} FROM tracks t '
      'WHERE $_correctableSql AND t.id IN (SELECT value FROM json_each(?)) '
      'ON CONFLICT(track_id) DO UPDATE SET ${[for (final c in touched.keys) '$c = excluded.$c'].join(', ')}, '
      // A date from a device whose clock is ahead must not make this newer edit look older.
      'my_updated_at = CASE WHEN track_traits.my_updated_at > ? THEN excluded.my_updated_at '
      'ELSE MAX(excluded.my_updated_at, COALESCE(track_traits.my_updated_at + 1, 0)) END',
      variables: [
        Variable<int>(now),
        ...touched.values,
        Variable<String>(jsonEncode([...trackIds])),
        Variable<int>(manualDateLimit(now)),
      ],
      updates: {_db.trackTraitsTable},
    );
  }

  /// The corrections of [ids] (all songs when null); a song never corrected has no entry.
  Future<Map<int, ManualTraits>> manualTraits([Iterable<int>? ids]) async {
    final rows = await _db
        .customSelect(
          'SELECT track_id, my_bpm, my_level, my_voice, my_lang, my_lang2, my_updated_at FROM track_traits '
          'WHERE my_updated_at IS NOT NULL'
          '${ids == null ? '' : ' AND track_id IN (SELECT value FROM json_each(?1))'}',
          variables: [if (ids != null) Variable<String>(jsonEncode([...ids]))],
        )
        .get();
    return {
      for (final r in rows)
        r.read<int>('track_id'): ManualTraits(
          bpm: r.readNullable<double>('my_bpm'),
          level: r.readNullable<int>('my_level'),
          sung: switch (r.readNullable<int>('my_voice')) {
            null => null,
            final v => v == 1,
          },
          lang: r.readNullable<String>('my_lang'),
          lang2: r.readNullable<String>('my_lang2'),
          updatedAt: r.read<int>('my_updated_at'),
        ),
    };
  }

  /// Replaces the whole correction of [trackId] when [m] is newer than the stored one, or the stored date is past
  /// [manualDateLimit] of [now]. True when written.
  Future<bool> applyManual(int trackId, ManualTraits m, {int? now}) async =>
      await _db.customUpdate(
        'INSERT INTO track_traits (track_id, my_bpm, my_level, my_voice, my_lang, my_lang2, my_updated_at) '
        'SELECT t.id, ?2, ?3, ?4, ?5, ?6, ?7 FROM tracks t WHERE t.id = ?1 AND $_correctableSql '
        'ON CONFLICT(track_id) DO UPDATE SET my_bpm = excluded.my_bpm, my_level = excluded.my_level, '
        'my_voice = excluded.my_voice, my_lang = excluded.my_lang, my_lang2 = excluded.my_lang2, '
        'my_updated_at = excluded.my_updated_at '
        'WHERE track_traits.my_updated_at IS NULL OR track_traits.my_updated_at < excluded.my_updated_at '
        'OR track_traits.my_updated_at > ?8',
        variables: [
          Variable<int>(trackId),
          Variable<double>(m.bpm),
          Variable<int>(m.level),
          Variable<int>(switch (m.sung) { null => null, final v => v ? 1 : 0 }),
          Variable<String>(m.lang),
          Variable<String>(m.lang2),
          Variable<int>(m.updatedAt),
          Variable<int>(manualDateLimit(now ?? nowMs())),
        ],
        updates: {_db.trackTraitsTable},
      ) >
      0;

  /// The correction of [from] goes to [to] when newer; [from] keeps its own (a merged copy can be restored).
  /// The measure never moves: it belongs to the file.
  Future<void> followManual({required int from, required int to}) async {
    final m = (await manualTraits([from]))[from];
    if (m != null) await applyManual(to, m);
  }
}
