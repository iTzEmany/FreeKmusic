import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show isEpisodeRow;
import '../../l10n/l10n_ext.dart';
import '../../providers/track_ops.dart';
import '../../providers/settings_providers.dart';
import '../../providers/ui_providers.dart' show openLikedEpisodesProvider;
import '../theme/tokens.dart';
import 'confirm.dart';
import 'show_msg.dart';

/// Toggles the favourite flag and shows a single "Undo" snackbar that
/// restores the state of the last change.
Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  Track track,
) async {
  final r = await ref.read(trackOpsProvider).toggleFavorite(track.id);
  if (r == null || !context.mounted) return;
  if (!isEpisodeRow(track.kind, track.albumKey)) return showFavoriteUndo(context, ref, r);
  if (!ref.read(settingsProvider).showUndoSnackbar) return;
  // Taken now: the player may be gone when «Apri» is tapped.
  final liked = ref.read(openLikedEpisodesProvider.notifier);
  showEpisodeLikedSnack(context, r, onOpen: liked.request);
}

/// An episode's heart says where it goes (266.8): its own words, «Apri» and «Annulla».
void showEpisodeLikedSnack(
  BuildContext context,
  ({bool added, Future<void> Function() undo}) r, {
  required VoidCallback onOpen,
}) {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  showSnackOn(
    messenger,
    r.added ? l.podcastLiked : l.podcastUnliked,
    action: SnackBarAction(label: l.undo, onPressed: r.undo),
    extra: TextButton(
      key: const ValueKey('open-liked'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).snackBarTheme.actionTextColor,
        minimumSize: const Size(CcDims.gap48, CcDims.gap48),
      ),
      onPressed: () {
        messenger.hideCurrentSnackBar();
        onOpen();
      },
      child: Text(l.sharedFileOpen),
    ),
  );
}

void showFavoriteUndo(
  BuildContext context,
  WidgetRef ref,
  ({bool added, Future<void> Function() undo}) r,
) {
  if (!ref.read(settingsProvider).showUndoSnackbar) return;
  final l = context.l10n;
  showUndoSnack(
    context,
    r.added ? l.addedToFavorites : l.removedFromFavorites,
    r.undo,
  );
}
