import 'package:codecore/core/audio/queue_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a negative id is online and has no row', () {
    const id = QueueId(-3);
    expect(id.isOnline, isTrue);
    expect(id.trackId, isNull);
  });

  test('a positive id is a library row', () {
    const id = QueueId(7);
    expect(id.isOnline, isFalse);
    expect(id.trackId, 7);
  });

  test('a TrackId is an int', () {
    const int n = TrackId(4);
    expect(n + 1, 5);
  });
}
