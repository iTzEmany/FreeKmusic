part of '../track_actions.dart';

/// The menu of an online row: play after, queue, playlist, download, artist
/// (R-16). With a Jam on, the controller sends it to the shared queue (D-89).
List<TrackAction> onlineResultActions(
  BuildContext outer,
  WidgetRef ref,
  YtResult r,
) {
  final l = outer.l10n;
  final ctrl = ref.read(playerControllerProvider);
  bool inLibrary() => ref.read(libraryAdderProvider).alreadyThere(r.id, r.source);
  return [
    // Saves the result as a streamed row (no download, D-781) and hearts it; again, only the heart goes.
    TrackAction(Icons.favorite_border_rounded, l.favorite, () async {
      final res = await ref.read(trackOpsProvider).favoriteOnline(r);
      if (!outer.mounted) return;
      if (res == null) return showMsg(outer, l.libraryAddFailed);
      if (!ref.read(settingsProvider).showUndoSnackbar) return;
      showUndoSnack(outer, res.added ? l.addedToFavorites : l.removedFromFavorites, res.undo);
    }),
    TrackAction(CatalogAction.queue.icon, CatalogAction.queue.label(l), () async {
      final full = ctrl.jamQueueFull;
      await ctrl.enqueueOnline(r);
      if (outer.mounted) showQueued(outer, full ? jamFullResult : null);
    }),
    TrackAction(CatalogAction.playlist.icon, CatalogAction.playlist.label(l), () async {
      final picked = await pickPlaylist(outer, ref);
      if (picked.isEmpty || !outer.mounted) return;
      final now = await ref
          .read(libraryAdderProvider)
          .add(r, tag: addToPlaylistTag([for (final p in picked) p.id]));
      if (outer.mounted) {
        showMsg(outer, now == null ? l.libraryAddFailed : pickedAddedText(l, picked, now: now));
      }
    }),
    // The same as the mark on the cover.
    if (ref.read(inLibraryOfProvider)(r.id, r.source))
      TrackAction(
        Icons.check_circle_rounded,
        l.removeFromLibrary,
        () => removeFromLibraryMark(outer, [MarkSubject.online(r)]),
      )
    else
      TrackAction(
        CatalogAction.library.icon,
        CatalogAction.library.label(l),
        () => downloadOnline(outer, inLibrary: inLibrary(), start: () => ref.read(libraryAdderProvider).add(r)),
      ),
    // In device mode «Aggiungi» already downloads; a saved stream still has no file.
    if (ref.read(libraryAdderProvider).streaming || ref.read(trackStateProvider(r.indexKey)) == TrackState.savedStream)
      TrackAction(
        CatalogAction.download.icon,
        l.ytDownloadOnDevice,
        // A saved stream is no file: only a downloaded one blocks it.
        () => downloadOnline(
          outer,
          inLibrary: ref.read(trackStateProvider(r.indexKey)) == TrackState.downloaded,
          start: () => ref.read(libraryAdderProvider).download(r),
        ),
      ),
    TrackAction(
      Icons.person_outline_rounded,
      l.goToArtist,
      () => goToArtists(outer, ref, onlineArtists(r)),
    ),
    if ((r.albumId ?? '').isNotEmpty)
      TrackAction(
        Icons.album_outlined,
        l.goToAlbum,
        () async => ShellNav.open<void>(outer, OnlineAlbumScreen(browseId: r.albumId!)),
      ),
    TrackAction(Icons.info_outline_rounded, l.details, () async {
      await showTrackDetails(outer, _streamTrackOf(r));
    }),
    _shareAction(outer, ref, _streamTrackOf(r), null),
  ];
}

/// A throwaway streamed row of [r] for the details sheet and the share: never stored.
Track _streamTrackOf(YtResult r) => Track(hiddenByFolder: false, excludeFromStats: false,
  saved: false,
  coverSource: 0,
  id: 0,
  path: streamPathOf(r.indexKey),
  title: r.title,
  artist: displayArtist(r),
  album: r.album,
  albumKey: 'stream|${r.indexKey}',
  durationMs: r.duration?.inMilliseconds ?? 0,
  format: '',
  sizeBytes: 0,
  mtimeMs: 0,
  hasCover: false,
  coverKey: null,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: kStreamKind,
  addedAt: DateTime.now().millisecondsSinceEpoch,
  playCount: 0,
);

Future<void> showOnlineActions(
  BuildContext context,
  WidgetRef ref,
  YtResult r, {
  Offset? at,
}) {
  final actions = onlineResultActions(context, ref, r);
  if (at != null && isDesktop) {
    return showContextMenu(context, at, menuGroups([TrackActionGroup('', actions)]));
  }
  return showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                r.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                r.artists.isEmpty ? r.channel : r.artists.join(', '),
              ),
            ),
            for (final a in actions)
              ListTile(
                leading: Icon(a.icon),
                title: Text(a.label),
                onTap: () {
                  Navigator.of(sheet).pop();
                  a.run();
                },
              ),
          ],
        ),
      ),
    ),
  );
}
