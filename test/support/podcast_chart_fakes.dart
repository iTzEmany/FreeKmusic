import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/services/podcast/apple_podcasts.dart';
import 'package:codecore/services/podcast/podcast_world_chart.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Search › Podcast with a finished «Nel mondo» of long names and the categories, no network.
List<Override> podcastChartOverrides() => [
  podcastWorldChartProvider.overrideWith(
    (ref) => Stream.value(
      WorldChart(
        entries: [
          for (var i = 1; i <= 12; i++)
            PodcastChartEntry(appleId: '$i', name: 'Un podcast dal nome piuttosto lungo $i', author: 'Un autore dal nome lungo'),
        ],
        countries: 10,
        done: true,
        oldest: DateTime(2026, 12, 19, 18, 20),
      ),
    ),
  ),
  podcastGenresProvider.overrideWith(
    (ref) async => const [
      PodcastGenre('1314', 'Religion & Spirituality'),
      PodcastGenre('1512', 'Health & Fitness'),
      PodcastGenre('1324', 'Society & Culture'),
    ],
  ),
];
