import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/track_kinds.dart';

void main() {
  test('TrackKind indexes are the values stored in tracks.kind', () {
    expect(TrackKind.values.map((k) => k.index), [0, 1, 2]);
    expect([kMusicKind, kEpisodeKind, kStreamKind], [TrackKind.music.index, TrackKind.episode.index, TrackKind.stream.index]);
  });
}
