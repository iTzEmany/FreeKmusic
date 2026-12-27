import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';

/// The episode player's way to the podcast screens. They import the player back,
/// so it does not import them (cycle ratchet): episode_menu.dart fills this in.
typedef EpisodeLinks = ({
  Future<void> Function(BuildContext context, WidgetRef ref, Track track, {Offset? at}) playerMenu,
  Future<void> Function(BuildContext context, WidgetRef ref, EpisodeRow row, Podcast podcast) actions,
  void Function(BuildContext context, WidgetRef ref, int podcastId) openPodcast,
});

final episodeLinksProvider = Provider<EpisodeLinks>((ref) => throw UnimplementedError('overridden in main.dart'));
