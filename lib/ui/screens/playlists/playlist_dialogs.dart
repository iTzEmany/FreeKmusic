import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/playlist_delete_providers.dart';
import '../../widgets/confirm.dart' show showUndoSnack;
import '../../widgets/playlist_sheet.dart';
import '../../widgets/prompt_name.dart';

/// What to say after adding [total] tracks of which [added] were new. One
/// track keeps the short message; several say how many were already there.
String addedToPlaylistText(
  AppLocalizations l, {
  required int total,
  required int added,
  required String name,
}) {
  final skipped = total - added;
  if (added == 0) return l.allAlreadyInPlaylist(name);
  if (total == 1) return l.addedToPlaylist(name);
  if (skipped == 0) return l.addedToPlaylistMany(added, name);
  return l.addedToPlaylistSkipped(added, skipped, name);
}

/// Bottom sheet to add tracks to an existing or a new playlist (the shared
/// [showPlaylistSheet]). Resolves to true when they were added.
Future<bool> showAddToPlaylistSheet(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
) async => await showPlaylistSheet(context, tracks: tracks) != null;

/// Asks for a new name and hands it to [save] (a blank name is never saved).
/// Returns the saved name, or null when cancelled. Shared by the page and the list menu.
Future<String?> renamePlaylistDialog(BuildContext context, String current, Future<void> Function(String) save) async {
  final l = context.l10n;
  final n = await promptName(
    context,
    initial: current,
    confirmLabel: l.save,
    title: l.renamePlaylist,
    hint: l.playlistName,
  );
  if (n == null) return null;
  await save(n);
  return n;
}

/// Deletes without asking: the playlist leaves every list at once and comes
/// back with «Annulla» within 10 s (D-784). Call before popping the page: the
/// snackbar belongs to the root messenger and stays on the list below.
void deletePlaylistWithUndo(BuildContext context, WidgetRef ref, PlaylistRef target) {
  final pending = ref.read(pendingPlaylistDeletesProvider.notifier)..request(target);
  showUndoSnack(context, context.l10n.playlistDeleted, () => pending.undo(target), duration: playlistDeleteDelay);
}
