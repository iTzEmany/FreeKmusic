import '../../core/app_log.dart';
import '../../core/clock.dart';
import '../manual_traits.dart';
import 'track_trim_data.dart';

/// The hand corrections as written in a backup and in the sync packet; an empty group («back to automatic») is its date.
Map<String, Object?> manualToJson(ManualTraits m) => {
  if (m.bpm != null) 'bpm': m.bpm,
  if (m.level != null) 'level': m.level,
  if (m.sung != null) 'sung': m.sung,
  if (m.lang != null) 'lang': m.lang,
  if (m.lang2 != null) 'lang2': m.lang2,
  'updatedAt': m.updatedAt,
};

/// Null (the group is dropped whole, logged) for a wrong type or a value out of bounds: read as null it would
/// mean «back to automatic». With [keepFuture] (a backup: the values are the user's own) a date ahead of this
/// clock becomes the oldest one, as for the trims: it fills a song without a correction and never covers one.
/// A sync drops it.
ManualTraits? parseManual(Object? j, {bool keepFuture = false}) {
  if (j == null) return null;
  if (j case {'updatedAt': final int sent}) {
    final at = keepFuture && sent > manualDateLimit(nowMs()) ? 1 : sent;
    final bpm = j['bpm'], level = j['level'], sung = j['sung'], lang = j['lang'], lang2 = j['lang2'];
    if ((bpm == null || bpm is num) &&
        (level == null || level is int) &&
        (sung == null || sung is bool) &&
        (lang == null || lang is String) &&
        (lang2 == null || lang2 is String)) {
      final m = checkManual(
          bpm: bpm as num?, level: level as int?, sung: sung as bool?, lang: lang as String?, lang2: lang2 as String?, updatedAt: at);
      if (m != null) return m;
    }
  }
  AppLog.w('malformed traits correction skipped');
  return null;
}

/// The measure group of a song, with the size, date and measure version it is valid for.
class TrackMeasureData {
  const TrackMeasureData({this.bpm, this.intensity, required this.size, required this.mtime, required this.version, this.error});

  final double? bpm, intensity;
  final int size, mtime, version;

  /// Not null = the file could not be measured.
  final String? error;

  Map<String, Object?> toJson() => {
    if (bpm != null) 'bpm': bpm,
    if (intensity != null) 'intensity': intensity,
    'size': size,
    'mtime': mtime,
    'version': version,
    if (error != null) 'error': error,
  };

  /// Null for a malformed group (the song is measured again).
  static TrackMeasureData? tryParse(Object? j) {
    if (j == null) return null;
    if (j is Map) {
      final size = finiteInt(j['size']), mtime = finiteInt(j['mtime']), version = finiteInt(j['version']);
      final bpm = j['bpm'], intensity = j['intensity'], error = j['error'];
      if (size != null &&
          mtime != null &&
          version != null &&
          (bpm == null || (bpm is num && bpm >= 30 && bpm <= 300)) &&
          (intensity == null || (intensity is num && intensity >= 0 && intensity <= 100)) &&
          (error == null ? intensity != null : error is String)) {
        return TrackMeasureData(
          bpm: (bpm as num?)?.toDouble(),
          intensity: (intensity as num?)?.toDouble(),
          size: size,
          mtime: mtime,
          version: version,
          error: error == null ? null : (error as String).substring(0, error.length.clamp(0, 500)),
        );
      }
    }
    AppLog.w('backup: malformed measure skipped');
    return null;
  }
}
