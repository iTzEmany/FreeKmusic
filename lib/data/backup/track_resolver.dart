import '../../core/text/song_key.dart';
import '../../core/import_row.dart';
import 'user_data.dart';
import '../../core/artist_key.dart';

/// Finds the local track a backup reference points to. A wrong match is worse
/// than none, so ties resolve to null.
class TrackResolver {
  TrackResolver(
    Iterable<LibraryEntryLite> library,
    Map<int, String> relPathById, {
    Map<int, String> sha256ById = const {},
    this.caseInsensitive = false,
    this.gone = const {},
  }) {
    for (final t in library) {
      final rel = relPathById[t.id];
      if (rel != null) {
        (_byRelPath[_pathKey(rel)] ??= []).add(t.id);
        (_byFileName[_pathKey(rel.split('/').last)] ??= []).add(t);
      }
      final sha = sha256ById[t.id];
      if (sha != null) (_bySha[sha] ??= []).add(t.id);
      (_byTitle['${songKey(t.title)}|${artistKey(t.artist)}'] ??= []).add(
        t,
      );
    }
  }

  /// Windows paths ignore case; set when the backup or this device is Windows.
  final bool caseInsensitive;

  /// Hidden songs and songs without their file: [equalCopies] takes one only when there is nothing else.
  final Set<int> gone;
  final Map<String, List<int>> _byRelPath = {};
  final Map<String, List<LibraryEntryLite>> _byFileName = {};
  final Map<String, List<int>> _bySha = {};
  final Map<String, List<LibraryEntryLite>> _byTitle = {};

  static const durationToleranceMs = 2000;

  String _pathKey(String p) {
    final s = p.replaceAll(r'\', '/');
    return caseInsensitive ? s.toLowerCase() : s;
  }

  int? resolve(TrackRef r) {
    final byPath = r.relPath == null ? null : _byRelPath[_pathKey(r.relPath!)];
    if (byPath != null && byPath.length == 1) return byPath.single;

    final byMeta = _byMetadata(r);
    if (byMeta != null) return byMeta;

    final sha = r.sha256 == null ? null : _bySha[r.sha256!];
    if (sha != null && sha.length == 1) return sha.single;

    return _byFileNameOnly(r);
  }

  /// A file received from another device has no tags, so its title is the
  /// file name and the metadata of the sender does not match; the name and a
  /// close duration still identify it. Ambiguous names resolve to null.
  int? _byFileNameOnly(TrackRef r) {
    final rel = r.relPath;
    if (rel == null) return null;
    final c = _byFileName[_pathKey(rel.replaceAll(r'\', '/').split('/').last)];
    if (c == null) return null;
    final close = [
      for (final t in c)
        if (r.durationMs <= 0 ||
            t.durationMs <= 0 ||
            (t.durationMs - r.durationMs).abs() <= durationToleranceMs)
          t.id,
    ];
    return close.length == 1 ? close.single : null;
  }

  /// For the playlist sync only, when [resolve] found nothing: the copies of the song that are all equally
  /// close (ids, lowest first). [sure]: all of one known length, so any of them will do. Not sure: a length is
  /// unknown, so none may be chosen anew (and none is missing). Null: the song is not here.
  ({List<int> ids, bool sure})? equalCopies(TrackRef r) {
    final all = _closest(r);
    if (all.length < 2) return null;
    final here = [for (final t in all) if (!gone.contains(t.id)) t];
    if (here.length == 1) return (ids: [here.single.id], sure: true);
    final best = here.isEmpty ? all : here;
    final sure = r.durationMs > 0 && best.every((t) => t.durationMs > 0);
    if (sure && best.any((t) => t.durationMs != best.first.durationMs)) return null;
    return (ids: [for (final t in best) t.id]..sort(), sure: sure);
  }

  int? _byMetadata(TrackRef r) {
    final best = _closest(r);
    return best.length == 1 ? best.single.id : null;
  }

  /// Same title and artist, within tolerance, all at the smallest distance in length (unknown counts as none).
  List<LibraryEntryLite> _closest(TrackRef r) {
    var best = durationToleranceMs + 1;
    final out = <LibraryEntryLite>[];
    for (final t in _byTitle['${songKey(r.title)}|${artistKey(r.artist)}'] ?? const <LibraryEntryLite>[]) {
      final known = r.durationMs > 0 && t.durationMs > 0;
      final d = known ? (t.durationMs - r.durationMs).abs() : 0;
      if (d > durationToleranceMs || d > best) continue;
      if (d < best) out.clear();
      best = d;
      out.add(t);
    }
    return out;
  }
}
