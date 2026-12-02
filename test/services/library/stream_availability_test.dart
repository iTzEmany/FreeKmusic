import 'package:codecore/services/library/stream_availability.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const gone = YtException(YtErrorKind.unavailable, 'Video unavailable');
  final sleeps = <Duration>[];
  StreamAvailability make(Map<int, Object?> answers) => StreamAvailability(
    resolve: (id) async {
      final a = answers[id];
      if (a != null) throw a;
    },
    sleep: (d) async => sleeps.add(d),
  );
  setUp(sleeps.clear);

  test('3 sources, 1 gone: one unavailable, 1 s between checks, progress reported (R-348)', () async {
    final progress = <int>[];
    final r = await make({2: gone})
        .check([1, 2, 3], onProgress: (d, t) => progress.add(d));
    expect(r.unavailable, [2]);
    expect(sleeps, [const Duration(seconds: 1), const Duration(seconds: 1)]);
    expect(progress, [1, 2, 3]);
  });

  test(
    'network errors and passing causes are not unavailable (R127)',
    () async {
      final r = await make({
        1: const YtException(YtErrorKind.network),
        2: const YtException(
          YtErrorKind.unavailable,
          'not available in your country',
        ),
        3: StateError('x'),
      }).check([1, 2, 3]);
      expect(r.unavailable, isEmpty);
      expect(r.stoppedByLimit, isFalse);
    },
  );

  test('a 429 stops the run and keeps what was found', () async {
    final r = await make({
      1: gone,
      2: const YtException(YtErrorKind.rateLimited),
    }).check([1, 2, 3]);
    expect(r.unavailable, [1]);
    expect(r.stoppedByLimit, isTrue);
  });

  test('a 429 ends the loop: no later id is asked, progress stops there', () async {
    final asked = <int>[];
    final progress = <int>[];
    final a = StreamAvailability(
      resolve: (id) async {
        asked.add(id);
        if (id == 2) throw const YtException(YtErrorKind.rateLimited);
      },
      sleep: (_) async {},
    );
    await a.check([1, 2, 3, 4], onProgress: (d, t) => progress.add(d));
    expect(asked, [1, 2]);
    expect(progress, [1]);
  });

  test('cancel before check is honoured; cancel in the gap makes no further request', () async {
    final asked = <int>[];
    final before = StreamAvailability(resolve: (id) async => asked.add(id), sleep: (_) async {})..cancel();
    await before.check([1, 2]);
    expect(asked, isEmpty);
    late StreamAvailability gap;
    gap = StreamAvailability(resolve: (id) async => asked.add(id), sleep: (_) async => gap.cancel());
    final r = await gap.check([1, 2, 3]);
    expect(asked, [1]);
    expect(r.unavailable, isEmpty);
  });
}
