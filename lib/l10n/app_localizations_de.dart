// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'Änderungen bleiben nur in der Bibliothek; die Dateien werden nicht verändert. Das lässt sich in den Einstellungen unter „Änderungen in den Musikdateien speichern“ ändern.';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Scannen';

  @override
  String get noTracks => 'Keine Titel. Ordner wählen und scannen.';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get permissionDenied => 'Leseberechtigung für Audio verweigert';

  @override
  String get permissionExplain =>
      'FreeKmusic benötigt die Berechtigung, Audiodateien zu lesen, um deine Musik anzuzeigen.';

  @override
  String get navLibrary => 'Bibliothek';

  @override
  String get navFavorites => 'Favoriten';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get tracks => 'Titel';

  @override
  String get albums => 'Alben';

  @override
  String get artists => 'Künstler';

  @override
  String get searchHint => 'Suchen';

  @override
  String get clearSearch => 'Suche löschen';

  @override
  String get sortBy => 'Sortieren nach';

  @override
  String get addMusicFolder => 'Füge deinen Musikordner hinzu';

  @override
  String get addFolder => 'Ordner hinzufügen';

  @override
  String get folders => 'Musikordner';

  @override
  String get refreshLibrary => 'Bibliothek aktualisieren';

  @override
  String get removeFolder => 'Ordner entfernen';

  @override
  String get unknownArtist => 'Unbekannter Künstler';

  @override
  String get unknownAlbum => 'Unbekanntes Album';

  @override
  String get variousArtists => 'Verschiedene Künstler';

  @override
  String get play => 'Wiedergabe';

  @override
  String get shuffle => 'Zufall';

  @override
  String get queue => 'Warteschlange';

  @override
  String get nowPlaying => 'Wiedergabe läuft';

  @override
  String get nothingPlaying => 'Keine Wiedergabe';

  @override
  String get mute => 'Stumm';

  @override
  String get scanning => 'Scanvorgang läuft…';

  @override
  String get emptyQueue => 'Die Warteschlange ist leer';

  @override
  String get noResults => 'Keine Ergebnisse';

  @override
  String get sortDefault => 'Standard';

  @override
  String get sortPersonal => 'Eigene Reihenfolge';

  @override
  String get sortTitle => 'Titel';

  @override
  String get sortArtist => 'Künstler';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortYear => 'Jahr';

  @override
  String get sortAdded => 'Zuletzt hinzugefügt';

  @override
  String get sortDuration => 'Dauer';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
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
      other: '$countString Alben',
      one: '1 Album',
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
      other: '$countString Playlists',
      one: '1 Playlist',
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
      other: '$countString Künstler',
      one: '1 Künstler',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'Keine Titel';

  @override
  String get addedToFavorites => 'Zu Favoriten hinzugefügt';

  @override
  String get removedFromFavorites => 'Aus Favoriten entfernt';

  @override
  String get undo => 'Rückgängig';

  @override
  String get favoritesEmptyTitle => 'Noch keine Favoriten';

  @override
  String get favoritesEmptyHelp =>
      'Tippe auf das Herz bei einem Titel, dann findest du ihn hier.';

  @override
  String get openAllTracks => 'Alle Titel öffnen';

  @override
  String get newPlaylist => 'Neue Playlist';

  @override
  String get playlistName => 'Name der Playlist';

  @override
  String get create => 'Erstellen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get rename => 'Umbenennen';

  @override
  String get noPlaylists => 'Keine Playlists. Erstelle eine.';

  @override
  String get addToPlaylist => 'Zu Playlist hinzufügen…';

  @override
  String addedToPlaylist(String name) {
    return 'Zu „$name“ hinzugefügt';
  }

  @override
  String get addToQueue => 'Zur Warteschlange hinzufügen';

  @override
  String get addedToQueue => 'Zur Warteschlange hinzugefügt';

  @override
  String get favorite => 'Favorit';

  @override
  String get removeFromFavorites => 'Aus Favoriten entfernen';

  @override
  String get removeFromList => 'Entfernen';

  @override
  String get editInfo => 'Daten bearbeiten';

  @override
  String get details => 'Details';

  @override
  String get showInFolder => 'Im Ordner anzeigen';

  @override
  String get detailPath => 'Pfad';

  @override
  String get detailFormat => 'Format';

  @override
  String get detailSize => 'Größe';

  @override
  String get detailDuration => 'Dauer';

  @override
  String get detailAdded => 'Hinzugefügt am';

  @override
  String get detailPlays => 'Wiedergaben';

  @override
  String get close => 'Schließen';

  @override
  String get fieldTitle => 'Titel';

  @override
  String get fieldArtist => 'Künstler';

  @override
  String get fieldAlbum => 'Album';

  @override
  String get fieldAlbumArtist => 'Albumkünstler';

  @override
  String get fieldYear => 'Jahr';

  @override
  String get fieldTrackNumber => 'Titelnummer';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get restoreFromFile => 'Aus Datei-Tags wiederherstellen';

  @override
  String get titleRequired => 'Der Titel darf nicht leer sein';

  @override
  String get settingsTheme => 'Design';

  @override
  String get themeNotte => 'Violette Nacht';

  @override
  String get themeOled => 'Reines Schwarz';

  @override
  String get settingsTextSize => 'Textgröße';

  @override
  String get textSmall => 'Klein';

  @override
  String get textNormal => 'Normal';

  @override
  String get textLarge => 'Groß';

  @override
  String get settingsCompact => 'Engere Listen';

  @override
  String get settingsReducedMotion => 'Animationen reduzieren';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get rescanNow => 'Nach neuen Titeln suchen';

  @override
  String get coverCacheCleared => 'Cover-Cache geleert';

  @override
  String get settingsOnline => 'Online';

  @override
  String get settingsPageAppearance => 'Darstellung';

  @override
  String get settingsPagePlayback => 'Wiedergabe';

  @override
  String get settingsPageLibrary => 'Bibliothek';

  @override
  String get settingsPageOnline => 'Online und Downloads';

  @override
  String get settingsPageNetwork => 'Netzwerk und Geräte';

  @override
  String get settingsPageBackup => 'Backup';

  @override
  String get settingsPageAdvanced => 'Info und Hilfe';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders Ordner',
      one: '1 Ordner',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks Titel',
      one: '1 Titel',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String summaryTrusted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geräte',
      one: '1 Gerät',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'gleiche Lautstärke';

  @override
  String get summaryBackup => 'Bibliothek exportieren und wiederherstellen';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Wiedergabe öffnen';

  @override
  String get autoEnrich => 'Neue Titel automatisch ergänzen';

  @override
  String get autoEnrichHint =>
      'Metadaten und Cover für neue Titel online suchen';

  @override
  String get autoLyrics => 'Automatische Songtexte';

  @override
  String get autoLyricsHint => 'Songtexte von LRCLIB für neue Titel laden';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get licenses => 'Lizenzen';

  @override
  String get aboutLicenseGpl => 'Lizenz: GNU GPLv3';

  @override
  String get removeFromLibrary => 'Aus Bibliothek entfernen';

  @override
  String get ignore => 'Ignorieren';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String scanFailed(String error) {
    return 'Scan fehlgeschlagen: $error';
  }

  @override
  String playbackError(String reason, String title) {
    return '„$title“ kann nicht abgespielt werden: $reason';
  }

  @override
  String get reasonFileMissing => 'Datei nicht gefunden';

  @override
  String get reasonUnplayable => 'Datei nicht abspielbar';

  @override
  String get reasonNotInLibrary => 'Titel nicht in der Bibliothek';

  @override
  String get reasonOnlineUnavailable => 'Online-Titel nicht verfügbar';

  @override
  String get reasonEpisodeUnavailable =>
      'Folge nicht verfügbar, prüfe die Verbindung';

  @override
  String get reasonAgeRestricted =>
      'altersbeschränkt, keine Audiospur gefunden';

  @override
  String get searchWeb => 'Infos im Web suchen';

  @override
  String get enrichPreviewTitle => 'Vorschau der Informationen';

  @override
  String get apply => 'Anwenden';

  @override
  String get nothingFound => 'Nichts gefunden';

  @override
  String get userEditedLocked => 'Von dir bearbeitet: wird nicht überschrieben';

  @override
  String get fieldCover => 'Cover';

  @override
  String get fieldLyrics => 'Songtext';

  @override
  String get fieldCuriosity => 'Wissenswertes';

  @override
  String get enrichAlbum => 'Album anreichern';

  @override
  String get enrichLibrary => 'Daten aller Titel ergänzen';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated aktualisiert, $notFound nicht gefunden';
  }

  @override
  String get enrichBusy => 'Eine Anreicherung läuft bereits';

  @override
  String get enrichNothingToDo =>
      'Nichts zu ergänzen: keinem Titel fehlt etwas';

  @override
  String get serviceUnavailable =>
      'Dienst nicht verfügbar, später erneut versuchen';

  @override
  String get lyrics => 'Songtext';

  @override
  String get searchLyrics => 'Songtext suchen';

  @override
  String get noLyrics => 'Kein Songtext verfügbar';

  @override
  String get lyricsNotFound => 'Songtext nicht gefunden';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get sourceWikipedia => 'Quelle: Wikipedia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Suchen oder Link einfügen';

  @override
  String get ytDownload => 'Herunterladen';

  @override
  String get listenAction => 'Anhören';

  @override
  String get ytAlreadyInLibrary => 'Bereits in der Bibliothek';

  @override
  String get ytNoResults => 'Keine Ergebnisse';

  @override
  String get ytDownloading => 'Wird heruntergeladen';

  @override
  String get ytErrUnavailable => 'Video nicht verfügbar (Alter/Region/privat)';

  @override
  String get ytErrNetwork => 'Netzwerk nicht verfügbar';

  @override
  String get ytErrChanged =>
      'YouTube hat etwas geändert: App oder Paket aktualisieren';

  @override
  String get ytNoFolder => 'Füge zuerst einen Musikordner hinzu';

  @override
  String get ytLegal =>
      'Nur für den persönlichen Gebrauch. Urheberrecht sowie die Bedingungen von YouTube beachten.';

  @override
  String get useDefaultFolder => 'Musikordner des Geräts verwenden';

  @override
  String get ytErrToolMissing =>
      'yt-dlp nicht gefunden: installieren (pip install -U yt-dlp) und erneut versuchen';

  @override
  String get ytErrRateLimited =>
      'YouTube verlangt eine Pause: versuche es in einigen Minuten erneut';

  @override
  String get playlistChangeCover => 'Cover ändern';

  @override
  String get playlistRemoveCover => 'Cover entfernen';

  @override
  String get coverTooLarge => 'Bild zu groß (max. 4 MB)';

  @override
  String get addSongs => 'Titel hinzufügen';

  @override
  String addNSongs(int count) {
    return 'Hinzufügen ($count)';
  }

  @override
  String get allSongsInPlaylist => 'Alle Titel sind bereits in der Playlist';

  @override
  String get shareTitle => 'Manuell verbinden';

  @override
  String get shareAll => 'Ganze Bibliothek';

  @override
  String get sharePick => 'Titel wählen';

  @override
  String get shareStart => 'Freigabe starten';

  @override
  String get shareStop => 'Stopp';

  @override
  String get shareActive => 'Freigabe aktiv';

  @override
  String get shareAddress => 'Adresse';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Verbinden';

  @override
  String shareDownloadSelected(int count) {
    return 'Auswahl herunterladen ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Titel $done von $total';
  }

  @override
  String shareDone(int count) {
    return '$count Titel empfangen';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Verbunden mit $name';
  }

  @override
  String get shareErrUnreachable =>
      'Gerät nicht erreichbar: Adresse und WLAN prüfen';

  @override
  String get shareErrPin => 'Falsche PIN';

  @override
  String get shareErrBlocked =>
      'Zu viele Versuche: in einer Minute erneut versuchen';

  @override
  String get shareErrNotCodecore => 'Kein FreeKmusic-Gerät';

  @override
  String get shareErrFailed =>
      'Übertragung fehlgeschlagen. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get shareNoNetwork => 'Kein lokales Netzwerk gefunden';

  @override
  String get shareFirewall =>
      'Windows fragt beim ersten Mal ggf. nach der Firewall-Freigabe.';

  @override
  String get shareHint =>
      'Hier starten, dann Adresse und PIN am anderen Gerät eingeben. Gleiches WLAN.';

  @override
  String get shareAction => 'Teilen';

  @override
  String get shareCopied => 'Text in die Zwischenablage kopiert';

  @override
  String get sendToDeviceMenu => 'An ein Gerät senden';

  @override
  String get shareDeviceName => 'Gerätename';

  @override
  String get sleepTimer => 'Schlaftimer';

  @override
  String sleepMinutes(int count) {
    return '$count Minuten';
  }

  @override
  String get sleepEndOfTrack => 'Am Ende des Titels';

  @override
  String get sleepCancel => 'Timer abbrechen';

  @override
  String get pause => 'Pause';

  @override
  String get nextTrack => 'Nächster Titel';

  @override
  String get previousTrack => 'Vorheriger Titel';

  @override
  String get repeat => 'Wiederholen';

  @override
  String get repeatModeOff => 'Wiederholen: aus';

  @override
  String get repeatModeAll => 'Wiederholen: alle';

  @override
  String get repeatModeOne => 'Wiederholen: Titel';

  @override
  String get back => 'Zurück';

  @override
  String get seekPosition => 'Position im Titel';

  @override
  String get normalizeVolume => 'Gleiche Lautstärke für alle Titel';

  @override
  String get normalizeVolumeHint => 'Gleicht lauter aufgenommene Titel an';

  @override
  String get searchingDevices => 'Suche nach Geräten im Netzwerk…';

  @override
  String get noDevicesHint =>
      'Kein Gerät gefunden. Öffne die App auf dem anderen Gerät im selben Netzwerk und aktiviere dort „Aus dem lokalen Netzwerk empfangen“.';

  @override
  String sendToDevice(String name) {
    return 'An $name senden';
  }

  @override
  String offerSent(String name) {
    return 'Anfrage an $name gesendet';
  }

  @override
  String get offerChooseFirst => 'Wähle zuerst die zu sendenden Titel';

  @override
  String get sentRequests => 'Gesendete Anfragen';

  @override
  String get receivedRequests => 'Empfangene Anfragen';

  @override
  String get offerPending => 'Warte auf Antwort';

  @override
  String get offerAccepted => 'Akzeptiert';

  @override
  String get offerDeclined => 'Abgelehnt';

  @override
  String get offerCancelled => 'Abgebrochen';

  @override
  String get offerExpired => 'Abgelaufen';

  @override
  String get offerDone => 'Abgeschlossen';

  @override
  String get offerFailed => 'Fehlgeschlagen';

  @override
  String incomingTitle(String name) {
    return '$name möchte dir Titel senden';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count Titel, $size MB';
  }

  @override
  String get accept => 'Annehmen';

  @override
  String get decline => 'Ablehnen';

  @override
  String receivingProgress(int done, int total) {
    return 'Empfang $done/$total';
  }

  @override
  String get receiveFromLan => 'Aus dem lokalen Netzwerk empfangen';

  @override
  String get receiveFromLanHint =>
      'Macht das Gerät sichtbar und empfängt Anfragen auch im Hintergrund. Unter Android erscheint eine feste Benachrichtigung zum Ausschalten';

  @override
  String get receiveServiceTitle => 'FreeKmusic ist im Netzwerk sichtbar';

  @override
  String get receiveServiceText =>
      'Bereit, Titel von Geräten in der Nähe zu empfangen';

  @override
  String get receiveServiceDisable => 'Ausschalten';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'Warte, bis $name annimmt…';
  }

  @override
  String jamDeclined(String name) {
    return '$name hat die Jam abgelehnt';
  }

  @override
  String jamBusy(String name) {
    return '$name hat bereits eine Jam';
  }

  @override
  String get jamUnreachable => 'Gerät nicht erreichbar';

  @override
  String jamIncomingTitle(String name) {
    return '$name möchte eine Jam starten';
  }

  @override
  String get jamIncomingBody =>
      'Gemeinsam aus einer geteilten Warteschlange hören.';

  @override
  String get jamQueue => 'Gemeinsame Warteschlange';

  @override
  String get jamModeHost => 'Warteschlange des Hosts';

  @override
  String get jamModeTogether => 'Gemeinsam';

  @override
  String get jamModeGuestHint => 'Der Host wählt den Warteschlangenmodus';

  @override
  String get jamSuggested => 'Vorgeschlagen';

  @override
  String get jamEmpty => 'Reihe Titel aus der Bibliothek oder der Suche ein';

  @override
  String jamOnlineFailed(String title) {
    return '„$title“ konnte nicht zur Jam hinzugefügt werden';
  }

  @override
  String jamAddedBy(String name) {
    return 'hinzugefügt von $name';
  }

  @override
  String get jamJumpHere => 'Hier abspielen';

  @override
  String get jamYou => 'dir';

  @override
  String get jamGuest => 'Gast';

  @override
  String get jamAddToJam => 'Zur Jam hinzufügen';

  @override
  String jamAdded(int count) {
    return 'Zur Jam hinzugefügt: $count';
  }

  @override
  String get jamOutput => 'Audioausgabe';

  @override
  String get jamOutputHere => 'Dieses Gerät';

  @override
  String get jamEnd => 'Jam beenden';

  @override
  String get jamLeave => 'Jam verlassen';

  @override
  String get jamEnded => 'Die Jam ist beendet';

  @override
  String get jamLost => 'Verbindung verloren';

  @override
  String get jamNothingPlaying => 'Nichts läuft';

  @override
  String get jamUnavailable => 'Nicht verfügbar';

  @override
  String get jamPlaying => 'Jam ist aktiv';

  @override
  String get jamOpen => 'Jam öffnen';

  @override
  String jamSynced(int ms) {
    return 'Synchron, Abweichung $ms ms';
  }

  @override
  String get jamSyncing => 'Ton wird abgeglichen…';

  @override
  String get renamePlaylist => 'Playlist umbenennen';

  @override
  String get confirmRemoveFolderTitle => 'Ordner entfernen?';

  @override
  String get confirmClearCoversTitle => 'Cover-Cache leeren?';

  @override
  String get confirmClearCoversBody =>
      'Die Cover werden beim nächsten Scan neu erstellt.';

  @override
  String get confirmRestoreTitle => 'Aus den Datei-Tags wiederherstellen?';

  @override
  String get confirmRestoreBody =>
      'Deine Änderungen an diesem Titel werden durch die Daten der Datei ersetzt.';

  @override
  String get removedFromPlaylist => 'Aus der Playlist entfernt';

  @override
  String get removedFromQueue => 'Aus der Warteschlange entfernt';

  @override
  String get ytSearchPrompt => 'Titel suchen oder Link einfügen';

  @override
  String get loadFailed =>
      'Die Daten konnten nicht geladen werden. Versuche es erneut.';

  @override
  String get artistLoadingSongs => 'Titel werden geladen…';

  @override
  String get artistTopMissing => 'Top-Titel nicht verfügbar';

  @override
  String get navHome => 'Start';

  @override
  String get navSearch => 'Suche';

  @override
  String get devicesTitle => 'Geräte';

  @override
  String get devicesJamActive => 'Aktive Jam';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n Personen',
      one: 'Jam, 1 Person',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Aus dem lokalen Netzwerk empfangen';

  @override
  String get devicesVisibleHint =>
      'Um Titel zu empfangen oder eine Jam zu starten, müssen andere Geräte dich im Netzwerk sehen.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Senden';

  @override
  String get devicesMore => 'IP, PIN und Empfang';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'Wiedergabe von';

  @override
  String get playContextSearch => 'Suche';

  @override
  String get allTracks => 'Alle Titel';

  @override
  String get trackInfo => 'Details';

  @override
  String get searchCuriosity => 'Wissenswertes suchen';

  @override
  String get copyLink => 'Link kopieren';

  @override
  String get moreActions => 'Weitere Aktionen';

  @override
  String get sleepChipEnd => 'Titelende';

  @override
  String get yourLibrary => 'Deine Bibliothek';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Playlist mit $n Titel',
      one: 'Playlist mit 1 Titel',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Zuletzt gehört';

  @override
  String get sortAddedRecently => 'Zuletzt hinzugefügt';

  @override
  String get sortTitleAToZ => 'Titel A–Z';

  @override
  String get sortMostPlayed => 'Am häufigsten gespielt';

  @override
  String get sortTrackCount => 'Anzahl der Titel';

  @override
  String get sortAscending => 'Aufsteigend';

  @override
  String get sortDescending => 'Absteigend';

  @override
  String get viewAsGrid => 'Als Raster anzeigen';

  @override
  String get viewAsList => 'Als Liste anzeigen';

  @override
  String get kindAlbum => 'Album';

  @override
  String get kindArtist => 'Künstler';

  @override
  String get kindPlaylist => 'Playlist';

  @override
  String discN(int n) {
    return 'Disc $n';
  }

  @override
  String durationMinutes(int n) {
    return '$n Min.';
  }

  @override
  String tracksAndDuration(String tracks, String duration) {
    return '$tracks, $duration';
  }

  @override
  String get mostPlayed => 'Meistgespielt';

  @override
  String get albumsSection => 'Alben';

  @override
  String get editOrder => 'Reihenfolge ändern';

  @override
  String get finishEditing => 'Fertig';

  @override
  String get removeFromPlaylistAction => 'Aus Playlist entfernen';

  @override
  String get noTracksInPlaylist => 'Diese Playlist ist leer';

  @override
  String get greetingMorning => 'Guten Morgen';

  @override
  String get greetingAfternoon => 'Guten Tag';

  @override
  String get greetingEvening => 'Guten Abend';

  @override
  String get resumeAreaTrack => 'Titel';

  @override
  String get homeResume => 'Weiterhören';

  @override
  String get homeTopTracks => 'Meistgespielt';

  @override
  String get homeRediscover => 'Wiederentdecken';

  @override
  String get homeShuffleAll => 'Alles zufällig';

  @override
  String homeShuffleAllSub(String tracks, String hours) {
    return '$tracks, $hours';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden',
      one: '1 Stunde',
      zero: 'weniger als eine Stunde',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Neu hinzugefügt';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Titel $n von $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source: Titel $n von $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count Min.',
      one: 'noch 1 Min.',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Kürzlich hinzugefügte Titel anzeigen';

  @override
  String get showAll => 'Alle';

  @override
  String get recentSearches => 'Letzte Suchen';

  @override
  String get genresTitle => 'Genres';

  @override
  String get gotIt => 'Verstanden';

  @override
  String get searchEmptyLibrary => 'Keine Ergebnisse in der Bibliothek';

  @override
  String get ytInfoTooltip => 'Hinweis zur Nutzung';

  @override
  String removeRecentSearch(String query) {
    return '„$query“ aus letzten Suchen entfernen';
  }

  @override
  String get groupGoTo => 'Gehe zu';

  @override
  String get goToAlbum => 'Zum Album';

  @override
  String get goToArtist => 'Zum Künstler';

  @override
  String get groupQueue => 'Warteschlange';

  @override
  String get groupCollection => 'Sammlung';

  @override
  String get groupEdit => 'Bearbeiten';

  @override
  String get groupOther => 'Mehr';

  @override
  String get queueNowPlaying => 'Wiedergabe';

  @override
  String get queueNext => 'Als Nächstes';

  @override
  String get queueClear => 'Leeren';

  @override
  String get queueCleared => 'Warteschlange geleert';

  @override
  String get jamHostTag => 'Host';

  @override
  String get jamSeekInvalid => 'Ungültige Position für diesen Titel';

  @override
  String get jamEndConfirmTitle => 'Die Jam für alle beenden?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Die $n Gäste werden getrennt und die gemeinsame Warteschlange wird geschlossen.',
      one: 'Der Gast wird getrennt und die gemeinsame Warteschlange geschlossen.',
      zero: 'Die gemeinsame Warteschlange wird geschlossen.',
    );
    return '$_temp0';
  }

  @override
  String get jamEndConfirmAction => 'Beenden';

  @override
  String jamParticipantsLabel(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Teilnehmer: $names',
      one: '1 Teilnehmer: $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'Keine Jam aktiv';

  @override
  String get activityTitle => 'Aktivität';

  @override
  String activityScan(int done, int total) {
    return 'Scan: $done von $total';
  }

  @override
  String get activityScanIdle => 'Scan läuft';

  @override
  String activityEnrich(int done, int total) {
    return 'Anreichern: $done von $total';
  }

  @override
  String activityDownload(String title) {
    return 'Download, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Senden an $name, $n Titel';
  }

  @override
  String get activityNone => 'Keine Aktivität';

  @override
  String get importPhaseSearching => 'Wird gesucht…';

  @override
  String importPhaseDownloading(int percent) {
    return 'Download $percent %';
  }

  @override
  String get importPhaseRetry => 'Neuer Versuch in Kürze';

  @override
  String get importPhaseEnriching => 'Wird angereichert…';

  @override
  String get importPhaseDownloadStart => 'Download…';

  @override
  String get importFilterAll => 'Alle';

  @override
  String get importFilterActive => 'Laufend';

  @override
  String get importFilterProblems => 'Zu prüfen';

  @override
  String get importFilterDone => 'Fertig';

  @override
  String get importRowsNone => 'Hier keine Titel';

  @override
  String get activityLog => 'Protokoll';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
      zero: 'Leer',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Noch nichts zu zeigen';

  @override
  String logImport(String name) {
    return 'Import «$name»';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done von $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'YouTube bittet um eine Pause: weiter um $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'Kein Netz: neuer Versuch um $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Import „$name“ pausiert';
  }

  @override
  String get downloadsNotificationTitle => 'Downloads laufen';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n Aktivitäten laufen';
  }

  @override
  String get removeAll => 'Alle entfernen';

  @override
  String get csvImportMenu => 'Aus Exportify importieren (CSV)';

  @override
  String get csvImportIntroTitle => 'Playlist importieren';

  @override
  String get csvImportStep2 =>
      'Tippe auf „Get Started“ und melde dich mit deinem Spotify-Konto an.';

  @override
  String get csvImportNote =>
      'FreeKmusic sucht die Titel in deiner Bibliothek und lädt die übrigen von YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Es werden nur Titel verknüpft, die bereits in deiner Bibliothek sind.';

  @override
  String get csvImportCopy => 'Adresse kopieren';

  @override
  String get csvImportCopied => 'Adresse kopiert';

  @override
  String get csvImportPick => 'Datei wählen';

  @override
  String get csvImportNotExportify =>
      'Format nicht erkannt. Wähle ein CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) oder eine M3U/M3U8/XSPF-Playlist.';

  @override
  String get csvImportReadFailed => 'Die Datei konnte nicht gelesen werden.';

  @override
  String get csvImportPreviewTitle => 'Playlist importieren';

  @override
  String get csvImportName => 'Name der Playlist';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total Titel, $known schon in der Bibliothek, $todo herunterzuladen';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n Zeilen ignoriert (Podcasts oder lokale Dateien)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Geschätzte Dauer: etwa $minutes Min.';
  }

  @override
  String get csvImportExists =>
      'Eine Playlist mit diesem Namen existiert bereits';

  @override
  String get csvImportUpdate => 'Bestehende aktualisieren (nur neue Titel)';

  @override
  String get csvImportNew => 'Neue Playlist anlegen';

  @override
  String get csvImportGo => 'Importieren';

  @override
  String get csvImportStarted => 'Import gestartet: in der Aktivität verfolgen';

  @override
  String activityImport(String name, int done, int total) {
    return 'Import „$name“: $done von $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Import „$name“: pausiert, $done von $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing nicht gefunden',
      one: '1 nicht gefunden',
    );
    return 'Import: $done von $total, $review zu prüfen, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing nicht gefunden',
      one: '1 nicht gefunden',
    );
    return 'Import pausiert: $done von $total, $review zu prüfen, $_temp0';
  }

  @override
  String get csvImportReview => 'Prüfen';

  @override
  String get csvImportResume => 'Fortsetzen';

  @override
  String get csvImportPause => 'Pausieren';

  @override
  String get csvImportCancelTitle => 'Import abbrechen?';

  @override
  String get csvImportCancelBody =>
      'Bereits geladene Titel bleiben in der Playlist.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added hinzugefügt',
      one: '1 hinzugefügt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing nicht gefunden',
      one: '1 nicht gefunden',
    );
    return 'Import abgeschlossen: $_temp0, $review zu prüfen, $_temp1';
  }

  @override
  String get csvImportFailing =>
      'Zu viele Fehler hintereinander: Import pausiert';

  @override
  String get csvImportReviewTitle => 'Zu klären';

  @override
  String get csvImportRetryAll => 'Alle wiederholen';

  @override
  String get csvImportSkip => 'Überspringen';

  @override
  String get csvImportManual => 'Manuell suchen';

  @override
  String get csvImportNothing => 'Nichts zu prüfen.';

  @override
  String get csvImportDownload => 'Herunterladen';

  @override
  String get csvImportCancelGo => 'Import abbrechen';

  @override
  String get exportLog => 'Diagnose exportieren';

  @override
  String get exportLogHint =>
      'Textdatei ohne persönliche Pfade, Netzwerkadressen oder PINs';

  @override
  String get exportLogDebugOnly =>
      'Nur in der installierten Version (im Debug-Modus wird die Diagnosedatei nicht geschrieben)';

  @override
  String get exportLogNone => 'Es gibt noch keine Diagnose zum Exportieren';

  @override
  String get exportLogSaved => 'Diagnose gespeichert';

  @override
  String get exportLogFailed => 'Die Diagnose konnte nicht gespeichert werden';

  @override
  String get exportPlaylist => 'Exportieren…';

  @override
  String get exportPlaylistTitle => 'Playlist exportieren';

  @override
  String get exportRelativePaths => 'Relative Pfade';

  @override
  String get exportRelativeHint =>
      'Relativ zum gemeinsamen Ordner aller Titel: Datei dort speichern';

  @override
  String get exportAction => 'Exportieren';

  @override
  String get exportSaved => 'Playlist exportiert';

  @override
  String get exportEmpty => 'Die Playlist ist leer';

  @override
  String get exportFailed =>
      'Playlist konnte nicht exportiert werden. Versuche es erneut.';

  @override
  String get ytErrToolOutdated =>
      'yt-dlp ist zu alt: aktualisiere es (Einstellungen, Online und Downloads, Downloads von YouTube, Aktualisieren) und versuche es erneut';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'yt-dlp $version ist zu alt: Downloads funktionieren möglicherweise nicht';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp nicht gefunden';

  @override
  String get ytDlpUpdate => 'Aktualisieren';

  @override
  String ytDlpUpdating(int percent) {
    return 'Aktualisierung… $percent%';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Auf Version $version aktualisiert';
  }

  @override
  String get ytDlpTooOld => 'Zu alt: Aktualisieren tippen';

  @override
  String get ytDlpUpdateErrNetwork =>
      'Aktualisierung fehlgeschlagen: Netzwerk nicht erreichbar';

  @override
  String get ytDlpUpdateErrHash =>
      'Aktualisierung abgebrochen: Die heruntergeladene Datei hat die Integritätsprüfung nicht bestanden';

  @override
  String get ytDlpUpdateErrOther =>
      'Aktualisierung fehlgeschlagen (siehe Diagnosedatei)';

  @override
  String get downloadParallel => 'Gleichzeitige Downloads';

  @override
  String get downloadParallelHint =>
      'Mehr gleichzeitig ist schneller, aber YouTube kann bremsen';

  @override
  String get downloadRateLimit => 'Geschwindigkeitslimit';

  @override
  String get downloadRateNone => 'Keins';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Suchcache leeren';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gespeicherte Suchen',
      one: '1 gespeicherte Suche',
      zero: 'Leer',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Cache geleert';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Andere Länge: $found statt $wanted';
  }

  @override
  String get csvImportKeep => 'Diesen behalten';

  @override
  String get csvImportTooBig =>
      'Die Datei ist zu groß für eine Playlist (höchstens 5 MB und 10.000 Titel)';

  @override
  String get csvImportPlanned => 'Treffer bereit: prüfen und herunterladen';

  @override
  String get csvImportLinkOnly => 'Nur verknüpfen (keine Downloads)';

  @override
  String get csvImportLinkOnlyHint =>
      'Erstellt die Playlist nur aus dem, was du schon hast';

  @override
  String get csvImportPlanFirst => 'Vor dem Download prüfen';

  @override
  String get csvImportPlanFirstHint =>
      'Sucht alles, dann wählst du, was geladen wird';

  @override
  String get csvImportPlanTitle => 'Treffer';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel laden',
      one: '1 Titel laden',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'bereits geladen';

  @override
  String get csvImportPlanEmpty => 'Nichts herunterzuladen';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel zum Laden',
      one: '1 Titel zum Laden',
    );
    return 'Treffer bereit: $_temp0';
  }

  @override
  String get settingsAdvanced => 'Erweitert';

  @override
  String get importSureThreshold => 'Import: wann ohne Nachfrage vertrauen';

  @override
  String get importSureThresholdHint =>
      'Über dieser Punktzahl wird ein importierter Titel ohne Rückfrage geladen';

  @override
  String get importReviewThreshold => 'Import: wann nach Bestätigung fragen';

  @override
  String get importReviewThresholdHint =>
      'Zwischen dieser und der sicheren Punktzahl landet der Titel in «Zu prüfen», darunter in «Nicht gefunden»';

  @override
  String get importThresholdsReset => 'Standardwerte für den Import';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Geschätzte Zeit: etwa $hours Std. $minutes Min.';
  }

  @override
  String csvImportBlocks(int size) {
    return 'In Blöcken zu $size importieren';
  }

  @override
  String csvImportBigWarning(int n) {
    return '$n Titel zum Laden: das dauert Stunden. In Blöcken, einer nach dem anderen, bleibt die Reihenfolge richtig und du kannst zwischen den Blöcken anhalten.';
  }

  @override
  String get etaLessThanMinute => 'unter 1 Min.';

  @override
  String etaMinutes(int minutes) {
    return 'etwa $minutes Min.';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'etwa $hours Std. $minutes Min.';
  }

  @override
  String get csvImportOwnFolder => 'Ordner für diese Playlist';

  @override
  String get csvImportOwnFolderHint =>
      'Speichert die Downloads in einem Unterordner mit dem Namen der Playlist';

  @override
  String get csvImportNumberFiles => 'Dateien nummerieren';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Interpret - Titel: der Ordner spielt auch außerhalb von FreeKmusic in der richtigen Reihenfolge';

  @override
  String get csvImportFetchCovers => 'Cover suchen';

  @override
  String get csvImportFetchCoversHint =>
      'Sucht nach jedem Download das Albumcover bei iTunes (Album und Interpret aus der Datei)';

  @override
  String get csvImportExport => 'Ergebnis exportieren';

  @override
  String get csvImportExported => 'Ergebnis gespeichert';

  @override
  String get csvOutHeaderRow => 'Zeile';

  @override
  String get csvOutHeaderTitle => 'Titel';

  @override
  String get csvOutHeaderArtists => 'Interpreten';

  @override
  String get csvOutHeaderAlbum => 'Album';

  @override
  String get csvOutHeaderDuration => 'Dauer (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Ergebnis';

  @override
  String get csvOutHeaderNote => 'Grund';

  @override
  String get csvOutHeaderVideo => 'Gewähltes Video';

  @override
  String get csvOutHeaderScore => 'Punktzahl';

  @override
  String get importStatusPending => 'Zu suchen';

  @override
  String get importStatusQueued => 'In Warteschlange';

  @override
  String get importStatusDownloaded => 'Geladen';

  @override
  String get importStatusLinked => 'Schon in der Bibliothek';

  @override
  String get importStatusReview => 'Zu prüfen';

  @override
  String get importStatusNotFound => 'Nicht gefunden';

  @override
  String get importStatusFailed => 'Fehler';

  @override
  String get importStatusSkipped => 'Übersprungen';

  @override
  String get importStatusPlanned => 'Geplant';

  @override
  String get importStatusRemoved => 'Aus der Quelle entfernt';

  @override
  String get importNoteNoResults => 'Keine Ergebnisse';

  @override
  String get importNoteLowScore => 'Treffer nicht sicher genug';

  @override
  String get importNoteLinkOnly => 'Nur verknüpfen: nicht gesucht';

  @override
  String get importNoteYoutubeOff => 'Downloads sind aus';

  @override
  String get importNoteDownloadFailed => 'Download fehlgeschlagen';

  @override
  String get importNoteLengthOff => 'Länge weicht von der Datei ab';

  @override
  String get importNoteUnchanged => 'Schon in der Playlist';

  @override
  String get csvImportSync => 'Synchronisieren';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added neu, $removed aus der Playlist entfernt (Dateien bleiben)';
  }

  @override
  String get csvImportSyncChecking => 'Unterschiede werden geprüft…';

  @override
  String get playbackSpeed => 'Wiedergabegeschwindigkeit';

  @override
  String get playbackSpeedHint =>
      'Die Tonhöhe bleibt original. Der Einschlaf-Timer zählt echte Zeit, nicht die des Titels.';

  @override
  String resumeFrom(String time) {
    return 'weiter bei $time';
  }

  @override
  String get restartFromBeginning => 'Von vorn beginnen';

  @override
  String get previewTrack => '20-s-Vorschau';

  @override
  String get equalizer => 'Equalizer';

  @override
  String get eqOutputSpeaker => 'Lautsprecher';

  @override
  String get eqOutputHeadphones => 'Kopfhörer';

  @override
  String get eqHint =>
      'Jeder Ausgang merkt sich seine Kurve: sie wechselt von selbst, wenn du Kopfhörer anschließt.';

  @override
  String get eqPresetFlat => 'Flach';

  @override
  String get eqPresetBass => 'Bass';

  @override
  String get eqPresetVoice => 'Stimme';

  @override
  String get eqPresetTreble => 'Höhen';

  @override
  String get eqPresetCustom => 'Eigene';

  @override
  String get eqReset => 'Zurücksetzen';

  @override
  String get eqWaiting =>
      'Die Bänder erscheinen, sobald der erste Titel läuft.';

  @override
  String get eqUnavailable =>
      'Der Equalizer ist auf diesem Gerät nicht verfügbar.';

  @override
  String get transitionMode => 'Zwischen zwei Titeln';

  @override
  String get transitionNormal => 'Normal';

  @override
  String get transitionGapless => 'Lückenlos';

  @override
  String get transitionCrossfade => 'Überblenden';

  @override
  String get transitionHint =>
      'Lückenlos funktioniert am besten mit Titeln im selben Format (zum Beispiel alle FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Dauer der Überblendung: $seconds s';
  }

  @override
  String get crossfadePlainInAlbum =>
      'Innerhalb eines Albums nicht überblenden';

  @override
  String get crossfadePlainInAlbumHint =>
      'Innerhalb eines Albums folgen die Titel lückenlos aufeinander, ohne sich zu überlagern.';

  @override
  String get selectedRow => 'Ausgewählt';

  @override
  String selectedRowAt(int position) {
    return 'Ausgewählt, Nummer $position';
  }

  @override
  String get curiositySong => 'Zum Lied';

  @override
  String get curiosityArtist => 'Zum Künstler';

  @override
  String get showMore => 'Mehr anzeigen';

  @override
  String get showLess => 'Weniger anzeigen';

  @override
  String get curiosityNoSong => 'Keine Seite zu diesem Lied';

  @override
  String get curiosityNoArtist => 'Keine Seite zum Künstler';

  @override
  String get themeNew => 'Eigenes Design erstellen';

  @override
  String get themeEdit => 'Bearbeiten';

  @override
  String get themeDuplicate => 'Duplizieren';

  @override
  String get themeDelete => 'Löschen';

  @override
  String get themeExport => 'Exportieren';

  @override
  String get themeImport => 'Design importieren';

  @override
  String get themeName => 'Name des Designs';

  @override
  String get themeBase => 'Ausgehend von';

  @override
  String get themeModeSimple => 'Einfach';

  @override
  String get themeModeAdvanced => 'Erweitert';

  @override
  String get themeSave => 'Speichern';

  @override
  String get themeEditorTitle => 'Eigenes Design';

  @override
  String get themeDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get themeDiscardBody =>
      'Die Änderungen an diesem Design wurden nicht gespeichert.';

  @override
  String get themeDiscard => 'Verwerfen';

  @override
  String get smartDiscardBody =>
      'Die Änderungen an dieser Playlist wurden nicht gespeichert.';

  @override
  String get themePreview => 'Vorschau';

  @override
  String get themeResetColor => 'Farbe zurücksetzen';

  @override
  String get themeContrastTitle => 'Lesbarkeit';

  @override
  String get themeContrastLow => 'Schwer lesbar';

  @override
  String get themeContrastOk => 'Lesbar';

  @override
  String get themeFix => 'Korrigieren';

  @override
  String get themeSaved => 'Design gespeichert';

  @override
  String get themeLimit => 'Du hast schon 20 Designs: lösche eines';

  @override
  String get themeImported => 'Design importiert';

  @override
  String get themeImportFailed => 'Die Datei ist kein gültiges Design';

  @override
  String get themeDeleted => 'Design gelöscht';

  @override
  String get tokenBg => 'Hintergrund';

  @override
  String get tokenSurface1 => 'Fläche 1';

  @override
  String get tokenSurface2 => 'Fläche 2';

  @override
  String get tokenSurface3 => 'Fläche 3';

  @override
  String get tokenAccent => 'Akzent';

  @override
  String get tokenAccentSoft => 'Heller Akzent';

  @override
  String get tokenOnAccent => 'Text auf Akzent';

  @override
  String get tokenText => 'Text';

  @override
  String get tokenTextMuted => 'Sekundärer Text';

  @override
  String get tokenTextFaint => 'Blasser Text';

  @override
  String get tokenHero => 'Player-Hintergrund';

  @override
  String get tokenError => 'Fehler';

  @override
  String get pickerHue => 'Farbton';

  @override
  String get pickerSv => 'Sättigung und Helligkeit';

  @override
  String get pickerAlpha => 'Transparenz';

  @override
  String get pickerHex => 'Farbcode';

  @override
  String get pickerInvalid => 'Ungültiger Code';

  @override
  String get pickerRecent => 'Zuletzt verwendet';

  @override
  String get contrastTextBg => 'Text auf Hintergrund';

  @override
  String get contrastMutedSurface => 'Sekundärer Text auf Fläche';

  @override
  String get contrastOnAccent => 'Text auf Akzent';

  @override
  String get contrastAccentBg => 'Akzent auf Hintergrund';

  @override
  String get contrastDangerSurface => 'Gefahr auf Fläche';

  @override
  String get themeBackground => 'Seitenhintergrund';

  @override
  String get bgSolid => 'Einfarbig';

  @override
  String get bgGradient => 'Farbverlauf';

  @override
  String get bgImage => 'Bild';

  @override
  String get bgGradientEnd => 'Endfarbe';

  @override
  String get bgAngle => 'Richtung';

  @override
  String get bgPickImage => 'Bild wählen …';

  @override
  String get bgRemoveImage => 'Bild entfernen';

  @override
  String get bgDim => 'Abdunklung';

  @override
  String get bgBlur => 'Unschärfe';

  @override
  String get bgCoverBackdrop => 'Wiedergabe: Farbton des Covers';

  @override
  String get blurredChrome => 'Unscharfe Leisten';

  @override
  String get blurredChromeHint => 'Dock und Kopfzeilen mit Glaseffekt';

  @override
  String get bgImageFailed =>
      'Das Bild konnte nicht verwendet werden. Wähle ein anderes.';

  @override
  String themeCopyName(String name) {
    return '$name (Kopie)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Alle auswählen';

  @override
  String get exitSelection => 'Auswahl beenden';

  @override
  String get bulkActions => 'Aktionen';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel zur Warteschlange hinzugefügt',
      one: '1 Titel zur Warteschlange hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel zu „$name“ hinzugefügt',
      one: '1 Titel zu „$name“ hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added zu „$name“ hinzugefügt, $skipped schon vorhanden';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'Alle waren schon in „$name“';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel zu den Favoriten hinzugefügt',
      one: '1 Titel zu den Favoriten hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus den Favoriten entfernt',
      one: '1 Titel aus den Favoriten entfernt',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Zu Favoriten hinzufügen';

  @override
  String get bulkRemoveFromFavorites => 'Aus Favoriten entfernen';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Playlist entfernen?',
      one: '1 Titel aus der Playlist entfernen?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'Die Dateien und die Bibliothek bleiben unberührt.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel entfernt',
      one: '1 Titel entfernt',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Bibliothek entfernen?',
      one: '1 Titel aus der Bibliothek entfernen?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'Die Dateien existieren nicht mehr: Sie verschwinden nur aus der Bibliothek (Favoriten und Playlist-Einträge dieser Titel gehen verloren).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Bibliothek entfernt',
      one: '1 Titel aus der Bibliothek entfernt',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Downloads gestartet',
      one: '1 Download gestartet',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started Downloads gestartet, $skipped bereits in der Bibliothek oder in Arbeit';
  }

  @override
  String get ytNothingToDownload =>
      'Alle sind schon in der Bibliothek oder in Arbeit';

  @override
  String get themeChiaro => 'Hell';

  @override
  String get settingsAccent => 'Akzentfarbe';

  @override
  String get accentViola => 'Violett';

  @override
  String get accentBlu => 'Blau';

  @override
  String get accentAcqua => 'Türkis';

  @override
  String get accentVerde => 'Grün';

  @override
  String get accentAmbra => 'Bernstein';

  @override
  String get accentArancio => 'Orange';

  @override
  String get accentRosa => 'Rosa';

  @override
  String get accentRosso => 'Rot';

  @override
  String get onboardingNext => 'Weiter';

  @override
  String get onboardingStart => 'Los geht’s';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Seite $page von $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page von $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Willkommen bei FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'Dein persönlicher Musikplayer: kein Konto, kein Server. Deine Musik bleibt auf deinem Gerät.';

  @override
  String get onboardingFoldersTitle => 'Deine Musik';

  @override
  String get onboardingFoldersBody =>
      'Wähle die Ordner mit deinen Titeln. FreeKmusic liest sie nur: Es ändert oder verschiebt sie nie.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner hinzugefügt',
      one: '1 Ordner hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess => 'Zugriff auf Audiodateien erlauben';

  @override
  String get onboardingAccessGranted => 'Zugriff erlaubt';

  @override
  String get onboardingOnlineTitle => 'Online-Funktionen';

  @override
  String get onboardingOnlineBody =>
      'Sie sind an: sie ergänzen deine Titel mit Online-Daten. Du kannst sie hier oder später in den Einstellungen ausschalten.';

  @override
  String get onboardingShareTitle => 'Downloads, Jam und Teilen';

  @override
  String get onboardingYoutubeBody =>
      'Du kannst Titel von YouTube auf dein Gerät laden und wie den Rest deiner Musik hören.';

  @override
  String get onboardingJamBody =>
      'Mit einer Jam hörst du dieselbe Musik gemeinsam mit einem anderen Gerät im selben Netzwerk.';

  @override
  String get onboardingSendBody =>
      'Du kannst Titel mit einer PIN an andere Geräte in der Nähe senden, ohne Umweg über das Internet.';

  @override
  String get historyTitle => 'Verlauf';

  @override
  String get historyToday => 'Heute';

  @override
  String get historyYesterday => 'Gestern';

  @override
  String get historyOff =>
      'Der Verlauf ist aus: Schalte ihn unter Einstellungen, Wiedergabe, Weitere Optionen ein.';

  @override
  String get historyClear => 'Verlauf leeren';

  @override
  String get historyClearTitle => 'Verlauf dieses Geräts leeren?';

  @override
  String get historyClearBody =>
      'Alle Wiedergaben werden entfernt, auch aus den Statistiken. Favoriten, Playlists und die Zähler der Titel bleiben. Deine anderen Geräte behalten ihren Verlauf.';

  @override
  String get historyCleared => 'Verlauf geleert';

  @override
  String get settingsRecordHistory => 'Merken, was ich höre';

  @override
  String get settingsRecordHistoryHint =>
      'Bleibt auf dem Gerät. Wenn aus, wird nichts mehr hinzugefügt.';

  @override
  String get statsTitle => 'Statistiken';

  @override
  String get statsMonth => 'Monat';

  @override
  String get statsYear => 'Jahr';

  @override
  String get statsPrevious => 'Voriger Zeitraum';

  @override
  String get statsNext => 'Nächster Zeitraum';

  @override
  String get statsEmpty => 'Keine Wiedergaben in diesem Zeitraum.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiedergaben',
      one: '1 Wiedergabe',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verschiedene Titel',
      one: '1 anderer Titel',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String get statsTopTracks => 'Meistgespielte Titel';

  @override
  String get statsTopArtists => 'Meistgespielte Künstler';

  @override
  String get statsTopAlbums => 'Meistgespielte Alben';

  @override
  String get statsFavouriteHour => 'Lieblingsstunde';

  @override
  String get statsFirstListen => 'Erste Wiedergabe';

  @override
  String get statsYourMonth => 'Dein Monat';

  @override
  String ruleWarning(String term) {
    return '„$term“ verstehe ich nicht: ich suche es als Text.';
  }

  @override
  String get smartPlaylistNew => 'Neue intelligente Playlist';

  @override
  String get smartPlaylistEdit => 'Intelligente Playlist bearbeiten';

  @override
  String get smartPlaylistLabel => 'Intelligente Playlist';

  @override
  String get smartName => 'Name';

  @override
  String get smartNameRequired => 'Gib einen Namen ein';

  @override
  String get smartNoRules =>
      'Ohne Regeln enthält die Playlist die ganze Bibliothek.';

  @override
  String get smartSortBy => 'Sortieren nach';

  @override
  String get smartSortMostPlayed => 'Meistgespielt';

  @override
  String get smartSortRandom => 'Zufällig';

  @override
  String get smartTemplates => 'Vorlagen';

  @override
  String get smartTplNever => 'Nie gespielt';

  @override
  String get smartTplRecent => 'Kürzlich hinzugefügt';

  @override
  String get smartTplTop => 'Meistgespielte';

  @override
  String get smartTpl90s => 'Die 90er';

  @override
  String get smartConvert => 'In normale Playlist umwandeln';

  @override
  String smartConverted(String name) {
    return 'Playlist „$name“ mit der aktuellen Liste erstellt';
  }

  @override
  String get smartAutoNote => 'Die Liste aktualisiert sich von selbst.';

  @override
  String get duplicatesTitle => 'Duplikate';

  @override
  String get duplicatesExactBadge => 'Identisch';

  @override
  String get duplicatesProbableBadge => 'Wahrscheinlich';

  @override
  String get duplicatesMerge => 'Zusammenführen';

  @override
  String get duplicatesNotDuplicates => 'Keine Duplikate';

  @override
  String get duplicatesDeleteListTitle => 'Diese Dateien löschen?';

  @override
  String get duplicatesDeleteListBody =>
      'Sie werden vom Gerät gelöscht und lassen sich nicht wiederherstellen. Die Titel, die du behältst, bleiben, wo sie sind.';

  @override
  String get duplicatesDeleteContinue => 'Weiter';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien endgültig löschen?',
      one: '1 Datei endgültig löschen?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Freigegebener Speicher: $size. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get duplicatesDeleteGo => 'Endgültig löschen';

  @override
  String get duplicatesDeleteDoneTitle => 'Fertig';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien gelöscht',
      one: '1 Datei gelöscht',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien nicht gelöscht:',
      one: '1 Datei nicht gelöscht:',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Dateien unberührt: Es ist dieselbe Datei wie der behaltene Titel.',
      one: '1 Datei unberührt: Es ist dieselbe Datei wie der behaltene Titel.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'Unter Android lassen sich nur Dateien in Ordnern löschen, auf die die App Zugriff hat.';

  @override
  String activityCleanup(int done, int total) {
    return 'Duplikatsuche: $done von $total';
  }

  @override
  String get unnamedPlaylist => 'Ohne Namen';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ohne $count ausgeblendete',
      one: 'ohne 1 ausgeblendeten',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Ausgeblendete Titel';

  @override
  String hiddenTracksCount(int count) {
    return 'Ausgeblendete Titel ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'Keine ausgeblendeten Titel';

  @override
  String get hiddenTracksHint =>
      'Zusammengeführte Duplikate erscheinen nicht in der Mediathek. „Wiederherstellen“ bringt sie zurück.';

  @override
  String get hiddenRestore => 'Wiederherstellen';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel wiederhergestellt',
      one: '1 Titel wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Zusammenführen mit …';

  @override
  String get albumMergeTitle => 'Alben zusammenführen';

  @override
  String albumMergeIntro(String name) {
    return 'Wähle die Alben, die mit „$name“ zusammengeführt werden. Die Titel wandern in ein einziges Album mit dem angegebenen Titel und Interpreten; das Cover bleibt das von „$name“.';
  }

  @override
  String get albumMergeSearch => 'Album suchen';

  @override
  String get albumMergeNone => 'Es gibt keine anderen Alben';

  @override
  String get albumFieldTitle => 'Albumtitel';

  @override
  String get albumFieldArtist => 'Albuminterpret';

  @override
  String get albumMergeAction => 'Alben zusammenführen';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Alben mit „$name“ zusammengeführt',
      one: '1 Album mit „$name“ zusammengeführt',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'In ein neues Album verschieben …';

  @override
  String get moveToAlbumTitle => 'In ein Album verschieben';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel wandern',
      one: '1 Titel wandert',
    );
    return '$_temp0 in das angegebene Album. Existiert es schon, werden sie dort eingeordnet.';
  }

  @override
  String get moveToAlbumGo => 'Verschieben';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel nach „$name“ verschoben',
      one: '1 Titel nach „$name“ verschoben',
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
  String get playlistSourceTitle => 'YouTube-Playlist oder -Kanal';

  @override
  String get playlistSourceLoading => 'Videoliste wird gelesen …';

  @override
  String get playlistSourceName => 'Name der Playlist';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos',
      one: '1 Video',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos nicht verfügbar (privat oder entfernt)',
      one: '1 Video nicht verfügbar (privat oder entfernt)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'Es werden die ersten $count Videos angezeigt.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'Das sind $count Videos: Es dauert $time.';
  }

  @override
  String get playlistSourceEmpty =>
      'Hier gibt es keine Videos zum Herunterladen.';

  @override
  String playlistSourceGo(int count) {
    return 'In eine Playlist herunterladen ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Downloads in der Playlist „$name“ gestartet';
  }

  @override
  String get podcastsTitle => 'Podcasts';

  @override
  String podcastsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gefolgt',
      one: '1 gefolgt',
      zero: '0 gefolgt',
    );
    return '$_temp0';
  }

  @override
  String get podcastsEmpty => 'Du folgst noch keinem Podcast.';

  @override
  String get podcastRefreshAll => 'Alle aktualisieren';

  @override
  String get podcastRefresh => 'Aktualisieren';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Folgen',
      one: '1 neue Folge',
      zero: 'Keine neuen Folgen',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Podcasts konnten nicht aktualisiert werden',
      one: '1 Podcast konnte nicht aktualisiert werden',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'Feed-Adresse';

  @override
  String get podcastSubscribe => 'Folgen';

  @override
  String get podcastSearchHint => 'Podcast nach Namen suchen';

  @override
  String get podcastSearchNone => 'Kein Podcast gefunden';

  @override
  String podcastSubscribed(String name) {
    return 'Du folgst jetzt „$name“';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folgen',
      one: '1 Folge',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count zum Anhören';
  }

  @override
  String get podcastNoEpisodes => 'Keine Folgen.';

  @override
  String get podcastStateDownloaded => 'Heruntergeladen';

  @override
  String podcastStateDownloading(int percent) {
    return 'Wird geladen … $percent %';
  }

  @override
  String get podcastStateHeard => 'Gehört';

  @override
  String podcastStateRemaining(String time) {
    return 'Noch $time';
  }

  @override
  String get podcastMarkHeard => 'Als gehört markieren';

  @override
  String get podcastMarkNotHeard => 'Als ungehört markieren';

  @override
  String get podcastDeleteFile => 'Datei löschen';

  @override
  String get podcastAutoDelete => 'Gehörte Folgen löschen';

  @override
  String get podcastAutoDeleteNever => 'Nie';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Podcast löschen';

  @override
  String get podcastUnsubscribeTitle => 'Podcast löschen?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Der Podcast und $count heruntergeladene Folgen werden vom Gerät gelöscht.',
      one:
          'Der Podcast und 1 heruntergeladene Folge werden vom Gerät gelöscht.',
      zero: 'Der Podcast wird vom Gerät gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Aktualisiert $when';
  }

  @override
  String get podcastNeverChecked => 'Nie aktualisiert';

  @override
  String get podcastErrInvalidUrl =>
      'Das sieht nicht nach einer gültigen Webadresse aus.';

  @override
  String get podcastErrTooLarge => 'Der Feed ist zu groß.';

  @override
  String get podcastErrNetwork =>
      'Der Server ist nicht erreichbar. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get podcastErrNotFeed => 'Diese Adresse ist kein Podcast-Feed.';

  @override
  String get podcastErrUnsupportedFormat => 'Nicht unterstütztes Audioformat.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'Die Folge ist zu groß oder der freie Speicher reicht nicht.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Playlists',
      one: '1 neue Playlist',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktualisiert',
      one: '1 aktualisiert',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel fehlen',
      one: '1 Titel fehlt',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Die Playlists sind bereits abgeglichen';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists sind hier neuer und bleiben unverändert',
      one: '1 Playlist ist hier neuer und bleibt unverändert',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'Aktualisierte Playlists ersetzen die auf diesem Gerät.';

  @override
  String get syncTagNew => 'Neu';

  @override
  String get syncTagUpdated => 'Aktualisiert';

  @override
  String get syncDetailRenamed => 'umbenannt';

  @override
  String get syncDetailReordered => 'neu sortiert';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel entfernt',
      one: '1 Titel entfernt',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Fehlende Titel anfordern';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists abgeglichen',
      one: '1 Playlist abgeglichen',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Gekoppelte Geräte';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Fingerabdruck $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Gekoppelt am $date';
  }

  @override
  String get trustedAutoAccept => 'Automatisch annehmen';

  @override
  String get trustedAutoAcceptHint =>
      'Titel von diesem Gerät ohne Nachfrage empfangen.';

  @override
  String get trustedMine => 'Mein Gerät';

  @override
  String get trustedMineHint =>
      'Löschungen von Playlists, Favoriten und gespeicherten Titeln werden nur zwischen meinen Geräten übertragen. Dateien auf dem Speicher werden nie gelöscht.';

  @override
  String get trustedRevoke => 'Widerrufen';

  @override
  String trustedRevokeTitle(String name) {
    return '„$name“ widerrufen?';
  }

  @override
  String get trustedRevokeBody =>
      'Um wieder ohne PIN zu senden, müsst ihr euch neu koppeln.';

  @override
  String get carMode => 'Automodus';

  @override
  String get carExit => 'Beenden';

  @override
  String get carKeepAwake => 'Bildschirm anlassen';

  @override
  String get carPlaylists => 'Playlists';

  @override
  String get carNothing => 'Keine Wiedergabe';

  @override
  String get updateCheck => 'Nach Updates suchen';

  @override
  String get updateCheckHint =>
      'Fragt GitHub nach der neuesten Version, nur auf Anfrage.';

  @override
  String get updateOnStart => 'Beim Start prüfen';

  @override
  String get updateOnStartHint =>
      'Höchstens einmal am Tag. Gibt es eine neue Version, kannst du über den Hinweis aktualisieren.';

  @override
  String get updateChecking => 'Prüfe…';

  @override
  String updateAvailable(String version) {
    return 'Version $version ist verfügbar';
  }

  @override
  String updateUpToDate(String version) {
    return 'Du hast die neueste Version ($version)';
  }

  @override
  String get updateRateLimited =>
      'GitHub bittet um Geduld: versuche es später erneut.';

  @override
  String get updateFailed =>
      'Die neueste Version lässt sich nicht lesen. Prüfe die Verbindung.';

  @override
  String get updateDo => 'Aktualisieren';

  @override
  String get updateFromBrowser => 'Im Browser herunterladen';

  @override
  String updateProgress(int done, int total) {
    return '$done von $total MB';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'Du nutzt mobile Daten. Die Datei ist $size MB groß: herunterladen?';
  }

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get updateInterruptedTitle => 'Download unterbrochen';

  @override
  String get updateInterruptedBody =>
      'Die Verbindung fehlt. Die App bleibt, wie sie ist.';

  @override
  String get updateCorruptTitle => 'Beschädigte Datei';

  @override
  String get updateCorruptBody =>
      'Die heruntergeladene Datei stimmt nicht mit der aus dem Release überein und wurde gelöscht.';

  @override
  String get updateSignatureTitle => 'Ungültige Signatur';

  @override
  String get updateSignatureBody =>
      'Die heruntergeladene Datei hat keine gültige FreeKmusic-Signatur: Sie wurde nicht installiert und gelöscht.';

  @override
  String get updateDifferentSignerTitle => 'Andere Signatur';

  @override
  String get updateDifferentSignerBody =>
      'Diese Kopie der App stammt nicht aus dem GitHub-Release (Test- oder Debug-Build): Android kann sie nicht aktualisieren. Deinstalliere sie und installiere die Release-Version.';

  @override
  String get updateInstallFailed =>
      'Die Installation konnte nicht gestartet werden.';

  @override
  String get updatePermissionBody =>
      'Erlaube FreeKmusic, Apps zu installieren: Die Android-Einstellung öffnet sich, danach kommst du hierher zurück.';

  @override
  String get updateInstalling => 'Installation läuft…';

  @override
  String get backupCreate => 'Backup erstellen';

  @override
  String get backupCreateHint =>
      'Playlists, Favoriten, Texte und Änderungen in einer Zip-Datei. Ohne Musik.';

  @override
  String get backupRestore => 'Aus Backup wiederherstellen';

  @override
  String get backupRestoreHint =>
      'Diese Bibliothek ersetzen oder Daten eines anderen Geräts zusammenführen.';

  @override
  String get backupCreating => 'Backup wird erstellt…';

  @override
  String get backupSaved => 'Backup gespeichert';

  @override
  String get backupFailed =>
      'Backup fehlgeschlagen. Versuche es erneut oder prüfe den freien Speicher.';

  @override
  String get restoreTitle => 'Aus Backup wiederherstellen';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'Vom $date, App $version, $tracks Titel, $playlists Playlists';
  }

  @override
  String get restoreReplace => 'Alles ersetzen (gleiches Gerät)';

  @override
  String get restoreMerge => 'Mit dieser Bibliothek zusammenführen';

  @override
  String get restoreMergeHint =>
      'Fügt Favoriten, Playlists, Texte und Änderungen zu gefundenen Titeln hinzu. Löscht nichts.';

  @override
  String get restoreReplaceConfirmTitle => 'Gesamte Bibliothek ersetzen?';

  @override
  String get restoreReplaceConfirmBody =>
      'Beim nächsten Start werden die Daten dieser App durch die des Backups ersetzt. Die aktuellen bleiben als Sicherheitskopie neben der Datenbank.';

  @override
  String get restoreReplaceGo => 'Ersetzen';

  @override
  String get restoreNotBackup =>
      'Diese Datei ist kein lesbares FreeKmusic-Backup.';

  @override
  String get restoreRestartNeeded =>
      'Bereit: App schließen und neu öffnen, um die Wiederherstellung abzuschließen.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Zusammengeführt: $recognized Titel erkannt, $missing nicht gefunden, $playlists Playlists erstellt, $favorites Favoriten hinzugefügt.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiedergaben zum Verlauf hinzugefügt',
      one: '1 Wiedergabe zum Verlauf hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Smart-Playlists hinzugefügt',
      one: '1 Smart-Playlist hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Podcasts hinzugefügt',
      one: '1 Podcast hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiedergaben nicht zugeordnet',
      one: '1 Wiedergabe nicht zugeordnet',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eigene Designs nicht hinzugefügt: Limit erreicht',
      one: '1 eigenes Design nicht hinzugefügt: Limit erreicht',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'Die Datenbank des Backups ist nicht lesbar: Verlauf, Smart-Playlists und Podcasts wurden nicht zusammengeführt.';

  @override
  String get restoreNotFound => 'Nicht gefundene Titel';

  @override
  String get restoreCopyList => 'Liste kopieren';

  @override
  String get restoreFailed =>
      'Wiederherstellung fehlgeschlagen. Versuche es mit einem anderen Backup.';

  @override
  String get exportAllPlaylists => 'Alle Playlists exportieren';

  @override
  String get shareErrIdentity =>
      'Die Identität dieses Geräts hat sich geändert: aus den vertrauenswürdigen entfernen und neu koppeln.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (vertrauenswürdig)';
  }

  @override
  String get pairAction => 'Koppeln';

  @override
  String pairPinTitle(String name) {
    return 'Koppeln mit $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Gib die 6-stellige PIN ein, die auf $name angezeigt wird.';
  }

  @override
  String pairPinWrong(int count) {
    return 'Falsche PIN. Verbleibende Versuche: $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Fingerabdruck: $fingerprint';
  }

  @override
  String get pairCompare =>
      'Prüfe, dass der Fingerabdruck auf dem anderen Bildschirm derselbe ist.';

  @override
  String pairRequestTitle(String name) {
    return '$name möchte sich koppeln';
  }

  @override
  String get pairRequestBody =>
      'Gib diese PIN auf dem anderen Gerät ein und tippe dann auf Bestätigen.';

  @override
  String get pairConfirm => 'Bestätigen';

  @override
  String pairDone(String name) {
    return 'Mit $name gekoppelt';
  }

  @override
  String get pairBlocked =>
      'Zu viele falsche Versuche: versuche es später erneut.';

  @override
  String get pairRejected => 'Kopplung abgelehnt.';

  @override
  String get pairExpired => 'Die Anfrage ist abgelaufen: versuche es erneut.';

  @override
  String get pairFailed =>
      'Kopplung fehlgeschlagen. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get syncDevice => 'Playlists abgleichen';

  @override
  String get syncUnreachable =>
      'Das Gerät ist im lokalen Netzwerk nicht sichtbar.';

  @override
  String get syncFailed => 'Abgleich fehlgeschlagen. Versuche es erneut.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anfrage gesendet: $count Titel unterwegs',
      one: 'Anfrage gesendet: 1 Titel unterwegs',
      zero: 'Keiner der Titel ist auf dem anderen Gerät',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Übersetzen';

  @override
  String get translateLyricsFrom => 'Sprache des Textes';

  @override
  String get translateLyricsHint =>
      'Wird auf dem Telefon übersetzt, es wird kein Text über das Netzwerk gesendet.';

  @override
  String get translateRemove => 'Nur das Original zeigen';

  @override
  String translateDownloadTitle(String language) {
    return 'Modell $language herunterladen?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'Etwa $mb MB pro Sprache, am besten über WLAN. Der Download erfolgt nur einmal, danach geht es auch offline.';
  }

  @override
  String get translateDownload => 'Herunterladen';

  @override
  String translateDownloading(String language) {
    return 'Modell $language wird geladen…';
  }

  @override
  String get translateDownloadFailed =>
      'Modell nicht geladen. Prüfe Verbindung und Speicherplatz.';

  @override
  String get translateFailed =>
      'Übersetzung fehlgeschlagen. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get translateSameLanguage => 'Der Text ist bereits in dieser Sprache.';

  @override
  String get translationModels => 'Übersetzungsmodelle';

  @override
  String get scanCode => 'Code scannen';

  @override
  String get scanTitle => 'QR-Code anvisieren';

  @override
  String get scanNotCodecore => 'Dieser Code ist nicht von FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'Zum Lesen des Codes wird die Kameraberechtigung benötigt.';

  @override
  String get scanOpenSettings => 'Einstellungen öffnen';

  @override
  String get ownFingerprint => 'Prüfcode dieses Geräts';

  @override
  String get ownFingerprintHint =>
      'Vergleiche ihn beim Koppeln mit dem auf dem anderen Bildschirm.';

  @override
  String get writeTagsToFiles => 'Änderungen in den Musikdateien speichern';

  @override
  String get writeTagsToFilesHint =>
      'Hier geänderte Titel, Interpret, Album, Jahr, Genre und Titelnummer werden auch in MP3-, FLAC-, M4A- und OGG-Dateien geschrieben. Das Original jeder Datei bleibt erhalten. Standardmäßig aus.';

  @override
  String get writeTagsAfterDownload =>
      'Tags in heruntergeladene Dateien schreiben';

  @override
  String get writeTagsAfterDownloadHint =>
      'Nur in Dateien, die FreeKmusic heruntergeladen oder empfangen hat. Die ISRC bleibt in der App.';

  @override
  String get writeTagsWarnTitle => 'Änderungen in die Dateien schreiben?';

  @override
  String get writeTagsWarnBody =>
      'Beim Speichern einer Änderung werden die Tags auch in die Musikdatei geschrieben (MP3, FLAC, M4A, OGG). Es wird auf einer Kopie gearbeitet, das Ergebnis geprüft und die Datei nur ersetzt, wenn alles stimmt; vorher wird das Original unter „Dateikopien vor der Änderung“ gesichert (die letzten 200 oder 2 GB). Cover, Liedtexte und ReplayGain bleiben unberührt. Vor dem Aktivieren sollten Sie ein Bibliotheks-Backup erstellen (Einstellungen, Backup).';

  @override
  String get writeTagsEnable => 'Aktivieren';

  @override
  String get tagsAlsoInFile => 'Auch in die Datei schreiben';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'Dieses Format ist nicht beschreibbar ($format): nur die Bibliothek ändert sich';
  }

  @override
  String get tagsNoWriteReadOnly =>
      'Schreibgeschützte Datei: nur die Bibliothek ändert sich';

  @override
  String get tagsNoWriteMissing =>
      'Datei nicht gefunden: nur die Bibliothek ändert sich';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien wurden nicht geändert',
      one: '1 Datei wurde nicht geändert',
    );
    return 'In der Bibliothek gespeichert, aber $_temp0: $reason';
  }

  @override
  String get tagReasonUnsupported => 'Format nicht unterstützt';

  @override
  String get tagReasonNotFound => 'Datei nicht gefunden';

  @override
  String get tagReasonReadOnly => 'schreibgeschützte Datei';

  @override
  String get tagReasonVerifyFailed =>
      'die Prüfung nach dem Schreiben ist fehlgeschlagen, die Datei blieb unverändert';

  @override
  String get tagReasonWriteFailed =>
      'Schreiben fehlgeschlagen, die Datei blieb unverändert';

  @override
  String get tagReasonBackupFailed =>
      'Sicherung des Originals fehlgeschlagen, die Datei blieb unverändert';

  @override
  String get tagReasonIoError => 'Festplatten- oder Berechtigungsfehler';

  @override
  String get tagBackupsTitle => 'Dateikopien vor der Änderung';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateikopien vor der Änderung ($count)',
      one: 'Dateikopien vor der Änderung (1)',
      zero: 'Dateikopien vor der Änderung',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty =>
      'Keine Backups: Es wurde noch keine Datei umgeschrieben.';

  @override
  String get tagBackupRestore => 'Original wiederherstellen';

  @override
  String tagBackupRestoreBody(String name) {
    return 'Die Datei „$name“ wird auf den Stand vor der Änderung zurückgesetzt. Die Bibliothek behält die in der App vorgenommenen Änderungen.';
  }

  @override
  String get tagBackupRestored => 'Original wiederhergestellt';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'Wiederherstellung fehlgeschlagen: $reason';
  }

  @override
  String get tagBackupDelete => 'Backup löschen';

  @override
  String get tagBackupDeleteBody =>
      'Sie können die Datei dann nicht mehr auf den Stand vor der Änderung zurücksetzen.';

  @override
  String get tagBackupDeleted => 'Backup gelöscht';

  @override
  String get deleteFromDevice => 'Vom Gerät löschen';

  @override
  String deleteTrackTitle(String title) {
    return '„$title“ löschen?';
  }

  @override
  String get deleteTrackBody =>
      'Die Datei wird vom Gerät gelöscht und der Titel verschwindet aus Bibliothek, Playlists, Favoriten und Verlauf. Das lässt sich nicht rückgängig machen.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel löschen?',
      one: '1 Titel löschen?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'Die Dateien werden vom Gerät gelöscht und die Titel verschwinden aus Bibliothek, Playlists, Favoriten und Verlauf. Das lässt sich nicht rückgängig machen.';

  @override
  String get deleteConfirm => 'Löschen';

  @override
  String get trackDeleted => 'Titel gelöscht';

  @override
  String trackDeleteFailed(String reason) {
    return 'Die Datei konnte nicht gelöscht werden: $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel gelöscht',
      one: '1 Titel gelöscht',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel gelöscht',
      one: '1 Titel gelöscht',
    );
    return '$_temp0, $failed nicht gelöscht';
  }

  @override
  String get trackDeleteRefused =>
      'Android hat das Löschen der Datei nicht erlaubt';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return 'Suche gestartet für $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Liste entfernt',
      one: '1 Titel aus der Liste entfernt',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Zweite Meinung: $done von $total';
  }

  @override
  String get secondOpinionLogTitle => 'Zweite Meinung';

  @override
  String get secondOpinionLogEmpty => 'Noch keine Titel geprüft';

  @override
  String get secondOpinionConfirmed => 'Bestätigt, nichts zu ergänzen';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Bestätigt, ergänzt: $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'Nicht bestätigt';

  @override
  String get secondOpinionNetwork =>
      'Netzwerk nicht verfügbar, später erneut versuchen';

  @override
  String get secondOpinionThrottled =>
      'YouTube Music hat um Verlangsamung gebeten';

  @override
  String get sourceYoutubeMusic => 'Quelle: YouTube Music';

  @override
  String get curiositySourceDiscogs => 'Vom Album, über Discogs';

  @override
  String get navMemory => 'Speicher';

  @override
  String get memoryMusicLabel => 'Musik';

  @override
  String get memoryOtherLabel => 'Sonstiges';

  @override
  String get memoryFreeLabel => 'Frei';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free frei von $total';
  }

  @override
  String get memoryPlaylists => 'Playlists';

  @override
  String get memoryPlaylistsNote =>
      'Ein Titel in mehreren Playlists zählt in jeder davon, die Summe kann daher die Gesamtgröße übersteigen.';

  @override
  String get memoryByFormat => 'Formate';

  @override
  String get memoryByFolder => 'Ordner';

  @override
  String get memoryNoFolder => 'Außerhalb der Ordner';

  @override
  String get memoryHeaviest => 'Die größten';

  @override
  String get memoryHeaviestTracks => 'Titel';

  @override
  String get memoryHeaviestAlbums => 'Alben';

  @override
  String get memoryNeverPlayed => 'Nie gespielt';

  @override
  String get memoryNeverPlayedHint =>
      'Titel, die nie abgespielt wurden. Wähle welche aus, um sie vom Gerät zu löschen.';

  @override
  String get memoryNeverPlayedNone => 'Du hast alle Musik gehört';

  @override
  String get memoryAppData => 'App-Daten';

  @override
  String get memoryCovers => 'Cover';

  @override
  String get memoryDatabase => 'Bibliothek';

  @override
  String get memoryImageMemory => 'Bilder im Arbeitsspeicher';

  @override
  String get memoryJamCache => 'Jam-Cache';

  @override
  String get memorySearchCache => 'Such-Cache';

  @override
  String get memoryCatalogCache => 'Online-Katalog';

  @override
  String get memoryBlurCopies => 'Unscharfe Hintergründe';

  @override
  String get memoryTagBackups => 'Dateikopien vor der Änderung';

  @override
  String get memoryLog => 'Diagnosedatei';

  @override
  String get memoryPodcasts => 'Podcast-Folgen';

  @override
  String memoryCleared(String size) {
    return '$size freigegeben';
  }

  @override
  String memoryClearedJamKept(String size) {
    return '$size freigegeben. Der Jam-Cache wird gerade benutzt und blieb unberührt';
  }

  @override
  String get memoryClearFailed =>
      'Cache konnte nicht geleert werden. Versuche es erneut.';

  @override
  String get memoryOfMusic => 'Musik';

  @override
  String get memoryShowAll => 'Alle anzeigen';

  @override
  String get memoryCache => 'Cache';

  @override
  String get memoryCacheHint => 'Bilder, Suchen, Jam';

  @override
  String get memoryDatabaseHint => 'Die Datenbank mit Titeln und Wiedergaben';

  @override
  String get memoryTagBackupsHint => 'Vor jeder Änderung an den Dateien';

  @override
  String get memoryTinyNote => 'Daten unter 1 MB werden nicht aufgelistet.';

  @override
  String get memoryTools => 'Werkzeuge';

  @override
  String get memoryUnavailable => 'Nicht verfügbar';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Künstler, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Offline, Daten vom $date';
  }

  @override
  String get ytmArtistNotFound => 'Künstler nicht gefunden';

  @override
  String get ytmPageUnreadable =>
      'Die Seite lässt sich nicht lesen (YouTube hat etwas geändert)';

  @override
  String get ytmArtistUnreadable =>
      'Die Künstlerseite lässt sich nicht lesen (YouTube hat etwas geändert)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Titel von $name suchen';
  }

  @override
  String get ytmInYourLibrary => 'In deiner Bibliothek';

  @override
  String get ytmAbout => 'Info';

  @override
  String get ytmMore => 'Mehr';

  @override
  String get ytmLess => 'Weniger';

  @override
  String get ytmDownloadAlbum => 'Album herunterladen';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return '„$album“ herunterladen?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks Titel',
      one: '1 Titel',
    );
    return '$_temp0, $duration, ca. $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel sind schon in der Bibliothek und werden verknüpft',
      one: '1 Titel ist schon in der Bibliothek und wird verknüpft',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Import „$name“ gestartet';
  }

  @override
  String get ytmShowImport => 'Anzeigen';

  @override
  String get ytmOnYoutubeMusic => 'Auf YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Künstler auf YouTube Music';

  @override
  String get ytmSearchingArtist => 'Suche auf YouTube Music …';

  @override
  String get ytmPickArtist => 'Welcher Künstler?';

  @override
  String get ytmArtistNone => 'Kein Künstler auf YouTube Music gefunden';

  @override
  String get suggestedBadge => 'Vorgeschlagen';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Vorgeschlagen: ähnlich wie „$seed“';
  }

  @override
  String get suggestionDownloadStarted => 'Download gestartet';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'Wird geladen und zu „$name“ hinzugefügt';
  }

  @override
  String get dislikesTitle => 'Ausgeschlossene Titel und Künstler';

  @override
  String get dislikesHint =>
      'Was du bei den Vorschlägen nicht willst. Titel können nur zurückkehren, wenn sie sehr nah an deinem Hörverhalten liegen; Künstler nie wieder.';

  @override
  String dislikesTracksTab(int count) {
    return 'Titel $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Künstler $count';
  }

  @override
  String get dislikesEmptyTracks => 'Keine Titel ausgeschlossen';

  @override
  String get dislikesEmptyArtists => 'Keine Künstler ausgeschlossen';

  @override
  String get dislikesEmptyHint =>
      'Wenn du bei einem Vorschlag auf „Gefällt mir nicht“ tippst, erscheint er hier und du kannst ihn entfernen.';

  @override
  String get dislikesRemove => 'Entfernen';

  @override
  String dislikesRemoveLabel(String name) {
    return '„$name“ aus „Gefällt mir nicht“ entfernen';
  }

  @override
  String dislikesRemoved(String name) {
    return '„$name“ aus „Gefällt mir nicht“ entfernt';
  }

  @override
  String get dislikesTileHint =>
      'Alles, was du mit „Gefällt mir nicht“ markiert hast';

  @override
  String get suggestionDislike => 'Gefällt mir nicht';

  @override
  String get suggestionDisliked => 'Wird nicht mehr vorgeschlagen';

  @override
  String get removeFromQueueAction => 'Aus der Warteschlange entfernen';

  @override
  String get shuffleModeOff => 'Zufall: aus';

  @override
  String get shuffleModeOn => 'Zufall: an';

  @override
  String get shuffleModePlus =>
      'Casuale+: an (lange drücken für Einstellungen)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'Wird über die Shuffle-Taste aktiviert (dritter Tipp). Nicht verfügbar für Streaming-Alben, Jam und Radio';

  @override
  String shufflePlusEvery(int n) {
    return 'Ein Vorschlag alle $n Titel';
  }

  @override
  String get shufflePlusData =>
      'Geschätzter Verbrauch: etwa 15 MB pro Stunde bei einem Vorschlag alle 4 Titel.';

  @override
  String get shufflePlusActive =>
      'Aktiv: Vorschläge kommen während des Hörens.';

  @override
  String get shufflePlusOff => 'Aus: Zufall bleibt normal.';

  @override
  String get shufflePlusBlockJam => 'Während einer Jam nicht aktiv';

  @override
  String get shufflePlusBlockShort =>
      'Braucht eine Liste mit mindestens 5 Titeln';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp nicht verfügbar';

  @override
  String get shufflePlusBlockMetered => 'Pausiert: mobile Daten';

  @override
  String get shufflePlusBlockStopped =>
      'Aus bis zum Neustart: zu viele Wiedergabefehler';

  @override
  String get shufflePlusBlockOnline =>
      'Für ein Streaming-Album nicht verfügbar';

  @override
  String get shufflePlusBlockRadio => 'Mit dem Radio nicht verfügbar';

  @override
  String get shufflePlusNoticeRateLimited =>
      'YouTube bittet um Verlangsamung: Vorschläge pausieren 15 Minuten';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Zu viele Wiedergabefehler: Vorschläge sind bis zum Neustart aus';

  @override
  String get suggestionsRecentTitle => 'Zuletzt vorgeschlagen';

  @override
  String get suggestionsRecentEmpty =>
      'Noch nichts vorgeschlagen. Titel erscheinen hier, sobald du Casuale+ nutzt.';

  @override
  String get suggestionsClear => 'Vorschläge leeren';

  @override
  String get suggestionsClearBody =>
      'Vergisst die Vorschläge und die „Gefällt mir nicht“-Markierungen: Titel können wiederkommen.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'ähnlich wie „$seed“, $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'In der Warteschlange';

  @override
  String get suggestionOutcomeSkipped => 'Übersprungen';

  @override
  String get suggestionOutcomeHeard => 'Gehört';

  @override
  String get suggestionOutcomeDownloaded => 'Heruntergeladen';

  @override
  String get suggestionOutcomeDisliked => 'Gefällt mir nicht';

  @override
  String get memorySuggestions => 'Casuale+-Vorschläge';

  @override
  String searchOnline(String query) {
    return '„$query“ online suchen';
  }

  @override
  String get onlineBestResults => 'Beste Ergebnisse';

  @override
  String onlineOthersChip(int count) {
    return 'Weitere Ergebnisse ($count)';
  }

  @override
  String get onlineNoneSure => 'Kein sicheres Ergebnis';

  @override
  String get onlineInLibrary => 'In deiner Bibliothek';

  @override
  String onlineShowAllCount(int count) {
    return 'Alle anzeigen ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Titel von $artist';
  }

  @override
  String get onlineFilterAll => 'Alle';

  @override
  String onlineFromSource(String source) {
    return 'Von $source';
  }

  @override
  String get onlineAlsoVideo => 'auch als Video';

  @override
  String get onlineListenVideo => 'Video anhören';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source bittet um eine Pause: Ergebnisse nur von $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source hat nicht geantwortet: Ergebnisse nur von $other';
  }

  @override
  String get radioTitle => 'Radio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gespeicherte Sender',
      one: '1 gespeicherter Sender',
      zero: 'Keine gespeicherten Sender',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Sender suchen';

  @override
  String radioOnlyCountry(String country) {
    return 'Nur $country';
  }

  @override
  String get radioMine => 'Gespeicherte Sender';

  @override
  String get radioNearYou => 'In meiner Nähe';

  @override
  String get radioGenres => 'Genres';

  @override
  String get radioTopListened => 'Am meisten gehört';

  @override
  String get radioChooseRegion => 'Region wählen';

  @override
  String get radioRegionHint =>
      'Sender in der Nähe richten sich nach Land und Region, die du wählst: die App nutzt deinen Standort nicht.';

  @override
  String radioCountryChip(String country) {
    return 'Land: $country';
  }

  @override
  String get radioChooseCountry => 'Land wählen';

  @override
  String radioOfflineList(String date) {
    return 'Offline, Liste vom $date';
  }

  @override
  String get radioLoadFailed => 'Die Sender konnten nicht geladen werden';

  @override
  String get radioNoResults => 'Keine Sender gefunden';

  @override
  String get radioResults => 'Ergebnisse';

  @override
  String get radioSave => 'Sender speichern';

  @override
  String get radioUnsave => 'Aus gespeicherten Sendern entfernen';

  @override
  String get radioSavedDone => 'Sender gespeichert';

  @override
  String get radioRemovedDone => 'Sender entfernt';

  @override
  String get radioNotResponding => 'antwortet nicht';

  @override
  String get radioLive => 'Live';

  @override
  String get reasonRadioUnavailable => 'der Sender antwortet nicht';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb MB pro Stunde';
  }

  @override
  String get radioSite => 'Website des Senders';

  @override
  String get radioSiteCopied => 'Adresse der Website kopiert';

  @override
  String get radioSearchSong => 'Diesen Titel suchen';

  @override
  String get radioRenameTitle => 'Name des Senders';

  @override
  String get radioMobileNotice =>
      'Radio verbraucht etwa 1 MB Daten pro Minute.';

  @override
  String get radioAddAddress => 'Per Adresse hinzufügen';

  @override
  String get radioAddName => 'Name';

  @override
  String get radioAddUrl => 'Stream-Adresse';

  @override
  String get radioAddTest => '10 Sekunden testen';

  @override
  String get radioAddTesting =>
      'Test läuft … wenn du es hörst, kannst du speichern.';

  @override
  String get radioLinkEmpty => 'Gib die Stream-Adresse ein';

  @override
  String get radioLinkNotAnAddress =>
      'Das sieht nicht nach einer Adresse aus – bitte vollständig eingeben, z. B. https://…';

  @override
  String get radioLinkBadScheme =>
      'Die Adresse muss mit http:// oder https:// beginnen';

  @override
  String get radioLinkNoEntries =>
      'Die Datei enthält keine abspielbare Adresse';

  @override
  String get radioLinkTooBig => 'Die Datei ist zu groß für eine Senderliste';

  @override
  String get radioLinkFetchFailed =>
      'Die Datei konnte nicht geladen werden. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get radioReorder => 'Zum Sortieren ziehen';

  @override
  String get radioReorderFailed =>
      'Die neue Reihenfolge konnte nicht gespeichert werden. Versuche es erneut.';

  @override
  String get memoryRadio => 'Radio (Senderlisten)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Classic Rock';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Klassik';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Elektronik';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip-Hop';

  @override
  String get radioGenreLoFi => 'Lo-Fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => '60er';

  @override
  String get radioGenreSeventies => '70er';

  @override
  String get radioGenreEighties => '80er';

  @override
  String get radioGenreNineties => '90er';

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
  String get radioGenreNews => 'Nachrichten';

  @override
  String get radioGenreTalk => 'Talk';

  @override
  String get radioGenreSports => 'Sport';

  @override
  String get newReleasesTitle => 'Neuerscheinungen';

  @override
  String get releasesTopArtists => 'Meistgehörte Künstler automatisch folgen';

  @override
  String get releasesTopArtistsHint =>
      'Die 15 meistgehörten Künstler der letzten 90 Tage, gesucht auf YouTube Music.';

  @override
  String get releasesNotify => 'Benachrichtigungen für Neuerscheinungen';

  @override
  String get releasesNotifyHint =>
      'Höchstens eine pro Tag, auf Android und am Computer.';

  @override
  String get releasesTopCardTitle =>
      'Möchtest du wissen, wann deine meistgehörten Künstler neue Musik veröffentlichen?';

  @override
  String get releasesTopCardYes => 'Aktivieren';

  @override
  String get releasesTopCardNo => 'Nein, danke';

  @override
  String get releasesCheckNow => 'Jetzt prüfen';

  @override
  String releasesLastCheck(String when) {
    return 'Letzte Prüfung: $when';
  }

  @override
  String get releasesNeverChecked => 'Noch nie geprüft';

  @override
  String releasesPaused(String time) {
    return 'YouTube bittet um eine Pause: neuer Versuch um $time';
  }

  @override
  String get releasesChecking => 'Prüfung läuft…';

  @override
  String get releasesCheckNone => 'Keine Neuerscheinungen';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Neuerscheinungen',
      one: '1 Neuerscheinung',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'Prüfung gerade nicht möglich: kein Netz oder keine gefolgten Künstler.';

  @override
  String get releasesChanged =>
      'YouTube Music hat sein Format geändert: neuer Versuch bei der nächsten Runde.';

  @override
  String get releasesEmpty =>
      'Keine Neuerscheinungen in den letzten 90 Tagen. Öffne die Seite eines Künstlers und tippe auf „Folgen“.';

  @override
  String get releasesAllArtists => 'Alle';

  @override
  String get releasesFollowedLibrary => 'Gefolgte Künstler';

  @override
  String get followedEmpty =>
      'Du folgst noch keinem Künstler. Öffne die Seite eines Künstlers und tippe auf „Folgen“.';

  @override
  String get followAction => 'Folgen';

  @override
  String get followingAction => 'Gefolgt';

  @override
  String followStopTitle(String name) {
    return '$name nicht mehr folgen?';
  }

  @override
  String get followStopBody => 'Neuerscheinungen werden nicht mehr gemeldet.';

  @override
  String get followStop => 'Nicht mehr folgen';

  @override
  String followedNow(String name) {
    return 'Du folgst jetzt $name';
  }

  @override
  String get followMute => 'Benachrichtigungen stummschalten';

  @override
  String get followUnmute => 'Benachrichtigungen aktivieren';

  @override
  String get followedTopListened => 'Meistgehört';

  @override
  String get followedToConfirm => 'Zu bestätigen';

  @override
  String get followedNotFound => 'Nicht gefunden';

  @override
  String get followedRetry => 'Erneut versuchen';

  @override
  String get releaseAlbumPlain => 'Album';

  @override
  String get releaseSinglePlain => 'Single';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'und $count weitere Versionen',
      one: 'und 1 weitere Version',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Prüfe Neuerscheinungen';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'Neuerscheinung: $title von $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count Neuerscheinungen: $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count Neuerscheinungen: $a und $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count Neuerscheinungen: $a, $b und $others weitere';
  }

  @override
  String get releaseNotifyShow => 'Anzeigen';

  @override
  String get reportIssue => 'Problem melden';

  @override
  String get reportIssueHint => 'Öffnet GitHub mit vorausgefülltem Text';

  @override
  String get reportKindBug => 'Fehler';

  @override
  String get reportKindIdea => 'Idee';

  @override
  String get reportTitleLabel => 'Titel';

  @override
  String get reportDescLabel => 'Beschreibung';

  @override
  String reportDescHelper(int n) {
    return 'Was ist passiert und wie lässt es sich nachstellen (mindestens $n Zeichen)';
  }

  @override
  String get reportAttach => 'Technische Informationen anhängen';

  @override
  String get reportAttachPreview => 'Genau das wird gesendet:';

  @override
  String get reportOpen => 'Auf GitHub öffnen';

  @override
  String get reportCopy => 'Text kopieren';

  @override
  String get reportCopied => 'Text kopiert';

  @override
  String get reportGithubNote =>
      'Ein GitHub-Konto ist nötig; ohne Konto den Text kopieren und beliebig weitergeben.';

  @override
  String get reportOpenFailed =>
      'Browser konnte nicht geöffnet werden: Der Text wurde kopiert';

  @override
  String get reportSend => 'Senden';

  @override
  String get reportSending => 'Wird gesendet';

  @override
  String get reportSent => 'Meldung gesendet, danke. Du findest sie hier:';

  @override
  String get reportOpenSent => 'Meldung öffnen';

  @override
  String get reportSendFailed =>
      'Senden fehlgeschlagen. Kopiere den Text oder öffne ihn auf GitHub.';

  @override
  String get reportLogShortened =>
      'Die Diagnose wurde gekürzt, damit sie in die Sendegrenzen passt.';

  @override
  String get reportSendRateLimited =>
      'Zu viele Meldungen in letzter Zeit: Versuche es in einer Stunde erneut oder kopiere den Text.';

  @override
  String get reportSendUnsure =>
      'Keine Antwort: Die Meldung könnte schon angekommen sein. Prüfe auf GitHub, bevor du es erneut versuchst, oder kopiere den Text.';

  @override
  String get reportAnonNote =>
      'Anonymer Versand: Er erstellt sofort ein öffentliches Issue auf GitHub; der Vermittlungsdienst sieht deine IP-Adresse (GitHub nicht), ein Konto ist nicht nötig.';

  @override
  String reportWhyDisabled(int n) {
    return 'Zum Senden einen Titel und eine Beschreibung mit mindestens $n Zeichen schreiben.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'Zum Kopieren einen Titel und eine Beschreibung mit mindestens $n Zeichen schreiben.';
  }

  @override
  String get reportNoLog =>
      'Keine aktuellen Warnungen oder Fehler in der Diagnosedatei';

  @override
  String get iconAskTitle => 'Auch das App-Symbol ändern?';

  @override
  String get iconProblems =>
      'Das Symbol wechselt, wenn du die App verlässt. Mögliche Probleme:\n• der Launcher braucht ein paar Sekunden zum Aktualisieren oder zeigt kurz zwei Symbole oder keines;\n• bei manchen Launchern wird das Symbol auf dem Startbildschirm entfernt oder verschoben und muss von Hand wieder platziert werden (Widgets bleiben);\n• Verknüpfungen auf dem Startbildschirm, die mit dem alten Symbol erstellt wurden, funktionieren eventuell nicht mehr;\n• die App kann kurz aus den zuletzt verwendeten Apps verschwinden;\n• selten beendet Android die App und die Musik stoppt.\nAm Computer ändert sich das Symbol nicht.';

  @override
  String get iconChange => 'Symbol ändern';

  @override
  String get iconKeep => 'So lassen';

  @override
  String get iconDontAsk => 'Nicht mehr fragen';

  @override
  String get iconFollowTitle => 'Das App-Symbol ändert die Farbe';

  @override
  String get iconFollowSubtitle =>
      'Das Symbol folgt Thema und Farbe, wenn du die App verlässt';

  @override
  String get exportifySyncTitle => 'Mit Spotify synchronisieren';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added neu, −$removed entfernt';
  }

  @override
  String get exportifySyncNew => 'Neue Playlist';

  @override
  String get exportifySyncChoose => 'Auswählen';

  @override
  String get exportifySyncNoChanges => 'Keine Änderungen';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien übersprungen: keine lesbaren Playlists',
      one: '1 Datei übersprungen: keine lesbare Playlist',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Playlists synchronisieren',
      one: '1 Playlist synchronisieren',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n Playlists werden synchronisiert: in der Aktivität verfolgen';
  }

  @override
  String get exportifySyncEmpty => 'Keine Playlists in der ZIP-Datei';

  @override
  String get exportifySyncPickTitle => 'Playlist auswählen';

  @override
  String get csvImportOpenExportify => 'exportify.net öffnen';

  @override
  String get csvImportOpenFailed => 'Browser kann nicht geöffnet werden';

  @override
  String get exportifySyncFailed =>
      'Abgleich fehlgeschlagen. Prüfe die ZIP-Datei und versuche es erneut.';

  @override
  String get exportifySyncEntryFailed =>
      'Diese Playlist kann nicht gelesen werden';

  @override
  String get exportifySyncLoadFailed =>
      'Die Playlists der ZIP-Datei können nicht gelesen werden';

  @override
  String get deezerMeta => 'Cover und Titelnummern von Deezer';

  @override
  String get deezerMetaHint => 'Nur Daten (Cover, Titelnummern), nie Musik';

  @override
  String get deezerMetaNote =>
      'Nur privat und nicht kommerziell. Die Bedingungen von Deezer verbieten die Förderung nicht autorisierter Downloads, und FreeKmusic lädt von YouTube: das Risiko trägst du.';

  @override
  String get acoustId => 'Titel am Klang erkennen';

  @override
  String get acoustIdHint =>
      'Nur der Fingerabdruck des Titels wird gesendet, nie das Audio';

  @override
  String get settingsSpinCover => 'Drehendes Cover';

  @override
  String get settingsSpinCoverHint => 'Im Player, wie eine Schallplatte';

  @override
  String get themeLowContrastWarning =>
      'Einige Textfarben sind auf dem Hintergrund schlecht lesbar (unter 4,5:1). Das Theme bleibt unverändert.';

  @override
  String get streamCacheTitle => 'Speicher für Streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used von $limit';
  }

  @override
  String get streamCacheClear => 'Leeren';

  @override
  String get streamCacheCleared => 'Streaming-Cache geleert';

  @override
  String get playerLoading => 'Wird geladen…';

  @override
  String get karaokeVideoLabel => 'Karaoke-Video';

  @override
  String get karaokeVideoLoading => 'Video wird geladen…';

  @override
  String get karaokeVideoFailed =>
      'Video nicht verfügbar: nur die Begleitung spielt.';

  @override
  String get addedToLibrary => 'Zur Bibliothek hinzugefügt';

  @override
  String get promoteNoSpace => 'Nicht genug Speicherplatz für den Download';

  @override
  String get promoteFailed =>
      'Titel konnte nicht verschoben werden. Versuche es erneut.';

  @override
  String get creditsDetails => 'Autoren und Produzenten der Titel';

  @override
  String get creditsDetailsHint => 'Autoren, Produzenten und Titeldetails';

  @override
  String get creditsDetailsNote => 'Nutzt auch eine inoffizielle Deezer-API';

  @override
  String get creditRoleVocals => 'Gesang';

  @override
  String get creditRoleBackingVocals => 'Backgroundgesang';

  @override
  String get creditRoleGuitar => 'Gitarre';

  @override
  String get creditRoleBassGuitar => 'Bass';

  @override
  String get creditRoleDrums => 'Schlagzeug';

  @override
  String get creditRoleKeyboard => 'Keyboard';

  @override
  String get creditRolePiano => 'Klavier';

  @override
  String get creditRoleSynthesizer => 'Synthesizer';

  @override
  String get creditRoleComposer => 'Komponist';

  @override
  String get creditRoleAuthor => 'Autor';

  @override
  String get creditRoleLyricist => 'Texter';

  @override
  String get creditRoleArranger => 'Arrangeur';

  @override
  String get creditRoleProducer => 'Produzent';

  @override
  String get creditRoleAdditionalProducer => 'Zusätzlicher Produzent';

  @override
  String get creditRoleMix => 'Mischung';

  @override
  String get creditRoleMastering => 'Mastering';

  @override
  String get creditRoleRecording => 'Aufnahme';

  @override
  String get creditRoleEngineer => 'Toningenieur';

  @override
  String get creditRoleProgramming => 'Programmierung';

  @override
  String get creditRoleDrumProgrammer => 'Drum-Programmierung';

  @override
  String get creditRoleMusicPublisher => 'Musikverlag';

  @override
  String get creditsGroupPerformers => 'Interpreten und Instrumente';

  @override
  String get creditsGroupWriters => 'Autoren';

  @override
  String get creditsGroupProduction => 'Produktion und Technik';

  @override
  String get creditsGroupOther => 'Sonstiges';

  @override
  String get creditsTitle => 'Credits und Details';

  @override
  String get creditsShowAll => 'Alle anzeigen';

  @override
  String get creditsRefresh => 'Aktualisieren';

  @override
  String get creditsAppearsAs => 'Tritt auf als';

  @override
  String get creditsInCredits => 'In den Credits';

  @override
  String get creditsRefreshFailed => 'Aktualisierung fehlgeschlagen';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Label';

  @override
  String get creditsDigitalRelease => 'Digitale Veröffentlichung';

  @override
  String get creditsPhysicalRelease => 'Physische Veröffentlichung';

  @override
  String get creditsKindSingle => 'Single';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Chartplatzierung';

  @override
  String get creditsAlbumFans => 'Fans des Albums';

  @override
  String get creditsExplicit => 'Explizit';

  @override
  String creditsOpenArtist(String name) {
    return '$name öffnen';
  }

  @override
  String get autoCuriosities => 'Automatisches Wissenswertes';

  @override
  String get autoCuriositiesHint =>
      'Sucht Wissenswertes auf Wikipedia für neue Titel';

  @override
  String memoryEnrichment(String size) {
    return 'Anreicherung: $size';
  }

  @override
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  ) {
    return 'Songtexte $lyrics, Wissenswertes $curiosities, Credits $credits';
  }

  @override
  String get activityPodcastRefresh => 'Podcasts werden aktualisiert';

  @override
  String get activityRadio => 'Gespeicherte Sender werden geprüft';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'Anreicherung wird vervollständigt: $done von $total';
  }

  @override
  String get enrichRoundTitle => 'Anreicherungsdurchlauf';

  @override
  String get enrichRoundUpdated => 'Aktualisiert';

  @override
  String get enrichRoundNone => 'Ohne Ergebnis';

  @override
  String get enrichRoundGone => 'Keine Titel zum Anzeigen';

  @override
  String get enrichPartMeta => 'Titeldaten';

  @override
  String get enrichPartLyrics => 'Songtext';

  @override
  String get enrichPartSynced => 'Synchronisierter Songtext';

  @override
  String get enrichPartCurio => 'Wissenswertes';

  @override
  String get enrichPartCredits => 'Credits';

  @override
  String get coverChange => 'Cover ändern';

  @override
  String get coverRestoreOriginal => 'Originalcover wiederherstellen';

  @override
  String get artistImageRestore => 'Automatisches Bild wiederherstellen';

  @override
  String get coverSourceDevice => 'Vom Gerät';

  @override
  String get coverSourceLibrary => 'Aus der Mediathek';

  @override
  String get coverSourceOnline => 'Online';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Bluetooth-Berechtigung';

  @override
  String get speakerPermBody =>
      'Um deinen Lautsprecher zu erkennen, muss FreeKmusic sehen, welche Bluetooth-Geräte verbunden sind. Sonst wird nichts gelesen.';

  @override
  String get speakerPermAllow => 'Erlauben';

  @override
  String get speakerNotNow => 'Nicht jetzt';

  @override
  String speakerAskTitle(String name) {
    return 'Ist $name ein Lautsprecher?';
  }

  @override
  String get speakerAskBody =>
      'Wenn ja, öffnet FreeKmusic beim Verbinden von selbst eine Jam, der andere beitreten können.';

  @override
  String get speakerYes => 'Ja';

  @override
  String get speakerNo => 'Nein';

  @override
  String get speakerJamSection => 'Jam auf dem Lautsprecher';

  @override
  String get speakerJamHint =>
      'Verbindet sich ein Bluetooth-Lautsprecher, öffnet FreeKmusic von selbst eine Jam, der andere beitreten können.';

  @override
  String get speakerNoDevices => 'Noch kein Gerät markiert';

  @override
  String get speakerIsSpeaker => 'Lautsprecher';

  @override
  String get speakerNotSpeaker => 'Kein Lautsprecher';

  @override
  String get speakerPermDenied => 'Bluetooth-Berechtigung verweigert';

  @override
  String get speakerPermRetry => 'Tippen, um erneut zu fragen';

  @override
  String speakerChange(String name) {
    return '$name ändern';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Der Jam von $name beitreten';
  }

  @override
  String get jamInviteDismiss => 'Ausblenden';

  @override
  String get speakerAwayNotice => 'Lautsprecher verbinden';

  @override
  String get jamFull => 'Die Jam ist voll';

  @override
  String get jamAddFailed => 'Nicht zur Jam hinzugefügt';

  @override
  String get jamNotFoundOnline =>
      'Online nicht gefunden, kann nicht hinzugefügt werden';

  @override
  String get jamLeft => 'Du hast die Jam verlassen';

  @override
  String get speakerContinueOnPhone => 'Auf dem Handy weiter';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Auf dem Handy weiter: Die Jam spielt über den Lautsprecher dieses Handys, ohne Box';

  @override
  String get speakerOfferTitle => 'Den Jam auf deinem Lautsprecher abspielen?';

  @override
  String get speakerOfferBody =>
      'Dein Lautsprecher ist verbunden und der Jam pausiert. Wenn du möchtest, startet die Musik von hier.';

  @override
  String get jamRemoteTitle => 'Jam über das Internet';

  @override
  String get jamRemoteHint =>
      'Die Server für die Jam über das Internet, nach Vorrang geordnet.';

  @override
  String get jamBrokerAdd => 'Server hinzufügen';

  @override
  String get jamBrokerHost => 'Adresse';

  @override
  String get jamBrokerPort => 'Port';

  @override
  String get jamBrokerTls => 'Geschützte Verbindung';

  @override
  String get jamBrokerNoTls =>
      'Ohne geschützte Verbindung kann jeder im Netzwerk mitlesen, was über den Server läuft. Nur nutzen, wenn du weißt, was du tust.';

  @override
  String get jamBrokerInvalid => 'Ungültige Adresse oder ungültiger Port';

  @override
  String get jamBrokerTest => 'Verbindung testen';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker: Verbindung erfolgreich';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker: keine Verbindung möglich (Netzwerk, Zertifikat oder Server nicht erreichbar)';
  }

  @override
  String get jamBrokerRestore => 'Zurücksetzen';

  @override
  String get jamBrokerMoveUp => 'Nach oben';

  @override
  String get jamBrokerRemove => 'Entfernen';

  @override
  String get jamBlock => 'Blockieren';

  @override
  String get jamSuspendTitle => 'Wie lange pausieren?';

  @override
  String get jamUntilJamEnds => 'Bis die Jam endet';

  @override
  String get jamBlockedTitle => 'Blockierte Geräte';

  @override
  String get jamSuspendedTitle => 'Pausiert';

  @override
  String get jamUnblock => 'Entsperren';

  @override
  String jamSuspendedUntil(String time) {
    return 'Bis $time';
  }

  @override
  String get jamTooSoon => 'Warte einen Moment, bevor du es erneut versuchst';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Anreicherung durch einen Fehler unterbrochen: $updated aktualisiert, $notFound nicht gefunden';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count Titel zu ergänzen, etwa $minutes Minuten';
  }

  @override
  String get enrichLibraryComplete => 'Bibliothek vollständig';

  @override
  String get enrichLibraryStop => 'Abbrechen';

  @override
  String get activityEnrichWaiting => 'Vervollständigung: wartet';

  @override
  String logRecogSources(String list) {
    return 'Erkannt: $list';
  }

  @override
  String get recogSrcTags => 'Tags';

  @override
  String get recogSrcVideo => 'Video';

  @override
  String get recogSrcText => 'Text';

  @override
  String recogIdent(String title, String artist) {
    return '$title – $artist';
  }

  @override
  String recogProposal(String identity) {
    return 'Vorschlag: $identity';
  }

  @override
  String get recogAccept => 'Annehmen';

  @override
  String get recogDiscard => 'Verwerfen';

  @override
  String recogAcceptSem(String identity) {
    return 'Vorschlag $identity annehmen';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Vorschlag $identity verwerfen';
  }

  @override
  String get recogCover => 'Cover';

  @override
  String recogCoverOf(String identity) {
    return 'Cover von $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'Zu bestätigen ($count)';
  }

  @override
  String get recogNoProposals => 'Alles bestätigt';

  @override
  String recogFromTo(String from, String to) {
    return 'Von $from zu $to';
  }

  @override
  String get logRevert => 'Wiederherstellen';

  @override
  String get recogActionFailed => 'Aktion fehlgeschlagen. Versuche es erneut.';

  @override
  String get logRevertFailed =>
      'Diese Korrektur konnte nicht wiederhergestellt werden. Versuche es erneut.';

  @override
  String get jamInviteNearby => 'Nahestehende einladen';

  @override
  String get jamInviteHint =>
      'Wer den QR-Code scannt oder den Code eingibt, tritt der Jam bei.';

  @override
  String get jamBridgeConnecting => 'Verbinde…';

  @override
  String get jamBridgeRetrying => 'Verbindung unterbrochen, neuer Versuch…';

  @override
  String get jamBridgeUnreachable => 'Server nicht erreichbar';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Läuft in $seconds s ab';
  }

  @override
  String get jamEnterCode => 'Mit Code beitreten';

  @override
  String get jamCodeLabel => 'Code';

  @override
  String get jamScanQr => 'QR-Code scannen';

  @override
  String get jamJoinAction => 'Beitreten';

  @override
  String get jamCodeInvalid => 'Ungültiger Code';

  @override
  String get jamCodeExpired => 'Code abgelaufen, bitte einen neuen anfragen';

  @override
  String get jamHostNoAnswer => 'Der Host hat nicht geantwortet';

  @override
  String get jamCustomBroker =>
      'Diese Jam nutzt einen eigenen Server: QR-Code scannen';

  @override
  String get jamLinkReconnecting => 'Verbindung verloren, neuer Versuch…';

  @override
  String get jamLinkUnreachable =>
      'Server nicht erreichbar: Netzwerk prüfen oder die Jam verlassen';

  @override
  String get jamHostSilent => 'Host nicht erreichbar, neuer Versuch…';

  @override
  String get jamMemberUnreachable => 'nicht erreichbar';

  @override
  String get jamRemoteActive => 'Fern-Jam aktiv';

  @override
  String get jamRemoteEnd => 'Beenden';

  @override
  String get jamDeclinedHost => 'Der Host hat die Anfrage abgelehnt';

  @override
  String get jamBusyHost => 'Der Host hat bereits eine Jam laufen';

  @override
  String get jamWaitingHost => 'Warten, bis der Host annimmt…';

  @override
  String get jamFriendsTitle => 'Jam-Freunde';

  @override
  String get jamFriendsEmpty =>
      'Noch keine Freunde. Nach dem ersten angenommenen Beitritt speichern sich beide Geräte gegenseitig.';

  @override
  String get jamFriendRemove => 'Entfernen';

  @override
  String jamFriendRemoveTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get jamFriendRemoveBody =>
      'Ihr erkennt euch nicht mehr ohne Nachfrage. Dieses Gerät ändert seinen Ankündigungsschlüssel.';

  @override
  String get jamAutoAcceptFriends => 'Freunde ohne Nachfrage annehmen';

  @override
  String get jamAutoAcceptFriendsHint =>
      'Wird das Handy eines Freundes gestohlen, kann der Dieb in der Nähe deiner Jam beitreten.';

  @override
  String get jamFriendBadge => 'Freund';

  @override
  String get jamNearbyJoin => 'Einer Jam in der Nähe beitreten';

  @override
  String get jamBleTitle => 'Jams in der Nähe finden';

  @override
  String get jamBleBody12 =>
      'Android fragt nach der Berechtigung „Geräte in der Nähe“, um Jams per Bluetooth zu suchen und anzukündigen. Die App liest nicht, wo du bist.';

  @override
  String get jamBleBody11 =>
      'Die Standortberechtigung ist nötig: Android verlangt sie für die Bluetooth-Suche; die App liest nicht, wo du bist.';

  @override
  String get jamBleAllow => 'Erlauben';

  @override
  String get jamBleNotNow => 'Nicht jetzt';

  @override
  String get jamBleLocationOff =>
      'Schalte den Standort von Android ein: Er wird für die Bluetooth-Suche gebraucht. Bis dahin kannst du den Code oder den QR nutzen.';

  @override
  String get jamNearbyScanTitle => 'Jams in der Nähe suchen';

  @override
  String get jamNearbyScanHint => 'Per Bluetooth, nur bei geöffneter App';

  @override
  String get streamCardsUnavailable => 'Nicht verfügbar';

  @override
  String get streamCardsUnavailableBody =>
      'Text, Wissenswertes und Credits zu diesem Titel sind nicht angekommen. Das kann am Netz oder an der Quelle liegen.';

  @override
  String get closeKeyboard => 'Tastatur schließen';

  @override
  String get loadingContent => 'Wird geladen…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ wählt $count Titel aus…',
      one: 'Casuale+ wählt 1 Titel aus…',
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
  String get closeSearch => 'Suche schließen';

  @override
  String get librarySearchHint => 'Bibliothek durchsuchen';

  @override
  String get genreMixTag => 'Vorgeschlagen';

  @override
  String get genreMixOffJam => 'Vorschläge aus: Jam läuft';

  @override
  String get genreMixOffMetered => 'Vorschläge aus: mobile Daten';

  @override
  String get genreMixOffOffline => 'Vorschläge aus: kein Netz';

  @override
  String get genreMixOffNoTool => 'Vorschläge aus: Online-Werkzeug fehlt';

  @override
  String get genreMixOffRateLimited => 'Vorschläge pausiert: zu viele Anfragen';

  @override
  String get playerEmptyTitle => 'Nichts in Wiedergabe';

  @override
  String get playerEmptyHint => 'Wähle, womit es weitergeht.';

  @override
  String get playerEmptyNoQueue => 'Wähle einen Titel zum Starten';

  @override
  String playerLastQueue(String name) {
    return 'Letzte Warteschlange: $name';
  }

  @override
  String get playerResumeLastQueue => 'Letzte Warteschlange fortsetzen';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ der Bibliothek';

  @override
  String get playerShufflePlusLibrarySub =>
      'Deine Bibliothek zufällig, mit Vorschlägen';

  @override
  String get playerRecentlyAdded => 'Zuletzt hinzugefügt';

  @override
  String get recogTitle => 'Zu bestätigen';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Korrekturvorschläge. Prüfe sie einzeln oder nimm alle an.',
      one: '1 Korrekturvorschlag',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Alle annehmen ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Korrekturen angenommen',
      one: '1 Korrektur angenommen',
    );
    return '$_temp0. Dateien werden im Hintergrund aktualisiert.';
  }

  @override
  String get recogNoProposalsHint => 'Es gibt nichts mehr zu prüfen.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'Das Protokoll behält die letzten 30 Tage. Gehörtes steht nicht hier, sondern im Verlauf.';

  @override
  String get logPickEntry => 'Wähle einen Eintrag, um Details zu sehen.';

  @override
  String get logClearMenu => 'Protokoll leeren';

  @override
  String get logPauseAll => 'Alle anhalten';

  @override
  String get logCancelAll => 'Alle abbrechen';

  @override
  String get logImportsActionFailed =>
      'Der Vorgang ist bei einigen Importen fehlgeschlagen (Details in der Diagnosedatei)';

  @override
  String get logCancelAllTitle => 'Alle Importe abbrechen?';

  @override
  String get logCancelAllBody =>
      'Laufende Importe werden endgültig beendet. Bereits geladene Titel bleiben erhalten.';

  @override
  String get logCancelAllConfirm => 'Alle abbrechen';

  @override
  String get logClearTitle => 'Protokoll leeren?';

  @override
  String get logClearConfirm => 'Leeren';

  @override
  String get logPendingSub =>
      'Vorschläge der App: zu prüfen, sie stehen nicht im Protokoll';

  @override
  String get logHowTitle => 'So behebst du es';

  @override
  String get logTechTitle => 'Technische Details';

  @override
  String get logOpenSongs => 'Titel ansehen';

  @override
  String logHowSettings(String settings, String page) {
    return 'Öffne $settings, dann „$page“.';
  }

  @override
  String logHowUpdate(String button) {
    return 'Tippe neben yt-dlp auf „$button“.';
  }

  @override
  String get logHowWait => 'Warte ein paar Minuten.';

  @override
  String get logHowOnline => 'Prüfe, ob du online bist.';

  @override
  String get logDlDone => 'Titel heruntergeladen';

  @override
  String get logDlFailed => 'Download fehlgeschlagen';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel heruntergeladen',
      one: '1 Titel heruntergeladen',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Titel anzeigen';

  @override
  String get logDlGroupHide => 'Titel ausblenden';

  @override
  String get logTransferDone => 'Titel gesendet';

  @override
  String get logTransferFailed => 'Senden fehlgeschlagen';

  @override
  String get logScanDone => 'Mediathek aktualisiert';

  @override
  String get logScanDoneSub => 'Alle Ordner geprüft.';

  @override
  String get logScanStopped => 'Scan angehalten';

  @override
  String get logScanFailed => 'Scan fehlgeschlagen';

  @override
  String get logStoppedSub => 'Es wurde vor dem Ende angehalten.';

  @override
  String get logFailedSub => 'Es wurde wegen eines Fehlers angehalten.';

  @override
  String get logEnrichDone => 'Anreicherung beendet';

  @override
  String get logEnrichInterrupted => 'Anreicherung unterbrochen';

  @override
  String get logEnrichInterruptedSub =>
      'Er wurde wegen eines Fehlers angehalten; das Erledigte bleibt gespeichert.';

  @override
  String get logBgDone => 'Texte und Cover hinzugefügt';

  @override
  String get logBgDoneSub => 'Vervollständigung im Hintergrund.';

  @override
  String get logBgStopped => 'Vervollständigung angehalten';

  @override
  String get logBgStoppedSub => 'Im Moment antwortet keine Quelle.';

  @override
  String get logBgFailed => 'Vervollständigung fehlgeschlagen';

  @override
  String get logBgFailedSub => 'Ein Fehler hat sie angehalten.';

  @override
  String get logSecondOpinion => 'Zweite Meinung von YouTube Music';

  @override
  String get logSecondOpinionSub => 'Die unsicheren Titel wurden geprüft.';

  @override
  String get logSecondOpinionFailed => 'Zweite Meinung unterbrochen';

  @override
  String get logCleanup => 'Duplikate gesucht';

  @override
  String get logCleanupSub => 'Die Titel der Mediathek wurden verglichen.';

  @override
  String get logGenres => 'Genres der Titel neu gelesen';

  @override
  String get logGenresSub =>
      'Die Tags der Titel wurden gelesen, um alle Genres zu finden.';

  @override
  String get logCountries => 'Länder der Künstler gesucht';

  @override
  String get logCountriesSub =>
      'Das Herkunftsland der Künstler in der Mediathek wurde gesucht.';

  @override
  String get logReleases => 'Neuerscheinungen geprüft';

  @override
  String get logReleasesSub =>
      'Neuerscheinungen der Künstler, denen du folgst, gesucht.';

  @override
  String get logPodcasts => 'Podcasts aktualisiert';

  @override
  String get logRadio => 'Sender geprüft';

  @override
  String get logTaskFailed => 'Aufgabe fehlgeschlagen';

  @override
  String logImportDone(String name) {
    return 'Playlist „$name“ importiert';
  }

  @override
  String logImportReady(String name) {
    return 'Playlist „$name“ bereit';
  }

  @override
  String get logImportFailed => 'Import fehlgeschlagen';

  @override
  String get logImportRate => 'Import von YouTube gebremst';

  @override
  String get logImportPaused => 'Import pausiert';

  @override
  String get logWhyToolMissing => 'Die Komponente zum Laden von YouTube fehlt.';

  @override
  String get logWhyToolOld =>
      'Die Komponente zum Laden von YouTube ist zu alt.';

  @override
  String get logWhyNetwork => 'Netzwerk nicht verfügbar.';

  @override
  String get logWhyRate => 'YouTube hat darum gebeten, langsamer zu machen.';

  @override
  String get logWhyFailing =>
      'Zu viele Fehler hintereinander: Sie wurde angehalten.';

  @override
  String get logCorrectionTitle => 'Titel und Künstler korrigiert';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$_temp0';
  }

  @override
  String logChipArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Künstler',
      one: '1 Künstler',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done von $total Titeln';
  }

  @override
  String logChipUpdated(int count) {
    return '$count aktualisiert';
  }

  @override
  String logChipNotFound(int count) {
    return '$count nicht gefunden';
  }

  @override
  String logChipNoResult(int count) {
    return '$count ohne Ergebnis';
  }

  @override
  String get logFileTitle => 'Korrektur gespeichert, Datei nicht aktualisiert';

  @override
  String get logHowFileMissing =>
      'Prüfe, ob der Titel noch in seinem Ordner liegt.';

  @override
  String get logHowFileReadOnly =>
      'Hebe den Schreibschutz der Datei oder ihres Ordners auf und korrigiere den Titel erneut.';

  @override
  String get logHowFileRetry =>
      'Prüfe, ob genug Speicherplatz frei ist und die Datei nicht benutzt wird, und korrigiere den Titel erneut.';

  @override
  String get logClearBody =>
      'Alle Einträge werden gelöscht und fertige Downloads aus der Liste entfernt. Korrekturen lassen sich danach nicht mehr wiederherstellen. Deine Titel bleiben, wo sie sind.';

  @override
  String logHowResume(String button) {
    return 'Tippe in der Aktivitätsliste beim pausierten Import auf „$button“.';
  }

  @override
  String get logEnrichStopped => 'Anreicherung angehalten';

  @override
  String logCorrectionSem(String from, String to) {
    return 'Von $from zu $to';
  }

  @override
  String get smartAll => 'Alle Bedingungen';

  @override
  String get smartAny => 'Mindestens eine';

  @override
  String get smartAllNote => 'Titel müssen allen Filtern entsprechen.';

  @override
  String get smartAnyNote => 'Ein passender Filter genügt.';

  @override
  String get smartAddFilter => 'Filter hinzufügen';

  @override
  String get smartGroupMusic => 'Musik';

  @override
  String get smartGroupListening => 'Hören';

  @override
  String get smartGroupFile => 'Datei';

  @override
  String get smartFieldAlbumArtist => 'Albuminterpret';

  @override
  String get smartFieldCountry => 'Nationalität';

  @override
  String get smartFieldPlays => 'Wiedergaben';

  @override
  String get smartFieldLastPlayed => 'Zuletzt gespielt';

  @override
  String get smartFieldAdded => 'Hinzugefügt';

  @override
  String get smartFieldBitrate => 'Datenrate';

  @override
  String get smartFieldFolder => 'Ordner';

  @override
  String get smartFlagLyrics => 'Mit Text';

  @override
  String get smartEnrichedOnly => 'Nur für angereicherte Titel';

  @override
  String get smartInclude => 'Einschließen';

  @override
  String get smartExclude => 'Ausschließen';

  @override
  String get smartPickValues => 'Werte wählen';

  @override
  String get smartAddValue => 'Hinzufügen';

  @override
  String get smartValueHint => 'Wert eingeben';

  @override
  String get smartDone => 'Fertig';

  @override
  String get smartIncomplete =>
      'Unvollständig: ergänze oder entferne ihn, um zu speichern.';

  @override
  String get smartRemoveFilter => 'Filter entfernen';

  @override
  String smartRemoveValue(String value) {
    return '$value entfernen';
  }

  @override
  String get smartFrom => 'Von';

  @override
  String get smartTo => 'Bis';

  @override
  String get smartMoreThan => 'Mehr als';

  @override
  String get smartLessThan => 'Weniger als';

  @override
  String get smartEqualTo => 'Gleich';

  @override
  String get smartAgeRecent => 'In den letzten';

  @override
  String get smartAgeOlder => 'Seit mehr als';

  @override
  String get smartDays => 'Tage';

  @override
  String get smartMinutes => 'Minuten';

  @override
  String get smartContains => 'Enthält';

  @override
  String get smartAdvancedNote => 'Der Regeltext, nur zum Lesen.';

  @override
  String get smartNotVisual =>
      'Diese Regel ist für den Filter-Editor zu verschachtelt. Sie bleibt, wie sie ist: Du siehst sie unter Erweitert, und unverändert gespeichert ändert sie sich nicht.';

  @override
  String get smartNoFilters => 'Füge einen Filter hinzu, um zu beginnen.';

  @override
  String get smartLimitShort => 'Limit';

  @override
  String get smartIs => 'Ist';

  @override
  String get smartRestart => 'Mit Filtern neu beginnen';

  @override
  String get smartRestarted => 'Regel geleert';

  @override
  String get smartCountError => 'Anzahl nicht verfügbar. Prüfe die Regeln.';

  @override
  String artistMergedNote(int count) {
    return '$count Profile zusammengeführt';
  }

  @override
  String get artistSplit => 'Profile trennen';

  @override
  String get artistMergeWith => 'Zusammenführen mit…';

  @override
  String artistSameWarn(String name) {
    return 'Das scheint derselbe Künstler wie ein anderes Profil zu sein ($name).';
  }

  @override
  String get artistMergeYes => 'Zusammenführen';

  @override
  String get artistNotSame => 'Sind verschieden';

  @override
  String get artistMerged => 'Profile zusammengeführt.';

  @override
  String get artistSplitDone => 'Profile getrennt.';

  @override
  String get artistNotSameDone =>
      'Okay, ich frage für diese beiden Profile nicht mehr nach.';

  @override
  String get artistMergePick => 'Welches Profil?';

  @override
  String get mergedSheetTitle => 'Vereinte Profile';

  @override
  String get artistMainProfile => 'Haupt';

  @override
  String artistOtherProfileOf(String name) {
    return 'Weiteres Profil von $name';
  }

  @override
  String get artistSeparate => 'Trennen';

  @override
  String get artistSeparated => 'Profil getrennt.';

  @override
  String get settingsMergedArtists => 'Vereinte Künstler';

  @override
  String get settingsMergedArtistsHint =>
      'Vereinte Profile ansehen und trennen oder die „Verschieden“-Markierungen entfernen.';

  @override
  String get mergedArtistsEmpty => 'Keine vereinten Künstler.';

  @override
  String get mergedArtistsEmptyHelp =>
      'Wenn du zwei Profile desselben Künstlers vereinst, erscheinen sie hier.';

  @override
  String get mergedArtistsSplitAll => 'Alle trennen';

  @override
  String get notSameTitle => 'Als verschieden markiert';

  @override
  String get notSameRemove => 'Entfernen';

  @override
  String get podcastSearchLens => 'Podcasts suchen';

  @override
  String get podcastSubscribedLabel => 'Gefolgt';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'Die Charts antworten nicht. Das passiert, es liegt nicht an dir.';

  @override
  String get podcastNoFeed => 'Apple hat keinen Feed für diesen Podcast.';

  @override
  String get podcastGenreArts => 'Kunst';

  @override
  String get podcastGenreBusiness => 'Wirtschaft';

  @override
  String get podcastGenreComedy => 'Comedy';

  @override
  String get podcastGenreEducation => 'Bildung';

  @override
  String get podcastGenreKids => 'Kinder & Familie';

  @override
  String get podcastGenreHealth => 'Gesundheit & Fitness';

  @override
  String get podcastGenreTvFilm => 'TV & Film';

  @override
  String get podcastGenreMusic => 'Musik';

  @override
  String get podcastGenreNews => 'Nachrichten';

  @override
  String get podcastGenreReligion => 'Religion & Spiritualität';

  @override
  String get podcastGenreScience => 'Wissenschaft';

  @override
  String get podcastGenreSports => 'Sport';

  @override
  String get podcastGenreTechnology => 'Technologie';

  @override
  String get podcastGenreSociety => 'Gesellschaft & Kultur';

  @override
  String get podcastGenreGovernment => 'Regierung';

  @override
  String get podcastGenreHistory => 'Geschichte';

  @override
  String get podcastGenreTrueCrime => 'True Crime';

  @override
  String podcastSubscribeTo(String name) {
    return '$name folgen';
  }

  @override
  String get searchSimilarLooking => 'Suche ähnliche Titel …';

  @override
  String searchSimilarQueued(String title) {
    return 'Warteschlange: «$title» und ähnliche Titel';
  }

  @override
  String searchSimilarNone(String title) {
    return 'Keine ähnlichen Titel: nur «$title» läuft';
  }

  @override
  String get searchSeeQueue => 'Warteschlange ansehen';

  @override
  String queueSimilarTo(String title) {
    return 'Ähnlich wie «$title»';
  }

  @override
  String get queueSimilarTag => 'YouTube-Music-Radio';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Titel',
      one: '1 Titel',
    );
    return '$_temp0, $owned schon in der Mediathek';
  }

  @override
  String get queueSimilarSearching => 'Suche ähnliche Titel …';

  @override
  String get dislikeSheetTitle =>
      'Gefällt dir der Titel oder der Künstler nicht?';

  @override
  String get dislikeSheetTrack => 'Nur dieser Titel';

  @override
  String dislikeSheetTrackHint(String title) {
    return '„$title“ kommt nicht wieder, außer er ist sehr nah an dem, was du hörst.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'Alles von $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'Kein Titel von $artist wird dir mehr vorgeschlagen.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist wird dir nicht mehr vorgeschlagen';
  }

  @override
  String get artistBlockedLabel => 'Künstler blockiert';

  @override
  String dislikesBlockedOn(String date) {
    return 'Ausgeschlossen am $date';
  }

  @override
  String get podcastFollow => 'Folgen';

  @override
  String get podcastFollowing => 'Gefolgt';

  @override
  String podcastFollowLabel(String name) {
    return '$name folgen';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return '$name nicht mehr folgen';
  }

  @override
  String get podcastPreviewNote =>
      'Vorschau: Du folgst dem Podcast noch nicht. Folgen werden gestreamt.';

  @override
  String get podcastPreviewFollowed =>
      'Jetzt in deinen Podcasts. Deine Hörposition bleibt gespeichert.';

  @override
  String get podcastFollowedMsg => 'Zu deinen Podcasts hinzugefügt';

  @override
  String get podcastUnfollowedMsg =>
      'Du folgst dem Podcast nicht mehr. Folgen bleiben abspielbar';

  @override
  String podcastPlayStream(String title) {
    return 'Als Stream abspielen: $title';
  }

  @override
  String get podcastStreamUnavailable =>
      'Dieser Podcast lässt sich noch nicht streamen.';

  @override
  String get podcastUnfollowTitle => 'Nicht mehr folgen?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast $count heruntergeladene Folgen. Behalten oder löschen?',
      one: 'Du hast 1 heruntergeladene Folge. Behalten oder löschen?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Behalten';

  @override
  String get podcastDeleteDownloads => 'Löschen';

  @override
  String get lyricsWrite => 'Schreiben';

  @override
  String get lyricsEdit => 'Songtext bearbeiten';

  @override
  String get lyricsDelete => 'Songtext löschen';

  @override
  String get lyricsSyncSwitch => 'Synchronisierter Songtext';

  @override
  String get lyricsEditorTitle => 'Songtext des Titels';

  @override
  String get lyricsEditorLabel => 'Hier einfügen oder schreiben';

  @override
  String get lyricsEditorHint =>
      'Songtext schreiben oder einfügen, eine Zeile pro Vers.';

  @override
  String get lyricsEditorInfo =>
      'Beginnen die Zeilen mit einer Zeit, etwa [01:23.45], wird der Text als synchronisiert erkannt und läuft mit dem Titel mit. Sonst bleibt er einfacher Text. Wenn du ihn hier speicherst, ersetzt ihn die automatische Suche nicht.';

  @override
  String get lyricsEditorSaveA11y => 'Songtext speichern';

  @override
  String get lyricsDetectNone => 'Noch nichts zu speichern';

  @override
  String lyricsDetectSynced(int count) {
    return 'Als synchronisiert erkannt: $count Zeilen mit Zeit';
  }

  @override
  String get lyricsDetectPlain => 'Einfacher Text, ohne Zeiten';

  @override
  String get lyricsEmptyWarn => 'Schreibe etwas, bevor du speicherst';

  @override
  String get lyricsSavedSynced => 'Songtext gespeichert, synchronisiert';

  @override
  String get lyricsSavedPlain => 'Songtext gespeichert, einfacher Text';

  @override
  String get lyricsDeleted => 'Songtext gelöscht';

  @override
  String get lyricsSyncedKept =>
      'Die synchronisierte Version bleibt gespeichert: Im Menü wieder einschalten.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Ordner $name im Dateimanager öffnen. $path';
  }

  @override
  String get memoryOpenFolderFailed =>
      'Ordner lässt sich nicht öffnen: Pfad kopiert';

  @override
  String get lyricsSyncStateOn => 'an';

  @override
  String get lyricsSyncStateOff => 'aus';

  @override
  String get lyricsDeleteFailed => 'Songtext konnte nicht gelöscht werden';

  @override
  String get lyricsSaveFailed => 'Songtext konnte nicht gespeichert werden';

  @override
  String get daylistSlot0 => 'Früher Morgen';

  @override
  String get daylistSlot1 => 'Später Vormittag';

  @override
  String get daylistSlot2 => 'Früher Nachmittag';

  @override
  String get daylistSlot3 => 'Später Nachmittag';

  @override
  String get daylistSlot4 => 'Abend';

  @override
  String get daylistSlot5 => 'Später Abend';

  @override
  String get daylistSlot6 => 'Nacht';

  @override
  String get daylistSlot7 => 'Tiefe Nacht';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, jetzt';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return 'Daylist: $name. $_temp0. Wird um $time aktualisiert';
  }

  @override
  String get daylistPlay => 'Daylist abspielen';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Wird um $time mit „$slot“ aktualisiert';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nur $count Titel: Die Bibliothek hat wenige für diese Tageszeit.',
      one: 'Nur 1 Titel: Die Bibliothek hat wenige für diese Tageszeit.',
    );
    return '$_temp0';
  }

  @override
  String daylistSuggestedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Vorschläge',
      one: '1 Vorschlag',
    );
    return '$_temp0 von YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Daylist-Einstellungen';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'Eine Playlist mit 50 Titeln, die sich mit jeder Tageszeit ändert. Tippe auf eine Zeitspanne, um Genres zu wählen.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeitspannen an',
      one: '1 Zeitspanne an',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, Anteil $percent%';
  }

  @override
  String get daylistSlotOff => 'Aus';

  @override
  String get daylistTooFewWarn =>
      'Weniger als 15 Titel: Es wird keine Daylist erstellt';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, an';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, aus';
  }

  @override
  String get daylistResetAll => 'Standardwerte wiederherstellen';

  @override
  String get daylistResetTitle => 'Alles wiederherstellen?';

  @override
  String get daylistResetBody =>
      'Zeiten, Genres, Filter und Anteile aller Zeitspannen kehren zu den Standardwerten zurück. Bereits erstellte Daylists bleiben bis zum nächsten Wechsel.';

  @override
  String get daylistResetGo => 'Wiederherstellen';

  @override
  String get daylistSlotSwitch => 'Daylist in dieser Zeitspanne';

  @override
  String daylistRegenAt(Object time) {
    return 'Wird um $time neu erstellt';
  }

  @override
  String get daylistNoCard => 'Keine Karte auf Start';

  @override
  String get daylistStartsAt => 'Beginnt um';

  @override
  String daylistEndsAt(Object time) {
    return 'Endet um $time';
  }

  @override
  String get daylistEarlier => 'Eine Stunde früher';

  @override
  String get daylistLater => 'Eine Stunde später';

  @override
  String get daylistPrefer => 'Genres';

  @override
  String get daylistAvoid => 'Zu meidende Genres';

  @override
  String get daylistAdd => 'Hinzufügen';

  @override
  String get daylistAddPrefer => 'Bevorzugtes Genre hinzufügen';

  @override
  String get daylistAddAvoid => 'Zu meidendes Genre hinzufügen';

  @override
  String daylistAddNamed(Object genre) {
    return '$genre hinzufügen';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, bevorzugt, zum Entfernen tippen';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, gemieden, zum Entfernen tippen';
  }

  @override
  String get daylistShare => 'Anteil Online-Vorschläge';

  @override
  String get daylistShareFrom => 'Vorschläge von YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own eigene + $suggested vorgeschlagen';
  }

  @override
  String get daylistResetSlot =>
      'Diese Zeitspanne auf Standardwerte zurücksetzen';

  @override
  String get romanization => 'Transliteration';

  @override
  String get romanizationEdit => 'Transliteration bearbeiten';

  @override
  String get romanizationDelete => 'Transliteration löschen';

  @override
  String get romanizationDeleted => 'Transliteration gelöscht';

  @override
  String get romanizationDeleteFailed =>
      'Transliteration konnte nicht gelöscht werden';

  @override
  String get romanizationSaveFailed =>
      'Transliteration konnte nicht gespeichert werden';

  @override
  String get romanizationEditorTitle => 'Transliteration des Songtexts';

  @override
  String get romanizationEditorLabel => 'Eine Zeile pro Zeile des Songtexts';

  @override
  String get romanizationEditorHint =>
      'Schreibe die Transliteration, eine Zeile pro Zeile des Songtexts.';

  @override
  String get romanizationEditorInfo =>
      'Die Zeilen folgen der Reihenfolge des Songtexts; lass eine Zeile leer, wenn sie keine Transliteration hat. Was du hier schreibst, hat Vorrang vor einer gefundenen.';

  @override
  String get romanizationEmptyWarn => 'Nichts zu speichern';

  @override
  String get romanizationSaveA11y => 'Transliteration speichern';

  @override
  String get romanizationSaved => 'Transliteration gespeichert';

  @override
  String get romanizationUnavailable =>
      'Transliteration für diesen Text nicht verfügbar';

  @override
  String get romanizationDownloading => 'Chinesisches Wörterbuch wird geladen…';

  @override
  String get chineseDictionary => 'Chinesisches Wörterbuch';

  @override
  String get chineseDictionaryDownload => 'Herunterladen';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, das chinesische Wörterbuch von MDBG für die Transliteration. Lizenz CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Quelle: https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody => 'Deine Änderungen wurden nicht gespeichert.';

  @override
  String get queueUpNext => 'Als Nächstes in der Warteschlange';

  @override
  String get downloadedNoPlaylist => 'Heruntergeladen, ohne Playlist';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Jeder heruntergeladene Titel ist schon in einer Playlist';

  @override
  String get pauseOnZeroVolume => 'Pausieren, wenn die Lautstärke auf null ist';

  @override
  String get extMatching => 'wird zugeordnet';

  @override
  String get extFindByHand => 'Von Hand suchen';

  @override
  String get extNotFoundLabel => 'nicht gefunden, von Hand suchen';

  @override
  String get extDownloadAll => 'Alle herunterladen';

  @override
  String get extNotPublic =>
      'Diese Playlist ist nicht öffentlich oder existiert nicht';

  @override
  String get extUnreadable =>
      'Ich kann diese Playlist nicht lesen (die Seite hat sich geändert)';

  @override
  String get extExportifyFull => 'Komplette Playlist mit Exportify importieren';

  @override
  String extTruncated(int count) {
    return 'Ich zeige die ersten $count Titel.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'Wird die Lautstärke wieder erhöht, läuft die Musik weiter, aber nur, wenn diese Funktion sie angehalten hat.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Position $n von $total';
  }

  @override
  String get queueReorderHandle => 'Zum Sortieren ziehen';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ergebnisse',
      one: '1 Ergebnis',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Gespeichert als «$name»';
  }

  @override
  String get extSaveNothing => 'Noch kein Titel zum Speichern bereit';

  @override
  String get shareLinkInvalid => 'Dieser Freigabelink ist ungültig';

  @override
  String get shareImportBusy => 'Ein Import läuft bereits';

  @override
  String get shareImportNeedsYoutube =>
      'Zum Hören brauchst du die Vollversion von FreeKmusic.';

  @override
  String get shareImportOffline =>
      'Zum Importieren der Titel ist eine Verbindung nötig';

  @override
  String get shareImportNetwork =>
      'Prüfe die Verbindung und versuche es erneut';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return 'Suche $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Gespeichert als «$name»: $found von $total';
  }

  @override
  String get extRefresh => 'Aktualisieren';

  @override
  String shazamAdded(String title) {
    return 'Zu Da Shazam hinzugefügt: $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Schon in Da Shazam: $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'Auf YouTube Music nicht gefunden: $title';
  }

  @override
  String get shazamOffline =>
      'Keine Verbindung: der Shazam-Titel wurde nicht hinzugefügt.';

  @override
  String get ytErrInternal =>
      'Interner App-Fehler (nicht YouTube): App neu starten und erneut versuchen';

  @override
  String get activityYtDlp => 'yt-dlp wird geladen';

  @override
  String get ytDlpMissingBanner =>
      'yt-dlp fehlt: es wird für Online-Suche und Downloads gebraucht';

  @override
  String get csvImportNoPortal =>
      'Der Dateiauswahldialog antwortet nicht: installiere xdg-desktop-portal-gtk (oder xdg-desktop-portal-kde) und starte die Sitzung neu';

  @override
  String get logPlayFailed => 'Wiedergabe fehlgeschlagen';

  @override
  String logPlayFailedSub(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get chartGenrePop => 'Pop';

  @override
  String get chartGenreRap => 'Rap & Hip-Hop';

  @override
  String get chartGenreRock => 'Rock';

  @override
  String get chartGenreDance => 'Dance & Elektronisch';

  @override
  String get chartGenreRnb => 'R&B & Soul';

  @override
  String get chartGenreLatin => 'Latin & Reggaeton';

  @override
  String get chartGenreItalian => 'Italienisch';

  @override
  String get chartGenreIndie => 'Indie & Alternative';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Klassik';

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
    return 'Deezer-Charts, aktualisiert $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Apple-Music-Charts, $country, aktualisiert $when';
  }

  @override
  String get chartGridTitle => 'Top 20 nach Genre';

  @override
  String get chartCountryTitle => 'Land der Charts';

  @override
  String get chartCountryAuto => 'Automatisch (Region des Geräts)';

  @override
  String get storageWhere => 'Wo du deine Musik aufbewahrst';

  @override
  String get storageModeDevice => 'Auf dem Gerät';

  @override
  String get storageModeStream => 'Streaming';

  @override
  String get downloadFolder => 'Wo Downloads gespeichert werden';

  @override
  String get downloadFolderDefault => 'Der Musik-Ordner (Standard)';

  @override
  String get downloadFolderReset => 'Zurück zum Standardordner';

  @override
  String get downloadMemory => 'Speicher für Downloads';

  @override
  String get downloadMemoryInternal => 'Interner Speicher';

  @override
  String downloadMemorySd(String name) {
    return 'SD-Karte ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'SD-Karte nicht eingelegt ($name)';
  }

  @override
  String get downloadMemoryRestart =>
      'Die Änderung gilt ab dem nächsten Start.';

  @override
  String get downloadMemorySdLegacy =>
      'Unter dieser Android-Version liegen die Dateien auf der SD-Karte im App-Ordner und verschwinden beim Deinstallieren der App.';

  @override
  String get onboardingStorageSdHint =>
      'Downloads und Cache auf der SD-Karte speichern.';

  @override
  String get onboardingStorageTitle => 'Wo bewahrst du deine Musik auf?';

  @override
  String get onboardingStorageBody =>
      'Behalte Titel als Dateien auf dem Gerät oder speichere sie und höre sie per Streaming. Du kannst das jederzeit in den Einstellungen ändern.';

  @override
  String onboardingStorageFree(String size) {
    return 'Freier Speicher: $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '„Hinzufügen“ lädt die Datei herunter: Sie bleibt auf dem Gerät und spielt auch ohne Netz.';

  @override
  String get onboardingStorageStreamHint =>
      '„Hinzufügen“ speichert den Titel ohne Datei in der Bibliothek: Er wird gestreamt und braucht wenig Platz.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count von $total Titeln verfügbar',
      one: '1 von $total Titeln verfügbar',
    );
    return 'Ohne Netz: $_temp0';
  }

  @override
  String get addToLibrary => 'Zur Bibliothek hinzufügen';

  @override
  String get ytDownloadOnDevice => 'Auf das Gerät herunterladen';

  @override
  String get libraryFilterLabel => 'Bibliotheksfilter';

  @override
  String get libraryAddFailed =>
      'Der Titel konnte nicht zur Mediathek hinzugefügt werden';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added zur Mediathek hinzugefügt, $failed fehlgeschlagen';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel zur Mediathek hinzugefügt',
      one: '1 Titel zur Mediathek hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added zur Mediathek hinzugefügt, $skipped bereits vorhanden oder in Arbeit';
  }

  @override
  String get noStreamedTracks =>
      'Keine Streaming-Titel. Nutze „Zur Mediathek hinzufügen“ bei einem Online-Titel.';

  @override
  String get autoBackup => 'Automatisches Backup';

  @override
  String get autoBackupHint =>
      'Einmal pro Woche wird ein Backup im gewählten Ordner gespeichert; die letzten 3 bleiben erhalten.';

  @override
  String get autoBackupFolder => 'Backup-Ordner';

  @override
  String get autoBackupNever => 'nie';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, zuletzt: $last';
  }

  @override
  String get logBackup => 'Automatisches Backup';

  @override
  String get logBackupSub => 'Im gewählten Ordner gespeichert.';

  @override
  String get autoBackupHintAndroid =>
      'Backups landen in Dokumente/FreeKmusic: Kopiere sie an einen anderen Ort, um sie zu sichern.';

  @override
  String get logBackupFailed => 'Automatisches Backup fehlgeschlagen';

  @override
  String get qualityDownload => 'Download-Qualität';

  @override
  String get qualityStream => 'Streaming-Qualität';

  @override
  String get qualityHigh => 'Hoch';

  @override
  String get qualityMedium => 'Mittel (~128 kbps)';

  @override
  String get qualityLow => 'Niedrig (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Speicher freigeben';

  @override
  String get freeSpaceIntro =>
      'Diese Titel werden zu Streams: die Datei wird gelöscht, Favoriten, Playlists und Wiedergaben bleiben.';

  @override
  String get freeSpaceStale => 'Seit 90 Tagen nicht gehört';

  @override
  String get freeSpaceOthers => 'Andere Downloads';

  @override
  String freeSpaceAll(int n, String size) {
    return 'Alle Downloads ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return '$size freigeben';
  }

  @override
  String get freeSpaceEmpty => 'Keine Downloads zum Freigeben.';

  @override
  String get freeSpaceBusy =>
      'Ein Scan läuft: versuche es nach dem Ende erneut.';

  @override
  String get freeSpaceConfirmTitle => 'Speicher freigeben?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel werden zu Streams und ihre Dateien werden gelöscht.',
      one: '1 Titel wird zum Stream und seine Datei wird gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel freigegeben',
      one: '1 Titel freigegeben',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel wurden nicht freigegeben: die Dateien sind noch da.',
      one: '1 Titel wurde nicht freigegeben: die Datei ist noch da.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel werden geladen',
      one: '1 Titel wird geladen',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Schon alles offline';

  @override
  String logVanishedReplaced(String name) {
    return 'Titel ersetzt: $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Titel nicht mehr verfügbar: $name';
  }

  @override
  String get karaoke => 'Karaoke';

  @override
  String get karaokeVoice => 'Stimme';

  @override
  String karaokePercent(int percent) {
    return '$percent %';
  }

  @override
  String karaokePill(int percent) {
    return 'Stimme $percent %';
  }

  @override
  String get karaokeBypassed => 'Aus bei Episoden und Radio';

  @override
  String get karaokeHighQualityNote =>
      'Trennung auf dem Telefon, etwa 1–2 Minuten.';

  @override
  String get karaokeHighQualityModel => 'Modell wird geladen';

  @override
  String get karaokeHighQualitySeparating => 'Trennung auf dem Telefon';

  @override
  String get karaokeHighQualityWaiting => 'Wartet auf den Download des Titels';

  @override
  String get karaokeHighQualityFailed =>
      'Trennung fehlgeschlagen: das Original spielt weiter.';

  @override
  String get showKaraoke => 'Karaoke anzeigen';

  @override
  String get showKaraokeHint => 'Die Mikrofontaste im Player';

  @override
  String karaokeCostModel(int mb) {
    return 'Lädt beim ersten Mal $mb MB herunter';
  }

  @override
  String get karaokeCostTrack =>
      'Der Titel muss vollständig heruntergeladen werden';

  @override
  String get karaokeStart => 'Starten';

  @override
  String get karaokeRetry => 'Wiederholen';

  @override
  String get grantPermission => 'Erlauben';

  @override
  String get audioPermissionBanner =>
      'Ohne die Berechtigung zum Lesen von Audio sieht FreeKmusic deine Musik nicht.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel können nicht abgespielt werden',
      one: '1 Titel kann nicht abgespielt werden',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder =>
      'Karaoke seit 20 Minuten an, ohne genutzt zu werden';

  @override
  String get karaokeTurnOff => 'Ausschalten';

  @override
  String get instrumentalTrack => 'Instrumentalstück';

  @override
  String get backupContents =>
      'Das Backup enthält: Bibliothek, Cover, Playlists (auch intelligente) und Favoriten, Wiedergaben, Songtexte, Radios, Podcasts, gefolgte Künstler, Einstellungen und Designs. Die Musik selbst ist nicht dabei.';

  @override
  String get backupExportPlaylists => 'Playlists exportieren';

  @override
  String get backupExportPlaylistsHint =>
      'Eine Datei pro Playlist, zur Nutzung anderswo.';

  @override
  String get backupImportPlaylists => 'Playlists importieren';

  @override
  String get backupImportPlaylistsHint => 'Aus einer Playlist-Datei (CSV).';

  @override
  String get restoreRestarting =>
      'Bereit: Die App startet neu, um die Wiederherstellung abzuschließen.';

  @override
  String get restoreSearchOnline => 'Online suchen';

  @override
  String get restoreListCopied => 'Liste in die Zwischenablage kopiert';

  @override
  String get deselectAll => 'Alle abwählen';

  @override
  String get downloadBarDone => 'Heruntergeladen';

  @override
  String downloadBarProgress(int percent) {
    return 'Lade herunter… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Dateien auch herunterladen';

  @override
  String get csvImportDownloadTooHint =>
      'Titel werden normalerweise nur zum Streamen gespeichert, ohne Datei. Eingeschaltet werden sie auch auf das Gerät geladen.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'Heruntergeladene Titel landen im Ordner FreeKmusic, innerhalb des hier gewählten Ordners.';

  @override
  String get albumMissingTitle => 'Weitere Titel des Albums';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Streaming-Titel',
      one: '1 Streaming-Titel',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel',
      one: '1 Titel',
    );
    return 'Du nutzt mobile Daten. $_temp0, etwa $mb MB: herunterladen?';
  }

  @override
  String get modelsTitle => 'Geladene Übersetzungen und Wörterbücher';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count installiert, $size',
      one: '1 installiert, $size',
      zero: 'Nichts installiert',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Belegter Speicher: $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Installiert, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'Nicht installiert, etwa $size';
  }

  @override
  String get modelsDownloading => 'Wird geladen…';

  @override
  String get modelsQueued => 'In der Warteschlange';

  @override
  String get modelsOffline =>
      'Zum Herunterladen der Modelle ist eine Verbindung nötig.';

  @override
  String get modelsLoadFailed => 'Die Modelle konnten nicht gelesen werden.';

  @override
  String get modelsCancelled =>
      'Abgebrochen. Ein bereits gestarteter Sprachdownload lässt sich nicht stoppen.';

  @override
  String modelsDeleteOne(String name) {
    return '$name löschen';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Auswahl laden ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Auswahl löschen ($count)';
  }

  @override
  String get modelsDownloadTitle => 'Ausgewählte Modelle laden?';

  @override
  String modelsDownloadBody(String size) {
    return 'Es werden etwa $size geladen.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'Du nutzt mobile Daten. Es werden etwa $size geladen: fortfahren?';
  }

  @override
  String get modelsDeleteTitle => 'Ausgewählte Modelle löschen?';

  @override
  String modelsDeleteBody(String size) {
    return 'Es werden etwa $size frei. Du kannst sie hier erneut laden.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Download fehlgeschlagen: $name. Prüfe die Verbindung und versuche es erneut.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'Löschen nicht möglich: $name. Versuche es erneut.';
  }

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists entfernt',
      one: '1 Playlist entfernt',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Favoriten hinzugefügt',
      one: '1 Favorit hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Favoriten entfernt',
      one: '1 Favorit entfernt',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel gespeichert',
      one: '1 Titel gespeichert',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus den gespeicherten entfernt',
      one: '1 Titel aus den gespeicherten entfernt',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Herzen hinzugefügt',
      one: '1 Herz hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Herzen entfernt',
      one: '1 Herz entfernt',
    );
    return '$_temp0';
  }

  @override
  String syncTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songtexte',
      one: '1 Songtext',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiedergaben',
      one: '1 Wiedergabe',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'Eingehend: $items';
  }

  @override
  String get syncSettingsTitle =>
      'Abweichende Einstellungen (wähle, welche übernommen werden)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'hier: $local, dort: $remote';
  }

  @override
  String get syncOn => 'an';

  @override
  String get syncOff => 'aus';

  @override
  String get syncSettingUndo => 'Nach einer Aktion „Rückgängig“ zeigen';

  @override
  String get syncSettingSortDirection => 'Sortierrichtung';

  @override
  String get syncSettingShuffleEvery => 'Casuale+: wie oft ein Vorschlag';

  @override
  String get syncSettingCrossfade => 'Länge der Überblendung';

  @override
  String get syncRemovalNote =>
      'Einige Einträge werden aus der Bibliothek dieses Geräts entfernt. Dateien werden nie gelöscht.';

  @override
  String syncApplyRemoving(int count) {
    return 'Anwenden und $count entfernen';
  }

  @override
  String get syncNotMineNote =>
      'Es kommen nur Playlists an. Wenn du mehr erwartet hast, markiere dieses Gerät auch auf dem anderen als dein eigenes.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Synchronisiert: $count Einträge',
      one: 'Synchronisiert: 1 Eintrag',
      zero: 'Nichts zu synchronisieren',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return 'Version $version ist da';
  }

  @override
  String updateFrom(String version) {
    return 'von $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Aktualisieren ($size MB)';
  }

  @override
  String get updateSelfHint =>
      'Die App schließt sich, aktualisiert sich und öffnet sich neu. Deine Daten bleiben.';

  @override
  String get updateBrowserHint =>
      'Der Browser öffnet sich zum Herunterladen der Datei. Deine Daten bleiben.';

  @override
  String get updateKeepListening => 'Du kannst weiterhören.';

  @override
  String get updateHighlight => 'Neu im Fokus';

  @override
  String get updateAlsoHere => 'Auch in dieser Version';

  @override
  String updateFixes(int count) {
    return 'Korrekturen ($count)';
  }

  @override
  String get updateFixesGeneric => 'Korrekturen und Verbesserungen';

  @override
  String get updateAllChanges => 'Alle Änderungen auf GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Aktualisiert auf $version';
  }

  @override
  String get whatsNewSafe =>
      'Bibliothek, Playlists und Einstellungen sind unverändert.';

  @override
  String get whatsNewStart => 'Fertig';

  @override
  String get whatsNewTile => 'Neues in dieser Version';

  @override
  String get updateNews => 'Neuheiten';

  @override
  String get updateNew => 'neu';

  @override
  String get shareKindTrack => 'Titel';

  @override
  String get shareUntitled => 'Ohne Titel';

  @override
  String get libraryHistorySub => 'Zuletzt gehört';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Genres',
      one: '1 Genre',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien liegen außerhalb der Bibliotheksordner',
      one: 'Die Datei liegt außerhalb der Bibliotheksordner',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Zur Bibliothek hinzufügen';

  @override
  String get openPortalFile =>
      'Die Datei liegt außerhalb der Ordner, die die App lesen kann: Ordner über die Bibliothek hinzufügen';

  @override
  String get flatpakDataTitle => 'Daten einer anderen Version?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'Diese Flatpak-App nutzt einen eigenen, leeren Datenordner. Wenn du vorher AppImage oder deb benutzt hast, liegt deine Bibliothek in $oldDir. Schließe die App, füge diesen Befehl in einem Terminal (außerhalb von Flatpak) ein und öffne die App danach neu: Daten und Einstellungen landen in $newDir. Die App kopiert nichts von selbst.';
  }

  @override
  String get flatpakDataCopy => 'Befehl kopieren';

  @override
  String get updateFlatpakHint =>
      'Ich lade die Datei herunter; schließe dann die App und füge den Befehl in einem Terminal ein.';

  @override
  String tableSortBy(String column) {
    return 'Nach $column sortieren';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, aufsteigend';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, absteigend';
  }

  @override
  String get tableNumberColumn => 'Nummer';

  @override
  String get viewDensity => 'Rasterdichte';

  @override
  String get densitySmall => 'klein';

  @override
  String get densityMedium => 'mittel';

  @override
  String get densityLarge => 'groß';

  @override
  String get settingsPageShortcuts => 'Tastenkürzel';

  @override
  String get shortcutGroupPlayback => 'Wiedergabe';

  @override
  String get shortcutGroupNavigation => 'Navigation';

  @override
  String get shortcutGroupSearch => 'Suche';

  @override
  String get shortcutGroupApp => 'App';

  @override
  String get shortcutPlayPause => 'Wiedergabe oder Pause';

  @override
  String get shortcutPrevious => 'Vorheriger Titel';

  @override
  String get shortcutNext => 'Nächster Titel';

  @override
  String get shortcutVolumeDown => 'Leiser';

  @override
  String get shortcutVolumeUp => 'Lauter';

  @override
  String get shortcutBack => 'Zurück';

  @override
  String get shortcutForward => 'Vor';

  @override
  String get shortcutReload => 'Seite neu laden';

  @override
  String get shortcutSettings => 'Einstellungen öffnen';

  @override
  String get shortcutSearch => 'Zur Suche';

  @override
  String get shortcutPasteLink => 'Link suchen und einfügen';

  @override
  String get shortcutShowList => 'Liste der Tastenkürzel anzeigen';

  @override
  String get shortcutQuit => 'FreeKmusic beenden';

  @override
  String get shortcutKeySpace => 'Leertaste';

  @override
  String get trayPlayPause => 'Wiedergabe/Pause';

  @override
  String get trayNext => 'Nächster';

  @override
  String get trayShowHide => 'Anzeigen/Verbergen';

  @override
  String get trayQuit => 'Beenden';

  @override
  String get closeToTray =>
      'Beim Schließen des Fensters läuft die Musik weiter';

  @override
  String get closeToTrayHint =>
      'Das Schließen des Fensters lässt die Musik im Hintergrund weiterspielen, mit dem Menü im Infobereich. Unter Linux aus: GNOME zeigt den Infobereich nur mit der AppIndicator-Erweiterung.';

  @override
  String get closeToTrayUnavailable =>
      'Dieser Desktop hat keinen Infobereich: das Fenster wird immer geschlossen.';

  @override
  String get dropHint => 'Zum Abspielen loslassen';

  @override
  String get dropRejected => 'Nur Audiodateien ablegen, keine Ordner';

  @override
  String get playlistSearchOrCreate => 'Playlist suchen oder erstellen';

  @override
  String playlistCreateNamed(String name) {
    return '„$name“ erstellen';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Zu $n Playlists hinzufügen',
      one: 'Zu 1 Playlist hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Schon enthalten';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Zu $n Playlists hinzugefügt',
      one: 'Zu 1 Playlist hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'Keine Playlist namens „$name“';
  }

  @override
  String get playlistAddFailed =>
      'Titel konnten nicht zu einer Playlist hinzugefügt werden';

  @override
  String get smartMixSwitch => 'Ähnliche Titel hinzufügen, die du nicht hast';

  @override
  String get offerNothingToSend => 'Keiner dieser Titel kann gesendet werden';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent Titel',
      one: '1 Titel',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Dateien fehlen',
      one: '1 Datei fehlt',
    );
    return '$_temp0 von $total an $name gesendet: $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent Titel',
      one: '1 Titel',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Streams außer YouTube nicht sendbar',
      one: '1 Stream außer YouTube nicht sendbar',
    );
    return '$_temp0 von $total an $name gesendet: $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent Titel',
      one: '1 Titel',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n auf diesem Gerät nicht verfügbar',
      one: '1 auf diesem Gerät nicht verfügbar',
    );
    return '$_temp0 von $total an $name gesendet: $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent Titel',
      one: '1 Titel',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nicht sendbar',
      one: '1 nicht sendbar',
    );
    return '$_temp0 von $total an $name gesendet: $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'Playlist „$name“';
  }

  @override
  String continueOn(String name) {
    return 'Auf $name fortsetzen';
  }

  @override
  String continueFrom(String name) {
    return 'Hier von $name fortsetzen';
  }

  @override
  String get continueUnreachable => 'Nicht erreichbar';

  @override
  String get continueOutdated => 'App aktualisieren, um hier fortzusetzen';

  @override
  String get continueJamNote => 'Jam verlassen, um woanders fortzusetzen';

  @override
  String continueListeningOn(String name) {
    return 'Hört auf $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'Hört auf $name: Hier fortsetzen';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Hier fortsetzen: $track';
  }

  @override
  String continueArrived(String name) {
    return 'Weiter von $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel übersprungen',
      one: '1 Titel übersprungen',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'Weiter von $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Fortsetzen auf $name: erledigt';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name ist nicht erreichbar';
  }

  @override
  String continueFailRefused(String name) {
    return '$name hat abgelehnt';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name hat nicht rechtzeitig geantwortet';
  }

  @override
  String get continueFailBusy => 'Eine Übergabe läuft bereits';

  @override
  String continueFailOutdated(String name) {
    return 'App auf $name aktualisieren, um fortzusetzen';
  }

  @override
  String get continueFailNothing => 'Es läuft nichts';

  @override
  String continueSharingWith(String name) {
    return 'Ich teile Titel mit $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return 'Auf $name läuft $track';
  }

  @override
  String get continueSuggestionAction => 'Hier weiterhören';

  @override
  String get continueSuggestionDismiss => 'Nicht jetzt';

  @override
  String get continueSuggestSetting => 'Weiterhören hier vorschlagen';

  @override
  String get continueSuggestSettingHint =>
      'Zeigt einen Hinweis, wenn eines deiner anderen Geräte spielt';

  @override
  String get playlistDeleted => 'Playlist gelöscht';

  @override
  String get podcastDeleteFileTitle => 'Datei löschen?';

  @override
  String get podcastDeleteFileBody => 'Du kannst sie erneut herunterladen.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien löschen?',
      one: '1 Datei löschen?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody => 'Du kannst sie erneut herunterladen.';

  @override
  String get podcastDeleteFiles => 'Dateien löschen';

  @override
  String get podcastMarkHeardMany => 'Als gehört markieren';

  @override
  String get podcastMarkNotHeardMany => 'Als nicht gehört markieren';

  @override
  String get podcastStateStarted => 'Begonnen';

  @override
  String get podcastStateNotDownloaded => 'Nicht heruntergeladen';

  @override
  String get podcastNoDescription => 'Keine Beschreibung.';

  @override
  String get podcastFilterUnplayed => 'Nicht gehört';

  @override
  String get podcastFilterDownloaded => 'Heruntergeladen';

  @override
  String get podcastFilterStarted => 'Begonnen';

  @override
  String get podcastEpisodeSearchHint => 'Folgen durchsuchen';

  @override
  String get podcastOrderNewest => 'Neueste zuerst zeigen';

  @override
  String get podcastOrderOldest => 'Älteste zuerst zeigen';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien nicht gelöscht',
      one: '1 Datei nicht gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'Aktion bei einigen Folgen fehlgeschlagen';

  @override
  String get offlineAutoTitle => 'Titel der Listen automatisch laden';

  @override
  String get offlineAutoSub =>
      'Lädt die Titel der gewählten Listen selbst herunter, ohne mobile Daten';

  @override
  String get offlineBatteryNotice =>
      'Automatisches Herunterladen verbraucht Akku';

  @override
  String get offlineListFavorites => 'Favoriten';

  @override
  String get offlineListDaylist => 'Aktuelle Daylist';

  @override
  String get offlineListRecent => 'Zuletzt gespielte 50';

  @override
  String get offlineCapTitle => 'Platz für Offline';

  @override
  String offlineRowTitle(String size) {
    return 'Offline: $size';
  }

  @override
  String get offlineCleared => 'Offline-Bereich geleert';

  @override
  String get offlineDownloadNow => 'Jetzt herunterladen';

  @override
  String get offlineMeteredAsk =>
      'Du nutzt mobile Daten. Trotzdem jetzt herunterladen?';

  @override
  String get offlineSection => 'Offline';

  @override
  String offlineProgress(int done, int total) {
    return '$done von $total Titeln';
  }

  @override
  String get offlineClearFailed =>
      'Der Offline-Bereich konnte nicht geleert werden';

  @override
  String get offlineClearAsk =>
      'Offline-Bereich leeren? Die Titel werden wieder gestreamt.';

  @override
  String get offlineNoNetwork =>
      'Keine Verbindung: Download jetzt nicht möglich';

  @override
  String get resumeSection => 'Weiter, wenn ich Kopfhörer verbinde';

  @override
  String get resumeHint =>
      'Die Warteschlange läuft weiter, sobald das gewählte Gerät verbunden ist';

  @override
  String get resumeNoDevices =>
      'Kein gekoppeltes Bluetooth-Gerät: koppele eines in den Android-Einstellungen';

  @override
  String get resumePermission =>
      'Für die Geräteliste ist die Bluetooth-Berechtigung nötig';

  @override
  String get resumePermissionDenied =>
      'Berechtigung verweigert: aktiviere sie in den App-Einstellungen';

  @override
  String get resumeReadFailed =>
      'Die Bluetooth-Geräte konnten nicht gelesen werden';

  @override
  String get resumeAuto => 'Von selbst fortsetzen';

  @override
  String get resumeAutoHint =>
      'Android fragt einmal pro Gerät nach einer Bestätigung';

  @override
  String resumeDevice(String name) {
    return 'Mit $name fortsetzen';
  }

  @override
  String get betterMenu => 'Bessere Version suchen';

  @override
  String get betterTitle => 'Bessere Version';

  @override
  String get betterSearching => 'Suche online …';

  @override
  String get betterDownloading => 'Gefundene Version wird geladen …';

  @override
  String get betterNotFound => 'Online gibt es keine bessere Version davon.';

  @override
  String get betterNow => 'Jetzt';

  @override
  String get betterFound => 'Online gefunden';

  @override
  String get betterQuality => 'Qualität';

  @override
  String get betterDuration => 'Dauer';

  @override
  String get betterFormat => 'Format';

  @override
  String get betterListenNow => 'Aktuelle Datei anhören';

  @override
  String get betterListenFound => 'Gefundene Version anhören';

  @override
  String betterTruncated(int seconds) {
    return 'Deine Datei endet $seconds s vor der gefundenen Version: sie ist abgeschnitten.';
  }

  @override
  String get betterTrashNote =>
      'Die alte Datei liegt 30 Tage im Papierkorb der App und lässt sich dort wiederherstellen. Playlists, Wiedergaben, Favorit und Texte bleiben beim Titel. Tags werden nur in die neue Datei geschrieben, wenn das Schreiben der Tags aktiv ist.';

  @override
  String get betterListenFirst =>
      'Höre die gefundene Version vor dem Ersetzen an.';

  @override
  String get betterReplace => 'Ersetzen';

  @override
  String get betterDiscard => 'Verwerfen';

  @override
  String get betterReplaced =>
      'Datei ersetzt. Die alte liegt im Papierkorb der App.';

  @override
  String get betterErrNetwork =>
      'Netzwerk oder Download fehlgeschlagen: der Titel ist unverändert.';

  @override
  String get betterErrDeleteRefused =>
      'Das System hat das Löschen der alten Datei verweigert: der Titel ist unverändert.';

  @override
  String get betterErrIo => 'Dateifehler: der Titel ist unverändert.';

  @override
  String get trashTitle => 'Papierkorb der App';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien, 30 Tage aufbewahrt',
      one: '1 Datei, 30 Tage aufbewahrt',
      zero: 'Leer',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'Der Papierkorb ist leer.';

  @override
  String get trashRestore => 'Wiederherstellen';

  @override
  String trashRestoreLabel(String title) {
    return '$title wiederherstellen';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Läuft in $days Tagen ab',
      one: 'Läuft in 1 Tag ab',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'Datei wiederhergestellt.';

  @override
  String get trashRestoreFailed =>
      'Wiederherstellung fehlgeschlagen. Versuche es erneut.';

  @override
  String get healthBetterVersion => 'Bessere Version';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vor $count Jahren',
      one: 'Vor 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Hier heruntergeladen';

  @override
  String get smartFlagStreamOnly => 'Nur Streaming';

  @override
  String get smartFlagOffline => 'Offline verfügbar';

  @override
  String get smartFieldDevice => 'Auf Gerät';

  @override
  String smartDeviceUpdated(String date) {
    return 'aktualisiert am $date';
  }

  @override
  String get smartDeviceNeverSynced => 'noch nicht synchronisiert';

  @override
  String get smartDeviceUnknown => 'unbekanntes Gerät';

  @override
  String get smartDeviceNone =>
      'Kein eigenes Gerät: Markiere in den Einstellungen ein gekoppeltes Gerät als deins.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Titel von vor $count Jahren abspielen',
      one: 'Titel von vor 1 Jahr abspielen',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Alles auf ein anderes Gerät übertragen';

  @override
  String get moveSectionHint =>
      'Bringe alles auf ein anderes Gerät im selben Netzwerk. Dieses bleibt, wie es ist.';

  @override
  String get moveSend => 'Von hier senden';

  @override
  String get moveSendHint =>
      'Das ist das alte Gerät: Daten und Dateien gehen von hier aus.';

  @override
  String get moveReceive => 'Hier empfangen';

  @override
  String get moveReceiveHint =>
      'Das ist das neue Gerät: Es wartet auf ein anderes.';

  @override
  String get moveOfferTitle => 'Kommst du von einem anderen Gerät?';

  @override
  String get moveOfferBody =>
      'Hol Bibliothek, Playlists, Podcasts und Audiodateien vom alten Handy oder Computer hierher. Dasselbe WLAN genügt.';

  @override
  String get moveOfferNote =>
      'Das alte Gerät verliert nichts. Du findest das später in den Einstellungen unter Alles auf ein anderes Gerät übertragen.';

  @override
  String get moveSkip => 'Überspringen';

  @override
  String get movePhasePair => 'Koppeln';

  @override
  String get movePhaseCheck => 'Prüfen';

  @override
  String get movePhaseCopy => 'Übertragen';

  @override
  String get movePhaseDone => 'Fertig';

  @override
  String get movePinTitle => 'Gib diese PIN auf dem alten Gerät ein';

  @override
  String get movePinBody =>
      'Öffne auf dem alten Gerät Einstellungen, Backup, Alles auf ein anderes Gerät übertragen, Von hier senden und wähle dieses Gerät.';

  @override
  String get moveWaitingPin => 'Warte auf das alte Gerät';

  @override
  String get movePickTitle => 'Wähle das neue Gerät';

  @override
  String get movePickBody => 'Die PIN findest du auf dem empfangenden Gerät.';

  @override
  String get moveNoPeers => 'Kein Gerät im selben Netzwerk gefunden.';

  @override
  String get moveChecking => 'Prüfe die beiden Geräte';

  @override
  String get moveAskingOld => 'Antworte auf dem alten Gerät';

  @override
  String get moveAskingOldBody =>
      'Auf dem alten Gerät erscheint die Frage „Alles hierher senden?“.';

  @override
  String moveConfirmTitle(String name) {
    return 'Alles an $name senden?';
  }

  @override
  String get moveConfirmBody =>
      'Bibliothek, Playlists, Podcasts und Audiodateien werden dorthin kopiert. Dieses Gerät bleibt, wie es ist.';

  @override
  String get moveConfirmSend => 'Senden';

  @override
  String get moveSpaceTitle => 'Nicht genug Speicherplatz';

  @override
  String moveSpaceBody(String needed, String free) {
    return '$needed nötig, $free frei. Schaffe auf dem neuen Gerät Platz und versuche es erneut: Es wurde nichts kopiert.';
  }

  @override
  String get moveExistsTitle => 'Hier sind schon Titel';

  @override
  String get moveExistsBody => 'Was soll damit passieren?';

  @override
  String get moveReplace => 'Ersetzen';

  @override
  String get moveReplaceHint =>
      'Das neue Gerät wird wie das alte. Was jetzt hier ist, wird gelöscht und die App startet neu.';

  @override
  String get moveMerge => 'Zusammenführen';

  @override
  String get moveMergeHint =>
      'Es wird ergänzt, was fehlt, ohne etwas zu löschen.';

  @override
  String get moveCopying => 'Kopiere die Audiodateien';

  @override
  String moveProgress(String done, String total) {
    return '$done von $total';
  }

  @override
  String moveCurrent(String name) {
    return 'Jetzt: $name';
  }

  @override
  String get moveApplying => 'Richte Bibliothek und Daten ein';

  @override
  String get moveDoneTitle => 'Umzug abgeschlossen';

  @override
  String get moveNeedsUpdate => 'Aktualisiere die App für den Umzug';

  @override
  String get moveNeedsUpdateBody =>
      'Das andere Gerät hat eine App-Version ohne Umzug. Aktualisiere sie und versuche es erneut.';

  @override
  String get moveUpdateThis => 'Aktualisiere die App auf diesem Gerät';

  @override
  String get moveUpdateThisBody =>
      'Die Daten des anderen Geräts sind neuer als diese App. Aktualisiere und versuche es erneut.';

  @override
  String get moveDeclined => 'Das alte Gerät hat abgelehnt.';

  @override
  String get moveRefused => 'Diese beiden Geräte sind nicht gekoppelt.';

  @override
  String get moveBusy => 'Ein anderer Umzug läuft bereits.';

  @override
  String get moveFailed => 'Etwas ist schiefgelaufen: Versuche es erneut.';

  @override
  String get moveUnreachable =>
      'Das andere Gerät antwortet nicht. Prüfe das Netzwerk.';

  @override
  String get moveSendWait => 'Warte auf das neue Gerät';

  @override
  String get moveSendWaitBody =>
      'Starte den Umzug auf dem neuen Gerät: Die Frage erscheint hier.';

  @override
  String get moveSending => 'Sende die Bibliothek';

  @override
  String get moveSendingBody =>
      'Keine Datei und keine Daten dieses Geräts werden angetastet.';

  @override
  String get moveProgressLabel => 'Fortschritt des Umzugs';

  @override
  String movePinFrom(String name) {
    return 'Anfrage von $name';
  }

  @override
  String get moveIssuesTitle => 'Nicht kopiert oder umbenannt';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get moveReasonRenamedExists =>
      'umbenannt: der Name existierte bereits';

  @override
  String get moveReasonRenamedRefused =>
      'umbenannt: das Dateisystem lehnte den Namen ab';

  @override
  String get moveReasonUnreadable => 'vom alten Gerät nicht gelesen';

  @override
  String get moveReasonHashMismatch => 'Inhalt nach der Übertragung abweichend';

  @override
  String get moveReasonNoSpace => 'kein Speicherplatz mehr';

  @override
  String get moveReasonWriteFailed => 'Schreiben fehlgeschlagen';

  @override
  String get moveReasonCancelled => 'abgebrochen';

  @override
  String get moveSendEnded => 'Der Umzug ist beendet';

  @override
  String get moveSendEndedBody =>
      'Das neue Gerät hat den Umzug beendet (fertig oder abgebrochen). Du kannst diese Seite schließen.';

  @override
  String get moveKeepTitle => 'Umzug läuft';

  @override
  String get moveKeepText => 'FreeKmusic überträgt die Mediathek.';

  @override
  String get moveKeepStop => 'Stopp';

  @override
  String get moveStageData => 'Daten';

  @override
  String get moveStageFiles => 'Dateien';

  @override
  String moveFilesCount(String done, String total) {
    return '$done von $total Dateien';
  }

  @override
  String get moveEtaLabel => 'Geschätzte Dauer';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'etwa $minutes Minuten',
      one: 'etwa 1 Minute',
      zero: 'weniger als eine Minute',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'Du kannst den Bildschirm ausschalten: Fällt das Netz aus, geht es dort weiter, wo es war.';

  @override
  String moveAnnounce(int percent) {
    return 'Umzug: $percent %';
  }

  @override
  String get moveLiteTitle => 'Lite-Version';

  @override
  String get moveLiteBody =>
      'Streaming-Titel werden in dieser Version nicht abgespielt.';

  @override
  String get moveLiteContinue => 'Weiter';

  @override
  String get moveResumeTitle => 'Umzug fortsetzen?';

  @override
  String moveResumeBody(String name) {
    return 'Der Umzug von $name wurde unterbrochen. Bereits kopierte und geprüfte Dateien werden nicht erneut kopiert.';
  }

  @override
  String get moveResume => 'Fortsetzen';

  @override
  String get moveRestart => 'Von vorn beginnen';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$_temp0';
  }

  @override
  String moveSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists',
      one: '1 Playlist',
    );
    return '$_temp0';
  }

  @override
  String moveSumCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien kopiert',
      one: '1 Datei kopiert',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien übersprungen',
      one: '1 Datei übersprungen',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'Öffne auf dem anderen Gerät „Von hier senden“: ich warte, bis es bereit ist.';

  @override
  String get moveStoppedByOld =>
      'Das andere Gerät hat den Umzug gestoppt. Was schon angekommen ist, bleibt: du kannst später fortsetzen.';

  @override
  String get lcheckTitle => 'Bibliothek prüfen';

  @override
  String get lcheckInOrder => 'Titel in Ordnung';

  @override
  String lcheckOutOf(String total) {
    return 'von $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel haben',
      one: '1 Titel hat',
    );
    return '$_temp0 mindestens ein Problem. Ein Titel kann in mehreren Abschnitten stehen.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder von $total Titeln in Ordnung';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Prüfungen, je eine Regel',
      one: '1 Prüfung, eine Regel',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Online nichts gefunden';

  @override
  String get lcheckNothingFoundSub => 'Die Online-Suche fand keine Daten';

  @override
  String get lcheckNothingFoundRule =>
      'Regel: Die Online-Suche fand nichts und du hast nicht „Passt so“ gewählt.';

  @override
  String get lcheckNothingFoundEmpty => 'Keine Titel ohne Online-Ergebnis.';

  @override
  String get lcheckMissingTagsTitle => 'Ohne Daten';

  @override
  String get lcheckMissingTagsSub =>
      'Künstler, Album, Jahr oder Genre fehlt in den Tags';

  @override
  String get lcheckMissingTagsRule =>
      'Regel: In den Tags fehlt Künstler, Album, Jahr oder Genre.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Alle Titel haben Künstler, Album, Jahr und Genre.';

  @override
  String get lcheckNoCoverTitle => 'Ohne Cover';

  @override
  String get lcheckNoCoverSub => 'Kein Bild in der Datei oder im Ordner';

  @override
  String get lcheckNoCoverRule => 'Regel: Der Titel hat kein Cover.';

  @override
  String get lcheckNoCoverEmpty => 'Alle Titel haben ein Cover.';

  @override
  String get lcheckNoLyricsTitle => 'Ohne Text';

  @override
  String get lcheckNoLyricsSub => 'Weder synchron noch einfach';

  @override
  String get lcheckNoLyricsRule =>
      'Regel: Der Titel hat weder synchronen noch einfachen Text.';

  @override
  String get lcheckNoLyricsEmpty => 'Alle Titel haben einen Text.';

  @override
  String get lcheckMissingTitle => 'Nicht gefunden';

  @override
  String get lcheckMissingSub => 'Datei nicht mehr auf dem Gerät';

  @override
  String get lcheckMissingRule =>
      'Regel: Die Datei liegt nicht mehr am gespeicherten Pfad. Der Titel bleibt in Playlists, bis du ihn entfernst.';

  @override
  String get lcheckMissingEmpty => 'Alle Dateien sind an ihrem Platz.';

  @override
  String get lcheckDuplicatesTitle => 'Duplikate';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen',
      one: '1 Gruppe',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Regel: gleiche Aufnahme, Länge innerhalb von 3 s. Als „Keine Duplikate“ markierte Gruppen zählen nicht.';

  @override
  String get lcheckDuplicatesEmpty => 'Keine Duplikate zum Zusammenführen.';

  @override
  String get lcheckBrokenTitle => 'Defekte Dateien';

  @override
  String get lcheckBrokenSub => 'Lassen sich nicht öffnen oder sind beschädigt';

  @override
  String get lcheckBrokenRule =>
      'Regel: Die Datei ist da, hat aber keine lesbare Länge oder ist leer.';

  @override
  String get lcheckBrokenEmpty => 'Keine defekten Dateien.';

  @override
  String get lcheckLowQualityTitle => 'Niedrige Qualität';

  @override
  String get lcheckLowQualitySub => 'Unter 128 kbps';

  @override
  String get lcheckLowQualityRule =>
      'Regel: verlustbehaftetes Format unter 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'Keine Titel unter 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'Online nicht mehr verfügbar';

  @override
  String get lcheckUnavailableSub => 'Titel aus dem Online-Katalog entfernt';

  @override
  String get lcheckUnavailableRule =>
      'Regel: Der von YouTube gespeicherte Titel lässt sich online nicht mehr öffnen.';

  @override
  String get lcheckUnavailableEmpty =>
      'Alle gespeicherten Titel sind noch online.';

  @override
  String get lcheckSearch => 'Suchen';

  @override
  String lcheckSearchAll(int count) {
    return 'Alle suchen ($count)';
  }

  @override
  String get lcheckRetry => 'Erneut';

  @override
  String get lcheckRelocate => 'Wiederfinden';

  @override
  String get lcheckHide => 'Ausblenden';

  @override
  String get lcheckDismiss => 'Passt so';

  @override
  String get lcheckIgnoreAll => 'Ignorieren …';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel ignorieren?',
      one: '1 Titel ignorieren?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'Die Titel verlassen diesen Abschnitt. Ausgeblendete findest du unter „Ausgeblendete Titel“.';

  @override
  String lcheckShowMore(int count) {
    return '$count weitere zeigen';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Aus der Bibliothek entfernen ($count)';
  }

  @override
  String get lcheckRemoveNote =>
      'Du musst bestätigen: die Datei bleibt unberührt.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Bibliothek entfernen?',
      one: '1 Titel aus der Bibliothek entfernen?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'Die Dateien sind weg. Favoriten und Playlists dieser Titel gehen verloren.';

  @override
  String get lcheckRemoveBodyStreams =>
      'Sie bleiben in Playlists und Verlauf; sie verlassen nur die Bibliothek.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus der Bibliothek entfernt',
      one: '1 Titel aus der Bibliothek entfernt',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel ausgeblendet',
      one: '1 Titel ausgeblendet',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel ignoriert',
      one: '1 Titel ignoriert',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Auch die Dateien löschen ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kopien ausgeblendet',
      one: '1 Kopie ausgeblendet',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Scan gestartet: in den Bibliotheksordnern verschobene Dateien kommen von selbst zurück.';

  @override
  String get lcheckCheckNow => 'Jetzt prüfen';

  @override
  String get lcheckNotChecked => 'Nicht geprüft.';

  @override
  String get lcheckNotCheckedBody =>
      'Die Prüfung nutzt das Netz und startet nicht von selbst: keine Zahl, bis du sie startest.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done von $total';
  }

  @override
  String get lcheckPartial =>
      'Prüfung abgebrochen: YouTube hat um Verlangsamung gebeten. Das Ergebnis ist unvollständig.';

  @override
  String get lcheckRecheck => 'Erneut prüfen';

  @override
  String lcheckCheckedOn(int count) {
    return '$count Titel geprüft.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Fingerabdruck $fingerprint, gekoppelt am $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Alte «$name» entfernen ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alte Geräte',
      one: '1 altes Gerät',
    );
    return '$_temp0 «$name» entfernen?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Nur das neueste (gekoppelt am $date) bleibt. Für die anderen müsst ihr euch erneut koppeln, um ohne PIN zu senden.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count als „mein“ markierte Geräte bleiben',
      one: '1 als „mein“ markiertes Gerät bleibt',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return 'Server $broker entfernen?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'Er verschwindet aus der Liste; du kannst ihn wieder hinzufügen oder die Standardliste wiederherstellen.';

  @override
  String get devicesSyncShort => 'Abgleichen';

  @override
  String get devicesOtherSection => 'Weiteres';

  @override
  String get devicesSettingsHint =>
      'Senden, Hier weiter, Jam, Abgleichen: alles dort';

  @override
  String get manualConnectionOn => 'Aus dem lokalen Netzwerk empfangen: an';

  @override
  String get shareManualIntro =>
      'Nur nötig, wenn sich die Geräte nicht selbst finden';

  @override
  String get shareOpenDevices => 'Geräte öffnen';

  @override
  String get shareConnectTitle => 'Von einem anderen Gerät holen';

  @override
  String get shareAddressHelp =>
      'Gib ein, was das andere unter „Manuell verbinden“ zeigt.';

  @override
  String get sharePinHelp => '6 Ziffern, ändert sich bei jeder Anfrage.';

  @override
  String get shareMineTitle => 'Holen lassen';

  @override
  String get offlineChoiceHint => 'Wähle, wie diese Titel ohne Netz bleiben';

  @override
  String get offlineForever => 'Für immer';

  @override
  String get offlineManaged => 'Von der App verwaltet';

  @override
  String get offlineNone => 'Nicht offline halten';

  @override
  String get offlineAutoAsk =>
      '„Titel der Listen automatisch laden“ einschalten?';

  @override
  String get offlineAutoAskBody =>
      'Es ist aus: Von der App verwaltete Titel werden erst geladen, wenn du es einschaltest. Gilt für alle verwalteten Playlists.';

  @override
  String get offlineAutoAskYes => 'Einschalten';

  @override
  String get mobileDataTitle => 'Mobile Daten verwenden';

  @override
  String get mobileDataOnHint => 'An: alles darf mobile Daten nutzen.';

  @override
  String get mobileDataOffHint =>
      'Aus: alles wartet auf WLAN, außer den unter «Weitere Optionen» gewählten Ausnahmen.';

  @override
  String get mobileDataExceptions => 'Auch mit mobilen Daten';

  @override
  String get mobileDataPrefetch => 'Titel in der Warteschlange vorladen';

  @override
  String get mobileDataPrefetchHint => 'Bis zu 3 Titel im Voraus';

  @override
  String get mobileDataEnrich => 'Daten auch über Mobilfunk ergänzen';

  @override
  String get mobileDataEnrichHint => 'Cover, Texte und Tags aus dem Netz';

  @override
  String get mobileDataSuggestions => 'Vorschläge, Casuale+ und Daylist';

  @override
  String get mobileDataSuggestionsHint => 'Vorschläge, die aus dem Netz laden';

  @override
  String get mobileDataReleases => 'Neuerscheinungen';

  @override
  String get mobileDataReleasesHint => 'Prüfung auf neue Titel der Künstler';

  @override
  String get mobileDataNoteFree =>
      'Nur bei ausgeschaltetem «Mobile Daten verwenden»: jede gewählte Funktion nutzt Daten auch ohne WLAN.';

  @override
  String get mobileDataWhyWaiting =>
      'Vorladen, Anreichern, Vorschläge und Neuerscheinungen starten nicht mit mobilen Daten: sie warten auf WLAN.';

  @override
  String get shufflePlusMobileDataHint =>
      'Eingestellt unter Netzwerk und Geräte, Weitere Optionen, Mobile Daten: Ausnahmen';

  @override
  String get offlineManagedOn => 'Von der App verwaltet, an';

  @override
  String get offlineMenuOn => 'Offline, an';

  @override
  String get offlineMenuOff => 'Offline, aus';

  @override
  String get memoryCacheGeneral => 'Allgemeiner Cache';

  @override
  String get memoryStreamCache => 'Streaming';

  @override
  String get memoryStreamCacheHint => 'Online gehörte Titel';

  @override
  String get memoryCoversHint => 'Werden beim nächsten Scan neu erstellt';

  @override
  String get memoryClearGeneralTitle => 'Allgemeinen Cache leeren?';

  @override
  String get memoryClearGeneralBody =>
      'Bilder, Suchen, Online-Katalog und Jam-Cache werden bei Bedarf neu geladen. Titel, Cover und Wiedergaben bleiben.';

  @override
  String get memoryClearStreamTitle => 'Streaming-Cache leeren?';

  @override
  String get memoryClearStreamBody =>
      'Online gehörte Titel werden beim nächsten Abspielen neu geladen. Aktueller Titel und Warteschlange bleiben.';

  @override
  String get themeSystem => 'System';

  @override
  String get autoBackupChooseFolder => 'Speicherort wählen';

  @override
  String get rememberedValuesReset =>
      'Tempo, Verzögerung und Karaoke zurücksetzen';

  @override
  String get rememberedValuesHint =>
      'Wiedergabegeschwindigkeit, Jam-Latenz und Karaoke-Pegel gehen auf den Anfangswert zurück.';

  @override
  String get rememberedValuesDone => 'Werte zurückgesetzt';

  @override
  String searchOnlineRow(String query) {
    return 'Online suchen: $query';
  }

  @override
  String get podcastsBackground => 'Podcasts im Hintergrund aktualisieren';

  @override
  String get podcastsBackgroundHint =>
      'Einmal täglich, nur im WLAN (oder bei aktivierten mobilen Daten). Am Computer werden neue Folgen angezeigt.';

  @override
  String get podcastsNewEpisodesTitle => 'Neue Folgen';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Folgen',
      one: '1 neue Folge',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Wiederholt: derselbe Titel wie oben';

  @override
  String get newerDatabaseTitle => 'Mediathek einer neueren Version';

  @override
  String get newerDatabaseBody =>
      'Die Daten dieser App wurden von einer neueren Version gespeichert. Damit sie nicht beschädigt werden, öffnet und ändert diese Version sie nicht. Installiere die neuere Version erneut oder stelle eine Sicherung wieder her.';

  @override
  String get confirmRemoveFolderHides =>
      'Die Titel des Ordners werden in der Bibliothek ausgeblendet; Wiedergabeverlauf und Playlists bleiben erhalten; sie kommen zurück, wenn du den Ordner erneut hinzufügst. Die Dateien werden nicht angetastet.';

  @override
  String get databaseErrorTitle => 'Die Mediathek konnte nicht geöffnet werden';

  @override
  String get databaseErrorBody =>
      'Beim Öffnen der App-Daten ist ein Fehler aufgetreten. Starte die App neu; bleibt der Fehler, installiere die neueste Version erneut oder stelle eine Sicherung wieder her.';

  @override
  String get settingsNoticeBackup =>
      'Einstellungen aus der Sicherungskopie wiederhergestellt';

  @override
  String get settingsNoticePlugin =>
      'Einstellungen aus der vorherigen Datei wiederhergestellt';

  @override
  String get settingsNoticeReset =>
      'Einstellungen zurückgesetzt: Die Datei war nicht lesbar';

  @override
  String get memoryTagCopies => 'Tag-Kopien';

  @override
  String get memoryClearTagCopiesTitle => 'Tag-Kopien löschen?';

  @override
  String get memoryClearTagCopiesBody =>
      'Die vor jeder Tag-Änderung gesicherten Originaldateien werden gelöscht: Die früheren Tags lassen sich nicht mehr wiederherstellen. Die Titel bleiben unverändert.';

  @override
  String get memoryTagCopiesCleared => 'Tag-Kopien gelöscht';

  @override
  String get moveReasonAlreadyThere =>
      'bereits vorhanden, gleicher Inhalt: nicht erneut kopiert';

  @override
  String get restoreNewerApp =>
      'Dieses Backup stammt von einer neueren FreeKmusic-Version: Aktualisiere die App und versuche es erneut.';

  @override
  String get memoryBeforeRestore => 'Kopie vor der Wiederherstellung';

  @override
  String get memoryBeforeRestoreHint =>
      'Die vorherige Datenbank, einige Starts lang aufbewahrt';

  @override
  String get memoryClearBeforeRestoreTitle =>
      'Die Kopie vor der Wiederherstellung löschen?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'Die Datenbank im Zustand vor der Wiederherstellung wird gelöscht: Du kannst nicht mehr zurück. Die Musik bleibt unverändert.';

  @override
  String get memoryBeforeRestoreCleared => 'Kopie gelöscht';

  @override
  String get jamCommandUnreachable =>
      'Host nicht erreichbar: Befehl nicht gesendet';

  @override
  String get jamCommandRefused => 'Die Jam hat den Befehl abgelehnt';

  @override
  String get continueNotRestored =>
      'Die vorherige Warteschlange konnte nicht wiederhergestellt werden';

  @override
  String get settingsNotSaved =>
      'Die Einstellungen können nicht gespeichert werden: die letzten Änderungen gehen beim Neustart eventuell verloren';

  @override
  String get podcastErrOffline =>
      'Verbindung fehlgeschlagen: Internetverbindung prüfen.';

  @override
  String get logMixDiffers =>
      'Anderer Mix oder andere Version: vor dem Annehmen prüfen.';

  @override
  String get smartNoFilterShort => 'Kein Filter';

  @override
  String get daylistSaveAsPlaylist => 'Als Playlist speichern';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die aktuellen $count Titel, eine Kopie, die sich nicht mehr ändert.',
      one: 'Der aktuelle Titel, eine Kopie, die sich nicht mehr ändert.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Playlist „$name“ erstellt';
  }

  @override
  String get daylistSavedOpen => 'Öffnen';

  @override
  String get daylistSaveFailed =>
      'Die Playlist konnte nicht gespeichert werden. Versuche es erneut.';

  @override
  String get daylistRegenerate => 'Neu erstellen';

  @override
  String highlightsMonthSemantics(String time) {
    return 'Diesen Monat hast du $time gehört';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'Diesen Monat hast du $time gehört, $delta';
  }

  @override
  String get excludeFromStats => 'Aus den Statistiken ausschließen';

  @override
  String get includeInStats => 'Wieder in die Statistiken aufnehmen';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel aus den Statistiken ausgeschlossen',
      one: '1 Titel aus den Statistiken ausgeschlossen',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel wieder in den Statistiken',
      one: '1 Titel wieder in den Statistiken',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Aus den Statistiken ausgeschlossen ($count)';
  }

  @override
  String get statsReadmit => 'Wieder aufnehmen';

  @override
  String statsReadmitLabel(String title) {
    return '$title wieder in die Statistiken aufnehmen';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Titel in den Statistiken ausgeschlossen oder wieder aufgenommen',
      one: '1 Titel in den Statistiken ausgeschlossen oder wieder aufgenommen',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Aus den Statistiken ausgeschlossen';

  @override
  String get statsExcludedHelp =>
      'Diese Titel zählen nicht bei Wiedergaben, Meistgehörten und Gesamtzeit. Sie bleiben in der Bibliothek und lassen sich wie gewohnt abspielen.';

  @override
  String get statsExcludedEmpty =>
      'Keine Titel ausgeschlossen. Im ⋮-Menü eines Titels kannst du ihn aus den Statistiken ausschließen.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Klassik';

  @override
  String get eqPresetElectronic => 'Elektronisch';

  @override
  String get eqPresetHiphop => 'Hip-Hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Akustisch';

  @override
  String get eqPresetPodcast => 'Stimme/Podcast';

  @override
  String get eqPresetBassBoost => 'Bassverstärkung';

  @override
  String get eqUnavailableDesktop =>
      'Der Equalizer ist auf dem Computer nicht verfügbar.';

  @override
  String get shazamNote =>
      'Hier findest du die Titel, die du aus Shazam teilst. Es gibt keine automatische Verknüpfung: Tippe in Shazam auf Teilen und wähle FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel zu prüfen',
      one: '1 Titel zu prüfen',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Profile',
      one: '1 Profil',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Vereint am $date';
  }

  @override
  String get artistUnknownProfile => 'Unbekanntes Profil';

  @override
  String get smartPreviewTitle => 'Vorschau';

  @override
  String smartPreviewMatches(String cards) {
    return 'Entspricht: $cards';
  }

  @override
  String get smartPreviewEmpty => 'Keine Titel entsprechen den Regeln.';

  @override
  String get smartPreviewError => 'Vorschau nicht verfügbar. Prüfe die Regeln.';

  @override
  String get smartPreviewLoading => 'Vorschau wird geladen';

  @override
  String get trimSection => 'Kürzen';

  @override
  String get trimStart => 'Anfang';

  @override
  String get trimEnd => 'Ende';

  @override
  String trimHelp(String duration) {
    return 'Format m:ss. Leer = kein Punkt. Gespielter Teil: $duration.';
  }

  @override
  String get trimRestoreWhole => 'Ganz wiederherstellen';

  @override
  String get trimErrFormat => 'Zeit als m:ss schreiben, zum Beispiel 3:50';

  @override
  String get trimErrNegative => 'Die Zeit darf nicht negativ sein';

  @override
  String trimErrPastEnd(String duration) {
    return 'Hinter dem Dateiende ($duration)';
  }

  @override
  String get trimErrTooShort => 'Es blieben weniger als 5 Sekunden';

  @override
  String get trimErrEpisode => 'Episoden lassen sich nicht kürzen';

  @override
  String get trimmedLabel => 'gekürzt';

  @override
  String get listenWhole => 'Ganz anhören';

  @override
  String get trimDroppedNotice =>
      'Die Datei hat sich geändert: Die Kürzung wurde entfernt.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Unbekanntes Format';

  @override
  String get memoryFormatEmpty => 'Keine Titel in diesem Format';

  @override
  String get trimErrNotFound =>
      'Der Titel wurde geändert oder existiert nicht mehr: nicht gespeichert';

  @override
  String get trimMenuEntry => 'Anfang/Ende kürzen';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, ganze Datei $duration';
  }

  @override
  String get trimPlayedLabel => 'Dauer';

  @override
  String trimStepBack(String field) {
    return '$field: 1 Sekunde zurück';
  }

  @override
  String trimStepForward(String field) {
    return '$field: 1 Sekunde vor';
  }

  @override
  String get trimPreviewStart => 'Anfang anhören';

  @override
  String get trimPreviewEnd => 'Ende anhören';

  @override
  String get trimOpenEditor => 'Editor öffnen';

  @override
  String get bulkTrimEntry => 'Anfang/Ende überspringen…';

  @override
  String get bulkTrimClear => 'Kürzung entfernen';

  @override
  String get bulkTrimTitle => 'Anfang/Ende überspringen';

  @override
  String get bulkTrimSkipStart => 'Die ersten (Sekunden) überspringen';

  @override
  String get bulkTrimCutEnd => 'Die letzten (Sekunden) abschneiden';

  @override
  String get bulkTrimNote =>
      'Für alle gleich. Titel, die unter 5 Sekunden blieben, und Episoden bleiben unverändert.';

  @override
  String get bulkTrimApply => 'Anwenden';

  @override
  String get bulkTrimCleared => 'Kürzungen entfernt';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed gekürzt',
      one: '1 gekürzt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped übersprungen',
      one: '1 übersprungen',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel-Kürzungen',
      one: '1 Titel-Kürzung',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'bisher gehört';

  @override
  String get highlightsLongestDay => 'Längster Tag:';

  @override
  String get shareNoQrNote =>
      'Kein QR-Code: Die Liste ist zu lang für einen lesbaren QR-Code. Nutze den Link.';

  @override
  String get sharedPlaylistBar => 'Geteilte Playlist';

  @override
  String get sharedTrackBar => 'Geteilter Titel';

  @override
  String get sharedViaLink => 'Per Link geteilt';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$_temp0, $minutes Min.';
  }

  @override
  String get sharedLinkingTitle => 'Titel werden mit YouTube Music verbunden…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done von $total. Du kannst schon auf Abspielen tippen.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel nicht gefunden',
      one: '1 Titel nicht gefunden',
    );
    return '$_temp0 auf YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'Sie bleiben in der Liste: such sie einzeln.';

  @override
  String get sharedOfflineTitle => 'Du bist offline.';

  @override
  String get sharedOfflineListBody =>
      'Die Liste ist da, aber zum Hören und Speichern brauchst du das Netz.';

  @override
  String get sharedOfflineTrackBody =>
      'Titel und Künstler sind da, zum Hören brauchst du das Netz.';

  @override
  String get sharedLiteTitle => 'Diese Version spielt nicht von YouTube ab.';

  @override
  String get sharedLiteListBody =>
      'Du siehst die Liste und kannst den Link kopieren; zum Hören brauchst du die Vollversion von FreeKmusic.';

  @override
  String get sharedFullVersion => 'Vollversion';

  @override
  String get sharedNotFoundRow => 'nicht gefunden';

  @override
  String get sharedFind => 'Suchen';

  @override
  String sharedFindLabel(String title) {
    return '$title suchen';
  }

  @override
  String get sharedUntitledRow => 'Titel von YouTube Music';

  @override
  String get sharedSavedBtn => 'Gespeichert';

  @override
  String get sharedSavedNoteTitle => 'In der Mediathek.';

  @override
  String get sharedSavedNoteBody =>
      'Du findest ihn auch offline: Titel, Künstler und Cover bleiben.';

  @override
  String get sharedTrackGoneTitle =>
      'Dieser Titel ist auf YouTube Music nicht mehr verfügbar.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'Du kannst im Katalog nach „$query“ suchen.';
  }

  @override
  String get sharedFindCatalog => 'Im Katalog suchen';

  @override
  String sharedMoreOf(String artist) {
    return 'Mehr von $artist';
  }

  @override
  String get sharedOpenYtm => 'In YouTube Music öffnen';

  @override
  String get sharedOpenWebPage => 'Seite öffnen';

  @override
  String get sharedInLibrary => 'In der Mediathek';

  @override
  String get sharedCheckTitle => 'Einige Titel konnten nicht geprüft werden.';

  @override
  String get sharedCheckBody =>
      'YouTube Music hat nicht geantwortet. Versuche es gleich noch einmal.';

  @override
  String get sharedCheckRow => 'noch zu prüfen';

  @override
  String sharedRetryLabel(String title) {
    return '$title erneut versuchen';
  }

  @override
  String get sharedFileBar => 'Empfangene Datei';

  @override
  String sharedFileFrom(String folder) {
    return 'Datei empfangen aus „$folder“';
  }

  @override
  String get sharedImport => 'Importieren';

  @override
  String get sharedImportedBtn => 'Importiert';

  @override
  String sharedFileNoteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel.',
      one: '1 Titel.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sind schon in deiner Mediathek.',
      one: '1 ist schon in deiner Mediathek.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titeln',
      one: '1 Titel',
    );
    return 'Die Datei enthält auch die Texte von $_temp0: Sie bleiben bei der Playlist.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found von $total Titeln bereit.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wurden nicht gefunden: Du kannst unten danach suchen.',
      one: 'Einer wurde nicht gefunden: Du kannst unten danach suchen.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return 'Playlist importiert: $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Playlist importiert: $found von $total Titeln';
  }

  @override
  String get sharedFileOpen => 'Öffnen';

  @override
  String get sharedFileUnreadable => 'Diese Datei kann nicht gelesen werden';

  @override
  String get sharedFileEmpty => 'Die Datei enthält keine Titel';

  @override
  String get translateSaved => 'Gespeicherte Übersetzung';

  @override
  String get translateAgain => 'Erneut übersetzen';

  @override
  String get panelsLabel => 'Bereiche';

  @override
  String get lyricsEdgeHint => 'Zum Öffnen tippen oder nach oben ziehen';

  @override
  String get lyricsSynced => 'Synchronisiert';

  @override
  String get lyricsNotSynced => 'Nicht synchronisiert';

  @override
  String get lyricsNotSyncedNote =>
      'Dieser Songtext ist nicht synchronisiert: Scrolle beim Hören selbst.';

  @override
  String get lyricsEmptyTitle => 'Kein Songtext für diesen Titel';

  @override
  String get lyricsEmptyHelp =>
      'Du kannst ihn online suchen oder selbst schreiben.';

  @override
  String get lyricsSearching => 'Songtext wird gesucht…';

  @override
  String get lyricsSearchingHelp => 'Meist dauert das nur ein paar Sekunden.';

  @override
  String get panelServiceDown => 'Dienst nicht verfügbar';

  @override
  String get lyricsSearchFailedHelp =>
      'Der Songtext kann gerade nicht gesucht werden. Prüfe die Verbindung und versuche es erneut.';

  @override
  String get instrumentalHelp => 'Hier gibt es nichts zu singen.';

  @override
  String get lyricsWriteAnyway => 'Trotzdem einen Songtext schreiben';

  @override
  String get curiosityNever => 'Wissenswertes noch nicht gesucht';

  @override
  String get curiosityNeverHelp =>
      'Sucht eine Geschichte über den Titel und wer ihn geschrieben hat.';

  @override
  String get curiositySearching => 'Wissenswertes wird gesucht…';

  @override
  String get curiosityNone => 'Nichts Wissenswertes gefunden';

  @override
  String get curiosityNoneHelp =>
      'Weder zum Lied noch zum Künstler wurde etwas gefunden.';

  @override
  String get curiosityFailedHelp =>
      'Die Quellen sind nicht erreichbar. Versuche es gleich noch einmal.';

  @override
  String get searchAgain => 'Erneut suchen';

  @override
  String get creditsLoading => 'Credits werden aktualisiert…';

  @override
  String get creditsEmpty => 'Keine Credits zu diesem Titel';

  @override
  String get creditsKeptHelp =>
      'Die gespeicherten Credits bleiben hier. Versuche es erneut, wenn du online bist.';

  @override
  String get creditsPeople => 'Personen';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'Außerdem folgen';

  @override
  String get queueEmptyHelp =>
      'Füge Titel aus der Bibliothek oder einem Album hinzu.';

  @override
  String get panelRadioEmpty =>
      'Live-Radio hat weder Songtext noch Wissenswertes oder Credits.';

  @override
  String get lyricsMoreActions => 'Mehr zum Songtext';

  @override
  String get lyricsMore => 'Mehr';

  @override
  String get creditRoleArtist => 'Interpret';

  @override
  String get creditsType => 'Typ';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Inhalt';

  @override
  String get settingsPlayerBars => 'Frequenzbalken';

  @override
  String get settingsPlayerBarsHint =>
      'Im Player Balken um das Cover, die der Musik folgen';

  @override
  String get memorySpectra => 'Analysen für die Balken';

  @override
  String jamOfHost(String name) {
    return 'Jam von $name';
  }

  @override
  String get jamInviteShort => 'Einladen';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Hinzugefügt von $name';
  }

  @override
  String get jamStatHere => 'Spielt hier';

  @override
  String jamStatHereAnd(String names) {
    return 'und $names';
  }

  @override
  String get jamStatNotHere => 'Spielt nicht hier:';

  @override
  String jamStatFrom(String names) {
    return 'der Ton kommt von $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'Verzögerung $ms ms';
  }

  @override
  String get jamOutputsShort => 'Ausgänge';

  @override
  String get jamTrackDetails => 'Titeldetails';

  @override
  String get jamShareLink => 'Link teilen';

  @override
  String get jamEndForAll => 'Jam für alle beenden';

  @override
  String get jamWaitingSomeone => 'Erwartest du jemanden?';

  @override
  String get jamAddSongs => 'Titel hinzufügen';

  @override
  String get jamMetaLoading => 'Infos werden geladen…';

  @override
  String jamTurnsOrder(String names) {
    return 'Abwechselnd: $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'Als Nächstes bei $name';
  }

  @override
  String get jamShuffleTogether => 'Zufall: aus bei «Gemeinsam»';

  @override
  String get jamTogetherModesNote =>
      '«Gemeinsam»: Die Reihenfolge bestimmt, wer dran ist, daher ist Zufall aus und «Wiederholen» gilt nur für einen Titel.';

  @override
  String get jamHostTooOld =>
      'Die App des Gastgebers ist älter: Taste entfernt';

  @override
  String get jamSleepNote => 'Nur dein Telefon hört auf.';

  @override
  String jamHeartFileOf(String name) {
    return 'Datei von $name';
  }

  @override
  String get bgMesh => '3-4 Farben';

  @override
  String get bgBlobs => 'Weiche Flecken';

  @override
  String get bgWaves => 'Wellen';

  @override
  String get bgCover => 'Aus dem Cover';

  @override
  String get bgStyle => 'Stil';

  @override
  String get bgMeshA => 'Weich';

  @override
  String get bgMeshB => 'Streifen';

  @override
  String get bgBlobsA => 'Wolken';

  @override
  String get bgBlobsB => 'Tropfen';

  @override
  String get bgWavesA => 'Schichten';

  @override
  String get bgWavesB => 'Höhenlinien';

  @override
  String get bgCoverA => 'Weiche Farben';

  @override
  String get bgCoverB => 'Unscharfes Cover';

  @override
  String bgColors(int count) {
    return 'Farben ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Farbe $n';
  }

  @override
  String get bgAddColor => 'Farbe hinzufügen';

  @override
  String get bgRemoveColor => 'Farbe entfernen';

  @override
  String get bgPresetSunset => 'Abendrot';

  @override
  String get bgPresetLagoon => 'Lagune';

  @override
  String get bgPresetForest => 'Wald';

  @override
  String get bgPresetRaspberry => 'Himbeere';

  @override
  String get bgPresetPaper => 'Papier';

  @override
  String get bgPresetEmber => 'Glut';

  @override
  String get bgCoverColors =>
      'Aus dem Cover des laufenden Titels: Sie wechseln mit dem Titel.';

  @override
  String get bgIntensity => 'Intensität';

  @override
  String get bgAnimated => 'Animierter Hintergrund';

  @override
  String get bgAnimatedHint => 'Stoppt bei reduzierten Animationen';

  @override
  String get themeColorAdapted => 'zur Lesbarkeit angepasst';

  @override
  String get themeFaintAsMuted =>
      'auf farbigen Hintergründen wie der Sekundärtext';

  @override
  String get bgIntensityHint =>
      'Niedriger: Farben näher am Design. Der Text bleibt bei jedem Wert lesbar.';

  @override
  String get bgAdapted => 'Für gute Lesbarkeit angepasst';

  @override
  String get bgNoneAdapted => 'Keine Farbe anzupassen';

  @override
  String bgRatio(String ratio) {
    return 'Sekundärtext $ratio:1, gut lesbar';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Sekundärtext $ratio:1, gut lesbar, Farben abgedunkelt';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Sekundärtext $ratio:1, gut lesbar, Farben aufgehellt';
  }

  @override
  String get statsArtistOfMonth => 'Künstler des Monats';

  @override
  String get statsArtistOfYear => 'Künstler des Jahres';

  @override
  String get statsShowAll => 'Alle anzeigen';

  @override
  String get statsShowAllArtists => 'Alle Künstler anzeigen';

  @override
  String get statsShowAllTracks => 'Alle Titel anzeigen';

  @override
  String get statsShowAllAlbums => 'Alle Alben anzeigen';

  @override
  String get statsPlayedTracks => 'Gehörte Titel';

  @override
  String get statsFewNote =>
      'Bei weniger als 10 Wiedergaben siehst du nur die Zeit und die Titel. Künstler, Alben und Uhrzeiten erscheinen ab 10 Wiedergaben.';

  @override
  String get statsEmptyHelp => 'Höre einen Titel und komm wieder her.';

  @override
  String get statsTableToggle => 'Daten als Tabelle anzeigen';

  @override
  String get statsBarPrevious => 'Vorheriger Wert';

  @override
  String get statsBarNext => 'Nächster Wert';

  @override
  String get statsLongestDay => 'Längster Tag';

  @override
  String get statsLongestMonth => 'Längster Monat';

  @override
  String get statsHoursTitle => 'Wann du hörst';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, mehr als in jeder anderen Stunde';
  }

  @override
  String statsRangeDays(String from, String to, String month) {
    return '$from.–$to. $month';
  }

  @override
  String statsRangeMonths(String from, String to, String year) {
    return '$from–$to $year';
  }

  @override
  String statsComparedTo(String range, String time) {
    return 'gegenüber $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'Gleiche Zeit wie $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time mehr';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time weniger';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours Std.';
  }

  @override
  String statsToday(String day) {
    return '$day (heute)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'gegenüber $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name möchte deiner Jam beitreten';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anfragen für deine Jam',
      one: '1 Anfrage für deine Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Beitrittsanfragen',
      one: '1 Beitrittsanfrage',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Anfragen öffnen';

  @override
  String get jamRequestsTitle => 'Beitrittsanfragen';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Beitrittsanfragen ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Beitrittsanfragen',
      one: '1 Beitrittsanfrage',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sie möchten deiner Jam beitreten.',
      one: 'Möchte deiner Jam beitreten.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sie möchten eine Jam starten: Die Musik läuft von diesem Gerät.',
      one: 'Möchte eine Jam starten: Die Musik läuft von diesem Gerät.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anfragen, eine Jam zu starten',
      one: '1 Anfrage, eine Jam zu starten',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'Ansehen';

  @override
  String get jamRequestsEmpty => 'Keine Anfragen';

  @override
  String get jamRequestLan => 'Lokales Netzwerk';

  @override
  String get jamRequestRemote => 'Aus der Ferne';

  @override
  String get jamRequestLeft => 'übrig';

  @override
  String get jamRequestEnding => 'läuft bald ab';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Abgelaufen um $time';
  }

  @override
  String get jamRequestRemove => 'Aus der Liste entfernen';

  @override
  String jamRequestMore(String name) {
    return 'Mehr zu $name';
  }

  @override
  String jamRequestAccept(String name) {
    return '$name annehmen';
  }

  @override
  String jamRequestDecline(String name) {
    return '$name ablehnen';
  }

  @override
  String get jamAcceptAlways => 'Immer annehmen';

  @override
  String get jamDoNotDisturb => 'Eine Weile nicht stören';

  @override
  String get jamAlwaysTitle => 'Treten ohne Nachfrage bei';

  @override
  String get jamAlwaysRemove => 'Entfernen';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei Zusage trittst du automatisch bei. Für die Antwort bleiben $count Minuten.',
      one: 'Bei Zusage trittst du automatisch bei. Für die Antwort bleibt 1 Minute.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Läuft in $time ab';
  }

  @override
  String get jamRequestCancelled => 'Anfrage zurückgezogen';

  @override
  String get jamLooking => 'Jam wird gesucht…';

  @override
  String get settingsMoreOptions => 'Weitere Optionen';

  @override
  String settingsMoreTitle(String page) {
    return '$page: weitere Optionen';
  }

  @override
  String get settingsAvFiles => 'Dateiverwaltung und Import';

  @override
  String get settingsAvExceptions => 'Mobile Daten: Ausnahmen';

  @override
  String get settingsAvSongData => 'Titeldaten aus dem Netz';

  @override
  String get settingsAvReleases => 'Neuerscheinungen und Podcasts';

  @override
  String get settingsAvDownloader => 'Downloads von YouTube';

  @override
  String get settingsAvConnections => 'Erweiterte Verbindungen';

  @override
  String get mobileDataNotNeeded =>
      'Die Ausnahmen sind jetzt nicht nötig: Du nutzt mobile Daten bereits für alles';

  @override
  String get mobileDataTurnOff => 'Mobile Daten ausschalten';

  @override
  String get settingsCompactHint => 'Zeilen ohne Untertitel';

  @override
  String get settingsReducedMotionHint => 'Stoppt Effekte und Animationen';

  @override
  String get settingsSpinCoverReduced =>
      'Durch «Reduzierte Animationen» ausgeschaltet';

  @override
  String get showUndoHint => 'Um das gerade Geänderte zurückzuholen';

  @override
  String get karaokeUnavailable =>
      'Karaoke ist auf diesem Gerät nicht verfügbar';

  @override
  String get iconFollowUnavailable =>
      'Der Startbildschirm dieses Telefons erlaubt das nicht';

  @override
  String get downloadChoiceOriginal => 'Original';

  @override
  String get downloadChoiceOriginalHint =>
      'Behält die Datei so, wie sie bei YouTube Music ist, ohne Umwandlung. Beste Qualität, größere Dateien.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Wandelt in M4A um. Gute Qualität, mittelgroße Dateien, läuft fast überall.';

  @override
  String get downloadChoiceMp3High => 'MP3 hoch';

  @override
  String get downloadChoiceMp3HighHint =>
      'Wandelt in MP3 mit hoher Qualität um. Läuft auf jedem Player, Dateien etwas größer als M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 klein';

  @override
  String get downloadChoiceMp3LightHint =>
      'Wandelt in MP3 mit geringerer Qualität um. Kleine Dateien, mit guten Kopfhörern hört man den Unterschied.';

  @override
  String get downloadChoiceSaveSpace => 'Platz sparen';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'Die kleinstmögliche Datei. Gut zum Hören, nicht zum Aufbewahren der Musik.';

  @override
  String get settingsSecThemeColors => 'Design und Farben';

  @override
  String get settingsSecTextLanguage => 'Text und Sprache';

  @override
  String get settingsSecMotion => 'Bewegung';

  @override
  String get settingsSecBarsIcon => 'Leisten und Symbol';

  @override
  String get settingsSecLists => 'Listen';

  @override
  String get settingsSecMyThemes => 'Deine Designs';

  @override
  String get settingsSecSound => 'Klang';

  @override
  String get settingsSecHeadphones => 'Kopfhörer und Bluetooth';

  @override
  String get settingsSecPlayer => 'Player';

  @override
  String get settingsSecComputer => 'Am Computer';

  @override
  String get settingsSecExcluded => 'Ausgeschlossene Titel';

  @override
  String get settingsSecHistory => 'Verlauf';

  @override
  String get settingsSecVolume => 'Lautstärke';

  @override
  String get settingsSecFolders => 'Ordner';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Speicher und Prüfungen';

  @override
  String get settingsSecImporting => 'Import';

  @override
  String get settingsSecSongData => 'Titeldaten';

  @override
  String get settingsSecCharts => 'Charts';

  @override
  String get settingsSecDownload => 'Downloads';

  @override
  String get settingsSecOnlineData => 'Online-Daten';

  @override
  String get settingsSecPodcast => 'Podcasts';

  @override
  String get settingsSecMobileData => 'Mobile Daten';

  @override
  String get settingsSecOtherDevices => 'Andere Geräte';

  @override
  String get settingsSecConnection => 'Verbindung';

  @override
  String get settingsSecThisDevice => 'Dieses Gerät';

  @override
  String get settingsSecBackupCopy => 'Sicherungskopie';

  @override
  String get settingsSecPlaylists => 'Playlists';

  @override
  String get settingsSecOtherDevice => 'Anderes Gerät';

  @override
  String get settingsSecVersion => 'Version';

  @override
  String get settingsSecHelp => 'Hilfe';

  @override
  String get settingsSecKeyboard => 'Tastatur';

  @override
  String get audioPermissionTitle => 'Berechtigung zum Lesen von Audio';

  @override
  String get crossfadeDurationTitle => 'Dauer der Überblendung';

  @override
  String get offlineListsTitle => 'Offline zu haltende Listen';

  @override
  String get offlineSpaceUsedTitle => 'Offline: belegter Speicher';

  @override
  String get shuffleEveryTitle => 'Casuale+: wie oft';

  @override
  String get ytDlpTitle => 'Download-Programm';

  @override
  String get daylistSlotsTitle => 'Tageszeiten';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selten benötigte Einstellungen.',
      one: '1 selten benötigte Einstellung.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Gilt für alle Downloads. Früher gab es zwei Auswahlen, „Qualität“ und „Format“, die sich widersprachen.';

  @override
  String summaryTextSize(String size) {
    return 'Text $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Download: $choice';
  }

  @override
  String get summaryMobileOn => 'Mobile Daten an';

  @override
  String get summaryWifiOnly => 'Nur WLAN';

  @override
  String summaryBackupLast(String date) {
    return 'Letztes Backup: $date';
  }

  @override
  String get summaryShortcuts => 'Tastenkürzel (nur Computer)';

  @override
  String summaryMemory(String size) {
    return '$size Musik';
  }

  @override
  String get summaryMemoryIdle => 'Von der Musik belegter Speicher';

  @override
  String get summaryLogIdle => 'Was die App getan hat';

  @override
  String get freeSpaceHint => 'Sieh, was Platz belegt';

  @override
  String get lcheckHint => 'Duplikate, Fehler, Titel ohne Cover';

  @override
  String get qualityDownloadHint => 'Eine Wahl für Qualität und Format';

  @override
  String get settingsKwA1 => 'dunkel hell Nacht schwarz Dunkelmodus Design';

  @override
  String get settingsKwA2 => 'Farben anpassen erstellen eigenes Design';

  @override
  String get settingsKwA3 =>
      'kopieren speichern Datei Design löschen Farben ändern';

  @override
  String get settingsKwA4 => 'Design laden Datei öffnen';

  @override
  String get settingsKwA5 => 'Farbe Akzent Farbton hervorheben';

  @override
  String get settingsKwA6 => 'Transparenz Glas Unschärfe Effekt';

  @override
  String get settingsKwA7 => 'Symbol Icon Launcher Startbildschirm';

  @override
  String get settingsKwA8 =>
      'große Schrift Schriftgröße vergrößern besser lesen Schriftart';

  @override
  String get settingsKwA9 =>
      'Zeilen Abstand mehr Titel gleichzeitig Dichte kompakt';

  @override
  String get settingsKwA10 => 'Bewegung Effekte Animationen stoppen';

  @override
  String get settingsKwA11 => 'Schallplatte Plattenspieler drehen Rotation';

  @override
  String get settingsKwA12 => 'Sprache Deutsch Englisch';

  @override
  String get settingsKwA13 =>
      'Balken Wellen Player Animation Musik Spektrum Cover';

  @override
  String get settingsKwR1 => 'Bass Höhen Klang Voreinstellung EQ';

  @override
  String get settingsKwR2 => 'überblenden Crossfade Pausen lückenlos';

  @override
  String get settingsKwR3 => 'Sekunden Überblendung Länge';

  @override
  String get settingsKwR4 => 'Album ohne Überlappung';

  @override
  String get settingsKwR6 => 'Vorschläge Empfehlungen Mix Zufall Shuffle';

  @override
  String get settingsKwR9 =>
      'sperren ausschließen nicht mehr gefällt mir nicht';

  @override
  String get settingsKwR10 => 'Mikrofon singen Stimme';

  @override
  String get settingsKwR11 => 'Verlauf gehört Datenschutz Statistik';

  @override
  String get settingsKwR12 => 'rückgängig Hinweis wiederherstellen';

  @override
  String get settingsKwR13 =>
      'normalisieren angleichen zu laute Titel ReplayGain';

  @override
  String get settingsKwR14 => 'stumm Ruhe Lautstärke null';

  @override
  String get settingsKwR15 =>
      'Kopfhörer Auto Bluetooth fortsetzen Lautsprecher Ohrhörer';

  @override
  String get settingsKwR16 =>
      'automatisch Bluetooth Bestätigung Kopfhörer Ohrhörer';

  @override
  String get settingsKwI1 =>
      'PC Computer Infobereich Hintergrund Fenster schließen';

  @override
  String get settingsKwI5 =>
      'zurücksetzen Geschwindigkeit Verzögerung wiederherstellen';

  @override
  String get settingsKwL1 => 'Berechtigung Zugriff Musik fehlt';

  @override
  String get settingsKwL2 => 'Musikordner Pfad Ordner entfernen';

  @override
  String get settingsKwL3 => 'neuer Ordner SD-Karte';

  @override
  String get settingsKwL4 => 'aktualisieren neu einlesen Scan fehlende Titel';

  @override
  String get settingsKwL5 => 'Streaming herunterladen Speicherplatz belegen';

  @override
  String get settingsKwL6 => 'Cache Speicher freigeben';

  @override
  String get settingsKwL12 => 'Audio Qualität Daten sparen';

  @override
  String get settingsKwL13 => 'Speicher voll aufräumen löschen';

  @override
  String get settingsKwL14 => 'Duplikate Fehler Titel ohne Cover';

  @override
  String get settingsKwL15 => 'ausgeblendet entfernt Titel wiederherstellen';

  @override
  String get settingsKwL16 => 'Tags Titel Interpret ID3 schreiben';

  @override
  String get settingsKwL17 => 'Tags Download Metadaten';

  @override
  String get settingsKwL18 =>
      'Sicherung Tags Original wiederherstellen Änderung rückgängig';

  @override
  String get settingsKwI2 => 'Import Schwelle Titel zuordnen sicher';

  @override
  String get settingsKwI3 => 'Import prüfen Schwelle';

  @override
  String get settingsKwI4 => 'zurücksetzen Standardwerte';

  @override
  String get settingsKwL7 => 'ohne Netz Flugzeug Reise offline';

  @override
  String get settingsKwL8 => 'Favoriten Listen letzte 50';

  @override
  String get settingsKwL9 => 'Speicher Grenze Limit';

  @override
  String get settingsKwL10 => 'jetzt herunterladen';

  @override
  String get settingsKwL11 => 'offline löschen Platz schaffen';

  @override
  String get settingsKwO1 => 'Cover Songtexte Metadaten Infos laden ergänzen';

  @override
  String get settingsKwO2 => 'Charts Hits Land Region';

  @override
  String get settingsKwO3 => 'Cover Infos automatisch ergänzen';

  @override
  String get settingsKwO4 => 'Liedtext Songtext Lied';

  @override
  String get settingsKwO5 => 'Wikipedia Geschichten Wissenswertes';

  @override
  String get settingsKwO6 => 'Deezer Cover Alben';

  @override
  String get settingsKwO7 => 'AcoustID Shazam unbekannter Titel Fingerabdruck';

  @override
  String get settingsKwO8 => 'Mitwirkende Komponist Produzent';

  @override
  String get settingsKwO9 => 'Künstler folgen Neuerscheinungen';

  @override
  String get settingsKwO10 => 'Benachrichtigung neue Alben Hinweis';

  @override
  String get settingsKwO11 => 'doppelte Künstler Profile trennen';

  @override
  String get settingsKwO12 => 'neue Folgen Episoden';

  @override
  String get settingsKwO13 => 'Ordner SD-Karte interner Speicher';

  @override
  String get settingsKwO14 => 'Qualität kbps Dateigröße mp3 m4a Format';

  @override
  String get settingsKwO15 => 'yt-dlp aktualisieren lädt nicht';

  @override
  String get settingsKwO16 => 'gleichzeitig Geschwindigkeit wie viele';

  @override
  String get settingsKwO18 => 'Bandbreite drosseln verlangsamen kb/s';

  @override
  String get settingsKwO19 => 'Suchen löschen gespeicherte Ergebnisse';

  @override
  String get settingsKwO20 => 'Playlist des Tages Morgen Abend';

  @override
  String get settingsKwO22 => 'Daylist zurücksetzen';

  @override
  String get settingsKwO23 =>
      'Übersetzung Chinesisch Karaoke Modelle übersetzen';

  @override
  String get settingsKwN1 =>
      '4G 5G WLAN WiFi Datensparen Gigabyte Mobilfunk Datenverbrauch';

  @override
  String get settingsKwN2 => 'vorladen Titel Gigabyte mobile Daten';

  @override
  String get settingsKwN3 => 'Cover Songtexte Gigabyte mobile Daten';

  @override
  String get settingsKwN4 => 'Empfehlungen Mix Gigabyte mobile Daten';

  @override
  String get settingsKwN5 => 'Neuheiten Künstler Gigabyte mobile Daten';

  @override
  String get settingsKwN6 =>
      'anderes Handy Titel senden synchronisieren Jam teilen';

  @override
  String get settingsKwN7 => 'IP PIN Code empfangen';

  @override
  String get settingsKwN8 => 'auf dem anderen Handy weiterhören fortsetzen';

  @override
  String get settingsKwN9 => 'Jam entfernte Freunde Server Broker';

  @override
  String get settingsKwN10 => 'Jam in der Nähe Bluetooth';

  @override
  String get settingsKwN11 => 'Freunde Jam Beitritt';

  @override
  String get settingsKwN12 => 'Fingerabdruck Kopplung prüfen';

  @override
  String get settingsKwN13 => 'Handyname wie mich andere sehen';

  @override
  String get settingsKwN14 => 'vertraut widerrufen gekoppelt';

  @override
  String get settingsKwN15 => 'gesperrt entsperren';

  @override
  String get settingsKwN16 => 'Bluetooth Box Lautsprecher';

  @override
  String get settingsKwB1 => 'Sicherheitskopie Sicherung Ordner';

  @override
  String get settingsKwB2 => 'Bibliothek sichern alles exportieren';

  @override
  String get settingsKwB3 =>
      'wiederherstellen neues Handy importieren Wiederherstellung';

  @override
  String get settingsKwB4 => 'Playlist-Datei m3u teilen';

  @override
  String get settingsKwB5 => 'Spotify CSV Playlist laden';

  @override
  String get settingsKwB6 => 'Umzug Handywechsel übertragen Übertragung';

  @override
  String get settingsKwI6 => 'Versionsnummer';

  @override
  String get settingsKwI7 => 'Lizenz Open Source GPL';

  @override
  String get settingsKwI8 => 'chinesisches Wörterbuch';

  @override
  String get settingsKwI9 => 'neue Version App aktualisieren';

  @override
  String get settingsKwI10 => 'was ist neu Änderungen Changelog';

  @override
  String get settingsKwI11 => 'automatische Updates';

  @override
  String get settingsKwI12 => 'Protokoll Fehler Diagnose exportieren';

  @override
  String get settingsKwI13 => 'Bug Fehler Kontakt melden';

  @override
  String get settingsKwS1 => 'Tasten Befehle Tastatur PC Computer';

  @override
  String get settingsKwMemory => 'Speicherplatz Gigabyte aufräumen leeren';

  @override
  String get settingsKwLog => 'Fehler Aktivität Verlauf Protokoll';

  @override
  String get settingsKwRomanization =>
      'Pinyin Romaji lateinische Buchstaben Aussprache';

  @override
  String get settingsKwLibrarySort =>
      'Reihenfolge sortieren aufsteigend absteigend Richtung';

  @override
  String get settingsKwPlaybackSpeed =>
      'schnell langsam verlangsamen beschleunigen Tempo';

  @override
  String get settingsSearchTry1 => 'Design';

  @override
  String get settingsSearchTry2 => 'Kopfhörer';

  @override
  String get settingsSearchTry3 => 'mobile Daten';

  @override
  String get settingsSearchHint => 'In den Einstellungen suchen';

  @override
  String settingsSearchNone(String q) {
    return 'Nichts gefunden für „$q“';
  }

  @override
  String settingsSearchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Ergebnisse',
      one: '1 Ergebnis',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchChangedFrom(String where) {
    return 'Ändern unter: $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Öffne einen Titel, um das zu ändern';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Gefunden als „$word“';
  }

  @override
  String get syncSettingListSorts => 'Reihenfolge der Listen';

  @override
  String get sortName => 'Name';

  @override
  String get sortAddedDate => 'Hinzugefügt am';

  @override
  String get sortLastPlayed => 'Zuletzt gehört';

  @override
  String get sortAlbumCount => 'Anzahl der Alben';

  @override
  String get sortFavorited => 'Zu Favoriten hinzugefügt';

  @override
  String get sortFollowed => 'Zuletzt gefolgt';

  @override
  String get sortLastEpisode => 'Neueste Folge';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Neueste zuerst';

  @override
  String get sortOldestFirst => 'Älteste zuerst';

  @override
  String get sortHighestFirst => 'Höchste zuerst';

  @override
  String get sortLowestFirst => 'Niedrigste zuerst';

  @override
  String searchInName(String name) {
    return 'In $name suchen';
  }

  @override
  String get librarySearchEverything => 'Gesamte Bibliothek durchsuchen';

  @override
  String get libraryNoPermissionTitle =>
      'Die Berechtigung zum Lesen der Musik fehlt';

  @override
  String get libraryNoPermissionHelp =>
      'Ohne sie sieht FreeKmusic deine Titel nicht. Es wird nichts vom Telefon hochgeladen.';

  @override
  String get libraryAllowAccess => 'Zugriff erlauben';

  @override
  String get libraryNoFolderTitle => 'Kein Musikordner';

  @override
  String get libraryNoFolderHelp =>
      'Wähle den Ordner mit deinen Titeln: FreeKmusic liest ihn und kopiert nichts.';

  @override
  String get libraryReadFailed => 'Die Bibliothek kann nicht gelesen werden';

  @override
  String get libraryScanTitle => 'Musik wird durchsucht';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done von etwa $total Titeln, $folder';
  }

  @override
  String libraryRadiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gespeichert',
      one: '1 gespeichert',
      zero: '0 gespeichert',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoAlbums => 'Keine Alben';

  @override
  String get libraryNoArtists => 'Keine Künstler';

  @override
  String get libraryCreatePlaylist => 'Playlist erstellen';

  @override
  String get playlistsFilterLabel => 'Welche Playlists anzeigen';

  @override
  String get playlistsAll => 'Alle';

  @override
  String get playlistsMine => 'Eigene';

  @override
  String get playlistsSmart => 'Intelligent';

  @override
  String get settingsSearchListSortHint =>
      '„Sortieren nach“ wird auf jeder Seite der Bibliothek geändert';

  @override
  String showAllOf(String group) {
    return 'Alle: $group';
  }

  @override
  String get followedNoNews => 'Nichts Neues';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Neuerscheinungen',
      one: '1 Neuerscheinung',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'Papierkorb ersetzte Dateien wiederherstellen';

  @override
  String noResultsFor(String query) {
    return 'Keine Ergebnisse für „$query“';
  }

  @override
  String get genreEmpty => 'Keine Titel in diesem Genre';

  @override
  String get genresEmpty => 'Keine Genres';

  @override
  String get genreSuggestedTitle => 'Online-Vorschläge';

  @override
  String get genreMixOnTitle => 'Casuale+ ist an';

  @override
  String get genreMixOnHelp =>
      'Nach deinen Titeln folgen Online-Vorschläge mit dem Hinweis „Vorgeschlagen“. Sie werden nicht gespeichert.';

  @override
  String get genreMixNone => 'Keine Vorschläge für dieses Genre gefunden';

  @override
  String get searchNoMusic => 'Diese Version sucht keine Musik online';

  @override
  String get searchTopArtistsTitle => 'Deine meistgehörten Künstler';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Top 100 öffnen';

  @override
  String get searchChangeCountry => 'Land ändern';

  @override
  String get podcastLiked => 'Folge zu deinen Lieblingsfolgen hinzugefügt';

  @override
  String get podcastUnliked => 'Aus deinen Lieblingsfolgen entfernt';

  @override
  String get podcastLikedTitle => 'Folgen, die mir gefallen';

  @override
  String get podcastLikedEmpty => 'Keine Folge mit Herz';

  @override
  String get podcastLikedEmptyHelp =>
      'Tippe bei einer Folge auf das Herz: Du findest sie hier, auch wenn du dem Podcast später nicht mehr folgst.';

  @override
  String get podcastNotFollowed => 'Podcast, dem du nicht mehr folgst';

  @override
  String get podcastEmptyHelp =>
      'Suche nach Name oder Kategorie oder füge eine Sendung mit der Adresse ihres Feeds hinzu.';

  @override
  String get podcastAddByAddress => 'Per Adresse hinzufügen';

  @override
  String get podcastAddHint => 'Füge die Adresse des Podcast-Feeds (RSS) ein.';

  @override
  String get podcastLoadFailed => 'Deine Podcasts können nicht gelesen werden';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Podcasts werden nicht aktualisiert',
      one: '1 Podcast wird nicht aktualisiert',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ihre Adressen antworten nicht. Deine Folgen bleiben.',
      one: 'Seine Adresse antwortet nicht. Deine Folgen bleiben.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Feed nicht erreichbar';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current von $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'Kein gefolgter Podcast mit „$query“';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Gesucht wird nur in deinen Podcasts. Neue findest du über die Suche.';

  @override
  String podcastSearchInSearch(String query) {
    return '„$query“ in Podcasts suchen';
  }

  @override
  String podcastsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Podcasts',
      one: '1 Podcast',
    );
    return '$_temp0';
  }

  @override
  String get sortToListen => 'Noch zu hören';

  @override
  String get sortEpisodeDate => 'Datum der Folge';

  @override
  String get sortHeartDate => 'Datum des Herzens';

  @override
  String get podcastWorld => 'Weltweit';

  @override
  String get podcastMoreCountries => 'Weitere Länder…';

  @override
  String get podcastCategories => 'Kategorien';

  @override
  String podcastCollecting(int done, int total) {
    return 'Aus $done von $total Ländern gesammelt';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aus $count Ländern gesammelt, Stand $date',
      one: 'Aus 1 Land gesammelt, Stand $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Fiktion';

  @override
  String get podcastGenreLeisure => 'Freizeit';

  @override
  String get radioChange => 'Ändern';

  @override
  String get radioChangeRegion => 'Region ändern';

  @override
  String get radioRegionWhy =>
      'Um die Sender deiner Gegend zu sehen. Dein Standort wird nicht gelesen.';

  @override
  String get radioLoadMore => 'Mehr laden';

  @override
  String get radioLoadMoreFailed => 'Weitere lassen sich nicht laden';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Radiosender',
      one: '1 Radiosender',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Radio suchen';

  @override
  String get radioSavedEmpty => 'Keine gespeicherten Sender';

  @override
  String get radioSavedEmptyHelp =>
      'Finde einen Sender nach Name, Genre oder in deiner Gegend und speichere ihn mit dem Herz: Er erscheint hier.';

  @override
  String get radioSavedLoadFailed => 'Die Sender können nicht gelesen werden';

  @override
  String radioSavedNoneMatch(String query) {
    return 'Kein gespeicherter Sender mit „$query“';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Gesucht wird nur in den gespeicherten Sendern. Neue findest du über Suchen.';

  @override
  String radioSearchInSearch(String query) {
    return '„$query“ in Radio suchen';
  }

  @override
  String radioOnAirLine(String title) {
    return 'Auf Sendung: $title';
  }

  @override
  String get sortMyOrder => 'Meine Reihenfolge';

  @override
  String get radioSearchTooShort => 'Gib zum Suchen mindestens 2 Zeichen ein.';

  @override
  String get historyEmptyTitle => 'Der Verlauf ist leer';

  @override
  String get historyEmptyHelp =>
      'Die Titel, die du hörst, erscheinen hier, nach Tagen geordnet. Podcasts und Radio gehören nicht dazu.';

  @override
  String get historyReadError => 'Der Verlauf kann nicht gelesen werden';

  @override
  String get historySearchHint => 'Im Verlauf suchen';

  @override
  String historyNoResults(String query) {
    return 'Nichts Gehörtes passt zu „$query“';
  }

  @override
  String get historyNoResultsHelp =>
      'Gesucht wird in Titel, Interpret und Album der gehörten Titel.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'Statistik für $month ansehen';
  }

  @override
  String get historyLoadingMore => 'Weitere werden geladen…';

  @override
  String get historyMoreFailed =>
      'Weitere Einträge können nicht gelesen werden.';

  @override
  String get historyEnd => 'Das sind alle Wiedergaben';

  @override
  String get historyNoListens => 'Nichts gehört';

  @override
  String get historyNoListensDay => 'An diesem Tag hast du nichts gehört.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count Mal hintereinander';
  }

  @override
  String get historyPrevMonth => 'Vorheriger Monat';

  @override
  String get historyNextMonth => 'Nächster Monat';

  @override
  String get historyPrevYear => 'Vorheriges Jahr';

  @override
  String get historyNextYear => 'Nächstes Jahr';

  @override
  String get historyGoToMonth => 'Zu einem Monat';

  @override
  String get historyOpenCalendar => 'Kalender öffnen';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Weniger';

  @override
  String get historyLegendMore =>
      'Mehr Wiedergaben (auch die Punkte unter der Zahl)';

  @override
  String get historyDaySelected => 'ausgewählt';

  @override
  String get historyRemove => 'Aus dem Verlauf entfernen';

  @override
  String get historyRemoveOne => 'Eine Wiedergabe entfernen';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Wiedergaben entfernen',
      one: 'Die Wiedergabe entfernen',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'Verschwindet auch aus der Statistik';

  @override
  String get historyRemoveAllNote => 'Sie verschwinden auch aus der Statistik';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiedergaben aus dem Verlauf entfernt',
      one: 'Wiedergabe aus dem Verlauf entfernt',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed =>
      'Das hat nicht geklappt. Versuche es erneut.';

  @override
  String get historyUndoGone =>
      'Der Titel ist nicht mehr da: Die Wiedergabe konnte nicht in den Verlauf zurück.';

  @override
  String get logAreaAll => 'Alles';

  @override
  String get logAreaSongs => 'Titel';

  @override
  String get logAreaOnline => 'Online';

  @override
  String get logAreaSystem => 'System';

  @override
  String get logAttention => 'Ansehen';

  @override
  String get logLead => 'Was die App in den letzten 30 Tagen getan hat.';

  @override
  String get logUnknownTitle => 'Unbekannte Aktivität';

  @override
  String get logUnknownSub => 'von einer neueren Version der App geschrieben';

  @override
  String get logNoCause =>
      'Die Ursache wurde nicht erfasst: Der Eintrag stammt von einer alten Version der App.';

  @override
  String get logNoCauseShort => 'Ursache nicht erfasst';

  @override
  String get logStateDone => 'Erledigt';

  @override
  String get logStateFailed => 'Fehlgeschlagen';

  @override
  String get logStateStopped => 'Angehalten';

  @override
  String get logStateWarning => 'Mit Hinweis';

  @override
  String get logStateRunning => 'Läuft';

  @override
  String get logEmptyHelp =>
      'Hier erscheinen Scans, Downloads, Aktualisierungen, Backups und Korrekturen, 30 Tage lang.';

  @override
  String get logLoadingMore => 'Weitere Einträge werden geladen…';

  @override
  String get logReadFailed => 'Das Protokoll kann nicht gelesen werden';

  @override
  String get logReadFailedHelp =>
      'Die Datenbank antwortet nicht. Das Problem wurde in der Diagnosedatei festgehalten.';

  @override
  String logAreaEmpty(String area) {
    return 'Nichts unter „$area“';
  }

  @override
  String get logAreaEmptyHelp =>
      'In den letzten 30 Tagen gibt es keinen Eintrag dieser Art.';

  @override
  String get logShowAll => 'Alles anzeigen';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Importe noch offen, Aktivität öffnen',
      one: '1 Import noch offen, Aktivität öffnen',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'Was passiert ist';

  @override
  String get logRetrying => 'Neuer Versuch…';

  @override
  String get logRetryFailed =>
      'Der Download konnte nicht erneut eingereiht werden. Versuche es gleich noch einmal.';

  @override
  String get logRetryOld =>
      'Der Eintrag stammt aus einer alten Version: Suche den Titel erneut.';

  @override
  String get logRetryNoYoutube =>
      'Diese Version lädt nicht von YouTube herunter.';

  @override
  String get logRetryDone =>
      'Bereits erneut versucht: Sieh dir den neueren Eintrag an.';

  @override
  String get logRetryBusy => 'Läuft bereits';

  @override
  String get logRetryAlready => 'Der Titel ist bereits auf dem Gerät.';

  @override
  String get logSearchSong => 'Titel suchen';

  @override
  String get logResultTitle => 'Ergebnis';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed bestätigt',
      one: '1 bestätigt',
    );
    return '$_temp0, $review zu prüfen';
  }

  @override
  String get logSoToReview => 'Zu prüfen';

  @override
  String get logSoGone =>
      'Die Liste ist nicht mehr da: Das Protokoll behält nur die Zusammenfassung.';

  @override
  String get logGiroAdded => 'Was hinzugefügt wurde';

  @override
  String logSummaryAttention(int count) {
    return '$count zu prüfen';
  }

  @override
  String get logSummaryOk => 'Alles in Ordnung';

  @override
  String get logRetryGone =>
      'Die Folge ist nicht mehr da: Folge dem Podcast erneut und versuche es noch einmal.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Download, $title, neuer Versuch in Kürze ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'Analyse läuft';

  @override
  String get markSaving => 'Wird gespeichert';

  @override
  String get markSaved => 'In der Mediathek, zum Entfernen tippen';

  @override
  String get markOnDevice =>
      'In der Mediathek und auf dem Gerät, zum Entfernen tippen';

  @override
  String get markUserFile => 'In der Mediathek und auf dem Gerät';

  @override
  String get markError => 'Speichern fehlgeschlagen, zum Wiederholen tippen';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count fehlenden Titel zur Mediathek hinzufügen',
      one: 'Den 1 fehlenden Titel zur Mediathek hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => 'Auch die Datei entfernen?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Titel sind auf dem Gerät. Wenn du sie aus der Mediathek entfernst, werden die heruntergeladenen Dateien gelöscht.',
      one: 'Der Titel ist auf dem Gerät. Wenn du ihn aus der Mediathek entfernst, wird die heruntergeladene Datei gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'Die Datei wurde nicht entfernt: Sie wird abgespielt oder wurde geändert';

  @override
  String markWaitingStop(int percent) {
    return 'Titel werden gesucht, $percent %: zum Anhalten tippen';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel nicht gefunden',
      one: '1 Titel nicht gefunden',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'in den Favoriten';

  @override
  String get panelEpisode => 'Folge';

  @override
  String get panelChapters => 'Kapitel';

  @override
  String get panelOtherEpisodes => 'Weitere Folgen';

  @override
  String get skipBack15 => '15 Sekunden zurück';

  @override
  String get skipAhead30 => '30 Sekunden vor';

  @override
  String chapterOf(int n, int total) {
    return '$n von $total';
  }

  @override
  String chapterNumber(int n) {
    return 'Kapitel $n';
  }

  @override
  String chapterPlaying(String time) {
    return 'Läuft, noch $time';
  }

  @override
  String get episodeNoDescription => 'Keine Beschreibung';

  @override
  String get episodeNoDescriptionHint =>
      'Der Podcast hat für diese Folge keine geschrieben.';

  @override
  String get episodeWebPage => 'Seite der Folge';

  @override
  String get goToPodcast => 'Zum Podcast';

  @override
  String get episodeNext => 'Die nächste';

  @override
  String get episodeStreaming => 'per Streaming';

  @override
  String episodeJumped(String time) {
    return 'Zu $time gesprungen';
  }

  @override
  String get shortcutSkipBack => '15 Sekunden zurück (Folgen)';

  @override
  String get shortcutSkipAhead => '30 Sekunden vor (Folgen)';

  @override
  String get radioOnAirNow => 'Läuft gerade';

  @override
  String get radioSongOnAir => 'Laufender Titel';

  @override
  String get radioNoSong => 'Der Sender sagt nicht, was gerade läuft.';

  @override
  String get radioWait => 'Einen Moment';

  @override
  String get radioWaitHint =>
      'Sobald der Ton da ist, erscheint hier der Titel.';

  @override
  String get radioConnecting => 'Verbinde…';

  @override
  String get radioLost => 'Verbindung verloren';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other:
          'Das Radio ist stehen geblieben. Neuer Versuch in $seconds Sekunden.',
      one: 'Das Radio ist stehen geblieben. Neuer Versuch in 1 Sekunde.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, live';
  }

  @override
  String get panelAired => 'Gerade gelaufen';

  @override
  String get panelSimilar => 'Ähnliche';

  @override
  String get radioSimilarTitle => 'Ähnliche Sender';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Gleiches Genre ($genre) und gleiche Gegend ($country).';
  }

  @override
  String get radioSimilarNone => 'Keine ähnlichen Sender';

  @override
  String get radioAiredNone => 'Noch keine Titel';

  @override
  String get radioAiredNote =>
      'Nur was lief, während du zugehört hast. 7 Tage lang, nur auf diesem Gerät.';

  @override
  String get radioAiredOff =>
      'Der Hörverlauf ist aus: Hier wird nichts gespeichert.';

  @override
  String get radioAiredClear => 'Leeren';

  @override
  String get radioAiredClearAsk => '„Gerade gelaufen“ leeren?';

  @override
  String get radioNow => 'Jetzt';

  @override
  String get radioListening => 'Läuft';

  @override
  String get radioPickTitle => 'Welcher Titel?';

  @override
  String get radioSongAlready => 'Ist schon in deiner Bibliothek';

  @override
  String get radioSearchFailed =>
      'Die Suche ist fehlgeschlagen: Prüfe die Verbindung.';

  @override
  String get radioInfo => 'Infos zum Sender';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip-Hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Elektronisch';

  @override
  String get genreBigRnb => 'R&B und Soul';

  @override
  String get genreBigSongwriters => 'Liedermacher';

  @override
  String get genreBigItalian => 'Italienische Musik';

  @override
  String get genreBigLatin => 'Latin';

  @override
  String get genreBigReggae => 'Reggae';

  @override
  String get genreBigJazz => 'Jazz';

  @override
  String get genreBigBlues => 'Blues';

  @override
  String get genreBigClassical => 'Klassik';

  @override
  String get genreBigSoundtrack => 'Filmmusik';

  @override
  String get genreBigFolk => 'Folk und Country';

  @override
  String get genreBigReligious => 'Religiöse Musik';

  @override
  String get genreBigKids => 'Kinder';

  @override
  String get genreBigOther => 'Sonstige';

  @override
  String get genreStyleItalianRap => 'Italienischer Rap';

  @override
  String get genreStyleChristmas => 'Weihnachten';

  @override
  String get genreRecheck => 'Genres erneut prüfen';

  @override
  String get genreRecheckHelp =>
      'Fragt MusicBrainz und Discogs erneut für alle Titel; deine eigene Auswahl bleibt.';

  @override
  String get genreWaitOff => 'Die automatische Ergänzung ist aus';

  @override
  String get genreWaitOffline => 'Kein Netzwerk';

  @override
  String get genreWaitIdle => 'Ich warte, bis du die App kurz in Ruhe lässt';

  @override
  String get genreWaitOtherFirst => 'Zuerst ergänze ich die anderen Daten';

  @override
  String get genreWaitResting =>
      'Eine Quelle macht Pause, ich versuche es in ein paar Minuten erneut';

  @override
  String get genreSourcesTitle => 'Genre-Quellen';

  @override
  String get discogsKeyTitle => 'Discogs-Schlüssel, optional';

  @override
  String get discogsKeyWhat =>
      'Mit dem Schlüssel sind die Stile genauer, Album für Album, und die Wissenswerte zu Alben kommen zurück. Ohne ihn nutzt die App MusicBrainz und Apple.';

  @override
  String get discogsKeyWhere =>
      'Der Schlüssel ist kostenlos: Erstelle ein Konto auf discogs.com, öffne Einstellungen, Entwickler und erzeuge ein Token.';

  @override
  String get discogsOpenPage => 'Discogs-Seite öffnen';

  @override
  String get discogsKeyHint => 'Schlüssel hier einfügen';

  @override
  String get discogsKeyTest => 'Schlüssel testen';

  @override
  String get discogsKeyWorks => 'Der Schlüssel funktioniert.';

  @override
  String get discogsKeyRefused =>
      'Discogs hat den Schlüssel abgelehnt. Prüfe, ob du ihn vollständig kopiert hast.';

  @override
  String get discogsKeyUnreachable =>
      'Der Schlüssel kann gerade nicht geprüft werden. Versuche es später erneut.';

  @override
  String get discogsRowOff => 'MusicBrainz und Apple';

  @override
  String get discogsRowOn => 'Mit Discogs-Schlüssel';

  @override
  String get discogsOpenFailed =>
      'Der Browser lässt sich nicht öffnen. Gehe zu discogs.com.';

  @override
  String get settingsKwO24 =>
      'discogs schlüssel token genres stile musicbrainz';

  @override
  String get enrichPartGenres => 'Genres';

  @override
  String get genresSearchHint => 'In Genres suchen';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, $percent % deiner Bibliothek';
  }

  @override
  String get genreStylesTitle => 'Stile';

  @override
  String genreStylesCount(int count) {
    return 'Stile, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Filter $style entfernen';
  }

  @override
  String get genreStylesShowAll => 'Alle Stile anzeigen';

  @override
  String get genreStyleRest => 'Weitere';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count von $total Titeln',
      one: '$name, 1 von $total Titeln',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'Ohne Genre';

  @override
  String get genreNoneHelp =>
      'Keine Quelle hat sie erkannt: Tippe auf die drei Punkte eines Titels, um ihm ein Genre zu geben.';

  @override
  String genreProgress(int done, int total) {
    return 'Genauere Genres werden gesucht, $done von $total';
  }

  @override
  String get genreProgressHelp =>
      'Du kannst weiterhören, die Liste aktualisiert sich selbst.';

  @override
  String get genreMergeGenre => 'Mit anderem Genre zusammenführen';

  @override
  String get genreMergeStyle => 'Mit anderem Stil zusammenführen';

  @override
  String genreMergeTitle(String name) {
    return '$name zusammenführen mit';
  }

  @override
  String genreMergeNote(int count, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die $count Titel wechseln zu $to, auch künftige. Die Dateien bleiben unverändert.',
      one:
          'Der Titel wechselt zu $to, auch künftige. Die Dateien bleiben unverändert.',
    );
    return '$_temp0';
  }

  @override
  String get genreMergeAction => 'Zusammenführen';

  @override
  String genreMerged(String from, String to) {
    return '$from mit $to zusammengeführt';
  }

  @override
  String genreSeparate(String name) {
    return '$name wieder trennen';
  }

  @override
  String get genreRenamed => 'Name geändert';

  @override
  String get genreOriginalName => 'Zum ursprünglichen Namen zurück';

  @override
  String genreStyleGroup(String name) {
    return 'Stil $name';
  }

  @override
  String genreSheetTitle(String title) {
    return 'Genre von „$title“';
  }

  @override
  String genreSheetMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Genre von $count Titeln',
      one: 'Genre von 1 Titel',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'Die Datei bleibt unverändert; die Wahl gilt in der App und bleibt auch nach Suchen.';

  @override
  String genreSheetStyle(String genre) {
    return 'Stil in $genre';
  }

  @override
  String get genreStyleNone => 'Keiner';

  @override
  String get genreStyleNew => 'Neuer Stil';

  @override
  String get genreAuto => 'Zurück zur automatischen Wahl';

  @override
  String get discogsKeyKept =>
      'Der gespeicherte Schlüssel bleibt und funktioniert weiter.';

  @override
  String get genreStylePopItalian => 'Italienischer Pop';

  @override
  String get genreStyleFrenchRap => 'Französischer Rap';

  @override
  String get genreStyleItalianRock => 'Italienischer Rock';

  @override
  String get genreStyleBaroque => 'Barock';

  @override
  String get genreStyleRomantic => 'Romantik';

  @override
  String get genreStyleOpera => 'Oper';

  @override
  String get genreStyleContemporaryClassical => 'Zeitgenössische Klassik';

  @override
  String get genreStyleClassicalPiano => 'Klassisches Klavier';

  @override
  String get genreStyleChoral => 'Chormusik';

  @override
  String get genreStyleGames => 'Videospielmusik';

  @override
  String get genreStyleCeltic => 'Keltisch';

  @override
  String get genreStyleLiturgical => 'Liturgisch';

  @override
  String get genreStyleLullabies => 'Schlaflieder';

  @override
  String get genreStyleNeapolitan => 'Neapolitanisches Lied';

  @override
  String get genreStyleItalianFolk => 'Italienische Volksmusik';

  @override
  String get genreStyleItalianLight => 'Italienische Unterhaltungsmusik';

  @override
  String genreRenameTaken(String name) {
    return '„$name“ gibt es schon. Zum Zusammenlegen „Zusammenführen“ nutzen.';
  }

  @override
  String get importHaveFile => 'Hast du die Datei schon?';

  @override
  String get importFormats =>
      'CSV von Exportify, TuneMyMusic, Soundiiz oder Last.fm, M3U-, M3U8- oder XSPF-Playlists oder die ZIP-Datei mit allen Playlists.';

  @override
  String get importReading => 'Datei wird gelesen…';

  @override
  String get importFromSpotify => 'Von Spotify, mit Exportify';

  @override
  String get csvImportStep1 => 'Öffne exportify.net: kostenlos und ohne App.';

  @override
  String get csvImportStepExport =>
      'Tippe neben der Playlist auf «Export» oder auf «Export All», um alle in einer ZIP-Datei zu erhalten.';

  @override
  String get exportM3u8Hint => 'Zum Öffnen in anderen Musikplayern';

  @override
  String get exportCsvHint =>
      'Wie Exportify, um sie zu anderen Diensten mitzunehmen';

  @override
  String get exportJsonHint =>
      'FreeKmusic-Format: Titel, Interpret, Dauer und Speicherort jedes Titels';

  @override
  String get exportAllHint =>
      'Eine Datei pro Playlist, Favoriten inklusive, alle in einer ZIP-Datei';

  @override
  String get releasesToListen => 'Noch zu hören';

  @override
  String get releasesSeen => 'Schon gesehen';

  @override
  String get releaseFoundToday => 'heute gefunden';

  @override
  String get releaseFoundYesterday => 'gestern gefunden';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'vor $count Tagen gefunden';
  }

  @override
  String releaseFoundOn(String date) {
    return 'gefunden: $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'Titel $n von $m';
  }

  @override
  String get syncSortArtistTracks => 'Titel eines Künstlers';

  @override
  String daylistChangesAt(String time) {
    return 'wechselt um $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'Der Zeitraum „$slot“ ist ausgeschaltet';
  }

  @override
  String get daylistSlotOffHelp =>
      'Schalte ihn in den Daylist-Einstellungen ein.';

  @override
  String daylistFewTitle(String slot) {
    return 'Zu wenige Titel für „$slot“';
  }

  @override
  String daylistFewHelp(int count) {
    return 'In der Bibliothek passen weniger als $count Titel. Ändere die Genres oder die Filter dieses Zeitraums.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geräte bereit',
      one: '1 Gerät bereit',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nicht erreichbar',
      one: '1 nicht erreichbar',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'Eingeschaltet';

  @override
  String get deviceOnPaused => 'Eingeschaltet, pausiert';

  @override
  String devicePlayingNow(String title) {
    return 'Spielt „$title“';
  }

  @override
  String get deviceNoAnswer => 'Eingeschaltet, antwortet nicht';

  @override
  String get deviceOfflineHint =>
      'Schalte es ein oder verbinde es mit demselben WLAN.';

  @override
  String get devicesNotPaired => 'In der Nähe, nicht gekoppelt';

  @override
  String get devicesContinueThere => 'Dort weiter';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'An $name senden';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Mit $name synchronisieren';
  }

  @override
  String devicesJamWith(String name) {
    return 'Jam mit $name starten';
  }

  @override
  String devicesPairWith(String name) {
    return '$name koppeln';
  }

  @override
  String get devicesInviteJam => 'Leute in der Nähe in die Jam einladen';

  @override
  String get devicesEnterJam => 'Einer Jam mit Code beitreten';

  @override
  String get shareConnecting => 'Verbinde…';

  @override
  String shareConnectingTo(String host) {
    return 'Verbindung zu $host wird hergestellt.';
  }

  @override
  String get shareSaving => 'Titel werden gespeichert…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel werden auf diesem Gerät aus „$name“ entfernt',
      one: '1 Titel wird auf diesem Gerät aus „$name“ entfernt',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel werden aus den Playlists dieses Geräts entfernt',
      one: '1 Titel wird aus den Playlists dieses Geräts entfernt',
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
    return 'Die Jam spielt auf $name';
  }

  @override
  String get jamVolume => 'Lautstärke';

  @override
  String jamVolumeOf(String name) {
    return 'Lautstärke von $name';
  }

  @override
  String get jamDelayTitle => 'Audioverzögerung';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Audioverzögerung verringern';

  @override
  String get jamDelayMore => 'Audioverzögerung erhöhen';

  @override
  String get jamDelayHelp =>
      'Wenn du zwischen den Geräten ein Echo hörst, ändere die Verzögerung dieses Ausgangs.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count antworten nicht',
      one: '1 antwortet nicht',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return '$count entfernen und fehlende anfragen';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists werden von diesem Gerät entfernt: $names',
      one: '1 Playlist wird von diesem Gerät entfernt: $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Synchronisierung angewendet, aber die fehlenden Titel konnten nicht angefragt werden.';

  @override
  String get syncNotPaired =>
      'Das Gerät ist nicht mehr gekoppelt: Nichts wurde geändert.';

  @override
  String get importDiffSameLength => 'Gleiche Länge';

  @override
  String get importDiffMatches => 'Stimmt überein';

  @override
  String importDiffVersion(String name) {
    return '$name-Version';
  }

  @override
  String get importDiffOtherVersion => 'Andere Version';

  @override
  String importDiffLonger(int n) {
    return '$n s länger';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s kürzer';
  }

  @override
  String get importWantedLabel => 'Gesucht';

  @override
  String importDownloadNamed(String title, String duration) {
    return '$title, $duration herunterladen';
  }

  @override
  String importManualNamed(String title) {
    return '$title manuell suchen';
  }

  @override
  String importSkipNamed(String title) {
    return '$title überspringen';
  }

  @override
  String importMoreResults(String title) {
    return 'Weitere Treffer für $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel zu klären',
      one: '1 Titel zu klären',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n zur Auswahl';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nicht gefunden',
      one: '1 nicht gefunden',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n mit Fehlern';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel gewählt',
      one: '1 Titel gewählt',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n zu prüfen';
  }

  @override
  String get importStatusPaused => 'Pausiert';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready von $total Titeln fertig',
      one: '1 von $total Titeln fertig',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n in Arbeit';
  }

  @override
  String importStatusToFix(int n) {
    return '$n zu klären';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel klären',
      one: '1 Titel klären',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Geprüfte Titel';

  @override
  String get csvImportStartFailed =>
      'Download konnte nicht starten: versuche es erneut.';

  @override
  String get csvImportSyncFailed => 'Unterschiede konnten nicht geprüft werden';

  @override
  String get importManualFailed => 'Suche fehlgeschlagen: versuche es erneut.';

  @override
  String get exportifySyncSelectAll => 'Alle auswählen';

  @override
  String get exportifySyncPickFirst => 'Playlists wählen';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n neue Playlists zur Auswahl',
      one: '1 neue Playlist zur Auswahl',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Playlists zur Auswahl',
      one: '1 Playlist zur Auswahl',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n von $total neuen Playlists gewählt',
      one: '1 von $total neuen Playlists gewählt',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n von $total Playlists gewählt',
      one: '1 von $total Playlists gewählt',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n schon aktuell',
      one: '1 schon aktuell',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '„$title“ ist wieder in der Bibliothek';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel in der Bibliothek ausgeblendet',
      one: '1 Titel in der Bibliothek ausgeblendet',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return '$title wiederherstellen';
  }

  @override
  String get dupKeeps => 'Wird behalten';

  @override
  String get dupHides => 'Wird ausgeblendet';

  @override
  String get dupKeepThis => 'Diesen behalten';

  @override
  String dupKeepThisName(String name) {
    return '$name behalten';
  }

  @override
  String detailsOf(String name) {
    return 'Details zu $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'Weitere Aktionen für $name';
  }

  @override
  String get tagBackupsShortTitle => 'Dateikopien';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kopien, $size',
      one: '1 Kopie, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'Das Original jeder neu geschriebenen Datei. Die letzten $count bleiben erhalten, bis zu $size.';
  }

  @override
  String get exportifySyncNewWord => 'Neu';

  @override
  String dupNameIn(String name, String folder) {
    return '$name im Ordner $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Dateien nicht angerührt: Die Titel sind nicht mehr ausgeblendet oder die behaltenen Kopien fehlen.',
      one: '1 Datei nicht angerührt: Der Titel ist nicht mehr ausgeblendet oder die behaltene Kopie fehlt.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem =>
      'Nicht gelungen: erneut versuchen oder manuell suchen';

  @override
  String get importDiffOtherTitle => 'Anderer Titel';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nichts zu synchronisieren: $n schon aktuell',
      one: 'Nichts zu synchronisieren: 1 schon aktuell',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n warten auf deine Auswahl',
      one: '1 wartet auf deine Auswahl',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteNone =>
      'Keine Dateien zum Löschen: Die behaltene Kopie fehlt oder ist dieselbe Datei.';

  @override
  String get sidebarCollapse => 'Seitenleiste einklappen';

  @override
  String get sidebarExpand => 'Seitenleiste ausklappen';

  @override
  String get shortcutSidebar => 'Seitenleiste ein- oder ausklappen';

  @override
  String get shortcutQueue => 'Warteschlange ein- oder ausblenden';

  @override
  String get shortcutFullScreen => 'Vollbild';

  @override
  String activityMeasure(int done, int total) {
    return 'Messung $done von $total';
  }

  @override
  String get measureNotificationText => 'Tempo und Intensität';

  @override
  String get measureCardTitle => 'Messung von Tempo und Intensität';

  @override
  String measureCount(int done, int total) {
    return '$done von $total';
  }

  @override
  String get measureProgressLabel => 'Gemessene Titel';

  @override
  String get measureNow => 'Jetzt messen';

  @override
  String get measureRunning => 'Messung läuft.';

  @override
  String get measurePaused => 'Angehalten. Der Stand bleibt erhalten.';

  @override
  String get measureWaiting =>
      'Startet von selbst, sobald das Gerät lädt. Du kannst sie auch sofort starten.';

  @override
  String get measureDone => 'Alle messbaren Titel sind gemessen.';

  @override
  String get measureEmpty => 'Es gibt keine Titel zum Messen.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel können nicht gemessen werden',
      one: '1 Titel kann nicht gemessen werden',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Nicht unterstütztes Format (Opus, WebM)';

  @override
  String get measureBadFile => 'Datei nicht lesbar';

  @override
  String get traitIntensity => 'Intensität';

  @override
  String get traitVoice => 'Gesang';

  @override
  String get traitLanguage => 'Sprache';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Niedrig',
      'medium': 'Mittel',
      'other': 'Hoch',
    });
    return '$_temp0';
  }

  @override
  String get traitSung => 'Mit Gesang';

  @override
  String get traitInstrumental => 'Instrumental';

  @override
  String traitSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'manual': 'von Hand',
      'measured': 'gemessen',
      'deezer': 'Deezer',
      'lyrics': 'aus dem Songtext',
      'other': 'so markiert',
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
      'en': 'Englisch',
      'it': 'Italienisch',
      'es': 'Spanisch',
      'fr': 'Französisch',
      'de': 'Deutsch',
      'pt': 'Portugiesisch',
      'ja': 'Japanisch',
      'ko': 'Koreanisch',
      'zh': 'Chinesisch',
      'ru': 'Russisch',
      'ar': 'Arabisch',
      'hi': 'Hindi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Startet, sobald du das Telefon in Ruhe lässt. Du kannst sie auch sofort starten.';

  @override
  String get measureIdleWaitDesktop =>
      'Startet, wenn du den Computer nicht benutzt. Du kannst sie auch sofort starten.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien sind gerade nicht erreichbar.',
      one: '1 Datei ist gerade nicht erreichbar.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm tempo intensität messung';

  @override
  String get daylistPreferHint => 'eines genügt';

  @override
  String get daylistAvoidChip => 'Meiden';

  @override
  String get daylistTempo => 'Tempo';

  @override
  String get daylistTempoHint => 'Schläge pro Minute';

  @override
  String get daylistBpmSlow => 'Langsam';

  @override
  String get daylistBpmMedium => 'Mittel';

  @override
  String get daylistBpmFast => 'Schnell';

  @override
  String get daylistBpmAll => 'Alle';

  @override
  String daylistBpmUpTo(int max) {
    return 'bis $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'ab $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value oder weniger';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value oder mehr';
  }

  @override
  String get daylistBpmMinHandle => 'Mindesttempo';

  @override
  String get daylistBpmMaxHandle => 'Höchsttempo';

  @override
  String get daylistBpmNoLimit => 'keine Grenze';

  @override
  String get daylistIntensityHint => 'auch mehrere';

  @override
  String get daylistEra => 'Epoche';

  @override
  String get daylistLyricsLanguage => 'Sprache des Textes';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Titel ohne BPM einbeziehen',
      one: 'Den Titel ohne BPM einbeziehen',
      zero: 'Die Titel ohne BPM einbeziehen',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Titel ohne Intensität einbeziehen',
      one: 'Den Titel ohne Intensität einbeziehen',
      zero: 'Die Titel ohne Intensität einbeziehen',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Titel ohne Jahr einbeziehen',
      one: 'Den Titel ohne Jahr einbeziehen',
      zero: 'Die Titel ohne Jahr einbeziehen',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Titel ohne Stimmangabe einbeziehen',
      one: 'Den Titel ohne Stimmangabe einbeziehen',
      zero: 'Die Titel ohne Stimmangabe einbeziehen',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Titel ohne Sprache einbeziehen',
      one: 'Den Titel ohne Sprache einbeziehen',
      zero: 'Die Titel ohne Sprache einbeziehen',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'Intensität',
      'era': 'Jahr',
      'voice': 'Stimmangabe',
      'other': 'Sprache',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count ohne $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'inklusive $count ohne $what',
      one: 'inklusive 1 ohne $what',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'keine wegen fehlender Daten ausgeschlossen';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'passende Titel',
      one: 'passender Titel',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'Liste öffnen';

  @override
  String daylistTooFewNow(int min) {
    return 'Zu wenige: $min sind nötig, die Daylist wird nicht erstellt.';
  }

  @override
  String get daylistOneNotEnough =>
      'Einen einzelnen Filter zu entfernen reicht nicht.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Tempo',
      'intensity': 'Intensität',
      'era': 'Epoche',
      'voice': 'Stimme',
      'other': 'Sprache',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Ohne $name: $count';
  }

  @override
  String get daylistDrop => 'Entfernen';

  @override
  String daylistMeasured(int done, int total) {
    return '$done von $total gemessen';
  }

  @override
  String get daylistCopy => 'Aus einem anderen Zeitfenster kopieren';

  @override
  String daylistCopyNote(String slot) {
    return 'Ersetzt Genres, gemiedene Genres und Filter von $slot. Uhrzeit, Anteil und Ein/Aus bleiben.';
  }

  @override
  String get daylistCopyOff => 'aus';

  @override
  String get daylistAllGenres => 'Alle Genres';

  @override
  String daylistFilterIntensity(String list) {
    return 'Intensität $list';
  }

  @override
  String daylistFilterEra(String list) {
    return 'Jahre $list';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head und $last';
  }

  @override
  String get daylistNoSuitable => 'Keine passenden Titel';

  @override
  String get daylistNoSuitableHelp =>
      'Lockere die Filter oder die Genres dieser Tageszeit.';

  @override
  String get traitsEditTitle => 'Tempo, Gesang und Sprache korrigieren';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Titel ausgewählt',
      one: '1 Titel ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Tempo (BPM)';

  @override
  String get traitsDouble => 'Verdoppeln';

  @override
  String get traitsHalve => 'Halbieren';

  @override
  String get traitsLangTwo => 'Sprache, höchstens zwei';

  @override
  String get traitsBackToAuto => 'Zurück zu automatisch';

  @override
  String get traitsAutomatic => 'Automatisch';

  @override
  String get traitsKeep => 'Nicht ändern';

  @override
  String get traitsDiffer => 'Verschiedene Werte';

  @override
  String get traitsUnknown => 'Unbekannt';

  @override
  String get traitsBpmError => 'Gib eine Zahl zwischen 30 und 300 ein';

  @override
  String get traitsSaveFailed =>
      'Korrektur nicht gespeichert, erneut versuchen';

  @override
  String traitsSaveMany(int n) {
    return 'Für $n speichern';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Korrekturen von Tempo, Gesang und Sprache',
      one: '1 Korrektur von Tempo, Gesang und Sprache',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Im Hintergrund weitermachen';

  @override
  String get backgroundEnrichHint =>
      'Beim Laden ohne Grenzen, im Akkubetrieb bis 50 %.';

  @override
  String get backgroundEnrichNever => 'Zuletzt im Hintergrund: nie';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel ergänzt',
      one: '1 Titel ergänzt',
    );
    return 'Zuletzt im Hintergrund: $when, $_temp0';
  }

  @override
  String get logChipBackground => 'App im Hintergrund';

  @override
  String get settingsKwO26 =>
      'Hintergrund Bildschirm aus Laden Akku Benachrichtigung';

  @override
  String get themeWallpaper => 'PC-Hintergrundbild';

  @override
  String get themeWallpaperHint =>
      'Folgt den Farben des Hintergrundbilds des Computers';
}
