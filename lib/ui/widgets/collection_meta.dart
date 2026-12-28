// The meta line of a collection header.
import '../../l10n/app_localizations.dart';

/// «44 min», from 100 minutes «1 h 52 min»; never «0 min» (under a minute rounds up).
String durationWords(AppLocalizations l, int ms) {
  final minutes = ms > 0 ? (ms / 60000).ceil() : 0;
  return minutes < 100 ? l.durationMinutes(minutes) : l.statsHoursMinutes(minutes ~/ 60, minutes % 60);
}

/// «2004, 12 brani, 48 min».
String collectionMeta(
  AppLocalizations l, {
  int? year,
  required int tracks,
  required int durationMs,
  int? albums,
}) => tracks == 0
    ? l.collectionNoTracks
    : [
        if (albums != null) l.albumsCount(albums),
        if (year != null) '$year',
        l.tracksCount(tracks),
        durationWords(l, durationMs),
      ].join(', ');
