// Fase 266: the heart of the players on an episode says where it goes.
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/ui/widgets/favorite_actions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

void main() {
  testWidgets('an episode gets its own message with «Apri», not the one of tracks', (tester) async {
    final h = await Harness.create(tester, tracks: 1);
    final track = await tester.runAsync(() async {
      final repo = PodcastRepository(h.db);
      final id = await repo.subscribe(
        'https://x/f',
        const PodcastFeed(title: 'Alpha', episodes: [PodcastEpisodeInfo(guid: 'g', title: 'Uno', audioUrl: 'https://x/u.mp3')]),
        now: 1,
      );
      final row = (await repo.watchEpisodes(id).first).single;
      return repo.playableTrack(row.episode.id);
    });
    await h.pump(
      tester,
      Scaffold(
        body: Consumer(builder: (context, ref, _) => TextButton(onPressed: () => toggleFavorite(context, ref, track!), child: const Text('cuore'))),
      ),
    );
    await tester.tap(find.text('cuore'));
    await pumpUntil(tester, () => find.text('Episodio tra quelli che ti piacciono').evaluate().isNotEmpty);
    expect(find.text('Aggiunto ai preferiti'), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    final box = ProviderScope.containerOf(tester.element(find.text('cuore')));
    await tester.tap(find.byKey(const ValueKey('open-liked')));
    expect(box.read(openLikedEpisodesProvider), 1);
    await h.dispose(tester);
  });
}
