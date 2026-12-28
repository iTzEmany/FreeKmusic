import 'package:codecore/providers/discogs_providers.dart';
import 'package:codecore/providers/online_providers.dart' show discogsClientProvider, discogsKeyProvider;
import 'package:codecore/services/online/catalog/discogs_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_discogs.dart';

void main() {
  test('a refused key never replaces the working one', () async {
    final (client, store) = fakeDiscogs(FakeDiscogsAdapter((_) => (401, {})), token: 'Good');
    final c = ProviderContainer(
      overrides: [discogsKeyProvider.overrideWithValue(store), discogsClientProvider.overrideWithValue(client)],
    );
    addTearDown(c.dispose);
    final ops = c.read(discogsKeyOpsProvider);
    expect(await ops.test('Truncated'), DiscogsCheck.refused);
    expect((await store.read())!, (token: 'Good', refused: false));
    // The stored key itself refused: marked.
    expect(await ops.test(''), DiscogsCheck.refused);
    expect((await store.read())!, (token: 'Good', refused: true));
    // A refused typed key is never stored.
    await ops.test('Other');
    expect((await store.read())!, (token: 'Good', refused: true));
    await ops.remove();
    expect(await ops.test('Other'), DiscogsCheck.refused);
    expect(await store.read(), isNull);
  });
}
