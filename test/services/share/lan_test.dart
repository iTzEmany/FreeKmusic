import 'dart:async';
import 'dart:io';

import 'package:codecore/services/share/lan_client.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:codecore/services/online/youtube_service.dart' show DownloadProgress;
import 'package:codecore/services/share/offers.dart' show OfferItem;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';

void main() {
  late Directory tmp;
  late File audio;
  late List<ShareEntry> entries;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('lan');
    audio = File(p.join(tmp.path, 'a.mp3'))
      ..writeAsBytesSync(List.generate(1000, (i) => i % 256));
    entries = [
      ShareEntry(
          id: 1,
          path: audio.path,
          title: 'Song',
          artist: 'Band',
          album: 'Alb',
          sizeBytes: 1000,
          durationMs: 1000,
          ext: 'mp3'),
    ];
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  group('range parser', () {
    test('valid forms', () {
      final a = parseRange('bytes=0-99', 1000);
      expect((a.start, a.end), (0, 99));
      final b = parseRange('bytes=900-', 1000);
      expect((b.start, b.end), (900, 999));
      final c = parseRange('bytes=-100', 1000);
      expect((c.start, c.end), (900, 999));
      expect(parseRange(null, 1000).isFull, true);
      expect(parseRange('bytes=10-5000', 1000).end, 999);
    });
    test('invalid forms', () {
      for (final h in ['bytes=1000-', 'bytes=50-10', 'bytes=-', 'items=0-1', 'bytes=-0']) {
        expect(identical(parseRange(h, 1000), RangeResult.invalid), true, reason: h);
      }
    });
  });

  group('handler', () {
    Handler make({LanGuard? guard}) => buildShareHandler(
          entries: entries,
          guard: guard ?? LanGuard(pin: '123456'),
          deviceName: 'Test',
          clientIp: (_) => '10.0.0.5',
        );
    Request req(String path, {String? pin, String? range}) => Request(
          'GET',
          Uri.parse('http://x/$path'),
          headers: {
            'X-Pin': ?pin,
            'Range': ?range,
          },
        );

    test('wrong PIN -> 401, missing id -> 404, bad range -> 416', () async {
      final h = make();
      expect((await h(req('manifest', pin: '000000'))).statusCode, 401);
      expect((await h(req('file/99', pin: '123456'))).statusCode, 404);
      expect((await h(req('file/abc', pin: '123456'))).statusCode, 404);
      expect(
          (await h(req('file/1', pin: '123456', range: 'bytes=5000-'))).statusCode,
          416);
    });

    test('a path in place of the id never reaches the filesystem', () async {
      final r = await make()(req('file/..%2F..%2Fetc%2Fpasswd', pin: '123456'));
      expect(r.statusCode, 404);
    });

    test('range returns 206 with the right bytes', () async {
      final r = await make()(req('file/1', pin: '123456', range: 'bytes=10-19'));
      expect(r.statusCode, 206);
      expect(r.headers['content-range'], 'bytes 10-19/1000');
      final bytes = await r.read().expand((c) => c).toList();
      expect(bytes, List.generate(10, (i) => 10 + i));
    });

    test('five failures block the IP for 60 s, even with the right PIN', () async {
      var now = DateTime(2026, 1, 1);
      final guard = LanGuard(pin: '123456', now: () => now);
      final h = make(guard: guard);
      for (var i = 0; i < 5; i++) {
        await h(req('manifest', pin: '000000'));
      }
      expect((await h(req('manifest', pin: '123456'))).statusCode, 429);
      now = now.add(const Duration(seconds: 61));
      expect((await h(req('manifest', pin: '123456'))).statusCode, 200);
    });
  });

  group('server + client over loopback', () {
    late LanServer server;
    late ShareInfo info;

    setUp(() async {
      server = LanServer();
      info = await server.start(
          entries: entries, host: '127.0.0.1', deviceName: 'Test PC');
    });
    tearDown(() => server.stop());

    test('a malformed manifest entry is skipped, not an uncaught crash', () async {
      final dio = Dio()
        ..httpClientAdapter = _FixedAdapter(
            '[{"id":1,"title":"Ok"},{"id":2,"title":"${'x' * 5000}"},{"id":3,"title":5}]');
      final list = await LanClient(dio: dio).manifest('127.0.0.1', 1, '123456');
      expect(list.map((t) => t.title), ['Ok']);
    });

    test('a manifest entry with a missing or mistyped id is skipped', () async {
      final dio = Dio()
        ..httpClientAdapter = _FixedAdapter('[{"id":1,"title":"Ok"},{"title":"NoId"},{"id":"7","title":"StrId"},{"id":2.5,"title":"Dbl"}]');
      final list = await LanClient(dio: dio).manifest('127.0.0.1', 1, '123456');
      expect(list.map((t) => t.title), ['Ok']);
    });

    test('hello, manifest, download', () async {
      final c = LanClient();
      expect((await c.hello('127.0.0.1', info.port)).name, 'Test PC');
      final list = await c.manifest('127.0.0.1', info.port, info.pin);
      expect(list.single.title, 'Song');
      final out = Directory(p.join(tmp.path, 'out'));
      String? path;
      await for (final e
          in c.download('127.0.0.1', info.port, info.pin, list.single, out)) {
        path = e.path ?? path;
      }
      expect(p.basename(path!), 'Band - Song.mp3');
      expect(File(path).readAsBytesSync(), audio.readAsBytesSync());
      expect(out.listSync().where((f) => f.path.endsWith('.part')), isEmpty);

      // Second download never overwrites.
      String? second;
      await for (final e
          in c.download('127.0.0.1', info.port, info.pin, list.single, out)) {
        second = e.path ?? second;
      }
      expect(p.basename(second!), 'Band - Song (2).mp3');
    });

    test('wrong PIN is reported', () async {
      expect(
          () => LanClient().manifest('127.0.0.1', info.port, '000000'),
          throwsA(isA<LanException>()
              .having((e) => e.error, 'error', LanError.wrongPin)));
    });

    test('cancel leaves no .part', () async {
      final out = Directory(p.join(tmp.path, 'out2'));
      final cancel = CancelToken();
      final list = await LanClient().manifest('127.0.0.1', info.port, info.pin);
      cancel.cancel();
      await LanClient()
          .download('127.0.0.1', info.port, info.pin, list.single, out,
              cancel: cancel)
          .drain<void>();
      expect(out.existsSync() ? out.listSync() : [], isEmpty);
    });

    test('after stop the server no longer answers', () async {
      await server.stop();
      expect(() => LanClient().hello('127.0.0.1', info.port),
          throwsA(isA<LanException>()));
    });
  });

  group('received stream cap (F-106)', () {
    late HttpServer srv;
    setUp(() async {
      srv = await HttpServer.bind('127.0.0.1', 0);
      srv.listen((req) async {
        try {
          for (var i = 0; i < 50; i++) {
            req.response.add(List.filled(100, 1)); // chunked: no Content-Length
            await req.response.flush();
          }
          await req.response.close();
        } on Object {
          // the client hung up
        }
      });
    });
    tearDown(() => srv.close(force: true));

    Future<Object?> receive(int declared, Directory out) async {
      final item = OfferItem(id: 1, title: 'T', artist: 'A', sizeBytes: declared, ext: 'mp3');
      try {
        await LanClient().downloadOfferItem('127.0.0.1', srv.port, 'o', 't', item, out).drain<void>();
      } on Object catch (e) {
        return e;
      }
      return null;
    }

    test('a stream over its declared size is cut and the .part removed', () async {
      final out = Directory(p.join(tmp.path, 'cap1'));
      expect(await receive(1000, out), isA<ReceiveTooLarge>());
      expect(out.listSync(), isEmpty, reason: 'no .part and no placeholder');
    });

    test('a declared size above the ceiling is refused before any byte is written', () async {
      final out = Directory(p.join(tmp.path, 'cap2'));
      expect(await receive(maxReceiveBytes + 1, out), isA<ReceiveTooLarge>());
      expect(out.listSync(), isEmpty);
    });

    test('a stream of exactly its declared size is kept', () async {
      final out = Directory(p.join(tmp.path, 'cap3'));
      expect(await receive(5000, out), isNull);
      expect(out.listSync().map((f) => p.basename(f.path)), ['A - T.mp3']);
    });
  });

  group('receive robustness', () {
    late HttpServer srv;
    late Directory out;
    // Per test: how the fake sender answers.
    var chunks = 5, chunkSize = 100, pauseMs = 0;
    int? contentLength;
    setUp(() async {
      chunks = 5;
      chunkSize = 100;
      pauseMs = 0;
      contentLength = null;
      out = Directory(p.join(tmp.path, 'rob'));
      srv = await HttpServer.bind('127.0.0.1', 0);
      srv.listen((req) async {
        try {
          if (contentLength != null) req.response.contentLength = contentLength!;
          for (var i = 0; i < chunks; i++) {
            req.response.add(List.filled(chunkSize, 1));
            await req.response.flush();
            if (pauseMs > 0) await Future<void>.delayed(Duration(milliseconds: pauseMs));
          }
          await req.response.close();
        } on Object {
          // the client hung up
        }
      });
    });
    tearDown(() => srv.close(force: true));

    OfferItem item(int size) => OfferItem(id: 1, title: 'T', artist: 'A', sizeBytes: size, ext: 'mp3');
    Stream<DownloadProgress> receive(int size, {CancelToken? cancel}) =>
        LanClient().downloadOfferItem('127.0.0.1', srv.port, 'o', 't', item(size), out, cancel: cancel);
    List<String> left() => out.existsSync() ? out.listSync().map((f) => p.basename(f.path)).toList() : [];

    test('a short chunked body (no Content-Length) fails and removes the .part', () async {
      await expectLater(receive(1000).drain<void>(), throwsA(isA<LanException>()));
      expect(left(), isEmpty);
    });

    test('Content-Length wins over the declared size', () async {
      contentLength = 500;
      await receive(1000).drain<void>();
      expect(left(), ['A - T.mp3']);
      expect(File(p.join(out.path, 'A - T.mp3')).lengthSync(), 500);
    });

    test('CancelToken cancelled mid-stream leaves the folder empty', () async {
      chunks = 100;
      chunkSize = 10000;
      pauseMs = 20;
      final cancel = CancelToken();
      await receive(1000000, cancel: cancel).map((e) {
        if (e.received > 0) cancel.cancel();
        return e;
      }).drain<void>();
      expect(left(), isEmpty);
    });

    test('subscription cancel mid-stream leaves the folder empty', () async {
      chunks = 20;
      chunkSize = 100000;
      pauseMs = 20;
      contentLength = 2000000;
      final first = Completer<void>();
      final sub = receive(2000000).listen((_) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;
      await sub.cancel();
      expect(left(), isEmpty);
    });

    test('over the 2 GiB ceiling: refused, nothing left', () async {
      contentLength = null;
      await expectLater(receive(maxReceiveBytes + 1).drain<void>(), throwsA(isA<ReceiveTooLarge>()));
      expect(left(), isEmpty);
    });
  });

  test('sendOffer over TLS closes its per-call client, plain HTTP does not create one', () async {
    final clients = <_RecClient>[];
    await HttpOverrides.runZoned(() async {
      await expectLater(
        LanClient().sendOffer('127.0.0.1', 1, const {}, tlsPort: 1),
        throwsA(isA<LanException>()),
      );
    }, createHttpClient: (_) {
      final c = _RecClient();
      clients.add(c);
      return c;
    });
    expect(clients, isNotEmpty);
    expect(clients.where((c) => c.closedForce == true), isNotEmpty);
  });

  test('address parsing', () {
    expect(LanClient.parseAddress('192.168.1.5:8080')!.port, 8080);
    expect(LanClient.parseAddress('http://pc.local:9/x')!.host, 'pc.local');
    expect(LanClient.parseAddress('nonsense'), isNull);
    expect(LanClient.parseAddress('h:99999'), isNull);
  });
}

/// An HttpClient that refuses every request and remembers how it was closed.
class _RecClient implements HttpClient {
  bool? closedForce;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => Future.error(const SocketException('refused'));

  @override
  Future<HttpClientRequest> open(String method, String host, int port, String path) =>
      Future.error(const SocketException('refused'));

  @override
  void close({bool force = false}) => closedForce = force;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FixedAdapter implements HttpClientAdapter {
  _FixedAdapter(this.body);
  final String body;
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? s, Future<void>? c) async =>
      ResponseBody.fromString(body, 200, headers: {Headers.contentTypeHeader: ['application/json']});
  @override
  void close({bool force = false}) {}
}
