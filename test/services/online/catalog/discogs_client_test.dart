import 'package:codecore/services/online/catalog/discogs_client.dart';
import 'package:codecore/services/online/net/http_client.dart' show RateLimitedException;
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_discogs.dart';

void main() {
  test('«Prova la chiave»: 200 works, 401 refused, anything else could not check', () async {
    final a = FakeDiscogsAdapter((_) => (200, {'username': 'x'}));
    final (client, _) = fakeDiscogs(a, token: null);
    expect(await client.check('SecretToken123'), DiscogsCheck.works);
    expect(a.sent.single.uri.toString(), 'https://api.discogs.com/oauth/identity');
    expect(a.sent.single.headers['Authorization'], 'Discogs token=SecretToken123');
    a.answer = (_) => (401, {'message': 'Invalid consumer token.'});
    expect(await client.check('bad'), DiscogsCheck.refused);
    a.answer = (_) => (503, {});
    expect(await client.check('bad'), DiscogsCheck.unreachable);
  });

  test('without a key no request leaves; a refused key stays refused', () async {
    final a = FakeDiscogsAdapter((_) => (401, {}));
    final (none, _) = fakeDiscogs(a, token: null);
    expect(await none.master(1), isNull);
    expect(await none.albumLabels('a', 'b'), isNull);
    expect(a.sent, isEmpty);
    final (client, store) = fakeDiscogs(a);
    expect(await client.master(1), isNull);
    expect((await store.read())!.refused, isTrue);
    await client.master(1);
    expect(a.sent, hasLength(1), reason: 'no retry storm');
    await store.save(' new ');
    expect((await store.read())!, (token: 'new', refused: false));
    await store.remove();
    expect(await store.read(), isNull);
  });

  test('429 rests a minute', () async {
    var now = DateTime(2026);
    final a = FakeDiscogsAdapter((_) => (429, {}));
    final (client, _) = fakeDiscogs(a, now: () => now);
    await expectLater(client.master(1), throwsA(isA<RateLimitedException>()));
    await expectLater(client.master(1), throwsA(isA<RateLimitedException>()));
    expect(a.sent, hasLength(1));
    a.answer = (_) => (200, {'notes': 'Notes'});
    now = now.add(const Duration(seconds: 61));
    expect(await client.master(1), 'Notes');
  });
}
