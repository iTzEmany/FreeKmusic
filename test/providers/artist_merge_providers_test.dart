import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/artist_merge_providers.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/artist_link_resolver.dart';
import 'package:codecore/services/online/net/request_budget.dart'
    show WindowLimiter;
import 'package:codecore/services/online/net/source_cooldown.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/services/online/search/query_match.dart' show MediaKind;
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:drift/native.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

YtmArtistRef _a(String id, String name) => YtmArtistRef(id: id, name: name);

class _FakeCatalog implements YtmCatalog {
  _FakeCatalog(this.onSearch);
  final Future<List<YtmArtistRef>> Function() onSearch;
  int calls = 0;

  @override
  Future<List<YtmArtistRef>> searchArtists(
    String query,
    String hl, {
    CancelToken? cancel,
  }) {
    calls++;
    return onSearch();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        artistMergeSearchProvider.overrideWithValue(
          (name) async => [
            _a('1', 'Queen'),
            _a('2', 'QUEEN'),
            _a('3', 'Queen Latifah'),
          ],
        ),
      ],
    );
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  const me = (id: '1', name: 'Queen');
  Future<YtmArtistRef?> ask(({String id, String name}) who) async {
    await Future<void>.delayed(
      const Duration(milliseconds: 50),
    ); // let autoDispose and the alias stream settle
    final sub = c.listen(artistMergeSuggestionProvider(who), (_, _) {});
    final v = await c.read(artistMergeSuggestionProvider(who).future);
    sub.close();
    return v;
  }

  test('a same-name profile is suggested', () async {
    expect((await ask(me))?.id, '2');
  });

  test('no suggestion once merged or marked different', () async {
    final repo = c.read(artistAliasRepositoryProvider);
    await repo.merge('1', '2');
    expect(await ask(me), isNull);
    await repo.split('2');
    expect((await ask(me))?.id, '2');
    await repo.markNotSame('2', '1');
    c.read(artistMergeEpochProvider.notifier).bump();
    expect(await ask(me), isNull);
  });

  test('different names only: nothing', () async {
    expect(await ask((id: '9', name: 'Vasco')), isNull);
  });

  test('group follows a merge', () async {
    final sub = c.listen(artistGroupProvider('2'), (_, _) {});
    expect(await c.read(artistGroupProvider('2').future), ['2']);
    await c.read(artistAliasRepositoryProvider).merge('1', '2');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(c.read(artistGroupProvider('2')).value, ['1', '2']);
    sub.close();
  });

  test('an alias opens the main profile through the link resolver', () async {
    await c.read(artistAliasRepositoryProvider).merge('2', '1');
    final r = ArtistLinkResolver(
      library: (_) async => null,
      search: (_) async => [_a('1', 'Queen'), _a('2', 'Queen')],
      aliases: () => c.read(artistAliasRepositoryProvider).allAliases(),
    );
    final link = await r.resolve('Queen');
    expect((link as OnlineArtist).artist.id, '2');
  });

  test(
    'a «diversi» pair saved with another member of the group still holds',
    () async {
      final repo = c.read(artistAliasRepositoryProvider);
      await repo.merge('1', '5');
      await repo.markNotSame('5', '2');
      expect(await ask(me), isNull);
    },
  );

  group('real search provider', () {
    late ProviderContainer rc;
    Future<YtmArtistRef?> suggest(
      _FakeCatalog cat, {
      bool paused = false,
      WindowLimiter? limiter,
    }) async {
      rc = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          ytmCatalogProvider.overrideWithValue(cat),
          ytmLanguageProvider.overrideWithValue('en'),
          if (limiter != null)
            searchRowsLimiterProvider.overrideWithValue(limiter),
        ],
      );
      addTearDown(rc.dispose);
      if (paused) rc.read(sourceCooldownProvider).trip(MediaKind.ytmSong);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      rc.listen(artistMergeSuggestionProvider(me), (_, _) {});
      return rc.read(artistMergeSuggestionProvider(me).future);
    }

    test('a 429 gives no suggestion and pauses YouTube Music', () async {
      final cat = _FakeCatalog(
        () => Future.error(const YtException(YtErrorKind.rateLimited)),
      );
      expect(await suggest(cat), isNull);
      expect(cat.calls, 1);
      expect(
        rc.read(sourceCooldownProvider).isPaused(MediaKind.ytmSong),
        isTrue,
      );
    });

    test('already paused: no search, no suggestion', () async {
      final cat = _FakeCatalog(() async => [_a('2', 'Queen')]);
      expect(await suggest(cat, paused: true), isNull);
      expect(cat.calls, 0);
    });

    test('no slot left: no search, no suggestion', () async {
      final limiter = WindowLimiter(perMinute: 1)..tryAcquire();
      final cat = _FakeCatalog(() async => [_a('2', 'Queen')]);
      expect(await suggest(cat, limiter: limiter), isNull);
      expect(cat.calls, 0);
    });

    test('same name searches once; a 429 drops the entry so the next ask searches again', () async {
      var fail = true;
      final cat = _FakeCatalog(
        () => fail
            ? Future.error(const YtException(YtErrorKind.rateLimited))
            : Future.value([_a('2', 'Queen')]),
      );
      rc = ProviderContainer(
        overrides: [
          ytmCatalogProvider.overrideWithValue(cat),
          ytmLanguageProvider.overrideWithValue('en'),
          sourceCooldownProvider.overrideWithValue(
            SourceCooldown(pause: Duration.zero),
          ), // so a 429 does not block the retry
        ],
      );
      addTearDown(rc.dispose);
      final search = rc.read(artistMergeSearchProvider);
      await search('Queen');
      await search('QUEEN'); // same matchKey, but the failed entry was dropped
      expect(cat.calls, 2);
      fail = false;
      await search('Queen');
      await search('queen');
      expect(cat.calls, 3);
    });

    test('no slot left: null, nothing cached; once a slot is free the same name searches', () async {
      var now = DateTime(2026, 11, 8);
      final limiter = WindowLimiter(perMinute: 1, now: () => now)..tryAcquire();
      final cat = _FakeCatalog(() async => [_a('2', 'Queen')]);
      rc = ProviderContainer(
        overrides: [
          ytmCatalogProvider.overrideWithValue(cat),
          ytmLanguageProvider.overrideWithValue('en'),
          searchRowsLimiterProvider.overrideWithValue(limiter),
        ],
      );
      addTearDown(rc.dispose);
      final search = rc.read(artistMergeSearchProvider);
      expect(search('Queen'), isNull);
      expect(cat.calls, 0);
      now = now.add(const Duration(seconds: 61));
      expect(await search('Queen'), isNotEmpty);
      expect(cat.calls, 1);
    });
  });
}
