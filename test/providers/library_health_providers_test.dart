import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/track_kinds.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_health_providers.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  final asked = <int>[];

  Future<int> row(String name, {int kind = kStreamKind, bool saved = true, bool ignored = false}) =>
      db.into(db.tracks).insert(TracksCompanion.insert(
            path: 'yt:$name',
            title: name,
            albumKey: 'k',
            format: 'm4a',
            sizeBytes: 1,
            mtimeMs: 1,
            addedAt: 1,
            kind: Value(kind),
            saved: Value(saved),
            ignored: Value(ignored),
          ));

  ProviderContainer make(Future<void> Function(int id) resolve) {
    asked.clear();
    return c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      streamResolverProvider.overrideWithValue((id) async {
        asked.add(id);
        await resolve(id);
      }),
    ]);
  }

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('check asks only the saved, not ignored streams and lists those YouTube no longer has', () async {
    final gone = await row('gone');
    await row('local', kind: 0);
    await row('unsaved', saved: false);
    await row('ignored', ignored: true);
    make((id) async {
      if (id == gone) throw const YtException(YtErrorKind.unavailable, 'Video unavailable');
    });
    expect(c.read(streamAvailabilityProvider).status, AvailabilityStatus.notChecked);

    await c.read(streamAvailabilityProvider.notifier).check();

    final s = c.read(streamAvailabilityProvider);
    expect(asked, [gone]);
    expect(s.status, AvailabilityStatus.done);
    expect((s.done, s.total), (1, 1));
    expect(s.unavailable, [gone]);
    expect(s.stoppedByLimit, isFalse);
  });

  test('a temporary failure (network) does not mark the stream as gone', () async {
    await row('flaky');
    make((_) async => throw const YtException(YtErrorKind.network));
    await c.read(streamAvailabilityProvider.notifier).check();
    expect(c.read(streamAvailabilityProvider).unavailable, isEmpty);
  });

  test('a rate limit stops the run and says the answer is partial', () async {
    await row('a');
    await row('b');
    make((_) async => throw const YtException(YtErrorKind.rateLimited));
    await c.read(streamAvailabilityProvider.notifier).check();
    expect(asked, hasLength(1));
    expect(c.read(streamAvailabilityProvider).stoppedByLimit, isTrue);
  });

  test('cancel during the check puts the page back to «not checked»', () async {
    await row('a');
    make((_) async {});
    final n = c.read(streamAvailabilityProvider.notifier);
    final run = n.check();
    n.cancel();
    await run;
    final s = c.read(streamAvailabilityProvider);
    expect(s.status, AvailabilityStatus.notChecked);
    expect(s.unavailable, isEmpty);
  });
}
