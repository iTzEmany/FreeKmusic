import 'dart:convert' show jsonEncode;

import '../backup/backup_db_reader.dart' show BackupDbData;
import '../../core/online/credits.dart';
import '../backup/user_data.dart';
import 'track_meta.dart' show kMaxMetaCredits;
import '../repositories/stream_key.dart' show isStreamKey;

/// Longest lyrics, synced lyrics or curiosities text read from another device; a longer one is dropped.
const kMaxTextLength = 100000;

/// Texts sent in one answer of `POST /sync/texts`; the caller asks again after the last track id.
const kTextsPerPage = 200;

/// Cursor of the rows that have only credits or details in `POST /sync/texts`: far above any row id, so the cursor
/// still only grows (a 1.9.0 client stops when `next` does not).
const kCreditsOnlyBase = 1 << 40;

/// Most characters of lyrics and curiosities kept from one sync (the rest is not read): memory is bounded.
const kMaxSyncTextChars = 20000000;

/// Stable key of a track reference: [TrackRef] has no equality.
String refKey(TrackRef r) => jsonEncode(r.toJson());

TrackRef? _ref(Object? j, {required bool stream}) {
  try {
    final r = TrackRef.tryParse(j) ?? (throw const FormatException('malformed track'));
    final key = r.streamKey;
    return (key == null ? true : stream && isStreamKey(key)) ? r : null;
  } on FormatException {
    return null; // a malformed entry is dropped, the rest is read
  }
}

String? _text(Object? v) =>
    v is String && v.trim().isNotEmpty && v.length <= kMaxTextLength ? v : null;

/// Lyrics, curiosities, credits and Deezer details of a library track or of a saved streamed one (a row that is only
/// hearted does not travel). `credits` and `details` are optional keys: a 1.9.0 device ignores them and drops an
/// entry that has only those.
class TextEntry {
  const TextEntry({
    required this.ref,
    this.plain,
    this.synced,
    this.curiosities,
    this.credits = const [],
    this.details,
  });

  final TrackRef ref;
  final String? plain, synced, curiosities;
  final List<TrackCredit> credits;
  final TrackDetails? details;

  Map<String, Object?> toJson() => {
    'ref': ref.toJson(),
    if (plain != null) 'plain': plain,
    if (synced != null) 'synced': synced,
    if (curiosities != null) 'curiosities': curiosities,
    if (credits.isNotEmpty) 'credits': [for (final c in credits.take(kMaxMetaCredits)) c.toJson()],
    if (details != null) 'details': details!.toJson(),
  };

  /// Null for a malformed entry, a streamed track not of the form of a stream key, or one with no text, credit or detail.
  static TextEntry? tryParse(Object? j) {
    if (j is! Map) return null;
    final ref = _ref(j['ref'], stream: true);
    if (ref == null) return null;
    final d = j['details'];
    final details = d is Map ? TrackDetails.fromJson(d) : null;
    final e = TextEntry(
      ref: ref,
      plain: _text(j['plain']),
      synced: _text(j['synced']),
      curiosities: _text(j['curiosities']),
      credits: parseCreditList(j['credits'], max: kMaxMetaCredits),
      details: details != null && details.toJson().values.any((v) => v != null) ? details : null,
    );
    return e.plain == null && e.synced == null && e.curiosities == null && e.credits.isEmpty && e.details == null
        ? null
        : e;
  }
}

/// A listen: the key is the track and the moment (`playedAt`), as in a backup's merge.
class PlayEntry {
  const PlayEntry({
    required this.ref,
    required this.playedAt,
    this.msPlayed = 0,
    this.context,
    this.contextName,
  });

  final TrackRef ref;
  final int playedAt, msPlayed;

  /// `PlayContextKind.index` as the other device wrote it: may be one this version does not know (read as the library).
  final int? context;
  final String? contextName;

  Map<String, Object?> toJson() => {
    'ref': ref.toJson(),
    'playedAt': playedAt,
    'msPlayed': msPlayed,
    if (context != null) 'context': context,
    if (contextName != null) 'contextName': contextName,
  };

  /// Null for a malformed entry or an impossible date (the moment of a listen is never in the future).
  static PlayEntry? tryParse(Object? j) {
    if (j is! Map) return null;
    final ref = _ref(j['ref'], stream: true), at = sanePastDate(j['playedAt']);
    if (ref == null || at == null) return null;
    final ms = j['msPlayed'], ctx = j['context'], name = j['contextName'];
    return PlayEntry(
      ref: ref,
      playedAt: at,
      msPlayed: ms is int && ms >= 0 && ms <= 86400000 ? ms : 0,
      context: ctx is int && ctx >= 0 && ctx < 1000 ? ctx : null,
      contextName: name is String && name.length <= kMaxKeyLength ? name : null,
    );
  }
}

/// The state of «excluded from the statistics» of one library track, with the moment it was last changed (D-1077).
/// Conflict rule: last write wins, a re-admit included; a missing date ([at] 0) is older than any. A device that
/// sends a bare track reference (an older peer) means «excluded, no date»: it never overrides a dated change here.
/// Only tracks of the library are synced: a saved streamed track (kind 2) has no flag on the wire.
class ExcludeEntry {
  const ExcludeEntry({required this.ref, required this.excluded, this.at = 0});

  final TrackRef ref;
  final bool excluded;
  final int at;

  Map<String, Object?> toJson() => {'ref': ref.toJson(), 'excluded': excluded, 'at': at};

  /// Null for a malformed entry, a streamed track, or a re-admit with no date (it says nothing).
  static ExcludeEntry? tryParse(Object? j) {
    if (j is! Map) return null;
    if (!j.containsKey('ref')) {
      final r = _ref(j, stream: false); // an older peer: the bare reference
      return r == null ? null : ExcludeEntry(ref: r, excluded: true);
    }
    final ref = _ref(j['ref'], stream: false);
    if (ref == null) return null;
    final at = sanePastDate(j['at']) ?? 0, excluded = j['excluded'] != false;
    return !excluded && at == 0 ? null : ExcludeEntry(ref: ref, excluded: excluded, at: at);
  }
}

List<ExcludeEntry> parseExcluded(Object? j) => [
  if (j is List) for (final e in j.take(kMaxExcludedTracks)) ?ExcludeEntry.tryParse(e),
];

const kMaxExcludedTracks = 20000;

/// The trim of one library track (R-384) with the moment it was last changed (D-1077 scheme of [ExcludeEntry]):
/// newest wins, a removal (both ends null) included. Entries without a valid date are dropped: they say nothing.
class TrimEntry {
  const TrimEntry({required this.ref, this.startMs, this.endMs, required this.at});

  final TrackRef ref;
  final int? startMs, endMs;
  final int at;

  Map<String, Object?> toJson() => {'ref': ref.toJson(), 'trimStartMs': startMs, 'trimEndMs': endMs, 'at': at};

  static TrimEntry? tryParse(Object? j) {
    if (j is! Map) return null;
    final ref = _ref(j['ref'], stream: false), at = sanePastDate(j['at']);
    final s = j['trimStartMs'], e = j['trimEndMs'];
    if (ref == null || at == null || at <= 0 || (s != null && s is! int) || (e != null && e is! int)) return null;
    return TrimEntry(ref: ref, startMs: s as int?, endMs: e as int?, at: at);
  }
}

List<TrimEntry> parseTrims(Object? j) => [
  if (j is List) for (final e in j.take(kMaxExcludedTracks)) ?TrimEntry.tryParse(e),
];

/// The hand corrections of one song (R-438), library or saved streamed one: the whole group, newest wins, «back to
/// automatic» (no values, only the date) included. A wrong value drops the entry.
class TraitsEntry {
  const TraitsEntry({required this.ref, required this.manual});

  final TrackRef ref;
  final ManualTraits manual;

  Map<String, Object?> toJson() => {'ref': ref.toJson(), ...manualToJson(manual)};

  static TraitsEntry? tryParse(Object? j) {
    if (j is! Map) return null;
    final ref = _ref(j['ref'], stream: true), manual = parseManual(j);
    return ref == null || manual == null ? null : TraitsEntry(ref: ref, manual: manual);
  }
}

List<TraitsEntry> parseTraits(Object? j) => [
  if (j is List) for (final e in j.take(kMaxExcludedTracks)) ?TraitsEntry.tryParse(e),
];

/// What a device sends besides playlists and collections, or what a sync would add here (the plan keeps only the
/// news): lyrics and curiosities and listens. Merged with the rules of a backup's merge: nothing is lost.
class TablesBundle {
  const TablesBundle({
    this.texts = const [],
    this.plays = const [],
    this.excluded = const [],
    this.trims = const [],
    this.traits = const [],
  });

  /// Tracks excluded from or re-admitted to the statistics (v30, D-1047); last write wins ([ExcludeEntry]).
  final List<ExcludeEntry> excluded;

  /// Trims set or removed on a library track, newest wins ([TrimEntry]).
  final List<TrimEntry> trims;

  /// Hand corrections of rhythm, voice and language ([TraitsEntry]).
  final List<TraitsEntry> traits;
  final List<TextEntry> texts;
  final List<PlayEntry> plays;

  bool get isEmpty =>
      texts.isEmpty && plays.isEmpty && excluded.isEmpty && trims.isEmpty && traits.isEmpty;

  /// The listens as the rows of a backup's database, so `mergeTablesData` can merge them.
  BackupDbData toBackupData() {
    final refs = <int, TrackRef>{};
    final ids = <String, int>{}; // one backup id per distinct track
    int refId(TrackRef r) => ids.putIfAbsent(refKey(r), () {
      refs[refs.length] = r;
      return refs.length - 1;
    });
    final rows = <Map<String, Object?>>[];
    for (final p in plays) {
      rows.add({
        'track_id': refId(p.ref),
        'played_at': p.playedAt,
        'ms_played': p.msPlayed,
        'context': p.context,
        'context_name': p.contextName,
      });
    }
    return BackupDbData(
      plays: rows,
      refs: refs,
    );
  }
}
