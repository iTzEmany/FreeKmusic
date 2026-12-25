import 'dart:convert';
import 'dart:io';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/artist_alias_repository.dart';
import 'package:codecore/data/repositories/follow_repository.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/artist_photo_providers.dart';
import 'package:codecore/providers/database_provider.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/covers/artist_photo_service.dart';
import 'package:codecore/services/online/catalog/catalog_cache.dart';
import 'package:codecore/services/online/catalog/innertube_client.dart';
import 'package:codecore/services/online/catalog/ytm_catalog.dart';
import 'package:codecore/services/online/ytdlp/youtube_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/temp_dir.dart';

class _NoYoutube extends Fake implements YoutubeService {}

class _Found extends Fake implements YtmCatalog {
  _Found(this.found);
  final List<YtmArtistRef> found;
  final searched = <String>[];

  @override
  Future<List<YtmArtistRef>> searchArtistsLive(String query, String hl, {CancelToken? cancel}) async {
    searched.add(query);
    return found;
  }
}

class _RateLimited implements HttpClientAdapter {
  var sent = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    sent++;
    return ResponseBody.fromString('{}', 429, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  void mock(Future<Object?> Function(MethodCall)? handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, handler);

  Future<(ProviderContainer, AppDatabase)> podium(List<YtmArtistRef> found) async {
    final dir = tempDir();
    mock((_) async => dir.path);
    addTearDown(() => mock(null));
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      networkProbeProvider.overrideWithValue(NetworkProbe(android: false)),
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      coversDirProvider.overrideWithValue(Directory('${dir.path}/covers')),
      ytmCatalogProvider.overrideWithValue(_Found(found)),
    ]);
    addTearDown(container.dispose);
    return (container, db);
  }

  const picture = 'https://lh3.googleusercontent.com/';
  YtmArtistRef ref(String id, String name, [String? thumb]) =>
      YtmArtistRef(id: id, name: name, thumbnailUrl: thumb == null ? null : '$picture$thumb');

  test('known: one followed artist of that name, never by an empty key', () async {
    final (container, db) = await podium(const []);
    final follows = FollowRepository(db);
    final service = container.read(artistPhotoServiceProvider)!;
    await follows.follow(ref('1', 'Nirvana', 'x'));
    expect(await service.known('nirvana'), '${picture}x');
    // Stopped following: the excluded row is not a namesake.
    await follows.followAuto(ref('2', 'Nirvana', 'y'));
    await follows.unfollow('2');
    expect(await service.known('Nirvana'), '${picture}x');
    await follows.follow(ref('3', 'Nirvana'));
    expect(await service.known('Nirvana'), isNull, reason: 'two followed, one without a picture');
    await follows.follow(ref('3', 'Nirvana', 'z'));
    expect(await service.known('Nirvana'), isNull);
    await follows.follow(ref('4', '†††', 't'));
    expect(await service.known('!!!'), isNull);
  });

  test('known: a saved lookup of any age', () async {
    final (container, db) = await podium(const []);
    await FollowRepository(db, now: () => 1000).saveLookup('ana', 'Ana', artist: ref('1', 'Ana', 'old'));
    expect(await container.read(artistPhotoServiceProvider)!.known('Ana'), '${picture}old');
  });

  test('search: two merged profiles are one artist', () async {
    final (container, db) = await podium([ref('1', 'Ana', 'main'), ref('2', 'Ana', 'alias')]);
    final service = container.read(artistPhotoServiceProvider)!;
    expect(await service.search('Ana'), isNull);
    await ArtistAliasRepository(db).merge('1', '2');
    expect(await service.search('Ana'), '${picture}main');
  });

  test('leaving the page closes its visit', () async {
    final found = <YtmArtistRef>[];
    final (container, _) = await podium(found);
    final page = container.listen(artistPhotoVisitProvider, (_, _) {});
    final visit = page.read()!;
    page.close();
    await container.pump();
    await visit.request([(key: 'ana', name: 'Ana')]);
    expect((container.read(ytmCatalogProvider) as _Found).searched, isEmpty);
  });

  test('a 429 of the live search pauses, even with a saved artist page', () async {
    final dir = tempDir();
    mock((_) async => dir.path);
    addTearDown(() => mock(null));
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final cache = CatalogCache(file: () async => File('${dir.path}/catalog.json'));
    addTearDown(cache.dispose);
    const saved = YtmArtistRef(id: 'UCana', name: 'Ana', thumbnailUrl: 'https://lh3.googleusercontent.com/a');
    await cache.put(CatalogKind.artist, 'UCana:it', {'ref': saved.toJson(), 'shelves': []});
    final adapter = _RateLimited();
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      settingsStoreProvider.overrideWithValue(SettingsStore(await SharedPreferences.getInstance())),
      coversDirProvider.overrideWithValue(Directory('${dir.path}/covers')),
      networkProbeProvider.overrideWithValue(NetworkProbe(android: false)),
      ytmCatalogProvider.overrideWithValue(
          YtmCatalog(InnerTubeClient(Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter), _NoYoutube(), cache)),
    ]);
    addTearDown(container.dispose);
    // The catalog's offline answer is there for the pages that want it.
    expect(await container.read(ytmCatalogProvider).searchArtists('ana', 'it'), hasLength(1));

    final service = container.read(artistPhotoServiceProvider)!;
    await service.visit().request([(key: 'ana', name: 'Ana')]);
    final state = File('${dir.path}/$artistPhotosFileName');
    expect(state.existsSync(), isTrue, reason: 'the pause is stored');
    expect((jsonDecode(state.readAsStringSync()) as Map)['pause'], isNotNull);
    expect(service.covers.fileFor(ArtistPhotoService.coverKeyOf('ana')), isNull);
  });
}
