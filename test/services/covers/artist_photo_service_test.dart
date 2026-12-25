import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:codecore/core/network_kind.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/core/online/ytm_artist.dart';
import 'package:codecore/data/settings/app_settings.dart';
import 'package:codecore/providers/artist_photo_providers.dart';
import 'package:codecore/services/covers/artist_photo_service.dart';
import 'package:codecore/services/covers/cover_store.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/ytm_artist_resolver.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/delete_dir.dart';
import '../../support/temp_dir.dart';

final _jpeg = [0xFF, 0xD8, 0xFF, ...List.filled(200, 1)];
const _url = 'https://lh3.googleusercontent.com/a=w120-h120-p';

class _Web implements WebClient {
  final asked = <String>[];
  Future<List<int>?> Function(String url) bytes = (_) async => _jpeg;

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 0, CancelToken? cancel}) {
    expect(maxBytes, CoverStore.maxBytes);
    asked.add(url);
    return bytes(url);
  }

  @override
  Future<Object?> getJson(String url, {Map<String, String>? query, CancelToken? cancel, bool strict = false}) =>
      throw UnimplementedError();
}

class _Limiter extends RateLimiter {
  _Limiter() : super(minGap: Duration.zero);
  var waits = 0;
  void Function()? onWait;

  @override
  Future<void> wait() {
    waits++;
    onWait?.call();
    return super.wait();
  }
}

PhotoArtist _a(String key) => (key: key, name: key);
YtmArtistRef _ref(String name, {String? id, String? thumb = _url}) =>
    YtmArtistRef(id: id ?? 'UC$name', name: name, thumbnailUrl: thumb);

void main() {
  late Directory dir;
  late CoverStore covers;
  late _Web web;
  late _Limiter limiter;
  late DateTime now;
  late List<String> searched;
  late Map<String, String> known;
  late Set<String> live;
  late bool allowed;
  late Future<List<YtmArtistRef>> Function(String name) search;

  File stateFile() => File('${dir.path}/$artistPhotosFileName');

  /// A new one is a restart: only the files are left.
  ArtistPhotoService service() => ArtistPhotoService(
    covers: covers,
    web: web,
    limiter: limiter,
    search: (n) async {
      searched.add(n);
      return exactArtistPicture(null, n, await search(n));
    },
    known: (n) async => known[n],
    allowed: () async => allowed,
    liveKeys: () async => live,
    file: () async => stateFile(),
    now: () => now,
  );

  Future<void> visit(ArtistPhotoService s, List<String> keys) => s.visit().request([for (final k in keys) _a(k)]);
  bool has(String key) => covers.fileFor(ArtistPhotoService.coverKeyOf(key)) != null;

  setUp(() {
    dir = tempDir();
    covers = CoverStore(Directory('${dir.path}/covers'));
    web = _Web();
    limiter = _Limiter();
    now = DateTime(2026, 12, 25, 12);
    searched = [];
    known = {};
    live = {};
    allowed = true;
    search = (n) async => [_ref(n)];
  });

  test('a photo is searched and downloaded once, at 544 px', () async {
    final s = service();
    await visit(s, ['ana']);
    expect(has('ana'), isTrue);
    expect(web.asked, ['https://lh3.googleusercontent.com/a=w544-h544-p']);
    await visit(s, ['ana']);
    await visit(service(), ['ana']);
    expect(searched, ['ana']);
    expect(web.asked, hasLength(1));
    expect(limiter.waits, 1);
  });

  test('a known address needs no search; a foreign host is not used', () async {
    known = {'ana': _url, 'bea': 'https://evil.example/x.jpg', 'cleo': 'http://lh3.googleusercontent.com/x'};
    await visit(service(), ['ana', 'bea', 'cleo']);
    expect(searched, ['bea', 'cleo']);
    expect(web.asked.every((u) => u.startsWith('https://lh3.googleusercontent.com/a=')), isTrue);
  });

  test('ambiguous, absent, pictureless, foreign or not a picture: no photo for 30 days', () async {
    search = (n) async => switch (n) {
      'two' => [_ref('two', id: '1'), _ref('two', id: '2')],
      'none' => [_ref('someone else')],
      'bare' => [_ref('bare', thumb: null)],
      'foreign' => [_ref('foreign', thumb: 'https://evil.example/a.jpg')],
      _ => [_ref(n)],
    };
    web.bytes = (_) async => List.filled(500, 60); // an HTML page
    const keys = ['two', 'none', 'bare', 'foreign', 'html'];
    await visit(service(), keys);
    expect(web.asked, hasLength(1)); // only «html» got as far as the download
    expect(keys.any(has), isFalse);
    searched.clear();
    now = now.add(const Duration(days: 29));
    await visit(service(), keys);
    expect(searched, isEmpty);
    now = now.add(const Duration(days: 2));
    await visit(service(), keys);
    expect(searched, keys);
  });

  test('a network error is not recorded', () async {
    web.bytes = (_) async => throw DioException(requestOptions: RequestOptions());
    final s = service();
    await visit(s, ['ana', 'bea']);
    expect(searched, ['ana', 'bea']);
    search = (_) async => throw const YtException(YtErrorKind.network, 'down');
    await visit(s, ['ana']);
    expect(stateFile().existsSync(), isFalse);
  });

  for (final (name, fail) in [
    ('search', () => search = (_) async => throw const YtException(YtErrorKind.rateLimited, 'HTTP 429')),
    ('download', () => web.bytes = (_) async => throw const RateLimitedException(429)),
  ]) {
    test('a 429 of the $name rests everything for 24 h, also after a restart', () async {
      fail();
      live = {'ana', 'bea'}; // pruning must not take the pause away
      await visit(service(), ['ana', 'bea']);
      expect(searched, ['ana']);
      search = (n) async => [_ref(n)];
      web.bytes = (_) async => _jpeg;
      now = now.add(const Duration(hours: 23));
      await visit(service(), ['bea']);
      expect(searched, ['ana']);
      now = now.add(const Duration(hours: 2));
      await visit(service(), ['bea']);
      expect(has('bea'), isTrue);
    });
  }

  Future<void> rateLimit() async {
    search = (_) async => throw const YtException(YtErrorKind.rateLimited, 'HTTP 429');
    await visit(service(), ['ana']);
    search = (n) async => [_ref(n)];
    searched.clear();
  }

  test('a pause survives a clock correction', () async {
    await rateLimit();
    now = now.subtract(const Duration(seconds: 2));
    await visit(service(), ['bea']);
    expect(searched, isEmpty);
  });

  test('a pause stamped with the clock far ahead lasts 24 h from now, not more', () async {
    now = now.add(const Duration(days: 30));
    await rateLimit();
    now = now.subtract(const Duration(days: 30));
    await visit(service(), ['bea']);
    now = now.add(const Duration(hours: 23));
    await visit(service(), ['bea']);
    expect(searched, isEmpty);
    now = now.add(const Duration(hours: 2));
    await visit(service(), ['bea']);
    expect(searched, ['bea']);
  });

  test('a «no photo» stamped in the future is asked again', () async {
    search = (_) async => const [];
    await visit(service(), ['ana']);
    now = now.subtract(const Duration(days: 1));
    await visit(service(), ['ana']);
    expect(searched, ['ana', 'ana']);
  });

  test('a visit asks again for an artist skipped as not allowed', () async {
    allowed = false;
    final v = service().visit();
    await v.request([_a('ana')]);
    allowed = true;
    await v.request([_a('ana')]);
    expect(has('ana'), isTrue);
  });

  test('a failed artist is not asked twice by the same visit', () async {
    search = (_) async => throw const YtException(YtErrorKind.network, 'down');
    final page = service().visit();
    await page.request([_a('ana')]);
    await page.request([_a('ana')]);
    expect(searched, ['ana']);
  });

  test('disposed during a download: the queue stops, no more turns taken', () async {
    final s = service();
    web.bytes = (_) async {
      s.dispose();
      return _jpeg;
    };
    await visit(s, ['ana', 'bea']);
    expect(searched, ['ana']);
    expect(limiter.waits, 1);
  });

  test('disposed while waiting for its turn: no request', () async {
    final s = service();
    limiter.onWait = s.dispose;
    await visit(s, ['ana']);
    expect([...searched, ...web.asked], isEmpty);
  });

  test('a 403 on one picture is «no photo» for that artist, not a pause', () async {
    web.bytes = (_) async => web.asked.length == 1 ? throw const RateLimitedException(403) : _jpeg;
    await visit(service(), ['ana', 'bea']);
    expect((has('ana'), has('bea')), (false, true));
    now = now.add(const Duration(days: 29));
    await visit(service(), ['ana']);
    expect(searched, ['ana', 'bea']);
  });

  test('a refused stored address is worth one search', () async {
    const fresh = 'https://lh3.googleusercontent.com/new=w120-h120-p';
    known = {'ana': _url, 'bea': _url};
    search = (n) async => [_ref(n, thumb: n == 'ana' ? fresh : _url)];
    web.bytes = (u) async => u.contains('/new=') ? _jpeg : throw const RateLimitedException(403);
    await visit(service(), ['ana', 'bea']);
    expect(searched, ['ana', 'bea']);
    expect((has('ana'), has('bea')), (true, false));
    expect(web.asked, hasLength(3)); // the same address is not asked twice
  });

  test('allowed again checked after the wait of the limiter', () async {
    limiter.onWait = () => allowed = false;
    await visit(service(), ['ana']);
    expect([...searched, ...web.asked], isEmpty);
  });

  test('a picture host redirecting elsewhere is not followed', () async {
    Future<List<int>?> get(String to, [String? then]) => DioWebClient(Dio()..httpClientAdapter = _Redirect([to, ?then]))
        .getBytes('https://lh3.googleusercontent.com/a');
    expect(await get('https://evil.example/x.jpg'), isNull);
    expect(await get('https://yt3.googleusercontent.com/b'), isNotNull);
    expect(await get('/b'), isNotNull);
    expect(await get('https://evil.example/x.jpg', '/y'), isNull, reason: 'relative to the hop before');
    expect(await get('http://yt3.googleusercontent.com/b', 'https://yt3.googleusercontent.com/c'), isNull);
    expect(await get('https://yt3.googleusercontent.com/b', '/c'), isNotNull);
  });

  test('not allowed (setting, offline, mobile data): no request', () async {
    allowed = false;
    known = {'ana': _url};
    await visit(service(), ['ana', 'bea']);
    expect([...searched, ...web.asked], isEmpty);
    expect(limiter.waits, 0);
  });

  test('the network rule is the enrichment\'s', () {
    const s = AppSettings();
    const mobile = NetworkKind(metered: true);
    expect(artistPhotosAllowed(s, const NetworkKind()), isTrue);
    expect(artistPhotosAllowed(s, const NetworkKind(online: false)), isFalse);
    expect(artistPhotosAllowed(s, mobile), isFalse);
    expect(artistPhotosAllowed(s.copyWith(mobileDataEnrich: true), mobile), isTrue);
    expect(artistPhotosAllowed(s.copyWith(mobileData: true), mobile), isTrue);
    expect(artistPhotosAllowed(s.copyWith(autoEnrich: false), const NetworkKind()), isFalse);
  });

  test('one artist at a time; two callers share one download', () async {
    final gate = Completer<List<int>?>(), started = Completer<void>();
    web.bytes = (_) {
      if (!started.isCompleted) started.complete();
      return gate.future;
    };
    final s = service();
    final first = visit(s, ['ana', 'bea']);
    final second = visit(s, ['ana']);
    await started.future;
    expect((searched.length, web.asked.length), (1, 1));
    gate.complete(_jpeg);
    await Future.wait([first, second]);
    expect(searched, ['ana', 'bea']);
    expect(web.asked, hasLength(2));
  });

  test('leaving the page stops the rest, not what another page asked', () async {
    final gate = Completer<List<int>?>(), started = Completer<void>();
    web.bytes = (_) {
      if (!started.isCompleted) started.complete();
      return gate.future;
    };
    final s = service();
    final page = s.visit();
    final done = page.request([_a('ana'), _a('bea'), _a('cleo')]);
    final other = visit(s, ['cleo']);
    await started.future;
    page.close();
    gate.complete(_jpeg);
    await Future.wait([done, other]);
    expect(searched, ['ana', 'cleo']);
    expect(limiter.waits, 2, reason: 'a closed page takes no turn of the shared limiter');
  });

  test('a visit asks for ten artists at most; cached ones do not count', () async {
    await visit(service(), ['k0']);
    final keys = [for (var i = 0; i < 13; i++) 'k$i'];
    await visit(service(), keys);
    expect(searched, hasLength(11));
  });

  test('a corrupted or future state file is empty; gone artists are pruned', () async {
    for (final bad in ['{{{', '{"v":2,"pause":${DateTime(2026, 12, 25, 11).millisecondsSinceEpoch}}', '[1]']) {
      stateFile().writeAsStringSync(bad);
      search = (n) async => const [];
      searched.clear();
      await visit(service(), ['ana']);
      expect(searched, ['ana'], reason: bad);
    }
    live = {'bea'};
    await visit(service(), ['bea']);
    final state = jsonDecode(stateFile().readAsStringSync()) as Map;
    expect(state['v'], 1);
    expect((state['none'] as Map).keys, ['bea']);
  });

  test('covers cleared: the photo comes back at the next visit', () async {
    await visit(service(), ['ana']);
    await deleteDirRetrying(covers.dir);
    await visit(service(), ['ana']);
    expect(has('ana'), isTrue);
    expect(web.asked, hasLength(2));
  });

  test('the photo needs the full name, not just the first one', () async {
    for (final (name, part) in [('Earth, Wind & Fire', 'Earth'), ('Simon & Garfunkel', 'Simon'), ('Tyler, The Creator', 'Tyler')]) {
      expect(await exactArtistPicture(null, name, [_ref(part)]), isNull, reason: name);
      expect(await exactArtistPicture(null, name, [_ref(part), _ref(name)]), _url, reason: name);
    }
    expect(await exactArtistPicture(null, '!!!', [_ref('†††')]), isNull);
  });

  test('a cancelled download is cancelled', () async {
    final adapter = _Held();
    final cancel = CancelToken();
    final got = DioWebClient(Dio()..httpClientAdapter = adapter)
        .getBytes('https://lh3.googleusercontent.com/a', cancel: cancel);
    final check = expectLater(got, throwsA(isA<DioException>()));
    await adapter.started.future;
    cancel.cancel();
    await pumpEventQueue();
    adapter.release.complete();
    await check;
  });

  test('a body over the cap stops while it streams', () async {
    var sent = 0;
    final web = DioWebClient(Dio()..httpClientAdapter = _Chunks(() => sent++));
    expect(await web.getBytes('https://lh3.googleusercontent.com/a', maxBytes: 3000), isNull);
    expect(sent, lessThan(20));
  });
}

/// A hundred chunks of 1 kB, one per event-loop turn.
class _Chunks implements HttpClientAdapter {
  _Chunks(this.onChunk);
  final void Function() onChunk;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    Stream<Uint8List> body() async* {
      for (var i = 0; i < 100; i++) {
        onChunk();
        yield Uint8List(1024);
      }
    }

    return ResponseBody(body(), 200);
  }

  @override
  void close({bool force = false}) {}
}

/// Answers only when released.
class _Held implements HttpClientAdapter {
  final started = Completer<void>(), release = Completer<void>();

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    started.complete();
    await release.future;
    return ResponseBody(Stream.value(Uint8List.fromList(_jpeg)), 200);
  }

  @override
  void close({bool force = false}) {}
}

class _Redirect implements HttpClientAdapter {
  _Redirect(this.to);
  final List<String> to;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody(Stream.value(Uint8List.fromList(_jpeg)), 200, redirects: [for (final t in to) RedirectRecord(302, 'GET', Uri.parse(t))]);

  @override
  void close({bool force = false}) {}
}
