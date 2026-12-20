import 'dart:io';

import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/cover_rows_repository.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/cover_fetcher.dart';
import 'package:codecore/services/online/catalog/itunes_client.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../../support/enrich_fakes.dart';

/// The picture host of the saved streams: a JPEG start, counts what was asked.
class _Pictures implements WebClient {
  final urls = <String>[];
  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) async {
    urls.add(url);
    return [0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 1, 2, 3, ...List.filled(100, 0)];
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

YtResult _yt(String id) => YtResult(
      id: id, title: 'Song $id', channel: 'Band', artists: const ['Band'], album: 'Old Album',
      duration: const Duration(seconds: 200), thumbnailUrl: 'https://i.ytimg.com/vi/$id/hq.jpg',
    );

const _album = 'stream|band|old album';

void main() {
  late EnrichRig r;
  late CoverStore store;
  late _Pictures pictures;
  late StreamRowRepository repo;

  setUp(() {
    r = EnrichRig();
    store = CoverStore(Directory(p.join(r.tmp.path, 'c')));
    pictures = _Pictures();
    final fetcher = CoverFetcher(covers: store, web: pictures, coverRows: CoverRowsRepository(r.db), itunes: ItunesClient(pictures));
    repo = StreamRowRepository(r.db)..coverFetch = fetcher.fetchStreamCover;
  });
  tearDown(() => r.dispose());

  Future<int> save(String id) async {
    final rowId = (await repo.saveStream(_yt(id)))!;
    await repo.coverDownloadsDone;
    // Everything but the cover is filled, so only the cover can make meta due.
    await (r.db.update(r.db.tracks)..where((t) => t.id.equals(rowId))).write(
        const TracksCompanion(year: Value(1999), genre: Value('Rock'), trackNumber: Value(1)));
    return rowId;
  }

  Future<Track> row(int id) => r.repo.getById(id).then((t) => t!);

  test('a saved stream shows its thumbnail with hasCover false, and the enrichment finds meta due', () async {
    final id = await save('aaaaaaaaaaa');
    final t = await row(id);
    expect((t.coverKey, t.hasCover), (CoverFetcher.thumbKeyOf(_album), false));
    expect(isDue(EnrichPart.meta, t, null, DateTime(2026)), isTrue);
    expect(isDue(EnrichPart.meta, t.copyWith(hasCover: true), null, DateTime(2026)), isFalse, reason: 'control: only hasCover makes it due');
  });

  test('the enrichment puts the large cover on every automatic row of the album, through the real engine', () async {
    final ids = [for (final s in ['aaaaaaaaaaa', 'bbbbbbbbbbb', 'ccccccccccc']) await save(s)];
    final mine = await save('ddddddddddd');
    await (r.db.update(r.db.tracks)..where((t) => t.id.equals(mine))).write(
        const TracksCompanion(coverKey: Value('mine'), hasCover: Value(true), coverSource: Value(2)));
    final other = (await repo.saveStream(YtResult(id: 'eeeeeeeeeee', title: 'o', channel: 'Z', artists: const ['Z'], album: 'Other',
        duration: const Duration(seconds: 1), thumbnailUrl: 'https://i.ytimg.com/vi/e/hq.jpg')))!;
    await repo.coverDownloadsDone;

    await r.engine.completeOne(ids.first, {EnrichPart.meta});

    final real = CoverStore.coverKeyFor(_album);
    for (final id in ids) {
      expect(((await row(id)).coverKey, (await row(id)).hasCover), (real, true));
    }
    expect(store.fileFor(real), isNotNull);
    expect(((await row(mine)).coverKey, (await row(mine)).coverSource), ('mine', 2));
    expect((await row(other)).coverKey, CoverFetcher.thumbKeyOf('stream|z|other'), reason: 'another album is left to its own turn');
    expect((await row(other)).hasCover, isFalse);
  });

  test('an album saved at two times never goes back to the small picture', () async {
    final first = await save('aaaaaaaaaaa');
    await r.engine.completeOne(first, {EnrichPart.meta});
    final asked = pictures.urls.length;

    final second = await save('bbbbbbbbbbb'); // the same album, saved after the large cover arrived
    final t = await row(second);
    expect((t.coverKey, t.hasCover), (CoverStore.coverKeyFor(_album), true));
    expect(pictures.urls.length, asked, reason: 'nothing is downloaded for it');
    expect((await row(first)).coverKey, CoverStore.coverKeyFor(_album));
  });

  test('no large cover exists: the thumbnail stays and the 30-day mark stops the asking', () async {
    r.web.coverMissing = true;
    final id = await save('aaaaaaaaaaa');
    await r.engine.completeOne(id, {EnrichPart.meta});
    expect(((await row(id)).coverKey, (await row(id)).hasCover), (CoverFetcher.thumbKeyOf(_album), false));
    final asked = r.web.bytes;
    expect(asked, 1);
    await r.engine.completeOne(id, {EnrichPart.meta});
    expect(r.web.bytes, asked, reason: 'not asked again');
  });

  test('the large download fails (network): the thumbnail stays, the row is not changed', () async {
    r.web.coverDown = true;
    final id = await save('aaaaaaaaaaa');
    await r.engine.completeOne(id, {EnrichPart.meta});
    expect(((await row(id)).coverKey, (await row(id)).hasCover), (CoverFetcher.thumbKeyOf(_album), false));
    expect(store.fileFor(CoverStore.coverKeyFor(_album)), isNull);
  });
}
