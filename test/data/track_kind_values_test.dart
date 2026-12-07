import 'package:flutter_test/flutter_test.dart';
import 'package:codecore/data/repositories/track_kinds.dart';

void main() {
  test('the k*Kind constants are the values stored in tracks.kind', () {
    expect([kMusicKind, kEpisodeKind, kStreamKind], [0, 1, 2]);
  });
}
