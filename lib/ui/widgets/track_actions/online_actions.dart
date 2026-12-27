part of '../track_actions.dart';

/// Streamed (online) entries are not library rows: no favourites, tags,
/// playlists by id, edit, lyrics, details of a file or deletion. They can be
/// shared (the link of the video), downloaded, downloaded into a playlist, disliked or taken out of
/// the queue.
List<TrackActionGroup> onlineTrackActions(
  BuildContext outer,
  WidgetRef ref,
  Track track, {
  Track? row,
  Rect? anchor,
}) {
  final l = outer.l10n;
  final actions = ref.read(suggestionActionsProvider);
  void snack(String text) => showMsg(outer, text);
  final entry = ref.read(onlineEntriesProvider)?[QueueId(track.id)];
  final saved = entry != null && ref.read(trackStateProvider(entry.result.indexKey)) == TrackState.savedStream;

  final groups = [
    TrackActionGroup(l.groupCollection, [
      // Turns into «Rimuovi» as soon as the entry is in the library, also with the sheet open (R-93).
      if (entry != null && entryInLibrary(ref, track.id))
        TrackAction(
          Icons.check_circle_rounded,
          l.removeFromLibrary,
          () => removeFromLibraryMark(outer, [MarkSubject.online(entry.result)]),
        )
      else
        TrackAction(
          CatalogAction.library.icon,
          CatalogAction.library.label(l),
          () => downloadOnline(
            outer,
            inLibrary: entryInLibrary(ref, track.id),
            start: () => actions.downloadEntry(track.id),
          ),
        ),
      // Saved without a file: «Scarica» puts it on the device (the player keeps the entry's negative id).
      if (saved)
        TrackAction(
          CatalogAction.download.icon,
          l.ytDownloadOnDevice,
          () => downloadOnline(
            outer,
            inLibrary: false,
            start: () => ref.read(libraryAdderProvider).download(entry.result),
          ),
        ),
      TrackAction(CatalogAction.playlist.icon, CatalogAction.playlist.label(l), () async {
        final picked = await pickPlaylist(outer, ref);
        if (picked.isEmpty) return;
        final now = await actions.addToPlaylist(track.id, [for (final p in picked) p.id]);
        if (now != null) {
          snack(pickedAddedText(l, picked, now: now));
        } else if (outer.mounted) {
          snack(l.libraryAddFailed);
        }
      }),
    ]),
    TrackActionGroup(l.groupGoTo, [
      TrackAction(
        Icons.person_outline_rounded,
        l.goToArtist,
        () => goToArtists(
          outer,
          ref,
          artistsOfTrack(
            track,
            ref.read(onlineEntriesProvider)?[QueueId(track.id)]?.result,
            isLibraryArtist: _inLibrary(ref),
          ),
        ),
      ),
    ]),
    // Not saved yet: the entry's own video link; with a row, its «Condividi» is merged in below.
    if (row == null && entry != null)
      TrackActionGroup(l.groupOther, [
        _shareAction(outer, ref, track.copyWith(kind: kStreamKind, path: 'stream:${entry.result.indexKey}'), anchor),
      ]),
    TrackActionGroup(l.groupQueue, [
      if (ref.read(onlineEntriesProvider)?[QueueId(track.id)]?.suggested ?? false)
        TrackAction(
          Icons.thumb_down_outlined,
          l.suggestionDislike,
          () => showDislikeSheet(outer, ref, track.id),
        ),
      TrackAction(
        Icons.remove_circle_outline_rounded,
        l.removeFromQueueAction,
        () => actions.remove(track.id),
      ),
    ]),
  ];
  if (row == null) return groups;
  // The row's own actions that neither touch the queue nor delete a file; same-titled groups merge.
  final extra = [
    for (final g in trackActions(outer, ref, row, anchor: anchor))
      TrackActionGroup(g.title, [for (final a in g.actions) if (a.onOnlineEntry) a]),
  ].where((g) => g.actions.isNotEmpty);
  return [
    for (final g in groups)
      TrackActionGroup(g.title, [
        ...g.actions,
        for (final x in extra.where((x) => x.title == g.title)) ...x.actions,
      ]),
    for (final x in extra)
      if (!groups.any((g) => g.title == x.title)) x,
  ];
}

TrackAction _shareAction(BuildContext outer, WidgetRef ref, Track track, Rect? anchor) => TrackAction(
  CatalogAction.share.icon,
  CatalogAction.share.label(outer.l10n),
  () => shareTracks(outer, ref, SharedKind.track, track.title, [track], subtitle: track.artist, origin: anchor),
  onStreamRow: true,
  onOnlineEntry: true,
);

/// A radio in the queue is not a track: it can be saved in «Le mie radio» (or
/// taken out), the song on air looked up, and the station taken out of the
/// queue. No favourites, downloads, playlists or tags.
List<TrackActionGroup> radioTrackActions(
  BuildContext outer,
  WidgetRef ref,
  Track track,
  RadioStation station,
) {
  final l = outer.l10n;
  final saved = ref.read(savedRadioIdsProvider).contains(station.id);
  final onAir = ref.read(audioHandlerProvider).onAir;
  final isCurrent = ref.read(currentTrackProvider).value?.id == track.id;
  return [
    TrackActionGroup(l.groupCollection, [
      TrackAction(
        saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        saved ? l.radioUnsave : l.radioSave,
        () => toggleSavedRadio(outer, ref, station),
      ),
      if (isCurrent && onAir != null && kEnableYoutube)
        TrackAction(
          Icons.search_rounded,
          l.radioSearchSong,
          () async => searchOnAir(outer, ref, onAir),
        ),
      if (station.homepage.isNotEmpty)
        TrackAction(Icons.public_rounded, l.radioSite, () => openStationSite(outer, station.homepage)),
      TrackAction(CatalogAction.share.icon, CatalogAction.share.label(l), () => _shareStation(ref, station)),
      TrackAction(Icons.info_outline_rounded, l.radioInfo, () => RadioStationSheet.show(outer, station)),
    ]),
    TrackActionGroup(l.groupQueue, [
      TrackAction(
        Icons.remove_circle_outline_rounded,
        l.removeFromQueueAction,
        () => ref.read(suggestionActionsProvider).remove(track.id),
      ),
    ]),
  ];
}

Future<void> _shareStation(WidgetRef ref, RadioStation s) async {
  try {
    final address = s.homepage.isNotEmpty ? s.homepage : s.streamUrl;
    await ref.read(externalShareProvider).shareText('${s.name}\n$address', subject: s.name);
  } on Object catch (e, st) {
    AppLog.w('radio share failed', e, st);
  }
}
