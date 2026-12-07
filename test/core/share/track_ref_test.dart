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

  test('every capped field is rejected over its cap, and kept at the cap', () {
    final long = 'a' * (kMaxPathLength + 1), edge = 'a' * kMaxPathLength, keyEdge = 'a' * kMaxKeyLength;
    for (final k in ['folder', 'relPath']) {
      expect(TrackRef.tryParse({'title': 't', k: long}), isNull, reason: k);
      expect(TrackRef.tryParse({'title': 't', k: edge}), isNotNull, reason: k);
    }
    for (final k in ['sha256', 'streamKey', 'artist']) {
      expect(TrackRef.tryParse({'title': 't', k: 'a' * (kMaxKeyLength + 1)}), isNull, reason: k);
      expect(TrackRef.tryParse({'title': 't', k: keyEdge}), isNotNull, reason: k);
    }
  });

  test('capped: false (backups) keeps long fields but still checks types', () {
    final j = {'title': 't' * 5000, 'artist': 'a' * 600};
    expect(TrackRef.tryParse(j, capped: false)!.artist, hasLength(600));
    expect(TrackRef.tryParse(j), isNull);
    expect(TrackRef.tryParse({'title': 5}, capped: false), isNull);
  });
}
