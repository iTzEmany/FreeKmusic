import 'backup/track_trim_data.dart' show sanePastDate;
import 'db/tables.dart' show kTombstoneMaxFuture;

/// The closed list of song languages (ISO 639-1), the one of the recognition in `traits.rs`.
const kSongLanguages = ['en', 'it', 'es', 'fr', 'de', 'pt', 'ja', 'ko', 'zh', 'ru', 'ar', 'hi'];

/// The hand corrections of a song, replaced as a whole group: the newest [updatedAt] wins.
/// All values null is a real state, «back to automatic».
class ManualTraits {
  const ManualTraits({this.bpm, this.level, this.sung, this.lang, this.lang2, required this.updatedAt});

  final double? bpm;

  /// Intensity level 0-2.
  final int? level;

  /// False = instrumental.
  final bool? sung;
  final String? lang, lang2;

  /// Epoch ms of the last hand change.
  final int updatedAt;

  bool get isEmpty => bpm == null && level == null && sung == null && lang == null && lang2 == null;
}

/// The touched fields of an edit: null = untouched, a record holding null = back to automatic.
typedef ManualEdit = ({(double?,)? bpm, (int?,)? level, (bool?,)? sung, (String?, String?)? langs});

/// A stored date past this was written with the clock ahead: it counts as old, or the song could never change again.
int manualDateLimit(int now) => now + kTombstoneMaxFuture.inMilliseconds;

/// The one validator of values from outside (sheet, backup, sync): null when any value is out of bounds.
/// [updatedAt] follows the rule of the trims: positive, not in the future beyond the tombstones' tolerance.
ManualTraits? checkManual({num? bpm, int? level, bool? sung, String? lang, String? lang2, required int updatedAt}) {
  if (bpm != null && !(bpm >= 30 && bpm <= 300)) return null;
  if (level != null && (level < 0 || level > 2)) return null;
  if (lang != null && !kSongLanguages.contains(lang)) return null;
  if (lang2 != null && (lang == null || lang2 == lang || !kSongLanguages.contains(lang2))) return null;
  if (sanePastDate(updatedAt) == null) return null;
  return ManualTraits(bpm: bpm?.toDouble(), level: level, sung: sung, lang: lang, lang2: lang2, updatedAt: updatedAt);
}
