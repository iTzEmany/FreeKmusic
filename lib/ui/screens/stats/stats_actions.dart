import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../data/repositories/stats_queries.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../../providers/track_ops.dart';
import '../../../services/covers/artist_photo_service.dart' show ArtistPhotoVisit;
import '../../shell/shell_nav.dart';
import '../library/album_detail_screen.dart';
import '../library/artist_screen.dart';

enum RankKind { artists, tracks, albums }

/// Opens [page] once: after the first tap this page is no longer the current one.
void openOnce(BuildContext context, Widget page) {
  if (ModalRoute.of(context)?.isCurrent ?? true) ShellNav.open<void>(context, page);
}

/// Asks for the photos of the artists on screen; safe to repeat in a build.
void requestPhotos(ArtistPhotoVisit? visit, List<RankedItem> artists) {
  visit
      ?.request([for (final a in artists) (key: a.key, name: a.name ?? '')])
      .catchError((Object e, StackTrace st) => AppLog.w('artist photos request failed', e, st))
      .ignore();
}

/// What a tap on row [i] does; null when the item is not in the library any
/// more. Call it from a build: it watches the library lists.
VoidCallback? rankTap(BuildContext context, WidgetRef ref, RankKind kind, List<RankedItem> items, int i) {
  final item = items[i];
  switch (kind) {
    case RankKind.tracks:
      if (!item.available) return null;
      return () => playRanking(ref, [for (final t in items) ?int.tryParse(t.key)], int.parse(item.key));
    case RankKind.artists:
      final artist = ref.watch(artistsProvider).value?.where((a) => a.key == item.key).firstOrNull;
      return artist == null ? null : () => openOnce(context, ArtistDetailScreen(artist: artist));
    case RankKind.albums:
      final album = ref.watch(albumsProvider).value?.where((a) => a.albumKey == item.key).firstOrNull;
      return album == null ? null : () => openOnce(context, AlbumDetailScreen(album: album));
  }
}

/// Plays the ranking [ids] from [id]; a track that no longer loads (or can not
/// be played) is skipped, and if the tapped one is gone nothing starts.
Future<void> playRanking(WidgetRef ref, List<int> ids, int id) async {
  try {
    final ctrl = ref.read(playerControllerProvider);
    // byIds keeps the order asked for and drops the ids that are gone.
    final loaded = await ref.read(trackOpsProvider).byIds(ids);
    final tracks = [
      for (final t in loaded)
        if (!t.missing && !t.ignored) t,
    ];
    final at = tracks.indexWhere((t) => t.id == id);
    if (at < 0) return;
    await ctrl.playFromList(tracks, at, context: const PlayContext(PlayContextKind.library));
  } on Object catch (e, st) {
    AppLog.e('play a ranking failed', e, st);
  }
}
