import 'package:codecore/data/repositories/track_trim.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/library_entries.dart';
import '../../../data/sort_spec.dart';

/// How a playlist is shown. `personal` is `playlist_tracks.position`, which a
/// view order never rewrites (D-424).
extension PlaylistOrder on SortSpec {
  /// The saved order; unknown, or not a playlist criterion, is the personal one.
  static SortSpec parse(String? raw) {
    final spec = SortSpec.parse(raw);
    return spec == null || spec.key == SortKey.personal || !ListScreen.tracks.keys.contains(spec.key)
        ? SortSpec.personal
        : spec;
  }

  /// [tracks] (already in personal order) shown in this order; a stable sort,
  /// so equal keys keep their personal order.
  List<Track> apply(List<Track> tracks) {
    if (key == SortKey.personal) return tracks;
    // Same folding as the Library; a missing value (empty text, 0) comes last
    // in both directions.
    Comparable<dynamic>? text(String? v) =>
        v == null || v.trim().isEmpty ? null : sortKeyOfText(v);
    Comparable<dynamic>? number(int? v) => v == null || v == 0 ? null : v;
    final fields = switch (key) {
      SortKey.title => <Comparable<dynamic>? Function(Track)>[(t) => text(t.title)],
      SortKey.artist => [(t) => text(t.artist), (t) => text(t.title)],
      SortKey.album => [
        (t) => text(t.album),
        (t) => number(t.discNumber),
        (t) => number(t.trackNumber),
      ],
      SortKey.year => [(t) => number(t.year)],
      SortKey.added => [(t) => number(t.addedAt)],
      // Never played comes last, as in the Library.
      SortKey.recent => [(t) => t.lastPlayedAt],
      SortKey.plays => [(t) => t.playCount],
      _ => [(t) => number(playedDurationMs(t))],
    };
    // Keys computed once per track, not once per comparison.
    final keys = [
      for (final t in tracks) [for (final f in fields) f(t)],
    ];
    int cmp(int i, int j) {
      for (var k = 0; k < fields.length; k++) {
        final a = keys[i][k], b = keys[j][k];
        if (a == null || b == null) {
          if (a != b) return a == null ? 1 : -1;
          continue;
        }
        final c = a.compareTo(b);
        if (c != 0) return ascending ? c : -c;
      }
      return i.compareTo(j);
    }

    final order = [for (var i = 0; i < tracks.length; i++) i]..sort(cmp);
    return [for (final i in order) tracks[i]];
  }
}
