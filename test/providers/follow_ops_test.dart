import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/follow_ops.dart';
import 'package:codecore/providers/releases_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/wait_until.dart';
import '../support/releases_support.dart';

const _queen = YtmArtistRef(id: 'UCq', name: 'Queen');

void main() {
  late AppDatabase db;
  late FakeChecks checks;
  late ProviderContainer c;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    checks = FakeChecks(db, await SettingsStore.open());
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db), checks.override]);
  });
  tearDown(() async {
    c.dispose();
    checks.dispose();
    await db.close();
  });

  Future<List<FollowedArtist>> rows() => db.select(db.followedArtists).get();

  test('follow stores the artist and asks the release check for it at once', () async {
    await c.read(followOpsProvider).follow(_queen);
    await waitUntil(() => checks.asked.contains('UCq'), reason: 'the release check asked for the artist');
    expect([for (final r in await rows()) r.ytmId], ['UCq']);
    expect(checks.asked, contains('UCq'));
  });

  test('setMuted and unfollow change the stored row', () async {
    final ops = c.read(followOpsProvider);
    await c.read(followRepositoryProvider).follow(_queen); // not ops.follow: its background check would outlive the test
    await ops.setMuted('UCq', true);
    expect((await rows()).single.muted, isTrue);
    await ops.unfollow('UCq');
    expect(await rows(), isEmpty);
  });

  test('markReleaseOpened clears the «new» flag of a release', () async {
    await seedNewRelease(db, _queen, 'MPRE1', 'Jazz');
    expect(await c.read(releaseRepositoryProvider).watchCountNew().first, 1);
    await c.read(followOpsProvider).markReleaseOpened('MPRE1');
    expect(await c.read(releaseRepositoryProvider).watchCountNew().first, 0);
  });
}
