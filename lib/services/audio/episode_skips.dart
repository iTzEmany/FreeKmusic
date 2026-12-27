import 'package:audio_service/audio_service.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show isEpisodeTrack;

const kEpisodeSkipBack = Duration(seconds: 15);
const kEpisodeSkipAhead = Duration(seconds: 30);

/// Short of the end: the last second still plays and the episode ends by itself.
const _endRoom = Duration(seconds: 1);

/// [at] moved by [delta], inside an episode [length] long (null: not known yet).
Duration skipTarget(Duration at, Duration delta, Duration? length) {
  var to = at + delta;
  if (length != null && length > Duration.zero && to > length - _endRoom) {
    to = delta.isNegative || at < length - _endRoom ? length - _endRoom : at;
  }
  return to.isNegative ? Duration.zero : to;
}

/// «Indietro 15» and «Avanti 30» of the episode player, the keyboard and the
/// system's buttons. Anything else keeps the plain rewind of [SeekHandler].
mixin EpisodeSkips on BaseAudioHandler, SeekHandler {
  Track? get currentTrack;
  ({Duration at, Duration? of}) get place;
  bool get hasRemote;

  @override
  Future<void> rewind() => isEpisodeTrack(currentTrack) ? _skip(-kEpisodeSkipBack) : super.rewind();

  @override
  Future<void> fastForward() => isEpisodeTrack(currentTrack) ? _skip(kEpisodeSkipAhead) : super.fastForward();

  Future<void> _skip(Duration delta) {
    // With a Jam the local place says nothing about what plays: as for a song's shortcut, nothing.
    if (hasRemote) return Future.value();
    final p = place;
    return seek(skipTarget(p.at, delta, p.of));
  }
}
