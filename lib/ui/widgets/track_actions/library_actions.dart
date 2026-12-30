part of '../track_actions.dart';

/// The single model of the track actions, used by the bottom sheet (mobile:
/// long press, ⋮) and by the pointer menu (desktop: right click).
/// [outer] is the context the effects (snackbars, pages) are tied to.
List<TrackActionGroup> trackActions(
  BuildContext outer,
  WidgetRef ref,
  Track track, {
  Track? row,
  bool isDownloadedFile = false,
  Rect? anchor, // the row's rectangle, when the menu was opened from one (a share sheet on iPad/desktop)
}) {
  final radio = radioOfTrackRead(ref, track);
  if (radio != null) return radioTrackActions(outer, ref, track, radio);
  if (track.queueId.isOnline) return onlineTrackActions(outer, ref, track, row: row, anchor: anchor);
  final l = outer.l10n;
  final ctrl = ref.read(playerControllerProvider);

  Future<void> goToAlbum() async {
    final albums = await ref.read(albumsProvider.future);
    final found = albums.where((a) => a.albumKey == track.albumKey).firstOrNull;
    if (found == null || !outer.mounted) return;
    ShellNav.openInLibrary(outer, ref, AlbumDetailScreen(album: found));
  }

  Future<void> goToArtist() => goToArtists(
    outer,
    ref,
    libraryArtists(track, isLibraryArtist: _inLibrary(ref)),
  );

  Future<void> artistOnYoutubeMusic() => openYtmArtist(
    outer,
    ref,
    track.artist!.trim(),
    open: (page) => ShellNav.openInLibrary(outer, ref, page),
  );

  final state = ref.read(trackStateProvider(trackStateKey(track)));
  final streamKey = track.kind == kStreamKind ? keyOfStreamPath(track.path) : null;
  final streaming = ref.read(libraryAdderProvider).streaming;
  // A shadow row not saved yet keeps the short menu; a saved one has the full menu (D-696).
  final unsavedShadow = streamKey != null && state == TrackState.online;
  // The same rule as `freeSpaceCandidates`: the very file the app downloaded, not the one playing.
  // Not from `state`: the row's `#id` key may have no listener (an autoDispose read reads «online»).
  final playingId = ref.read(audioHandlerProvider).currentTrack?.id;
  final playingRow = playingId == null ? null : ref.read(onlineEntriesProvider)?[QueueId(playingId)]?.trackId;
  final inDownloads = track.kind == kMusicKind &&
      !track.missing &&
      playingId != track.id &&
      playingRow != track.id &&
      isDownloadedFile;

  final groups = [
    TrackActionGroup(l.groupQueue, [
      if (track.resumePositionMs != null)
        TrackAction(
          Icons.restart_alt_rounded,
          l.restartFromBeginning,
          () async {
            // The bookmark goes first: the player reads it when it loads the track.
            await ref.read(trackOpsProvider).setResumePosition(track.id, null);
            await ctrl.playFromList([track], 0);
          },
          onStreamRow: true,
        ),
      TrackAction(CatalogAction.queue.icon, CatalogAction.queue.label(l), () async {
        final added = await ctrl.addToQueue(track.id);
        if (outer.mounted) showQueued(outer, added);
      }, onStreamRow: true),
      if (isDesktop && track.kind != kStreamKind)
        TrackAction(Icons.hearing_rounded, l.previewTrack, () async {
          await ref.read(previewProvider.notifier).start(track);
        }),
    ]),
    TrackActionGroup(l.groupCollection, [
      // An unsaved shadow row in streaming mode joins the library without a file: never next to «Scarica».
      if (unsavedShadow && streaming)
        TrackAction(
          CatalogAction.library.icon,
          CatalogAction.library.label(l),
          () => downloadOnline(
            outer,
            inLibrary: false,
            start: () => ref.read(libraryAdderProvider).add(streamResultOfRow(streamKey, track)),
          ),
          onStreamRow: true,
        ),
      // «Scarica» saves too (D-695) and promotes the row to a file.
      if (streamKey != null && state != TrackState.downloaded && !(unsavedShadow && streaming))
        TrackAction(
          CatalogAction.download.icon,
          streaming ? l.ytDownloadOnDevice : l.ytDownload,
          () => downloadOnline(
            outer,
            inLibrary: false,
            start: () => ref.read(libraryAdderProvider).download(streamResultOfRow(streamKey, track)),
          ),
          onStreamRow: true,
        ),
      // The whole file, this once (R-391).
      if (track.trimStartMs != null || track.trimEndMs != null)
        TrackAction(Icons.content_cut_rounded, l.listenWhole, () async {
          final h = ref.read(audioHandlerProvider);
          var i = h.queueIds.indexWhere((q) => q.value == track.id);
          if (i < 0) {
            await ctrl.playFromList([track], 0);
            i = h.currentIndex;
          }
          await h.skipToQueueItemFull(i);
        }),
      TrackAction(
        track.isFavorite
            ? Icons.favorite_rounded
            : Icons.favorite_border_rounded,
        track.isFavorite ? l.removeFromFavorites : l.bulkAddToFavorites,
        () => toggleFavorite(outer, ref, track),
        onOnlineEntry: true,
      ),
      TrackAction(
        CatalogAction.playlist.icon,
        CatalogAction.playlist.label(l),
        () async => showAddToPlaylistSheet(outer, ref, [track]),
      ),
      // Only a file the app downloaded itself (a user's mp3 is never touched).
      if (inDownloads)
        TrackAction(Icons.cleaning_services_rounded, l.freeSpaceTitle, () async {
          final ok = await showConfirm(
            outer,
            title: l.freeSpaceConfirmTitle,
            body: l.freeSpaceConfirmBody(1),
            confirmLabel: l.freeSpaceTitle,
            destructive: true,
          );
          if (!ok || !outer.mounted) return;
          final report = await (await ref.read(freeSpaceServiceProvider.future)).freeSpace([track.id]);
          if (!outer.mounted) return;
          showMsg(
            outer,
            report.freedIds.isEmpty
                ? l.freeSpaceFailed(1)
                : l.freeSpaceDone(report.freedIds.length, formatBytes(report.freedBytes, Localizations.localeOf(outer).toString())),
          );
        }),
    ]),
    TrackActionGroup(l.groupGoTo, [
      TrackAction(Icons.album_outlined, l.goToAlbum, goToAlbum, onOnlineEntry: true),
      if ((track.artist ?? '').trim().isNotEmpty)
        TrackAction(Icons.person_outline_rounded, l.goToArtist, goToArtist),
      if (kEnableYoutube && (track.artist ?? '').trim().isNotEmpty)
        TrackAction(
          Icons.smart_display_rounded,
          l.ytmArtistOnYoutubeMusic,
          artistOnYoutubeMusic,
        ),
    ]),
    TrackActionGroup(l.groupEdit, [
      TrackAction(
        Icons.edit_outlined,
        l.editInfo,
        () async => showTrackEditDialog(outer, track),
        onOnlineEntry: true,
      ),
      if (track.kind != kEpisodeKind && track.id > 0)
        TrackAction(Icons.sell_outlined, l.fieldGenre, () async => showGenreSheet(outer, [track])),
      // Songs only, streamed saved ones too (R-434).
      if (track.kind != kEpisodeKind && track.id > 0 && (track.kind != kStreamKind || track.saved))
        TrackAction(Icons.speed_rounded, l.traitsEditTitle, () async => showTraitsSheet(outer, [track]),
            onOnlineEntry: true),
      // Songs only (not episodes), and only where the file's length is known (R-381).
      if (track.kind != kEpisodeKind && track.id > 0 && track.durationMs > 0)
        TrackAction(Icons.content_cut_rounded, l.trimMenuEntry, () async => showTrimSheet(outer, track)),
      if (track.kind == kMusicKind) ...[
        TrackAction(
          Icons.image_outlined,
          l.coverChange,
          () => showCoverPicker(
            outer,
            save: (ops, bytes, mime) =>
                ops.setTrackCover(track.id, bytes, mime),
            online: (track.album ?? '').trim().isEmpty
                ? null
                : (album: track.album!, artist: track.artist ?? ''),
          ),
        ),
        if (track.coverSource > 0)
          TrackAction(
            Icons.restore_rounded,
            l.coverRestoreOriginal,
            () => ref.read(coverOpsProvider).restoreTrackCover(track.id),
          ),
      ],
      TrackAction(
        Icons.travel_explore_rounded,
        l.searchWeb,
        () async => showEnrichPreview(outer, track),
      ),
      // A file the app holds; the download needs yt-dlp (full flavor only, D-794).
      if (track.kind == kMusicKind && !track.missing && ref.read(betterVersionAvailableProvider))
        TrackAction(Icons.high_quality_outlined, l.betterMenu, () async => showBetterVersionSheet(outer, track)),
    ]),
    TrackActionGroup(l.groupOther, [
      // A saved stream leaves the library only: it stays in its playlists and the history (D-524).
      if (track.kind == kStreamKind && track.saved && keyOfStreamPath(track.path) != null)
        TrackAction(
          Icons.check_circle_rounded,
          l.removeFromLibrary,
          () => removeFromLibraryMark(outer, [MarkSubject.of(track)!]),
          onStreamRow: true,
        ),
      // From Now Playing's ⋯ (the playing track's menu), where the equalizer is.
      if (ref.read(equalizerProvider) != null &&
          ref.read(currentTrackProvider).value?.id == track.id)
        TrackAction(Icons.equalizer_rounded, l.equalizer, () async {
          ShellNav.openOnTop<void>(outer, ref, const EqualizerScreen());
        }),
      _shareAction(outer, ref, track, anchor),
      if (track.kind != kStreamKind)
        TrackAction(
          Icons.devices_rounded,
          l.sendToDeviceMenu,
          () async => DevicesSheet.show(outer, trackIds: [track.id]),
        ),
      TrackAction(Icons.info_outline_rounded, l.details, () async {
        await showTrackDetails(outer, track);
      }, onStreamRow: true),
      TrackAction(
        Icons.visibility_off_outlined,
        track.excludeFromStats ? l.includeInStats : l.excludeFromStats,
        () async {
          // From the stored flag, not the Track the menu was opened with (it may be stale).
          final r = await ref.read(trackOpsProvider).toggleExcludeFromStats(track.id);
          if (r != null && outer.mounted) showUndoSnack(outer, r.excluded ? l.statsExcludedDone(1) : l.statsIncludedDone(1), r.undo);
        },
      ),
      if (isDesktop && track.kind != kStreamKind)
        TrackAction(
          Icons.folder_open_rounded,
          l.showInFolder,
          () async => revealInFolder(track.path),
        ),
      // The file itself, not just a list: music only (episodes have their own
      // cleanup).
      if (track.kind == kMusicKind)
        TrackAction(Icons.delete_forever_rounded, l.deleteFromDevice, () async {
          await confirmAndDeleteTracks(outer, ref, [track]);
        }, destructive: true),
    ]),
  ];
  // A streamed shadow row (kind 2) keeps only queue actions and Details; so
  // does a podcast episode not downloaded yet (a row on an address), which has no file to act on.
  if (!unsavedShadow &&
      !(track.kind == kEpisodeKind && isRemoteEpisodePath(track.path))) {
    return groups;
  }
  return [
    for (final g in groups)
      if (g.actions.any((a) => a.onStreamRow))
        TrackActionGroup(
          g.title,
          g.actions.where((a) => a.onStreamRow).toList(),
        ),
  ];
}

/// A menu is being prepared (a double tap, or two rows tapped within the check, must not open two sheets).
