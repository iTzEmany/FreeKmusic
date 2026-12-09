import 'dart:convert';

import 'package:codecore/providers/cover_picker_providers.dart';
import 'package:codecore/providers/online_providers.dart';
import 'package:codecore/services/net/web_client.dart';
import 'package:codecore/services/online/catalog/deezer_client.dart';
import 'package:codecore/services/online/catalog/itunes_client.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// A 1x1 red PNG.
final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');

class _Web implements WebClient {
  final asked = <String>[];

  @override
  Future<List<int>?> getBytes(String url, {int maxBytes = 5 * 1024 * 1024, CancelToken? cancel}) async {
    asked.add(url);
    return url.contains('missing') ? null : _png;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Deezer implements DeezerClient {
  _Deezer(this.found);
  final Object found; // a list of covers, or an error to throw

  @override
  Future<List<({String title, String url})>> albumCovers(String album, String artist, {CancelToken? cancel}) async =>
      found is List<({String title, String url})> ? found as List<({String title, String url})> : throw found;

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

class _Itunes implements ItunesClient {
  _Itunes(this.found);
  final List<({String title, String url})> found;

  @override
  Future<List<({String title, String url})>> albumCovers(String album, String artist, {CancelToken? cancel}) async => found;

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError('${i.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const q = (album: 'Jazz', artist: 'Queen');

  Future<List<CoverProposal>> proposals(_Web web, Object deezer, List<({String title, String url})> itunes) async {
    final c = ProviderContainer(overrides: [
      webClientProvider.overrideWithValue(web),
      deezerClientProvider.overrideWithValue(_Deezer(deezer)),
      itunesClientProvider.overrideWithValue(_Itunes(itunes)),
    ]);
    addTearDown(c.dispose);
    c.listen(coverProposalsProvider(q), (_, _) {}); // autoDispose: stay alive until read
    return c.read(coverProposalsProvider(q).future);
  }

  test('a failing source does not take the other one away; the size is the decoded one', () async {
    final web = _Web();
    final got = await proposals(web, StateError('deezer down'), [(title: 'Jazz (iTunes)', url: 'https://i/1.png')]);
    expect([for (final p in got) p.label], ['Jazz (iTunes)']);
    expect((got.single.width, got.single.height), (1, 1));
  });

  test('covers that cannot be downloaded are skipped, the others keep their source order', () async {
    final got = await proposals(_Web(), [(title: 'D1', url: 'https://d/1.png'), (title: 'D2', url: 'https://d/missing.png')],
        [(title: 'I1', url: 'https://i/1.png')]);
    expect([for (final p in got) p.label], ['D1', 'I1']);
  });

  test('only a few covers per source are downloaded', () async {
    final web = _Web();
    await proposals(web, [for (var i = 0; i < 20; i++) (title: 'D$i', url: 'https://d/$i.png')], const []);
    expect(web.asked, hasLength(coverProposalsPerSource));
  });
}
