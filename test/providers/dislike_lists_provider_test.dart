import 'package:codecore/providers/dislike_lists_provider.dart';
import 'package:codecore/providers/dislike_store_provider.dart';
import 'package:codecore/services/shuffle_plus/dislike_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wait_until.dart';
import '../support/temp_dir.dart';

void main() {
  test('dislikeListsProvider gives the lists again after each change of the store', () async {
    final store = DislikeStore(file: tempFileFn('dislikes.json'), writeDelay: const Duration(days: 1));
    final c = ProviderContainer(overrides: [dislikeStoreProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    final seen = <DislikeLists>[];
    c.listen(dislikeListsProvider, (_, now) {
      if (now.hasValue) seen.add(now.requireValue);
    }, fireImmediately: true);

    final first = await c.read(dislikeListsProvider.future);
    expect(first.tracks, isEmpty);
    expect(first.artists, isEmpty);

    store.blockTrack(const DislikedTrack(videoId: 'v1', title: 'Song', artist: 'Band'));
    store.blockArtist(const DislikedArtist(key: 'band', name: 'Band'));
    await waitUntil(() => seen.last.tracks.isNotEmpty && seen.last.artists.isNotEmpty, reason: 'the lists follow the store');

    expect([for (final t in seen.last.tracks) t.videoId], ['v1']);
    expect([for (final a in seen.last.artists) a.key], ['band']);
  });
}
