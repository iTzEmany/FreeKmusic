import 'dart:io';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/providers/database_providers.dart';
import 'package:codecore/providers/library_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir.dart';

class _Web implements WebClient {
  final urls = <String>[];
  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async {
    urls.add(url);
    return [0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 1, 2, 3, ...List.filled(100, 0)];
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Net extends NetworkProbe {
  _Net(this.kind);
  final NetworkKind kind;
  @override
  Future<NetworkKind> current() async => kind;
}

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings();
}

const _r = YtResult(
  id: 'dQw4w9WgXcQ', title: 'Time', channel: 'Pink Floyd', artists: ['Pink Floyd'], album: 'Dark Side',
  duration: Duration(seconds: 413), thumbnailUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hq.jpg',
);

void main() {
  late AppDatabase db;
  late _Web web;

  ProviderContainer container(NetworkKind net) {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    web = _Web();
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      coversDirProvider.overrideWithValue(Directory(tempDir().path)),
      webClientProvider.overrideWithValue(web),
      coverNetworkProvider.overrideWithValue(_Net(net)),
      settingsProvider.overrideWith(_Settings.new),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  test('the wiring: reading coverFetcherProvider makes a saved stream of the app repository get its cover', () async {
    final c = container(const NetworkKind());
    c.read(coverFetcherProvider); // what main.dart does at start
    final repo = c.read(streamRowRepositoryProvider);
    await repo.saveStream(_r);
    await repo.coverDownloadsDone;
    final t = (await db.select(db.tracks).get()).single;
    expect(t.hasCover, isFalse); // a thumbnail: the enrichment still looks for the large cover
    expect(t.coverKey, CoverFetcher.thumbKeyOf(t.albumKey));
    expect(web.urls, hasLength(1));
    expect(c.read(coverStoreProvider).fileFor(t.coverKey!), isNotNull);
  });

  test('offline, or on mobile data without the switch: nothing is asked and the row stays bare', () async {
    for (final net in [const NetworkKind(online: false), const NetworkKind(metered: true)]) {
      final c = container(net);
      c.read(coverFetcherProvider);
      final repo = c.read(streamRowRepositoryProvider);
      await repo.saveStream(_r);
      await repo.coverDownloadsDone;
      expect((await db.select(db.tracks).get()).single.coverKey, isNull);
      expect(web.urls, isEmpty);
    }
  });
}
