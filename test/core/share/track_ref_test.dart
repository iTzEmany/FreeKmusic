import 'package:codecore/core/share/track_ref.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tryParse keeps the wire JSON and rejects wrong types and long fields', () {
    final j = {'streamKey': 'youtube:abc', 'title': 't', 'artist': 'a', 'durationMs': 5};
    expect(TrackRef.tryParse(j)!.toJson(), j);
    expect(TrackRef.tryParse({'title': 'x'})!.durationMs, 0);
    for (final bad in <Object?>[
      null,
      7,
      {'title': 5},
      {'artist': 'a' * (kMaxKeyLength + 1)},
      {'title': 'a' * (kMaxPathLength + 1)},
      {'durationMs': double.nan},
      {'durationMs': 'x'},
    ]) {
      expect(TrackRef.tryParse(bad), isNull, reason: '$bad');
    }
    expect(() => TrackRef.fromJson({'title': 5}), throwsFormatException);
  });
}
