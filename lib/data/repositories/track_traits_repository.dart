import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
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

/// Needs a `LEFT JOIN track_traits r`. NULL-safe: no row, or a row made by the text part only, is stale.
const _staleMeasureSql =
    '(r.measured_size IS NOT t.size_bytes OR r.measured_mtime IS NOT t.mtime_ms '
    'OR COALESCE(r.measure_version, 0) < $kMeasureVersion)';

String _hasTextSql(String a) => "(COALESCE($a.lyrics_plain, '') <> '' OR COALESCE($a.lyrics_synced, '') <> '')";

/// The intensity [third] thirds up the measured library songs: a level bound, computed at every read, never saved.
String _boundSql(int third) {
  final from = 'FROM track_traits m JOIN tracks s ON s.id = m.track_id '
      'WHERE m.intensity IS NOT NULL AND ${_librarySongSql('s')}';
  return '(SELECT m.intensity $from ORDER BY m.intensity LIMIT 1 OFFSET (SELECT COUNT(*) $from) * $third / 3)';
}

/// The tables [traitsSql] reads, with the aliases it expects.
const traitsFromSql =
    'tracks t LEFT JOIN track_traits r ON r.track_id = t.id LEFT JOIN track_enrich e ON e.track_id = t.id';

/// The effective values as SQL over [traitsFromSql]: the one place with precedence (hand, then measure, then
/// Deezer), voice and levels. `voice` is 0 instrumental, 1 sung; a hand `lang` replaces the whole pair.
final traitsSql = (
  bpm: "COALESCE(r.my_bpm, r.bpm, ${bpmSql()})",
  level: 'COALESCE(r.my_level, CASE WHEN r.intensity IS NULL THEN NULL '
      'WHEN r.intensity < ${_boundSql(1)} THEN 0 WHEN r.intensity < ${_boundSql(2)} THEN 1 ELSE 2 END)',
  voice: 'COALESCE(r.my_voice, CASE WHEN ${_hasTextSql('t')} THEN 1 WHEN e.instrumental = 1 THEN 0 END)',
  lang: 'CASE WHEN r.my_lang IS NULL THEN r.lang ELSE r.my_lang END',
  lang2: 'CASE WHEN r.my_lang IS NULL THEN r.lang2 ELSE r.my_lang2 END',
);

/// `track_traits` (v34): what to measure and read, the writes of the two automatic groups, the effective values.
class TrackTraitsRepository {
  TrackTraitsRepository(this._db);

  final AppDatabase _db;

  static final _pendingFrom = 'FROM tracks t LEFT JOIN track_traits r ON r.track_id = t.id '
      'WHERE ${_librarySongSql('t')} AND $_measurableSql AND $_staleMeasureSql';

  Future<int> pendingCount() async =>
      (await _db.customSelect('SELECT COUNT(*) AS n $_pendingFrom').getSingle()).read<int>('n');

  /// The first song to measure that is not in [skip].
  Future<PendingMeasure?> nextPending({Set<int> skip = const {}}) async {
    final r = await _db
        .customSelect(
          'SELECT t.id, t.path, t.size_bytes, t.mtime_ms $_pendingFrom '
          // One variable whatever the size of [skip].
          'AND t.id NOT IN (SELECT value FROM json_each(?1)) ORDER BY t.id LIMIT 1',
          variables: [Variable<String>(jsonEncode([...skip]))],
        )
        .getSingleOrNull();
    if (r == null) return null;
    return (
      id: r.read<int>('id'),
      path: r.read<String>('path'),
      sizeBytes: r.read<int>('size_bytes'),
      mtimeMs: r.read<int>('mtime_ms'),
    );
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
    'UPDATE track_traits SET measured_size = ?2, measured_mtime = ?3 WHERE EXISTS (SELECT 1 FROM tracks t '
    'WHERE t.id = track_traits.track_id AND t.path = ?1 AND t.size_bytes = track_traits.measured_size '
    'AND t.mtime_ms = track_traits.measured_mtime)',
    variables: [Variable<String>(path), Variable<int>(sizeBytes), Variable<int>(mtimeMs)],
    updates: {_db.trackTraitsTable},
    updateKind: UpdateKind.update,
  );

  Stream<MeasureProgress> watchProgress() => _db
      .customSelect(
        'SELECT COUNT(CASE WHEN $_measurableSql THEN 1 END) AS total, '
        'COUNT(CASE WHEN $_measurableSql AND NOT $_staleMeasureSql THEN 1 END) AS done, '
        'COUNT(CASE WHEN NOT $_measurableSql THEN 1 END) AS unsupported, '
        'COUNT(CASE WHEN $_measurableSql AND NOT $_staleMeasureSql AND r.measure_error IS NOT NULL THEN 1 END) '
        'AS unreadable FROM tracks t LEFT JOIN track_traits r ON r.track_id = t.id WHERE ${_librarySongSql('t')}',
        readsFrom: {_db.tracks, _db.trackTraitsTable},
      )
      .watchSingle()
      .map(
        (r) => (
          done: r.read<int>('done'),
          total: r.read<int>('total'),
          unsupported: r.read<int>('unsupported'),
          unreadable: r.read<int>('unreadable'),
        ),
      );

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

  Stream<TrackTraits> watchTraits(int trackId) => _db
      .customSelect(
        'SELECT ${traitsSql.bpm} AS bpm, r.my_bpm, r.bpm AS measured_bpm, ${traitsSql.level} AS level, r.my_level, '
        '${traitsSql.voice} AS voice, r.my_voice, ${_hasTextSql('t')} AS has_text, '
        '${traitsSql.lang} AS lang, ${traitsSql.lang2} AS lang2, r.my_lang FROM $traitsFromSql WHERE t.id = ?1',
        variables: [Variable<int>(trackId)],
        readsFrom: {_db.tracks, _db.trackTraitsTable, _db.trackEnrich},
      )
      .watchSingleOrNull()
      .map((r) {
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
}
