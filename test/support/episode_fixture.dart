import 'dart:io';

import 'package:codecore/core/podcast/episode_details.dart';
import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/podcast/episode_info_store.dart';
import 'package:codecore/data/repositories/podcast_repository.dart';
import 'package:codecore/providers/episode_details_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'package:codecore/ui/screens/now_playing/episode_links.dart';
import 'package:codecore/ui/screens/now_playing/episode_menu.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

const kTestEpisodeTitle = 'Miami, 16 febbraio 1998: la notte del guardiano e le chiavi mai trovate, prima parte';

const _chapters = [
  EpisodeChapter(Duration.zero, 'Prima di cominciare'),
  EpisodeChapter(Duration(minutes: 2, seconds: 40), 'La telefonata'),
  EpisodeChapter(Duration(minutes: 11, seconds: 45), 'Il porto di notte'),
  EpisodeChapter(Duration(minutes: 20, seconds: 15), 'Il guardiano'),
  EpisodeChapter(Duration(minutes: 28, seconds: 5), 'Le chiavi'),
  EpisodeChapter(Duration(minutes: 38, seconds: 25), 'Cosa resta'),
];

const _description =
    'Una telefonata arriva alla capitaneria poco dopo le due.\n\n2:40 La telefonata\n11:45 Il porto di notte\n\n'
    'Documenti e fotografie sono nella pagina dell’episodio.';

/// A saved podcast of three episodes; the middle one is the one to play.
class EpisodeFixture {
  EpisodeFixture._(this.track, this.overrides);

  final Track track;
  final List<Override> overrides;

  static Future<EpisodeFixture> create(
    WidgetTester tester,
    Harness h,
    Directory dir, {
    bool chapters = true,
    bool description = true,
    bool many = false,
  }) async {
    final store = EpisodeInfoStore(() async => dir.path);
    final repo = PodcastRepository(h.db, info: store);
    final track = await tester.runAsync(() async {
      PodcastEpisodeInfo episode(String guid, String title, int day, {bool main = false}) => PodcastEpisodeInfo(
        guid: guid,
        title: title,
        audioUrl: 'https://pod.test/$guid.mp3',
        publishedAt: DateTime(2026, 12, day, 12),
        duration: const Duration(minutes: 45, seconds: 36),
        description: main && description ? _description : null,
        link: main ? 'https://pod.test/page' : null,
        chapters: main && chapters ? _chapters : const [],
        links: main && description ? const [EpisodeLink('pagina dell’episodio', 'https://pod.test/page')] : const [],
      );
      final id = await repo.subscribe(
        'https://pod.test/feed',
        PodcastFeed(
          title: 'Voci di costa',
          episodes: [
            episode('next', 'Miami, seconda parte', 10),
            episode('main', kTestEpisodeTitle, 3, main: true),
            episode('old', 'Milano, 14 maggio 1977', 1),
            if (many) ...[episode('newest', 'Il più nuovo', 20), episode('oldest', 'Il più vecchio', 0)],
          ],
        ),
        now: 1,
      );
      final main = (await repo.episodeByGuid(id, 'main'))!;
      return repo.playableTrack(main.id);
    });
    return EpisodeFixture._(track!, [
      episodeLinksProvider.overrideWithValue(episodeLinks),
      episodeInfoStoreProvider.overrideWithValue(store),
      chaptersFetcherProvider.overrideWithValue((url, cancel) async => throw StateError('no network in tests')),
    ]);
  }
}
