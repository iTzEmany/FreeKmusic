// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'Changes stay in the library only; the files are not touched. You can change this in Settings, “Save edits inside the music files”.';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Scan';

  @override
  String get noTracks => 'No tracks. Choose a folder and scan.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get permissionDenied => 'Audio read permission denied';

  @override
  String get permissionExplain =>
      'FreeKmusic needs permission to read audio files to show your music.';

  @override
  String get navLibrary => 'Library';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSettings => 'Settings';

  @override
  String get tracks => 'Tracks';

  @override
  String get albums => 'Albums';

  @override
  String get artists => 'Artists';

  @override
  String get searchHint => 'Search';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get sortBy => 'Sort by';

  @override
  String get addMusicFolder => 'Add your music folder';

  @override
  String get addFolder => 'Add folder';

  @override
  String get folders => 'Music folders';

  @override
  String get refreshLibrary => 'Refresh library';

  @override
  String get removeFolder => 'Remove folder';

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String get unknownAlbum => 'Unknown album';

  @override
  String get variousArtists => 'Various artists';

  @override
  String get play => 'Play';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get queue => 'Queue';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get nothingPlaying => 'Nothing playing';

  @override
  String get mute => 'Mute';

  @override
  String get scanning => 'Scanning…';

  @override
  String get emptyQueue => 'The queue is empty';

  @override
  String get noResults => 'No results';

  @override
  String get sortDefault => 'Default';

  @override
  String get sortPersonal => 'Personal order';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortArtist => 'Artist';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortYear => 'Year';

  @override
  String get sortAdded => 'Recently added';

  @override
  String get sortDuration => 'Duration';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String albumsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString albums',
      one: '1 album',
    );
    return '$_temp0';
  }

  @override
  String playlistsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String artistsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString artists',
      one: '1 artist',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'No tracks';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get undo => 'Undo';

  @override
  String get favoritesEmptyTitle => 'No favourites yet';

  @override
  String get favoritesEmptyHelp =>
      'Tap the heart on a track and it shows up here.';

  @override
  String get openAllTracks => 'Open all tracks';

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get create => 'Create';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get rename => 'Rename';

  @override
  String get noPlaylists => 'No playlists. Create one.';

  @override
  String get addToPlaylist => 'Add to playlist…';

  @override
  String addedToPlaylist(String name) {
    return 'Added to “$name”';
  }

  @override
  String get addToQueue => 'Add to queue';

  @override
  String get addedToQueue => 'Added to queue';

  @override
  String get favorite => 'Favorite';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get removeFromList => 'Remove';

  @override
  String get editInfo => 'Edit data';

  @override
  String get details => 'Details';

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get detailPath => 'Path';

  @override
  String get detailFormat => 'Format';

  @override
  String get detailSize => 'Size';

  @override
  String get detailDuration => 'Duration';

  @override
  String get detailAdded => 'Added on';

  @override
  String get detailPlays => 'Plays';

  @override
  String get close => 'Close';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldArtist => 'Artist';

  @override
  String get fieldAlbum => 'Album';

  @override
  String get fieldAlbumArtist => 'Album artist';

  @override
  String get fieldYear => 'Year';

  @override
  String get fieldTrackNumber => 'Track number';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get restoreFromFile => 'Restore from file tags';

  @override
  String get titleRequired => 'Title cannot be empty';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeNotte => 'Purple night';

  @override
  String get themeOled => 'Pure black';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get textSmall => 'Small';

  @override
  String get textNormal => 'Normal';

  @override
  String get textLarge => 'Large';

  @override
  String get settingsCompact => 'Tighter lists';

  @override
  String get settingsReducedMotion => 'Reduce animations';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get rescanNow => 'Look for new tracks';

  @override
  String get coverCacheCleared => 'Cover cache cleared';

  @override
  String get settingsOnline => 'Online';

  @override
  String get settingsPageAppearance => 'Appearance';

  @override
  String get settingsPagePlayback => 'Playback';

  @override
  String get settingsPageLibrary => 'Library';

  @override
  String get settingsPageOnline => 'Online and downloads';

  @override
  String get settingsPageNetwork => 'Network and devices';

  @override
  String get settingsPageBackup => 'Backup';

  @override
  String get settingsPageAdvanced => 'About and help';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders folders',
      one: '1 folder',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks tracks',
      one: '1 track',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String summaryTrusted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices',
      one: '1 device',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'same volume';

  @override
  String get summaryBackup => 'Export and restore the library';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Open Playback';

  @override
  String get autoEnrich => 'Complete new tracks automatically';

  @override
  String get autoEnrichHint =>
      'Look up metadata and covers online for new tracks';

  @override
  String get autoLyrics => 'Automatic lyrics';

  @override
  String get autoLyricsHint => 'Download lyrics from LRCLIB for new tracks';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get licenses => 'Licenses';

  @override
  String get aboutLicenseGpl => 'License: GNU GPLv3';

  @override
  String get removeFromLibrary => 'Remove from library';

  @override
  String get ignore => 'Ignore';

  @override
  String get retry => 'Retry';

  @override
  String scanFailed(String error) {
    return 'Scan failed: $error';
  }

  @override
  String playbackError(String reason, String title) {
    return 'Cannot play “$title”: $reason';
  }

  @override
  String get reasonFileMissing => 'file not found';

  @override
  String get reasonUnplayable => 'file cannot be played';

  @override
  String get reasonNotInLibrary => 'track not in library';

  @override
  String get reasonOnlineUnavailable => 'online track not available';

  @override
  String get reasonEpisodeUnavailable =>
      'episode not available, check your connection';

  @override
  String get reasonAgeRestricted =>
      'age-restricted video, no audio track found';

  @override
  String get searchWeb => 'Search info online';

  @override
  String get enrichPreviewTitle => 'Information preview';

  @override
  String get apply => 'Apply';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get userEditedLocked => 'Edited by you: will not be overwritten';

  @override
  String get fieldCover => 'Cover';

  @override
  String get fieldLyrics => 'Lyrics';

  @override
  String get fieldCuriosity => 'Trivia';

  @override
  String get enrichAlbum => 'Enrich album';

  @override
  String get enrichLibrary => 'Complete the data of all tracks';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated updated, $notFound not found';
  }

  @override
  String get enrichBusy => 'An enrichment is already running';

  @override
  String get enrichNothingToDo =>
      'Nothing to enrich: no track is missing anything';

  @override
  String get serviceUnavailable => 'Service unavailable, try again later';

  @override
  String get lyrics => 'Lyrics';

  @override
  String get searchLyrics => 'Search lyrics';

  @override
  String get noLyrics => 'No lyrics available';

  @override
  String get lyricsNotFound => 'Lyrics not found';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get sourceWikipedia => 'Source: Wikipedia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Search or paste a link';

  @override
  String get ytDownload => 'Download';

  @override
  String get listenAction => 'Listen';

  @override
  String get ytAlreadyInLibrary => 'Already in library';

  @override
  String get ytNoResults => 'No results';

  @override
  String get ytDownloading => 'Downloading';

  @override
  String get ytErrUnavailable => 'Video unavailable (age/region/private)';

  @override
  String get ytErrNetwork => 'Network unavailable';

  @override
  String get ytErrChanged =>
      'YouTube changed something: update the app or package';

  @override
  String get ytNoFolder => 'Add a music folder first';

  @override
  String get ytLegal =>
      'Personal use only. Respect copyright and the terms of YouTube.';

  @override
  String get useDefaultFolder => 'Use the device Music folder';

  @override
  String get ytErrToolMissing =>
      'yt-dlp not found: install it (pip install -U yt-dlp) and retry';

  @override
  String get ytErrRateLimited =>
      'YouTube asked to slow down: try again in a few minutes';

  @override
  String get playlistChangeCover => 'Change cover';

  @override
  String get playlistRemoveCover => 'Remove cover';

  @override
  String get coverTooLarge => 'Image too large (max 4 MB)';

  @override
  String get addSongs => 'Add tracks';

  @override
  String addNSongs(int count) {
    return 'Add ($count)';
  }

  @override
  String get allSongsInPlaylist => 'All tracks are already in the playlist';

  @override
  String get shareTitle => 'Connect by hand';

  @override
  String get shareAll => 'Whole library';

  @override
  String get sharePick => 'Choose tracks';

  @override
  String get shareStart => 'Start sharing';

  @override
  String get shareStop => 'Stop';

  @override
  String get shareActive => 'Sharing is on';

  @override
  String get shareAddress => 'Address';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Connect';

  @override
  String shareDownloadSelected(int count) {
    return 'Download selected ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Track $done of $total';
  }

  @override
  String shareDone(int count) {
    return '$count tracks received';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String get shareErrUnreachable =>
      'Device unreachable: check address and Wi-Fi';

  @override
  String get shareErrPin => 'Wrong PIN';

  @override
  String get shareErrBlocked => 'Too many attempts: retry in a minute';

  @override
  String get shareErrNotCodecore => 'Not a FreeKmusic device';

  @override
  String get shareErrFailed =>
      'Transfer failed. Check the connection and try again.';

  @override
  String get shareNoNetwork => 'No local network found';

  @override
  String get shareFirewall =>
      'Windows may ask for firewall permission the first time.';

  @override
  String get shareHint =>
      'Start here, then type address and PIN on the other device. Same Wi-Fi.';

  @override
  String get shareAction => 'Share';

  @override
  String get shareCopied => 'Text copied to the clipboard';

  @override
  String get sendToDeviceMenu => 'Send to a device';

  @override
  String get shareDeviceName => 'Device name';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String sleepMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get sleepEndOfTrack => 'At end of track';

  @override
  String get sleepCancel => 'Cancel timer';

  @override
  String get pause => 'Pause';

  @override
  String get nextTrack => 'Next track';

  @override
  String get previousTrack => 'Previous track';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatModeOff => 'Repeat: off';

  @override
  String get repeatModeAll => 'Repeat: all';

  @override
  String get repeatModeOne => 'Repeat: track';

  @override
  String get back => 'Back';

  @override
  String get seekPosition => 'Position in the track';

  @override
  String get normalizeVolume => 'Same volume for every track';

  @override
  String get normalizeVolumeHint => 'Levels the tracks recorded louder';

  @override
  String get searchingDevices => 'Looking for devices on the network…';

  @override
  String get noDevicesHint =>
      'No device found. On the other device, open the app on the same network and turn on “Receive from the local network”.';

  @override
  String sendToDevice(String name) {
    return 'Send to $name';
  }

  @override
  String offerSent(String name) {
    return 'Request sent to $name';
  }

  @override
  String get offerChooseFirst => 'Choose the tracks to send first';

  @override
  String get sentRequests => 'Sent requests';

  @override
  String get receivedRequests => 'Received requests';

  @override
  String get offerPending => 'Waiting for a reply';

  @override
  String get offerAccepted => 'Accepted';

  @override
  String get offerDeclined => 'Declined';

  @override
  String get offerCancelled => 'Cancelled';

  @override
  String get offerExpired => 'Expired';

  @override
  String get offerDone => 'Completed';

  @override
  String get offerFailed => 'Failed';

  @override
  String incomingTitle(String name) {
    return '$name wants to send you tracks';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count tracks, $size MB';
  }

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String receivingProgress(int done, int total) {
    return 'Receiving $done/$total';
  }

  @override
  String get receiveFromLan => 'Receive from the local network';

  @override
  String get receiveFromLanHint =>
      'Makes this device visible and receives requests even in the background. On Android it shows a permanent notification you can use to turn it off';

  @override
  String get receiveServiceTitle => 'FreeKmusic is visible on the network';

  @override
  String get receiveServiceText =>
      'Ready to receive tracks from nearby devices';

  @override
  String get receiveServiceDisable => 'Turn off';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'Waiting for $name to accept…';
  }

  @override
  String jamDeclined(String name) {
    return '$name declined the Jam';
  }

  @override
  String jamBusy(String name) {
    return '$name already has a Jam running';
  }

  @override
  String get jamUnreachable => 'Device unreachable';

  @override
  String jamIncomingTitle(String name) {
    return '$name wants to start a Jam';
  }

  @override
  String get jamIncomingBody => 'Listen together from a shared queue.';

  @override
  String get jamQueue => 'Shared queue';

  @override
  String get jamModeHost => 'Host’s queue';

  @override
  String get jamModeTogether => 'Shared turns';

  @override
  String get jamModeGuestHint => 'The host chooses the queue mode';

  @override
  String get jamSuggested => 'Suggested';

  @override
  String get jamEmpty => 'Queue tracks from the library or from search';

  @override
  String jamOnlineFailed(String title) {
    return 'Could not add “$title” to the Jam';
  }

  @override
  String jamAddedBy(String name) {
    return 'added by $name';
  }

  @override
  String get jamJumpHere => 'Jump here';

  @override
  String get jamYou => 'you';

  @override
  String get jamGuest => 'Guest';

  @override
  String get jamAddToJam => 'Add to Jam';

  @override
  String jamAdded(int count) {
    return 'Added to the Jam: $count';
  }

  @override
  String get jamOutput => 'Audio output';

  @override
  String get jamOutputHere => 'This device';

  @override
  String get jamEnd => 'End Jam';

  @override
  String get jamLeave => 'Leave Jam';

  @override
  String get jamEnded => 'The Jam has ended';

  @override
  String get jamLost => 'Connection lost';

  @override
  String get jamNothingPlaying => 'Nothing playing';

  @override
  String get jamUnavailable => 'Unavailable';

  @override
  String get jamPlaying => 'Jam is active';

  @override
  String get jamOpen => 'Open Jam';

  @override
  String jamSynced(int ms) {
    return 'In sync, offset $ms ms';
  }

  @override
  String get jamSyncing => 'Aligning the sound…';

  @override
  String get renamePlaylist => 'Rename playlist';

  @override
  String get confirmRemoveFolderTitle => 'Remove the folder?';

  @override
  String get confirmClearCoversTitle => 'Clear the cover cache?';

  @override
  String get confirmClearCoversBody => 'Covers are rebuilt at the next scan.';

  @override
  String get confirmRestoreTitle => 'Restore from the file tags?';

  @override
  String get confirmRestoreBody =>
      'Your edits to this track are replaced with the data in the file.';

  @override
  String get removedFromPlaylist => 'Removed from the playlist';

  @override
  String get removedFromQueue => 'Removed from the queue';

  @override
  String get ytSearchPrompt => 'Search for a track or paste a link';

  @override
  String get loadFailed => 'Couldn’t load the data. Try again.';

  @override
  String get artistLoadingSongs => 'Loading tracks…';

  @override
  String get artistTopMissing => 'Top tracks unavailable';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get devicesTitle => 'Devices';

  @override
  String get devicesJamActive => 'Active Jam';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n people',
      one: 'Jam, 1 person',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Receive from the local network';

  @override
  String get devicesVisibleHint =>
      'To receive tracks or start a Jam, other devices need to see you on the network.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Send';

  @override
  String get devicesMore => 'IP, PIN and receiving';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'Playing from';

  @override
  String get playContextSearch => 'Search';

  @override
  String get allTracks => 'All tracks';

  @override
  String get trackInfo => 'Details';

  @override
  String get searchCuriosity => 'Look up trivia';

  @override
  String get copyLink => 'Copy link';

  @override
  String get moreActions => 'More actions';

  @override
  String get sleepChipEnd => 'end of track';

  @override
  String get yourLibrary => 'Your library';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Playlist with $n tracks',
      one: 'Playlist with 1 track',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Recently played';

  @override
  String get sortAddedRecently => 'Recently added';

  @override
  String get sortTitleAToZ => 'Title A–Z';

  @override
  String get sortMostPlayed => 'Most played';

  @override
  String get sortTrackCount => 'Number of tracks';

  @override
  String get sortAscending => 'Ascending';

  @override
  String get sortDescending => 'Descending';

  @override
  String get viewAsGrid => 'Show as grid';

  @override
  String get viewAsList => 'Show as list';

  @override
  String get kindAlbum => 'Album';

  @override
  String get kindArtist => 'Artist';

  @override
  String get kindPlaylist => 'Playlist';

  @override
  String discN(int n) {
    return 'Disc $n';
  }

  @override
  String durationMinutes(int n) {
    return '$n min';
  }

  @override
  String tracksAndDuration(String tracks, String duration) {
    return '$tracks, $duration';
  }

  @override
  String get mostPlayed => 'Most played';

  @override
  String get albumsSection => 'Albums';

  @override
  String get editOrder => 'Edit order';

  @override
  String get finishEditing => 'Done';

  @override
  String get removeFromPlaylistAction => 'Remove from playlist';

  @override
  String get noTracksInPlaylist => 'This playlist is empty';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get resumeAreaTrack => 'Track';

  @override
  String get homeResume => 'Jump back in';

  @override
  String get homeTopTracks => 'Most played';

  @override
  String get homeRediscover => 'Rediscover';

  @override
  String get homeShuffleAll => 'Shuffle everything';

  @override
  String homeShuffleAllSub(String tracks, String hours) {
    return '$tracks, $hours';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
      zero: 'under an hour',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Just added';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Track $n of $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source: track $n of $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min left',
      one: '1 min left',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Show recently added tracks';

  @override
  String get showAll => 'All';

  @override
  String get recentSearches => 'Recent searches';

  @override
  String get genresTitle => 'Genres';

  @override
  String get gotIt => 'Got it';

  @override
  String get searchEmptyLibrary => 'No results in your library';

  @override
  String get ytInfoTooltip => 'About usage';

  @override
  String removeRecentSearch(String query) {
    return 'Remove “$query” from recent searches';
  }

  @override
  String get groupGoTo => 'Go to';

  @override
  String get goToAlbum => 'Go to album';

  @override
  String get goToArtist => 'Go to artist';

  @override
  String get groupQueue => 'Queue';

  @override
  String get groupCollection => 'Collection';

  @override
  String get groupEdit => 'Edit';

  @override
  String get groupOther => 'More';

  @override
  String get queueNowPlaying => 'Now playing';

  @override
  String get queueNext => 'Next up';

  @override
  String get queueClear => 'Clear';

  @override
  String get queueCleared => 'Queue cleared';

  @override
  String get jamHostTag => 'host';

  @override
  String get jamSeekInvalid => 'That position is not valid for this track';

  @override
  String get jamEndConfirmTitle => 'End the Jam for everyone?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'The $n guests will be disconnected and the shared queue closed.',
      one: 'The guest will be disconnected and the shared queue closed.',
      zero: 'The shared queue will be closed.',
    );
    return '$_temp0';
  }

  @override
  String get jamEndConfirmAction => 'End';

  @override
  String jamParticipantsLabel(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n participants: $names',
      one: '1 participant: $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'No Jam in progress';

  @override
  String get activityTitle => 'Activity';

  @override
  String activityScan(int done, int total) {
    return 'Scanning: $done of $total';
  }

  @override
  String get activityScanIdle => 'Scanning';

  @override
  String activityEnrich(int done, int total) {
    return 'Enriching: $done of $total';
  }

  @override
  String activityDownload(String title) {
    return 'Download, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Sending to $name, $n tracks';
  }

  @override
  String get activityNone => 'No activity';

  @override
  String get importPhaseSearching => 'Searching…';

  @override
  String importPhaseDownloading(int percent) {
    return 'Downloading $percent %';
  }

  @override
  String get importPhaseRetry => 'Retrying shortly';

  @override
  String get importPhaseEnriching => 'Enriching…';

  @override
  String get importPhaseDownloadStart => 'Downloading…';

  @override
  String get importFilterAll => 'All';

  @override
  String get importFilterActive => 'In progress';

  @override
  String get importFilterProblems => 'Need you';

  @override
  String get importFilterDone => 'Done';

  @override
  String get importRowsNone => 'No tracks here';

  @override
  String get activityLog => 'Log';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Nothing to show yet';

  @override
  String logImport(String name) {
    return 'Import «$name»';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done of $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'YouTube asked for a break: resuming at $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'No network: trying again at $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Import “$name” paused';
  }

  @override
  String get downloadsNotificationTitle => 'Downloading';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n activities running';
  }

  @override
  String get removeAll => 'Remove all';

  @override
  String get csvImportMenu => 'Import from Exportify (CSV)';

  @override
  String get csvImportIntroTitle => 'Import a playlist';

  @override
  String get csvImportStep2 =>
      'Tap “Get Started” and sign in with your Spotify account.';

  @override
  String get csvImportNote =>
      'FreeKmusic looks for the tracks in your library and downloads the others from YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Only tracks already in your library will be linked.';

  @override
  String get csvImportCopy => 'Copy address';

  @override
  String get csvImportCopied => 'Address copied';

  @override
  String get csvImportPick => 'Choose file';

  @override
  String get csvImportNotExportify =>
      'Unrecognised format. Choose a CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) or an M3U/M3U8/XSPF playlist.';

  @override
  String get csvImportReadFailed => 'The file could not be read.';

  @override
  String get csvImportPreviewTitle => 'Import playlist';

  @override
  String get csvImportName => 'Playlist name';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total tracks, $known already in library, $todo to download';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n rows ignored (podcasts or local files)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Estimated time: about $minutes min';
  }

  @override
  String get csvImportExists => 'A playlist with this name already exists';

  @override
  String get csvImportUpdate =>
      'Update the existing one (adds only new tracks)';

  @override
  String get csvImportNew => 'Create a new playlist';

  @override
  String get csvImportGo => 'Import';

  @override
  String get csvImportStarted => 'Import started: follow it in Activity';

  @override
  String activityImport(String name, int done, int total) {
    return 'Import “$name”: $done of $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Import “$name”: paused, $done of $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing not found',
      one: '1 not found',
    );
    return 'Import: $done of $total, $review to review, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing not found',
      one: '1 not found',
    );
    return 'Import paused: $done of $total, $review to review, $_temp0';
  }

  @override
  String get csvImportReview => 'Review';

  @override
  String get csvImportResume => 'Resume';

  @override
  String get csvImportPause => 'Pause';

  @override
  String get csvImportCancelTitle => 'Cancel the import?';

  @override
  String get csvImportCancelBody =>
      'Tracks already downloaded stay in the playlist.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added added',
      one: '1 added',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing not found',
      one: '1 not found',
    );
    return 'Import finished: $_temp0, $review to review, $_temp1';
  }

  @override
  String get csvImportFailing => 'Too many errors in a row: import paused';

  @override
  String get csvImportReviewTitle => 'To fix';

  @override
  String get csvImportRetryAll => 'Retry all';

  @override
  String get csvImportSkip => 'Skip';

  @override
  String get csvImportManual => 'Search manually';

  @override
  String get csvImportNothing => 'Nothing to review.';

  @override
  String get csvImportDownload => 'Download';

  @override
  String get csvImportCancelGo => 'Cancel import';

  @override
  String get exportLog => 'Export diagnostics';

  @override
  String get exportLogHint =>
      'Text file without personal paths, network addresses or PINs';

  @override
  String get exportLogDebugOnly =>
      'Only in the installed version (debug builds don’t write the Diagnostics file)';

  @override
  String get exportLogNone => 'There are no diagnostics to export yet';

  @override
  String get exportLogSaved => 'Diagnostics saved';

  @override
  String get exportLogFailed => 'Couldn’t save the diagnostics';

  @override
  String get exportPlaylist => 'Export…';

  @override
  String get exportPlaylistTitle => 'Export playlist';

  @override
  String get exportRelativePaths => 'Relative paths';

  @override
  String get exportRelativeHint =>
      'Relative to the folder shared by all tracks: save the file there';

  @override
  String get exportAction => 'Export';

  @override
  String get exportSaved => 'Playlist exported';

  @override
  String get exportEmpty => 'The playlist is empty';

  @override
  String get exportFailed => 'Couldn’t export the playlist. Try again.';

  @override
  String get ytErrToolOutdated =>
      'yt-dlp is too old: update it (Settings, Online and downloads, Downloads from YouTube, Update) and try again';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'yt-dlp $version is too old: downloads may not work';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp not found';

  @override
  String get ytDlpUpdate => 'Update';

  @override
  String ytDlpUpdating(int percent) {
    return 'Updating… $percent%';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Updated to version $version';
  }

  @override
  String get ytDlpTooOld => 'Too old: tap Update';

  @override
  String get ytDlpUpdateErrNetwork => 'Update failed: network unreachable';

  @override
  String get ytDlpUpdateErrHash =>
      'Update cancelled: the downloaded file failed the integrity check';

  @override
  String get ytDlpUpdateErrOther => 'Update failed (see the Diagnostics file)';

  @override
  String get downloadParallel => 'Simultaneous downloads';

  @override
  String get downloadParallelHint =>
      'More at once is faster, but YouTube may ask you to slow down';

  @override
  String get downloadRateLimit => 'Speed limit';

  @override
  String get downloadRateNone => 'None';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Clear search cache';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved searches',
      one: '1 saved search',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Cache cleared';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Different length: $found instead of $wanted';
  }

  @override
  String get csvImportKeep => 'Keep this one';

  @override
  String get csvImportTooBig =>
      'The file is too big to be a playlist (5 MB and 10,000 tracks at most)';

  @override
  String get csvImportPlanned => 'Matches ready: check them and download';

  @override
  String get csvImportLinkOnly => 'Link only (no downloads)';

  @override
  String get csvImportLinkOnlyHint =>
      'Builds the playlist from what you already have, nothing more';

  @override
  String get csvImportPlanFirst => 'Review before downloading';

  @override
  String get csvImportPlanFirstHint =>
      'Searches everything, then you pick what to download';

  @override
  String get csvImportPlanTitle => 'Matches';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Download $n tracks',
      one: 'Download 1 track',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'already downloaded';

  @override
  String get csvImportPlanEmpty => 'Nothing to download';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks to download',
      one: '1 track to download',
    );
    return 'Matches ready: $_temp0';
  }

  @override
  String get settingsAdvanced => 'Advanced';

  @override
  String get importSureThreshold => 'Import: when to trust without asking';

  @override
  String get importSureThresholdHint =>
      'Above this score an imported track is downloaded without asking';

  @override
  String get importReviewThreshold => 'Import: when to ask for confirmation';

  @override
  String get importReviewThresholdHint =>
      'Between this score and the sure one the track goes to «To review»; below it, to «Not found»';

  @override
  String get importThresholdsReset => 'Default import values';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Estimated time: about $hours h $minutes min';
  }

  @override
  String csvImportBlocks(int size) {
    return 'Import in blocks of $size';
  }

  @override
  String csvImportBigWarning(int n) {
    return '$n tracks to download: it will take hours. In blocks, one after the other, the playlist order stays right and you can stop between blocks.';
  }

  @override
  String get etaLessThanMinute => 'under 1 min';

  @override
  String etaMinutes(int minutes) {
    return 'about $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'about $hours h $minutes min';
  }

  @override
  String get csvImportOwnFolder => 'Folder for this playlist';

  @override
  String get csvImportOwnFolderHint =>
      'Saves the downloads in a sub-folder named after the playlist';

  @override
  String get csvImportNumberFiles => 'Number the files';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Artist - Title: the folder plays in the right order even outside FreeKmusic';

  @override
  String get csvImportFetchCovers => 'Look up covers';

  @override
  String get csvImportFetchCoversHint =>
      'After each download, looks the album cover up on iTunes (album and artist from the file)';

  @override
  String get csvImportExport => 'Export result';

  @override
  String get csvImportExported => 'Result saved';

  @override
  String get csvOutHeaderRow => 'Row';

  @override
  String get csvOutHeaderTitle => 'Title';

  @override
  String get csvOutHeaderArtists => 'Artists';

  @override
  String get csvOutHeaderAlbum => 'Album';

  @override
  String get csvOutHeaderDuration => 'Duration (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Result';

  @override
  String get csvOutHeaderNote => 'Reason';

  @override
  String get csvOutHeaderVideo => 'Chosen video';

  @override
  String get csvOutHeaderScore => 'Score';

  @override
  String get importStatusPending => 'To search';

  @override
  String get importStatusQueued => 'Queued';

  @override
  String get importStatusDownloaded => 'Downloaded';

  @override
  String get importStatusLinked => 'Already in library';

  @override
  String get importStatusReview => 'To review';

  @override
  String get importStatusNotFound => 'Not found';

  @override
  String get importStatusFailed => 'Error';

  @override
  String get importStatusSkipped => 'Skipped';

  @override
  String get importStatusPlanned => 'Planned';

  @override
  String get importStatusRemoved => 'Removed from the source';

  @override
  String get importNoteNoResults => 'No results';

  @override
  String get importNoteLowScore => 'Match not sure enough';

  @override
  String get importNoteLinkOnly => 'Link only: not searched';

  @override
  String get importNoteYoutubeOff => 'Downloads are off';

  @override
  String get importNoteDownloadFailed => 'Download failed';

  @override
  String get importNoteLengthOff => 'Length differs from the file';

  @override
  String get importNoteUnchanged => 'Already in the playlist';

  @override
  String get csvImportSync => 'Sync';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added new, $removed removed from the playlist (files stay)';
  }

  @override
  String get csvImportSyncChecking => 'Checking the differences…';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get playbackSpeedHint =>
      'The pitch stays the original one. The sleep timer counts real time, not the track’s.';

  @override
  String resumeFrom(String time) {
    return 'resume at $time';
  }

  @override
  String get restartFromBeginning => 'Start from the beginning';

  @override
  String get previewTrack => '20 s preview';

  @override
  String get equalizer => 'Equalizer';

  @override
  String get eqOutputSpeaker => 'Speaker';

  @override
  String get eqOutputHeadphones => 'Headphones';

  @override
  String get eqHint =>
      'Each output remembers its own curve: it switches by itself when you plug in headphones.';

  @override
  String get eqPresetFlat => 'Flat';

  @override
  String get eqPresetBass => 'Bass';

  @override
  String get eqPresetVoice => 'Voice';

  @override
  String get eqPresetTreble => 'Treble';

  @override
  String get eqPresetCustom => 'Custom';

  @override
  String get eqReset => 'Reset';

  @override
  String get eqWaiting => 'The bands appear once the first track starts.';

  @override
  String get eqUnavailable => 'The equalizer is not available on this device.';

  @override
  String get transitionMode => 'Between one track and the next';

  @override
  String get transitionNormal => 'Normal';

  @override
  String get transitionGapless => 'Gapless';

  @override
  String get transitionCrossfade => 'Crossfade';

  @override
  String get transitionHint =>
      'Gapless works best with tracks of the same format (for example all FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Crossfade length: $seconds s';
  }

  @override
  String get crossfadePlainInAlbum => 'Don’t fade inside an album';

  @override
  String get crossfadePlainInAlbumHint =>
      'Inside an album the tracks follow each other without a gap and without overlapping.';

  @override
  String get selectedRow => 'Selected';

  @override
  String selectedRowAt(int position) {
    return 'Selected, number $position';
  }

  @override
  String get curiositySong => 'About the track';

  @override
  String get curiosityArtist => 'About the artist';

  @override
  String get showMore => 'Show more';

  @override
  String get showLess => 'Show less';

  @override
  String get curiosityNoSong => 'No page about this track';

  @override
  String get curiosityNoArtist => 'No page about the artist';

  @override
  String get themeNew => 'Create your own theme';

  @override
  String get themeEdit => 'Edit';

  @override
  String get themeDuplicate => 'Duplicate';

  @override
  String get themeDelete => 'Delete';

  @override
  String get themeExport => 'Export';

  @override
  String get themeImport => 'Import theme';

  @override
  String get themeName => 'Theme name';

  @override
  String get themeBase => 'Start from';

  @override
  String get themeModeSimple => 'Simple';

  @override
  String get themeModeAdvanced => 'Advanced';

  @override
  String get themeSave => 'Save';

  @override
  String get themeEditorTitle => 'Custom theme';

  @override
  String get themeDiscardTitle => 'Discard the changes?';

  @override
  String get themeDiscardBody =>
      'The changes to this theme have not been saved.';

  @override
  String get themeDiscard => 'Discard';

  @override
  String get smartDiscardBody =>
      'The changes to this playlist have not been saved.';

  @override
  String get themePreview => 'Preview';

  @override
  String get themeResetColor => 'Reset the colour';

  @override
  String get themeContrastTitle => 'Legibility';

  @override
  String get themeContrastLow => 'Hard to read';

  @override
  String get themeContrastOk => 'Readable';

  @override
  String get themeFix => 'Fix';

  @override
  String get themeSaved => 'Theme saved';

  @override
  String get themeLimit => 'You already have 20 themes: delete one';

  @override
  String get themeImported => 'Theme imported';

  @override
  String get themeImportFailed => 'The file is not a valid theme';

  @override
  String get themeDeleted => 'Theme deleted';

  @override
  String get tokenBg => 'Background';

  @override
  String get tokenSurface1 => 'Surface 1';

  @override
  String get tokenSurface2 => 'Surface 2';

  @override
  String get tokenSurface3 => 'Surface 3';

  @override
  String get tokenAccent => 'Accent';

  @override
  String get tokenAccentSoft => 'Soft accent';

  @override
  String get tokenOnAccent => 'Text on accent';

  @override
  String get tokenText => 'Text';

  @override
  String get tokenTextMuted => 'Secondary text';

  @override
  String get tokenTextFaint => 'Faint text';

  @override
  String get tokenHero => 'Player backdrop';

  @override
  String get tokenError => 'Error';

  @override
  String get pickerHue => 'Hue';

  @override
  String get pickerSv => 'Saturation and brightness';

  @override
  String get pickerAlpha => 'Transparency';

  @override
  String get pickerHex => 'Colour code';

  @override
  String get pickerInvalid => 'Invalid code';

  @override
  String get pickerRecent => 'Recently used';

  @override
  String get contrastTextBg => 'Text on background';

  @override
  String get contrastMutedSurface => 'Secondary text on surface';

  @override
  String get contrastOnAccent => 'Text on accent';

  @override
  String get contrastAccentBg => 'Accent on background';

  @override
  String get contrastDangerSurface => 'Danger on surface';

  @override
  String get themeBackground => 'Page background';

  @override
  String get bgSolid => 'Solid colour';

  @override
  String get bgGradient => 'Gradient';

  @override
  String get bgImage => 'Picture';

  @override
  String get bgGradientEnd => 'End colour';

  @override
  String get bgAngle => 'Direction';

  @override
  String get bgPickImage => 'Choose a picture…';

  @override
  String get bgRemoveImage => 'Remove the picture';

  @override
  String get bgDim => 'Darkening';

  @override
  String get bgBlur => 'Blur';

  @override
  String get bgCoverBackdrop => 'Now playing: tint of the cover';

  @override
  String get blurredChrome => 'Blurred bars';

  @override
  String get blurredChromeHint => 'Dock and headers with a glass effect';

  @override
  String get bgImageFailed =>
      'The picture could not be used. Pick another one.';

  @override
  String themeCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get exitSelection => 'Exit selection';

  @override
  String get bulkActions => 'Actions';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks added to the queue',
      one: '1 track added to the queue',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks added to “$name”',
      one: '1 track added to “$name”',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added added to “$name”, $skipped already there';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'They were all in “$name” already';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks added to favorites',
      one: '1 track added to favorites',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed from favorites',
      one: '1 track removed from favorites',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Add to favorites';

  @override
  String get bulkRemoveFromFavorites => 'Remove from favorites';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count tracks from the playlist?',
      one: 'Remove 1 track from the playlist?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'The files and the library are not touched.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed',
      one: '1 track removed',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count tracks from the library?',
      one: 'Remove 1 track from the library?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'The files no longer exist: they only disappear from the library (you lose these tracks’ favorites and playlist entries).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed from the library',
      one: '1 track removed from the library',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads started',
      one: '1 download started',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started downloads started, $skipped already in the library or in progress';
  }

  @override
  String get ytNothingToDownload =>
      'They are all in the library or in progress already';

  @override
  String get themeChiaro => 'Light';

  @override
  String get settingsAccent => 'Accent colour';

  @override
  String get accentViola => 'Violet';

  @override
  String get accentBlu => 'Blue';

  @override
  String get accentAcqua => 'Teal';

  @override
  String get accentVerde => 'Green';

  @override
  String get accentAmbra => 'Amber';

  @override
  String get accentArancio => 'Orange';

  @override
  String get accentRosa => 'Pink';

  @override
  String get accentRosso => 'Red';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Get started';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page of $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Welcome to FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'Your personal music player: no account, no server. Your music stays on your device.';

  @override
  String get onboardingFoldersTitle => 'Your music';

  @override
  String get onboardingFoldersBody =>
      'Choose the folders where you keep your tracks. FreeKmusic reads them: it never edits or moves them.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders added',
      one: '1 folder added',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess => 'Allow access to audio files';

  @override
  String get onboardingAccessGranted => 'Access granted';

  @override
  String get onboardingOnlineTitle => 'Online features';

  @override
  String get onboardingOnlineBody =>
      'They are on: they enrich your tracks with online data. You can turn them off here or later in Settings.';

  @override
  String get onboardingShareTitle => 'Downloads, Jam and sharing';

  @override
  String get onboardingYoutubeBody =>
      'You can download tracks from YouTube to your device and listen to them like the rest of your music.';

  @override
  String get onboardingJamBody =>
      'With a Jam you listen to the same music together with another device on the same network.';

  @override
  String get onboardingSendBody =>
      'You can send tracks to other nearby devices with a PIN, without going through the Internet.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyOff =>
      'History is off: turn it on in Settings, Playback, More options.';

  @override
  String get historyClear => 'Clear history';

  @override
  String get historyClearTitle => 'Clear the history of this device?';

  @override
  String get historyClearBody =>
      'All listens are removed, from the statistics too. Favorites, playlists and track play counts stay. Your other devices keep their own history.';

  @override
  String get historyCleared => 'History cleared';

  @override
  String get settingsRecordHistory => 'Remember what I listen to';

  @override
  String get settingsRecordHistoryHint =>
      'It stays on the device. When off, nothing more is added to the list.';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsMonth => 'Month';

  @override
  String get statsYear => 'Year';

  @override
  String get statsPrevious => 'Previous period';

  @override
  String get statsNext => 'Next period';

  @override
  String get statsEmpty => 'No listens in this period.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listens',
      one: '1 listen',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count different tracks',
      one: '1 different track',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get statsTopTracks => 'Most played tracks';

  @override
  String get statsTopArtists => 'Most played artists';

  @override
  String get statsTopAlbums => 'Most played albums';

  @override
  String get statsFavouriteHour => 'Favorite hour';

  @override
  String get statsFirstListen => 'First listen';

  @override
  String get statsYourMonth => 'Your month';

  @override
  String ruleWarning(String term) {
    return 'I don’t understand “$term”: searching it as text.';
  }

  @override
  String get smartPlaylistNew => 'New smart playlist';

  @override
  String get smartPlaylistEdit => 'Edit smart playlist';

  @override
  String get smartPlaylistLabel => 'Smart playlist';

  @override
  String get smartName => 'Name';

  @override
  String get smartNameRequired => 'Enter a name';

  @override
  String get smartNoRules =>
      'With no rules the playlist holds the whole library.';

  @override
  String get smartSortBy => 'Sort by';

  @override
  String get smartSortMostPlayed => 'Most played';

  @override
  String get smartSortRandom => 'Random';

  @override
  String get smartTemplates => 'Templates';

  @override
  String get smartTplNever => 'Never played';

  @override
  String get smartTplRecent => 'Recently added';

  @override
  String get smartTplTop => 'Most played';

  @override
  String get smartTpl90s => 'The ’90s';

  @override
  String get smartConvert => 'Convert to a normal playlist';

  @override
  String smartConverted(String name) {
    return 'Created the playlist “$name” with the current list';
  }

  @override
  String get smartAutoNote => 'The list updates by itself.';

  @override
  String get duplicatesTitle => 'Duplicates';

  @override
  String get duplicatesExactBadge => 'Identical';

  @override
  String get duplicatesProbableBadge => 'Probable';

  @override
  String get duplicatesMerge => 'Merge';

  @override
  String get duplicatesNotDuplicates => 'Not duplicates';

  @override
  String get duplicatesDeleteListTitle => 'Delete these files?';

  @override
  String get duplicatesDeleteListBody =>
      'They will be erased from the device and cannot be recovered. The tracks you keep stay where they are.';

  @override
  String get duplicatesDeleteContinue => 'Continue';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permanently delete $count files?',
      one: 'Permanently delete 1 file?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Space freed: $size. This cannot be undone.';
  }

  @override
  String get duplicatesDeleteGo => 'Delete permanently';

  @override
  String get duplicatesDeleteDoneTitle => 'Done';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files deleted',
      one: '1 file deleted',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files not deleted:',
      one: '1 file not deleted:',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count files left alone: they are the same file as the kept track.',
      one: '1 file left alone: it is the same file as the kept track.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'On Android only files in folders the app can access can be deleted.';

  @override
  String activityCleanup(int done, int total) {
    return 'Finding duplicates: $done of $total';
  }

  @override
  String get unnamedPlaylist => 'Unnamed';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hidden excluded',
      one: '1 hidden excluded',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Hidden tracks';

  @override
  String hiddenTracksCount(int count) {
    return 'Hidden tracks ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'No hidden tracks';

  @override
  String get hiddenTracksHint =>
      'Merged duplicates do not appear in the library. “Restore” puts them back.';

  @override
  String get hiddenRestore => 'Restore';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks restored',
      one: '1 track restored',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Merge with…';

  @override
  String get albumMergeTitle => 'Merge albums';

  @override
  String albumMergeIntro(String name) {
    return 'Pick the albums to merge into “$name”. The tracks move to one album with the title and artist you give; the cover stays the one of “$name”.';
  }

  @override
  String get albumMergeSearch => 'Search an album';

  @override
  String get albumMergeNone => 'There are no other albums';

  @override
  String get albumFieldTitle => 'Album title';

  @override
  String get albumFieldArtist => 'Album artist';

  @override
  String get albumMergeAction => 'Merge albums';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums merged into “$name”',
      one: '1 album merged into “$name”',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'Move to a new album…';

  @override
  String get moveToAlbumTitle => 'Move to an album';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks will go',
      one: '1 track will go',
    );
    return '$_temp0 to the album you name. If it already exists, they join it.';
  }

  @override
  String get moveToAlbumGo => 'Move';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks moved to “$name”',
      one: '1 track moved to “$name”',
    );
    return '$_temp0';
  }

  @override
  String get searchSourceYoutube => 'YouTube';

  @override
  String get searchSourceYoutubeMusic => 'YouTube Music';

  @override
  String get searchSourceSoundcloud => 'SoundCloud';

  @override
  String get playlistSourceTitle => 'YouTube playlist or channel';

  @override
  String get playlistSourceLoading => 'Reading the list of videos…';

  @override
  String get playlistSourceName => 'Playlist name';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos unavailable (private or removed)',
      one: '1 video unavailable (private or removed)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'Showing the first $count videos.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'That is $count videos: it will take $time.';
  }

  @override
  String get playlistSourceEmpty => 'There are no videos to download here.';

  @override
  String playlistSourceGo(int count) {
    return 'Download into a playlist ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Downloads started in the playlist “$name”';
  }

  @override
  String get podcastsTitle => 'Podcasts';

  @override
  String podcastsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count followed',
      one: '1 followed',
      zero: '0 followed',
    );
    return '$_temp0';
  }

  @override
  String get podcastsEmpty => 'You don’t follow any podcast yet.';

  @override
  String get podcastRefreshAll => 'Refresh all';

  @override
  String get podcastRefresh => 'Refresh';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new episodes',
      one: '1 new episode',
      zero: 'No new episodes',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts could not be refreshed',
      one: '1 podcast could not be refreshed',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'Feed address';

  @override
  String get podcastSubscribe => 'Follow';

  @override
  String get podcastSearchHint => 'Search a podcast by name';

  @override
  String get podcastSearchNone => 'No podcast found';

  @override
  String podcastSubscribed(String name) {
    return 'You now follow “$name”';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count to listen to';
  }

  @override
  String get podcastNoEpisodes => 'No episodes.';

  @override
  String get podcastStateDownloaded => 'Downloaded';

  @override
  String podcastStateDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get podcastStateHeard => 'Heard';

  @override
  String podcastStateRemaining(String time) {
    return '$time left';
  }

  @override
  String get podcastMarkHeard => 'Mark as heard';

  @override
  String get podcastMarkNotHeard => 'Mark as not heard';

  @override
  String get podcastDeleteFile => 'Delete the file';

  @override
  String get podcastAutoDelete => 'Delete heard episodes';

  @override
  String get podcastAutoDeleteNever => 'Never';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Delete podcast';

  @override
  String get podcastUnsubscribeTitle => 'Delete the podcast?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The podcast and $count downloaded episodes will be deleted from the device.',
      one: 'The podcast and 1 downloaded episode will be deleted from the device.',
      zero: 'The podcast will be deleted from the device.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Updated $when';
  }

  @override
  String get podcastNeverChecked => 'Never refreshed';

  @override
  String get podcastErrInvalidUrl =>
      'That does not look like a valid web address.';

  @override
  String get podcastErrTooLarge => 'The feed is too big.';

  @override
  String get podcastErrNetwork =>
      'Could not reach the server. Check your connection and try again.';

  @override
  String get podcastErrNotFeed => 'That address is not a podcast feed.';

  @override
  String get podcastErrUnsupportedFormat => 'Unsupported audio format.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'The episode is too big, or there is not enough free space.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new playlists',
      one: '1 new playlist',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updated',
      one: '1 updated',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks missing',
      one: '1 track missing',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Playlists are already in sync';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists are newer here and stay as they are',
      one: '1 playlist is newer here and stays as it is',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'Updated playlists replace the ones on this device.';

  @override
  String get syncTagNew => 'New';

  @override
  String get syncTagUpdated => 'Updated';

  @override
  String get syncDetailRenamed => 'renamed';

  @override
  String get syncDetailReordered => 'reordered';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed',
      one: '1 track removed',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Ask for the missing tracks';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists synced',
      one: '1 playlist synced',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Paired devices';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Fingerprint $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Paired on $date';
  }

  @override
  String get trustedAutoAccept => 'Accept automatically';

  @override
  String get trustedAutoAcceptHint =>
      'Receive tracks from this device without asking.';

  @override
  String get trustedMine => 'My device';

  @override
  String get trustedMineHint =>
      'Deletions of playlists, favorites and saved tracks travel only between my devices. Files on disk are never deleted.';

  @override
  String get trustedRevoke => 'Revoke';

  @override
  String trustedRevokeTitle(String name) {
    return 'Revoke “$name”?';
  }

  @override
  String get trustedRevokeBody =>
      'To send without a PIN again you will have to pair again.';

  @override
  String get carMode => 'Car mode';

  @override
  String get carExit => 'Exit';

  @override
  String get carKeepAwake => 'Keep screen on';

  @override
  String get carPlaylists => 'Playlists';

  @override
  String get carNothing => 'Nothing playing';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateCheckHint =>
      'Asks GitHub for the latest version, only when you ask.';

  @override
  String get updateOnStart => 'Check at start-up';

  @override
  String get updateOnStartHint =>
      'At most once a day. If there is a new version, you can update from the notice.';

  @override
  String get updateChecking => 'Checking…';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String updateUpToDate(String version) {
    return 'You have the latest version ($version)';
  }

  @override
  String get updateRateLimited => 'GitHub asks you to wait: try again later.';

  @override
  String get updateFailed =>
      'I can’t read the latest version. Check your connection.';

  @override
  String get updateDo => 'Update';

  @override
  String get updateFromBrowser => 'Download from the browser';

  @override
  String updateProgress(int done, int total) {
    return '$done of $total MB';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'You are using mobile data. The file is $size MB: download it?';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String get updateInterruptedTitle => 'Download interrupted';

  @override
  String get updateInterruptedBody =>
      'The connection is missing. The app stays as it is.';

  @override
  String get updateCorruptTitle => 'Damaged file';

  @override
  String get updateCorruptBody =>
      'The downloaded file does not match the one in the Release and was deleted.';

  @override
  String get updateSignatureTitle => 'Invalid signature';

  @override
  String get updateSignatureBody =>
      'The downloaded file has no valid FreeKmusic signature: it was not installed and was deleted.';

  @override
  String get updateDifferentSignerTitle => 'Different signature';

  @override
  String get updateDifferentSignerBody =>
      'This copy of the app does not come from the GitHub Release (test or debug build): Android cannot update it. Uninstall it and install the Release version.';

  @override
  String get updateInstallFailed => 'Could not start the installation.';

  @override
  String get updatePermissionBody =>
      'Allow FreeKmusic to install apps: the Android setting opens, then come back here.';

  @override
  String get updateInstalling => 'Installing…';

  @override
  String get backupCreate => 'Create backup';

  @override
  String get backupCreateHint =>
      'Playlists, favourites, lyrics and edits in a zip file. No music inside.';

  @override
  String get backupRestore => 'Restore from backup';

  @override
  String get backupRestoreHint =>
      'Replace this library or merge the data of another device.';

  @override
  String get backupCreating => 'Creating the backup…';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupFailed =>
      'Backup failed. Try again or check the free space.';

  @override
  String get restoreTitle => 'Restore from backup';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'From $date, app $version, $tracks tracks, $playlists playlists';
  }

  @override
  String get restoreReplace => 'Replace everything (same device)';

  @override
  String get restoreMerge => 'Merge into this library';

  @override
  String get restoreMergeHint =>
      'Adds favourites, playlists, lyrics and edits to the tracks it finds. Deletes nothing.';

  @override
  String get restoreReplaceConfirmTitle => 'Replace the whole library?';

  @override
  String get restoreReplaceConfirmBody =>
      'At the next start this app’s data becomes the backup’s. The current data stays in a safety copy next to the database.';

  @override
  String get restoreReplaceGo => 'Replace';

  @override
  String get restoreNotBackup =>
      'This file is not a FreeKmusic backup I can read.';

  @override
  String get restoreRestartNeeded =>
      'Ready: close the app and open it again to finish the restore.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Merge done: $recognized tracks recognised, $missing not found, $playlists playlists created, $favorites favourites added.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listening entries added to history',
      one: '1 listening entry added to history',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count smart playlists added',
      one: '1 smart playlist added',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts added',
      one: '1 podcast added',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays not linked',
      one: '1 play not linked',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count custom themes not added: limit reached',
      one: '1 custom theme not added: limit reached',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'The backup database cannot be read: history, smart playlists and podcasts were not merged.';

  @override
  String get restoreNotFound => 'Tracks not found';

  @override
  String get restoreCopyList => 'Copy list';

  @override
  String get restoreFailed => 'Restore failed. Try again with another backup.';

  @override
  String get exportAllPlaylists => 'Export all playlists';

  @override
  String get shareErrIdentity =>
      'This device’s identity has changed: remove it from the trusted ones and pair again.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (trusted)';
  }

  @override
  String get pairAction => 'Pair';

  @override
  String pairPinTitle(String name) {
    return 'Pairing with $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Type the 6-digit PIN shown on $name.';
  }

  @override
  String pairPinWrong(int count) {
    return 'Wrong PIN. Attempts left: $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Fingerprint: $fingerprint';
  }

  @override
  String get pairCompare =>
      'Check that the fingerprint is the same on the other screen.';

  @override
  String pairRequestTitle(String name) {
    return '$name wants to pair';
  }

  @override
  String get pairRequestBody =>
      'Type this PIN on the other device, then tap Confirm.';

  @override
  String get pairConfirm => 'Confirm';

  @override
  String pairDone(String name) {
    return 'Paired with $name';
  }

  @override
  String get pairBlocked => 'Too many wrong attempts: try again later.';

  @override
  String get pairRejected => 'Pairing refused.';

  @override
  String get pairExpired => 'The request expired: try again.';

  @override
  String get pairFailed =>
      'Pairing failed. Check the connection and try again.';

  @override
  String get syncDevice => 'Sync playlists';

  @override
  String get syncUnreachable =>
      'The device is not visible on the local network.';

  @override
  String get syncFailed => 'Sync failed. Try again.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Request sent: $count tracks on their way',
      one: 'Request sent: 1 track on its way',
      zero: 'None of the tracks is on the other device',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Translate';

  @override
  String get translateLyricsFrom => 'Lyrics language';

  @override
  String get translateLyricsHint =>
      'Translated on the phone, no text is sent over the network.';

  @override
  String get translateRemove => 'Show original only';

  @override
  String translateDownloadTitle(String language) {
    return 'Download the $language model?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'About $mb MB per language, better on Wi-Fi. It is downloaded once and then works offline too.';
  }

  @override
  String get translateDownload => 'Download';

  @override
  String translateDownloading(String language) {
    return 'Downloading the $language model…';
  }

  @override
  String get translateDownloadFailed =>
      'Model not downloaded. Check the connection and the free space.';

  @override
  String get translateFailed =>
      'Translation failed. Check the connection and try again.';

  @override
  String get translateSameLanguage =>
      'The lyrics are already in this language.';

  @override
  String get translationModels => 'Translation models';

  @override
  String get scanCode => 'Scan code';

  @override
  String get scanTitle => 'Point at the QR code';

  @override
  String get scanNotCodecore => 'This code is not from FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'The camera permission is needed to read the code.';

  @override
  String get scanOpenSettings => 'Open settings';

  @override
  String get ownFingerprint => 'Check code of this device';

  @override
  String get ownFingerprintHint =>
      'Compare it with the one shown on the other screen when pairing.';

  @override
  String get writeTagsToFiles => 'Save edits inside the music files';

  @override
  String get writeTagsToFilesHint =>
      'Title, artist, album, year, genre and track edited here are also written into MP3, FLAC, M4A and OGG files. The original of every file is kept. Off by default.';

  @override
  String get writeTagsAfterDownload => 'Write tags into downloaded files';

  @override
  String get writeTagsAfterDownloadHint =>
      'Only in files FreeKmusic downloaded or received. The ISRC stays in the app.';

  @override
  String get writeTagsWarnTitle => 'Write edits into the files?';

  @override
  String get writeTagsWarnBody =>
      'When you save an edit, the tags are rewritten in the music file too (MP3, FLAC, M4A, OGG). The work is done on a copy, the result is checked, and the file is replaced only if everything matches; the original is saved first in “File copies made before editing” (the last 200 or 2 GB). Cover, lyrics and ReplayGain are not touched. Before turning this on, make a library backup (Settings, Backup).';

  @override
  String get writeTagsEnable => 'Turn on';

  @override
  String get tagsAlsoInFile => 'Also write to the file';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'This format cannot be edited ($format): only the library changes';
  }

  @override
  String get tagsNoWriteReadOnly => 'Read-only file: only the library changes';

  @override
  String get tagsNoWriteMissing => 'File not found: only the library changes';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files were not changed',
      one: '1 file was not changed',
    );
    return 'Saved in the library, but $_temp0: $reason';
  }

  @override
  String get tagReasonUnsupported => 'unsupported format';

  @override
  String get tagReasonNotFound => 'file not found';

  @override
  String get tagReasonReadOnly => 'read-only file';

  @override
  String get tagReasonVerifyFailed =>
      'the check after writing failed, the file was left as it was';

  @override
  String get tagReasonWriteFailed =>
      'writing failed, the file was left as it was';

  @override
  String get tagReasonBackupFailed =>
      'could not back up the original, the file was left as it was';

  @override
  String get tagReasonIoError => 'disk or permission error';

  @override
  String get tagBackupsTitle => 'File copies made before editing';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'File copies made before editing ($count)',
      one: 'File copies made before editing (1)',
      zero: 'File copies made before editing',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty => 'No backups: no file has been rewritten yet.';

  @override
  String get tagBackupRestore => 'Restore original';

  @override
  String tagBackupRestoreBody(String name) {
    return 'The file “$name” goes back to how it was before the edit. The library keeps the edits made in the app.';
  }

  @override
  String get tagBackupRestored => 'Original restored';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'Restore failed: $reason';
  }

  @override
  String get tagBackupDelete => 'Delete backup';

  @override
  String get tagBackupDeleteBody =>
      'You will no longer be able to bring the file back to how it was before the edit.';

  @override
  String get tagBackupDeleted => 'Backup deleted';

  @override
  String get deleteFromDevice => 'Delete from device';

  @override
  String deleteTrackTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get deleteTrackBody =>
      'The file is deleted from the device and the track disappears from the library, playlists, favourites and history. This cannot be undone.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tracks?',
      one: 'Delete 1 track?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'The files are deleted from the device and the tracks disappear from the library, playlists, favourites and history. This cannot be undone.';

  @override
  String get deleteConfirm => 'Delete';

  @override
  String get trackDeleted => 'Track deleted';

  @override
  String trackDeleteFailed(String reason) {
    return 'Could not delete the file: $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks deleted',
      one: '1 track deleted',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks deleted',
      one: '1 track deleted',
    );
    return '$_temp0, $failed not deleted';
  }

  @override
  String get trackDeleteRefused =>
      'Android did not allow the file to be deleted';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'Search started for $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed from the list',
      one: '1 track removed from the list',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Second opinion: $done of $total';
  }

  @override
  String get secondOpinionLogTitle => 'Second opinion';

  @override
  String get secondOpinionLogEmpty => 'No tracks checked yet';

  @override
  String get secondOpinionConfirmed => 'Confirmed, nothing to add';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Confirmed, added: $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'Not confirmed';

  @override
  String get secondOpinionNetwork => 'Network unavailable, to retry';

  @override
  String get secondOpinionThrottled => 'YouTube Music asked to slow down';

  @override
  String get sourceYoutubeMusic => 'Source: YouTube Music';

  @override
  String get curiositySourceDiscogs => 'From the album, via Discogs';

  @override
  String get navMemory => 'Storage';

  @override
  String get memoryMusicLabel => 'Music';

  @override
  String get memoryOtherLabel => 'Other';

  @override
  String get memoryFreeLabel => 'Free';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free free of $total';
  }

  @override
  String get memoryPlaylists => 'Playlists';

  @override
  String get memoryPlaylistsNote =>
      'A track in several playlists counts in each one, so the sum can exceed the total.';

  @override
  String get memoryByFormat => 'Formats';

  @override
  String get memoryByFolder => 'Folders';

  @override
  String get memoryNoFolder => 'Outside the folders';

  @override
  String get memoryHeaviest => 'Heaviest';

  @override
  String get memoryHeaviestTracks => 'Tracks';

  @override
  String get memoryHeaviestAlbums => 'Albums';

  @override
  String get memoryNeverPlayed => 'Never played';

  @override
  String get memoryNeverPlayedHint =>
      'Tracks that were never played. Select some to delete them from the device.';

  @override
  String get memoryNeverPlayedNone => 'You have played all your music';

  @override
  String get memoryAppData => 'App data';

  @override
  String get memoryCovers => 'Covers';

  @override
  String get memoryDatabase => 'Library';

  @override
  String get memoryImageMemory => 'Images in memory';

  @override
  String get memoryJamCache => 'Jam cache';

  @override
  String get memorySearchCache => 'Search cache';

  @override
  String get memoryCatalogCache => 'Online catalog';

  @override
  String get memoryBlurCopies => 'Blurred backgrounds';

  @override
  String get memoryTagBackups => 'File copies made before editing';

  @override
  String get memoryLog => 'Diagnostics file';

  @override
  String get memoryPodcasts => 'Podcast episodes';

  @override
  String memoryCleared(String size) {
    return '$size freed';
  }

  @override
  String memoryClearedJamKept(String size) {
    return '$size freed. The Jam cache is in use and was left alone';
  }

  @override
  String get memoryClearFailed => 'Could not clear the cache. Try again.';

  @override
  String get memoryOfMusic => 'of music';

  @override
  String get memoryShowAll => 'Show all';

  @override
  String get memoryCache => 'Cache';

  @override
  String get memoryCacheHint => 'Images, searches, Jam';

  @override
  String get memoryDatabaseHint => 'The database with tracks and plays';

  @override
  String get memoryTagBackupsHint => 'Before every change to the files';

  @override
  String get memoryTinyNote => 'Data under 1 MB is not listed.';

  @override
  String get memoryTools => 'Tools';

  @override
  String get memoryUnavailable => 'Not available';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Artist, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Offline, data from $date';
  }

  @override
  String get ytmArtistNotFound => 'Artist not found';

  @override
  String get ytmPageUnreadable =>
      'The page cannot be read (YouTube changed something)';

  @override
  String get ytmArtistUnreadable =>
      'The artist page cannot be read (YouTube changed something)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Search tracks by $name';
  }

  @override
  String get ytmInYourLibrary => 'In your library';

  @override
  String get ytmAbout => 'About';

  @override
  String get ytmMore => 'More';

  @override
  String get ytmLess => 'Less';

  @override
  String get ytmDownloadAlbum => 'Download album';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return 'Download “$album”?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks tracks',
      one: '1 track',
    );
    return '$_temp0, $duration, about $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks are already in your library and will be linked',
      one: '1 track is already in your library and will be linked',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Import “$name” started';
  }

  @override
  String get ytmShowImport => 'Show';

  @override
  String get ytmOnYoutubeMusic => 'On YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Artist on YouTube Music';

  @override
  String get ytmSearchingArtist => 'Searching YouTube Music…';

  @override
  String get ytmPickArtist => 'Which artist?';

  @override
  String get ytmArtistNone => 'No artist found on YouTube Music';

  @override
  String get suggestedBadge => 'Suggested';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Suggested: similar to “$seed”';
  }

  @override
  String get suggestionDownloadStarted => 'Download started';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'Downloading it and adding it to “$name”';
  }

  @override
  String get dislikesTitle => 'Excluded tracks and artists';

  @override
  String get dislikesHint =>
      'What you don’t want among suggestions. Tracks can come back only if very close to what you listen to; artists never.';

  @override
  String dislikesTracksTab(int count) {
    return 'Tracks $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Artists $count';
  }

  @override
  String get dislikesEmptyTracks => 'No tracks excluded';

  @override
  String get dislikesEmptyArtists => 'No artists excluded';

  @override
  String get dislikesEmptyHint =>
      'When you tap “Dislike” on a suggestion, it shows up here and you can take it off.';

  @override
  String get dislikesRemove => 'Remove';

  @override
  String dislikesRemoveLabel(String name) {
    return 'Remove “$name” from dislikes';
  }

  @override
  String dislikesRemoved(String name) {
    return '“$name” removed from dislikes';
  }

  @override
  String get dislikesTileHint => 'The ones you marked “Dislike”';

  @override
  String get suggestionDislike => 'Don’t like it';

  @override
  String get suggestionDisliked => 'It won’t be suggested again';

  @override
  String get removeFromQueueAction => 'Remove from queue';

  @override
  String get shuffleModeOff => 'Shuffle: off';

  @override
  String get shuffleModeOn => 'Shuffle: on';

  @override
  String get shuffleModePlus => 'Casuale+: on (long press for settings)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'Turns on from the shuffle button (third tap). Not available for streaming albums, Jam and radio';

  @override
  String shufflePlusEvery(int n) {
    return 'One suggestion every $n tracks';
  }

  @override
  String get shufflePlusData =>
      'Estimated use: about 15 MB an hour with one suggestion every 4 tracks.';

  @override
  String get shufflePlusActive => 'On: suggestions arrive while you listen.';

  @override
  String get shufflePlusOff => 'Off: shuffle stays normal.';

  @override
  String get shufflePlusBlockJam => 'Not active during a Jam';

  @override
  String get shufflePlusBlockShort => 'Needs a list of at least 5 tracks';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp not available';

  @override
  String get shufflePlusBlockMetered => 'Paused: mobile data';

  @override
  String get shufflePlusBlockStopped =>
      'Off until restart: too many playback errors';

  @override
  String get shufflePlusBlockOnline => 'Not available for a streaming album';

  @override
  String get shufflePlusBlockRadio => 'Not available with radio';

  @override
  String get shufflePlusNoticeRateLimited =>
      'YouTube asks to slow down: suggestions are paused for 15 minutes';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Too many playback errors: suggestions are off until restart';

  @override
  String get suggestionsRecentTitle => 'Recently suggested';

  @override
  String get suggestionsRecentEmpty =>
      'Nothing suggested yet. Tracks show up here when you use Casuale+.';

  @override
  String get suggestionsClear => 'Clear suggestions';

  @override
  String get suggestionsClearBody =>
      'Forgets the suggestions and the «Dislike» marks: tracks may come back.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'similar to «$seed», $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'Queued';

  @override
  String get suggestionOutcomeSkipped => 'Skipped';

  @override
  String get suggestionOutcomeHeard => 'Heard';

  @override
  String get suggestionOutcomeDownloaded => 'Downloaded';

  @override
  String get suggestionOutcomeDisliked => 'Disliked';

  @override
  String get memorySuggestions => 'Casuale+ suggestions';

  @override
  String searchOnline(String query) {
    return 'Search “$query” online';
  }

  @override
  String get onlineBestResults => 'Best results';

  @override
  String onlineOthersChip(int count) {
    return 'Other results ($count)';
  }

  @override
  String get onlineNoneSure => 'No sure result';

  @override
  String get onlineInLibrary => 'In your library';

  @override
  String onlineShowAllCount(int count) {
    return 'Show all ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Tracks by $artist';
  }

  @override
  String get onlineFilterAll => 'All';

  @override
  String onlineFromSource(String source) {
    return 'From $source';
  }

  @override
  String get onlineAlsoVideo => 'also as a video';

  @override
  String get onlineListenVideo => 'Listen to the video';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source asked to slow down: results only from $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source did not answer: results only from $other';
  }

  @override
  String get radioTitle => 'Radio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved radios',
      one: '1 saved radio',
      zero: 'None saved',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Search for a radio';

  @override
  String radioOnlyCountry(String country) {
    return 'Only $country';
  }

  @override
  String get radioMine => 'Saved radios';

  @override
  String get radioNearYou => 'Near me';

  @override
  String get radioGenres => 'Genres';

  @override
  String get radioTopListened => 'Most listened';

  @override
  String get radioChooseRegion => 'Choose your region';

  @override
  String get radioRegionHint =>
      'Nearby radios come from the country and region you pick: the app does not use your location.';

  @override
  String radioCountryChip(String country) {
    return 'Country: $country';
  }

  @override
  String get radioChooseCountry => 'Choose a country';

  @override
  String radioOfflineList(String date) {
    return 'Offline, list from $date';
  }

  @override
  String get radioLoadFailed => 'Could not load the radios';

  @override
  String get radioNoResults => 'No radios found';

  @override
  String get radioResults => 'Results';

  @override
  String get radioSave => 'Save radio';

  @override
  String get radioUnsave => 'Remove from saved radios';

  @override
  String get radioSavedDone => 'Radio saved';

  @override
  String get radioRemovedDone => 'Radio removed';

  @override
  String get radioNotResponding => 'not responding';

  @override
  String get radioLive => 'Live';

  @override
  String get reasonRadioUnavailable => 'the radio is not responding';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb MB per hour';
  }

  @override
  String get radioSite => 'Radio website';

  @override
  String get radioSiteCopied => 'Website address copied';

  @override
  String get radioSearchSong => 'Search for this track';

  @override
  String get radioRenameTitle => 'Radio name';

  @override
  String get radioMobileNotice => 'Radio uses about 1 MB of data per minute.';

  @override
  String get radioAddAddress => 'Add by address';

  @override
  String get radioAddName => 'Name';

  @override
  String get radioAddUrl => 'Stream address';

  @override
  String get radioAddTest => 'Try for 10 seconds';

  @override
  String get radioAddTesting => 'Trying… if you hear it, you can save it.';

  @override
  String get radioLinkEmpty => 'Enter the stream address';

  @override
  String get radioLinkNotAnAddress =>
      'That does not look like an address: write it in full, e.g. https://…';

  @override
  String get radioLinkBadScheme =>
      'The address must start with http:// or https://';

  @override
  String get radioLinkNoEntries => 'The file contains no address to play';

  @override
  String get radioLinkTooBig => 'The file is too big to be a list of radios';

  @override
  String get radioLinkFetchFailed =>
      'Could not download the file. Check your connection and try again.';

  @override
  String get radioReorder => 'Drag to reorder';

  @override
  String get radioReorderFailed => 'Couldn’t save the new order. Try again.';

  @override
  String get memoryRadio => 'Radio (radio lists)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Classic rock';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Classical';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Electronic';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip hop';

  @override
  String get radioGenreLoFi => 'Lo-fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => '60s';

  @override
  String get radioGenreSeventies => '70s';

  @override
  String get radioGenreEighties => '80s';

  @override
  String get radioGenreNineties => '90s';

  @override
  String get radioGenreOldies => 'Oldies';

  @override
  String get radioGenreMetal => 'Metal';

  @override
  String get radioGenreReggae => 'Reggae';

  @override
  String get radioGenreLatin => 'Latin';

  @override
  String get radioGenreSoul => 'Soul';

  @override
  String get radioGenreNews => 'News';

  @override
  String get radioGenreTalk => 'Talk';

  @override
  String get radioGenreSports => 'Sports';

  @override
  String get newReleasesTitle => 'New releases';

  @override
  String get releasesTopArtists =>
      'Follow your most listened artists automatically';

  @override
  String get releasesTopArtistsHint =>
      'The 15 most played artists of the last 90 days, looked up on YouTube Music.';

  @override
  String get releasesNotify => 'New release notifications';

  @override
  String get releasesNotifyHint =>
      'At most one a day, on Android and on the computer.';

  @override
  String get releasesTopCardTitle =>
      'Want to know when your most listened artists release new music?';

  @override
  String get releasesTopCardYes => 'Turn on';

  @override
  String get releasesTopCardNo => 'No thanks';

  @override
  String get releasesCheckNow => 'Check now';

  @override
  String releasesLastCheck(String when) {
    return 'Last check: $when';
  }

  @override
  String get releasesNeverChecked => 'Never checked';

  @override
  String releasesPaused(String time) {
    return 'YouTube asks for a pause: trying again at $time';
  }

  @override
  String get releasesChecking => 'Checking…';

  @override
  String get releasesCheckNone => 'No new releases';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new releases',
      one: '1 new release',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'Can’t check now: no network or no followed artist.';

  @override
  String get releasesChanged =>
      'YouTube Music changed its format: trying again next round.';

  @override
  String get releasesEmpty =>
      'No new releases in the last 90 days. Open an artist page and tap “Follow”.';

  @override
  String get releasesAllArtists => 'All';

  @override
  String get releasesFollowedLibrary => 'Followed artists';

  @override
  String get followedEmpty =>
      'You don’t follow any artist yet. Open an artist page and tap “Follow”.';

  @override
  String get followAction => 'Follow';

  @override
  String get followingAction => 'Following';

  @override
  String followStopTitle(String name) {
    return 'Stop following $name?';
  }

  @override
  String get followStopBody => 'You won’t get its new releases any more.';

  @override
  String get followStop => 'Stop following';

  @override
  String followedNow(String name) {
    return 'You now follow $name';
  }

  @override
  String get followMute => 'Mute notifications';

  @override
  String get followUnmute => 'Unmute notifications';

  @override
  String get followedTopListened => 'Most listened';

  @override
  String get followedToConfirm => 'To confirm';

  @override
  String get followedNotFound => 'Not found';

  @override
  String get followedRetry => 'Retry';

  @override
  String get releaseAlbumPlain => 'Album';

  @override
  String get releaseSinglePlain => 'Single';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count other versions',
      one: 'and 1 other version',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Checking new releases';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'New release: $title by $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count new releases: $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count new releases: $a and $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count new releases: $a, $b and $others more';
  }

  @override
  String get releaseNotifyShow => 'Show';

  @override
  String get reportIssue => 'Report a problem';

  @override
  String get reportIssueHint => 'Opens GitHub with the text already filled in';

  @override
  String get reportKindBug => 'Bug';

  @override
  String get reportKindIdea => 'Idea';

  @override
  String get reportTitleLabel => 'Title';

  @override
  String get reportDescLabel => 'Description';

  @override
  String reportDescHelper(int n) {
    return 'What happened and how to reproduce it (at least $n characters)';
  }

  @override
  String get reportAttach => 'Attach technical information';

  @override
  String get reportAttachPreview => 'Exactly this will be sent:';

  @override
  String get reportOpen => 'Open on GitHub';

  @override
  String get reportCopy => 'Copy text';

  @override
  String get reportCopied => 'Text copied';

  @override
  String get reportGithubNote =>
      'A GitHub account is required; without one, copy the text and send it however you like.';

  @override
  String get reportOpenFailed =>
      'Couldn’t open the browser: the text was copied';

  @override
  String get reportSend => 'Send';

  @override
  String get reportSending => 'Sending';

  @override
  String get reportSent => 'Report sent, thank you. You can find it here:';

  @override
  String get reportOpenSent => 'Open the report';

  @override
  String get reportSendFailed =>
      'Sending failed. Copy the text, or open it on GitHub.';

  @override
  String get reportLogShortened =>
      'The diagnostics were shortened to fit the sending limits.';

  @override
  String get reportSendRateLimited =>
      'Too many reports lately: try again in an hour, or copy the text.';

  @override
  String get reportSendUnsure =>
      'No answer: the report may already have arrived. Check on GitHub before trying again, or copy the text.';

  @override
  String get reportAnonNote =>
      'Anonymous sending: it immediately creates a public issue on GitHub; the intermediary service sees your IP address (GitHub does not), no account needed.';

  @override
  String reportWhyDisabled(int n) {
    return 'To send, write a title and a description of at least $n characters.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'To copy, write a title and a description of at least $n characters.';
  }

  @override
  String get reportNoLog =>
      'No recent warnings or errors in the Diagnostics file';

  @override
  String get iconAskTitle => 'Change the app icon too?';

  @override
  String get iconProblems =>
      'The icon changes when you leave the app. Possible problems:\n• the launcher may take a few seconds to update it, or briefly show two icons or none;\n• on some launchers the icon on the Home screen is removed or moved and has to be put back by hand (widgets stay);\n• Home shortcuts made with the old icon may stop working;\n• the app may briefly disappear from recent apps;\n• rarely, Android closes the app and the music stops.\nOn the computer the icon does not change.';

  @override
  String get iconChange => 'Change the icon';

  @override
  String get iconKeep => 'Leave it as it is';

  @override
  String get iconDontAsk => 'Don’t ask again';

  @override
  String get iconFollowTitle => 'The app icon changes colour';

  @override
  String get iconFollowSubtitle =>
      'The icon follows the theme and colour when you leave the app';

  @override
  String get exportifySyncTitle => 'Sync from Spotify';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added new, −$removed removed';
  }

  @override
  String get exportifySyncNew => 'New playlist';

  @override
  String get exportifySyncChoose => 'To choose';

  @override
  String get exportifySyncNoChanges => 'No changes';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files skipped: not readable playlists',
      one: '1 file skipped: not a readable playlist',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sync $n playlists',
      one: 'Sync 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n playlists syncing: follow them in Activity';
  }

  @override
  String get exportifySyncEmpty => 'No playlists in the ZIP';

  @override
  String get exportifySyncPickTitle => 'Choose the playlist';

  @override
  String get csvImportOpenExportify => 'Open exportify.net';

  @override
  String get csvImportOpenFailed => 'Cannot open the browser';

  @override
  String get exportifySyncFailed => 'Sync failed. Check the ZIP and try again.';

  @override
  String get exportifySyncEntryFailed => 'Cannot read this playlist';

  @override
  String get exportifySyncLoadFailed => 'Cannot read the playlists in the ZIP';

  @override
  String get deezerMeta => 'Covers and track numbers from Deezer';

  @override
  String get deezerMetaHint => 'Data only (covers, track numbers), never music';

  @override
  String get deezerMetaNote =>
      'Private, non-commercial use. Deezer’s terms forbid promoting unauthorised downloading, and FreeKmusic downloads from YouTube: the risk is yours.';

  @override
  String get acoustId => 'Recognise tracks by their sound';

  @override
  String get acoustIdHint =>
      'Only the track’s fingerprint is sent, never the audio';

  @override
  String get settingsSpinCover => 'Spinning cover';

  @override
  String get settingsSpinCoverHint => 'In the player, like a record';

  @override
  String get themeLowContrastWarning =>
      'Some text colours are hard to read on the background (under 4.5:1). The theme stays as is.';

  @override
  String get streamCacheTitle => 'Space for streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used of $limit';
  }

  @override
  String get streamCacheClear => 'Clear';

  @override
  String get streamCacheCleared => 'Streaming cache cleared';

  @override
  String get playerLoading => 'Loading…';

  @override
  String get karaokeVideoLabel => 'Karaoke video';

  @override
  String get karaokeVideoLoading => 'Loading the video…';

  @override
  String get karaokeVideoFailed =>
      'Video unavailable: only the backing track plays.';

  @override
  String get addedToLibrary => 'Added to library';

  @override
  String get promoteNoSpace => 'Not enough space to download the track';

  @override
  String get promoteFailed => 'Couldn’t move the track. Try again.';

  @override
  String get creditsDetails => 'Writers and producers of tracks';

  @override
  String get creditsDetailsHint => 'Writers, producers and track details';

  @override
  String get creditsDetailsNote => 'Also uses an unofficial Deezer API';

  @override
  String get creditRoleVocals => 'Vocals';

  @override
  String get creditRoleBackingVocals => 'Backing vocals';

  @override
  String get creditRoleGuitar => 'Guitar';

  @override
  String get creditRoleBassGuitar => 'Bass';

  @override
  String get creditRoleDrums => 'Drums';

  @override
  String get creditRoleKeyboard => 'Keyboards';

  @override
  String get creditRolePiano => 'Piano';

  @override
  String get creditRoleSynthesizer => 'Synthesizer';

  @override
  String get creditRoleComposer => 'Composer';

  @override
  String get creditRoleAuthor => 'Author';

  @override
  String get creditRoleLyricist => 'Lyricist';

  @override
  String get creditRoleArranger => 'Arranger';

  @override
  String get creditRoleProducer => 'Producer';

  @override
  String get creditRoleAdditionalProducer => 'Additional producer';

  @override
  String get creditRoleMix => 'Mixing';

  @override
  String get creditRoleMastering => 'Mastering';

  @override
  String get creditRoleRecording => 'Recording';

  @override
  String get creditRoleEngineer => 'Engineer';

  @override
  String get creditRoleProgramming => 'Programming';

  @override
  String get creditRoleDrumProgrammer => 'Drum programming';

  @override
  String get creditRoleMusicPublisher => 'Music publisher';

  @override
  String get creditsGroupPerformers => 'Performers and instruments';

  @override
  String get creditsGroupWriters => 'Writers';

  @override
  String get creditsGroupProduction => 'Production and engineers';

  @override
  String get creditsGroupOther => 'Other';

  @override
  String get creditsTitle => 'Credits and details';

  @override
  String get creditsShowAll => 'Show all';

  @override
  String get creditsRefresh => 'Refresh';

  @override
  String get creditsAppearsAs => 'Appears as';

  @override
  String get creditsInCredits => 'In the credits';

  @override
  String get creditsRefreshFailed => 'Update failed';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Label';

  @override
  String get creditsDigitalRelease => 'Digital release';

  @override
  String get creditsPhysicalRelease => 'Physical release';

  @override
  String get creditsKindSingle => 'Single';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Chart rank';

  @override
  String get creditsAlbumFans => 'Album fans';

  @override
  String get creditsExplicit => 'Explicit';

  @override
  String creditsOpenArtist(String name) {
    return 'Open $name';
  }

  @override
  String get autoCuriosities => 'Automatic trivia';

  @override
  String get autoCuriositiesHint =>
      'Looks up trivia on Wikipedia for new tracks';

  @override
  String memoryEnrichment(String size) {
    return 'Enrichment: $size';
  }

  @override
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  ) {
    return 'Lyrics $lyrics, trivia $curiosities, credits $credits';
  }

  @override
  String get activityPodcastRefresh => 'Updating podcasts';

  @override
  String get activityRadio => 'Checking saved radios';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'Completing enrichment: $done of $total';
  }

  @override
  String get enrichRoundTitle => 'Enrichment round';

  @override
  String get enrichRoundUpdated => 'Updated';

  @override
  String get enrichRoundNone => 'No result';

  @override
  String get enrichRoundGone => 'No tracks to show';

  @override
  String get enrichPartMeta => 'Track details';

  @override
  String get enrichPartLyrics => 'Lyrics';

  @override
  String get enrichPartSynced => 'Synced lyrics';

  @override
  String get enrichPartCurio => 'Trivia';

  @override
  String get enrichPartCredits => 'Credits';

  @override
  String get coverChange => 'Change cover';

  @override
  String get coverRestoreOriginal => 'Restore original cover';

  @override
  String get artistImageRestore => 'Restore automatic image';

  @override
  String get coverSourceDevice => 'From device';

  @override
  String get coverSourceLibrary => 'From library';

  @override
  String get coverSourceOnline => 'Online';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Bluetooth permission';

  @override
  String get speakerPermBody =>
      'To recognise your speaker, FreeKmusic needs to see which Bluetooth devices are connected. It reads nothing else.';

  @override
  String get speakerPermAllow => 'Allow';

  @override
  String get speakerNotNow => 'Not now';

  @override
  String speakerAskTitle(String name) {
    return 'Is $name a speaker?';
  }

  @override
  String get speakerAskBody =>
      'If it is, FreeKmusic opens a Jam by itself when it connects, so others can join.';

  @override
  String get speakerYes => 'Yes';

  @override
  String get speakerNo => 'No';

  @override
  String get speakerJamSection => 'Jam on the speaker';

  @override
  String get speakerJamHint =>
      'When a Bluetooth speaker connects, FreeKmusic opens a Jam by itself that others can join.';

  @override
  String get speakerNoDevices => 'No device marked yet';

  @override
  String get speakerIsSpeaker => 'Speaker';

  @override
  String get speakerNotSpeaker => 'Not a speaker';

  @override
  String get speakerPermDenied => 'Bluetooth permission denied';

  @override
  String get speakerPermRetry => 'Tap to ask again';

  @override
  String speakerChange(String name) {
    return 'Change $name';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Join $name’s Jam';
  }

  @override
  String get jamInviteDismiss => 'Hide';

  @override
  String get speakerAwayNotice => 'Connect a speaker';

  @override
  String get jamFull => 'The Jam is full';

  @override
  String get jamAddFailed => 'Not added to the Jam';

  @override
  String get jamNotFoundOnline => 'Not found online, it can’t be added';

  @override
  String get jamLeft => 'You left the Jam';

  @override
  String get speakerContinueOnPhone => 'Continue on the phone';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Continue on the phone: the Jam plays from this phone’s speaker, without the speaker';

  @override
  String get speakerOfferTitle => 'Play the Jam on your speaker?';

  @override
  String get speakerOfferBody =>
      'Your speaker is connected and the Jam is paused. If you like, the music restarts from here.';

  @override
  String get jamRemoteTitle => 'Jam over the internet';

  @override
  String get jamRemoteHint =>
      'The servers for the Jam over the internet, in order of preference.';

  @override
  String get jamBrokerAdd => 'Add server';

  @override
  String get jamBrokerHost => 'Address';

  @override
  String get jamBrokerPort => 'Port';

  @override
  String get jamBrokerTls => 'Protected connection';

  @override
  String get jamBrokerNoTls =>
      'Without a protected connection anyone on the network can read what goes through the server. Use it only if you know what you are doing.';

  @override
  String get jamBrokerInvalid => 'Invalid address or port';

  @override
  String get jamBrokerTest => 'Test connection';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker: connection succeeded';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker: cannot connect (network, certificate or server unreachable)';
  }

  @override
  String get jamBrokerRestore => 'Restore';

  @override
  String get jamBrokerMoveUp => 'Move up';

  @override
  String get jamBrokerRemove => 'Remove';

  @override
  String get jamBlock => 'Block';

  @override
  String get jamSuspendTitle => 'Suspend for how long?';

  @override
  String get jamUntilJamEnds => 'Until the Jam ends';

  @override
  String get jamBlockedTitle => 'Blocked devices';

  @override
  String get jamSuspendedTitle => 'Suspended';

  @override
  String get jamUnblock => 'Unblock';

  @override
  String jamSuspendedUntil(String time) {
    return 'Until $time';
  }

  @override
  String get jamTooSoon => 'Wait a moment before trying again';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Enrichment stopped by an error: $updated updated, $notFound not found';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count tracks to complete, about $minutes minutes';
  }

  @override
  String get enrichLibraryComplete => 'Library complete';

  @override
  String get enrichLibraryStop => 'Stop';

  @override
  String get activityEnrichWaiting => 'Completing: waiting';

  @override
  String logRecogSources(String list) {
    return 'Recognized: $list';
  }

  @override
  String get recogSrcTags => 'tags';

  @override
  String get recogSrcVideo => 'video';

  @override
  String get recogSrcText => 'text';

  @override
  String recogIdent(String title, String artist) {
    return '$title – $artist';
  }

  @override
  String recogProposal(String identity) {
    return 'Suggestion: $identity';
  }

  @override
  String get recogAccept => 'Accept';

  @override
  String get recogDiscard => 'Dismiss';

  @override
  String recogAcceptSem(String identity) {
    return 'Accept the suggestion $identity';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Dismiss the suggestion $identity';
  }

  @override
  String get recogCover => 'Cover';

  @override
  String recogCoverOf(String identity) {
    return 'Cover of $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'To confirm ($count)';
  }

  @override
  String get recogNoProposals => 'All confirmed';

  @override
  String recogFromTo(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get logRevert => 'Restore';

  @override
  String get recogActionFailed => 'The action failed. Try again.';

  @override
  String get logRevertFailed =>
      'This correction could not be restored. Try again.';

  @override
  String get jamInviteNearby => 'Invite people nearby';

  @override
  String get jamInviteHint =>
      'Anyone who scans the QR or types the code joins the Jam.';

  @override
  String get jamBridgeConnecting => 'Connecting…';

  @override
  String get jamBridgeRetrying => 'Link interrupted, retrying…';

  @override
  String get jamBridgeUnreachable => 'Server unreachable';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Expires in $seconds s';
  }

  @override
  String get jamEnterCode => 'Join with a code';

  @override
  String get jamCodeLabel => 'Code';

  @override
  String get jamScanQr => 'Scan the QR';

  @override
  String get jamJoinAction => 'Join';

  @override
  String get jamCodeInvalid => 'Invalid code';

  @override
  String get jamCodeExpired => 'Code expired, ask for a new one';

  @override
  String get jamHostNoAnswer => 'The host did not answer';

  @override
  String get jamCustomBroker => 'This Jam uses a custom server: scan the QR';

  @override
  String get jamLinkReconnecting => 'Connection lost, retrying…';

  @override
  String get jamLinkUnreachable =>
      'Server unreachable: check your network or leave the Jam';

  @override
  String get jamHostSilent => 'Host unreachable, retrying…';

  @override
  String get jamMemberUnreachable => 'unreachable';

  @override
  String get jamRemoteActive => 'Remote Jam on';

  @override
  String get jamRemoteEnd => 'End';

  @override
  String get jamDeclinedHost => 'The host declined the request';

  @override
  String get jamBusyHost => 'The host already has a Jam running';

  @override
  String get jamWaitingHost => 'Waiting for the host to accept…';

  @override
  String get jamFriendsTitle => 'Jam friends';

  @override
  String get jamFriendsEmpty =>
      'No friends yet. After the first accepted join, the two devices save each other.';

  @override
  String get jamFriendRemove => 'Remove';

  @override
  String jamFriendRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get jamFriendRemoveBody =>
      'You will no longer recognise each other without asking. This device changes its announce key.';

  @override
  String get jamAutoAcceptFriends => 'Accept friends without asking';

  @override
  String get jamAutoAcceptFriendsHint =>
      'If a friend’s phone is stolen, whoever has it can join your Jam when nearby.';

  @override
  String get jamFriendBadge => 'Friend';

  @override
  String get jamNearbyJoin => 'Join a Jam nearby';

  @override
  String get jamBleTitle => 'Find nearby Jams';

  @override
  String get jamBleBody12 =>
      'Android asks for the “Nearby devices” permission to look for and announce Jams over Bluetooth. The app does not read where you are.';

  @override
  String get jamBleBody11 =>
      'The location permission is needed: Android requires it to scan over Bluetooth; the app does not read where you are.';

  @override
  String get jamBleAllow => 'Allow';

  @override
  String get jamBleNotNow => 'Not now';

  @override
  String get jamBleLocationOff =>
      'Turn on Android’s location: it is needed to look for Jams over Bluetooth. Meanwhile you can use the code or the QR.';

  @override
  String get jamNearbyScanTitle => 'Look for nearby Jams';

  @override
  String get jamNearbyScanHint => 'Over Bluetooth, only while the app is open';

  @override
  String get streamCardsUnavailable => 'Not available';

  @override
  String get streamCardsUnavailableBody =>
      'Lyrics, trivia and credits for this track did not arrive. It may be the network or the source.';

  @override
  String get closeKeyboard => 'Close keyboard';

  @override
  String get loadingContent => 'Loading…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ is picking $count tracks…',
      one: 'Casuale+ is picking 1 track…',
    );
    return '$_temp0';
  }

  @override
  String statsBarValue(String when, String time) {
    return '$when, $time';
  }

  @override
  String get homeRadioLive => 'Live';

  @override
  String get closeSearch => 'Close search';

  @override
  String get librarySearchHint => 'Search your library';

  @override
  String get genreMixTag => 'Suggested';

  @override
  String get genreMixOffJam => 'Suggestions off: Jam in progress';

  @override
  String get genreMixOffMetered => 'Suggestions off: mobile data';

  @override
  String get genreMixOffOffline => 'Suggestions off: no network';

  @override
  String get genreMixOffNoTool => 'Suggestions off: online tool missing';

  @override
  String get genreMixOffRateLimited => 'Suggestions paused: too many requests';

  @override
  String get playerEmptyTitle => 'Nothing playing';

  @override
  String get playerEmptyHint => 'Choose where to pick up.';

  @override
  String get playerEmptyNoQueue => 'Pick a track to start';

  @override
  String playerLastQueue(String name) {
    return 'Last queue: $name';
  }

  @override
  String get playerResumeLastQueue => 'Resume the last queue';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ of the library';

  @override
  String get playerShufflePlusLibrarySub =>
      'Your library shuffled, with suggested tracks';

  @override
  String get playerRecentlyAdded => 'Recently added';

  @override
  String get recogTitle => 'To confirm';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count suggested fixes. Review them one by one or accept them all.',
      one: '1 suggested fix',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Accept all ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fixes accepted',
      one: '1 fix accepted',
    );
    return '$_temp0. Files update in the background.';
  }

  @override
  String get recogNoProposalsHint => 'There is nothing left to check.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'The log keeps the last 30 days. Listens are not here: they are in History.';

  @override
  String get logPickEntry => 'Pick an entry to see its details.';

  @override
  String get logClearMenu => 'Clear the Log';

  @override
  String get logPauseAll => 'Pause all';

  @override
  String get logCancelAll => 'Cancel all';

  @override
  String get logImportsActionFailed =>
      'The operation failed on some imports (details in the Diagnostics file)';

  @override
  String get logCancelAllTitle => 'Cancel all imports?';

  @override
  String get logCancelAllBody =>
      'Imports in progress stop for good. Tracks already downloaded stay.';

  @override
  String get logCancelAllConfirm => 'Cancel all';

  @override
  String get logClearTitle => 'Clear the Log?';

  @override
  String get logClearConfirm => 'Clear';

  @override
  String get logPendingSub =>
      'Suggestions from the app: to review, they are not in the Log';

  @override
  String get logHowTitle => 'How to fix it';

  @override
  String get logTechTitle => 'Technical detail';

  @override
  String get logOpenSongs => 'See the tracks';

  @override
  String logHowSettings(String settings, String page) {
    return 'Open $settings, then “$page”.';
  }

  @override
  String logHowUpdate(String button) {
    return 'Tap “$button” next to yt-dlp.';
  }

  @override
  String get logHowWait => 'Wait a few minutes.';

  @override
  String get logHowOnline => 'Check that you are online.';

  @override
  String get logDlDone => 'Track downloaded';

  @override
  String get logDlFailed => 'Download failed';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks downloaded',
      one: '1 track downloaded',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Show the tracks';

  @override
  String get logDlGroupHide => 'Hide the tracks';

  @override
  String get logTransferDone => 'Tracks sent';

  @override
  String get logTransferFailed => 'Sending failed';

  @override
  String get logScanDone => 'Library updated';

  @override
  String get logScanDoneSub => 'All folders checked.';

  @override
  String get logScanStopped => 'Scan stopped';

  @override
  String get logScanFailed => 'Scan failed';

  @override
  String get logStoppedSub => 'It stopped before the end.';

  @override
  String get logFailedSub => 'It stopped because of an error.';

  @override
  String get logEnrichDone => 'Enrichment finished';

  @override
  String get logEnrichInterrupted => 'Enrichment interrupted';

  @override
  String get logEnrichInterruptedSub =>
      'It stopped because of an error; the work done is saved.';

  @override
  String get logBgDone => 'Lyrics and covers added';

  @override
  String get logBgDoneSub => 'Background completion.';

  @override
  String get logBgStopped => 'Completion stopped';

  @override
  String get logBgStoppedSub => 'No source is answering right now.';

  @override
  String get logBgFailed => 'Completion failed';

  @override
  String get logBgFailedSub => 'An error stopped it.';

  @override
  String get logSecondOpinion => 'Second opinion from YouTube Music';

  @override
  String get logSecondOpinionSub => 'The uncertain tracks were checked.';

  @override
  String get logSecondOpinionFailed => 'Second opinion interrupted';

  @override
  String get logCleanup => 'Duplicates searched';

  @override
  String get logCleanupSub => 'The library tracks were compared.';

  @override
  String get logGenres => 'Track genres read again';

  @override
  String get logGenresSub => 'The tracks’ tags were read to find every genre.';

  @override
  String get logCountries => 'Artists’ countries looked up';

  @override
  String get logCountriesSub =>
      'The home country of the artists in the library was looked up.';

  @override
  String get logReleases => 'New releases checked';

  @override
  String get logReleasesSub =>
      'Looked for new releases from the artists you follow.';

  @override
  String get logPodcasts => 'Podcasts updated';

  @override
  String get logRadio => 'Radios checked';

  @override
  String get logTaskFailed => 'Task failed';

  @override
  String logImportDone(String name) {
    return 'Playlist “$name” imported';
  }

  @override
  String logImportReady(String name) {
    return 'Playlist “$name” ready';
  }

  @override
  String get logImportFailed => 'Import failed';

  @override
  String get logImportRate => 'Import slowed down by YouTube';

  @override
  String get logImportPaused => 'Import paused';

  @override
  String get logWhyToolMissing =>
      'The component that downloads from YouTube is missing.';

  @override
  String get logWhyToolOld =>
      'The component that downloads from YouTube is too old.';

  @override
  String get logWhyNetwork => 'Network not available.';

  @override
  String get logWhyRate => 'YouTube asked to slow down.';

  @override
  String get logWhyFailing => 'Too many errors in a row: it was paused.';

  @override
  String get logCorrectionTitle => 'Title and artist corrected';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String logChipArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artists',
      one: '1 artist',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done of $total tracks';
  }

  @override
  String logChipUpdated(int count) {
    return '$count updated';
  }

  @override
  String logChipNotFound(int count) {
    return '$count not found';
  }

  @override
  String logChipNoResult(int count) {
    return '$count without result';
  }

  @override
  String get logFileTitle => 'Correction saved, file not updated';

  @override
  String get logHowFileMissing =>
      'Check that the track is still in its folder.';

  @override
  String get logHowFileReadOnly =>
      'Remove read-only from the file or its folder, then correct the track again.';

  @override
  String get logHowFileRetry =>
      'Check that there is free disk space and the file is not in use, then correct the track again.';

  @override
  String get logClearBody =>
      'This deletes every entry and removes finished downloads from the list. You will no longer be able to restore corrections. Your tracks stay where they are.';

  @override
  String logHowResume(String button) {
    return 'Tap “$button” on the paused import, in the activity list.';
  }

  @override
  String get logEnrichStopped => 'Enrichment stopped';

  @override
  String logCorrectionSem(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get smartAll => 'All conditions';

  @override
  String get smartAny => 'At least one';

  @override
  String get smartAllNote => 'Tracks must match every filter.';

  @override
  String get smartAnyNote => 'One matching filter is enough.';

  @override
  String get smartAddFilter => 'Add filter';

  @override
  String get smartGroupMusic => 'Music';

  @override
  String get smartGroupListening => 'Listening';

  @override
  String get smartGroupFile => 'Files';

  @override
  String get smartFieldAlbumArtist => 'Album artist';

  @override
  String get smartFieldCountry => 'Nationality';

  @override
  String get smartFieldPlays => 'Plays';

  @override
  String get smartFieldLastPlayed => 'Last played';

  @override
  String get smartFieldAdded => 'Added';

  @override
  String get smartFieldBitrate => 'Bit rate';

  @override
  String get smartFieldFolder => 'Folder';

  @override
  String get smartFlagLyrics => 'With lyrics';

  @override
  String get smartEnrichedOnly => 'Only for enriched tracks';

  @override
  String get smartInclude => 'Include';

  @override
  String get smartExclude => 'Exclude';

  @override
  String get smartPickValues => 'Choose values';

  @override
  String get smartAddValue => 'Add';

  @override
  String get smartValueHint => 'Type a value';

  @override
  String get smartDone => 'Done';

  @override
  String get smartIncomplete => 'Incomplete: finish it or remove it to save.';

  @override
  String get smartRemoveFilter => 'Remove filter';

  @override
  String smartRemoveValue(String value) {
    return 'Remove $value';
  }

  @override
  String get smartFrom => 'From';

  @override
  String get smartTo => 'To';

  @override
  String get smartMoreThan => 'More than';

  @override
  String get smartLessThan => 'Less than';

  @override
  String get smartEqualTo => 'Equal to';

  @override
  String get smartAgeRecent => 'In the last';

  @override
  String get smartAgeOlder => 'For more than';

  @override
  String get smartDays => 'days';

  @override
  String get smartMinutes => 'minutes';

  @override
  String get smartContains => 'Contains';

  @override
  String get smartAdvancedNote => 'The rule text, read only.';

  @override
  String get smartNotVisual =>
      'This rule is too elaborate for the filter editor. It stays as it is: you can see it under Advanced, and saving it untouched changes nothing.';

  @override
  String get smartNoFilters => 'Add a filter to start.';

  @override
  String get smartLimitShort => 'Limit';

  @override
  String get smartIs => 'Is';

  @override
  String get smartRestart => 'Start over with filters';

  @override
  String get smartRestarted => 'Rule cleared';

  @override
  String get smartCountError => 'Count unavailable. Check the rules.';

  @override
  String artistMergedNote(int count) {
    return '$count profiles merged';
  }

  @override
  String get artistSplit => 'Split profiles';

  @override
  String get artistMergeWith => 'Merge with…';

  @override
  String artistSameWarn(String name) {
    return 'This looks like the same artist as another profile ($name).';
  }

  @override
  String get artistMergeYes => 'Merge';

  @override
  String get artistNotSame => 'They are different';

  @override
  String get artistMerged => 'Profiles merged.';

  @override
  String get artistSplitDone => 'Profiles split.';

  @override
  String get artistNotSameDone =>
      'Okay, I won’t ask again for these two profiles.';

  @override
  String get artistMergePick => 'Which profile?';

  @override
  String get mergedSheetTitle => 'Merged profiles';

  @override
  String get artistMainProfile => 'Main';

  @override
  String artistOtherProfileOf(String name) {
    return 'Other profile of $name';
  }

  @override
  String get artistSeparate => 'Split';

  @override
  String get artistSeparated => 'Profile split off.';

  @override
  String get settingsMergedArtists => 'Merged artists';

  @override
  String get settingsMergedArtistsHint =>
      'See the merged profiles and split them, or remove the “different” marks.';

  @override
  String get mergedArtistsEmpty => 'No merged artists.';

  @override
  String get mergedArtistsEmptyHelp =>
      'When you merge two profiles of the same artist, they show up here.';

  @override
  String get mergedArtistsSplitAll => 'Split all';

  @override
  String get notSameTitle => 'Marked as different';

  @override
  String get notSameRemove => 'Remove';

  @override
  String get podcastSearchLens => 'Search podcasts';

  @override
  String get podcastSubscribedLabel => 'Following';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'The chart is not responding. It happens, it is not your fault.';

  @override
  String get podcastNoFeed => 'Apple has no feed for this podcast.';

  @override
  String get podcastGenreArts => 'Arts';

  @override
  String get podcastGenreBusiness => 'Business';

  @override
  String get podcastGenreComedy => 'Comedy';

  @override
  String get podcastGenreEducation => 'Education';

  @override
  String get podcastGenreKids => 'Kids & Family';

  @override
  String get podcastGenreHealth => 'Health & Fitness';

  @override
  String get podcastGenreTvFilm => 'TV & Film';

  @override
  String get podcastGenreMusic => 'Music';

  @override
  String get podcastGenreNews => 'News';

  @override
  String get podcastGenreReligion => 'Religion & Spirituality';

  @override
  String get podcastGenreScience => 'Science';

  @override
  String get podcastGenreSports => 'Sports';

  @override
  String get podcastGenreTechnology => 'Technology';

  @override
  String get podcastGenreSociety => 'Society & Culture';

  @override
  String get podcastGenreGovernment => 'Government';

  @override
  String get podcastGenreHistory => 'History';

  @override
  String get podcastGenreTrueCrime => 'True Crime';

  @override
  String podcastSubscribeTo(String name) {
    return 'Follow $name';
  }

  @override
  String get searchSimilarLooking => 'Looking for similar tracks…';

  @override
  String searchSimilarQueued(String title) {
    return 'Queue: «$title» and similar tracks';
  }

  @override
  String searchSimilarNone(String title) {
    return 'No similar tracks: playing only «$title»';
  }

  @override
  String get searchSeeQueue => 'See queue';

  @override
  String queueSimilarTo(String title) {
    return 'Similar to «$title»';
  }

  @override
  String get queueSimilarTag => 'YouTube Music radio';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tracks',
      one: '1 track',
    );
    return '$_temp0, $owned already in the library';
  }

  @override
  String get queueSimilarSearching => 'Looking for similar tracks…';

  @override
  String get dislikeSheetTitle => 'Don’t like the track or the artist?';

  @override
  String get dislikeSheetTrack => 'Just this track';

  @override
  String dislikeSheetTrackHint(String title) {
    return '“$title” won’t come back, unless it is very close to what you listen to.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'All of $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'No track by $artist will be suggested to you again.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist won’t be suggested to you again';
  }

  @override
  String get artistBlockedLabel => 'Artist blocked';

  @override
  String dislikesBlockedOn(String date) {
    return 'Excluded on $date';
  }

  @override
  String get podcastFollow => 'Follow';

  @override
  String get podcastFollowing => 'Following';

  @override
  String podcastFollowLabel(String name) {
    return 'Follow $name';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return 'Stop following $name';
  }

  @override
  String get podcastPreviewNote =>
      'Preview: you do not follow it yet. Episodes play as a stream.';

  @override
  String get podcastPreviewFollowed =>
      'It is now in your podcasts. Your place is still saved.';

  @override
  String get podcastFollowedMsg => 'Added to your podcasts';

  @override
  String get podcastUnfollowedMsg =>
      'You no longer follow it. Episodes stay playable';

  @override
  String podcastPlayStream(String title) {
    return 'Play as a stream: $title';
  }

  @override
  String get podcastStreamUnavailable => 'This podcast cannot be streamed yet.';

  @override
  String get podcastUnfollowTitle => 'Stop following?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count downloaded episodes. Keep them or delete them?',
      one: 'You have 1 downloaded episode. Keep it or delete it?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Keep';

  @override
  String get podcastDeleteDownloads => 'Delete';

  @override
  String get lyricsWrite => 'Write';

  @override
  String get lyricsEdit => 'Edit lyrics';

  @override
  String get lyricsDelete => 'Delete lyrics';

  @override
  String get lyricsSyncSwitch => 'Synced lyrics';

  @override
  String get lyricsEditorTitle => 'Track lyrics';

  @override
  String get lyricsEditorLabel => 'Paste or write here';

  @override
  String get lyricsEditorHint =>
      'Write or paste the lyrics, one line per verse.';

  @override
  String get lyricsEditorInfo =>
      'If lines start with a time, like [01:23.45], the text is recognised as synced and follows the track. Otherwise it stays plain text. Saving it here stops the automatic search from replacing it.';

  @override
  String get lyricsEditorSaveA11y => 'Save the lyrics';

  @override
  String get lyricsDetectNone => 'Nothing to save yet';

  @override
  String lyricsDetectSynced(int count) {
    return 'Recognised as synced: $count timed lines';
  }

  @override
  String get lyricsDetectPlain => 'Plain text, no timestamps';

  @override
  String get lyricsEmptyWarn => 'Write something before saving';

  @override
  String get lyricsSavedSynced => 'Lyrics saved, synced';

  @override
  String get lyricsSavedPlain => 'Lyrics saved, plain text';

  @override
  String get lyricsDeleted => 'Lyrics deleted';

  @override
  String get lyricsSyncedKept =>
      'The synced version is kept: turn it back on from the menu.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Open the folder $name in the file manager. $path';
  }

  @override
  String get memoryOpenFolderFailed => 'Can’t open the folder: path copied';

  @override
  String get lyricsSyncStateOn => 'on';

  @override
  String get lyricsSyncStateOff => 'off';

  @override
  String get lyricsDeleteFailed => 'Could not delete the lyrics';

  @override
  String get lyricsSaveFailed => 'Could not save the lyrics';

  @override
  String get daylistSlot0 => 'Early morning';

  @override
  String get daylistSlot1 => 'Late morning';

  @override
  String get daylistSlot2 => 'Early afternoon';

  @override
  String get daylistSlot3 => 'Late afternoon';

  @override
  String get daylistSlot4 => 'Evening';

  @override
  String get daylistSlot5 => 'Late evening';

  @override
  String get daylistSlot6 => 'Night';

  @override
  String get daylistSlot7 => 'Late night';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, now';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'Daylist: $name. $_temp0. Updates at $time';
  }

  @override
  String get daylistPlay => 'Play the daylist';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Updates at $time with “$slot”';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Only $count tracks: the library has few for this part of the day.',
      one: 'Only 1 track: the library has few for this part of the day.',
    );
    return '$_temp0';
  }

  @override
  String daylistSuggestedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions',
      one: '1 suggestion',
    );
    return '$_temp0 from YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Daylist settings';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'A 50-track playlist that changes with every part of the day. Tap a slot to choose its genres.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots on',
      one: '1 slot on',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, share $percent%';
  }

  @override
  String get daylistSlotOff => 'Off';

  @override
  String get daylistTooFewWarn => 'Fewer than 15 tracks: no daylist is made';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, on';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, off';
  }

  @override
  String get daylistResetAll => 'Restore the defaults';

  @override
  String get daylistResetTitle => 'Restore everything?';

  @override
  String get daylistResetBody =>
      'Times, genres, filters and shares of all slots go back to the defaults. Daylists already made stay until the next change.';

  @override
  String get daylistResetGo => 'Restore';

  @override
  String get daylistSlotSwitch => 'Daylist in this slot';

  @override
  String daylistRegenAt(Object time) {
    return 'Rebuilt at $time';
  }

  @override
  String get daylistNoCard => 'No card on Home';

  @override
  String get daylistStartsAt => 'Starts at';

  @override
  String daylistEndsAt(Object time) {
    return 'Ends at $time';
  }

  @override
  String get daylistEarlier => 'One hour earlier';

  @override
  String get daylistLater => 'One hour later';

  @override
  String get daylistPrefer => 'Genres';

  @override
  String get daylistAvoid => 'Genres to avoid';

  @override
  String get daylistAdd => 'Add';

  @override
  String get daylistAddPrefer => 'Add a genre to prefer';

  @override
  String get daylistAddAvoid => 'Add a genre to avoid';

  @override
  String daylistAddNamed(Object genre) {
    return 'Add $genre';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, preferred, tap to remove';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, avoided, tap to remove';
  }

  @override
  String get daylistShare => 'Share of online suggestions';

  @override
  String get daylistShareFrom => 'Suggested by YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own of mine + $suggested suggested';
  }

  @override
  String get daylistResetSlot => 'Restore this slot to the defaults';

  @override
  String get romanization => 'Transliteration';

  @override
  String get romanizationEdit => 'Edit transliteration';

  @override
  String get romanizationDelete => 'Delete transliteration';

  @override
  String get romanizationDeleted => 'Transliteration deleted';

  @override
  String get romanizationDeleteFailed => 'Could not delete the transliteration';

  @override
  String get romanizationSaveFailed => 'Could not save the transliteration';

  @override
  String get romanizationEditorTitle => 'Transliteration of the lyrics';

  @override
  String get romanizationEditorLabel => 'One line for each line of the lyrics';

  @override
  String get romanizationEditorHint =>
      'Write the transliteration, one line for each line of the lyrics.';

  @override
  String get romanizationEditorInfo =>
      'Lines follow the order of the lyrics; leave a line empty if it has no transliteration. What you write here takes precedence over a found one.';

  @override
  String get romanizationEmptyWarn => 'Nothing to save';

  @override
  String get romanizationSaveA11y => 'Save transliteration';

  @override
  String get romanizationSaved => 'Transliteration saved';

  @override
  String get romanizationUnavailable =>
      'Transliteration not available for this text';

  @override
  String get romanizationDownloading => 'Downloading the Chinese dictionary…';

  @override
  String get chineseDictionary => 'Chinese dictionary';

  @override
  String get chineseDictionaryDownload => 'Download';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, the Chinese dictionary from MDBG used for transliteration. License CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Source: https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody => 'Your changes have not been saved.';

  @override
  String get queueUpNext => 'Up next in queue';

  @override
  String get downloadedNoPlaylist => 'Downloaded, not in a playlist';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Every downloaded track is already in a playlist';

  @override
  String get pauseOnZeroVolume => 'Pause when the volume is at zero';

  @override
  String get extMatching => 'matching';

  @override
  String get extFindByHand => 'Search by hand';

  @override
  String get extNotFoundLabel => 'not found, search by hand';

  @override
  String get extDownloadAll => 'Download all';

  @override
  String get extNotPublic => 'This playlist is not public or does not exist';

  @override
  String get extUnreadable =>
      'I can’t read this playlist (the page has changed)';

  @override
  String get extExportifyFull => 'Import the full playlist with Exportify';

  @override
  String extTruncated(int count) {
    return 'Showing the first $count tracks.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'Raising the volume again resumes the music, only if this feature paused it.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Position $n of $total';
  }

  @override
  String get queueReorderHandle => 'Drag to reorder';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Saved as «$name»';
  }

  @override
  String get extSaveNothing => 'No track ready to save';

  @override
  String get shareLinkInvalid => 'This share link is not valid';

  @override
  String get shareImportBusy => 'An import is already running';

  @override
  String get shareImportNeedsYoutube =>
      'Listening needs the full version of FreeKmusic.';

  @override
  String get shareImportOffline =>
      'A connection is needed to import the tracks';

  @override
  String get shareImportNetwork => 'Check your connection and try again';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'Looking up $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Saved as «$name»: $found of $total';
  }

  @override
  String get extRefresh => 'Refresh';

  @override
  String shazamAdded(String title) {
    return 'Added to Da Shazam: $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Already in Da Shazam: $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'Not found on YouTube Music: $title';
  }

  @override
  String get shazamOffline => 'No connection: the Shazam track was not added.';

  @override
  String get ytErrInternal =>
      'Internal app error (not YouTube): restart the app and try again';

  @override
  String get activityYtDlp => 'Downloading yt-dlp';

  @override
  String get ytDlpMissingBanner =>
      'yt-dlp is missing: it is needed to search and download online';

  @override
  String get csvImportNoPortal =>
      'The file picker does not answer: install xdg-desktop-portal-gtk (or xdg-desktop-portal-kde) and restart the session';

  @override
  String get logPlayFailed => 'Playback failed';

  @override
  String logPlayFailedSub(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get chartGenrePop => 'Pop';

  @override
  String get chartGenreRap => 'Rap & Hip-hop';

  @override
  String get chartGenreRock => 'Rock';

  @override
  String get chartGenreDance => 'Dance & Electronic';

  @override
  String get chartGenreRnb => 'R&B & Soul';

  @override
  String get chartGenreLatin => 'Latin & Reggaeton';

  @override
  String get chartGenreItalian => 'Italian';

  @override
  String get chartGenreIndie => 'Indie & Alternative';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Classical';

  @override
  String get chartGenreMetal => 'Metal';

  @override
  String get chartGenreCountry => 'Country';

  @override
  String chartTitle(String genre) {
    return 'Top 20: $genre';
  }

  @override
  String chartSourceDeezer(String when) {
    return 'Deezer chart, updated $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Apple Music chart, $country, updated $when';
  }

  @override
  String get chartGridTitle => 'Top 20 by genre';

  @override
  String get chartCountryTitle => 'Chart country';

  @override
  String get chartCountryAuto => 'Automatic (device region)';

  @override
  String get storageWhere => 'Where you keep your music';

  @override
  String get storageModeDevice => 'On the device';

  @override
  String get storageModeStream => 'Streaming';

  @override
  String get downloadFolder => 'Where to save downloads';

  @override
  String get downloadFolderDefault => 'The Music folder (default)';

  @override
  String get downloadFolderReset => 'Back to the default folder';

  @override
  String get downloadMemory => 'Download storage';

  @override
  String get downloadMemoryInternal => 'Internal storage';

  @override
  String downloadMemorySd(String name) {
    return 'SD card ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'SD card not inserted ($name)';
  }

  @override
  String get downloadMemoryRestart => 'The change applies at the next start.';

  @override
  String get downloadMemorySdLegacy =>
      'On this Android version the files on the SD card live in the app folder and disappear if you uninstall the app.';

  @override
  String get onboardingStorageSdHint =>
      'Keep downloads and cache on the SD card.';

  @override
  String get onboardingStorageTitle => 'Where do you keep your music?';

  @override
  String get onboardingStorageBody =>
      'Keep tracks as files on the device, or save them and listen in streaming. You can change it any time in settings.';

  @override
  String onboardingStorageFree(String size) {
    return 'Free space: $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '“Add” downloads the file: it stays on the device and plays without a network.';

  @override
  String get onboardingStorageStreamHint =>
      '“Add” saves the track to the library without a file: it plays in streaming and takes little space.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of $total tracks available',
      one: '1 of $total tracks available',
    );
    return 'Offline: $_temp0';
  }

  @override
  String get addToLibrary => 'Add to library';

  @override
  String get ytDownloadOnDevice => 'Download to the device';

  @override
  String get libraryFilterLabel => 'Library filter';

  @override
  String get libraryAddFailed => 'Could not add the track to the library';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added added to the library, $failed failed';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks added to the library',
      one: '1 track added to the library',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added added to the library, $skipped already there or in progress';
  }

  @override
  String get noStreamedTracks =>
      'No streamed tracks. Use “Add to library” on an online track.';

  @override
  String get autoBackup => 'Automatic backup';

  @override
  String get autoBackupHint =>
      'Once a week it saves a backup in the folder you choose, keeping the last 3.';

  @override
  String get autoBackupFolder => 'Backup folder';

  @override
  String get autoBackupNever => 'never';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, last: $last';
  }

  @override
  String get logBackup => 'Automatic backup';

  @override
  String get logBackupSub => 'Saved in the chosen folder.';

  @override
  String get autoBackupHintAndroid =>
      'Backups go to Documents/FreeKmusic: copy them elsewhere to keep them safe.';

  @override
  String get logBackupFailed => 'Automatic backup failed';

  @override
  String get qualityDownload => 'Download quality';

  @override
  String get qualityStream => 'Streaming quality';

  @override
  String get qualityHigh => 'High';

  @override
  String get qualityMedium => 'Medium (~128 kbps)';

  @override
  String get qualityLow => 'Low (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Free up space';

  @override
  String get freeSpaceIntro =>
      'These tracks become streams: the file is deleted, favourites, playlists and plays stay.';

  @override
  String get freeSpaceStale => 'Not played for 90 days';

  @override
  String get freeSpaceOthers => 'Other downloads';

  @override
  String freeSpaceAll(int n, String size) {
    return 'All downloads ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return 'Free up $size';
  }

  @override
  String get freeSpaceEmpty => 'No downloads to free up.';

  @override
  String get freeSpaceBusy => 'A scan is running: try again when it ends.';

  @override
  String get freeSpaceConfirmTitle => 'Free up the space?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks become streams and their files are deleted.',
      one: '1 track becomes a stream and its file is deleted.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks freed',
      one: '1 track freed',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks were not freed: their files are still there.',
      one: '1 track was not freed: its file is still there.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks downloading',
      one: '1 track downloading',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Already all offline';

  @override
  String logVanishedReplaced(String name) {
    return 'Track replaced: $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Track no longer available: $name';
  }

  @override
  String get karaoke => 'Karaoke';

  @override
  String get karaokeVoice => 'Voice';

  @override
  String karaokePercent(int percent) {
    return '$percent %';
  }

  @override
  String karaokePill(int percent) {
    return 'Voice $percent %';
  }

  @override
  String get karaokeBypassed => 'Off on episodes and radio';

  @override
  String get karaokeHighQualityNote =>
      'Separating on the phone, about 1–2 minutes.';

  @override
  String get karaokeHighQualityModel => 'Downloading the model';

  @override
  String get karaokeHighQualitySeparating => 'Separating on the phone';

  @override
  String get karaokeHighQualityWaiting => 'Waiting for the track to download';

  @override
  String get karaokeHighQualityFailed =>
      'Separation failed: the original keeps playing.';

  @override
  String get showKaraoke => 'Show karaoke';

  @override
  String get showKaraokeHint => 'The microphone button in the player';

  @override
  String karaokeCostModel(int mb) {
    return 'Downloads $mb MB the first time';
  }

  @override
  String get karaokeCostTrack => 'The track has to be downloaded in full';

  @override
  String get karaokeStart => 'Start';

  @override
  String get karaokeRetry => 'Retry';

  @override
  String get grantPermission => 'Grant';

  @override
  String get audioPermissionBanner =>
      'Without permission to read audio, FreeKmusic cannot see your music.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks cannot be played',
      one: '1 track cannot be played',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder =>
      'Karaoke on for 20 minutes without being used';

  @override
  String get karaokeTurnOff => 'Turn off';

  @override
  String get instrumentalTrack => 'Instrumental track';

  @override
  String get backupContents =>
      'The backup holds: library, covers, playlists (smart ones too) and favourites, plays, lyrics, radios, podcasts, followed artists, settings and themes. The music itself is not included.';

  @override
  String get backupExportPlaylists => 'Export playlists';

  @override
  String get backupExportPlaylistsHint =>
      'One file per playlist, to use elsewhere.';

  @override
  String get backupImportPlaylists => 'Import playlists';

  @override
  String get backupImportPlaylistsHint => 'From a playlist file (CSV).';

  @override
  String get restoreRestarting =>
      'Ready: the app restarts to finish the restore.';

  @override
  String get restoreSearchOnline => 'Search online';

  @override
  String get restoreListCopied => 'List copied to the clipboard';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get downloadBarDone => 'Downloaded';

  @override
  String downloadBarProgress(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Also download the files';

  @override
  String get csvImportDownloadTooHint =>
      'Tracks are normally saved for streaming, with no file. When on, they are also downloaded to the device.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'Tracks you download go to the FreeKmusic folder, inside the folder you pick here.';

  @override
  String get albumMissingTitle => 'More tracks from the album';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n streamed tracks',
      one: '1 streamed track',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks',
      one: '1 track',
    );
    return 'You are using mobile data. $_temp0, about $mb MB: download?';
  }

  @override
  String get modelsTitle => 'Downloaded translations and dictionaries';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count installed, $size',
      one: '1 installed, $size',
      zero: 'None installed',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Space used: $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Installed, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'Not installed, about $size';
  }

  @override
  String get modelsDownloading => 'Downloading…';

  @override
  String get modelsQueued => 'Queued';

  @override
  String get modelsOffline => 'A connection is needed to download the models.';

  @override
  String get modelsLoadFailed => 'Could not read the models.';

  @override
  String get modelsCancelled =>
      'Cancelled. A language download that has already started cannot be stopped.';

  @override
  String modelsDeleteOne(String name) {
    return 'Delete $name';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Download selected ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Delete selected ($count)';
  }

  @override
  String get modelsDownloadTitle => 'Download the selected models?';

  @override
  String modelsDownloadBody(String size) {
    return 'About $size will be downloaded.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'You are using mobile data. About $size will be downloaded: continue?';
  }

  @override
  String get modelsDeleteTitle => 'Delete the selected models?';

  @override
  String modelsDeleteBody(String size) {
    return 'About $size will be freed. You can download them again from here.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Download failed: $name. Check the connection and try again.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'Could not delete: $name. Try again.';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists removed',
      one: '1 playlist removed',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorites added',
      one: '1 favorite added',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorites removed',
      one: '1 favorite removed',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks saved',
      one: '1 track saved',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed from saved',
      one: '1 track removed from saved',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hearts added',
      one: '1 heart added',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hearts removed',
      one: '1 heart removed',
    );
    return '$_temp0';
  }

  @override
  String syncTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lyrics',
      one: '1 lyrics',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listens',
      one: '1 listen',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'Incoming: $items';
  }

  @override
  String get syncSettingsTitle => 'Different settings (choose which to apply)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'here: $local, there: $remote';
  }

  @override
  String get syncOn => 'on';

  @override
  String get syncOff => 'off';

  @override
  String get syncSettingUndo => 'Show “Undo” after an action';

  @override
  String get syncSettingSortDirection => 'Sort direction';

  @override
  String get syncSettingShuffleEvery => 'Casuale+: how often a suggestion';

  @override
  String get syncSettingCrossfade => 'Crossfade length';

  @override
  String get syncRemovalNote =>
      'Some items will be removed from this device’s library. Files are never deleted.';

  @override
  String syncApplyRemoving(int count) {
    return 'Apply and remove $count';
  }

  @override
  String get syncNotMineNote =>
      'Only playlists are coming. If you expected more, mark this device as yours on the other one too.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Synced: $count items',
      one: 'Synced: 1 item',
      zero: 'Nothing to sync',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return '$version has arrived';
  }

  @override
  String updateFrom(String version) {
    return 'from $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Update ($size MB)';
  }

  @override
  String get updateSelfHint =>
      'The app closes, updates and reopens. Your data stays.';

  @override
  String get updateBrowserHint =>
      'The browser opens to download the file. Your data stays.';

  @override
  String get updateKeepListening => 'You can keep listening.';

  @override
  String get updateHighlight => 'Highlight';

  @override
  String get updateAlsoHere => 'Also in this version';

  @override
  String updateFixes(int count) {
    return 'Fixes ($count)';
  }

  @override
  String get updateFixesGeneric => 'Fixes and improvements';

  @override
  String get updateAllChanges => 'All changes on GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Updated to $version';
  }

  @override
  String get whatsNewSafe =>
      'Your library, playlists and settings are where you left them.';

  @override
  String get whatsNewStart => 'Done';

  @override
  String get whatsNewTile => 'What’s new in this version';

  @override
  String get updateNews => 'What’s new';

  @override
  String get updateNew => 'new';

  @override
  String get shareKindTrack => 'Track';

  @override
  String get shareUntitled => 'Untitled';

  @override
  String get libraryHistorySub => 'Recently played';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count genres',
      one: '1 genre',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files are outside the library folders',
      one: 'The file is outside the library folders',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Add to library';

  @override
  String get openPortalFile =>
      'The file is outside the folders the app can read: add its folder from the Library';

  @override
  String get flatpakDataTitle => 'Data from another version?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'This Flatpak app uses its own, empty data folder. If you used the AppImage or deb before, your library is in $oldDir. To bring it here, close the app, paste this command in a terminal (outside the Flatpak) and then reopen the app: data and settings will end up in $newDir. The app copies nothing by itself.';
  }

  @override
  String get flatpakDataCopy => 'Copy command';

  @override
  String get updateFlatpakHint =>
      'I download the file; then close the app and paste the command in a terminal.';

  @override
  String tableSortBy(String column) {
    return 'Sort by $column';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, ascending';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, descending';
  }

  @override
  String get tableNumberColumn => 'Number';

  @override
  String get viewDensity => 'Grid density';

  @override
  String get densitySmall => 'small';

  @override
  String get densityMedium => 'medium';

  @override
  String get densityLarge => 'large';

  @override
  String get settingsPageShortcuts => 'Shortcuts';

  @override
  String get shortcutGroupPlayback => 'Playback';

  @override
  String get shortcutGroupNavigation => 'Navigation';

  @override
  String get shortcutGroupSearch => 'Search';

  @override
  String get shortcutGroupApp => 'App';

  @override
  String get shortcutPlayPause => 'Play or pause';

  @override
  String get shortcutPrevious => 'Previous track';

  @override
  String get shortcutNext => 'Next track';

  @override
  String get shortcutVolumeDown => 'Volume down';

  @override
  String get shortcutVolumeUp => 'Volume up';

  @override
  String get shortcutBack => 'Back';

  @override
  String get shortcutForward => 'Forward';

  @override
  String get shortcutReload => 'Reload the page';

  @override
  String get shortcutSettings => 'Open settings';

  @override
  String get shortcutSearch => 'Go to Search';

  @override
  String get shortcutPasteLink => 'Search and paste a link';

  @override
  String get shortcutShowList => 'Show the list of shortcuts';

  @override
  String get shortcutQuit => 'Quit FreeKmusic';

  @override
  String get shortcutKeySpace => 'Space';

  @override
  String get trayPlayPause => 'Play/Pause';

  @override
  String get trayNext => 'Next';

  @override
  String get trayShowHide => 'Show/Hide';

  @override
  String get trayQuit => 'Quit';

  @override
  String get closeToTray => 'Music keeps playing when you close the window';

  @override
  String get closeToTrayHint =>
      'Closing the window keeps the music playing in the background, with its menu in the system tray. Off on Linux: GNOME shows the tray only with the AppIndicator extension.';

  @override
  String get closeToTrayUnavailable =>
      'This desktop has no system tray: the window always closes.';

  @override
  String get dropHint => 'Drop to listen';

  @override
  String get dropRejected => 'Drop audio files only, not folders';

  @override
  String get playlistSearchOrCreate => 'Search or create a playlist';

  @override
  String playlistCreateNamed(String name) {
    return 'Create “$name”';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add to $n playlists',
      one: 'Add to 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Already there';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Added to $n playlists',
      one: 'Added to 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'No playlist called “$name”';
  }

  @override
  String get playlistAddFailed => 'Could not add the tracks to a playlist';

  @override
  String get smartMixSwitch => 'Add similar tracks you don’t have';

  @override
  String get offerNothingToSend => 'None of these tracks can be sent';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Sent $sent tracks',
      one: 'Sent 1 track',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n files missing',
      one: '1 file missing',
    );
    return '$_temp0 of $total to $name: $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Sent $sent tracks',
      one: 'Sent 1 track',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non-YouTube streams cannot be sent',
      one: '1 non-YouTube stream cannot be sent',
    );
    return '$_temp0 of $total to $name: $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Sent $sent tracks',
      one: 'Sent 1 track',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n not available on this device',
      one: '1 not available on this device',
    );
    return '$_temp0 of $total to $name: $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Sent $sent tracks',
      one: 'Sent 1 track',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cannot be sent',
      one: '1 cannot be sent',
    );
    return '$_temp0 of $total to $name: $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'Playlist “$name”';
  }

  @override
  String continueOn(String name) {
    return 'Continue on $name';
  }

  @override
  String continueFrom(String name) {
    return 'Continue here from $name';
  }

  @override
  String get continueUnreachable => 'Unreachable';

  @override
  String get continueOutdated => 'Update the app to continue here';

  @override
  String get continueJamNote => 'Leave the Jam to continue elsewhere';

  @override
  String continueListeningOn(String name) {
    return 'Listening on $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'Listening on $name: Continue here';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Continue here: $track';
  }

  @override
  String continueArrived(String name) {
    return 'Continuing from $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks skipped',
      one: '1 track skipped',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'Continuing from $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Continue on $name: done';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name is unreachable';
  }

  @override
  String continueFailRefused(String name) {
    return '$name did not accept';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name did not answer in time';
  }

  @override
  String get continueFailBusy => 'A handover is already in progress';

  @override
  String continueFailOutdated(String name) {
    return 'Update the app on $name to continue';
  }

  @override
  String get continueFailNothing => 'Nothing is playing';

  @override
  String continueSharingWith(String name) {
    return 'Sharing tracks with $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return '$name is playing $track';
  }

  @override
  String get continueSuggestionAction => 'Continue here';

  @override
  String get continueSuggestionDismiss => 'Not now';

  @override
  String get continueSuggestSetting => 'Suggest continuing here';

  @override
  String get continueSuggestSettingHint =>
      'Shows a prompt when another of your devices is playing';

  @override
  String get playlistDeleted => 'Playlist deleted';

  @override
  String get podcastDeleteFileTitle => 'Delete the file?';

  @override
  String get podcastDeleteFileBody => 'You can download it again.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count files?',
      one: 'Delete 1 file?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody => 'You can download them again.';

  @override
  String get podcastDeleteFiles => 'Delete the files';

  @override
  String get podcastMarkHeardMany => 'Mark as heard';

  @override
  String get podcastMarkNotHeardMany => 'Mark as not heard';

  @override
  String get podcastStateStarted => 'Started';

  @override
  String get podcastStateNotDownloaded => 'Not downloaded';

  @override
  String get podcastNoDescription => 'No description.';

  @override
  String get podcastFilterUnplayed => 'Not heard';

  @override
  String get podcastFilterDownloaded => 'Downloaded';

  @override
  String get podcastFilterStarted => 'Started';

  @override
  String get podcastEpisodeSearchHint => 'Search episodes';

  @override
  String get podcastOrderNewest => 'Show newest first';

  @override
  String get podcastOrderOldest => 'Show oldest first';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files not deleted',
      one: '1 file not deleted',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'The action failed on some episodes';

  @override
  String get offlineAutoTitle => 'Download list tracks automatically';

  @override
  String get offlineAutoSub =>
      'Downloads the tracks of the chosen lists by itself, without mobile data';

  @override
  String get offlineBatteryNotice => 'Downloading automatically uses battery';

  @override
  String get offlineListFavorites => 'Favourites';

  @override
  String get offlineListDaylist => 'Current daylist';

  @override
  String get offlineListRecent => 'Last 50 played';

  @override
  String get offlineCapTitle => 'Space for Offline';

  @override
  String offlineRowTitle(String size) {
    return 'Offline: $size';
  }

  @override
  String get offlineCleared => 'Offline area emptied';

  @override
  String get offlineDownloadNow => 'Download now';

  @override
  String get offlineMeteredAsk => 'You are using mobile data. Download anyway?';

  @override
  String get offlineSection => 'Offline';

  @override
  String offlineProgress(int done, int total) {
    return '$done of $total tracks';
  }

  @override
  String get offlineClearFailed => 'Could not empty the Offline area';

  @override
  String get offlineClearAsk =>
      'Empty the Offline area? Tracks go back to streaming.';

  @override
  String get offlineNoNetwork => 'No connection: can’t download now';

  @override
  String get resumeSection => 'Resume when I connect headphones';

  @override
  String get resumeHint =>
      'The queue picks up where it was when the chosen device connects';

  @override
  String get resumeNoDevices =>
      'No paired Bluetooth device: pair one in Android settings';

  @override
  String get resumePermission =>
      'Bluetooth permission is needed to see the devices';

  @override
  String get resumePermissionDenied =>
      'Permission denied: enable it in the app settings';

  @override
  String get resumeReadFailed => 'The Bluetooth devices could not be read';

  @override
  String get resumeAuto => 'Resume on its own';

  @override
  String get resumeAutoHint => 'Android asks to confirm each device, once';

  @override
  String resumeDevice(String name) {
    return 'Resume with $name';
  }

  @override
  String get betterMenu => 'Find a better version';

  @override
  String get betterTitle => 'Better version';

  @override
  String get betterSearching => 'Searching online…';

  @override
  String get betterDownloading => 'Downloading the version found…';

  @override
  String get betterNotFound => 'There is no better version of this online.';

  @override
  String get betterNow => 'Now';

  @override
  String get betterFound => 'Found online';

  @override
  String get betterQuality => 'Quality';

  @override
  String get betterDuration => 'Duration';

  @override
  String get betterFormat => 'Format';

  @override
  String get betterListenNow => 'Listen to the current file';

  @override
  String get betterListenFound => 'Listen to the version found';

  @override
  String betterTruncated(int seconds) {
    return 'Your file ends $seconds s before the version found: it is truncated.';
  }

  @override
  String get betterTrashNote =>
      'The old file goes to the app’s Trash for 30 days: you can restore it from there. Playlists, plays, favorite and lyrics stay with the track. Tags are written to the new file only if tag writing is on.';

  @override
  String get betterListenFirst =>
      'Listen to the found version before replacing.';

  @override
  String get betterReplace => 'Replace';

  @override
  String get betterDiscard => 'Discard';

  @override
  String get betterReplaced =>
      'File replaced. The old one is in the app’s Trash.';

  @override
  String get betterErrNetwork =>
      'Network or download failed: the track is unchanged.';

  @override
  String get betterErrDeleteRefused =>
      'The system refused to delete the old file: the track is unchanged.';

  @override
  String get betterErrIo => 'File error: the track is unchanged.';

  @override
  String get trashTitle => 'App Trash';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files, kept 30 days',
      one: '1 file, kept 30 days',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'The Trash is empty.';

  @override
  String get trashRestore => 'Restore';

  @override
  String trashRestoreLabel(String title) {
    return 'Restore $title';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expires in $days days',
      one: 'Expires in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'File restored.';

  @override
  String get trashRestoreFailed => 'Restore failed. Try again.';

  @override
  String get healthBetterVersion => 'Better version';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Downloaded here';

  @override
  String get smartFlagStreamOnly => 'Streaming only';

  @override
  String get smartFlagOffline => 'Available offline';

  @override
  String get smartFieldDevice => 'On device';

  @override
  String smartDeviceUpdated(String date) {
    return 'updated on $date';
  }

  @override
  String get smartDeviceNeverSynced => 'not synced yet';

  @override
  String get smartDeviceUnknown => 'unknown device';

  @override
  String get smartDeviceNone =>
      'No device of yours: mark a paired device as yours in Settings.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play the tracks from $count years ago',
      one: 'Play the tracks from 1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Move everything to another device';

  @override
  String get moveSectionHint =>
      'Move everything to another device on the same network. This one stays as it is.';

  @override
  String get moveSend => 'Send from here';

  @override
  String get moveSendHint =>
      'This is the old one: data and files leave from here.';

  @override
  String get moveReceive => 'Receive here';

  @override
  String get moveReceiveHint =>
      'This is the new one: it waits for another device.';

  @override
  String get moveOfferTitle => 'Coming from another device?';

  @override
  String get moveOfferBody =>
      'Bring your library, playlists, podcasts and audio files from your old phone or computer. The same Wi-Fi network is enough.';

  @override
  String get moveOfferNote =>
      'The old device loses nothing. You can find this later in Settings, under Move everything to another device.';

  @override
  String get moveSkip => 'Skip';

  @override
  String get movePhasePair => 'Pair';

  @override
  String get movePhaseCheck => 'Check';

  @override
  String get movePhaseCopy => 'Transfer';

  @override
  String get movePhaseDone => 'Done';

  @override
  String get movePinTitle => 'Type this PIN on the old one';

  @override
  String get movePinBody =>
      'On the old one open Settings, Backup, Move everything to another device, Send from here and pick this device.';

  @override
  String get moveWaitingPin => 'Waiting for the old device';

  @override
  String get movePickTitle => 'Pick the new device';

  @override
  String get movePickBody => 'You find the PIN on the device that receives.';

  @override
  String get moveNoPeers => 'No device found on the same network.';

  @override
  String get moveChecking => 'Checking the two devices';

  @override
  String get moveAskingOld => 'Answer on the old device';

  @override
  String get moveAskingOldBody =>
      'The old one shows the question “Send everything here?”.';

  @override
  String moveConfirmTitle(String name) {
    return 'Send everything to $name?';
  }

  @override
  String get moveConfirmBody =>
      'Library, playlists, podcasts and audio files are copied there. This device stays as it is.';

  @override
  String get moveConfirmSend => 'Send';

  @override
  String get moveSpaceTitle => 'Not enough space';

  @override
  String moveSpaceBody(String needed, String free) {
    return '$needed needed, $free free. Free some space on the new one and retry: nothing was copied.';
  }

  @override
  String get moveExistsTitle => 'There are already tracks here';

  @override
  String get moveExistsBody => 'What should I do with them?';

  @override
  String get moveReplace => 'Replace';

  @override
  String get moveReplaceHint =>
      'The new one becomes the same as the old one. What is here now is deleted and the app restarts.';

  @override
  String get moveMerge => 'Merge';

  @override
  String get moveMergeHint => 'What is missing is added, nothing is deleted.';

  @override
  String get moveCopying => 'Copying the audio files';

  @override
  String moveProgress(String done, String total) {
    return '$done of $total';
  }

  @override
  String moveCurrent(String name) {
    return 'Now: $name';
  }

  @override
  String get moveApplying => 'Setting up library and data';

  @override
  String get moveDoneTitle => 'Move finished';

  @override
  String get moveNeedsUpdate => 'Update the app for the move';

  @override
  String get moveNeedsUpdateBody =>
      'The other device has an app version without the move. Update it and retry.';

  @override
  String get moveUpdateThis => 'Update the app on this device';

  @override
  String get moveUpdateThisBody =>
      'The other device’s data is newer than this app. Update and retry.';

  @override
  String get moveDeclined => 'The old device said no.';

  @override
  String get moveRefused => 'These two devices are not paired.';

  @override
  String get moveBusy => 'Another move is already running.';

  @override
  String get moveFailed => 'Something went wrong: try again.';

  @override
  String get moveUnreachable =>
      'The other device does not answer. Check the network.';

  @override
  String get moveSendWait => 'Waiting for the new one';

  @override
  String get moveSendWaitBody =>
      'Start the move on the new one: the question appears here.';

  @override
  String get moveSending => 'Sending the library';

  @override
  String get moveSendingBody => 'No file or data on this device is touched.';

  @override
  String get moveProgressLabel => 'Move progress';

  @override
  String movePinFrom(String name) {
    return 'Request from $name';
  }

  @override
  String get moveIssuesTitle => 'Not copied or renamed';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get moveReasonRenamedExists => 'renamed: the name already existed';

  @override
  String get moveReasonRenamedRefused =>
      'renamed: the file system refused the name';

  @override
  String get moveReasonUnreadable => 'not read from the old device';

  @override
  String get moveReasonHashMismatch => 'content differs after the transfer';

  @override
  String get moveReasonNoSpace => 'no space left';

  @override
  String get moveReasonWriteFailed => 'could not be written';

  @override
  String get moveReasonCancelled => 'cancelled';

  @override
  String get moveSendEnded => 'The move is over';

  @override
  String get moveSendEndedBody =>
      'The new device closed the move (finished or cancelled). You can close this page.';

  @override
  String get moveKeepTitle => 'Move in progress';

  @override
  String get moveKeepText => 'FreeKmusic is moving the library.';

  @override
  String get moveKeepStop => 'Stop';

  @override
  String get moveStageData => 'Data';

  @override
  String get moveStageFiles => 'Files';

  @override
  String moveFilesCount(String done, String total) {
    return '$done of $total files';
  }

  @override
  String get moveEtaLabel => 'Time left';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'about $minutes minutes',
      one: 'about 1 minute',
      zero: 'less than a minute',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'You can turn the screen off: if the network drops, it resumes where it was.';

  @override
  String moveAnnounce(int percent) {
    return 'Move: $percent%';
  }

  @override
  String get moveLiteTitle => 'Lite version';

  @override
  String get moveLiteBody => 'Streaming tracks will not play on this version.';

  @override
  String get moveLiteContinue => 'Continue';

  @override
  String get moveResumeTitle => 'Resume the move?';

  @override
  String moveResumeBody(String name) {
    return 'The move from $name was interrupted. Files already copied and checked are not copied again.';
  }

  @override
  String get moveResume => 'Resume';

  @override
  String get moveRestart => 'Start over';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String moveSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String moveSumCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files copied',
      one: '1 file copied',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files skipped',
      one: '1 file skipped',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'On the other device open “Send from here”: waiting for it to be ready.';

  @override
  String get moveStoppedByOld =>
      'The other device stopped the move. What already arrived stays: you can resume later.';

  @override
  String get lcheckTitle => 'Library check';

  @override
  String get lcheckInOrder => 'Tracks in order';

  @override
  String lcheckOutOf(String total) {
    return 'of $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks have',
      one: '1 track has',
    );
    return '$_temp0 at least one problem. A track can be in more than one section.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder tracks in order out of $total';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks, one rule each',
      one: '1 check, one rule',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Nothing found online';

  @override
  String get lcheckNothingFoundSub => 'The online search gave no data';

  @override
  String get lcheckNothingFoundRule =>
      'Rule: the online search found nothing and you did not choose “Fine as it is”.';

  @override
  String get lcheckNothingFoundEmpty => 'No tracks without online results.';

  @override
  String get lcheckMissingTagsTitle => 'Missing data';

  @override
  String get lcheckMissingTagsSub =>
      'Artist, album, year or genre missing in the tags';

  @override
  String get lcheckMissingTagsRule =>
      'Rule: the tags lack the artist, album, year or genre.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Every track has artist, album, year and genre.';

  @override
  String get lcheckNoCoverTitle => 'No cover';

  @override
  String get lcheckNoCoverSub => 'No image in the file or the folder';

  @override
  String get lcheckNoCoverRule => 'Rule: the track has no cover.';

  @override
  String get lcheckNoCoverEmpty => 'Every track has a cover.';

  @override
  String get lcheckNoLyricsTitle => 'No lyrics';

  @override
  String get lcheckNoLyricsSub => 'Neither synced nor plain';

  @override
  String get lcheckNoLyricsRule =>
      'Rule: the track has neither synced nor plain lyrics.';

  @override
  String get lcheckNoLyricsEmpty => 'Every track has lyrics.';

  @override
  String get lcheckMissingTitle => 'Not found';

  @override
  String get lcheckMissingSub => 'File no longer on the device';

  @override
  String get lcheckMissingRule =>
      'Rule: the file is no longer at the saved path. The track stays in playlists until you remove it.';

  @override
  String get lcheckMissingEmpty => 'Every file is in place.';

  @override
  String get lcheckDuplicatesTitle => 'Duplicates';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Rule: same recording, length within 3 s. Groups marked “Not duplicates” are not counted.';

  @override
  String get lcheckDuplicatesEmpty => 'No duplicates to merge.';

  @override
  String get lcheckBrokenTitle => 'Broken files';

  @override
  String get lcheckBrokenSub => 'They do not open or are damaged';

  @override
  String get lcheckBrokenRule =>
      'Rule: the file is there but has no readable length or is empty.';

  @override
  String get lcheckBrokenEmpty => 'No broken files.';

  @override
  String get lcheckLowQualityTitle => 'Low quality';

  @override
  String get lcheckLowQualitySub => 'Under 128 kbps';

  @override
  String get lcheckLowQualityRule => 'Rule: a lossy format under 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'No tracks under 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'No longer available online';

  @override
  String get lcheckUnavailableSub => 'Track removed from the online catalogue';

  @override
  String get lcheckUnavailableRule =>
      'Rule: the track saved from YouTube no longer opens online.';

  @override
  String get lcheckUnavailableEmpty => 'Every saved track is still online.';

  @override
  String get lcheckSearch => 'Search';

  @override
  String lcheckSearchAll(int count) {
    return 'Search all ($count)';
  }

  @override
  String get lcheckRetry => 'Retry';

  @override
  String get lcheckRelocate => 'Locate';

  @override
  String get lcheckHide => 'Hide';

  @override
  String get lcheckDismiss => 'Fine as it is';

  @override
  String get lcheckIgnoreAll => 'Ignore…';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignore $count tracks?',
      one: 'Ignore 1 track?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'The tracks leave this section. Hidden ones come back from “Hidden tracks”.';

  @override
  String lcheckShowMore(int count) {
    return 'Show $count more';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Remove from library ($count)';
  }

  @override
  String get lcheckRemoveNote =>
      'You are asked to confirm: the file is not touched.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count tracks from the library?',
      one: 'Remove 1 track from the library?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'The files are gone. You lose favourites and playlists for these tracks.';

  @override
  String get lcheckRemoveBodyStreams =>
      'They stay in playlists and history; they only leave the library.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks removed from the library',
      one: '1 track removed from the library',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks hidden',
      one: '1 track hidden',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks ignored',
      one: '1 track ignored',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Also delete the files ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies hidden',
      one: '1 copy hidden',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Scan started: files moved inside the library folders come back by themselves.';

  @override
  String get lcheckCheckNow => 'Check now';

  @override
  String get lcheckNotChecked => 'Not checked.';

  @override
  String get lcheckNotCheckedBody =>
      'The check uses the network and does not start by itself: no count until you start it.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done of $total';
  }

  @override
  String get lcheckPartial =>
      'Check stopped: YouTube asked to slow down. The result is partial.';

  @override
  String get lcheckRecheck => 'Check again';

  @override
  String lcheckCheckedOn(int count) {
    return 'Checked $count tracks.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Fingerprint $fingerprint, paired on $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Remove the old «$name» ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count old devices',
      one: '1 old device',
    );
    return 'Remove $_temp0 «$name»?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Only the newest one (paired on $date) stays. To send to the others without a PIN again you will have to pair again.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices marked as “mine” stay',
      one: '1 device marked as “mine” stays',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return 'Remove the server $broker?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'It leaves the list; you can add it again or restore the defaults.';

  @override
  String get devicesSyncShort => 'Sync';

  @override
  String get devicesOtherSection => 'Other';

  @override
  String get devicesSettingsHint =>
      'Send, Continue here, Jam, Sync: all from there';

  @override
  String get manualConnectionOn => 'Receive from the local network: on';

  @override
  String get shareManualIntro =>
      'Only needed if the devices do not find each other';

  @override
  String get shareOpenDevices => 'Open Devices';

  @override
  String get shareConnectTitle => 'Get from another device';

  @override
  String get shareAddressHelp =>
      'Type what the other one shows in “Connect by hand”.';

  @override
  String get sharePinHelp => '6 digits, changes at every request.';

  @override
  String get shareMineTitle => 'Let it be taken';

  @override
  String get offlineChoiceHint =>
      'Choose how to keep these tracks without a network';

  @override
  String get offlineForever => 'For good';

  @override
  String get offlineManaged => 'Managed by the app';

  @override
  String get offlineNone => 'Do not keep offline';

  @override
  String get offlineAutoAsk => 'Turn on “Download list tracks automatically”?';

  @override
  String get offlineAutoAskBody =>
      'It is off: tracks managed by the app will not be downloaded until you turn it on. It applies to all managed playlists.';

  @override
  String get offlineAutoAskYes => 'Turn on';

  @override
  String get mobileDataTitle => 'Use mobile data';

  @override
  String get mobileDataOnHint => 'On: everything may use mobile data.';

  @override
  String get mobileDataOffHint =>
      'Off: everything waits for Wi-Fi, except the exceptions chosen in “More options”.';

  @override
  String get mobileDataExceptions => 'Also on mobile data';

  @override
  String get mobileDataPrefetch => 'Preload the queued tracks';

  @override
  String get mobileDataPrefetchHint => 'Up to 3 tracks ahead';

  @override
  String get mobileDataEnrich => 'Complete the data on mobile data too';

  @override
  String get mobileDataEnrichHint => 'Covers, lyrics and tags from the web';

  @override
  String get mobileDataSuggestions => 'Suggestions, Casuale+ and Daylist';

  @override
  String get mobileDataSuggestionsHint =>
      'Proposals that download from the web';

  @override
  String get mobileDataReleases => 'New releases';

  @override
  String get mobileDataReleasesHint => 'Check for artists’ new releases';

  @override
  String get mobileDataNoteFree =>
      'Only with «Use mobile data» off: each chosen feature uses data even away from Wi-Fi.';

  @override
  String get mobileDataWhyWaiting =>
      'Pre-loading, enrichment, suggestions and new releases do not start on mobile data: they wait for Wi-Fi.';

  @override
  String get shufflePlusMobileDataHint =>
      'Set in Network and devices, More options, Mobile data: exceptions';

  @override
  String get offlineManagedOn => 'Managed by the app, on';

  @override
  String get offlineMenuOn => 'Offline, on';

  @override
  String get offlineMenuOff => 'Offline, off';

  @override
  String get memoryCacheGeneral => 'General cache';

  @override
  String get memoryStreamCache => 'Streaming';

  @override
  String get memoryStreamCacheHint => 'Tracks played online';

  @override
  String get memoryCoversHint => 'Made again at the next scan';

  @override
  String get memoryClearGeneralTitle => 'Empty the general cache?';

  @override
  String get memoryClearGeneralBody =>
      'Images, searches, the online catalog and the Jam cache will be downloaded again when needed. Tracks, covers and listens stay.';

  @override
  String get memoryClearStreamTitle => 'Empty the streaming cache?';

  @override
  String get memoryClearStreamBody =>
      'Tracks played online will be downloaded again when you play them next. The current track and the queue stay.';

  @override
  String get themeSystem => 'System';

  @override
  String get autoBackupChooseFolder => 'Choose where to save it';

  @override
  String get rememberedValuesReset =>
      'Set speed, delay and karaoke back to the start';

  @override
  String get rememberedValuesHint =>
      'Playback speed, Jam latency and karaoke level go back to their starting value.';

  @override
  String get rememberedValuesDone => 'Values reset';

  @override
  String searchOnlineRow(String query) {
    return 'Search online: $query';
  }

  @override
  String get podcastsBackground => 'Update podcasts in the background';

  @override
  String get podcastsBackgroundHint =>
      'Once a day, on Wi-Fi only (or with mobile data on). On the computer it announces new episodes.';

  @override
  String get podcastsNewEpisodesTitle => 'New episodes';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new episodes',
      one: '1 new episode',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Repeated: same track as the row above';

  @override
  String get newerDatabaseTitle => 'Library from a newer version';

  @override
  String get newerDatabaseBody =>
      'This app’s data was saved by a newer version. To keep it safe, this version does not open or change it. Reinstall the newer version or restore a backup.';

  @override
  String get confirmRemoveFolderHides =>
      'The folder’s tracks are hidden from the library; your listening history and playlists stay; they come back if you add the folder again. The files are not touched.';

  @override
  String get databaseErrorTitle => 'The library could not be opened';

  @override
  String get databaseErrorBody =>
      'Something went wrong while opening this app’s data. Restart the app; if the error stays, reinstall the latest version or restore a backup.';

  @override
  String get settingsNoticeBackup => 'Settings restored from the backup copy';

  @override
  String get settingsNoticePlugin => 'Settings restored from the previous file';

  @override
  String get settingsNoticeReset => 'Settings reset: the file was unreadable';

  @override
  String get memoryTagCopies => 'Tag copies';

  @override
  String get memoryClearTagCopiesTitle => 'Delete the tag copies?';

  @override
  String get memoryClearTagCopiesBody =>
      'The copies of the original files saved before each tag edit will be deleted: you will no longer be able to restore the previous tags. Tracks are not changed.';

  @override
  String get memoryTagCopiesCleared => 'Tag copies deleted';

  @override
  String get moveReasonAlreadyThere =>
      'already there with the same content: not copied again';

  @override
  String get restoreNewerApp =>
      'This backup comes from a newer version of FreeKmusic: update the app and try again.';

  @override
  String get memoryBeforeRestore => 'Copy before the restore';

  @override
  String get memoryBeforeRestoreHint =>
      'The previous database, kept for a few starts';

  @override
  String get memoryClearBeforeRestoreTitle =>
      'Delete the copy from before the restore?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'The database as it was before the restore will be deleted: you will not be able to go back. Your music does not change.';

  @override
  String get memoryBeforeRestoreCleared => 'Copy deleted';

  @override
  String get jamCommandUnreachable => 'Host unreachable: command not sent';

  @override
  String get jamCommandRefused => 'The Jam refused the command';

  @override
  String get continueNotRestored => 'Could not put the previous queue back';

  @override
  String get settingsNotSaved =>
      'Cannot save the settings: the latest changes may be lost on restart';

  @override
  String get podcastErrOffline =>
      'Could not connect: check your internet connection.';

  @override
  String get logMixDiffers =>
      'Different mix or version: check before accepting.';

  @override
  String get smartNoFilterShort => 'No filter';

  @override
  String get daylistSaveAsPlaylist => 'Save as playlist';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The current $count tracks, a copy that will not change.',
      one: 'The current track, a copy that will not change.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Playlist “$name” created';
  }

  @override
  String get daylistSavedOpen => 'Open';

  @override
  String get daylistSaveFailed => 'Could not save the playlist. Try again.';

  @override
  String get daylistRegenerate => 'Regenerate';

  @override
  String highlightsMonthSemantics(String time) {
    return 'This month you listened for $time';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'This month you listened for $time, $delta';
  }

  @override
  String get excludeFromStats => 'Exclude from statistics';

  @override
  String get includeInStats => 'Include in statistics again';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks excluded from statistics',
      one: '1 track excluded from statistics',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks included in statistics again',
      one: '1 track included in statistics again',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Excluded from statistics ($count)';
  }

  @override
  String get statsReadmit => 'Include again';

  @override
  String statsReadmitLabel(String title) {
    return 'Include $title in statistics again';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks excluded or re-admitted in the statistics',
      one: '1 track excluded or re-admitted in the statistics',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Excluded from statistics';

  @override
  String get statsExcludedHelp =>
      'These tracks do not count in listens, most played or total time. They stay in the library and play as usual.';

  @override
  String get statsExcludedEmpty =>
      'No tracks excluded. From a track’s ⋮ menu you can exclude it from statistics.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Classical';

  @override
  String get eqPresetElectronic => 'Electronic';

  @override
  String get eqPresetHiphop => 'Hip-hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Acoustic';

  @override
  String get eqPresetPodcast => 'Voice/Podcast';

  @override
  String get eqPresetBassBoost => 'Bass boost';

  @override
  String get eqUnavailableDesktop =>
      'The equalizer is not available on the computer.';

  @override
  String get shazamNote =>
      'Here you find the tracks you share from Shazam. There is no automatic link: in Shazam tap Share and choose FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks to check',
      one: '1 track to check',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profiles',
      one: '1 profile',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Merged on $date';
  }

  @override
  String get artistUnknownProfile => 'Unknown profile';

  @override
  String get smartPreviewTitle => 'Preview';

  @override
  String smartPreviewMatches(String cards) {
    return 'Matches: $cards';
  }

  @override
  String get smartPreviewEmpty => 'No tracks match the rules.';

  @override
  String get smartPreviewError => 'Preview unavailable. Check the rules.';

  @override
  String get smartPreviewLoading => 'Loading the preview';

  @override
  String get trimSection => 'Trim';

  @override
  String get trimStart => 'Start';

  @override
  String get trimEnd => 'End';

  @override
  String trimHelp(String duration) {
    return 'Format m:ss. Empty = no point. Played part: $duration.';
  }

  @override
  String get trimRestoreWhole => 'Restore whole';

  @override
  String get trimErrFormat => 'Write the time as m:ss, for example 3:50';

  @override
  String get trimErrNegative => 'The time cannot be negative';

  @override
  String trimErrPastEnd(String duration) {
    return 'Past the end of the file ($duration)';
  }

  @override
  String get trimErrTooShort => 'Less than 5 seconds would remain';

  @override
  String get trimErrEpisode => 'Episodes cannot be trimmed';

  @override
  String get trimmedLabel => 'trimmed';

  @override
  String get listenWhole => 'Listen to whole';

  @override
  String get trimDroppedNotice => 'The file changed: the trim was removed.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Unknown format';

  @override
  String get memoryFormatEmpty => 'No tracks in this format';

  @override
  String get trimErrNotFound =>
      'The track changed or no longer exists: not saved';

  @override
  String get trimMenuEntry => 'Trim start/end';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, whole file $duration';
  }

  @override
  String get trimPlayedLabel => 'Length';

  @override
  String trimStepBack(String field) {
    return '$field: 1 second back';
  }

  @override
  String trimStepForward(String field) {
    return '$field: 1 second forward';
  }

  @override
  String get trimPreviewStart => 'Listen from the start';

  @override
  String get trimPreviewEnd => 'Listen to the end';

  @override
  String get trimOpenEditor => 'Open editor';

  @override
  String get bulkTrimEntry => 'Skip start/end…';

  @override
  String get bulkTrimClear => 'Remove trim';

  @override
  String get bulkTrimTitle => 'Skip start/end';

  @override
  String get bulkTrimSkipStart => 'Skip the first (seconds)';

  @override
  String get bulkTrimCutEnd => 'Cut the last (seconds)';

  @override
  String get bulkTrimNote =>
      'Same for all. Tracks that would be left under 5 seconds and episodes are not touched.';

  @override
  String get bulkTrimApply => 'Apply';

  @override
  String get bulkTrimCleared => 'Trims removed';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed trimmed',
      one: '1 trimmed',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped skipped',
      one: '1 skipped',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n track trims',
      one: '1 track trim',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'listened so far';

  @override
  String get highlightsLongestDay => 'Longest day:';

  @override
  String get shareNoQrNote =>
      'No QR code: the list is too long for a readable QR. Use the link.';

  @override
  String get sharedPlaylistBar => 'Shared playlist';

  @override
  String get sharedTrackBar => 'Shared track';

  @override
  String get sharedViaLink => 'Shared with a link';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0, $minutes min';
  }

  @override
  String get sharedLinkingTitle => 'Linking the tracks to YouTube Music…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done of $total. You can already press Play.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks not found',
      one: '1 track not found',
    );
    return '$_temp0 on YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'They stay in the list: try searching for them one by one.';

  @override
  String get sharedOfflineTitle => 'You are offline.';

  @override
  String get sharedOfflineListBody =>
      'The list is here, but listening and saving need the network.';

  @override
  String get sharedOfflineTrackBody =>
      'Title and artist are here, listening needs the network.';

  @override
  String get sharedLiteTitle => 'This version does not play from YouTube.';

  @override
  String get sharedLiteListBody =>
      'You can read the list and copy the link; listening needs the full version of FreeKmusic.';

  @override
  String get sharedFullVersion => 'Full version';

  @override
  String get sharedNotFoundRow => 'not found';

  @override
  String get sharedFind => 'Search';

  @override
  String sharedFindLabel(String title) {
    return 'Search for $title';
  }

  @override
  String get sharedUntitledRow => 'YouTube Music track';

  @override
  String get sharedSavedBtn => 'Saved';

  @override
  String get sharedSavedNoteTitle => 'In your library.';

  @override
  String get sharedSavedNoteBody =>
      'You find it offline too: title, artist and cover stay.';

  @override
  String get sharedTrackGoneTitle =>
      'This track is no longer available on YouTube Music.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'You can search for “$query” in the catalogue.';
  }

  @override
  String get sharedFindCatalog => 'Search the catalogue';

  @override
  String sharedMoreOf(String artist) {
    return 'More tracks by $artist';
  }

  @override
  String get sharedOpenYtm => 'Open on YouTube Music';

  @override
  String get sharedOpenWebPage => 'Open the page';

  @override
  String get sharedInLibrary => 'In library';

  @override
  String get sharedCheckTitle => 'Some tracks could not be checked.';

  @override
  String get sharedCheckBody =>
      'YouTube Music did not answer. Try again in a moment.';

  @override
  String get sharedCheckRow => 'to check again';

  @override
  String sharedRetryLabel(String title) {
    return 'Retry $title';
  }

  @override
  String get sharedFileBar => 'Received file';

  @override
  String sharedFileFrom(String folder) {
    return 'File received from “$folder”';
  }

  @override
  String get sharedImport => 'Import';

  @override
  String get sharedImportedBtn => 'Imported';

  @override
  String sharedFileNoteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks.',
      one: '1 track.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are already in your library.',
      one: '1 is already in your library.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'The file also carries the lyrics of $_temp0: they stay with the playlist.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found of $total tracks ready.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count were not found: you can search for them below.',
      one: 'One was not found: you can search for it below.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'Playlist imported: $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Playlist imported: $found of $total tracks';
  }

  @override
  String get sharedFileOpen => 'Open';

  @override
  String get sharedFileUnreadable => 'This file cannot be read';

  @override
  String get sharedFileEmpty => 'The file has no tracks';

  @override
  String get translateSaved => 'Saved translation';

  @override
  String get translateAgain => 'Translate again';

  @override
  String get panelsLabel => 'Panels';

  @override
  String get lyricsEdgeHint => 'Tap or drag up to open';

  @override
  String get lyricsSynced => 'Synced';

  @override
  String get lyricsNotSynced => 'Not synced';

  @override
  String get lyricsNotSyncedNote =>
      'These lyrics are not synced: scroll them yourself while you listen.';

  @override
  String get lyricsEmptyTitle => 'No lyrics for this track';

  @override
  String get lyricsEmptyHelp =>
      'You can search for them online or write them yourself.';

  @override
  String get lyricsSearching => 'Looking for the lyrics…';

  @override
  String get lyricsSearchingHelp => 'It usually takes a few seconds.';

  @override
  String get panelServiceDown => 'Service unavailable';

  @override
  String get lyricsSearchFailedHelp =>
      'The lyrics cannot be searched right now. Check your connection and try again.';

  @override
  String get instrumentalHelp => 'There is nothing to sing here.';

  @override
  String get lyricsWriteAnyway => 'Write lyrics anyway';

  @override
  String get curiosityNever => 'Trivia not searched yet';

  @override
  String get curiosityNeverHelp =>
      'Look for a story about the track and who wrote it.';

  @override
  String get curiositySearching => 'Looking for trivia…';

  @override
  String get curiosityNone => 'No trivia found';

  @override
  String get curiosityNoneHelp =>
      'Nothing was found about the track or the artist.';

  @override
  String get curiosityFailedHelp =>
      'The sources cannot be reached. Try again shortly.';

  @override
  String get searchAgain => 'Search again';

  @override
  String get creditsLoading => 'Updating the credits…';

  @override
  String get creditsEmpty => 'No credits for this track';

  @override
  String get creditsKeptHelp =>
      'The saved credits stay here. Try again when you are online.';

  @override
  String get creditsPeople => 'People';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'Up after';

  @override
  String get queueEmptyHelp => 'Add tracks from the library or from an album.';

  @override
  String get panelRadioEmpty => 'Live radio has no lyrics, trivia or credits.';

  @override
  String get lyricsMoreActions => 'More lyrics actions';

  @override
  String get lyricsMore => 'More';

  @override
  String get creditRoleArtist => 'Artist';

  @override
  String get creditsType => 'Type';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Content';

  @override
  String get settingsPlayerBars => 'Frequency bars';

  @override
  String get settingsPlayerBarsHint =>
      'In the player, bars around the cover that follow the music';

  @override
  String get memorySpectra => 'Bar analyses';

  @override
  String jamOfHost(String name) {
    return '$name\'s Jam';
  }

  @override
  String get jamInviteShort => 'Invite';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String get jamStatHere => 'Playing here';

  @override
  String jamStatHereAnd(String names) {
    return 'and $names';
  }

  @override
  String get jamStatNotHere => 'Not playing here:';

  @override
  String jamStatFrom(String names) {
    return 'the sound comes from $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'delay $ms ms';
  }

  @override
  String get jamOutputsShort => 'Outputs';

  @override
  String get jamTrackDetails => 'Track details';

  @override
  String get jamShareLink => 'Share the link';

  @override
  String get jamEndForAll => 'End the Jam for everyone';

  @override
  String get jamWaitingSomeone => 'Expecting someone?';

  @override
  String get jamAddSongs => 'Add tracks';

  @override
  String get jamMetaLoading => 'Loading the info…';

  @override
  String jamTurnsOrder(String names) {
    return 'Taking turns: $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'Next turn: $name';
  }

  @override
  String get jamShuffleTogether => 'Shuffle: off in «Shared turns»';

  @override
  String get jamTogetherModesNote =>
      '«Shared turns»: turns follow the order, so shuffle is off and «Repeat» works for one track only.';

  @override
  String get jamHostTooOld => 'The host has an older app: button removed';

  @override
  String get jamSleepNote => 'Only your phone stops.';

  @override
  String jamHeartFileOf(String name) {
    return '$name\'s file';
  }

  @override
  String get bgMesh => '3-4 colours';

  @override
  String get bgBlobs => 'Soft blobs';

  @override
  String get bgWaves => 'Waves';

  @override
  String get bgCover => 'From the cover';

  @override
  String get bgStyle => 'Style';

  @override
  String get bgMeshA => 'Soft';

  @override
  String get bgMeshB => 'Bands';

  @override
  String get bgBlobsA => 'Clouds';

  @override
  String get bgBlobsB => 'Drops';

  @override
  String get bgWavesA => 'Layers';

  @override
  String get bgWavesB => 'Contour lines';

  @override
  String get bgCoverA => 'Soft colours';

  @override
  String get bgCoverB => 'Blurred cover';

  @override
  String bgColors(int count) {
    return 'Colours ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Colour $n';
  }

  @override
  String get bgAddColor => 'Add a colour';

  @override
  String get bgRemoveColor => 'Remove a colour';

  @override
  String get bgPresetSunset => 'Sunset';

  @override
  String get bgPresetLagoon => 'Lagoon';

  @override
  String get bgPresetForest => 'Forest';

  @override
  String get bgPresetRaspberry => 'Raspberry';

  @override
  String get bgPresetPaper => 'Paper';

  @override
  String get bgPresetEmber => 'Ember';

  @override
  String get bgCoverColors =>
      'Taken from the cover of the track playing: they change with the track.';

  @override
  String get bgIntensity => 'Intensity';

  @override
  String get bgAnimated => 'Animated background';

  @override
  String get bgAnimatedHint => 'Stops with reduced motion';

  @override
  String get themeColorAdapted => 'adapted for readability';

  @override
  String get themeFaintAsMuted =>
      'on colour backgrounds it matches the secondary text';

  @override
  String get bgIntensityHint =>
      'Lower means colours closer to the theme. Text stays readable at any value.';

  @override
  String get bgAdapted => 'Adapted to read well';

  @override
  String get bgNoneAdapted => 'No colour to adapt';

  @override
  String bgRatio(String ratio) {
    return 'Secondary text $ratio:1, readable';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Secondary text $ratio:1, readable, colours darkened';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Secondary text $ratio:1, readable, colours lightened';
  }

  @override
  String get statsArtistOfMonth => 'Artist of the month';

  @override
  String get statsArtistOfYear => 'Artist of the year';

  @override
  String get statsShowAll => 'Show all';

  @override
  String get statsShowAllArtists => 'Show all artists';

  @override
  String get statsShowAllTracks => 'Show all tracks';

  @override
  String get statsShowAllAlbums => 'Show all albums';

  @override
  String get statsPlayedTracks => 'Tracks played';

  @override
  String get statsFewNote =>
      'With fewer than 10 plays you only see the time and the tracks. Artists, albums and hours appear from 10 plays.';

  @override
  String get statsEmptyHelp => 'Play a track and come back here.';

  @override
  String get statsTableToggle => 'View the data as a table';

  @override
  String get statsBarPrevious => 'Previous value';

  @override
  String get statsBarNext => 'Next value';

  @override
  String get statsLongestDay => 'Longest day';

  @override
  String get statsLongestMonth => 'Longest month';

  @override
  String get statsHoursTitle => 'When you listen';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, more than any other hour';
  }

  @override
  String statsRangeDays(String from, String to, String month) {
    return '$month $from–$to';
  }

  @override
  String statsRangeMonths(String from, String to, String year) {
    return '$from–$to $year';
  }

  @override
  String statsComparedTo(String range, String time) {
    return 'compared with $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'Same time as $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time more';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time less';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours h';
  }

  @override
  String statsToday(String day) {
    return '$day (today)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'compared with $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name wants to join your Jam';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests for your Jam',
      one: '1 request for your Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests to join',
      one: '1 request to join',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Open the requests';

  @override
  String get jamRequestsTitle => 'Join requests';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Join requests ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count join requests',
      one: '1 join request',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They want to join your Jam.',
      one: 'Wants to join your Jam.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They want to start a Jam: the music plays from this device.',
      one: 'Wants to start a Jam: the music plays from this device.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests to start a Jam',
      one: '1 request to start a Jam',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'View';

  @override
  String get jamRequestsEmpty => 'No requests';

  @override
  String get jamRequestLan => 'Local network';

  @override
  String get jamRequestRemote => 'Remote';

  @override
  String get jamRequestLeft => 'left';

  @override
  String get jamRequestEnding => 'expires soon';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Expired at $time';
  }

  @override
  String get jamRequestRemove => 'Remove from the list';

  @override
  String jamRequestMore(String name) {
    return 'More about $name';
  }

  @override
  String jamRequestAccept(String name) {
    return 'Accept $name';
  }

  @override
  String jamRequestDecline(String name) {
    return 'Decline $name';
  }

  @override
  String get jamAcceptAlways => 'Always accept';

  @override
  String get jamDoNotDisturb => 'Do not disturb for a while';

  @override
  String get jamAlwaysTitle => 'They join without asking';

  @override
  String get jamAlwaysRemove => 'Remove';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Once accepted you join by yourself. They have $count minutes to answer.',
      one: 'Once accepted you join by yourself. They have 1 minute to answer.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Expires in $time';
  }

  @override
  String get jamRequestCancelled => 'Request cancelled';

  @override
  String get jamLooking => 'Looking for the Jam…';

  @override
  String get settingsMoreOptions => 'More options';

  @override
  String settingsMoreTitle(String page) {
    return '$page: more options';
  }

  @override
  String get settingsAvFiles => 'File handling and import';

  @override
  String get settingsAvExceptions => 'Mobile data: exceptions';

  @override
  String get settingsAvSongData => 'Online track data';

  @override
  String get settingsAvReleases => 'New releases and podcasts';

  @override
  String get settingsAvDownloader => 'Downloads from YouTube';

  @override
  String get settingsAvConnections => 'Advanced connections';

  @override
  String get mobileDataNotNeeded =>
      'The exceptions are not needed now: you already use mobile data for everything';

  @override
  String get mobileDataTurnOff => 'Turn off mobile data';

  @override
  String get settingsCompactHint => 'Rows without a subtitle';

  @override
  String get settingsReducedMotionHint => 'Stops effects and animations';

  @override
  String get settingsSpinCoverReduced => 'Turned off by Reduced motion';

  @override
  String get showUndoHint => 'To put back what you have just changed';

  @override
  String get karaokeUnavailable => 'Karaoke is not available on this device';

  @override
  String get iconFollowUnavailable =>
      'This phone’s home screen does not allow it';

  @override
  String get downloadChoiceOriginal => 'Original';

  @override
  String get downloadChoiceOriginalHint =>
      'Keeps the file as it is on YouTube Music, without converting it. Best quality, larger files.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Converts to M4A. Good quality, medium files, opens almost everywhere.';

  @override
  String get downloadChoiceMp3High => 'MP3 high';

  @override
  String get downloadChoiceMp3HighHint =>
      'Converts to high quality MP3. Opens on any player, files a bit larger than M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 light';

  @override
  String get downloadChoiceMp3LightHint =>
      'Converts to lower quality MP3. Small files, with good headphones you can hear the difference.';

  @override
  String get downloadChoiceSaveSpace => 'Save space';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'The smallest file possible. Fine for listening, not for keeping your music.';

  @override
  String get settingsSecThemeColors => 'Theme and colours';

  @override
  String get settingsSecTextLanguage => 'Text and language';

  @override
  String get settingsSecMotion => 'Motion';

  @override
  String get settingsSecBarsIcon => 'Bars and icon';

  @override
  String get settingsSecLists => 'Lists';

  @override
  String get settingsSecMyThemes => 'Your themes';

  @override
  String get settingsSecSound => 'Sound';

  @override
  String get settingsSecHeadphones => 'Headphones and Bluetooth';

  @override
  String get settingsSecPlayer => 'Player';

  @override
  String get settingsSecComputer => 'On the computer';

  @override
  String get settingsSecExcluded => 'Excluded tracks';

  @override
  String get settingsSecHistory => 'History';

  @override
  String get settingsSecVolume => 'Volume';

  @override
  String get settingsSecFolders => 'Folders';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Space and checks';

  @override
  String get settingsSecImporting => 'Import';

  @override
  String get settingsSecSongData => 'Track data';

  @override
  String get settingsSecCharts => 'Charts';

  @override
  String get settingsSecDownload => 'Downloads';

  @override
  String get settingsSecOnlineData => 'Online data';

  @override
  String get settingsSecPodcast => 'Podcasts';

  @override
  String get settingsSecMobileData => 'Mobile data';

  @override
  String get settingsSecOtherDevices => 'Other devices';

  @override
  String get settingsSecConnection => 'Connection';

  @override
  String get settingsSecThisDevice => 'This device';

  @override
  String get settingsSecBackupCopy => 'Backup copy';

  @override
  String get settingsSecPlaylists => 'Playlists';

  @override
  String get settingsSecOtherDevice => 'Another device';

  @override
  String get settingsSecVersion => 'Version';

  @override
  String get settingsSecHelp => 'Help';

  @override
  String get settingsSecKeyboard => 'Keyboard';

  @override
  String get audioPermissionTitle => 'Permission to read audio';

  @override
  String get crossfadeDurationTitle => 'Crossfade length';

  @override
  String get offlineListsTitle => 'Lists to keep offline';

  @override
  String get offlineSpaceUsedTitle => 'Offline: space used';

  @override
  String get shuffleEveryTitle => 'Casuale+: how often';

  @override
  String get ytDlpTitle => 'Download program';

  @override
  String get daylistSlotsTitle => 'Times of day';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rarely needed settings.',
      one: '1 rarely needed setting.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Applies to every download. There used to be two choices, “Quality” and “Format”, that contradicted each other.';

  @override
  String summaryTextSize(String size) {
    return 'Text $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Download: $choice';
  }

  @override
  String get summaryMobileOn => 'Mobile data on';

  @override
  String get summaryWifiOnly => 'Wi-Fi only';

  @override
  String summaryBackupLast(String date) {
    return 'Last backup: $date';
  }

  @override
  String get summaryShortcuts => 'Keyboard shortcuts (computer only)';

  @override
  String summaryMemory(String size) {
    return '$size of music';
  }

  @override
  String get summaryMemoryIdle => 'Space taken by your music';

  @override
  String get summaryLogIdle => 'What the app has done';

  @override
  String get freeSpaceHint => 'See what takes up space';

  @override
  String get lcheckHint => 'Duplicates, errors, tracks without a cover';

  @override
  String get qualityDownloadHint => 'One choice for quality and format';

  @override
  String get settingsKwA1 => 'dark light night black mode theme';

  @override
  String get settingsKwA2 => 'colors customize create own theme wallpaper';

  @override
  String get settingsKwA3 => 'copy save file delete theme change colors';

  @override
  String get settingsKwA4 => 'load open theme file';

  @override
  String get settingsKwA5 => 'color accent tint highlight';

  @override
  String get settingsKwA6 => 'transparency glass blur effect';

  @override
  String get settingsKwA7 => 'icon launcher home screen';

  @override
  String get settingsKwA8 => 'big text font size larger read easier';

  @override
  String get settingsKwA9 => 'rows spacing more tracks at once density compact';

  @override
  String get settingsKwA10 => 'motion effects stop animations';

  @override
  String get settingsKwA11 => 'disc vinyl turntable spinning rotation';

  @override
  String get settingsKwA12 => 'language English Italian';

  @override
  String get settingsKwA13 =>
      'bars waves player animation music spectrum cover';

  @override
  String get settingsKwR1 => 'bass treble sound preset equalizer EQ';

  @override
  String get settingsKwR2 => 'fade crossfade pauses gapless';

  @override
  String get settingsKwR3 => 'seconds fade length';

  @override
  String get settingsKwR4 => 'album no overlap';

  @override
  String get settingsKwR6 => 'suggestions recommendations mix shuffle random';

  @override
  String get settingsKwR9 => 'block exclude never again dislike';

  @override
  String get settingsKwR10 => 'microphone sing voice';

  @override
  String get settingsKwR11 => 'history listening privacy statistics';

  @override
  String get settingsKwR12 => 'undo notice put back';

  @override
  String get settingsKwR13 => 'normalize level loud tracks replaygain';

  @override
  String get settingsKwR14 => 'mute silent volume zero';

  @override
  String get settingsKwR15 =>
      'headphones car bluetooth resume speaker earphones earbuds';

  @override
  String get settingsKwR16 =>
      'automatic bluetooth confirm headphones earphones earbuds';

  @override
  String get settingsKwI1 => 'pc computer tray background close window';

  @override
  String get settingsKwI5 => 'reset speed delay restore';

  @override
  String get settingsKwL1 => 'permissions access cannot see my music';

  @override
  String get settingsKwL2 => 'music folder path remove folder';

  @override
  String get settingsKwL3 => 'new folder sd card';

  @override
  String get settingsKwL4 => 'refresh rescan scan missing tracks';

  @override
  String get settingsKwL5 => 'streaming download take up space';

  @override
  String get settingsKwL6 => 'cache memory free up';

  @override
  String get settingsKwL12 => 'audio quality save data';

  @override
  String get settingsKwL13 => 'storage full cleanup delete';

  @override
  String get settingsKwL14 => 'duplicates errors tracks without cover';

  @override
  String get settingsKwL15 => 'hidden removed restore track';

  @override
  String get settingsKwL16 => 'tags title artist id3 write';

  @override
  String get settingsKwL17 => 'tags download metadata';

  @override
  String get settingsKwL18 => 'backup tags restore original undo edit';

  @override
  String get settingsKwI2 => 'import threshold match tracks sure';

  @override
  String get settingsKwI3 => 'import to check threshold';

  @override
  String get settingsKwI4 => 'reset defaults';

  @override
  String get settingsKwL7 => 'no network airplane travel offline';

  @override
  String get settingsKwL8 => 'favorites lists last 50';

  @override
  String get settingsKwL9 => 'storage limit';

  @override
  String get settingsKwL10 => 'download now downloading';

  @override
  String get settingsKwL11 => 'delete offline free space';

  @override
  String get settingsKwO1 => 'covers lyrics metadata fetch info enrich';

  @override
  String get settingsKwO2 => 'top hits country nation region';

  @override
  String get settingsKwO3 => 'covers info automatic enrichment';

  @override
  String get settingsKwO4 => 'words lyrics song';

  @override
  String get settingsKwO5 => 'wikipedia stories trivia facts';

  @override
  String get settingsKwO6 => 'deezer covers album';

  @override
  String get settingsKwO7 => 'acoustid shazam unknown track fingerprint';

  @override
  String get settingsKwO8 => 'credits composer producer';

  @override
  String get settingsKwO9 => 'artists follow new releases';

  @override
  String get settingsKwO10 => 'alerts new albums notification';

  @override
  String get settingsKwO11 => 'duplicate artists split profiles';

  @override
  String get settingsKwO12 => 'new episodes';

  @override
  String get settingsKwO13 => 'folder sd card internal storage';

  @override
  String get settingsKwO14 =>
      'quality kbps file size mp3 m4a format downloading';

  @override
  String get settingsKwO15 => 'yt-dlp update download fails';

  @override
  String get settingsKwO16 => 'at once speed how many simultaneous';

  @override
  String get settingsKwO18 => 'bandwidth slow down throttle kb/s';

  @override
  String get settingsKwO19 => 'clear searches saved results';

  @override
  String get settingsKwO20 => 'daily playlist morning evening';

  @override
  String get settingsKwO22 => 'reset daylist';

  @override
  String get settingsKwO23 => 'translation Chinese karaoke models translate';

  @override
  String get settingsKwN1 => '4g 5g wifi data saver gigabytes cellular traffic';

  @override
  String get settingsKwN2 => 'preload tracks gigabytes mobile data';

  @override
  String get settingsKwN3 => 'covers lyrics gigabytes mobile data';

  @override
  String get settingsKwN4 => 'recommendations mix gigabytes mobile data';

  @override
  String get settingsKwN5 => 'new releases artists gigabytes mobile data';

  @override
  String get settingsKwN6 => 'other phone send tracks sync jam share';

  @override
  String get settingsKwN7 => 'ip pin code receive';

  @override
  String get settingsKwN8 => 'continue on the other phone resume';

  @override
  String get settingsKwN9 => 'jam remote friends server broker';

  @override
  String get settingsKwN10 => 'nearby jam bluetooth';

  @override
  String get settingsKwN11 => 'friends jam join';

  @override
  String get settingsKwN12 => 'fingerprint pairing verify';

  @override
  String get settingsKwN13 => 'phone name how others see me';

  @override
  String get settingsKwN14 => 'trusted revoke paired';

  @override
  String get settingsKwN15 => 'blocked unblock';

  @override
  String get settingsKwN16 => 'bluetooth speaker';

  @override
  String get settingsKwB1 => 'safety copy saving folder';

  @override
  String get settingsKwB2 => 'save library export everything';

  @override
  String get settingsKwB3 => 'recover new phone import';

  @override
  String get settingsKwB4 => 'playlist file m3u share';

  @override
  String get settingsKwB5 => 'spotify csv load playlist';

  @override
  String get settingsKwB6 => 'move switch phone transfer';

  @override
  String get settingsKwI6 => 'version number';

  @override
  String get settingsKwI7 => 'license open source gpl';

  @override
  String get settingsKwI8 => 'Chinese dictionary';

  @override
  String get settingsKwI9 => 'new version update app';

  @override
  String get settingsKwI10 => 'what changed changelog';

  @override
  String get settingsKwI11 => 'automatic updates';

  @override
  String get settingsKwI12 => 'log errors diagnostics export';

  @override
  String get settingsKwI13 => 'bug error contact';

  @override
  String get settingsKwS1 => 'keys shortcuts keyboard pc computer';

  @override
  String get settingsKwMemory => 'space gigabytes cleanup empty storage';

  @override
  String get settingsKwLog => 'errors activity history log';

  @override
  String get settingsKwRomanization =>
      'pinyin romaji latin letters pronunciation';

  @override
  String get settingsKwLibrarySort =>
      'order sorting ascending descending direction';

  @override
  String get settingsKwPlaybackSpeed => 'fast slow slow down speed up';

  @override
  String get settingsSearchTry1 => 'theme';

  @override
  String get settingsSearchTry2 => 'headphones';

  @override
  String get settingsSearchTry3 => 'mobile data';

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String settingsSearchNone(String q) {
    return 'Nothing found for “$q”';
  }

  @override
  String settingsSearchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchChangedFrom(String where) {
    return 'Changed from: $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Open a track to change it';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Found as “$word”';
  }

  @override
  String get syncSettingListSorts => 'List order';

  @override
  String get sortName => 'Name';

  @override
  String get sortAddedDate => 'Date added';

  @override
  String get sortLastPlayed => 'Last played';

  @override
  String get sortAlbumCount => 'Number of albums';

  @override
  String get sortFavorited => 'Added to favourites';

  @override
  String get sortFollowed => 'Recently followed';

  @override
  String get sortLastEpisode => 'Latest episode';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Newest first';

  @override
  String get sortOldestFirst => 'Oldest first';

  @override
  String get sortHighestFirst => 'Highest first';

  @override
  String get sortLowestFirst => 'Lowest first';

  @override
  String searchInName(String name) {
    return 'Search in $name';
  }

  @override
  String get librarySearchEverything => 'Search the whole library';

  @override
  String get libraryNoPermissionTitle =>
      'Permission to read your music is needed';

  @override
  String get libraryNoPermissionHelp =>
      'Without it FreeKmusic cannot see your tracks. Nothing is uploaded from the phone.';

  @override
  String get libraryAllowAccess => 'Allow access';

  @override
  String get libraryNoFolderTitle => 'No music folder';

  @override
  String get libraryNoFolderHelp =>
      'Choose the folder with your music: FreeKmusic reads it and copies nothing.';

  @override
  String get libraryReadFailed => 'Cannot read the library';

  @override
  String get libraryScanTitle => 'Scanning your music';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done of about $total tracks, $folder';
  }

  @override
  String libraryRadiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved',
      one: '1 saved',
      zero: '0 saved',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoAlbums => 'No albums';

  @override
  String get libraryNoArtists => 'No artists';

  @override
  String get libraryCreatePlaylist => 'Create playlist';

  @override
  String get playlistsFilterLabel => 'Which playlists to show';

  @override
  String get playlistsAll => 'All';

  @override
  String get playlistsMine => 'Yours';

  @override
  String get playlistsSmart => 'Smart';

  @override
  String get settingsSearchListSortHint =>
      '“Sort by” is changed inside each page of the Library';

  @override
  String showAllOf(String group) {
    return 'All: $group';
  }

  @override
  String get followedNoNews => 'Nothing new';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new releases',
      one: '1 new release',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'trash bin replaced files restore';

  @override
  String noResultsFor(String query) {
    return 'No results for “$query”';
  }

  @override
  String get genreEmpty => 'No tracks in this genre';

  @override
  String get genresEmpty => 'No genres';

  @override
  String get genreSuggestedTitle => 'Online suggestions';

  @override
  String get genreMixOnTitle => 'Casuale+ is on';

  @override
  String get genreMixOnHelp =>
      'Online suggestions follow your tracks, marked “Suggested”. They are not saved.';

  @override
  String get genreMixNone => 'No suggestions found for this genre';

  @override
  String get searchNoMusic => 'This version does not search music online';

  @override
  String get searchTopArtistsTitle => 'Your most played artists';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Open the Top 100';

  @override
  String get searchChangeCountry => 'Change country';

  @override
  String get podcastLiked => 'Episode added to the ones you like';

  @override
  String get podcastUnliked => 'Removed from the ones you like';

  @override
  String get podcastLikedTitle => 'Episodes I like';

  @override
  String get podcastLikedEmpty => 'No episode with a heart';

  @override
  String get podcastLikedEmptyHelp =>
      'Tap the heart on an episode: you find it here, even if you later unfollow the podcast.';

  @override
  String get podcastNotFollowed => 'Podcast you no longer follow';

  @override
  String get podcastEmptyHelp =>
      'Search by name or category, or add a show with the address of its feed.';

  @override
  String get podcastAddByAddress => 'Add by address';

  @override
  String get podcastAddHint => 'Paste the address of the podcast feed (RSS).';

  @override
  String get podcastLoadFailed => 'I can’t read your podcasts';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts do not update',
      one: '1 podcast does not update',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Their addresses do not answer. The episodes you have stay.',
      one: 'Its address does not answer. The episodes you have stay.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Feed unreachable';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current of $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'No followed podcast with “$query”';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Only the podcasts you follow are searched. To find new ones use Search.';

  @override
  String podcastSearchInSearch(String query) {
    return 'Search “$query” in Podcasts';
  }

  @override
  String podcastsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts',
      one: '1 podcast',
    );
    return '$_temp0';
  }

  @override
  String get sortToListen => 'To listen to';

  @override
  String get sortEpisodeDate => 'Episode date';

  @override
  String get sortHeartDate => 'Date of the heart';

  @override
  String get podcastWorld => 'Worldwide';

  @override
  String get podcastMoreCountries => 'More countries…';

  @override
  String get podcastCategories => 'Categories';

  @override
  String podcastCollecting(int done, int total) {
    return 'Collected from $done of $total countries';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collected from $count countries, updated $date',
      one: 'Collected from 1 country, updated $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Fiction';

  @override
  String get podcastGenreLeisure => 'Leisure';

  @override
  String get radioChange => 'Change';

  @override
  String get radioChangeRegion => 'Change region';

  @override
  String get radioRegionWhy =>
      'To see the radios of your area. Your location is not read.';

  @override
  String get radioLoadMore => 'Load more';

  @override
  String get radioLoadMoreFailed => 'Could not load any more';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radios',
      one: '1 radio',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Search radio';

  @override
  String get radioSavedEmpty => 'No saved radios';

  @override
  String get radioSavedEmptyHelp =>
      'Find a radio by name, by genre or in your area and save it with the heart: it will show up here.';

  @override
  String get radioSavedLoadFailed => 'Can’t read your radios';

  @override
  String radioSavedNoneMatch(String query) {
    return 'No saved radio with “$query”';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Only your saved radios are searched. Use Search to find new ones.';

  @override
  String radioSearchInSearch(String query) {
    return 'Search “$query” in Radio';
  }

  @override
  String radioOnAirLine(String title) {
    return 'On air: $title';
  }

  @override
  String get sortMyOrder => 'My order';

  @override
  String get radioSearchTooShort => 'Type at least 2 characters to search.';

  @override
  String get historyEmptyTitle => 'Your history is empty';

  @override
  String get historyEmptyHelp =>
      'The tracks you play show up here, day by day. Podcasts and radio are not included.';

  @override
  String get historyReadError => 'Couldn’t read the history';

  @override
  String get historySearchHint => 'Search your history';

  @override
  String historyNoResults(String query) {
    return 'Nothing played matches “$query”';
  }

  @override
  String get historyNoResultsHelp =>
      'Titles, artists and albums of the tracks you played are searched.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count found',
      one: '1 found',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'See statistics for $month';
  }

  @override
  String get historyLoadingMore => 'Loading more…';

  @override
  String get historyMoreFailed => 'Couldn’t read more of the history.';

  @override
  String get historyEnd => 'That’s everything you’ve played';

  @override
  String get historyNoListens => 'Nothing played';

  @override
  String get historyNoListensDay => 'You didn’t play anything that day.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count times in a row';
  }

  @override
  String get historyPrevMonth => 'Previous month';

  @override
  String get historyNextMonth => 'Next month';

  @override
  String get historyPrevYear => 'Previous year';

  @override
  String get historyNextYear => 'Next year';

  @override
  String get historyGoToMonth => 'Go to a month';

  @override
  String get historyOpenCalendar => 'Open the calendar';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Less';

  @override
  String get historyLegendMore => 'More plays (also the dots under the number)';

  @override
  String get historyDaySelected => 'chosen';

  @override
  String get historyRemove => 'Remove from history';

  @override
  String get historyRemoveOne => 'Remove one play';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove all $count plays',
      one: 'Remove the play',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'Also leaves the statistics';

  @override
  String get historyRemoveAllNote => 'They also leave the statistics';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays removed from history',
      one: 'Play removed from history',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed => 'That didn’t work. Try again.';

  @override
  String get historyUndoGone =>
      'The track is gone: the play could not go back into the history.';

  @override
  String get logAreaAll => 'All';

  @override
  String get logAreaSongs => 'Tracks';

  @override
  String get logAreaOnline => 'Online';

  @override
  String get logAreaSystem => 'System';

  @override
  String get logAttention => 'Needs a look';

  @override
  String get logLead => 'What the app did in the last 30 days.';

  @override
  String get logUnknownTitle => 'Unknown activity';

  @override
  String get logUnknownSub => 'written by a newer version of the app';

  @override
  String get logNoCause =>
      'The cause was not recorded: the entry comes from an old version of the app.';

  @override
  String get logNoCauseShort => 'cause not recorded';

  @override
  String get logStateDone => 'Done';

  @override
  String get logStateFailed => 'Failed';

  @override
  String get logStateStopped => 'Stopped';

  @override
  String get logStateWarning => 'With a warning';

  @override
  String get logStateRunning => 'In progress';

  @override
  String get logEmptyHelp =>
      'Scans, downloads, updates, backups and corrections show up here, for 30 days.';

  @override
  String get logLoadingMore => 'Loading more entries…';

  @override
  String get logReadFailed => 'Can’t read the Log';

  @override
  String get logReadFailedHelp =>
      'The database is not answering. The problem has been noted in the Diagnostics file.';

  @override
  String logAreaEmpty(String area) {
    return 'Nothing in “$area”';
  }

  @override
  String get logAreaEmptyHelp =>
      'There are no entries of this kind in the last 30 days.';

  @override
  String get logShowAll => 'Show all';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unfinished imports, open Activity',
      one: '1 unfinished import, open Activity',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'What happened';

  @override
  String get logRetrying => 'Retrying…';

  @override
  String get logRetryFailed =>
      'Couldn’t put the download back in the queue. Try again shortly.';

  @override
  String get logRetryOld =>
      'This entry comes from an old version: search for the track again.';

  @override
  String get logRetryNoYoutube =>
      'This version does not download from YouTube.';

  @override
  String get logRetryDone => 'Already retried: see the newer entry.';

  @override
  String get logRetryBusy => 'Already in progress';

  @override
  String get logRetryAlready => 'The track is already on the device.';

  @override
  String get logSearchSong => 'Search for the track';

  @override
  String get logResultTitle => 'Outcome';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed confirmed',
      one: '1 confirmed',
    );
    return '$_temp0, $review to review';
  }

  @override
  String get logSoToReview => 'To review';

  @override
  String get logSoGone => 'The list is gone: the Log keeps only the summary.';

  @override
  String get logGiroAdded => 'What it added';

  @override
  String logSummaryAttention(int count) {
    return '$count to check';
  }

  @override
  String get logSummaryOk => 'All good';

  @override
  String get logRetryGone =>
      'The episode is no longer there: follow the podcast again and retry.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Download, $title, retrying shortly ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'Analysing';

  @override
  String get markSaving => 'Saving';

  @override
  String get markSaved => 'In your library, tap to remove';

  @override
  String get markOnDevice =>
      'In your library and on this device, tap to remove';

  @override
  String get markUserFile => 'In your library and on this device';

  @override
  String get markError => 'Could not save, tap to retry';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add the $count missing tracks to your library',
      one: 'Add the 1 missing track to your library',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => 'Remove the file too?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tracks are on this device. If you remove them from your library, the downloaded files are deleted.',
      one: 'The track is on this device. If you remove it from your library, the downloaded file is deleted.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'The file was not removed: it is playing or has changed';

  @override
  String markWaitingStop(int percent) {
    return 'Finding the tracks, $percent%: tap to stop';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks not found',
      one: '1 track not found',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'in favourites';

  @override
  String get panelEpisode => 'Episode';

  @override
  String get panelChapters => 'Chapters';

  @override
  String get panelOtherEpisodes => 'More episodes';

  @override
  String get skipBack15 => 'Back 15 seconds';

  @override
  String get skipAhead30 => 'Forward 30 seconds';

  @override
  String chapterOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String chapterNumber(int n) {
    return 'Chapter $n';
  }

  @override
  String chapterPlaying(String time) {
    return 'Playing, $time left';
  }

  @override
  String get episodeNoDescription => 'No description';

  @override
  String get episodeNoDescriptionHint =>
      'The podcast did not write one for this episode.';

  @override
  String get episodeWebPage => 'Episode page';

  @override
  String get goToPodcast => 'Go to the podcast';

  @override
  String get episodeNext => 'Next one';

  @override
  String get episodeStreaming => 'streaming';

  @override
  String episodeJumped(String time) {
    return 'Moved to $time';
  }

  @override
  String get shortcutSkipBack => 'Back 15 seconds (episodes)';

  @override
  String get shortcutSkipAhead => 'Forward 30 seconds (episodes)';

  @override
  String get radioOnAirNow => 'On air now';

  @override
  String get radioSongOnAir => 'Track on air';

  @override
  String get radioNoSong => 'The radio does not say what it is playing.';

  @override
  String get radioWait => 'One moment';

  @override
  String get radioWaitHint =>
      'The track will show here as soon as the sound arrives.';

  @override
  String get radioConnecting => 'Connecting…';

  @override
  String get radioLost => 'Connection lost';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'The radio stopped. Trying again in $seconds seconds.',
      one: 'The radio stopped. Trying again in 1 second.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, live';
  }

  @override
  String get panelAired => 'Just aired';

  @override
  String get panelSimilar => 'Similar';

  @override
  String get radioSimilarTitle => 'Similar radios';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Same genre ($genre) and same area ($country).';
  }

  @override
  String get radioSimilarNone => 'No similar radios';

  @override
  String get radioAiredNone => 'No tracks yet';

  @override
  String get radioAiredNote =>
      'Only what aired while you were listening. Kept for 7 days, on this device only.';

  @override
  String get radioAiredOff =>
      'Listening history is off: nothing is saved here.';

  @override
  String get radioAiredClear => 'Clear';

  @override
  String get radioAiredClearAsk => 'Clear “Just aired”?';

  @override
  String get radioNow => 'Now';

  @override
  String get radioListening => 'Playing';

  @override
  String get radioPickTitle => 'Which track?';

  @override
  String get radioSongAlready => 'It is already in your library';

  @override
  String get radioSearchFailed => 'The search failed: check your connection.';

  @override
  String get radioInfo => 'About the radio';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Electronic';

  @override
  String get genreBigRnb => 'R&B and soul';

  @override
  String get genreBigSongwriters => 'Singer-songwriters';

  @override
  String get genreBigItalian => 'Italian music';

  @override
  String get genreBigLatin => 'Latin';

  @override
  String get genreBigReggae => 'Reggae';

  @override
  String get genreBigJazz => 'Jazz';

  @override
  String get genreBigBlues => 'Blues';

  @override
  String get genreBigClassical => 'Classical';

  @override
  String get genreBigSoundtrack => 'Soundtracks';

  @override
  String get genreBigFolk => 'Folk and country';

  @override
  String get genreBigReligious => 'Religious';

  @override
  String get genreBigKids => 'Children';

  @override
  String get genreBigOther => 'Other';

  @override
  String get genreStyleItalianRap => 'Italian rap';

  @override
  String get genreStyleChristmas => 'Christmas';

  @override
  String get genreRecheck => 'Check genres again';

  @override
  String get genreRecheckHelp =>
      'Asks MusicBrainz and Discogs again for every track; your own choices stay.';

  @override
  String get genreWaitOff => 'Automatic completion is off';

  @override
  String get genreWaitOffline => 'No network';

  @override
  String get genreWaitIdle =>
      'Waiting for you to leave the app alone for a moment';

  @override
  String get genreWaitOtherFirst => 'Completing the other data first';

  @override
  String get genreWaitResting =>
      'A source is resting, I will try again in a few minutes';

  @override
  String get genreSourcesTitle => 'Genre sources';

  @override
  String get discogsKeyTitle => 'Discogs key, optional';

  @override
  String get discogsKeyWhat =>
      'With the key, styles are more precise, album by album, and album trivia comes back. Without it, the app uses MusicBrainz and Apple.';

  @override
  String get discogsKeyWhere =>
      'The key is free: create an account on discogs.com, open Settings, Developers and generate a token.';

  @override
  String get discogsOpenPage => 'Open the Discogs page';

  @override
  String get discogsKeyHint => 'Paste the key here';

  @override
  String get discogsKeyTest => 'Test the key';

  @override
  String get discogsKeyWorks => 'The key works.';

  @override
  String get discogsKeyRefused =>
      'Discogs refused the key. Check that you copied all of it.';

  @override
  String get discogsKeyUnreachable =>
      'The key cannot be checked right now. Try again later.';

  @override
  String get discogsRowOff => 'MusicBrainz and Apple';

  @override
  String get discogsRowOn => 'With the Discogs key';

  @override
  String get discogsOpenFailed =>
      'The browser cannot be opened. Go to discogs.com.';

  @override
  String get settingsKwO24 => 'discogs key token genres styles musicbrainz';

  @override
  String get enrichPartGenres => 'Genres';

  @override
  String get genresSearchHint => 'Search genres';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, $percent% of your Library';
  }

  @override
  String get genreStylesTitle => 'Styles';

  @override
  String genreStylesCount(int count) {
    return 'Styles, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Remove the $style filter';
  }

  @override
  String get genreStylesShowAll => 'Show all styles';

  @override
  String get genreStyleRest => 'More';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count of $total tracks',
      one: '$name, 1 of $total tracks',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'No genre';

  @override
  String get genreNoneHelp =>
      'No source recognised them: tap the three dots of a track to give it a genre.';

  @override
  String genreProgress(int done, int total) {
    return 'Looking for more precise genres, $done of $total';
  }

  @override
  String get genreProgressHelp => 'Keep listening, the list updates by itself.';

  @override
  String get genreMergeGenre => 'Merge into another genre';

  @override
  String get genreMergeStyle => 'Merge into another style';

  @override
  String genreMergeTitle(String name) {
    return 'Merge $name into';
  }

  @override
  String genreMergeNote(int count, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The $count tracks move to $to, and so will future ones. Files do not change.',
      one:
          'The track moves to $to, and so will future ones. Files do not change.',
    );
    return '$_temp0';
  }

  @override
  String get genreMergeAction => 'Merge';

  @override
  String genreMerged(String from, String to) {
    return '$from merged into $to';
  }

  @override
  String genreSeparate(String name) {
    return 'Split off $name';
  }

  @override
  String get genreRenamed => 'Name changed';

  @override
  String get genreOriginalName => 'Back to the original name';

  @override
  String genreStyleGroup(String name) {
    return 'Style $name';
  }

  @override
  String genreSheetTitle(String title) {
    return 'Genre of “$title”';
  }

  @override
  String genreSheetMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Genre of $count tracks',
      one: 'Genre of 1 track',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'The file does not change; the choice applies in the app and stays after searches.';

  @override
  String genreSheetStyle(String genre) {
    return 'Style in $genre';
  }

  @override
  String get genreStyleNone => 'None';

  @override
  String get genreStyleNew => 'New style';

  @override
  String get genreAuto => 'Back to automatic choice';

  @override
  String get discogsKeyKept => 'The saved key is kept and still works.';

  @override
  String get genreStylePopItalian => 'Italian pop';

  @override
  String get genreStyleFrenchRap => 'French rap';

  @override
  String get genreStyleItalianRock => 'Italian rock';

  @override
  String get genreStyleBaroque => 'Baroque';

  @override
  String get genreStyleRomantic => 'Romantic';

  @override
  String get genreStyleOpera => 'Opera';

  @override
  String get genreStyleContemporaryClassical => 'Contemporary classical';

  @override
  String get genreStyleClassicalPiano => 'Classical piano';

  @override
  String get genreStyleChoral => 'Choral';

  @override
  String get genreStyleGames => 'Video game music';

  @override
  String get genreStyleCeltic => 'Celtic';

  @override
  String get genreStyleLiturgical => 'Liturgical';

  @override
  String get genreStyleLullabies => 'Lullabies';

  @override
  String get genreStyleNeapolitan => 'Neapolitan music';

  @override
  String get genreStyleItalianFolk => 'Italian folk';

  @override
  String get genreStyleItalianLight => 'Italian light music';

  @override
  String genreRenameTaken(String name) {
    return '“$name” already exists. To put them together use “Merge”.';
  }

  @override
  String get importHaveFile => 'Already have the file?';

  @override
  String get importFormats =>
      'CSV from Exportify, TuneMyMusic, Soundiiz or Last.fm, M3U, M3U8 or XSPF playlists, or the ZIP with all your playlists.';

  @override
  String get importReading => 'Reading the file…';

  @override
  String get importFromSpotify => 'From Spotify, with Exportify';

  @override
  String get csvImportStep1 =>
      'Open exportify.net: it is free and no app is needed.';

  @override
  String get csvImportStepExport =>
      'Tap «Export» next to the playlist, or «Export All» to get them all in one ZIP.';

  @override
  String get exportM3u8Hint => 'To open it in other music players';

  @override
  String get exportCsvHint => 'Like Exportify, to move it to other services';

  @override
  String get exportJsonHint =>
      'FreeKmusic format: title, artist, length and location of each track';

  @override
  String get exportAllHint =>
      'One file per playlist, favourites included, all in one ZIP';

  @override
  String get releasesToListen => 'To listen to';

  @override
  String get releasesSeen => 'Already seen';

  @override
  String get releaseFoundToday => 'found today';

  @override
  String get releaseFoundYesterday => 'found yesterday';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'found $count days ago';
  }

  @override
  String releaseFoundOn(String date) {
    return 'found: $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'track $n of $m';
  }

  @override
  String get syncSortArtistTracks => 'Tracks of an artist';

  @override
  String daylistChangesAt(String time) {
    return 'changes at $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'The “$slot” slot is off';
  }

  @override
  String get daylistSlotOffHelp => 'Turn it on in the daylist settings.';

  @override
  String daylistFewTitle(String slot) {
    return 'Too few tracks for “$slot”';
  }

  @override
  String daylistFewHelp(int count) {
    return 'Fewer than $count tracks in the library fit. Change the genres or the filters of this slot.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices ready',
      one: '1 device ready',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unreachable',
      one: '1 unreachable',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'On';

  @override
  String get deviceOnPaused => 'On, paused';

  @override
  String devicePlayingNow(String title) {
    return 'Playing “$title”';
  }

  @override
  String get deviceNoAnswer => 'On, not answering';

  @override
  String get deviceOfflineHint =>
      'Turn it on or bring it to the same Wi-Fi network.';

  @override
  String get devicesNotPaired => 'Nearby, not paired';

  @override
  String get devicesContinueThere => 'Continue there';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'Send to $name';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Sync with $name';
  }

  @override
  String devicesJamWith(String name) {
    return 'Start a Jam with $name';
  }

  @override
  String devicesPairWith(String name) {
    return 'Pair $name';
  }

  @override
  String get devicesInviteJam => 'Invite people nearby to the Jam';

  @override
  String get devicesEnterJam => 'Join a Jam with a code';

  @override
  String get shareConnecting => 'Connecting…';

  @override
  String shareConnectingTo(String host) {
    return 'Connecting to $host.';
  }

  @override
  String get shareSaving => 'Saving the tracks…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks will leave “$name” on this device',
      one: '1 track will leave “$name” on this device',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks will leave the playlists on this device',
      one: '1 track will leave the playlists on this device',
    );
    return '$_temp0';
  }

  @override
  String syncRemovedList(String removed, String names) {
    return '$removed: $names';
  }

  @override
  String syncNamedTrack(String title, String artist) {
    return '$title, $artist';
  }

  @override
  String jamPlayingOn(String name) {
    return 'The Jam plays on $name';
  }

  @override
  String get jamVolume => 'Volume';

  @override
  String jamVolumeOf(String name) {
    return 'Volume of $name';
  }

  @override
  String get jamDelayTitle => 'Audio delay';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Reduce the audio delay';

  @override
  String get jamDelayMore => 'Increase the audio delay';

  @override
  String get jamDelayHelp =>
      'If you hear an echo between devices, change the delay of this output.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count not answering',
      one: '1 not answering',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return 'Remove $count and ask for the missing ones';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists will be removed from this device: $names',
      one: '1 playlist will be removed from this device: $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Sync applied, but I could not ask for the missing tracks.';

  @override
  String get syncNotPaired =>
      'The device is no longer paired: nothing changed.';

  @override
  String get importDiffSameLength => 'Same length';

  @override
  String get importDiffMatches => 'Matches';

  @override
  String importDiffVersion(String name) {
    return '$name version';
  }

  @override
  String get importDiffOtherVersion => 'Different version';

  @override
  String importDiffLonger(int n) {
    return '$n s longer';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s shorter';
  }

  @override
  String get importWantedLabel => 'You wanted';

  @override
  String importDownloadNamed(String title, String duration) {
    return 'Download $title, $duration';
  }

  @override
  String importManualNamed(String title) {
    return 'Search manually for $title';
  }

  @override
  String importSkipNamed(String title) {
    return 'Skip $title';
  }

  @override
  String importMoreResults(String title) {
    return 'More results for $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks to fix',
      one: '1 track to fix',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n to choose';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n not found',
      one: '1 not found',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n with errors';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks chosen',
      one: '1 track chosen',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n to check';
  }

  @override
  String get importStatusPaused => 'Paused';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready of $total tracks ready',
      one: '1 of $total track ready',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n in progress';
  }

  @override
  String importStatusToFix(int n) {
    return '$n to fix';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Fix $n tracks',
      one: 'Fix 1 track',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Tracks checked';

  @override
  String get csvImportStartFailed => 'Could not start the download: try again.';

  @override
  String get csvImportSyncFailed => 'Could not check the differences';

  @override
  String get importManualFailed => 'Search failed: try again.';

  @override
  String get exportifySyncSelectAll => 'Select all';

  @override
  String get exportifySyncPickFirst => 'Choose the playlists';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new playlists to choose',
      one: '1 new playlist to choose',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlists to choose',
      one: '1 playlist to choose',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n of $total new playlists chosen',
      one: '1 of $total new playlists chosen',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n of $total playlists chosen',
      one: '1 of $total playlists chosen',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n already up to date',
      one: '1 already up to date',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '“$title” is back in your library';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks hidden from your library',
      one: '1 track hidden from your library',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return 'Restore $title';
  }

  @override
  String get dupKeeps => 'Kept';

  @override
  String get dupHides => 'Will be hidden';

  @override
  String get dupKeepThis => 'Keep this one';

  @override
  String dupKeepThisName(String name) {
    return 'Keep $name';
  }

  @override
  String detailsOf(String name) {
    return 'Details of $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'More actions for $name';
  }

  @override
  String get tagBackupsShortTitle => 'File copies';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies, $size',
      one: '1 copy, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'The original of every rewritten file. The last $count are kept, up to $size.';
  }

  @override
  String get exportifySyncNewWord => 'New';

  @override
  String dupNameIn(String name, String folder) {
    return '$name in the folder $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count files left alone: the tracks are no longer hidden or the kept copies are gone.',
      one: '1 file left alone: the track is no longer hidden or the kept copy is gone.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem => 'Did not work: retry or search manually';

  @override
  String get importDiffOtherTitle => 'Different title';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nothing to sync: $n already up to date',
      one: 'Nothing to sync: 1 already up to date',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    return '$n waiting for your choice';
  }

  @override
  String get duplicatesDeleteNone =>
      'No files to delete: the copy you kept is gone or is the same file.';

  @override
  String get sidebarCollapse => 'Collapse the sidebar';

  @override
  String get sidebarExpand => 'Expand the sidebar';

  @override
  String get shortcutSidebar => 'Collapse or expand the sidebar';

  @override
  String get shortcutQueue => 'Show or hide the queue';

  @override
  String get shortcutFullScreen => 'Full screen';

  @override
  String activityMeasure(int done, int total) {
    return 'Measuring $done of $total';
  }

  @override
  String get measureNotificationText => 'Tempo and intensity';

  @override
  String get measureCardTitle => 'Tempo and intensity measurement';

  @override
  String measureCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String get measureProgressLabel => 'Tracks measured';

  @override
  String get measureNow => 'Measure now';

  @override
  String get measureRunning => 'Measuring.';

  @override
  String get measurePaused => 'Paused. The count is kept.';

  @override
  String get measureWaiting =>
      'It starts by itself when the device is charging. You can also start it now.';

  @override
  String get measureDone => 'All measurable tracks have been measured.';

  @override
  String get measureEmpty => 'There are no tracks to measure.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks cannot be measured',
      one: '1 track cannot be measured',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Unsupported format (Opus, WebM)';

  @override
  String get measureBadFile => 'Unreadable file';

  @override
  String get traitIntensity => 'Intensity';

  @override
  String get traitVoice => 'Voice';

  @override
  String get traitLanguage => 'Language';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Low',
      'medium': 'Medium',
      'other': 'High',
    });
    return '$_temp0';
  }

  @override
  String get traitSung => 'Vocal';

  @override
  String get traitInstrumental => 'Instrumental';

  @override
  String traitSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'manual': 'set by hand',
      'measured': 'measured',
      'deezer': 'Deezer',
      'lyrics': 'from lyrics',
      'other': 'flagged',
    });
    return '$_temp0';
  }

  @override
  String traitValue(String value, String source) {
    return '$value, $source';
  }

  @override
  String traitBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String traitLanguageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'en': 'English',
      'it': 'Italian',
      'es': 'Spanish',
      'fr': 'French',
      'de': 'German',
      'pt': 'Portuguese',
      'ja': 'Japanese',
      'ko': 'Korean',
      'zh': 'Chinese',
      'ru': 'Russian',
      'ar': 'Arabic',
      'hi': 'Hindi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Starts when you leave the phone alone. You can start it now.';

  @override
  String get measureIdleWaitDesktop =>
      'Starts when you are not using the computer. You can start it now.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files cannot be reached now.',
      one: '1 file cannot be reached now.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm tempo intensity measuring';

  @override
  String get daylistPreferHint => 'one is enough';

  @override
  String get daylistAvoidChip => 'Avoid';

  @override
  String get daylistTempo => 'Tempo';

  @override
  String get daylistTempoHint => 'beats per minute';

  @override
  String get daylistBpmSlow => 'Slow';

  @override
  String get daylistBpmMedium => 'Medium';

  @override
  String get daylistBpmFast => 'Fast';

  @override
  String get daylistBpmAll => 'Any';

  @override
  String daylistBpmUpTo(int max) {
    return 'up to $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'from $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value or less';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value or more';
  }

  @override
  String get daylistBpmMinHandle => 'Minimum tempo';

  @override
  String get daylistBpmMaxHandle => 'Maximum tempo';

  @override
  String get daylistBpmNoLimit => 'no limit';

  @override
  String get daylistIntensityHint => 'one or more';

  @override
  String get daylistEra => 'Era';

  @override
  String get daylistLyricsLanguage => 'Lyrics language';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Include the $count tracks without BPM',
      one: 'Include the track without BPM',
      zero: 'Include the tracks without BPM',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Include the $count tracks without intensity',
      one: 'Include the track without intensity',
      zero: 'Include the tracks without intensity',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Include the $count tracks without year',
      one: 'Include the track without year',
      zero: 'Include the tracks without year',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Include the $count tracks with unknown vocals',
      one: 'Include the track with unknown vocals',
      zero: 'Include tracks with unknown vocals',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Include the $count tracks without language',
      one: 'Include the track without language',
      zero: 'Include the tracks without language',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'intensity',
      'era': 'year',
      'voice': 'vocals info',
      'other': 'language',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count without $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count without $what included',
      one: '1 without $what included',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'none left out for missing data';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'suitable tracks',
      one: 'suitable track',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'open the list';

  @override
  String daylistTooFewNow(int min) {
    return 'Too few: $min are needed, the daylist is not made.';
  }

  @override
  String get daylistOneNotEnough => 'Removing one filter is not enough.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Tempo',
      'intensity': 'Intensity',
      'era': 'Era',
      'voice': 'Voice',
      'other': 'Language',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Without $name: $count';
  }

  @override
  String get daylistDrop => 'Remove';

  @override
  String daylistMeasured(int done, int total) {
    return 'Measured $done of $total';
  }

  @override
  String get daylistCopy => 'Copy from another time slot';

  @override
  String daylistCopyNote(String slot) {
    return 'Replaces genres, avoided genres and filters of $slot. Time, share and on/off stay.';
  }

  @override
  String get daylistCopyOff => 'off';

  @override
  String get daylistAllGenres => 'All genres';

  @override
  String daylistFilterIntensity(String list) {
    return '$list intensity';
  }

  @override
  String daylistFilterEra(String list) {
    return 'the $list decades';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head and $last';
  }

  @override
  String get daylistNoSuitable => 'No suitable tracks';

  @override
  String get daylistNoSuitableHelp =>
      'Loosen the filters or the genres of this time of day.';

  @override
  String get traitsEditTitle => 'Correct tempo, voice and language';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tracks selected',
      one: '1 track selected',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Tempo (BPM)';

  @override
  String get traitsDouble => 'Double';

  @override
  String get traitsHalve => 'Halve';

  @override
  String get traitsLangTwo => 'Language, two at most';

  @override
  String get traitsBackToAuto => 'Back to automatic';

  @override
  String get traitsAutomatic => 'Automatic';

  @override
  String get traitsKeep => 'Don’t change';

  @override
  String get traitsDiffer => 'Different values';

  @override
  String get traitsUnknown => 'Unknown';

  @override
  String get traitsBpmError => 'Enter a number between 30 and 300';

  @override
  String get traitsSaveFailed => 'Correction not saved, try again';

  @override
  String traitsSaveMany(int n) {
    return 'Save to $n';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n corrections of tempo, voice and language',
      one: '1 correction of tempo, voice and language',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Keep going in background';

  @override
  String get backgroundEnrichHint =>
      'Without limits while charging, on battery down to 50%.';

  @override
  String get backgroundEnrichNever => 'Last background run: never';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks completed',
      one: '1 track completed',
    );
    return 'Last background run: $when, $_temp0';
  }

  @override
  String get logChipBackground => 'Ran in the background';

  @override
  String get settingsKwO26 =>
      'background screen off charging battery notification';

  @override
  String get themeWallpaper => 'PC wallpaper';

  @override
  String get themeWallpaperHint =>
      'Follows the colours of the computer’s wallpaper';
}
