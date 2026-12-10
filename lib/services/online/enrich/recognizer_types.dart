import 'package:dio/dio.dart' show CancelToken;

import '../../../data/db/app_database.dart' show Track;
import '../search/query_cleaner.dart' show CleanQuery;
import 'metadata_resolver.dart' show ResolvedMeta;
import '../../../data/repositories/track_identity.dart' show Recognition;

/// AcoustID matches below this score are not the song (D-300).
const kAcoustIdMinScore = 0.9;

/// How far a source's duration may be from the track's (D-300).
const kDurationSlackMs = 10000;

/// Length tolerance when looking up the song of an official or uploaded video (as SecondOpinion).
const kVideoSongSlackMs = 3000;

/// The text search of the engine (`MetadataResolver.resolve`): with reliable
/// tags it is step 2 (skipped when the engine passes none).
typedef TextProbe = Future<ResolvedMeta?> Function(
  Track t,
  CleanQuery c,
  CancelToken? cancel,
);

/// The ISRC and MusicBrainz id written in a file's tags.
typedef FileIds = Future<({String? isrc, String? mbid})> Function(String path);

/// [rec] null with [lost] = a source failed and none found anything: ask again
/// later. [rec] with no `src` = every source answered «nothing».
/// [asked]: a source really got an answer from the network (a «nothing» with
/// none asked says nothing of being online); [limited]: a source refused.
class RecogOutcome {
  const RecogOutcome({
    this.rec,
    this.lost = false,
    this.asked = false,
    this.limited = false,
  });

  final Recognition? rec;
  final bool lost;
  final bool asked;
  final bool limited;
}
