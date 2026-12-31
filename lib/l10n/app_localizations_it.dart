// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'Le modifiche restano solo nella libreria; i file non vengono toccati. Puoi cambiarlo in Impostazioni, «Salva le modifiche dentro i file musicali».';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Scansiona';

  @override
  String get noTracks => 'Nessun brano. Scegli una cartella e scansiona.';

  @override
  String get openSettings => 'Apri impostazioni';

  @override
  String get permissionDenied => 'Permesso di lettura audio negato';

  @override
  String get permissionExplain =>
      'FreeKmusic ha bisogno del permesso di leggere i file audio per mostrare la tua musica.';

  @override
  String get navLibrary => 'Libreria';

  @override
  String get navFavorites => 'Preferiti';

  @override
  String get navPlaylists => 'Playlist';

  @override
  String get navSettings => 'Impostazioni';

  @override
  String get tracks => 'Brani';

  @override
  String get albums => 'Album';

  @override
  String get artists => 'Artisti';

  @override
  String get searchHint => 'Cerca';

  @override
  String get clearSearch => 'Cancella ricerca';

  @override
  String get sortBy => 'Ordina per';

  @override
  String get addMusicFolder => 'Aggiungi la tua cartella musicale';

  @override
  String get addFolder => 'Aggiungi cartella';

  @override
  String get folders => 'Cartelle musicali';

  @override
  String get refreshLibrary => 'Aggiorna libreria';

  @override
  String get removeFolder => 'Rimuovi cartella';

  @override
  String get unknownArtist => 'Artista sconosciuto';

  @override
  String get unknownAlbum => 'Album sconosciuto';

  @override
  String get variousArtists => 'Artisti vari';

  @override
  String get play => 'Riproduci';

  @override
  String get shuffle => 'Casuale';

  @override
  String get queue => 'Coda';

  @override
  String get nowPlaying => 'In riproduzione';

  @override
  String get nothingPlaying => 'Nessun brano in riproduzione';

  @override
  String get mute => 'Muto';

  @override
  String get scanning => 'Scansione in corso…';

  @override
  String get emptyQueue => 'La coda è vuota';

  @override
  String get noResults => 'Nessun risultato';

  @override
  String get sortDefault => 'Predefinito';

  @override
  String get sortPersonal => 'Ordine personale';

  @override
  String get sortTitle => 'Titolo';

  @override
  String get sortArtist => 'Artista';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortYear => 'Anno';

  @override
  String get sortAdded => 'Aggiunti di recente';

  @override
  String get sortDuration => 'Durata';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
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
      other: '$countString album',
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
      other: '$countString playlist',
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
      other: '$countString artisti',
      one: '1 artista',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'Nessun brano';

  @override
  String get addedToFavorites => 'Aggiunto ai preferiti';

  @override
  String get removedFromFavorites => 'Rimosso dai preferiti';

  @override
  String get undo => 'Annulla';

  @override
  String get favoritesEmptyTitle => 'Nessun preferito, per ora';

  @override
  String get favoritesEmptyHelp => 'Tocca il cuore su un brano e lo trovi qui.';

  @override
  String get openAllTracks => 'Apri tutti i brani';

  @override
  String get newPlaylist => 'Nuova playlist';

  @override
  String get playlistName => 'Nome della playlist';

  @override
  String get create => 'Crea';

  @override
  String get cancel => 'Annulla';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get rename => 'Rinomina';

  @override
  String get noPlaylists => 'Nessuna playlist. Creane una.';

  @override
  String get addToPlaylist => 'Aggiungi a playlist…';

  @override
  String addedToPlaylist(String name) {
    return 'Aggiunto a «$name»';
  }

  @override
  String get addToQueue => 'Aggiungi in coda';

  @override
  String get addedToQueue => 'Aggiunto in coda';

  @override
  String get favorite => 'Preferito';

  @override
  String get removeFromFavorites => 'Rimuovi dai preferiti';

  @override
  String get removeFromList => 'Rimuovi';

  @override
  String get editInfo => 'Modifica dati';

  @override
  String get details => 'Dettagli';

  @override
  String get showInFolder => 'Mostra nella cartella';

  @override
  String get detailPath => 'Percorso';

  @override
  String get detailFormat => 'Formato';

  @override
  String get detailSize => 'Dimensione';

  @override
  String get detailDuration => 'Durata';

  @override
  String get detailAdded => 'Aggiunto il';

  @override
  String get detailPlays => 'Riproduzioni';

  @override
  String get close => 'Chiudi';

  @override
  String get fieldTitle => 'Titolo';

  @override
  String get fieldArtist => 'Artista';

  @override
  String get fieldAlbum => 'Album';

  @override
  String get fieldAlbumArtist => 'Artista album';

  @override
  String get fieldYear => 'Anno';

  @override
  String get fieldTrackNumber => 'Numero traccia';

  @override
  String get fieldGenre => 'Genere';

  @override
  String get restoreFromFile => 'Ripristina dai tag del file';

  @override
  String get titleRequired => 'Il titolo non può essere vuoto';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeNotte => 'Notte viola';

  @override
  String get themeOled => 'Nero puro';

  @override
  String get settingsTextSize => 'Dimensione testo';

  @override
  String get textSmall => 'Piccolo';

  @override
  String get textNormal => 'Normale';

  @override
  String get textLarge => 'Grande';

  @override
  String get settingsCompact => 'Elenchi più stretti';

  @override
  String get settingsReducedMotion => 'Animazioni ridotte';

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get rescanNow => 'Cerca nuovi brani';

  @override
  String get coverCacheCleared => 'Cache copertine svuotata';

  @override
  String get settingsOnline => 'Online';

  @override
  String get settingsPageAppearance => 'Aspetto';

  @override
  String get settingsPagePlayback => 'Riproduzione';

  @override
  String get settingsPageLibrary => 'Libreria';

  @override
  String get settingsPageOnline => 'Online e download';

  @override
  String get settingsPageNetwork => 'Rete e dispositivi';

  @override
  String get settingsPageBackup => 'Backup';

  @override
  String get settingsPageAdvanced => 'Informazioni e aiuto';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders cartelle',
      one: '1 cartella',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks brani',
      one: '1 brano',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String summaryTrusted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivi',
      one: '1 dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'stesso volume';

  @override
  String get summaryBackup => 'Esporta e ripristina la libreria';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Apri Riproduzione';

  @override
  String get autoEnrich => 'Completa da solo i brani nuovi';

  @override
  String get autoEnrichHint =>
      'Cerca metadati e copertine online per i brani nuovi';

  @override
  String get autoLyrics => 'Testi automatici';

  @override
  String get autoLyricsHint => 'Scarica i testi da LRCLIB per i brani nuovi';

  @override
  String appVersion(String version) {
    return 'Versione $version';
  }

  @override
  String get licenses => 'Licenze';

  @override
  String get aboutLicenseGpl => 'Licenza: GNU GPLv3';

  @override
  String get removeFromLibrary => 'Rimuovi dalla libreria';

  @override
  String get ignore => 'Ignora';

  @override
  String get retry => 'Riprova';

  @override
  String scanFailed(String error) {
    return 'Scansione non riuscita: $error';
  }

  @override
  String playbackError(String reason, String title) {
    return 'Impossibile riprodurre «$title»: $reason';
  }

  @override
  String get reasonFileMissing => 'file non trovato';

  @override
  String get reasonUnplayable => 'file non riproducibile';

  @override
  String get reasonNotInLibrary => 'brano non presente in libreria';

  @override
  String get reasonOnlineUnavailable => 'brano online non disponibile';

  @override
  String get reasonEpisodeUnavailable =>
      'episodio non disponibile, controlla la connessione';

  @override
  String get reasonAgeRestricted =>
      'vietato ai minori, nessuna traccia audio trovata';

  @override
  String get searchWeb => 'Cerca info sul web';

  @override
  String get enrichPreviewTitle => 'Anteprima informazioni';

  @override
  String get apply => 'Applica';

  @override
  String get nothingFound => 'Nessuna informazione trovata';

  @override
  String get userEditedLocked => 'Modificato da te: non viene sovrascritto';

  @override
  String get fieldCover => 'Copertina';

  @override
  String get fieldLyrics => 'Testo';

  @override
  String get fieldCuriosity => 'Curiosità';

  @override
  String get enrichAlbum => 'Arricchisci album';

  @override
  String get enrichLibrary => 'Completa i dati di tutti i brani';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated aggiornati, $notFound non trovati';
  }

  @override
  String get enrichBusy => 'Un arricchimento è già in corso';

  @override
  String get enrichNothingToDo =>
      'Niente da arricchire: ai brani non manca nulla';

  @override
  String get serviceUnavailable =>
      'Servizio non disponibile, riprova più tardi';

  @override
  String get lyrics => 'Testo';

  @override
  String get searchLyrics => 'Cerca testo';

  @override
  String get noLyrics => 'Nessun testo disponibile';

  @override
  String get lyricsNotFound => 'Testo non trovato';

  @override
  String get copy => 'Copia';

  @override
  String get copied => 'Copiato';

  @override
  String get sourceWikipedia => 'Fonte: Wikipedia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Cerca o incolla un link';

  @override
  String get ytDownload => 'Scarica';

  @override
  String get listenAction => 'Ascolta';

  @override
  String get ytAlreadyInLibrary => 'Già in libreria';

  @override
  String get ytNoResults => 'Nessun risultato';

  @override
  String get ytDownloading => 'Download in corso';

  @override
  String get ytErrUnavailable => 'Video non disponibile (età/regione/privato)';

  @override
  String get ytErrNetwork => 'Rete non disponibile';

  @override
  String get ytErrChanged =>
      'YouTube ha cambiato qualcosa: aggiorna l’app o il pacchetto';

  @override
  String get ytNoFolder => 'Aggiungi prima una cartella musicale';

  @override
  String get ytLegal =>
      'Solo per uso personale. Rispetta i diritti d’autore e i termini di YouTube.';

  @override
  String get useDefaultFolder => 'Usa la cartella Musica del dispositivo';

  @override
  String get ytErrToolMissing =>
      'yt-dlp non trovato: installalo (pip install -U yt-dlp) e riprova';

  @override
  String get ytErrRateLimited =>
      'YouTube ha chiesto di rallentare: riprova tra qualche minuto';

  @override
  String get playlistChangeCover => 'Cambia copertina';

  @override
  String get playlistRemoveCover => 'Rimuovi copertina';

  @override
  String get coverTooLarge => 'Immagine troppo grande (max 4 MB)';

  @override
  String get addSongs => 'Aggiungi brani';

  @override
  String addNSongs(int count) {
    return 'Aggiungi ($count)';
  }

  @override
  String get allSongsInPlaylist => 'Tutti i brani sono già nella playlist';

  @override
  String get shareTitle => 'Collega a mano';

  @override
  String get shareAll => 'Tutta la libreria';

  @override
  String get sharePick => 'Scegli brani';

  @override
  String get shareStart => 'Avvia condivisione';

  @override
  String get shareStop => 'Ferma';

  @override
  String get shareActive => 'Condivisione attiva';

  @override
  String get shareAddress => 'Indirizzo';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Connetti';

  @override
  String shareDownloadSelected(int count) {
    return 'Scarica selezionati ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Brano $done di $total';
  }

  @override
  String shareDone(int count) {
    return '$count brani ricevuti';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Connesso a $name';
  }

  @override
  String get shareErrUnreachable =>
      'Dispositivo non raggiungibile: controlla indirizzo e Wi-Fi';

  @override
  String get shareErrPin => 'PIN errato';

  @override
  String get shareErrBlocked => 'Troppi tentativi: riprova tra un minuto';

  @override
  String get shareErrNotCodecore => 'Non è un dispositivo FreeKmusic';

  @override
  String get shareErrFailed =>
      'Trasferimento non riuscito. Controlla la connessione e riprova.';

  @override
  String get shareNoNetwork => 'Nessuna rete locale trovata';

  @override
  String get shareFirewall =>
      'Windows può chiedere il permesso del firewall alla prima condivisione.';

  @override
  String get shareHint =>
      'Avvia qui, poi scrivi indirizzo e PIN sull’altro dispositivo. Stesso Wi-Fi.';

  @override
  String get shareAction => 'Condividi';

  @override
  String get shareCopied => 'Testo copiato negli appunti';

  @override
  String get sendToDeviceMenu => 'Invia a un dispositivo';

  @override
  String get shareDeviceName => 'Nome dispositivo';

  @override
  String get sleepTimer => 'Timer di spegnimento';

  @override
  String sleepMinutes(int count) {
    return '$count minuti';
  }

  @override
  String get sleepEndOfTrack => 'A fine brano';

  @override
  String get sleepCancel => 'Annulla timer';

  @override
  String get pause => 'Pausa';

  @override
  String get nextTrack => 'Brano successivo';

  @override
  String get previousTrack => 'Brano precedente';

  @override
  String get repeat => 'Ripeti';

  @override
  String get repeatModeOff => 'Ripeti: spenta';

  @override
  String get repeatModeAll => 'Ripeti: tutto';

  @override
  String get repeatModeOne => 'Ripeti: brano';

  @override
  String get back => 'Indietro';

  @override
  String get seekPosition => 'Posizione nel brano';

  @override
  String get normalizeVolume => 'Stesso volume per tutti i brani';

  @override
  String get normalizeVolumeHint => 'Livella i brani registrati più forti';

  @override
  String get searchingDevices => 'Ricerca di dispositivi sulla rete…';

  @override
  String get noDevicesHint =>
      'Nessun dispositivo trovato. Sull’altro dispositivo apri l’app sulla stessa rete e attiva «Ricevi dalla rete locale».';

  @override
  String sendToDevice(String name) {
    return 'Invia a $name';
  }

  @override
  String offerSent(String name) {
    return 'Richiesta inviata a $name';
  }

  @override
  String get offerChooseFirst => 'Scegli prima i brani da inviare';

  @override
  String get sentRequests => 'Richieste inviate';

  @override
  String get receivedRequests => 'Richieste ricevute';

  @override
  String get offerPending => 'In attesa di risposta';

  @override
  String get offerAccepted => 'Accettata';

  @override
  String get offerDeclined => 'Rifiutata';

  @override
  String get offerCancelled => 'Annullata';

  @override
  String get offerExpired => 'Scaduta';

  @override
  String get offerDone => 'Completata';

  @override
  String get offerFailed => 'Non riuscita';

  @override
  String incomingTitle(String name) {
    return '$name vuole inviarti dei brani';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count brani, $size MB';
  }

  @override
  String get accept => 'Accetta';

  @override
  String get decline => 'Rifiuta';

  @override
  String receivingProgress(int done, int total) {
    return 'Ricezione $done/$total';
  }

  @override
  String get receiveFromLan => 'Ricevi dalla rete locale';

  @override
  String get receiveFromLanHint =>
      'Rende il dispositivo visibile e riceve richieste anche in background. Su Android mostra una notifica fissa con cui puoi disattivarlo';

  @override
  String get receiveServiceTitle => 'FreeKmusic è visibile sulla rete';

  @override
  String get receiveServiceText =>
      'Pronto a ricevere brani dai dispositivi vicini';

  @override
  String get receiveServiceDisable => 'Disattiva';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'In attesa che $name accetti…';
  }

  @override
  String jamDeclined(String name) {
    return '$name ha rifiutato la Jam';
  }

  @override
  String jamBusy(String name) {
    return '$name ha già una Jam in corso';
  }

  @override
  String get jamUnreachable => 'Dispositivo non raggiungibile';

  @override
  String jamIncomingTitle(String name) {
    return '$name vuole avviare una Jam';
  }

  @override
  String get jamIncomingBody => 'Ascoltate insieme da una coda condivisa.';

  @override
  String get jamQueue => 'Coda condivisa';

  @override
  String get jamModeHost => 'Coda dell’host';

  @override
  String get jamModeTogether => 'Coda insieme';

  @override
  String get jamModeGuestHint => 'La modalità della coda la sceglie l’host';

  @override
  String get jamSuggested => 'Suggerito';

  @override
  String get jamEmpty => 'Metti in coda dalla libreria o dalla ricerca';

  @override
  String jamOnlineFailed(String title) {
    return 'Impossibile aggiungere «$title» alla Jam';
  }

  @override
  String jamAddedBy(String name) {
    return 'aggiunto da $name';
  }

  @override
  String get jamJumpHere => 'Salta qui';

  @override
  String get jamYou => 'te';

  @override
  String get jamGuest => 'Ospite';

  @override
  String get jamAddToJam => 'Aggiungi alla Jam';

  @override
  String jamAdded(int count) {
    return 'Aggiunti alla Jam: $count';
  }

  @override
  String get jamOutput => 'Uscita audio';

  @override
  String get jamOutputHere => 'Questo dispositivo';

  @override
  String get jamEnd => 'Termina Jam';

  @override
  String get jamLeave => 'Esci dalla Jam';

  @override
  String get jamEnded => 'La Jam è terminata';

  @override
  String get jamLost => 'Connessione persa';

  @override
  String get jamNothingPlaying => 'Niente in riproduzione';

  @override
  String get jamUnavailable => 'Non disponibile';

  @override
  String get jamPlaying => 'La Jam è attiva';

  @override
  String get jamOpen => 'Apri la Jam';

  @override
  String jamSynced(int ms) {
    return 'Sincronizzato, scarto $ms ms';
  }

  @override
  String get jamSyncing => 'Allineo il suono…';

  @override
  String get renamePlaylist => 'Rinomina playlist';

  @override
  String get confirmRemoveFolderTitle => 'Rimuovere la cartella?';

  @override
  String get confirmClearCoversTitle => 'Svuotare la cache delle copertine?';

  @override
  String get confirmClearCoversBody =>
      'Le copertine verranno ricreate alla prossima scansione.';

  @override
  String get confirmRestoreTitle => 'Ripristinare dai tag del file?';

  @override
  String get confirmRestoreBody =>
      'Le tue modifiche a questo brano verranno sostituite con i dati del file.';

  @override
  String get removedFromPlaylist => 'Rimosso dalla playlist';

  @override
  String get removedFromQueue => 'Rimosso dalla coda';

  @override
  String get ytSearchPrompt => 'Cerca un brano o incolla un link';

  @override
  String get loadFailed => 'Non riesco a caricare i dati. Riprova.';

  @override
  String get artistLoadingSongs => 'Carico i brani…';

  @override
  String get artistTopMissing => 'Top non disponibile';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Cerca';

  @override
  String get devicesTitle => 'Dispositivi';

  @override
  String get devicesJamActive => 'Jam attiva';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n persone',
      one: 'Jam, 1 persona',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Ricevi dalla rete locale';

  @override
  String get devicesVisibleHint =>
      'Per ricevere brani o fare una Jam, gli altri dispositivi devono poterti vedere sulla rete.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Invia';

  @override
  String get devicesMore => 'IP, PIN e ricezione';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n persone',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'In riproduzione da';

  @override
  String get playContextSearch => 'Ricerca';

  @override
  String get allTracks => 'Tutti i brani';

  @override
  String get trackInfo => 'Dettagli';

  @override
  String get searchCuriosity => 'Cerca curiosità';

  @override
  String get copyLink => 'Copia link';

  @override
  String get moreActions => 'Altre azioni';

  @override
  String get sleepChipEnd => 'fine brano';

  @override
  String get yourLibrary => 'La tua libreria';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Playlist di $n brani',
      one: 'Playlist di 1 brano',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Ascoltati di recente';

  @override
  String get sortAddedRecently => 'Aggiunti di recente';

  @override
  String get sortTitleAToZ => 'Titolo A–Z';

  @override
  String get sortMostPlayed => 'Più ascoltati';

  @override
  String get sortTrackCount => 'Numero di brani';

  @override
  String get sortAscending => 'Crescente';

  @override
  String get sortDescending => 'Decrescente';

  @override
  String get viewAsGrid => 'Mostra come griglia';

  @override
  String get viewAsList => 'Mostra come elenco';

  @override
  String get kindAlbum => 'Album';

  @override
  String get kindArtist => 'Artista';

  @override
  String get kindPlaylist => 'Playlist';

  @override
  String discN(int n) {
    return 'Disco $n';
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
  String get mostPlayed => 'Più ascoltati';

  @override
  String get albumsSection => 'Album';

  @override
  String get editOrder => 'Modifica ordine';

  @override
  String get finishEditing => 'Fine';

  @override
  String get removeFromPlaylistAction => 'Rimuovi dalla playlist';

  @override
  String get noTracksInPlaylist => 'Questa playlist è vuota';

  @override
  String get greetingMorning => 'Buongiorno';

  @override
  String get greetingAfternoon => 'Buon pomeriggio';

  @override
  String get greetingEvening => 'Buonasera';

  @override
  String get resumeAreaTrack => 'Brano';

  @override
  String get homeResume => 'Riprendi';

  @override
  String get homeTopTracks => 'I più ascoltati';

  @override
  String get homeRediscover => 'Da riscoprire';

  @override
  String get homeShuffleAll => 'Casuale su tutto';

  @override
  String homeShuffleAllSub(String tracks, String hours) {
    return '$tracks, $hours';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ore',
      one: '1 ora',
      zero: 'meno di un’ora',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Aggiunti da poco';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Brano $n di $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source: brano $n di $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mancano $count min',
      one: 'manca 1 min',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Mostra i brani aggiunti da poco';

  @override
  String get showAll => 'Tutti';

  @override
  String get recentSearches => 'Ricerche recenti';

  @override
  String get genresTitle => 'Generi';

  @override
  String get gotIt => 'Ho capito';

  @override
  String get searchEmptyLibrary => 'Nessun risultato in libreria';

  @override
  String get ytInfoTooltip => 'Informazioni sull’uso';

  @override
  String removeRecentSearch(String query) {
    return 'Rimuovi «$query» dalle ricerche recenti';
  }

  @override
  String get groupGoTo => 'Vai a';

  @override
  String get goToAlbum => 'Vai all’album';

  @override
  String get goToArtist => 'Vai all’artista';

  @override
  String get groupQueue => 'Coda';

  @override
  String get groupCollection => 'Raccolta';

  @override
  String get groupEdit => 'Modifica';

  @override
  String get groupOther => 'Altro';

  @override
  String get queueNowPlaying => 'In riproduzione';

  @override
  String get queueNext => 'Prossimi';

  @override
  String get queueClear => 'Svuota';

  @override
  String get queueCleared => 'Coda svuotata';

  @override
  String get jamHostTag => 'host';

  @override
  String get jamSeekInvalid => 'Posizione non valida per questo brano';

  @override
  String get jamEndConfirmTitle => 'Terminare la Jam per tutti?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'I $n ospiti verranno disconnessi e la coda condivisa verrà chiusa.',
      one: 'L’ospite verrà disconnesso e la coda condivisa verrà chiusa.',
      zero: 'La coda condivisa verrà chiusa.',
    );
    return '$_temp0';
  }

  @override
  String get jamEndConfirmAction => 'Termina';

  @override
  String jamParticipantsLabel(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n partecipanti: $names',
      one: '1 partecipante: $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'Nessuna Jam in corso';

  @override
  String get activityTitle => 'Attività';

  @override
  String activityScan(int done, int total) {
    return 'Scansione: $done di $total';
  }

  @override
  String get activityScanIdle => 'Scansione in corso';

  @override
  String activityEnrich(int done, int total) {
    return 'Arricchimento: $done di $total';
  }

  @override
  String activityDownload(String title) {
    return 'Download, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Invio a $name, $n brani';
  }

  @override
  String get activityNone => 'Nessuna attività';

  @override
  String get importPhaseSearching => 'In ricerca…';

  @override
  String importPhaseDownloading(int percent) {
    return 'Download $percent %';
  }

  @override
  String get importPhaseRetry => 'Nuovo tentativo a breve';

  @override
  String get importPhaseEnriching => 'Arricchimento…';

  @override
  String get importPhaseDownloadStart => 'Download…';

  @override
  String get importFilterAll => 'Tutti';

  @override
  String get importFilterActive => 'In corso';

  @override
  String get importFilterProblems => 'Da sistemare';

  @override
  String get importFilterDone => 'Fatti';

  @override
  String get importRowsNone => 'Nessun brano qui';

  @override
  String get activityLog => 'Registro';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voci',
      one: '1 voce',
      zero: 'Vuoto',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Ancora niente da mostrare';

  @override
  String logImport(String name) {
    return 'Importazione «$name»';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done di $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'YouTube chiede una pausa: riprendo alle $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'Rete assente: riprovo alle $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Importazione «$name» in pausa';
  }

  @override
  String get downloadsNotificationTitle => 'Download in corso';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n attività in corso';
  }

  @override
  String get removeAll => 'Rimuovi tutti';

  @override
  String get csvImportMenu => 'Importa da Exportify (CSV)';

  @override
  String get csvImportIntroTitle => 'Importa una playlist';

  @override
  String get csvImportStep2 =>
      'Tocca «Get Started» e accedi con il tuo account Spotify.';

  @override
  String get csvImportNote =>
      'FreeKmusic cerca i brani nella tua libreria e scarica gli altri da YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Verranno collegati solo i brani già presenti nella tua libreria.';

  @override
  String get csvImportCopy => 'Copia indirizzo';

  @override
  String get csvImportCopied => 'Indirizzo copiato';

  @override
  String get csvImportPick => 'Scegli file';

  @override
  String get csvImportNotExportify =>
      'Formato non riconosciuto. Scegli un CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) o una playlist M3U/M3U8/XSPF.';

  @override
  String get csvImportReadFailed => 'Impossibile leggere il file.';

  @override
  String get csvImportPreviewTitle => 'Importa playlist';

  @override
  String get csvImportName => 'Nome della playlist';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total brani, $known già in libreria, $todo da scaricare';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n righe ignorate (podcast o file locali)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Tempo stimato: circa $minutes min';
  }

  @override
  String get csvImportExists => 'Esiste già una playlist con questo nome';

  @override
  String get csvImportUpdate =>
      'Aggiorna quella esistente (aggiunge solo i brani nuovi)';

  @override
  String get csvImportNew => 'Crea una nuova playlist';

  @override
  String get csvImportGo => 'Importa';

  @override
  String get csvImportStarted => 'Importazione avviata: la segui in Attività';

  @override
  String activityImport(String name, int done, int total) {
    return 'Importazione «$name»: $done di $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Importazione «$name»: in pausa, $done di $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing non trovati',
      one: '1 non trovato',
    );
    return 'Importazione: $done di $total, $review da verificare, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing non trovati',
      one: '1 non trovato',
    );
    return 'Importazione in pausa: $done di $total, $review da verificare, $_temp0';
  }

  @override
  String get csvImportReview => 'Rivedi';

  @override
  String get csvImportResume => 'Riprendi';

  @override
  String get csvImportPause => 'Pausa';

  @override
  String get csvImportCancelTitle => 'Annullare l’importazione?';

  @override
  String get csvImportCancelBody =>
      'I brani già scaricati restano nella playlist.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added aggiunti',
      one: '1 aggiunto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing non trovati',
      one: '1 non trovato',
    );
    return 'Importazione completata: $_temp0, $review da verificare, $_temp1';
  }

  @override
  String get csvImportFailing => 'Troppi errori di fila: importazione in pausa';

  @override
  String get csvImportReviewTitle => 'Da sistemare';

  @override
  String get csvImportRetryAll => 'Riprova tutti';

  @override
  String get csvImportSkip => 'Salta';

  @override
  String get csvImportManual => 'Cerca a mano';

  @override
  String get csvImportNothing => 'Niente da rivedere.';

  @override
  String get csvImportDownload => 'Scarica';

  @override
  String get csvImportCancelGo => 'Annulla importazione';

  @override
  String get exportLog => 'Esporta diagnostica';

  @override
  String get exportLogHint =>
      'File di testo senza percorsi personali, indirizzi di rete né PIN';

  @override
  String get exportLogDebugOnly =>
      'Disponibile solo nella versione installata (in debug il File di diagnostica non viene scritto)';

  @override
  String get exportLogNone => 'Non c’è ancora nessuna diagnostica da esportare';

  @override
  String get exportLogSaved => 'Diagnostica salvata';

  @override
  String get exportLogFailed => 'Impossibile salvare la diagnostica';

  @override
  String get exportPlaylist => 'Esporta…';

  @override
  String get exportPlaylistTitle => 'Esporta playlist';

  @override
  String get exportRelativePaths => 'Percorsi relativi';

  @override
  String get exportRelativeHint =>
      'Rispetto alla cartella comune dei brani: salva il file lì';

  @override
  String get exportAction => 'Esporta';

  @override
  String get exportSaved => 'Playlist esportata';

  @override
  String get exportEmpty => 'La playlist è vuota';

  @override
  String get exportFailed => 'Impossibile esportare la playlist. Riprova.';

  @override
  String get ytErrToolOutdated =>
      'yt-dlp è troppo vecchio: aggiornalo (Impostazioni, Online e download, Download da YouTube, Aggiorna) e riprova';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'yt-dlp $version è troppo vecchio: i download potrebbero non funzionare';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp non trovato';

  @override
  String get ytDlpUpdate => 'Aggiorna';

  @override
  String ytDlpUpdating(int percent) {
    return 'Aggiornamento… $percent%';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Aggiornato alla versione $version';
  }

  @override
  String get ytDlpTooOld => 'Troppo vecchio: tocca Aggiorna';

  @override
  String get ytDlpUpdateErrNetwork =>
      'Aggiornamento non riuscito: rete non raggiungibile';

  @override
  String get ytDlpUpdateErrHash =>
      'Aggiornamento annullato: il file scaricato non ha superato il controllo di integrità';

  @override
  String get ytDlpUpdateErrOther =>
      'Aggiornamento non riuscito (dettagli nel File di diagnostica)';

  @override
  String get downloadParallel => 'Download contemporanei';

  @override
  String get downloadParallelHint =>
      'Più insieme è più veloce, ma YouTube può chiedere di rallentare';

  @override
  String get downloadRateLimit => 'Limite di velocità';

  @override
  String get downloadRateNone => 'Nessuno';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Svuota cache ricerche';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricerche salvate',
      one: '1 ricerca salvata',
      zero: 'Vuota',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Cache svuotata';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Durata diversa: $found invece di $wanted';
  }

  @override
  String get csvImportKeep => 'Tieni questo';

  @override
  String get csvImportTooBig =>
      'Il file è troppo grande per essere una playlist (massimo 5 MB e 10.000 brani)';

  @override
  String get csvImportPlanned => 'Abbinamenti pronti: controllali e scarica';

  @override
  String get csvImportLinkOnly => 'Solo collega (nessun download)';

  @override
  String get csvImportLinkOnlyHint =>
      'Crea la playlist con quello che hai già e basta';

  @override
  String get csvImportPlanFirst => 'Rivedi prima di scaricare';

  @override
  String get csvImportPlanFirstHint => 'Cerca tutto, poi scegli cosa scaricare';

  @override
  String get csvImportPlanTitle => 'Abbinamenti';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Scarica $n brani',
      one: 'Scarica 1 brano',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'già scaricato';

  @override
  String get csvImportPlanEmpty => 'Niente da scaricare';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani da scaricare',
      one: '1 brano da scaricare',
    );
    return 'Abbinamenti pronti: $_temp0';
  }

  @override
  String get settingsAdvanced => 'Avanzate';

  @override
  String get importSureThreshold =>
      'Importazione: quando fidarsi senza chiedere';

  @override
  String get importSureThresholdHint =>
      'Sopra questo punteggio un brano dell’importazione si scarica senza chiedere';

  @override
  String get importReviewThreshold => 'Importazione: quando chiedere conferma';

  @override
  String get importReviewThresholdHint =>
      'Tra questo punteggio e quello sicuro il brano finisce in «Da verificare»; sotto, in «Non trovati»';

  @override
  String get importThresholdsReset => 'Valori predefiniti dell’importazione';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Tempo stimato: circa $hours h $minutes min';
  }

  @override
  String csvImportBlocks(int size) {
    return 'Importa a blocchi da $size';
  }

  @override
  String csvImportBigWarning(int n) {
    return 'Sono $n brani da scaricare: ci vorranno ore. A blocchi, uno dopo l’altro, l’ordine della playlist resta giusto e puoi fermarti tra un blocco e l’altro.';
  }

  @override
  String get etaLessThanMinute => 'meno di 1 min';

  @override
  String etaMinutes(int minutes) {
    return 'circa $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'circa $hours h $minutes min';
  }

  @override
  String get csvImportOwnFolder => 'Cartella per questa playlist';

  @override
  String get csvImportOwnFolderHint =>
      'Salva i brani scaricati in una sottocartella col nome della playlist';

  @override
  String get csvImportNumberFiles => 'Numera i file';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Artista - Titolo: la cartella si ascolta nell’ordine giusto anche fuori da FreeKmusic';

  @override
  String get csvImportFetchCovers => 'Cerca le copertine';

  @override
  String get csvImportFetchCoversHint =>
      'Dopo ogni download cerca la copertina dell’album su iTunes (album e artista del file)';

  @override
  String get csvImportExport => 'Esporta esito';

  @override
  String get csvImportExported => 'Esito salvato';

  @override
  String get csvOutHeaderRow => 'Riga';

  @override
  String get csvOutHeaderTitle => 'Titolo';

  @override
  String get csvOutHeaderArtists => 'Artisti';

  @override
  String get csvOutHeaderAlbum => 'Album';

  @override
  String get csvOutHeaderDuration => 'Durata (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Esito';

  @override
  String get csvOutHeaderNote => 'Motivo';

  @override
  String get csvOutHeaderVideo => 'Video scelto';

  @override
  String get csvOutHeaderScore => 'Punteggio';

  @override
  String get importStatusPending => 'Da cercare';

  @override
  String get importStatusQueued => 'In coda';

  @override
  String get importStatusDownloaded => 'Scaricato';

  @override
  String get importStatusLinked => 'Già in libreria';

  @override
  String get importStatusReview => 'Da verificare';

  @override
  String get importStatusNotFound => 'Non trovato';

  @override
  String get importStatusFailed => 'Errore';

  @override
  String get importStatusSkipped => 'Saltato';

  @override
  String get importStatusPlanned => 'Pianificato';

  @override
  String get importStatusRemoved => 'Rimosso dalla sorgente';

  @override
  String get importNoteNoResults => 'Nessun risultato';

  @override
  String get importNoteLowScore => 'Abbinamento poco sicuro';

  @override
  String get importNoteLinkOnly => 'Solo collegamento: non cercato';

  @override
  String get importNoteYoutubeOff => 'Download disattivato';

  @override
  String get importNoteDownloadFailed => 'Download non riuscito';

  @override
  String get importNoteLengthOff => 'Durata diversa dal file';

  @override
  String get importNoteUnchanged => 'Già nella playlist';

  @override
  String get csvImportSync => 'Sincronizza';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added nuovi, $removed rimossi dalla playlist (i file restano)';
  }

  @override
  String get csvImportSyncChecking => 'Controllo le differenze…';

  @override
  String get playbackSpeed => 'Velocità di riproduzione';

  @override
  String get playbackSpeedHint =>
      'Il tono resta quello originale. Il timer di spegnimento conta il tempo reale, non quello del brano.';

  @override
  String resumeFrom(String time) {
    return 'riprendi da $time';
  }

  @override
  String get restartFromBeginning => 'Ricomincia dall’inizio';

  @override
  String get previewTrack => 'Anteprima 20 s';

  @override
  String get equalizer => 'Equalizzatore';

  @override
  String get eqOutputSpeaker => 'Altoparlante';

  @override
  String get eqOutputHeadphones => 'Cuffie';

  @override
  String get eqHint =>
      'Ogni uscita ricorda la sua curva: cambia da sola quando colleghi le cuffie.';

  @override
  String get eqPresetFlat => 'Piatto';

  @override
  String get eqPresetBass => 'Bassi';

  @override
  String get eqPresetVoice => 'Voce';

  @override
  String get eqPresetTreble => 'Acuti';

  @override
  String get eqPresetCustom => 'Personalizzato';

  @override
  String get eqReset => 'Reimposta';

  @override
  String get eqWaiting => 'Le bande compaiono quando parte il primo brano.';

  @override
  String get eqUnavailable =>
      'L’equalizzatore non è disponibile su questo dispositivo.';

  @override
  String get transitionMode => 'Tra un brano e l’altro';

  @override
  String get transitionNormal => 'Normale';

  @override
  String get transitionGapless => 'Senza pause';

  @override
  String get transitionCrossfade => 'Dissolvenza';

  @override
  String get transitionHint =>
      'Senza pause funziona meglio con brani dello stesso formato (per esempio tutti FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Durata della dissolvenza: $seconds s';
  }

  @override
  String get crossfadePlainInAlbum => 'Non sfumare nello stesso album';

  @override
  String get crossfadePlainInAlbumHint =>
      'Dentro un album i brani si susseguono senza pause, senza sovrapporsi.';

  @override
  String get selectedRow => 'Selezionato';

  @override
  String selectedRowAt(int position) {
    return 'Selezionato, numero $position';
  }

  @override
  String get curiositySong => 'Sul brano';

  @override
  String get curiosityArtist => 'Sull’artista';

  @override
  String get showMore => 'Mostra tutto';

  @override
  String get showLess => 'Mostra meno';

  @override
  String get curiosityNoSong => 'Nessuna pagina dedicata a questo brano';

  @override
  String get curiosityNoArtist => 'Nessuna pagina sull’artista';

  @override
  String get themeNew => 'Crea un tema tuo';

  @override
  String get themeEdit => 'Modifica';

  @override
  String get themeDuplicate => 'Duplica';

  @override
  String get themeDelete => 'Elimina';

  @override
  String get themeExport => 'Esporta';

  @override
  String get themeImport => 'Importa tema';

  @override
  String get themeName => 'Nome del tema';

  @override
  String get themeBase => 'Parti da';

  @override
  String get themeModeSimple => 'Semplice';

  @override
  String get themeModeAdvanced => 'Avanzata';

  @override
  String get themeSave => 'Salva';

  @override
  String get themeEditorTitle => 'Tema personalizzato';

  @override
  String get themeDiscardTitle => 'Scartare le modifiche?';

  @override
  String get themeDiscardBody =>
      'Le modifiche a questo tema non sono state salvate.';

  @override
  String get themeDiscard => 'Scarta';

  @override
  String get smartDiscardBody =>
      'Le modifiche a questa playlist non sono state salvate.';

  @override
  String get themePreview => 'Anteprima';

  @override
  String get themeResetColor => 'Ripristina il colore';

  @override
  String get themeContrastTitle => 'Leggibilità';

  @override
  String get themeContrastLow => 'Poco leggibile';

  @override
  String get themeContrastOk => 'Leggibile';

  @override
  String get themeFix => 'Correggi';

  @override
  String get themeSaved => 'Tema salvato';

  @override
  String get themeLimit => 'Hai già 20 temi: eliminane uno';

  @override
  String get themeImported => 'Tema importato';

  @override
  String get themeImportFailed => 'Il file non è un tema valido';

  @override
  String get themeDeleted => 'Tema eliminato';

  @override
  String get tokenBg => 'Sfondo';

  @override
  String get tokenSurface1 => 'Superficie 1';

  @override
  String get tokenSurface2 => 'Superficie 2';

  @override
  String get tokenSurface3 => 'Superficie 3';

  @override
  String get tokenAccent => 'Accento';

  @override
  String get tokenAccentSoft => 'Accento chiaro';

  @override
  String get tokenOnAccent => 'Testo sull’accento';

  @override
  String get tokenText => 'Testo';

  @override
  String get tokenTextMuted => 'Testo secondario';

  @override
  String get tokenTextFaint => 'Testo tenue';

  @override
  String get tokenHero => 'Sfondo del lettore';

  @override
  String get tokenError => 'Errore';

  @override
  String get pickerHue => 'Tonalità';

  @override
  String get pickerSv => 'Saturazione e luminosità';

  @override
  String get pickerAlpha => 'Trasparenza';

  @override
  String get pickerHex => 'Codice colore';

  @override
  String get pickerInvalid => 'Codice non valido';

  @override
  String get pickerRecent => 'Usati di recente';

  @override
  String get contrastTextBg => 'Testo su sfondo';

  @override
  String get contrastMutedSurface => 'Testo secondario su superficie';

  @override
  String get contrastOnAccent => 'Testo sull’accento';

  @override
  String get contrastAccentBg => 'Accento su sfondo';

  @override
  String get contrastDangerSurface => 'Pericolo su superficie';

  @override
  String get themeBackground => 'Sfondo delle pagine';

  @override
  String get bgSolid => 'Tinta unita';

  @override
  String get bgGradient => 'Sfumatura';

  @override
  String get bgImage => 'Immagine';

  @override
  String get bgGradientEnd => 'Colore finale';

  @override
  String get bgAngle => 'Direzione';

  @override
  String get bgPickImage => 'Scegli immagine…';

  @override
  String get bgRemoveImage => 'Rimuovi immagine';

  @override
  String get bgDim => 'Oscuramento';

  @override
  String get bgBlur => 'Sfocatura';

  @override
  String get bgCoverBackdrop => 'In riproduzione: tinta della copertina';

  @override
  String get blurredChrome => 'Barre sfocate';

  @override
  String get blurredChromeHint => 'Dock e intestazioni con effetto vetro';

  @override
  String get bgImageFailed =>
      'Impossibile usare l’immagine. Scegline un’altra.';

  @override
  String themeCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selezionati',
      one: '1 selezionato',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get exitSelection => 'Esci dalla selezione';

  @override
  String get bulkActions => 'Azioni';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani aggiunti in coda',
      one: '1 brano aggiunto in coda',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani aggiunti a «$name»',
      one: '1 brano aggiunto a «$name»',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added aggiunti a «$name», $skipped già presenti';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'Erano già tutti in «$name»';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani nei preferiti',
      one: '1 brano nei preferiti',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi dai preferiti',
      one: '1 brano rimosso dai preferiti',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Aggiungi ai preferiti';

  @override
  String get bulkRemoveFromFavorites => 'Rimuovi dai preferiti';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rimuovere $count brani dalla playlist?',
      one: 'Rimuovere 1 brano dalla playlist?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'I file e la libreria non vengono toccati.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi',
      one: '1 brano rimosso',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rimuovere $count brani dalla libreria?',
      one: 'Rimuovere 1 brano dalla libreria?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'I file non esistono più: spariscono solo dalla libreria (perdi preferiti e playlist di questi brani).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi dalla libreria',
      one: '1 brano rimosso dalla libreria',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count download avviati',
      one: '1 download avviato',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started download avviati, $skipped già in libreria o in corso';
  }

  @override
  String get ytNothingToDownload => 'Sono già tutti in libreria o in corso';

  @override
  String get themeChiaro => 'Chiaro';

  @override
  String get settingsAccent => 'Colore d’accento';

  @override
  String get accentViola => 'Viola';

  @override
  String get accentBlu => 'Blu';

  @override
  String get accentAcqua => 'Verde acqua';

  @override
  String get accentVerde => 'Verde';

  @override
  String get accentAmbra => 'Ambra';

  @override
  String get accentArancio => 'Arancio';

  @override
  String get accentRosa => 'Rosa';

  @override
  String get accentRosso => 'Rosso';

  @override
  String get onboardingNext => 'Avanti';

  @override
  String get onboardingStart => 'Inizia';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Pagina $page di $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page di $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Benvenuto in FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'Il tuo lettore musicale personale: niente account, niente server. La musica resta sul tuo dispositivo.';

  @override
  String get onboardingFoldersTitle => 'La tua musica';

  @override
  String get onboardingFoldersBody =>
      'Scegli le cartelle dove tieni i brani. FreeKmusic li legge: non li modifica e non li sposta.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartelle aggiunte',
      one: '1 cartella aggiunta',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess => 'Consenti l’accesso ai file audio';

  @override
  String get onboardingAccessGranted => 'Accesso consentito';

  @override
  String get onboardingOnlineTitle => 'Funzioni online';

  @override
  String get onboardingOnlineBody =>
      'Sono accese: arricchiscono i brani con dati online. Puoi spegnerle qui o più tardi dalle Impostazioni.';

  @override
  String get onboardingShareTitle => 'Download, Jam e condivisione';

  @override
  String get onboardingYoutubeBody =>
      'Puoi scaricare brani da YouTube sul tuo dispositivo, per ascoltarli come il resto della tua musica.';

  @override
  String get onboardingJamBody =>
      'Con una Jam ascolti la stessa musica insieme a un altro dispositivo sulla stessa rete.';

  @override
  String get onboardingSendBody =>
      'Puoi inviare brani ad altri dispositivi vicini, con un PIN, senza passare da Internet.';

  @override
  String get historyTitle => 'Cronologia';

  @override
  String get historyToday => 'Oggi';

  @override
  String get historyYesterday => 'Ieri';

  @override
  String get historyOff =>
      'La cronologia è spenta: attivala in Impostazioni, Riproduzione, Altre opzioni.';

  @override
  String get historyClear => 'Svuota cronologia';

  @override
  String get historyClearTitle =>
      'Svuotare la cronologia di questo dispositivo?';

  @override
  String get historyClearBody =>
      'Si rimuovono tutti gli ascolti, anche dalle statistiche. Preferiti, playlist e conteggi dei brani restano. Gli altri tuoi dispositivi tengono la loro cronologia.';

  @override
  String get historyCleared => 'Cronologia svuotata';

  @override
  String get settingsRecordHistory => 'Ricorda cosa ascolto';

  @override
  String get settingsRecordHistoryHint =>
      'Resta sul dispositivo. Spenta, non si aggiunge nient’altro all’elenco.';

  @override
  String get statsTitle => 'Statistiche';

  @override
  String get statsMonth => 'Mese';

  @override
  String get statsYear => 'Anno';

  @override
  String get statsPrevious => 'Periodo precedente';

  @override
  String get statsNext => 'Periodo successivo';

  @override
  String get statsEmpty => 'Nessun ascolto in questo periodo.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti',
      one: '1 ascolto',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani diversi',
      one: '1 brano diverso',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get statsTopTracks => 'Brani più ascoltati';

  @override
  String get statsTopArtists => 'Artisti più ascoltati';

  @override
  String get statsTopAlbums => 'Album più ascoltati';

  @override
  String get statsFavouriteHour => 'Ora preferita';

  @override
  String get statsFirstListen => 'Primo ascolto';

  @override
  String get statsYourMonth => 'Il tuo mese';

  @override
  String ruleWarning(String term) {
    return 'Non capisco «$term»: lo cerco come testo.';
  }

  @override
  String get smartPlaylistNew => 'Nuova playlist intelligente';

  @override
  String get smartPlaylistEdit => 'Modifica playlist intelligente';

  @override
  String get smartPlaylistLabel => 'Playlist intelligente';

  @override
  String get smartName => 'Nome';

  @override
  String get smartNameRequired => 'Scrivi un nome';

  @override
  String get smartNoRules =>
      'Senza regole la playlist contiene tutta la libreria.';

  @override
  String get smartSortBy => 'Ordina per';

  @override
  String get smartSortMostPlayed => 'Più ascoltati';

  @override
  String get smartSortRandom => 'A caso';

  @override
  String get smartTemplates => 'Modelli';

  @override
  String get smartTplNever => 'Mai ascoltati';

  @override
  String get smartTplRecent => 'Aggiunti di recente';

  @override
  String get smartTplTop => 'I più ascoltati';

  @override
  String get smartTpl90s => 'Anni ’90';

  @override
  String get smartConvert => 'Converti in playlist normale';

  @override
  String smartConverted(String name) {
    return 'Creata la playlist «$name» con l’elenco attuale';
  }

  @override
  String get smartAutoNote => 'L’elenco si aggiorna da solo.';

  @override
  String get duplicatesTitle => 'Duplicati';

  @override
  String get duplicatesExactBadge => 'Identici';

  @override
  String get duplicatesProbableBadge => 'Probabili';

  @override
  String get duplicatesMerge => 'Unisci';

  @override
  String get duplicatesNotDuplicates => 'Non sono duplicati';

  @override
  String get duplicatesDeleteListTitle => 'Eliminare questi file?';

  @override
  String get duplicatesDeleteListBody =>
      'Verranno eliminati dal dispositivo e non si possono recuperare. I brani che tieni restano dove sono.';

  @override
  String get duplicatesDeleteContinue => 'Continua';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare definitivamente $count file?',
      one: 'Eliminare definitivamente 1 file?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Spazio liberato: $size. Questa azione non si può annullare.';
  }

  @override
  String get duplicatesDeleteGo => 'Elimina definitivamente';

  @override
  String get duplicatesDeleteDoneTitle => 'Fatto';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file eliminati',
      one: '1 file eliminato',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non eliminati:',
      one: '1 file non eliminato:',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non toccati: sono lo stesso file del brano tenuto.',
      one: '1 file non toccato: è lo stesso file del brano tenuto.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'Su Android si possono eliminare solo i file nelle cartelle a cui l’app ha accesso.';

  @override
  String activityCleanup(int done, int total) {
    return 'Ricerca duplicati: $done di $total';
  }

  @override
  String get unnamedPlaylist => 'Senza nome';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'esclusi $count nascosti',
      one: 'escluso 1 nascosto',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Brani nascosti';

  @override
  String hiddenTracksCount(int count) {
    return 'Brani nascosti ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'Nessun brano nascosto';

  @override
  String get hiddenTracksHint =>
      'I doppioni uniti non compaiono in libreria. «Ripristina» li rimette al loro posto.';

  @override
  String get hiddenRestore => 'Ripristina';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani ripristinati',
      one: '1 brano ripristinato',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Unisci con…';

  @override
  String get albumMergeTitle => 'Unisci album';

  @override
  String albumMergeIntro(String name) {
    return 'Scegli gli album da unire a «$name». I brani passano a un solo album con il titolo e l’artista che indichi; la copertina resta quella di «$name».';
  }

  @override
  String get albumMergeSearch => 'Cerca un album';

  @override
  String get albumMergeNone => 'Non ci sono altri album';

  @override
  String get albumFieldTitle => 'Titolo dell’album';

  @override
  String get albumFieldArtist => 'Artista dell’album';

  @override
  String get albumMergeAction => 'Unisci album';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count album uniti in «$name»',
      one: '1 album unito in «$name»',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'Sposta in un nuovo album…';

  @override
  String get moveToAlbumTitle => 'Sposta in un album';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani andranno',
      one: '1 brano andrà',
    );
    return '$_temp0 nell’album indicato. Se esiste già, si uniranno ad esso.';
  }

  @override
  String get moveToAlbumGo => 'Sposta';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani spostati in «$name»',
      one: '1 brano spostato in «$name»',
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
  String get playlistSourceTitle => 'Playlist o canale YouTube';

  @override
  String get playlistSourceLoading => 'Leggo l’elenco dei video…';

  @override
  String get playlistSourceName => 'Nome della playlist';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video non disponibili (privati o rimossi)',
      one: '1 video non disponibile (privato o rimosso)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'Mostro i primi $count video.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'Sono $count video: ci vorrà $time.';
  }

  @override
  String get playlistSourceEmpty => 'Non ci sono video da scaricare qui.';

  @override
  String playlistSourceGo(int count) {
    return 'Scarica in una playlist ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Download avviati nella playlist «$name»';
  }

  @override
  String get podcastsTitle => 'Podcast';

  @override
  String podcastsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seguiti',
      one: '1 seguito',
      zero: '0 seguiti',
    );
    return '$_temp0';
  }

  @override
  String get podcastsEmpty => 'Non segui ancora nessun podcast.';

  @override
  String get podcastRefreshAll => 'Aggiorna tutti';

  @override
  String get podcastRefresh => 'Aggiorna';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi nuovi',
      one: '1 episodio nuovo',
      zero: 'Nessun episodio nuovo',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcast non aggiornati',
      one: '1 podcast non aggiornato',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'URL del feed';

  @override
  String get podcastSubscribe => 'Segui';

  @override
  String get podcastSearchHint => 'Cerca un podcast per nome';

  @override
  String get podcastSearchNone => 'Nessun podcast trovato';

  @override
  String podcastSubscribed(String name) {
    return 'Ora segui «$name»';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodi',
      one: '1 episodio',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count da ascoltare';
  }

  @override
  String get podcastNoEpisodes => 'Nessun episodio.';

  @override
  String get podcastStateDownloaded => 'Scaricato';

  @override
  String podcastStateDownloading(int percent) {
    return 'Scarico… $percent%';
  }

  @override
  String get podcastStateHeard => 'Ascoltato';

  @override
  String podcastStateRemaining(String time) {
    return 'Mancano $time';
  }

  @override
  String get podcastMarkHeard => 'Segna come ascoltato';

  @override
  String get podcastMarkNotHeard => 'Segna come non ascoltato';

  @override
  String get podcastDeleteFile => 'Elimina il file';

  @override
  String get podcastAutoDelete => 'Elimina gli episodi ascoltati';

  @override
  String get podcastAutoDeleteNever => 'Mai';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Elimina podcast';

  @override
  String get podcastUnsubscribeTitle => 'Eliminare il podcast?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il podcast e $count episodi scaricati verranno eliminati dal dispositivo.',
      one: 'Il podcast e 1 episodio scaricato verranno eliminati dal dispositivo.',
      zero: 'Il podcast verrà eliminato dal dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Aggiornato $when';
  }

  @override
  String get podcastNeverChecked => 'Mai aggiornato';

  @override
  String get podcastErrInvalidUrl =>
      'Questo non sembra un indirizzo web valido.';

  @override
  String get podcastErrTooLarge => 'Il feed è troppo grande.';

  @override
  String get podcastErrNetwork =>
      'Non riesco a raggiungere il server. Controlla la connessione e riprova.';

  @override
  String get podcastErrNotFeed => 'Questo indirizzo non è un feed di podcast.';

  @override
  String get podcastErrUnsupportedFormat => 'Formato audio non supportato.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'Episodio troppo grande o spazio libero insufficiente.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist nuove',
      one: '1 playlist nuova',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aggiornate',
      one: '1 aggiornata',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani mancanti',
      one: '1 brano mancante',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Le playlist sono già allineate';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist sono più recenti qui e restano come sono',
      one: '1 playlist è più recente qui e resta com’è',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'Le playlist aggiornate sostituiscono quelle di questo dispositivo.';

  @override
  String get syncTagNew => 'Nuova';

  @override
  String get syncTagUpdated => 'Aggiornata';

  @override
  String get syncDetailRenamed => 'rinominata';

  @override
  String get syncDetailReordered => 'riordinata';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi',
      one: '1 brano rimosso',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Chiedi i brani mancanti';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist sincronizzate',
      one: '1 playlist sincronizzata',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Dispositivi associati';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Impronta $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Associato il $date';
  }

  @override
  String get trustedAutoAccept => 'Accetta automaticamente';

  @override
  String get trustedAutoAcceptHint =>
      'Ricevi i brani da questo dispositivo senza chiedere.';

  @override
  String get trustedMine => 'Mio dispositivo';

  @override
  String get trustedMineHint =>
      'Le eliminazioni di playlist, preferiti e brani salvati viaggiano solo fra i dispositivi miei. I file sul disco non si eliminano mai.';

  @override
  String get trustedRevoke => 'Revoca';

  @override
  String trustedRevokeTitle(String name) {
    return 'Revocare «$name»?';
  }

  @override
  String get trustedRevokeBody =>
      'Per inviare di nuovo senza PIN dovrete associarvi ancora.';

  @override
  String get carMode => 'Modalità in auto';

  @override
  String get carExit => 'Esci';

  @override
  String get carKeepAwake => 'Schermo sempre acceso';

  @override
  String get carPlaylists => 'Playlist';

  @override
  String get carNothing => 'Niente in riproduzione';

  @override
  String get updateCheck => 'Controlla aggiornamenti';

  @override
  String get updateCheckHint =>
      'Chiede a GitHub l’ultima versione, solo quando lo chiedi.';

  @override
  String get updateOnStart => 'Controlla all’avvio';

  @override
  String get updateOnStartHint =>
      'Al più una volta al giorno. Se c’è una versione nuova, puoi aggiornare dall’avviso.';

  @override
  String get updateChecking => 'Controllo in corso…';

  @override
  String updateAvailable(String version) {
    return 'Disponibile la versione $version';
  }

  @override
  String updateUpToDate(String version) {
    return 'Hai l’ultima versione ($version)';
  }

  @override
  String get updateRateLimited =>
      'GitHub chiede di aspettare: riprova più tardi.';

  @override
  String get updateFailed =>
      'Non riesco a leggere l’ultima versione. Controlla la connessione.';

  @override
  String get updateDo => 'Aggiorna';

  @override
  String get updateFromBrowser => 'Scarica dal browser';

  @override
  String updateProgress(int done, int total) {
    return '$done di $total MB';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'Stai usando i dati mobili. Il file pesa $size MB: scaricarlo?';
  }

  @override
  String get updateDownload => 'Scarica';

  @override
  String get updateInterruptedTitle => 'Download interrotto';

  @override
  String get updateInterruptedBody =>
      'Manca la connessione. L’app resta com’è.';

  @override
  String get updateCorruptTitle => 'File danneggiato';

  @override
  String get updateCorruptBody =>
      'Il file scaricato non corrisponde a quello della Release ed è stato eliminato.';

  @override
  String get updateSignatureTitle => 'Firma non valida';

  @override
  String get updateSignatureBody =>
      'Il file scaricato non ha una firma valida di FreeKmusic: non è stato installato ed è stato eliminato.';

  @override
  String get updateDifferentSignerTitle => 'Firma diversa';

  @override
  String get updateDifferentSignerBody =>
      'Questa copia dell’app non viene dalla Release di GitHub (build di prova o di debug): Android non può aggiornarla. Disinstallala e installa la versione della Release.';

  @override
  String get updateInstallFailed =>
      'Non sono riuscito ad avviare l’installazione.';

  @override
  String get updatePermissionBody =>
      'Consenti a FreeKmusic di installare app: si apre l’impostazione di Android, poi torni qui.';

  @override
  String get updateInstalling => 'Installazione in corso…';

  @override
  String get backupCreate => 'Crea backup';

  @override
  String get backupCreateHint =>
      'Playlist, preferiti, testi e modifiche in un file zip. La musica non c’è.';

  @override
  String get backupRestore => 'Ripristina da backup';

  @override
  String get backupRestoreHint =>
      'Sostituisci questa libreria o unisci i dati di un altro dispositivo.';

  @override
  String get backupCreating => 'Creo il backup…';

  @override
  String get backupSaved => 'Backup salvato';

  @override
  String get backupFailed =>
      'Backup non riuscito. Riprova o controlla lo spazio libero.';

  @override
  String get restoreTitle => 'Ripristina da backup';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'Del $date, app $version, $tracks brani, $playlists playlist';
  }

  @override
  String get restoreReplace => 'Sostituisci tutto (stesso dispositivo)';

  @override
  String get restoreMerge => 'Unisci a questa libreria';

  @override
  String get restoreMergeHint =>
      'Aggiunge preferiti, playlist, testi e modifiche ai brani che trova. Non elimina niente.';

  @override
  String get restoreReplaceConfirmTitle => 'Sostituire tutta la libreria?';

  @override
  String get restoreReplaceConfirmBody =>
      'Al prossimo avvio i dati di questa app diventano quelli del backup. Quelli attuali restano in una copia di sicurezza accanto al database.';

  @override
  String get restoreReplaceGo => 'Sostituisci';

  @override
  String get restoreNotBackup =>
      'Questo file non è un backup di FreeKmusic che posso leggere.';

  @override
  String get restoreRestartNeeded =>
      'Pronto: chiudi l’app e riaprila per completare il ripristino.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Unione fatta: $recognized brani riconosciuti, $missing non trovati, $playlists playlist create, $favorites preferiti aggiunti.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti aggiunti allo storico',
      one: '1 ascolto aggiunto allo storico',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist smart aggiunte',
      one: '1 playlist smart aggiunta',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcast aggiunti',
      one: '1 podcast aggiunto',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti non collegati',
      one: '1 ascolto non collegato',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temi personalizzati non aggiunti: limite raggiunto',
      one: '1 tema personalizzato non aggiunto: limite raggiunto',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'Il database del backup non si legge: storico, playlist smart e podcast non sono stati uniti.';

  @override
  String get restoreNotFound => 'Brani non trovati';

  @override
  String get restoreCopyList => 'Copia elenco';

  @override
  String get restoreFailed =>
      'Ripristino non riuscito. Riprova con un altro backup.';

  @override
  String get exportAllPlaylists => 'Esporta tutte le playlist';

  @override
  String get shareErrIdentity =>
      'L’identità di questo dispositivo è cambiata: rimuovilo dai fidati e associalo di nuovo.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (fidato)';
  }

  @override
  String get pairAction => 'Associa';

  @override
  String pairPinTitle(String name) {
    return 'Associazione con $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Scrivi il PIN di 6 cifre mostrato su $name.';
  }

  @override
  String pairPinWrong(int count) {
    return 'PIN sbagliato. Tentativi rimasti: $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Impronta: $fingerprint';
  }

  @override
  String get pairCompare =>
      'Controlla che l’impronta sia la stessa sull’altro schermo.';

  @override
  String pairRequestTitle(String name) {
    return '$name vuole associarsi';
  }

  @override
  String get pairRequestBody =>
      'Scrivi questo PIN sull’altro dispositivo, poi tocca Conferma.';

  @override
  String get pairConfirm => 'Conferma';

  @override
  String pairDone(String name) {
    return 'Associato con $name';
  }

  @override
  String get pairBlocked => 'Troppi tentativi sbagliati: riprova più tardi.';

  @override
  String get pairRejected => 'Associazione rifiutata.';

  @override
  String get pairExpired => 'Richiesta scaduta: riprova.';

  @override
  String get pairFailed =>
      'Associazione non riuscita. Controlla la connessione e riprova.';

  @override
  String get syncDevice => 'Sincronizza playlist';

  @override
  String get syncUnreachable =>
      'Il dispositivo non è visibile sulla rete locale.';

  @override
  String get syncFailed => 'Sincronizzazione non riuscita. Riprova.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Richiesta inviata: $count brani in arrivo',
      one: 'Richiesta inviata: 1 brano in arrivo',
      zero: 'Nessuno dei brani è sull’altro dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Traduci';

  @override
  String get translateLyricsFrom => 'Lingua del testo';

  @override
  String get translateLyricsHint =>
      'Traduzione sul telefono, nessun testo viene inviato in rete.';

  @override
  String get translateRemove => 'Mostra solo l’originale';

  @override
  String translateDownloadTitle(String language) {
    return 'Scaricare il modello $language?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'Servono circa $mb MB per ogni lingua, meglio con il Wi-Fi. Si scarica una volta sola e poi funziona anche offline.';
  }

  @override
  String get translateDownload => 'Scarica';

  @override
  String translateDownloading(String language) {
    return 'Scarico il modello $language…';
  }

  @override
  String get translateDownloadFailed =>
      'Modello non scaricato. Controlla la connessione e lo spazio.';

  @override
  String get translateFailed =>
      'Traduzione non riuscita. Controlla la connessione e riprova.';

  @override
  String get translateSameLanguage => 'Il testo è già in questa lingua.';

  @override
  String get translationModels => 'Modelli di traduzione';

  @override
  String get scanCode => 'Scansiona codice';

  @override
  String get scanTitle => 'Inquadra il codice QR';

  @override
  String get scanNotCodecore => 'Questo codice non è di FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'Serve il permesso della fotocamera per leggere il codice.';

  @override
  String get scanOpenSettings => 'Apri impostazioni';

  @override
  String get ownFingerprint => 'Codice di controllo di questo dispositivo';

  @override
  String get ownFingerprintHint =>
      'Si confronta con quella mostrata sull’altro schermo quando ci si associa.';

  @override
  String get writeTagsToFiles => 'Salva le modifiche dentro i file musicali';

  @override
  String get writeTagsToFilesHint =>
      'Titolo, artista, album, anno, genere e traccia modificati qui vengono scritti anche in MP3, FLAC, M4A e OGG. Di ogni file si conserva l’originale. Spenta di default.';

  @override
  String get writeTagsAfterDownload => 'Scrivi i tag nei file scaricati';

  @override
  String get writeTagsAfterDownloadHint =>
      'Solo nei file che FreeKmusic ha scaricato o ricevuto. L’ISRC resta nell’app.';

  @override
  String get writeTagsWarnTitle => 'Scrivere le modifiche nei file?';

  @override
  String get writeTagsWarnBody =>
      'Salvando una modifica, i tag vengono riscritti anche nel file musicale (MP3, FLAC, M4A, OGG). Si lavora su una copia, si controlla il risultato e il file viene sostituito solo se tutto torna; prima l’originale è salvato in «Copie dei file prima della modifica» (gli ultimi 200 o 2 GB). Copertina, testi e ReplayGain non vengono toccati. Prima di attivare conviene fare un backup della libreria (Impostazioni, Backup).';

  @override
  String get writeTagsEnable => 'Attiva';

  @override
  String get tagsAlsoInFile => 'Scrivi anche nel file';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'Formato non modificabile ($format): cambia solo la libreria';
  }

  @override
  String get tagsNoWriteReadOnly =>
      'File in sola lettura: cambia solo la libreria';

  @override
  String get tagsNoWriteMissing => 'File non trovato: cambia solo la libreria';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non sono stati modificati',
      one: '1 file non è stato modificato',
    );
    return 'Salvato nella libreria, ma $_temp0: $reason';
  }

  @override
  String get tagReasonUnsupported => 'formato non supportato';

  @override
  String get tagReasonNotFound => 'file non trovato';

  @override
  String get tagReasonReadOnly => 'file in sola lettura';

  @override
  String get tagReasonVerifyFailed =>
      'il controllo dopo la scrittura è fallito, il file è rimasto com’era';

  @override
  String get tagReasonWriteFailed =>
      'scrittura non riuscita, il file è rimasto com’era';

  @override
  String get tagReasonBackupFailed =>
      'backup dell’originale non riuscito, il file è rimasto com’era';

  @override
  String get tagReasonIoError => 'errore del disco o dei permessi';

  @override
  String get tagBackupsTitle => 'Copie dei file prima della modifica';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copie dei file prima della modifica ($count)',
      one: 'Copie dei file prima della modifica (1)',
      zero: 'Copie dei file prima della modifica',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty =>
      'Nessun backup: i file non sono ancora stati riscritti.';

  @override
  String get tagBackupRestore => 'Ripristina originale';

  @override
  String tagBackupRestoreBody(String name) {
    return 'Il file «$name» torna com’era prima della modifica. La libreria tiene le modifiche fatte nell’app.';
  }

  @override
  String get tagBackupRestored => 'Originale ripristinato';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'Ripristino non riuscito: $reason';
  }

  @override
  String get tagBackupDelete => 'Elimina backup';

  @override
  String get tagBackupDeleteBody =>
      'Non potrai più riportare il file a com’era prima della modifica.';

  @override
  String get tagBackupDeleted => 'Backup eliminato';

  @override
  String get deleteFromDevice => 'Elimina dal dispositivo';

  @override
  String deleteTrackTitle(String title) {
    return 'Eliminare «$title»?';
  }

  @override
  String get deleteTrackBody =>
      'Il file viene eliminato dal dispositivo e il brano sparisce dalla libreria, dalle playlist, dai preferiti e dalla cronologia. Non si può annullare.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare $count brani?',
      one: 'Eliminare 1 brano?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'I file vengono eliminati dal dispositivo e i brani spariscono dalla libreria, dalle playlist, dai preferiti e dalla cronologia. Non si può annullare.';

  @override
  String get deleteConfirm => 'Elimina';

  @override
  String get trackDeleted => 'Brano eliminato';

  @override
  String trackDeleteFailed(String reason) {
    return 'Impossibile eliminare il file: $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani eliminati',
      one: '1 brano eliminato',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani eliminati',
      one: '1 brano eliminato',
    );
    return '$_temp0, $failed non eliminati';
  }

  @override
  String get trackDeleteRefused =>
      'Android non ha permesso di eliminare il file';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Ricerca avviata per $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi dall’elenco',
      one: '1 brano rimosso dall’elenco',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Secondo parere: $done di $total';
  }

  @override
  String get secondOpinionLogTitle => 'Secondo parere';

  @override
  String get secondOpinionLogEmpty => 'Nessun brano controllato';

  @override
  String get secondOpinionConfirmed => 'Confermato, niente da aggiungere';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Confermato, aggiunto: $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'Non confermato';

  @override
  String get secondOpinionNetwork => 'Rete non disponibile, da riprovare';

  @override
  String get secondOpinionThrottled => 'YouTube Music ha chiesto di rallentare';

  @override
  String get sourceYoutubeMusic => 'Fonte: YouTube Music';

  @override
  String get curiositySourceDiscogs => 'Dall’album, da Discogs';

  @override
  String get navMemory => 'Memoria';

  @override
  String get memoryMusicLabel => 'Musica';

  @override
  String get memoryOtherLabel => 'Altro';

  @override
  String get memoryFreeLabel => 'Libero';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free liberi su $total';
  }

  @override
  String get memoryPlaylists => 'Playlist';

  @override
  String get memoryPlaylistsNote =>
      'Un brano presente in più playlist conta in ognuna: la somma può superare il totale.';

  @override
  String get memoryByFormat => 'Formati';

  @override
  String get memoryByFolder => 'Cartelle';

  @override
  String get memoryNoFolder => 'Fuori dalle cartelle';

  @override
  String get memoryHeaviest => 'I più pesanti';

  @override
  String get memoryHeaviestTracks => 'Brani';

  @override
  String get memoryHeaviestAlbums => 'Album';

  @override
  String get memoryNeverPlayed => 'Mai ascoltati';

  @override
  String get memoryNeverPlayedHint =>
      'Brani senza nemmeno un ascolto. Selezionane alcuni per eliminarli dal dispositivo.';

  @override
  String get memoryNeverPlayedNone => 'Hai ascoltato tutta la musica';

  @override
  String get memoryAppData => 'Dati dell’app';

  @override
  String get memoryCovers => 'Copertine';

  @override
  String get memoryDatabase => 'Libreria';

  @override
  String get memoryImageMemory => 'Immagini in memoria';

  @override
  String get memoryJamCache => 'Cache Jam';

  @override
  String get memorySearchCache => 'Cache delle ricerche';

  @override
  String get memoryCatalogCache => 'Catalogo online';

  @override
  String get memoryBlurCopies => 'Sfondi sfocati';

  @override
  String get memoryTagBackups => 'Copie dei file prima della modifica';

  @override
  String get memoryLog => 'File di diagnostica';

  @override
  String get memoryPodcasts => 'Episodi dei podcast';

  @override
  String memoryCleared(String size) {
    return 'Liberati $size';
  }

  @override
  String memoryClearedJamKept(String size) {
    return 'Liberati $size. La cache Jam è in uso e non è stata toccata';
  }

  @override
  String get memoryClearFailed => 'Impossibile svuotare la cache. Riprova.';

  @override
  String get memoryOfMusic => 'di musica';

  @override
  String get memoryShowAll => 'Mostra tutti';

  @override
  String get memoryCache => 'Cache';

  @override
  String get memoryCacheHint => 'Immagini, ricerche, Jam';

  @override
  String get memoryDatabaseHint => 'Il database con brani e ascolti';

  @override
  String get memoryTagBackupsHint => 'Prima di ogni modifica ai file';

  @override
  String get memoryTinyNote => 'I dati sotto 1 MB non sono elencati.';

  @override
  String get memoryTools => 'Strumenti';

  @override
  String get memoryUnavailable => 'Non disponibile';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Artista, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Non in linea, dati del $date';
  }

  @override
  String get ytmArtistNotFound => 'Artista non trovato';

  @override
  String get ytmPageUnreadable =>
      'La pagina non si legge (YouTube ha cambiato qualcosa)';

  @override
  String get ytmArtistUnreadable =>
      'La pagina dell’artista non si legge (YouTube ha cambiato qualcosa)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Cerca i brani di $name';
  }

  @override
  String get ytmInYourLibrary => 'Nella tua libreria';

  @override
  String get ytmAbout => 'Informazioni';

  @override
  String get ytmMore => 'Altro';

  @override
  String get ytmLess => 'Meno';

  @override
  String get ytmDownloadAlbum => 'Scarica album';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return 'Scaricare «$album»?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks brani',
      one: '1 brano',
    );
    return '$_temp0, $duration, circa $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani sono già in libreria e verranno collegati',
      one: '1 brano è già in libreria e verrà collegato',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Importazione «$name» avviata';
  }

  @override
  String get ytmShowImport => 'Mostra';

  @override
  String get ytmOnYoutubeMusic => 'Su YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Artista su YouTube Music';

  @override
  String get ytmSearchingArtist => 'Cerco su YouTube Music…';

  @override
  String get ytmPickArtist => 'Quale artista?';

  @override
  String get ytmArtistNone => 'Nessun artista trovato su YouTube Music';

  @override
  String get suggestedBadge => 'Suggerito';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Suggerito: simile a «$seed»';
  }

  @override
  String get suggestionDownloadStarted => 'Download avviato';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'Lo scarico e lo aggiungo a «$name»';
  }

  @override
  String get dislikesTitle => 'Brani e artisti esclusi';

  @override
  String get dislikesHint =>
      'Cosa non vuoi tra i suggeriti. I brani possono tornare solo se molto vicini a ciò che ascolti; gli artisti mai più.';

  @override
  String dislikesTracksTab(int count) {
    return 'Brani $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Artisti $count';
  }

  @override
  String get dislikesEmptyTracks => 'Nessun brano escluso';

  @override
  String get dislikesEmptyArtists => 'Nessun artista escluso';

  @override
  String get dislikesEmptyHint =>
      'Quando tocchi «Non mi piace» su un suggerito, lo trovi qui e puoi rimuoverlo.';

  @override
  String get dislikesRemove => 'Rimuovi';

  @override
  String dislikesRemoveLabel(String name) {
    return 'Rimuovi «$name» dai non mi piace';
  }

  @override
  String dislikesRemoved(String name) {
    return '«$name» rimosso dai non mi piace';
  }

  @override
  String get dislikesTileHint => 'Quelli che hai segnato «Non mi piace»';

  @override
  String get suggestionDislike => 'Non mi piace';

  @override
  String get suggestionDisliked => 'Non te lo suggerirò più';

  @override
  String get removeFromQueueAction => 'Rimuovi dalla coda';

  @override
  String get shuffleModeOff => 'Casuale: spenta';

  @override
  String get shuffleModeOn => 'Casuale: attiva';

  @override
  String get shuffleModePlus =>
      'Casuale+: attiva (premi a lungo per le impostazioni)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'Si attiva dal pulsante shuffle (terzo tocco). Non disponibile per album in streaming, Jam e radio';

  @override
  String shufflePlusEvery(int n) {
    return 'Un suggerito ogni $n brani';
  }

  @override
  String get shufflePlusData =>
      'Consumo stimato: circa 15 MB all’ora con un suggerito ogni 4 brani.';

  @override
  String get shufflePlusActive =>
      'Attivo: i suggeriti arrivano mentre ascolti.';

  @override
  String get shufflePlusOff => 'Spento: la casuale resta normale.';

  @override
  String get shufflePlusBlockJam => 'Non attivo durante una Jam';

  @override
  String get shufflePlusBlockShort => 'Serve una lista di almeno 5 brani';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp non disponibile';

  @override
  String get shufflePlusBlockMetered => 'In pausa: dati mobili';

  @override
  String get shufflePlusBlockStopped =>
      'Spento fino al riavvio: troppi errori di riproduzione';

  @override
  String get shufflePlusBlockOnline =>
      'Non disponibile per un album in streaming';

  @override
  String get shufflePlusBlockRadio => 'Non disponibile con la radio';

  @override
  String get shufflePlusNoticeRateLimited =>
      'YouTube chiede di rallentare: i suggeriti sono in pausa per 15 minuti';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Troppi errori di riproduzione: i suggeriti sono spenti fino al riavvio';

  @override
  String get suggestionsRecentTitle => 'Suggeriti recenti';

  @override
  String get suggestionsRecentEmpty =>
      'Nessun suggerito per ora. Compaiono qui quando usi Casuale+.';

  @override
  String get suggestionsClear => 'Svuota suggeriti';

  @override
  String get suggestionsClearBody =>
      'Dimentica i suggeriti e i «Non mi piace»: potranno tornare.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'simile a «$seed», $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'In coda';

  @override
  String get suggestionOutcomeSkipped => 'Saltato';

  @override
  String get suggestionOutcomeHeard => 'Ascoltato';

  @override
  String get suggestionOutcomeDownloaded => 'Scaricato';

  @override
  String get suggestionOutcomeDisliked => 'Non mi piace';

  @override
  String get memorySuggestions => 'Suggeriti di Casuale+';

  @override
  String searchOnline(String query) {
    return 'Cerca «$query» online';
  }

  @override
  String get onlineBestResults => 'Migliori risultati';

  @override
  String onlineOthersChip(int count) {
    return 'Altri risultati ($count)';
  }

  @override
  String get onlineNoneSure => 'Nessun risultato sicuro';

  @override
  String get onlineInLibrary => 'Nella tua libreria';

  @override
  String onlineShowAllCount(int count) {
    return 'Mostra tutti ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Brani di $artist';
  }

  @override
  String get onlineFilterAll => 'Tutte';

  @override
  String onlineFromSource(String source) {
    return 'Da $source';
  }

  @override
  String get onlineAlsoVideo => 'anche come video';

  @override
  String get onlineListenVideo => 'Ascolta il video';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source chiede una pausa: risultati solo da $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source non ha risposto: risultati solo da $other';
  }

  @override
  String get radioTitle => 'Radio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radio salvate',
      one: '1 radio salvata',
      zero: 'Nessuna radio salvata',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Cerca una radio';

  @override
  String radioOnlyCountry(String country) {
    return 'Solo $country';
  }

  @override
  String get radioMine => 'Radio salvate';

  @override
  String get radioNearYou => 'Vicino a me';

  @override
  String get radioGenres => 'Generi';

  @override
  String get radioTopListened => 'Le più ascoltate';

  @override
  String get radioChooseRegion => 'Scegli la regione';

  @override
  String get radioRegionHint =>
      'Le radio vicine si trovano dal paese e dalla regione che scegli: l’app non usa la tua posizione.';

  @override
  String radioCountryChip(String country) {
    return 'Paese: $country';
  }

  @override
  String get radioChooseCountry => 'Scegli il paese';

  @override
  String radioOfflineList(String date) {
    return 'Non in linea, elenco del $date';
  }

  @override
  String get radioLoadFailed => 'Non riesco a caricare le radio';

  @override
  String get radioNoResults => 'Nessuna radio trovata';

  @override
  String get radioResults => 'Risultati';

  @override
  String get radioSave => 'Salva la radio';

  @override
  String get radioUnsave => 'Rimuovi dalle radio salvate';

  @override
  String get radioSavedDone => 'Radio salvata';

  @override
  String get radioRemovedDone => 'Radio rimossa';

  @override
  String get radioNotResponding => 'non risponde';

  @override
  String get radioLive => 'In diretta';

  @override
  String get reasonRadioUnavailable => 'la radio non risponde';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb MB all’ora';
  }

  @override
  String get radioSite => 'Sito della radio';

  @override
  String get radioSiteCopied => 'Indirizzo del sito copiato';

  @override
  String get radioSearchSong => 'Cerca questo brano';

  @override
  String get radioRenameTitle => 'Nome della radio';

  @override
  String get radioMobileNotice => 'La radio usa circa 1 MB al minuto di dati.';

  @override
  String get radioAddAddress => 'Aggiungi per indirizzo';

  @override
  String get radioAddName => 'Nome';

  @override
  String get radioAddUrl => 'Indirizzo dello stream';

  @override
  String get radioAddTest => 'Prova 10 secondi';

  @override
  String get radioAddTesting => 'Provo… se la senti, puoi salvarla.';

  @override
  String get radioLinkEmpty => 'Scrivi l’indirizzo dello stream';

  @override
  String get radioLinkNotAnAddress =>
      'Non sembra un indirizzo: scrivilo per intero, per esempio https://…';

  @override
  String get radioLinkBadScheme =>
      'L’indirizzo deve iniziare con http:// o https://';

  @override
  String get radioLinkNoEntries =>
      'Nel file non c’è nessun indirizzo da ascoltare';

  @override
  String get radioLinkTooBig =>
      'Il file è troppo grande per essere una lista di radio';

  @override
  String get radioLinkFetchFailed =>
      'Non riesco a scaricare il file. Controlla la connessione e riprova.';

  @override
  String get radioReorder => 'Trascina per riordinare';

  @override
  String get radioReorderFailed =>
      'Non riesco a salvare il nuovo ordine. Riprova.';

  @override
  String get memoryRadio => 'Radio (elenchi di radio)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Rock classico';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Classica';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Elettronica';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip hop';

  @override
  String get radioGenreLoFi => 'Lo-fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => 'Anni 60';

  @override
  String get radioGenreSeventies => 'Anni 70';

  @override
  String get radioGenreEighties => 'Anni 80';

  @override
  String get radioGenreNineties => 'Anni 90';

  @override
  String get radioGenreOldies => 'Oldies';

  @override
  String get radioGenreMetal => 'Metal';

  @override
  String get radioGenreReggae => 'Reggae';

  @override
  String get radioGenreLatin => 'Latina';

  @override
  String get radioGenreSoul => 'Soul';

  @override
  String get radioGenreNews => 'Notizie';

  @override
  String get radioGenreTalk => 'Parlato';

  @override
  String get radioGenreSports => 'Sport';

  @override
  String get newReleasesTitle => 'Nuove uscite';

  @override
  String get releasesTopArtists => 'Segui in automatico i più ascoltati';

  @override
  String get releasesTopArtistsHint =>
      'I 15 artisti più ascoltati negli ultimi 90 giorni, cercati su YouTube Music.';

  @override
  String get releasesNotify => 'Notifiche delle nuove uscite';

  @override
  String get releasesNotifyHint =>
      'Una al giorno al massimo, su Android e sul computer.';

  @override
  String get releasesTopCardTitle =>
      'Vuoi sapere quando escono brani nuovi dei tuoi artisti più ascoltati?';

  @override
  String get releasesTopCardYes => 'Attiva';

  @override
  String get releasesTopCardNo => 'No, grazie';

  @override
  String get releasesCheckNow => 'Controlla ora';

  @override
  String releasesLastCheck(String when) {
    return 'Ultimo controllo: $when';
  }

  @override
  String get releasesNeverChecked => 'Mai controllato';

  @override
  String releasesPaused(String time) {
    return 'YouTube chiede una pausa: riprovo alle $time';
  }

  @override
  String get releasesChecking => 'Controllo in corso…';

  @override
  String get releasesCheckNone => 'Nessuna nuova uscita';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuove uscite',
      one: '1 nuova uscita',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'Non posso controllare ora: manca la rete o non segui nessun artista.';

  @override
  String get releasesChanged =>
      'YouTube Music ha cambiato formato: riprovo al prossimo giro.';

  @override
  String get releasesEmpty =>
      'Nessuna nuova uscita negli ultimi 90 giorni. Apri la pagina di un artista e tocca «Segui».';

  @override
  String get releasesAllArtists => 'Tutti';

  @override
  String get releasesFollowedLibrary => 'Artisti seguiti';

  @override
  String get followedEmpty =>
      'Non segui ancora nessun artista. Apri la pagina di un artista e tocca «Segui».';

  @override
  String get followAction => 'Segui';

  @override
  String get followingAction => 'Segui già';

  @override
  String followStopTitle(String name) {
    return 'Smettere di seguire $name?';
  }

  @override
  String get followStopBody => 'Non riceverai più le sue nuove uscite.';

  @override
  String get followStop => 'Smetti di seguire';

  @override
  String followedNow(String name) {
    return 'Ora segui $name';
  }

  @override
  String get followMute => 'Silenzia notifiche';

  @override
  String get followUnmute => 'Riattiva notifiche';

  @override
  String get followedTopListened => 'Più ascoltato';

  @override
  String get followedToConfirm => 'Da confermare';

  @override
  String get followedNotFound => 'Non trovato';

  @override
  String get followedRetry => 'Riprova';

  @override
  String get releaseAlbumPlain => 'Album';

  @override
  String get releaseSinglePlain => 'Singolo';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'e altre $count versioni',
      one: 'e un’altra versione',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Controllo nuove uscite';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'Nuova uscita: $title di $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count nuove uscite: $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count nuove uscite: $a e $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count nuove uscite: $a, $b e altri $others';
  }

  @override
  String get releaseNotifyShow => 'Mostra';

  @override
  String get reportIssue => 'Segnala un problema';

  @override
  String get reportIssueHint => 'Apre GitHub con il testo già pronto';

  @override
  String get reportKindBug => 'Difetto';

  @override
  String get reportKindIdea => 'Idea';

  @override
  String get reportTitleLabel => 'Titolo';

  @override
  String get reportDescLabel => 'Descrizione';

  @override
  String reportDescHelper(int n) {
    return 'Cosa è successo e come riprodurlo (almeno $n caratteri)';
  }

  @override
  String get reportAttach => 'Allega informazioni tecniche';

  @override
  String get reportAttachPreview => 'Verrà inviato esattamente questo:';

  @override
  String get reportOpen => 'Apri su GitHub';

  @override
  String get reportCopy => 'Copia testo';

  @override
  String get reportCopied => 'Testo copiato';

  @override
  String get reportGithubNote =>
      'Serve un account GitHub; senza, copia il testo e mandalo come preferisci.';

  @override
  String get reportOpenFailed =>
      'Impossibile aprire il browser: il testo è stato copiato';

  @override
  String get reportSend => 'Invia';

  @override
  String get reportSending => 'Invio in corso';

  @override
  String get reportSent => 'Segnalazione inviata, grazie. La trovi qui:';

  @override
  String get reportOpenSent => 'Apri la segnalazione';

  @override
  String get reportSendFailed =>
      'Invio non riuscito. Copia il testo, oppure aprilo su GitHub.';

  @override
  String get reportLogShortened =>
      'La diagnostica è stata accorciata per stare nei limiti dell’invio.';

  @override
  String get reportSendRateLimited =>
      'Troppi invii di recente: riprova fra un’ora, oppure copia il testo.';

  @override
  String get reportSendUnsure =>
      'Nessuna risposta: la segnalazione potrebbe essere già arrivata. Controlla su GitHub prima di riprovare, oppure copia il testo.';

  @override
  String get reportAnonNote =>
      'Invio anonimo: crea subito una segnalazione pubblica su GitHub; il servizio intermedio vede l’indirizzo IP (GitHub no), nessun account richiesto.';

  @override
  String reportWhyDisabled(int n) {
    return 'Per inviare scrivi un titolo e una descrizione di almeno $n caratteri.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'Per copiare scrivi un titolo e una descrizione di almeno $n caratteri.';
  }

  @override
  String get reportNoLog =>
      'Nessun avviso o errore recente nel File di diagnostica';

  @override
  String get iconAskTitle => 'Cambiare anche l’icona dell’app?';

  @override
  String get iconProblems =>
      'L’icona cambia quando esci dall’app. Possibili problemi:\n• il launcher può metterci qualche secondo ad aggiornarla, o mostrare per un attimo due icone o nessuna;\n• su alcuni launcher l’icona sulla schermata Home viene rimossa o spostata e va rimessa a mano (i widget restano);\n• le scorciatoie sulla Home create con la vecchia icona possono smettere di funzionare;\n• l’app può sparire per un attimo dalle app recenti;\n• raramente Android chiude l’app e la musica si ferma.\nSul computer l’icona non cambia.';

  @override
  String get iconChange => 'Cambia l’icona';

  @override
  String get iconKeep => 'Lascia com’è';

  @override
  String get iconDontAsk => 'Non chiederlo più';

  @override
  String get iconFollowTitle => 'L’icona dell’app cambia colore';

  @override
  String get iconFollowSubtitle =>
      'L’icona segue tema e colore quando esci dall’app';

  @override
  String get exportifySyncTitle => 'Sincronizza da Spotify';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added nuovi, −$removed rimossi';
  }

  @override
  String get exportifySyncNew => 'Nuova playlist';

  @override
  String get exportifySyncChoose => 'Da scegliere';

  @override
  String get exportifySyncNoChanges => 'Senza cambiamenti';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n file saltati: non sono playlist leggibili',
      one: '1 file saltato: non è una playlist leggibile',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sincronizza $n playlist',
      one: 'Sincronizza 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n playlist in sincronizzazione: le segui in Attività';
  }

  @override
  String get exportifySyncEmpty => 'Nessuna playlist nello ZIP';

  @override
  String get exportifySyncPickTitle => 'Scegli la playlist';

  @override
  String get csvImportOpenExportify => 'Apri exportify.net';

  @override
  String get csvImportOpenFailed => 'Non riesco ad aprire il browser';

  @override
  String get exportifySyncFailed =>
      'Sincronizzazione non riuscita. Controlla lo ZIP e riprova.';

  @override
  String get exportifySyncEntryFailed => 'Non riesco a leggere questa playlist';

  @override
  String get exportifySyncLoadFailed =>
      'Non riesco a leggere le playlist dello ZIP';

  @override
  String get deezerMeta => 'Copertine e numeri di traccia da Deezer';

  @override
  String get deezerMetaHint =>
      'Solo dati (copertine, numeri di traccia), mai musica';

  @override
  String get deezerMetaNote =>
      'Uso privato e non commerciale. Le condizioni di Deezer vietano di promuovere lo scaricamento non autorizzato, e FreeKmusic scarica da YouTube: è un rischio tuo.';

  @override
  String get acoustId => 'Riconosci i brani dal suono';

  @override
  String get acoustIdHint => 'Parte solo l’impronta del brano, mai l’audio';

  @override
  String get settingsSpinCover => 'Copertina che ruota';

  @override
  String get settingsSpinCoverHint => 'Nel player, come un disco';

  @override
  String get themeLowContrastWarning =>
      'Alcuni colori del testo si leggono male sullo sfondo (sotto 4,5:1). Il tema resta com’è.';

  @override
  String get streamCacheTitle => 'Spazio per lo streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used su $limit';
  }

  @override
  String get streamCacheClear => 'Svuota';

  @override
  String get streamCacheCleared => 'Cache dello streaming svuotata';

  @override
  String get playerLoading => 'Caricamento…';

  @override
  String get karaokeVideoLabel => 'Video karaoke';

  @override
  String get karaokeVideoLoading => 'Carico il video…';

  @override
  String get karaokeVideoFailed => 'Video non disponibile: suona solo la base.';

  @override
  String get addedToLibrary => 'Aggiunto alla libreria';

  @override
  String get promoteNoSpace => 'Spazio insufficiente per scaricare il brano';

  @override
  String get promoteFailed => 'Impossibile spostare il brano. Riprova.';

  @override
  String get creditsDetails => 'Autori e produttori dei brani';

  @override
  String get creditsDetailsHint => 'Autori, produttori e dettagli dei brani';

  @override
  String get creditsDetailsNote => 'Usa anche un’API non ufficiale di Deezer';

  @override
  String get creditRoleVocals => 'Voce';

  @override
  String get creditRoleBackingVocals => 'Cori';

  @override
  String get creditRoleGuitar => 'Chitarra';

  @override
  String get creditRoleBassGuitar => 'Basso';

  @override
  String get creditRoleDrums => 'Batteria';

  @override
  String get creditRoleKeyboard => 'Tastiere';

  @override
  String get creditRolePiano => 'Piano';

  @override
  String get creditRoleSynthesizer => 'Sintetizzatore';

  @override
  String get creditRoleComposer => 'Compositore';

  @override
  String get creditRoleAuthor => 'Autore';

  @override
  String get creditRoleLyricist => 'Paroliere';

  @override
  String get creditRoleArranger => 'Arrangiatore';

  @override
  String get creditRoleProducer => 'Produttore';

  @override
  String get creditRoleAdditionalProducer => 'Produttore aggiuntivo';

  @override
  String get creditRoleMix => 'Mixaggio';

  @override
  String get creditRoleMastering => 'Mastering';

  @override
  String get creditRoleRecording => 'Registrazione';

  @override
  String get creditRoleEngineer => 'Tecnico del suono';

  @override
  String get creditRoleProgramming => 'Programmazione';

  @override
  String get creditRoleDrumProgrammer => 'Programmazione batteria';

  @override
  String get creditRoleMusicPublisher => 'Editore musicale';

  @override
  String get creditsGroupPerformers => 'Interpreti e strumenti';

  @override
  String get creditsGroupWriters => 'Autori';

  @override
  String get creditsGroupProduction => 'Produzione e tecnici';

  @override
  String get creditsGroupOther => 'Altro';

  @override
  String get creditsTitle => 'Crediti e dettagli';

  @override
  String get creditsShowAll => 'Mostra tutto';

  @override
  String get creditsRefresh => 'Aggiorna';

  @override
  String get creditsAppearsAs => 'Compare come';

  @override
  String get creditsInCredits => 'Nei crediti';

  @override
  String get creditsRefreshFailed => 'Aggiornamento non riuscito';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Etichetta';

  @override
  String get creditsDigitalRelease => 'Uscita digitale';

  @override
  String get creditsPhysicalRelease => 'Uscita fisica';

  @override
  String get creditsKindSingle => 'Singolo';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Classifica';

  @override
  String get creditsAlbumFans => 'Fan dell’album';

  @override
  String get creditsExplicit => 'Esplicito';

  @override
  String creditsOpenArtist(String name) {
    return 'Apri $name';
  }

  @override
  String get autoCuriosities => 'Curiosità automatiche';

  @override
  String get autoCuriositiesHint =>
      'Cerca le curiosità su Wikipedia per i brani nuovi';

  @override
  String memoryEnrichment(String size) {
    return 'Arricchimento: $size';
  }

  @override
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  ) {
    return 'Testi $lyrics, curiosità $curiosities, crediti $credits';
  }

  @override
  String get activityPodcastRefresh => 'Aggiornamento dei podcast';

  @override
  String get activityRadio => 'Controllo delle radio salvate';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'Completamento dell’arricchimento: $done di $total';
  }

  @override
  String get enrichRoundTitle => 'Giro di arricchimento';

  @override
  String get enrichRoundUpdated => 'Aggiornati';

  @override
  String get enrichRoundNone => 'Senza risultato';

  @override
  String get enrichRoundGone => 'Nessun brano da mostrare';

  @override
  String get enrichPartMeta => 'Dati del brano';

  @override
  String get enrichPartLyrics => 'Testo';

  @override
  String get enrichPartSynced => 'Testo sincronizzato';

  @override
  String get enrichPartCurio => 'Curiosità';

  @override
  String get enrichPartCredits => 'Crediti';

  @override
  String get coverChange => 'Cambia copertina';

  @override
  String get coverRestoreOriginal => 'Ripristina copertina originale';

  @override
  String get artistImageRestore => 'Ripristina immagine automatica';

  @override
  String get coverSourceDevice => 'Dal dispositivo';

  @override
  String get coverSourceLibrary => 'Dalla libreria';

  @override
  String get coverSourceOnline => 'Online';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Permesso Bluetooth';

  @override
  String get speakerPermBody =>
      'Per riconoscere la tua cassa, FreeKmusic deve vedere quali dispositivi Bluetooth sono collegati. Non legge altro.';

  @override
  String get speakerPermAllow => 'Consenti';

  @override
  String get speakerNotNow => 'Non ora';

  @override
  String speakerAskTitle(String name) {
    return '$name è una cassa?';
  }

  @override
  String get speakerAskBody =>
      'Se lo è, quando si collega FreeKmusic apre da solo una Jam a cui gli altri possono unirsi.';

  @override
  String get speakerYes => 'Sì';

  @override
  String get speakerNo => 'No';

  @override
  String get speakerJamSection => 'Jam sulla cassa';

  @override
  String get speakerJamHint =>
      'Quando si collega una cassa Bluetooth, apre da solo una Jam a cui gli altri possono unirsi.';

  @override
  String get speakerNoDevices => 'Nessun dispositivo segnato finora';

  @override
  String get speakerIsSpeaker => 'Cassa';

  @override
  String get speakerNotSpeaker => 'Non è una cassa';

  @override
  String get speakerPermDenied => 'Permesso Bluetooth negato';

  @override
  String get speakerPermRetry => 'Tocca per chiederlo di nuovo';

  @override
  String speakerChange(String name) {
    return 'Cambia $name';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Unisciti alla Jam di $name';
  }

  @override
  String get jamInviteDismiss => 'Nascondi';

  @override
  String get speakerAwayNotice => 'Collega una cassa';

  @override
  String get jamFull => 'La Jam è piena';

  @override
  String get jamAddFailed => 'Non aggiunto alla Jam';

  @override
  String get jamNotFoundOnline => 'Non trovato online, non si può aggiungere';

  @override
  String get jamLeft => 'Sei uscito dalla Jam';

  @override
  String get speakerContinueOnPhone => 'Continua sul telefono';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Continua sul telefono: la Jam suona dall’altoparlante di questo telefono, senza la cassa';

  @override
  String get speakerOfferTitle => 'Suonare la Jam sulla tua cassa?';

  @override
  String get speakerOfferBody =>
      'La tua cassa è collegata e la Jam è ferma. Se vuoi, la musica riparte da qui.';

  @override
  String get jamRemoteTitle => 'Jam via internet';

  @override
  String get jamRemoteHint =>
      'I server per la Jam via internet, in ordine di preferenza.';

  @override
  String get jamBrokerAdd => 'Aggiungi server';

  @override
  String get jamBrokerHost => 'Indirizzo';

  @override
  String get jamBrokerPort => 'Porta';

  @override
  String get jamBrokerTls => 'Connessione protetta';

  @override
  String get jamBrokerNoTls =>
      'Senza connessione protetta chiunque sulla rete può leggere ciò che passa dal server. Usalo solo se sai cosa fai.';

  @override
  String get jamBrokerInvalid => 'Indirizzo o porta non validi';

  @override
  String get jamBrokerTest => 'Prova connessione';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker: connessione riuscita';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker: non riesco a collegarmi (rete, certificato o server non raggiungibile)';
  }

  @override
  String get jamBrokerRestore => 'Ripristina';

  @override
  String get jamBrokerMoveUp => 'Sposta su';

  @override
  String get jamBrokerRemove => 'Rimuovi';

  @override
  String get jamBlock => 'Blocca';

  @override
  String get jamSuspendTitle => 'Sospendi per quanto tempo?';

  @override
  String get jamUntilJamEnds => 'Fino alla fine della Jam';

  @override
  String get jamBlockedTitle => 'Dispositivi bloccati';

  @override
  String get jamSuspendedTitle => 'Sospesi';

  @override
  String get jamUnblock => 'Sblocca';

  @override
  String jamSuspendedUntil(String time) {
    return 'Fino alle $time';
  }

  @override
  String get jamTooSoon => 'Aspetta un momento prima di riprovare';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Arricchimento interrotto da un errore: $updated aggiornati, $notFound non trovati';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count brani da completare, circa $minutes minuti';
  }

  @override
  String get enrichLibraryComplete => 'Libreria completa';

  @override
  String get enrichLibraryStop => 'Interrompi';

  @override
  String get activityEnrichWaiting => 'Completamento: in attesa';

  @override
  String logRecogSources(String list) {
    return 'Riconosciuti: $list';
  }

  @override
  String get recogSrcTags => 'tag';

  @override
  String get recogSrcVideo => 'video';

  @override
  String get recogSrcText => 'testo';

  @override
  String recogIdent(String title, String artist) {
    return '$title – $artist';
  }

  @override
  String recogProposal(String identity) {
    return 'Proposta: $identity';
  }

  @override
  String get recogAccept => 'Accetta';

  @override
  String get recogDiscard => 'Scarta';

  @override
  String recogAcceptSem(String identity) {
    return 'Accetta la proposta $identity';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Scarta la proposta $identity';
  }

  @override
  String get recogCover => 'Cover';

  @override
  String recogCoverOf(String identity) {
    return 'Cover di $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'Da confermare ($count)';
  }

  @override
  String get recogNoProposals => 'Tutto confermato';

  @override
  String recogFromTo(String from, String to) {
    return 'Da $from a $to';
  }

  @override
  String get logRevert => 'Ripristina';

  @override
  String get recogActionFailed => 'Operazione non riuscita. Riprova.';

  @override
  String get logRevertFailed =>
      'Impossibile ripristinare questa correzione. Riprova.';

  @override
  String get jamInviteNearby => 'Invita chi è vicino';

  @override
  String get jamInviteHint =>
      'Chi inquadra il QR o scrive il codice entra nella Jam.';

  @override
  String get jamBridgeConnecting => 'Mi collego…';

  @override
  String get jamBridgeRetrying => 'Ponte interrotto, riprovo…';

  @override
  String get jamBridgeUnreachable => 'Server irraggiungibile';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Scade tra $seconds s';
  }

  @override
  String get jamEnterCode => 'Entra con un codice';

  @override
  String get jamCodeLabel => 'Codice';

  @override
  String get jamScanQr => 'Inquadra il QR';

  @override
  String get jamJoinAction => 'Entra';

  @override
  String get jamCodeInvalid => 'Codice non valido';

  @override
  String get jamCodeExpired => 'Codice scaduto, chiedi quello nuovo';

  @override
  String get jamHostNoAnswer => 'L’host non ha risposto';

  @override
  String get jamCustomBroker =>
      'Questa Jam usa un server personalizzato: inquadra il QR';

  @override
  String get jamLinkReconnecting => 'Connessione persa, riprovo…';

  @override
  String get jamLinkUnreachable =>
      'Server irraggiungibile: controlla la rete o esci dalla Jam';

  @override
  String get jamHostSilent => 'Host non raggiungibile, riprovo…';

  @override
  String get jamMemberUnreachable => 'non raggiungibile';

  @override
  String get jamRemoteActive => 'Jam a distanza attiva';

  @override
  String get jamRemoteEnd => 'Termina';

  @override
  String get jamDeclinedHost => 'L’host ha rifiutato la richiesta';

  @override
  String get jamBusyHost => 'L’host ha già una Jam in corso';

  @override
  String get jamWaitingHost => 'In attesa che l’host accetti…';

  @override
  String get jamFriendsTitle => 'Amici della Jam';

  @override
  String get jamFriendsEmpty =>
      'Nessun amico. Dopo il primo ingresso accettato, i due dispositivi si salvano a vicenda.';

  @override
  String get jamFriendRemove => 'Rimuovi';

  @override
  String jamFriendRemoveTitle(String name) {
    return 'Rimuovere $name?';
  }

  @override
  String get jamFriendRemoveBody =>
      'Non vi riconoscerete più senza chiedere. Questo dispositivo cambia la sua chiave d’annuncio.';

  @override
  String get jamAutoAcceptFriends => 'Accetta gli amici senza chiedere';

  @override
  String get jamAutoAcceptFriendsHint =>
      'Se il telefono di un amico viene rubato, chi lo ha può entrare nella tua Jam stando vicino.';

  @override
  String get jamFriendBadge => 'Amico';

  @override
  String get jamNearbyJoin => 'Unisciti a una Jam qui vicino';

  @override
  String get jamBleTitle => 'Cerca le Jam vicine';

  @override
  String get jamBleBody12 =>
      'Android chiede il permesso «Dispositivi vicini» per cercare e annunciare le Jam via Bluetooth. L’app non legge dove sei.';

  @override
  String get jamBleBody11 =>
      'Serve il permesso della posizione: Android la richiede per cercare via Bluetooth; l’app non legge dove sei.';

  @override
  String get jamBleAllow => 'Consenti';

  @override
  String get jamBleNotNow => 'Non ora';

  @override
  String get jamBleLocationOff =>
      'Accendi la posizione di Android: serve per cercare le Jam via Bluetooth. Intanto puoi usare il codice o il QR.';

  @override
  String get jamNearbyScanTitle => 'Cerca Jam vicine';

  @override
  String get jamNearbyScanHint => 'Via Bluetooth, solo con l’app aperta';

  @override
  String get streamCardsUnavailable => 'Non disponibile';

  @override
  String get streamCardsUnavailableBody =>
      'Testo, curiosità e crediti di questo brano non sono arrivati. Può dipendere dalla rete o dalla fonte.';

  @override
  String get closeKeyboard => 'Chiudi tastiera';

  @override
  String get loadingContent => 'Caricamento…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ sta scegliendo $count brani…',
      one: 'Casuale+ sta scegliendo 1 brano…',
    );
    return '$_temp0';
  }

  @override
  String statsBarValue(String when, String time) {
    return '$when, $time';
  }

  @override
  String get homeRadioLive => 'In diretta';

  @override
  String get closeSearch => 'Chiudi la ricerca';

  @override
  String get librarySearchHint => 'Cerca nella libreria';

  @override
  String get genreMixTag => 'Suggerito';

  @override
  String get genreMixOffJam => 'Suggeriti spenti: Jam in corso';

  @override
  String get genreMixOffMetered => 'Suggeriti spenti: dati mobili';

  @override
  String get genreMixOffOffline => 'Suggeriti spenti: nessuna rete';

  @override
  String get genreMixOffNoTool => 'Suggeriti spenti: strumento online assente';

  @override
  String get genreMixOffRateLimited => 'Suggeriti in pausa: troppe richieste';

  @override
  String get playerEmptyTitle => 'Niente in riproduzione';

  @override
  String get playerEmptyHint => 'Scegli da dove ripartire.';

  @override
  String get playerEmptyNoQueue => 'Scegli un brano per iniziare';

  @override
  String playerLastQueue(String name) {
    return 'Ultima coda: $name';
  }

  @override
  String get playerResumeLastQueue => 'Riprendi l’ultima coda';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ della libreria';

  @override
  String get playerShufflePlusLibrarySub =>
      'Libreria in casuale con brani suggeriti';

  @override
  String get playerRecentlyAdded => 'Ultimi aggiunti';

  @override
  String get recogTitle => 'Da confermare';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count correzioni suggerite. Controllale una per una o accettale tutte.',
      one: '1 correzione suggerita',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Accetta tutte ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correzioni accettate',
      one: '1 correzione accettata',
    );
    return '$_temp0. I file si aggiornano in sottofondo.';
  }

  @override
  String get recogNoProposalsHint => 'Non c’è più niente da controllare.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voci',
      one: '1 voce',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'Il Registro tiene gli ultimi 30 giorni. Gli ascolti non ci sono: stanno in Cronologia.';

  @override
  String get logPickEntry => 'Scegli una voce per vedere i dettagli.';

  @override
  String get logClearMenu => 'Svuota il Registro';

  @override
  String get logPauseAll => 'Ferma tutto';

  @override
  String get logCancelAll => 'Annulla tutto';

  @override
  String get logImportsActionFailed =>
      'Operazione non riuscita su alcune importazioni (dettagli nel File di diagnostica)';

  @override
  String get logCancelAllTitle => 'Annullare tutte le importazioni?';

  @override
  String get logCancelAllBody =>
      'Le importazioni in corso si fermano per sempre. I brani già scaricati restano.';

  @override
  String get logCancelAllConfirm => 'Annulla tutto';

  @override
  String get logClearTitle => 'Svuotare il Registro?';

  @override
  String get logClearConfirm => 'Svuota';

  @override
  String get logPendingSub =>
      'Proposte dell’app: da rivedere, non sono nel Registro';

  @override
  String get logHowTitle => 'Come risolvere';

  @override
  String get logTechTitle => 'Dettaglio tecnico';

  @override
  String get logOpenSongs => 'Vedi i brani';

  @override
  String logHowSettings(String settings, String page) {
    return 'Apri $settings, poi «$page».';
  }

  @override
  String logHowUpdate(String button) {
    return 'Tocca «$button» accanto a yt-dlp.';
  }

  @override
  String get logHowWait => 'Aspetta qualche minuto.';

  @override
  String get logHowOnline => 'Controlla di essere online.';

  @override
  String get logDlDone => 'Brano scaricato';

  @override
  String get logDlFailed => 'Download non riuscito';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani scaricati',
      one: '1 brano scaricato',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Mostra i brani';

  @override
  String get logDlGroupHide => 'Nascondi i brani';

  @override
  String get logTransferDone => 'Brani inviati';

  @override
  String get logTransferFailed => 'Invio non riuscito';

  @override
  String get logScanDone => 'Libreria aggiornata';

  @override
  String get logScanDoneSub => 'Controllate tutte le cartelle.';

  @override
  String get logScanStopped => 'Scansione fermata';

  @override
  String get logScanFailed => 'Scansione non riuscita';

  @override
  String get logStoppedSub => 'Si è fermato prima della fine.';

  @override
  String get logFailedSub => 'Si è fermato per un errore.';

  @override
  String get logEnrichDone => 'Arricchimento finito';

  @override
  String get logEnrichInterrupted => 'Arricchimento interrotto';

  @override
  String get logEnrichInterruptedSub =>
      'Si è fermato per un errore; il lavoro fatto è salvo.';

  @override
  String get logBgDone => 'Testi e copertine aggiunti';

  @override
  String get logBgDoneSub => 'Completamento in sottofondo.';

  @override
  String get logBgStopped => 'Completamento fermato';

  @override
  String get logBgStoppedSub => 'Nessuna fonte risponde in questo momento.';

  @override
  String get logBgFailed => 'Completamento non riuscito';

  @override
  String get logBgFailedSub => 'Un errore lo ha fermato.';

  @override
  String get logSecondOpinion => 'Secondo parere da YouTube Music';

  @override
  String get logSecondOpinionSub => 'Controllati i brani incerti.';

  @override
  String get logSecondOpinionFailed => 'Secondo parere interrotto';

  @override
  String get logCleanup => 'Doppioni cercati';

  @override
  String get logCleanupSub => 'Confrontati i brani della libreria.';

  @override
  String get logGenres => 'Generi dei brani riletti';

  @override
  String get logGenresSub =>
      'Letti i tag dei brani per trovare tutti i generi.';

  @override
  String get logCountries => 'Paesi degli artisti cercati';

  @override
  String get logCountriesSub =>
      'Cercato il paese d’origine degli artisti della libreria.';

  @override
  String get logReleases => 'Nuove uscite controllate';

  @override
  String get logReleasesSub =>
      'Cercate le nuove uscite degli artisti che segui.';

  @override
  String get logPodcasts => 'Podcast aggiornati';

  @override
  String get logRadio => 'Radio controllate';

  @override
  String get logTaskFailed => 'Attività non riuscita';

  @override
  String logImportDone(String name) {
    return 'Playlist «$name» importata';
  }

  @override
  String logImportReady(String name) {
    return 'Playlist «$name» pronta';
  }

  @override
  String get logImportFailed => 'Importazione non riuscita';

  @override
  String get logImportRate => 'Importazione rallentata da YouTube';

  @override
  String get logImportPaused => 'Importazione in pausa';

  @override
  String get logWhyToolMissing =>
      'Manca il componente per scaricare da YouTube.';

  @override
  String get logWhyToolOld =>
      'Il componente per scaricare da YouTube è troppo vecchio.';

  @override
  String get logWhyNetwork => 'Rete non disponibile.';

  @override
  String get logWhyRate => 'YouTube ha chiesto di rallentare.';

  @override
  String get logWhyFailing => 'Troppi errori di fila: è stata messa in pausa.';

  @override
  String get logCorrectionTitle => 'Titolo e artista corretti';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String logChipArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artisti',
      one: '1 artista',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done di $total brani';
  }

  @override
  String logChipUpdated(int count) {
    return '$count aggiornati';
  }

  @override
  String logChipNotFound(int count) {
    return '$count non trovati';
  }

  @override
  String logChipNoResult(int count) {
    return '$count senza risultato';
  }

  @override
  String get logFileTitle => 'Correzione salvata, file non aggiornato';

  @override
  String get logHowFileMissing =>
      'Controlla che il brano sia ancora nella sua cartella.';

  @override
  String get logHowFileReadOnly =>
      'Rimuovi la sola lettura al file o alla sua cartella, poi correggi di nuovo il brano.';

  @override
  String get logHowFileRetry =>
      'Controlla che ci sia spazio sul disco e che il file non sia in uso, poi correggi di nuovo il brano.';

  @override
  String get logClearBody =>
      'Svuoto tutte le voci e rimuovo dalla lista i download finiti. Dopo non potrai più ripristinare le correzioni. I brani restano dove sono.';

  @override
  String logHowResume(String button) {
    return 'Tocca «$button» sull’importazione in pausa, nell’elenco delle attività.';
  }

  @override
  String get logEnrichStopped => 'Arricchimento fermato';

  @override
  String logCorrectionSem(String from, String to) {
    return 'Da $from a $to';
  }

  @override
  String get smartAll => 'Tutte le condizioni';

  @override
  String get smartAny => 'Almeno una';

  @override
  String get smartAllNote => 'I brani devono rispettare tutti i filtri.';

  @override
  String get smartAnyNote => 'Basta che un filtro sia rispettato.';

  @override
  String get smartAddFilter => 'Aggiungi filtro';

  @override
  String get smartGroupMusic => 'Musica';

  @override
  String get smartGroupListening => 'Ascolto';

  @override
  String get smartGroupFile => 'File';

  @override
  String get smartFieldAlbumArtist => 'Artista dell’album';

  @override
  String get smartFieldCountry => 'Nazionalità';

  @override
  String get smartFieldPlays => 'Ascolti';

  @override
  String get smartFieldLastPlayed => 'Ultimo ascolto';

  @override
  String get smartFieldAdded => 'Aggiunto';

  @override
  String get smartFieldBitrate => 'Bitrate';

  @override
  String get smartFieldFolder => 'Cartella';

  @override
  String get smartFlagLyrics => 'Con testo';

  @override
  String get smartEnrichedOnly => 'Solo per i brani arricchiti';

  @override
  String get smartInclude => 'Includi';

  @override
  String get smartExclude => 'Escludi';

  @override
  String get smartPickValues => 'Scegli i valori';

  @override
  String get smartAddValue => 'Aggiungi';

  @override
  String get smartValueHint => 'Scrivi un valore';

  @override
  String get smartDone => 'Fatto';

  @override
  String get smartIncomplete =>
      'Incompleto: completalo o rimuovilo per salvare.';

  @override
  String get smartRemoveFilter => 'Rimuovi filtro';

  @override
  String smartRemoveValue(String value) {
    return 'Rimuovi $value';
  }

  @override
  String get smartFrom => 'Da';

  @override
  String get smartTo => 'A';

  @override
  String get smartMoreThan => 'Più di';

  @override
  String get smartLessThan => 'Meno di';

  @override
  String get smartEqualTo => 'Uguale a';

  @override
  String get smartAgeRecent => 'Negli ultimi';

  @override
  String get smartAgeOlder => 'Da più di';

  @override
  String get smartDays => 'giorni';

  @override
  String get smartMinutes => 'minuti';

  @override
  String get smartContains => 'Contiene';

  @override
  String get smartAdvancedNote => 'Il testo della regola, in sola lettura.';

  @override
  String get smartNotVisual =>
      'Questa regola è troppo articolata per l’editor a filtri. Resta com’è: la vedi in Avanzate e, se la salvi senza toccarla, non cambia.';

  @override
  String get smartNoFilters => 'Aggiungi un filtro per iniziare.';

  @override
  String get smartLimitShort => 'Limite';

  @override
  String get smartIs => 'È';

  @override
  String get smartRestart => 'Ricomincia con i filtri';

  @override
  String get smartRestarted => 'Regola azzerata';

  @override
  String get smartCountError =>
      'Conteggio non disponibile. Controlla le regole.';

  @override
  String artistMergedNote(int count) {
    return '$count profili uniti';
  }

  @override
  String get artistSplit => 'Separa profili';

  @override
  String get artistMergeWith => 'Unisci con…';

  @override
  String artistSameWarn(String name) {
    return 'Sembra lo stesso artista di un altro profilo ($name).';
  }

  @override
  String get artistMergeYes => 'Unisci';

  @override
  String get artistNotSame => 'Sono diversi';

  @override
  String get artistMerged => 'Profili uniti.';

  @override
  String get artistSplitDone => 'Profili separati.';

  @override
  String get artistNotSameDone =>
      'Va bene, non lo chiederò più per questi due profili.';

  @override
  String get artistMergePick => 'Con quale profilo?';

  @override
  String get mergedSheetTitle => 'Profili uniti';

  @override
  String get artistMainProfile => 'Principale';

  @override
  String artistOtherProfileOf(String name) {
    return 'Altro profilo di $name';
  }

  @override
  String get artistSeparate => 'Separa';

  @override
  String get artistSeparated => 'Profilo separato.';

  @override
  String get settingsMergedArtists => 'Artisti uniti';

  @override
  String get settingsMergedArtistsHint =>
      'Vedi i profili uniti e separali, o rimuovi i «diversi».';

  @override
  String get mergedArtistsEmpty => 'Nessun artista unito.';

  @override
  String get mergedArtistsEmptyHelp =>
      'Quando unisci due profili dello stesso artista, compaiono qui.';

  @override
  String get mergedArtistsSplitAll => 'Separa tutto';

  @override
  String get notSameTitle => 'Segnati come diversi';

  @override
  String get notSameRemove => 'Rimuovi';

  @override
  String get podcastSearchLens => 'Cerca podcast';

  @override
  String get podcastSubscribedLabel => 'Già seguito';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'La classifica non risponde. Succede, non è colpa tua.';

  @override
  String get podcastNoFeed => 'Apple non ha un feed per questo podcast.';

  @override
  String get podcastGenreArts => 'Arti';

  @override
  String get podcastGenreBusiness => 'Economia';

  @override
  String get podcastGenreComedy => 'Comicità';

  @override
  String get podcastGenreEducation => 'Educazione';

  @override
  String get podcastGenreKids => 'Bambini e famiglia';

  @override
  String get podcastGenreHealth => 'Salute e benessere';

  @override
  String get podcastGenreTvFilm => 'TV e cinema';

  @override
  String get podcastGenreMusic => 'Musica';

  @override
  String get podcastGenreNews => 'Notizie';

  @override
  String get podcastGenreReligion => 'Religione e spiritualità';

  @override
  String get podcastGenreScience => 'Scienza';

  @override
  String get podcastGenreSports => 'Sport';

  @override
  String get podcastGenreTechnology => 'Tecnologia';

  @override
  String get podcastGenreSociety => 'Società e cultura';

  @override
  String get podcastGenreGovernment => 'Governo';

  @override
  String get podcastGenreHistory => 'Storia';

  @override
  String get podcastGenreTrueCrime => 'True crime';

  @override
  String podcastSubscribeTo(String name) {
    return 'Segui $name';
  }

  @override
  String get searchSimilarLooking => 'Cerco brani simili…';

  @override
  String searchSimilarQueued(String title) {
    return 'Coda: «$title» e brani simili';
  }

  @override
  String searchSimilarNone(String title) {
    return 'Nessun brano simile: suono solo «$title»';
  }

  @override
  String get searchSeeQueue => 'Vedi coda';

  @override
  String queueSimilarTo(String title) {
    return 'Simili a «$title»';
  }

  @override
  String get queueSimilarTag => 'radio YouTube Music';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total brani',
      one: '1 brano',
    );
    return '$_temp0, $owned già in libreria';
  }

  @override
  String get queueSimilarSearching => 'Cerco i brani simili…';

  @override
  String get dislikeSheetTitle => 'Non ti piace il brano o l’artista?';

  @override
  String get dislikeSheetTrack => 'Solo questo brano';

  @override
  String dislikeSheetTrackHint(String title) {
    return '«$title» non torna, salvo che sia molto vicino a ciò che ascolti.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'Tutto $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'Nessun brano di $artist ti verrà più suggerito.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist non ti verrà più suggerito';
  }

  @override
  String get artistBlockedLabel => 'Artista bloccato';

  @override
  String dislikesBlockedOn(String date) {
    return 'Escluso il $date';
  }

  @override
  String get podcastFollow => 'Segui';

  @override
  String get podcastFollowing => 'Già seguito';

  @override
  String podcastFollowLabel(String name) {
    return 'Segui $name';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return 'Smetti di seguire $name';
  }

  @override
  String get podcastPreviewNote =>
      'Anteprima: non lo segui ancora. Gli episodi si ascoltano in streaming.';

  @override
  String get podcastPreviewFollowed =>
      'Ora è nei tuoi podcast. Il punto di ripresa resta salvato.';

  @override
  String get podcastFollowedMsg => 'Aggiunto ai tuoi podcast';

  @override
  String get podcastUnfollowedMsg =>
      'Non lo segui più. Gli episodi restano ascoltabili';

  @override
  String podcastPlayStream(String title) {
    return 'Riproduci in streaming: $title';
  }

  @override
  String get podcastStreamUnavailable =>
      'Questo podcast non si ascolta ancora in streaming.';

  @override
  String get podcastUnfollowTitle => 'Smettere di seguire?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hai $count episodi scaricati. Vuoi tenerli o eliminarli?',
      one: 'Hai 1 episodio scaricato. Vuoi tenerlo o eliminarlo?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Tieni';

  @override
  String get podcastDeleteDownloads => 'Elimina';

  @override
  String get lyricsWrite => 'Scrivi';

  @override
  String get lyricsEdit => 'Modifica testo';

  @override
  String get lyricsDelete => 'Elimina testo';

  @override
  String get lyricsSyncSwitch => 'Testo sincronizzato';

  @override
  String get lyricsEditorTitle => 'Testo del brano';

  @override
  String get lyricsEditorLabel => 'Incolla o scrivi qui';

  @override
  String get lyricsEditorHint =>
      'Scrivi o incolla il testo, una riga per verso.';

  @override
  String get lyricsEditorInfo =>
      'Se le righe iniziano con un tempo, come [01:23.45], il testo viene riconosciuto come sincronizzato e scorre con il brano. Altrimenti resta testo semplice. Salvarlo qui impedisce che la ricerca automatica lo sostituisca.';

  @override
  String get lyricsEditorSaveA11y => 'Salva il testo';

  @override
  String get lyricsDetectNone => 'Niente da salvare ancora';

  @override
  String lyricsDetectSynced(int count) {
    return 'Riconosciuto come sincronizzato: $count righe con tempo';
  }

  @override
  String get lyricsDetectPlain => 'Testo semplice, senza tempi';

  @override
  String get lyricsEmptyWarn => 'Scrivi qualcosa prima di salvare';

  @override
  String get lyricsSavedSynced => 'Testo salvato, sincronizzato';

  @override
  String get lyricsSavedPlain => 'Testo salvato, testo semplice';

  @override
  String get lyricsDeleted => 'Testo eliminato';

  @override
  String get lyricsSyncedKept =>
      'La versione sincronizzata è conservata: riattivala dal menu.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Apri la cartella $name nel file manager. $path';
  }

  @override
  String get memoryOpenFolderFailed =>
      'Non riesco ad aprire la cartella: percorso copiato';

  @override
  String get lyricsSyncStateOn => 'attivo';

  @override
  String get lyricsSyncStateOff => 'disattivo';

  @override
  String get lyricsDeleteFailed => 'Impossibile eliminare il testo';

  @override
  String get lyricsSaveFailed => 'Impossibile salvare il testo';

  @override
  String get daylistSlot0 => 'Mattina presto';

  @override
  String get daylistSlot1 => 'Tarda mattinata';

  @override
  String get daylistSlot2 => 'Primo pomeriggio';

  @override
  String get daylistSlot3 => 'Tardo pomeriggio';

  @override
  String get daylistSlot4 => 'Sera';

  @override
  String get daylistSlot5 => 'Tarda sera';

  @override
  String get daylistSlot6 => 'Notte';

  @override
  String get daylistSlot7 => 'Tarda notte';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, adesso';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Daylist: $name. $_temp0. Si aggiorna alle $time';
  }

  @override
  String get daylistPlay => 'Riproduci la daylist';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Si aggiorna alle $time con «$slot»';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solo $count brani: la libreria ne ha pochi per questa fascia.',
      one: 'Solo 1 brano: la libreria ne ha pochi per questa fascia.',
    );
    return '$_temp0';
  }

  @override
  String daylistSuggestedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggeriti',
      one: '1 suggerito',
    );
    return '$_temp0 da YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Impostazioni daylist';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'Una playlist da 50 brani che cambia a ogni fascia del giorno. Tocca una fascia per sceglierne i generi.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fasce attive',
      one: '1 fascia attiva',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, quota $percent%';
  }

  @override
  String get daylistSlotOff => 'Spenta';

  @override
  String get daylistTooFewWarn => 'Meno di 15 brani: la daylist non si crea';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, acceso';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, spento';
  }

  @override
  String get daylistResetAll => 'Ripristina i valori di serie';

  @override
  String get daylistResetTitle => 'Ripristinare tutto?';

  @override
  String get daylistResetBody =>
      'Orari, generi, filtri e quote di tutte le fasce tornano ai valori di serie. Le daylist già generate restano fino al prossimo cambio.';

  @override
  String get daylistResetGo => 'Ripristina';

  @override
  String get daylistSlotSwitch => 'Daylist in questa fascia';

  @override
  String daylistRegenAt(Object time) {
    return 'Si rigenera alle $time';
  }

  @override
  String get daylistNoCard => 'Nessuna card in Home';

  @override
  String get daylistStartsAt => 'Inizia alle';

  @override
  String daylistEndsAt(Object time) {
    return 'Finisce alle $time';
  }

  @override
  String get daylistEarlier => 'Anticipa di un’ora';

  @override
  String get daylistLater => 'Posticipa di un’ora';

  @override
  String get daylistPrefer => 'Generi';

  @override
  String get daylistAvoid => 'Generi da evitare';

  @override
  String get daylistAdd => 'Aggiungi';

  @override
  String get daylistAddPrefer => 'Aggiungi un genere da preferire';

  @override
  String get daylistAddAvoid => 'Aggiungi un genere da evitare';

  @override
  String daylistAddNamed(Object genre) {
    return 'Aggiungi $genre';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, da preferire, tocca per rimuovere';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, da evitare, tocca per rimuovere';
  }

  @override
  String get daylistShare => 'Quota di suggeriti online';

  @override
  String get daylistShareFrom => 'Suggeriti da YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own brani miei + $suggested suggeriti';
  }

  @override
  String get daylistResetSlot => 'Riporta questa fascia ai valori di serie';

  @override
  String get romanization => 'Traslitterazione';

  @override
  String get romanizationEdit => 'Modifica traslitterazione';

  @override
  String get romanizationDelete => 'Elimina traslitterazione';

  @override
  String get romanizationDeleted => 'Traslitterazione eliminata';

  @override
  String get romanizationDeleteFailed =>
      'Impossibile eliminare la traslitterazione';

  @override
  String get romanizationSaveFailed =>
      'Impossibile salvare la traslitterazione';

  @override
  String get romanizationEditorTitle => 'Traslitterazione del testo';

  @override
  String get romanizationEditorLabel => 'Una riga per ogni riga del testo';

  @override
  String get romanizationEditorHint =>
      'Scrivi la traslitterazione, una riga per ogni riga del testo.';

  @override
  String get romanizationEditorInfo =>
      'Le righe seguono l’ordine del testo; lascia vuota una riga senza traslitterazione. Quella scritta qui ha la precedenza su quella trovata.';

  @override
  String get romanizationEmptyWarn => 'Niente da salvare';

  @override
  String get romanizationSaveA11y => 'Salva la traslitterazione';

  @override
  String get romanizationSaved => 'Traslitterazione salvata';

  @override
  String get romanizationUnavailable =>
      'Traslitterazione non disponibile per questo testo';

  @override
  String get romanizationDownloading => 'Scarico il dizionario cinese…';

  @override
  String get chineseDictionary => 'Dizionario cinese';

  @override
  String get chineseDictionaryDownload => 'Scarica';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, dizionario cinese di MDBG usato per la traslitterazione. Licenza CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Fonte: https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody => 'Le modifiche non sono state salvate.';

  @override
  String get queueUpNext => 'Prossimi in coda';

  @override
  String get downloadedNoPlaylist => 'Scaricati senza playlist';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Tutti i brani scaricati stanno già in una playlist';

  @override
  String get pauseOnZeroVolume => 'Metti in pausa quando il volume è a zero';

  @override
  String get extMatching => 'in abbinamento';

  @override
  String get extFindByHand => 'Cerca a mano';

  @override
  String get extNotFoundLabel => 'non trovato, cerca a mano';

  @override
  String get extDownloadAll => 'Scarica tutto';

  @override
  String get extNotPublic => 'Questa playlist non è pubblica o non esiste';

  @override
  String get extUnreadable =>
      'Non riesco a leggere questa playlist (la pagina è cambiata)';

  @override
  String get extExportifyFull => 'Importa la playlist completa con Exportify';

  @override
  String extTruncated(int count) {
    return 'Mostro i primi $count brani.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'Alzando di nuovo il volume la musica riparte da sola, solo se l’ha fermata questa funzione.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Posizione $n di $total';
  }

  @override
  String get queueReorderHandle => 'Trascina per riordinare';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count risultati',
      one: '1 risultato',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Salvata come «$name»';
  }

  @override
  String get extSaveNothing => 'Nessun brano pronto da salvare';

  @override
  String get shareLinkInvalid => 'Link di condivisione non valido';

  @override
  String get shareImportBusy => 'Importazione già in corso';

  @override
  String get shareImportNeedsYoutube =>
      'Per ascoltare serve la versione completa di FreeKmusic.';

  @override
  String get shareImportOffline => 'Serve la connessione per importare i brani';

  @override
  String get shareImportNetwork => 'Controlla la connessione e riprova';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Cerco $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Salvata come «$name»: $found su $total';
  }

  @override
  String get extRefresh => 'Aggiorna';

  @override
  String shazamAdded(String title) {
    return 'Aggiunto a Da Shazam: $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Già in Da Shazam: $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'Non trovato su YouTube Music: $title';
  }

  @override
  String get shazamOffline =>
      'Nessuna connessione: il brano di Shazam non è stato aggiunto.';

  @override
  String get ytErrInternal =>
      'Errore interno dell’app (non di YouTube): riavvia l’app e riprova';

  @override
  String get activityYtDlp => 'Scarico yt-dlp';

  @override
  String get ytDlpMissingBanner =>
      'Manca yt-dlp: serve per cercare e scaricare online';

  @override
  String get csvImportNoPortal =>
      'Il selettore file non risponde: installa xdg-desktop-portal-gtk (o xdg-desktop-portal-kde) e riavvia la sessione';

  @override
  String get logPlayFailed => 'Riproduzione non riuscita';

  @override
  String logPlayFailedSub(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get chartGenrePop => 'Pop';

  @override
  String get chartGenreRap => 'Rap e Hip-hop';

  @override
  String get chartGenreRock => 'Rock';

  @override
  String get chartGenreDance => 'Dance ed Elettronica';

  @override
  String get chartGenreRnb => 'R&B e Soul';

  @override
  String get chartGenreLatin => 'Latina e Reggaeton';

  @override
  String get chartGenreItalian => 'Italiana';

  @override
  String get chartGenreIndie => 'Indie e Alternative';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Classica';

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
    return 'Classifica Deezer, aggiornata $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Classifica Apple Music, $country, aggiornata $when';
  }

  @override
  String get chartGridTitle => 'Top 20 per genere';

  @override
  String get chartCountryTitle => 'Paese delle classifiche';

  @override
  String get chartCountryAuto => 'Automatico (regione del dispositivo)';

  @override
  String get storageWhere => 'Dove tieni la musica';

  @override
  String get storageModeDevice => 'Sul dispositivo';

  @override
  String get storageModeStream => 'In streaming';

  @override
  String get downloadFolder => 'Dove salvare i download';

  @override
  String get downloadFolderDefault => 'Quella di Musica (predefinita)';

  @override
  String get downloadFolderReset => 'Torna alla cartella predefinita';

  @override
  String get downloadMemory => 'Memoria dei download';

  @override
  String get downloadMemoryInternal => 'Memoria interna';

  @override
  String downloadMemorySd(String name) {
    return 'Scheda SD ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'Scheda SD non inserita ($name)';
  }

  @override
  String get downloadMemoryRestart => 'Il cambio vale dal prossimo avvio.';

  @override
  String get downloadMemorySdLegacy =>
      'Sulla scheda SD in questa versione di Android i file stanno nella cartella dell’app e spariscono se la disinstalli.';

  @override
  String get onboardingStorageSdHint =>
      'Salva i download e la cache sulla scheda SD.';

  @override
  String get onboardingStorageTitle => 'Dove tieni la musica?';

  @override
  String get onboardingStorageBody =>
      'Puoi tenere i brani come file sul telefono o salvarli e ascoltarli in streaming. Si cambia quando vuoi nelle impostazioni.';

  @override
  String onboardingStorageFree(String size) {
    return 'Spazio libero: $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '«Aggiungi» scarica il file: resta sul dispositivo e suona anche senza rete.';

  @override
  String get onboardingStorageStreamHint =>
      '«Aggiungi» salva il brano nella libreria senza file: si ascolta in streaming e occupa poco spazio.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani su $total disponibili',
      one: '1 brano su $total disponibile',
    );
    return 'Senza rete: $_temp0';
  }

  @override
  String get addToLibrary => 'Aggiungi alla libreria';

  @override
  String get ytDownloadOnDevice => 'Scarica sul dispositivo';

  @override
  String get libraryFilterLabel => 'Filtro della libreria';

  @override
  String get libraryAddFailed =>
      'Non sono riuscito ad aggiungere il brano alla libreria';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added aggiunti alla libreria, $failed non riusciti';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani aggiunti alla libreria',
      one: '1 brano aggiunto alla libreria',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added aggiunti alla libreria, $skipped già presenti o in corso';
  }

  @override
  String get noStreamedTracks =>
      'Nessun brano in streaming. Usa «Aggiungi alla libreria» su un brano online.';

  @override
  String get autoBackup => 'Backup automatico';

  @override
  String get autoBackupHint =>
      'Una volta a settimana salva un backup nella cartella che scegli, tenendo gli ultimi 3.';

  @override
  String get autoBackupFolder => 'Cartella del backup';

  @override
  String get autoBackupNever => 'mai';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, ultimo: $last';
  }

  @override
  String get logBackup => 'Backup automatico';

  @override
  String get logBackupSub => 'Salvato nella cartella scelta.';

  @override
  String get autoBackupHintAndroid =>
      'I backup vanno in Documenti/FreeKmusic: copiali altrove per tenerli al sicuro.';

  @override
  String get logBackupFailed => 'Backup automatico non riuscito';

  @override
  String get qualityDownload => 'Qualità dei download';

  @override
  String get qualityStream => 'Qualità streaming';

  @override
  String get qualityHigh => 'Alta';

  @override
  String get qualityMedium => 'Media (~128 kbps)';

  @override
  String get qualityLow => 'Bassa (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Libera spazio';

  @override
  String get freeSpaceIntro =>
      'Questi brani diventano in streaming: il file si elimina, restano preferiti, playlist e ascolti.';

  @override
  String get freeSpaceStale => 'Non ascoltati da 90 giorni';

  @override
  String get freeSpaceOthers => 'Altri download';

  @override
  String freeSpaceAll(int n, String size) {
    return 'Tutti i download ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return 'Libera $size';
  }

  @override
  String get freeSpaceEmpty => 'Nessun download da liberare.';

  @override
  String get freeSpaceBusy =>
      'Una scansione è in corso: riprova quando finisce.';

  @override
  String get freeSpaceConfirmTitle => 'Liberare lo spazio?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani diventano in streaming e i loro file vengono eliminati.',
      one: '1 brano diventa in streaming e il suo file viene eliminato.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani liberati',
      one: '1 brano liberato',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani non sono stati liberati: i file sono rimasti dove sono.',
      one: '1 brano non è stato liberato: il file è rimasto dov’è.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani in download',
      one: '1 brano in download',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Già tutti offline';

  @override
  String logVanishedReplaced(String name) {
    return 'Brano sostituito: $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Brano non più disponibile: $name';
  }

  @override
  String get karaoke => 'Karaoke';

  @override
  String get karaokeVoice => 'Voce';

  @override
  String karaokePercent(int percent) {
    return '$percent %';
  }

  @override
  String karaokePill(int percent) {
    return 'Voce $percent %';
  }

  @override
  String get karaokeBypassed => 'Spento su episodi e radio';

  @override
  String get karaokeHighQualityNote =>
      'Separazione sul telefono, circa 1–2 minuti.';

  @override
  String get karaokeHighQualityModel => 'Scarico il modello';

  @override
  String get karaokeHighQualitySeparating => 'Separazione sul telefono';

  @override
  String get karaokeHighQualityWaiting =>
      'In attesa che il brano sia scaricato';

  @override
  String get karaokeHighQualityFailed =>
      'Separazione non riuscita: resta l’originale.';

  @override
  String get showKaraoke => 'Mostra il karaoke';

  @override
  String get showKaraokeHint => 'Il pulsante del microfono nel player';

  @override
  String karaokeCostModel(int mb) {
    return 'Scarica $mb MB la prima volta';
  }

  @override
  String get karaokeCostTrack => 'Il brano va scaricato per intero';

  @override
  String get karaokeStart => 'Avvia';

  @override
  String get karaokeRetry => 'Riprova';

  @override
  String get grantPermission => 'Concedi';

  @override
  String get audioPermissionBanner =>
      'Senza il permesso di leggere l’audio, FreeKmusic non vede la tua musica.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani non riproducibili',
      one: '1 brano non riproducibile',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder => 'Karaoke acceso da 20 minuti senza usarlo';

  @override
  String get karaokeTurnOff => 'Spegni';

  @override
  String get instrumentalTrack => 'Brano strumentale';

  @override
  String get backupContents =>
      'Il backup contiene: libreria, copertine, playlist (anche intelligenti) e preferiti, ascolti, testi, radio, podcast, artisti seguiti, impostazioni e temi. La musica non c’è.';

  @override
  String get backupExportPlaylists => 'Esporta playlist';

  @override
  String get backupExportPlaylistsHint =>
      'Un file per playlist, per usarle altrove.';

  @override
  String get backupImportPlaylists => 'Importa playlist';

  @override
  String get backupImportPlaylistsHint => 'Da un file di playlist (CSV).';

  @override
  String get restoreRestarting =>
      'Pronto: l’app si riavvia per completare il ripristino.';

  @override
  String get restoreSearchOnline => 'Cerca online';

  @override
  String get restoreListCopied => 'Elenco copiato negli appunti';

  @override
  String get deselectAll => 'Deseleziona tutto';

  @override
  String get downloadBarDone => 'Scaricato';

  @override
  String downloadBarProgress(int percent) {
    return 'Scarico… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Scarica anche i file';

  @override
  String get csvImportDownloadTooHint =>
      'Di norma i brani si salvano in streaming, senza file. Accesa, li scarica anche sul dispositivo.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'I brani che scarichi vanno nella cartella FreeKmusic, dentro la cartella che scegli qui.';

  @override
  String get albumMissingTitle => 'Altri brani dell’album';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani in streaming',
      one: '1 brano in streaming',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani',
      one: '1 brano',
    );
    return 'Stai usando i dati mobili. $_temp0, circa $mb MB: scaricare?';
  }

  @override
  String get modelsTitle => 'Traduzioni e dizionari scaricati';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count installati, $size',
      one: '1 installato, $size',
      zero: 'Nessuno installato',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Spazio occupato: $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Installato, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'Non installato, circa $size';
  }

  @override
  String get modelsDownloading => 'In scaricamento…';

  @override
  String get modelsQueued => 'In coda';

  @override
  String get modelsOffline => 'Serve la connessione per scaricare i modelli.';

  @override
  String get modelsLoadFailed => 'Impossibile leggere i modelli.';

  @override
  String get modelsCancelled =>
      'Annullato. Il download già partito di una lingua non si può fermare.';

  @override
  String modelsDeleteOne(String name) {
    return 'Elimina $name';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Scarica selezionati ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Elimina selezionati ($count)';
  }

  @override
  String get modelsDownloadTitle => 'Scaricare i modelli selezionati?';

  @override
  String modelsDownloadBody(String size) {
    return 'Si scaricano circa $size.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'Stai usando i dati mobili. Si scaricano circa $size: continuare?';
  }

  @override
  String get modelsDeleteTitle => 'Eliminare i modelli selezionati?';

  @override
  String modelsDeleteBody(String size) {
    return 'Si liberano circa $size. Si possono scaricare di nuovo da qui.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Download non riuscito: $name. Controlla la connessione e riprova.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'Impossibile eliminare: $name. Riprova.';
  }

  @override
  String get syncNow => 'Sincronizza ora';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist rimosse',
      one: '1 playlist rimossa',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count preferiti aggiunti',
      one: '1 preferito aggiunto',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count preferiti rimossi',
      one: '1 preferito rimosso',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani salvati',
      one: '1 brano salvato',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi dai salvati',
      one: '1 brano rimosso dai salvati',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuori aggiunti',
      one: '1 cuore aggiunto',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuori rimossi',
      one: '1 cuore rimosso',
    );
    return '$_temp0';
  }

  @override
  String syncTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count testi',
      one: '1 testo',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti',
      one: '1 ascolto',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'In arrivo: $items';
  }

  @override
  String get syncSettingsTitle =>
      'Impostazioni diverse (scegli quali applicare)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'qui: $local, lì: $remote';
  }

  @override
  String get syncOn => 'attivo';

  @override
  String get syncOff => 'disattivo';

  @override
  String get syncSettingUndo => 'Dopo un’azione mostra «Annulla»';

  @override
  String get syncSettingSortDirection => 'Direzione dell’ordinamento';

  @override
  String get syncSettingShuffleEvery =>
      'Casuale+: un suggerito ogni quanti brani';

  @override
  String get syncSettingCrossfade => 'Durata della dissolvenza';

  @override
  String get syncRemovalNote =>
      'Alcuni elementi verranno rimossi dalla libreria di questo dispositivo. I file non vengono mai eliminati.';

  @override
  String syncApplyRemoving(int count) {
    return 'Applica e rimuovi $count';
  }

  @override
  String get syncNotMineNote =>
      'Arrivano solo le playlist. Se ti aspettavi altro, segna questo dispositivo come tuo anche sull’altro.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sincronizzati: $count elementi',
      one: 'Sincronizzato: 1 elemento',
      zero: 'Niente da sincronizzare',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return 'È arrivata la $version';
  }

  @override
  String updateFrom(String version) {
    return 'dalla $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Aggiorna ($size MB)';
  }

  @override
  String get updateSelfHint =>
      'L’app si chiude, si aggiorna e si riapre. I tuoi dati restano.';

  @override
  String get updateBrowserHint =>
      'Si apre il browser per scaricare il file. I tuoi dati restano.';

  @override
  String get updateKeepListening => 'Puoi continuare ad ascoltare.';

  @override
  String get updateHighlight => 'In evidenza';

  @override
  String get updateAlsoHere => 'Anche in questa versione';

  @override
  String updateFixes(int count) {
    return 'Correzioni ($count)';
  }

  @override
  String get updateFixesGeneric => 'Correzioni e miglioramenti';

  @override
  String get updateAllChanges => 'Tutte le modifiche su GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Aggiornata alla $version';
  }

  @override
  String get whatsNewSafe =>
      'La libreria, le playlist e le impostazioni sono dove le avevi lasciate.';

  @override
  String get whatsNewStart => 'Fine';

  @override
  String get whatsNewTile => 'Novità della versione';

  @override
  String get updateNews => 'Novità';

  @override
  String get updateNew => 'nuova';

  @override
  String get shareKindTrack => 'Brano';

  @override
  String get shareUntitled => 'Senza titolo';

  @override
  String get libraryHistorySub => 'Ultimi ascolti';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count generi',
      one: '1 genere',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file sono fuori dalle cartelle della libreria',
      one: 'Il file è fuori dalle cartelle della libreria',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Aggiungi alla libreria';

  @override
  String get openPortalFile =>
      'Il file è fuori dalle cartelle che l’app può leggere: aggiungi la sua cartella dalla Libreria';

  @override
  String get flatpakDataTitle => 'Dati di una versione precedente?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'Questa app Flatpak usa una cartella dati sua, vuota. Se prima usavi AppImage o deb, la tua libreria è in $oldDir. Per portarla qui chiudi l’app, incolla in un terminale (fuori dal Flatpak) questo comando e poi riapri l’app: i dati e le impostazioni finiranno in $newDir. L’app non copia nulla da sola.';
  }

  @override
  String get flatpakDataCopy => 'Copia comando';

  @override
  String get updateFlatpakHint =>
      'Scarico il file; poi chiudi l’app e incolla il comando in un terminale.';

  @override
  String tableSortBy(String column) {
    return 'Ordina per $column';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, in ordine crescente';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, in ordine decrescente';
  }

  @override
  String get tableNumberColumn => 'Numero';

  @override
  String get viewDensity => 'Densità della griglia';

  @override
  String get densitySmall => 'piccola';

  @override
  String get densityMedium => 'media';

  @override
  String get densityLarge => 'grande';

  @override
  String get settingsPageShortcuts => 'Scorciatoie';

  @override
  String get shortcutGroupPlayback => 'Riproduzione';

  @override
  String get shortcutGroupNavigation => 'Navigazione';

  @override
  String get shortcutGroupSearch => 'Cerca';

  @override
  String get shortcutGroupApp => 'Applicazione';

  @override
  String get shortcutPlayPause => 'Riproduci o metti in pausa';

  @override
  String get shortcutPrevious => 'Brano precedente';

  @override
  String get shortcutNext => 'Brano successivo';

  @override
  String get shortcutVolumeDown => 'Volume più basso';

  @override
  String get shortcutVolumeUp => 'Volume più alto';

  @override
  String get shortcutBack => 'Indietro';

  @override
  String get shortcutForward => 'Avanti';

  @override
  String get shortcutReload => 'Ricarica la pagina';

  @override
  String get shortcutSettings => 'Apri le impostazioni';

  @override
  String get shortcutSearch => 'Vai a Cerca';

  @override
  String get shortcutPasteLink => 'Cerca e incolla un link';

  @override
  String get shortcutShowList => 'Mostra l’elenco delle scorciatoie';

  @override
  String get shortcutQuit => 'Chiudi FreeKmusic';

  @override
  String get shortcutKeySpace => 'Spazio';

  @override
  String get trayPlayPause => 'Riproduci/Pausa';

  @override
  String get trayNext => 'Successivo';

  @override
  String get trayShowHide => 'Mostra/Nascondi';

  @override
  String get trayQuit => 'Esci';

  @override
  String get closeToTray => 'Chiudendo la finestra la musica continua';

  @override
  String get closeToTrayHint =>
      'Chiudere la finestra lascia la musica in sottofondo, con il menu nella barra di sistema. Spento su Linux: GNOME mostra la barra solo con l’estensione AppIndicator.';

  @override
  String get closeToTrayUnavailable =>
      'Questo desktop non ha una barra di sistema: la finestra si chiude sempre.';

  @override
  String get dropHint => 'Rilascia per ascoltare';

  @override
  String get dropRejected => 'Trascina solo file audio, non cartelle';

  @override
  String get playlistSearchOrCreate => 'Cerca o crea una playlist';

  @override
  String playlistCreateNamed(String name) {
    return 'Crea «$name»';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aggiungi a $n playlist',
      one: 'Aggiungi a 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Già presente';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aggiunto a $n playlist',
      one: 'Aggiunto a 1 playlist',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'Nessuna playlist chiamata «$name»';
  }

  @override
  String get playlistAddFailed =>
      'Non sono riuscito ad aggiungere i brani a una playlist';

  @override
  String get smartMixSwitch => 'Aggiungi brani simili che non hai';

  @override
  String get offerNothingToSend => 'Nessuno di questi brani si può inviare';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Inviati $sent brani',
      one: 'Inviato 1 brano',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n file mancanti',
      one: '1 file mancante',
    );
    return '$_temp0 su $total a $name: $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Inviati $sent brani',
      one: 'Inviato 1 brano',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n streaming non YouTube, non inviabili',
      one: '1 streaming non YouTube, non inviabile',
    );
    return '$_temp0 su $total a $name: $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Inviati $sent brani',
      one: 'Inviato 1 brano',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non disponibili su questo dispositivo',
      one: '1 non disponibile su questo dispositivo',
    );
    return '$_temp0 su $total a $name: $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Inviati $sent brani',
      one: 'Inviato 1 brano',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non si possono inviare',
      one: '1 non si può inviare',
    );
    return '$_temp0 su $total a $name: $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'Playlist «$name»';
  }

  @override
  String continueOn(String name) {
    return 'Continua su $name';
  }

  @override
  String continueFrom(String name) {
    return 'Continua qui da $name';
  }

  @override
  String get continueUnreachable => 'Non raggiungibile';

  @override
  String get continueOutdated => 'Aggiorna l’app per continuare qui';

  @override
  String get continueJamNote => 'Esci dalla Jam per continuare altrove';

  @override
  String continueListeningOn(String name) {
    return 'In ascolto su $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'In ascolto su $name: Continua qui';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Continua qui: $track';
  }

  @override
  String continueArrived(String name) {
    return 'Continua da $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani saltati',
      one: '1 brano saltato',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'Continua da $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Continua su $name: fatto';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name non è raggiungibile';
  }

  @override
  String continueFailRefused(String name) {
    return '$name non ha accettato';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name non ha risposto in tempo';
  }

  @override
  String get continueFailBusy => 'Un passaggio è già in corso';

  @override
  String continueFailOutdated(String name) {
    return 'Aggiorna l’app su $name per continuare';
  }

  @override
  String get continueFailNothing => 'Non c’è niente in riproduzione';

  @override
  String continueSharingWith(String name) {
    return 'Condivido brani con $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return 'Su $name sta suonando $track';
  }

  @override
  String get continueSuggestionAction => 'Continua qui';

  @override
  String get continueSuggestionDismiss => 'Non ora';

  @override
  String get continueSuggestSetting => 'Suggerisci di continuare qui';

  @override
  String get continueSuggestSettingHint =>
      'Mostra un avviso quando un altro tuo dispositivo sta suonando';

  @override
  String get playlistDeleted => 'Playlist eliminata';

  @override
  String get podcastDeleteFileTitle => 'Eliminare il file?';

  @override
  String get podcastDeleteFileBody => 'Potrai riscaricarla.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare $count file?',
      one: 'Eliminare 1 file?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody => 'Potrai riscaricarle.';

  @override
  String get podcastDeleteFiles => 'Elimina i file';

  @override
  String get podcastMarkHeardMany => 'Segna come ascoltati';

  @override
  String get podcastMarkNotHeardMany => 'Segna come non ascoltati';

  @override
  String get podcastStateStarted => 'Iniziato';

  @override
  String get podcastStateNotDownloaded => 'Non scaricato';

  @override
  String get podcastNoDescription => 'Nessuna descrizione.';

  @override
  String get podcastFilterUnplayed => 'Non ascoltati';

  @override
  String get podcastFilterDownloaded => 'Scaricati';

  @override
  String get podcastFilterStarted => 'Iniziati';

  @override
  String get podcastEpisodeSearchHint => 'Cerca negli episodi';

  @override
  String get podcastOrderNewest => 'Mostra prima i più recenti';

  @override
  String get podcastOrderOldest => 'Mostra prima i più vecchi';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non eliminati',
      one: '1 file non eliminato',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'Operazione non riuscita su alcuni episodi';

  @override
  String get offlineAutoTitle => 'Scarica da solo i brani delle liste';

  @override
  String get offlineAutoSub =>
      'Scarica da solo i brani delle liste scelte, senza dati mobili';

  @override
  String get offlineBatteryNotice => 'Scaricare in automatico consuma batteria';

  @override
  String get offlineListFavorites => 'Preferiti';

  @override
  String get offlineListDaylist => 'Daylist del momento';

  @override
  String get offlineListRecent => 'Ultimi 50 ascoltati';

  @override
  String get offlineCapTitle => 'Spazio per l’Offline';

  @override
  String offlineRowTitle(String size) {
    return 'Offline: $size';
  }

  @override
  String get offlineCleared => 'Area Offline svuotata';

  @override
  String get offlineDownloadNow => 'Scarica ora';

  @override
  String get offlineMeteredAsk =>
      'Stai usando dati mobili. Scaricare ora comunque?';

  @override
  String get offlineSection => 'Offline';

  @override
  String offlineProgress(int done, int total) {
    return '$done di $total brani';
  }

  @override
  String get offlineClearFailed => 'Impossibile svuotare l’area Offline';

  @override
  String get offlineClearAsk =>
      'Svuotare l’area Offline? I brani torneranno in streaming.';

  @override
  String get offlineNoNetwork =>
      'Nessuna connessione: impossibile scaricare ora';

  @override
  String get resumeSection => 'Riparti quando collego le cuffie';

  @override
  String get resumeHint =>
      'La coda riparte da dove era quando si collega il dispositivo scelto';

  @override
  String get resumeNoDevices =>
      'Nessun dispositivo Bluetooth abbinato: abbinane uno dalle impostazioni di Android';

  @override
  String get resumePermission =>
      'Serve il permesso Bluetooth per vedere i dispositivi';

  @override
  String get resumePermissionDenied =>
      'Permesso negato: abilitalo dalle impostazioni dell’app';

  @override
  String get resumeReadFailed => 'Impossibile leggere i dispositivi Bluetooth';

  @override
  String get resumeAuto => 'Riprendi da solo';

  @override
  String get resumeAutoHint =>
      'Android chiede una conferma per ogni dispositivo, una volta sola';

  @override
  String resumeDevice(String name) {
    return 'Riprendi con $name';
  }

  @override
  String get betterMenu => 'Cerca una versione migliore';

  @override
  String get betterTitle => 'Versione migliore';

  @override
  String get betterSearching => 'Cerco online…';

  @override
  String get betterDownloading => 'Scarico la versione trovata…';

  @override
  String get betterNotFound =>
      'Online non c’è una versione migliore di questa.';

  @override
  String get betterNow => 'Ora';

  @override
  String get betterFound => 'Trovata online';

  @override
  String get betterQuality => 'Qualità';

  @override
  String get betterDuration => 'Durata';

  @override
  String get betterFormat => 'Formato';

  @override
  String get betterListenNow => 'Ascolta il file attuale';

  @override
  String get betterListenFound => 'Ascolta la versione trovata';

  @override
  String betterTruncated(int seconds) {
    return 'Il file che hai finisce $seconds s prima della versione trovata: è troncato.';
  }

  @override
  String get betterTrashNote =>
      'Il vecchio file va nel Cestino dell’app per 30 giorni: puoi ripristinarlo da lì. Playlist, ascolti, preferito e testi restano al brano. I tag si scrivono nel nuovo file solo se la scrittura dei tag è accesa.';

  @override
  String get betterListenFirst =>
      'Ascolta la versione trovata prima di sostituire.';

  @override
  String get betterReplace => 'Sostituisci';

  @override
  String get betterDiscard => 'Scarta';

  @override
  String get betterReplaced =>
      'File sostituito. Il vecchio è nel Cestino dell’app.';

  @override
  String get betterErrNetwork =>
      'Rete o download non riusciti: il brano è rimasto com’è.';

  @override
  String get betterErrDeleteRefused =>
      'Il sistema ha rifiutato l’eliminazione del vecchio file: il brano è rimasto com’è.';

  @override
  String get betterErrIo => 'Errore sul file: il brano è rimasto com’è.';

  @override
  String get trashTitle => 'Cestino dell’app';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file, restano 30 giorni',
      one: '1 file, restano 30 giorni',
      zero: 'Vuoto',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'Il Cestino è vuoto.';

  @override
  String get trashRestore => 'Ripristina';

  @override
  String trashRestoreLabel(String title) {
    return 'Ripristina $title';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Scade tra $days giorni',
      one: 'Scade tra 1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'File ripristinato.';

  @override
  String get trashRestoreFailed => 'Ripristino non riuscito. Riprova.';

  @override
  String get healthBetterVersion => 'Versione migliore';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anni fa',
      one: '1 anno fa',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Scaricato qui';

  @override
  String get smartFlagStreamOnly => 'Solo in streaming';

  @override
  String get smartFlagOffline => 'Disponibile offline';

  @override
  String get smartFieldDevice => 'Presente su';

  @override
  String smartDeviceUpdated(String date) {
    return 'aggiornato il $date';
  }

  @override
  String get smartDeviceNeverSynced => 'non ancora sincronizzato';

  @override
  String get smartDeviceUnknown => 'dispositivo sconosciuto';

  @override
  String get smartDeviceNone =>
      'Nessun tuo dispositivo: in Impostazioni segna un dispositivo associato come tuo.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Riproduci i brani di $count anni fa',
      one: 'Riproduci i brani di 1 anno fa',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Sposta tutto su un altro dispositivo';

  @override
  String get moveSectionHint =>
      'Sposta tutto su un altro dispositivo, nella stessa rete. Questo resta com’è.';

  @override
  String get moveSend => 'Manda da qui';

  @override
  String get moveSendHint =>
      'Questo è il vecchio: i dati e i file partono da qui.';

  @override
  String get moveReceive => 'Ricevi qui';

  @override
  String get moveReceiveHint =>
      'Questo è il nuovo: aspetta da un altro dispositivo.';

  @override
  String get moveOfferTitle => 'Vieni da un altro dispositivo?';

  @override
  String get moveOfferBody =>
      'Porta qui libreria, playlist, podcast e file audio dal vecchio telefono o dal computer. Basta la stessa rete Wi-Fi.';

  @override
  String get moveOfferNote =>
      'Il vecchio dispositivo non perde nulla. Lo trovi anche dopo in Impostazioni, alla voce Sposta tutto su un altro dispositivo.';

  @override
  String get moveSkip => 'Salta';

  @override
  String get movePhasePair => 'Associa';

  @override
  String get movePhaseCheck => 'Controlla';

  @override
  String get movePhaseCopy => 'Trasferisci';

  @override
  String get movePhaseDone => 'Fatto';

  @override
  String get movePinTitle => 'Scrivi questo PIN sul vecchio';

  @override
  String get movePinBody =>
      'Sul vecchio apri Impostazioni, Backup, Sposta tutto su un altro dispositivo, Manda da qui e scegli questo dispositivo.';

  @override
  String get moveWaitingPin => 'In attesa del vecchio dispositivo';

  @override
  String get movePickTitle => 'Scegli il nuovo dispositivo';

  @override
  String get movePickBody => 'Il PIN lo trovi sul dispositivo che riceve.';

  @override
  String get moveNoPeers => 'Nessun dispositivo trovato sulla stessa rete.';

  @override
  String get moveChecking => 'Controllo i due dispositivi';

  @override
  String get moveAskingOld => 'Rispondi sul vecchio dispositivo';

  @override
  String get moveAskingOldBody =>
      'Sul vecchio compare la domanda «Mandare tutto qui?».';

  @override
  String moveConfirmTitle(String name) {
    return 'Mandare tutto a $name?';
  }

  @override
  String get moveConfirmBody =>
      'Libreria, playlist, podcast e file audio vengono copiati lì. Questo dispositivo resta com’è.';

  @override
  String get moveConfirmSend => 'Manda';

  @override
  String get moveSpaceTitle => 'Spazio non sufficiente';

  @override
  String moveSpaceBody(String needed, String free) {
    return 'Servono $needed, liberi $free. Libera spazio sul nuovo e riprova: nulla è stato copiato.';
  }

  @override
  String get moveExistsTitle => 'Qui ci sono già dei brani';

  @override
  String get moveExistsBody => 'Come li tratto?';

  @override
  String get moveReplace => 'Sostituisci';

  @override
  String get moveReplaceHint =>
      'Il nuovo diventa uguale al vecchio. Quello che c’è adesso viene eliminato e l’app si riavvia.';

  @override
  String get moveMerge => 'Unisci';

  @override
  String get moveMergeHint =>
      'Si aggiunge quello che manca, senza eliminare nulla.';

  @override
  String get moveCopying => 'Sto copiando i file audio';

  @override
  String moveProgress(String done, String total) {
    return '$done di $total';
  }

  @override
  String moveCurrent(String name) {
    return 'Ora: $name';
  }

  @override
  String get moveApplying => 'Metto a posto libreria e dati';

  @override
  String get moveDoneTitle => 'Trasloco finito';

  @override
  String get moveNeedsUpdate => 'Aggiorna l’app per il trasloco';

  @override
  String get moveNeedsUpdateBody =>
      'L’altro dispositivo ha una versione dell’app senza il trasloco. Aggiornala e riprova.';

  @override
  String get moveUpdateThis => 'Aggiorna l’app su questo dispositivo';

  @override
  String get moveUpdateThisBody =>
      'I dati dell’altro dispositivo sono più nuovi di questa app. Aggiorna e riprova.';

  @override
  String get moveDeclined => 'Il vecchio dispositivo ha detto di no.';

  @override
  String get moveRefused => 'Questi due dispositivi non sono associati.';

  @override
  String get moveBusy => 'Un altro trasloco è già in corso.';

  @override
  String get moveFailed => 'Qualcosa è andato storto: riprova.';

  @override
  String get moveUnreachable =>
      'L’altro dispositivo non risponde. Controlla la rete.';

  @override
  String get moveSendWait => 'Aspetto il nuovo';

  @override
  String get moveSendWaitBody =>
      'Sul nuovo avvia il trasloco: qui comparirà la domanda.';

  @override
  String get moveSending => 'Sto mandando la libreria';

  @override
  String get moveSendingBody =>
      'Nessun file o dato di questo dispositivo viene toccato.';

  @override
  String get moveProgressLabel => 'Avanzamento del trasloco';

  @override
  String movePinFrom(String name) {
    return 'Richiesta da $name';
  }

  @override
  String get moveIssuesTitle => 'Non copiati o rinominati';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get moveReasonRenamedExists => 'rinominato: il nome esisteva già';

  @override
  String get moveReasonRenamedRefused =>
      'rinominato: il file system rifiutava il nome';

  @override
  String get moveReasonUnreadable => 'non letto dal vecchio dispositivo';

  @override
  String get moveReasonHashMismatch =>
      'contenuto diverso dopo il trasferimento';

  @override
  String get moveReasonNoSpace => 'spazio esaurito';

  @override
  String get moveReasonWriteFailed => 'scrittura non riuscita';

  @override
  String get moveReasonCancelled => 'annullato';

  @override
  String get moveSendEnded => 'Il trasloco è finito';

  @override
  String get moveSendEndedBody =>
      'Il nuovo dispositivo ha chiuso il trasloco (finito o annullato). Puoi chiudere questa pagina.';

  @override
  String get moveKeepTitle => 'Trasloco in corso';

  @override
  String get moveKeepText => 'FreeKmusic sta spostando la libreria.';

  @override
  String get moveKeepStop => 'Ferma';

  @override
  String get moveStageData => 'Dati';

  @override
  String get moveStageFiles => 'File';

  @override
  String moveFilesCount(String done, String total) {
    return '$done di $total file';
  }

  @override
  String get moveEtaLabel => 'Tempo stimato';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'circa $minutes minuti',
      one: 'circa 1 minuto',
      zero: 'meno di un minuto',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'Puoi spegnere lo schermo: se la rete cade, riprende da dove era.';

  @override
  String moveAnnounce(int percent) {
    return 'Trasloco: $percent%';
  }

  @override
  String get moveLiteTitle => 'Versione lite';

  @override
  String get moveLiteBody =>
      'I brani in streaming non suoneranno su questa versione.';

  @override
  String get moveLiteContinue => 'Continua';

  @override
  String get moveResumeTitle => 'Riprendere il trasloco?';

  @override
  String moveResumeBody(String name) {
    return 'Il trasloco da $name si era interrotto. I file già copiati e controllati non si copiano di nuovo.';
  }

  @override
  String get moveResume => 'Riprendi';

  @override
  String get moveRestart => 'Ricomincia da capo';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String moveSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String moveSumCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file copiati',
      one: '1 file copiato',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file saltati',
      one: '1 file saltato',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'Sull’altro dispositivo apri «Manda da qui»: aspetto che sia pronto.';

  @override
  String get moveStoppedByOld =>
      'L’altro dispositivo ha fermato il trasloco. Quello che è già arrivato resta: puoi riprendere più tardi.';

  @override
  String get lcheckTitle => 'Controllo libreria';

  @override
  String get lcheckInOrder => 'Brani in ordine';

  @override
  String lcheckOutOf(String total) {
    return 'di $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani hanno',
      one: '1 brano ha',
    );
    return '$_temp0 almeno un problema. Un brano può stare in più sezioni.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder brani in ordine su $total';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count controlli, una regola ciascuno',
      one: '1 controllo, una regola',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Niente trovato online';

  @override
  String get lcheckNothingFoundSub => 'La ricerca online non ha dato dati';

  @override
  String get lcheckNothingFoundRule =>
      'Regola: la ricerca online non ha trovato nulla e non hai scelto «Va bene così».';

  @override
  String get lcheckNothingFoundEmpty => 'Nessun brano senza risultati online.';

  @override
  String get lcheckMissingTagsTitle => 'Senza dati';

  @override
  String get lcheckMissingTagsSub =>
      'Artista, album, anno o genere mancanti nei tag';

  @override
  String get lcheckMissingTagsRule =>
      'Regola: nei tag manca l’artista, l’album, l’anno o il genere.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Tutti i brani hanno artista, album, anno e genere.';

  @override
  String get lcheckNoCoverTitle => 'Senza copertina';

  @override
  String get lcheckNoCoverSub => 'Nessuna immagine nel file né nella cartella';

  @override
  String get lcheckNoCoverRule => 'Regola: il brano non ha una copertina.';

  @override
  String get lcheckNoCoverEmpty => 'Tutti i brani hanno una copertina.';

  @override
  String get lcheckNoLyricsTitle => 'Senza testo';

  @override
  String get lcheckNoLyricsSub => 'Né sincronizzato né semplice';

  @override
  String get lcheckNoLyricsRule =>
      'Regola: il brano non ha né testo sincronizzato né testo semplice.';

  @override
  String get lcheckNoLyricsEmpty => 'Tutti i brani hanno un testo.';

  @override
  String get lcheckMissingTitle => 'Non trovati';

  @override
  String get lcheckMissingSub => 'File non più presente sul dispositivo';

  @override
  String get lcheckMissingRule =>
      'Regola: il file non è più nel percorso salvato. Il brano resta nelle playlist finché non lo rimuovi.';

  @override
  String get lcheckMissingEmpty => 'Tutti i file sono al loro posto.';

  @override
  String get lcheckDuplicatesTitle => 'Duplicati';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gruppi',
      one: '1 gruppo',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Regola: stessa registrazione, durata entro 3 s. I gruppi segnati «Non sono duplicati» non si contano.';

  @override
  String get lcheckDuplicatesEmpty => 'Nessun duplicato da unire.';

  @override
  String get lcheckBrokenTitle => 'File rotti';

  @override
  String get lcheckBrokenSub => 'Non si aprono o sono danneggiati';

  @override
  String get lcheckBrokenRule =>
      'Regola: il file c’è ma non ha una durata leggibile o è vuoto.';

  @override
  String get lcheckBrokenEmpty => 'Nessun file rotto.';

  @override
  String get lcheckLowQualityTitle => 'Bassa qualità';

  @override
  String get lcheckLowQualitySub => 'Sotto i 128 kbps';

  @override
  String get lcheckLowQualityRule =>
      'Regola: formato con perdita sotto i 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'Nessun brano sotto i 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'Non più disponibili online';

  @override
  String get lcheckUnavailableSub => 'Brano rimosso dal catalogo online';

  @override
  String get lcheckUnavailableRule =>
      'Regola: il brano salvato da YouTube non si apre più online.';

  @override
  String get lcheckUnavailableEmpty =>
      'Tutti i brani salvati sono ancora online.';

  @override
  String get lcheckSearch => 'Cerca';

  @override
  String lcheckSearchAll(int count) {
    return 'Cerca tutti ($count)';
  }

  @override
  String get lcheckRetry => 'Riprova';

  @override
  String get lcheckRelocate => 'Ritrova';

  @override
  String get lcheckHide => 'Nascondi';

  @override
  String get lcheckDismiss => 'Va bene così';

  @override
  String get lcheckIgnoreAll => 'Ignora…';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorare $count brani?',
      one: 'Ignorare 1 brano?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'I brani escono da questa sezione. Quelli nascosti si ritrovano in «Brani nascosti».';

  @override
  String lcheckShowMore(int count) {
    return 'Mostra altri $count';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Rimuovi dalla libreria ($count)';
  }

  @override
  String get lcheckRemoveNote =>
      'Si chiede conferma: il file non viene toccato.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rimuovere $count brani dalla libreria?',
      one: 'Rimuovere 1 brano dalla libreria?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'I file non ci sono più. Perdi preferiti e playlist di questi brani.';

  @override
  String get lcheckRemoveBodyStreams =>
      'Restano nelle playlist e nella cronologia; escono solo dalla libreria.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani rimossi dalla libreria',
      one: '1 brano rimosso dalla libreria',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani nascosti',
      one: '1 brano nascosto',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani ignorati',
      one: '1 brano ignorato',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Elimina anche i file ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copie nascoste',
      one: '1 copia nascosta',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Scansione avviata: i file spostati nelle cartelle della libreria tornano da soli.';

  @override
  String get lcheckCheckNow => 'Controlla ora';

  @override
  String get lcheckNotChecked => 'Non controllata.';

  @override
  String get lcheckNotCheckedBody =>
      'Il controllo usa la rete e non parte da solo: nessun conteggio finché non lo avvii.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done di $total';
  }

  @override
  String get lcheckPartial =>
      'Controllo interrotto: YouTube ha chiesto di rallentare. Il risultato è parziale.';

  @override
  String get lcheckRecheck => 'Ricontrolla';

  @override
  String lcheckCheckedOn(int count) {
    return 'Controllo fatto su $count brani.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Impronta $fingerprint, associato il $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Rimuovi i vecchi «$name» ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vecchi dispositivi',
      one: '1 vecchio dispositivo',
    );
    return 'Rimuovere $_temp0 «$name»?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Resta solo il più recente (associato il $date). Per inviare di nuovo agli altri senza PIN dovrete associarvi ancora.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivi segnati come «miei» restano',
      one: '1 dispositivo segnato come «mio» resta',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return 'Rimuovere il server $broker?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'Esce dalla lista; puoi aggiungerlo di nuovo o ripristinare quelli predefiniti.';

  @override
  String get devicesSyncShort => 'Sincronizza';

  @override
  String get devicesOtherSection => 'Altro';

  @override
  String get devicesSettingsHint =>
      'Invia, Continua qui, Jam, Sincronizza: tutto da lì';

  @override
  String get manualConnectionOn => 'Ricevi dalla rete locale: attivo';

  @override
  String get shareManualIntro =>
      'Serve solo se i dispositivi non si trovano da soli';

  @override
  String get shareOpenDevices => 'Apri Dispositivi';

  @override
  String get shareConnectTitle => 'Prendi da un altro dispositivo';

  @override
  String get shareAddressHelp =>
      'Scrivi quello che vedi sull’altro, in «Collega a mano».';

  @override
  String get sharePinHelp => '6 cifre, cambia a ogni richiesta.';

  @override
  String get shareMineTitle => 'Fatti prendere';

  @override
  String get offlineChoiceHint => 'Scegli come tenere questi brani senza rete';

  @override
  String get offlineForever => 'Per sempre';

  @override
  String get offlineManaged => 'Gestiti da soli';

  @override
  String get offlineNone => 'Non tenere offline';

  @override
  String get offlineAutoAsk =>
      'Accendere «Scarica da solo i brani delle liste»?';

  @override
  String get offlineAutoAskBody =>
      'È spento: i brani gestiti da soli non verranno scaricati finché non lo accendi. Vale per tutte le playlist gestite.';

  @override
  String get offlineAutoAskYes => 'Accendi';

  @override
  String get mobileDataTitle => 'Usa i dati mobili';

  @override
  String get mobileDataOnHint => 'Acceso: tutto può usare i dati mobili.';

  @override
  String get mobileDataOffHint =>
      'Spento: tutto aspetta il Wi-Fi, tranne le eccezioni scelte in «Altre opzioni».';

  @override
  String get mobileDataExceptions => 'Anche con i dati mobili';

  @override
  String get mobileDataPrefetch => 'Pre-carica i brani in coda';

  @override
  String get mobileDataPrefetchHint => 'Fino a 3 brani in anticipo';

  @override
  String get mobileDataEnrich => 'Completa i dati anche con i dati mobili';

  @override
  String get mobileDataEnrichHint => 'Copertine, testi e tag dalla rete';

  @override
  String get mobileDataSuggestions => 'Suggeriti, Casuale+ e Daylist';

  @override
  String get mobileDataSuggestionsHint => 'Proposte che scaricano dalla rete';

  @override
  String get mobileDataReleases => 'Nuove uscite';

  @override
  String get mobileDataReleasesHint => 'Controllo delle uscite degli artisti';

  @override
  String get mobileDataNoteFree =>
      'Attivi solo con «Usa i dati mobili» spento: ogni funzione scelta usa i dati anche fuori dal Wi-Fi.';

  @override
  String get mobileDataWhyWaiting =>
      'Pre-carica, arricchimento, suggeriti e nuove uscite non partono con i dati mobili: aspettano il Wi-Fi.';

  @override
  String get shufflePlusMobileDataHint =>
      'Si regola in Rete e dispositivi, Altre opzioni, Dati mobili: eccezioni';

  @override
  String get offlineManagedOn => 'Gestiti da soli, attivo';

  @override
  String get offlineMenuOn => 'Offline, attivo';

  @override
  String get offlineMenuOff => 'Offline, spento';

  @override
  String get memoryCacheGeneral => 'Cache generale';

  @override
  String get memoryStreamCache => 'Brani in streaming';

  @override
  String get memoryStreamCacheHint => 'Brani ascoltati online';

  @override
  String get memoryCoversHint => 'Si ricreano alla prossima scansione';

  @override
  String get memoryClearGeneralTitle => 'Svuotare la cache generale?';

  @override
  String get memoryClearGeneralBody =>
      'Immagini, ricerche, catalogo online e cache Jam verranno scaricati di nuovo quando servono. Brani, copertine e ascolti restano.';

  @override
  String get memoryClearStreamTitle => 'Svuotare la cache dello streaming?';

  @override
  String get memoryClearStreamBody =>
      'I brani ascoltati online verranno scaricati di nuovo quando li riascolti. Il brano in corso e la coda restano.';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get autoBackupChooseFolder => 'Scegli dove salvarlo';

  @override
  String get rememberedValuesReset =>
      'Rimetti velocità, ritardo e karaoke come all’inizio';

  @override
  String get rememberedValuesHint =>
      'Velocità di riproduzione, latenza della Jam e livello del karaoke tornano al valore iniziale.';

  @override
  String get rememberedValuesDone => 'Valori ripristinati';

  @override
  String searchOnlineRow(String query) {
    return 'Cerca online: $query';
  }

  @override
  String get podcastsBackground => 'Aggiorna i podcast in background';

  @override
  String get podcastsBackgroundHint =>
      'Una volta al giorno, solo con Wi-Fi (o con i dati mobili accesi). Sul computer avvisa dei nuovi episodi.';

  @override
  String get podcastsNewEpisodesTitle => 'Nuovi episodi';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuovi episodi',
      one: '1 nuovo episodio',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Ripetuto: stesso brano della riga sopra';

  @override
  String get newerDatabaseTitle => 'Libreria di una versione più nuova';

  @override
  String get newerDatabaseBody =>
      'I dati di questa app sono stati salvati da una versione più nuova. Per non rovinarli, questa versione non li apre e non li modifica. Reinstalla la versione nuova o ripristina un backup.';

  @override
  String get confirmRemoveFolderHides =>
      'I brani della cartella si nascondono dalla libreria; ascolti e playlist restano; tornano se la aggiungi di nuovo. I file non vengono toccati.';

  @override
  String get databaseErrorTitle => 'La libreria non si è aperta';

  @override
  String get databaseErrorBody =>
      'Si è verificato un errore aprendo i dati dell’app. Riavvia l’app; se l’errore resta, reinstalla la versione più recente o ripristina un backup.';

  @override
  String get settingsNoticeBackup =>
      'Impostazioni ripristinate dalla copia di riserva';

  @override
  String get settingsNoticePlugin =>
      'Impostazioni ripristinate dal file precedente';

  @override
  String get settingsNoticeReset =>
      'Impostazioni azzerate: il file era illeggibile';

  @override
  String get memoryTagCopies => 'Copie dei tag';

  @override
  String get memoryClearTagCopiesTitle => 'Eliminare le copie dei tag?';

  @override
  String get memoryClearTagCopiesBody =>
      'Le copie dei file originali prima di ogni modifica ai tag verranno eliminate: non potrai più ripristinare i tag precedenti. I brani non cambiano.';

  @override
  String get memoryTagCopiesCleared => 'Copie dei tag eliminate';

  @override
  String get moveReasonAlreadyThere =>
      'già presente con lo stesso contenuto: non copiato di nuovo';

  @override
  String get restoreNewerApp =>
      'Questo backup arriva da una versione più recente di FreeKmusic: aggiorna l’app e riprova.';

  @override
  String get memoryBeforeRestore => 'Copia prima del ripristino';

  @override
  String get memoryBeforeRestoreHint =>
      'Il database di prima, tenuto per qualche avvio';

  @override
  String get memoryClearBeforeRestoreTitle =>
      'Eliminare la copia di prima del ripristino?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'Il database com’era prima del ripristino verrà eliminato: non potrai più tornare indietro. I brani non cambiano.';

  @override
  String get memoryBeforeRestoreCleared => 'Copia eliminata';

  @override
  String get jamCommandUnreachable =>
      'Host non raggiungibile: comando non inviato';

  @override
  String get jamCommandRefused => 'La Jam ha rifiutato il comando';

  @override
  String get continueNotRestored =>
      'Non sono riuscito a rimettere la coda di prima';

  @override
  String get settingsNotSaved =>
      'Non riesco a salvare le impostazioni: le ultime modifiche potrebbero andare perse al riavvio';

  @override
  String get podcastErrOffline =>
      'Non riesco a collegarmi: controlla la connessione a internet.';

  @override
  String get logMixDiffers =>
      'Mix o versione diversa: controlla prima di accettare.';

  @override
  String get smartNoFilterShort => 'Nessun filtro';

  @override
  String get daylistSaveAsPlaylist => 'Salva come playlist';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'I $count brani di adesso, una copia che non cambia più.',
      one: 'Il brano di adesso, una copia che non cambia più.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Playlist «$name» creata';
  }

  @override
  String get daylistSavedOpen => 'Apri';

  @override
  String get daylistSaveFailed => 'Impossibile salvare la playlist. Riprova.';

  @override
  String get daylistRegenerate => 'Rigenera';

  @override
  String highlightsMonthSemantics(String time) {
    return 'Questo mese hai ascoltato $time';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'Questo mese hai ascoltato $time, $delta';
  }

  @override
  String get excludeFromStats => 'Escludi dalle statistiche';

  @override
  String get includeInStats => 'Riammetti nelle statistiche';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani esclusi dalle statistiche',
      one: '1 brano escluso dalle statistiche',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani riammessi nelle statistiche',
      one: '1 brano riammesso nelle statistiche',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Esclusi dalle statistiche ($count)';
  }

  @override
  String get statsReadmit => 'Riammetti';

  @override
  String statsReadmitLabel(String title) {
    return 'Riammetti $title nelle statistiche';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani esclusi o riammessi nelle statistiche',
      one: '1 brano escluso o riammesso nelle statistiche',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Esclusi dalle statistiche';

  @override
  String get statsExcludedHelp =>
      'Questi brani non contano in ascolti, più ascoltati e tempo totale. Restano nella libreria e si possono ascoltare come sempre.';

  @override
  String get statsExcludedEmpty =>
      'Nessun brano escluso. Dal menu ⋮ di un brano puoi escluderlo dalle statistiche.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Classica';

  @override
  String get eqPresetElectronic => 'Elettronica';

  @override
  String get eqPresetHiphop => 'Hip-hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Acustica';

  @override
  String get eqPresetPodcast => 'Voce/Podcast';

  @override
  String get eqPresetBassBoost => 'Bassi potenziati';

  @override
  String get eqUnavailableDesktop =>
      'L’equalizzatore non è disponibile sul computer.';

  @override
  String get shazamNote =>
      'Qui trovi i brani che condividi da Shazam. Non c’è un collegamento automatico: da Shazam tocca Condividi e scegli FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani da controllare',
      one: '1 brano da controllare',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profili',
      one: '1 profilo',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Uniti il $date';
  }

  @override
  String get artistUnknownProfile => 'Profilo sconosciuto';

  @override
  String get smartPreviewTitle => 'Anteprima';

  @override
  String smartPreviewMatches(String cards) {
    return 'Corrisponde a: $cards';
  }

  @override
  String get smartPreviewEmpty => 'Nessun brano corrisponde alle regole.';

  @override
  String get smartPreviewError =>
      'Anteprima non disponibile. Controlla le regole.';

  @override
  String get smartPreviewLoading => 'Caricamento dell’anteprima';

  @override
  String get trimSection => 'Taglio';

  @override
  String get trimStart => 'Inizio';

  @override
  String get trimEnd => 'Fine';

  @override
  String trimHelp(String duration) {
    return 'Formato m:ss. Vuoto = nessun punto. Parte suonata: $duration.';
  }

  @override
  String get trimRestoreWhole => 'Ripristina intero';

  @override
  String get trimErrFormat => 'Scrivi il tempo come m:ss, per esempio 3:50';

  @override
  String get trimErrNegative => 'Il tempo non può essere negativo';

  @override
  String trimErrPastEnd(String duration) {
    return 'Oltre la fine del file ($duration)';
  }

  @override
  String get trimErrTooShort => 'Restano meno di 5 secondi';

  @override
  String get trimErrEpisode => 'Gli episodi non si tagliano';

  @override
  String get trimmedLabel => 'tagliato';

  @override
  String get listenWhole => 'Ascolta intero';

  @override
  String get trimDroppedNotice =>
      'Il file è cambiato: il taglio è stato rimosso.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Formato sconosciuto';

  @override
  String get memoryFormatEmpty => 'Nessun brano in questo formato';

  @override
  String get trimErrNotFound =>
      'Il brano è cambiato o non esiste più: non salvato';

  @override
  String get trimMenuEntry => 'Taglia inizio/fine';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, file intero $duration';
  }

  @override
  String get trimPlayedLabel => 'Durata';

  @override
  String trimStepBack(String field) {
    return '$field: 1 secondo indietro';
  }

  @override
  String trimStepForward(String field) {
    return '$field: 1 secondo avanti';
  }

  @override
  String get trimPreviewStart => 'Ascolta dall’inizio';

  @override
  String get trimPreviewEnd => 'Ascolta la fine';

  @override
  String get trimOpenEditor => 'Apri editor';

  @override
  String get bulkTrimEntry => 'Salta inizio/fine…';

  @override
  String get bulkTrimClear => 'Togli taglio';

  @override
  String get bulkTrimTitle => 'Salta inizio/fine';

  @override
  String get bulkTrimSkipStart => 'Salta i primi (secondi)';

  @override
  String get bulkTrimCutEnd => 'Togli gli ultimi (secondi)';

  @override
  String get bulkTrimNote =>
      'Uguale per tutti. I brani che resterebbero sotto i 5 secondi e gli episodi non si toccano.';

  @override
  String get bulkTrimApply => 'Applica';

  @override
  String get bulkTrimCleared => 'Tagli rimossi';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed tagliati',
      one: '1 tagliato',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped saltati',
      one: '1 saltato',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tagli di brani',
      one: '1 taglio di un brano',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'ascoltati finora';

  @override
  String get highlightsLongestDay => 'Giorno più lungo:';

  @override
  String get shareNoQrNote =>
      'Senza codice QR: l’elenco è troppo lungo per un QR leggibile. Usa il link.';

  @override
  String get sharedPlaylistBar => 'Playlist condivisa';

  @override
  String get sharedTrackBar => 'Brano condiviso';

  @override
  String get sharedViaLink => 'Condivisa con un link';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return '$_temp0, $minutes min';
  }

  @override
  String get sharedLinkingTitle => 'Collego i brani a YouTube Music…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done di $total. Puoi già premere Riproduci.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani non trovati',
      one: '1 brano non trovato',
    );
    return '$_temp0 su YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'Restano nell’elenco: prova a cercarli uno per uno.';

  @override
  String get sharedOfflineTitle => 'Sei offline.';

  @override
  String get sharedOfflineListBody =>
      'L’elenco c’è, ma per ascoltare e salvare serve la rete.';

  @override
  String get sharedOfflineTrackBody =>
      'Titolo e artista ci sono, per ascoltare serve la rete.';

  @override
  String get sharedLiteTitle => 'Questa versione non ascolta da YouTube.';

  @override
  String get sharedLiteListBody =>
      'Vedi l’elenco e puoi copiare il link; per ascoltare serve la versione completa di FreeKmusic.';

  @override
  String get sharedFullVersion => 'Versione completa';

  @override
  String get sharedNotFoundRow => 'non trovato';

  @override
  String get sharedFind => 'Cerca';

  @override
  String sharedFindLabel(String title) {
    return 'Cerca $title';
  }

  @override
  String get sharedUntitledRow => 'Brano di YouTube Music';

  @override
  String get sharedSavedBtn => 'Salvato';

  @override
  String get sharedSavedNoteTitle => 'Nella libreria.';

  @override
  String get sharedSavedNoteBody =>
      'Lo trovi anche offline: restano titolo, artista e copertina.';

  @override
  String get sharedTrackGoneTitle =>
      'Questo brano non è più disponibile su YouTube Music.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'Puoi cercare «$query» nel catalogo.';
  }

  @override
  String get sharedFindCatalog => 'Cerca nel catalogo';

  @override
  String sharedMoreOf(String artist) {
    return 'Altri brani di $artist';
  }

  @override
  String get sharedOpenYtm => 'Apri su YouTube Music';

  @override
  String get sharedOpenWebPage => 'Apri la pagina';

  @override
  String get sharedInLibrary => 'In libreria';

  @override
  String get sharedCheckTitle => 'Alcuni brani non sono stati controllati.';

  @override
  String get sharedCheckBody =>
      'YouTube Music non ha risposto. Riprova tra poco.';

  @override
  String get sharedCheckRow => 'da ricontrollare';

  @override
  String sharedRetryLabel(String title) {
    return 'Riprova $title';
  }

  @override
  String get sharedFileBar => 'File ricevuto';

  @override
  String sharedFileFrom(String folder) {
    return 'File ricevuto da «$folder»';
  }

  @override
  String get sharedImport => 'Importa';

  @override
  String get sharedImportedBtn => 'Importata';

  @override
  String sharedFileNoteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani.',
      one: '1 brano.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sono già nella tua libreria.',
      one: '1 è già nella tua libreria.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Il file porta anche i testi di $_temp0: restano con la playlist.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found brani su $total pronti.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non li ho trovati: puoi cercarli qui sotto.',
      one: 'Uno non l’ho trovato: puoi cercarlo qui sotto.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani',
      one: '1 brano',
    );
    return 'Playlist importata: $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Playlist importata: $found brani su $total';
  }

  @override
  String get sharedFileOpen => 'Apri';

  @override
  String get sharedFileUnreadable => 'Non riesco a leggere questo file';

  @override
  String get sharedFileEmpty => 'Il file non contiene brani';

  @override
  String get translateSaved => 'Traduzione salvata';

  @override
  String get translateAgain => 'Traduci di nuovo';

  @override
  String get panelsLabel => 'Pannelli';

  @override
  String get lyricsEdgeHint => 'Tocca o trascina in su per aprire';

  @override
  String get lyricsSynced => 'Sincronizzato';

  @override
  String get lyricsNotSynced => 'Senza sincronia';

  @override
  String get lyricsNotSyncedNote =>
      'Questo testo non è sincronizzato: scorri tu mentre ascolti.';

  @override
  String get lyricsEmptyTitle => 'Nessun testo per questo brano';

  @override
  String get lyricsEmptyHelp => 'Puoi cercarlo online o scriverlo tu.';

  @override
  String get lyricsSearching => 'Cerco il testo…';

  @override
  String get lyricsSearchingHelp => 'Di solito basta qualche secondo.';

  @override
  String get panelServiceDown => 'Servizio non disponibile';

  @override
  String get lyricsSearchFailedHelp =>
      'Non riesco a cercare il testo adesso. Controlla la connessione e riprova.';

  @override
  String get instrumentalHelp => 'Non c’è nulla da cantare qui.';

  @override
  String get lyricsWriteAnyway => 'Scrivi comunque un testo';

  @override
  String get curiosityNever => 'Curiosità non ancora cercate';

  @override
  String get curiosityNeverHelp =>
      'Cerco una storia sul brano e su chi l’ha scritto.';

  @override
  String get curiositySearching => 'Cerco curiosità…';

  @override
  String get curiosityNone => 'Nessuna curiosità trovata';

  @override
  String get curiosityNoneHelp =>
      'Non ho trovato nulla né sul brano né sull’artista.';

  @override
  String get curiosityFailedHelp =>
      'Non riesco a raggiungere le fonti. Riprova tra poco.';

  @override
  String get searchAgain => 'Cerca ancora';

  @override
  String get creditsLoading => 'Aggiorno i crediti…';

  @override
  String get creditsEmpty => 'Nessun credito per questo brano';

  @override
  String get creditsKeptHelp =>
      'I crediti già salvati restano qui. Riprova quando c’è rete.';

  @override
  String get creditsPeople => 'Persone';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'Seguono';

  @override
  String get queueEmptyHelp => 'Aggiungi brani dalla libreria o da un album.';

  @override
  String get panelRadioEmpty =>
      'La radio in diretta non ha testo, curiosità o crediti.';

  @override
  String get lyricsMoreActions => 'Altro sul testo';

  @override
  String get lyricsMore => 'Altro';

  @override
  String get creditRoleArtist => 'Artista';

  @override
  String get creditsType => 'Tipo';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Contenuto';

  @override
  String get settingsPlayerBars => 'Barre di frequenza';

  @override
  String get settingsPlayerBarsHint =>
      'Nel player, barre attorno alla copertina che seguono la musica';

  @override
  String get memorySpectra => 'Analisi per le barre';

  @override
  String jamOfHost(String name) {
    return 'Jam di $name';
  }

  @override
  String get jamInviteShort => 'Invita';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n persone',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Aggiunto da $name';
  }

  @override
  String get jamStatHere => 'Suona da qui';

  @override
  String jamStatHereAnd(String names) {
    return 'e $names';
  }

  @override
  String get jamStatNotHere => 'Non suona da qui:';

  @override
  String jamStatFrom(String names) {
    return 'il suono esce da $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'ritardo $ms ms';
  }

  @override
  String get jamOutputsShort => 'Uscite';

  @override
  String get jamTrackDetails => 'Dettagli del brano';

  @override
  String get jamShareLink => 'Condividi il link';

  @override
  String get jamEndForAll => 'Termina la Jam per tutti';

  @override
  String get jamWaitingSomeone => 'Aspetti qualcuno?';

  @override
  String get jamAddSongs => 'Aggiungi brani';

  @override
  String get jamMetaLoading => 'Carico le informazioni…';

  @override
  String jamTurnsOrder(String names) {
    return 'A turno: $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'Tocca a $name';
  }

  @override
  String get jamShuffleTogether => 'Casuale: spento in «Coda insieme»';

  @override
  String get jamTogetherModesNote =>
      '«Coda insieme»: i turni seguono l’ordine, quindi il casuale è spento e «Ripeti» vale solo per un brano.';

  @override
  String get jamHostTooOld =>
      'Chi ospita ha un’app più vecchia: tasto nascosto';

  @override
  String get jamSleepNote => 'Si ferma solo il tuo telefono.';

  @override
  String jamHeartFileOf(String name) {
    return 'file di $name';
  }

  @override
  String get bgMesh => '3-4 colori';

  @override
  String get bgBlobs => 'Macchie sfumate';

  @override
  String get bgWaves => 'Onde';

  @override
  String get bgCover => 'Dalla copertina';

  @override
  String get bgStyle => 'Stile';

  @override
  String get bgMeshA => 'Morbido';

  @override
  String get bgMeshB => 'A fasce';

  @override
  String get bgBlobsA => 'Nuvole';

  @override
  String get bgBlobsB => 'Gocce';

  @override
  String get bgWavesA => 'Strati';

  @override
  String get bgWavesB => 'Linee di livello';

  @override
  String get bgCoverA => 'Colori sfumati';

  @override
  String get bgCoverB => 'Copertina sfocata';

  @override
  String bgColors(int count) {
    return 'Colori ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Colore $n';
  }

  @override
  String get bgAddColor => 'Aggiungi un colore';

  @override
  String get bgRemoveColor => 'Togli un colore';

  @override
  String get bgPresetSunset => 'Tramonto';

  @override
  String get bgPresetLagoon => 'Laguna';

  @override
  String get bgPresetForest => 'Bosco';

  @override
  String get bgPresetRaspberry => 'Lampone';

  @override
  String get bgPresetPaper => 'Carta';

  @override
  String get bgPresetEmber => 'Brace';

  @override
  String get bgCoverColors =>
      'Presi dalla copertina del brano in riproduzione: cambiano con il brano.';

  @override
  String get bgIntensity => 'Intensità';

  @override
  String get bgAnimated => 'Sfondo animato';

  @override
  String get bgAnimatedHint => 'Si ferma con le animazioni ridotte';

  @override
  String get themeColorAdapted => 'adattato per la leggibilità';

  @override
  String get themeFaintAsMuted =>
      'sugli sfondi a colori è uguale al testo secondario';

  @override
  String get bgIntensityHint =>
      'Più bassa: colori più vicini al tema. Il testo resta leggibile a qualunque valore.';

  @override
  String get bgAdapted => 'Adattati per leggere bene';

  @override
  String get bgNoneAdapted => 'Nessun colore da adattare';

  @override
  String bgRatio(String ratio) {
    return 'Testo secondario $ratio:1, leggibile';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Testo secondario $ratio:1, leggibile, colori scuriti';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Testo secondario $ratio:1, leggibile, colori schiariti';
  }

  @override
  String get statsArtistOfMonth => 'Artista del mese';

  @override
  String get statsArtistOfYear => 'Artista dell’anno';

  @override
  String get statsShowAll => 'Mostra tutti';

  @override
  String get statsShowAllArtists => 'Mostra tutti gli artisti';

  @override
  String get statsShowAllTracks => 'Mostra tutti i brani';

  @override
  String get statsShowAllAlbums => 'Mostra tutti gli album';

  @override
  String get statsPlayedTracks => 'Brani ascoltati';

  @override
  String get statsFewNote =>
      'Con meno di 10 ascolti si vedono solo il tempo e i brani. Artisti, album e ore compaiono da 10 ascolti in su.';

  @override
  String get statsEmptyHelp => 'Ascolta un brano e torna qui.';

  @override
  String get statsTableToggle => 'Vedi i dati come tabella';

  @override
  String get statsBarPrevious => 'Valore precedente';

  @override
  String get statsBarNext => 'Valore successivo';

  @override
  String get statsLongestDay => 'Giorno più lungo';

  @override
  String get statsLongestMonth => 'Mese più lungo';

  @override
  String get statsHoursTitle => 'A che ora ascolti';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, più di ogni altra ora';
  }

  @override
  String statsRangeDays(String from, String to, String month) {
    return '$from–$to $month';
  }

  @override
  String statsRangeMonths(String from, String to, String year) {
    return '$from–$to $year';
  }

  @override
  String statsComparedTo(String range, String time) {
    return 'rispetto a $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'Stesso tempo di $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time in più';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time in meno';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours h';
  }

  @override
  String statsToday(String day) {
    return '$day (oggi)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'rispetto a $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name vuole entrare nella tua Jam';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count richieste per la tua Jam',
      one: '1 richiesta per la tua Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count richieste per entrare',
      one: '1 richiesta per entrare',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Apri le richieste';

  @override
  String get jamRequestsTitle => 'Richieste d’ingresso';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Richieste d’ingresso ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count richieste d’ingresso',
      one: '1 richiesta d’ingresso',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vogliono entrare nella tua Jam.',
      one: 'Vuole entrare nella tua Jam.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vogliono avviare una Jam: la musica parte da questo dispositivo.',
      one: 'Vuole avviare una Jam: la musica parte da questo dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count richieste per avviare una Jam',
      one: '1 richiesta per avviare una Jam',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'Vedi';

  @override
  String get jamRequestsEmpty => 'Nessuna richiesta';

  @override
  String get jamRequestLan => 'Rete locale';

  @override
  String get jamRequestRemote => 'A distanza';

  @override
  String get jamRequestLeft => 'rimasti';

  @override
  String get jamRequestEnding => 'scade a breve';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Scaduta alle $time';
  }

  @override
  String get jamRequestRemove => 'Rimuovi dall’elenco';

  @override
  String jamRequestMore(String name) {
    return 'Altro su $name';
  }

  @override
  String jamRequestAccept(String name) {
    return 'Accetta $name';
  }

  @override
  String jamRequestDecline(String name) {
    return 'Rifiuta $name';
  }

  @override
  String get jamAcceptAlways => 'Accetta sempre';

  @override
  String get jamDoNotDisturb => 'Non disturbare per un po’';

  @override
  String get jamAlwaysTitle => 'Entrano senza chiedere';

  @override
  String get jamAlwaysRemove => 'Togli';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se accetta, entri da solo. Ha $count minuti per rispondere.',
      one: 'Se accetta, entri da solo. Ha 1 minuto per rispondere.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Scade tra $time';
  }

  @override
  String get jamRequestCancelled => 'Richiesta annullata';

  @override
  String get jamLooking => 'Cerco la Jam…';

  @override
  String get settingsMoreOptions => 'Altre opzioni';

  @override
  String settingsMoreTitle(String page) {
    return '$page: altre opzioni';
  }

  @override
  String get settingsAvFiles => 'Gestione file e importazione';

  @override
  String get settingsAvExceptions => 'Dati mobili: eccezioni';

  @override
  String get settingsAvSongData => 'Dati dei brani online';

  @override
  String get settingsAvReleases => 'Nuove uscite e podcast';

  @override
  String get settingsAvDownloader => 'Download da YouTube';

  @override
  String get settingsAvConnections => 'Collegamenti avanzati';

  @override
  String get mobileDataNotNeeded =>
      'Le eccezioni non servono ora: usi già i dati mobili per tutto';

  @override
  String get mobileDataTurnOff => 'Spegni i dati mobili';

  @override
  String get settingsCompactHint => 'Righe senza sottotitolo';

  @override
  String get settingsReducedMotionHint => 'Ferma effetti e animazioni';

  @override
  String get settingsSpinCoverReduced => 'Spenta da Animazioni ridotte';

  @override
  String get showUndoHint =>
      'Per rimettere a posto quello che hai appena cambiato';

  @override
  String get karaokeUnavailable =>
      'Il karaoke non è disponibile su questo dispositivo';

  @override
  String get iconFollowUnavailable =>
      'La schermata Home di questo telefono non lo permette';

  @override
  String get downloadChoiceOriginal => 'Originale';

  @override
  String get downloadChoiceOriginalHint =>
      'Tieni il file com’è su YouTube Music, senza convertirlo. Qualità migliore, file più grandi.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Converte in M4A. Buona qualità, file medi, si apre quasi ovunque.';

  @override
  String get downloadChoiceMp3High => 'MP3 alta';

  @override
  String get downloadChoiceMp3HighHint =>
      'Converte in MP3 con qualità alta. Si apre su qualsiasi lettore, file un po’ più grandi di M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 leggera';

  @override
  String get downloadChoiceMp3LightHint =>
      'Converte in MP3 con qualità più bassa. File piccoli, con buone cuffie la differenza si sente.';

  @override
  String get downloadChoiceSaveSpace => 'Risparmia spazio';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'Il file più piccolo possibile. Va bene per ascoltare, non per conservare la musica.';

  @override
  String get settingsSecThemeColors => 'Tema e colori';

  @override
  String get settingsSecTextLanguage => 'Testo e lingua';

  @override
  String get settingsSecMotion => 'Movimento';

  @override
  String get settingsSecBarsIcon => 'Barre e icona';

  @override
  String get settingsSecLists => 'Elenchi';

  @override
  String get settingsSecMyThemes => 'Temi tuoi';

  @override
  String get settingsSecSound => 'Suono';

  @override
  String get settingsSecHeadphones => 'Cuffie e Bluetooth';

  @override
  String get settingsSecPlayer => 'Player';

  @override
  String get settingsSecComputer => 'Sul computer';

  @override
  String get settingsSecExcluded => 'Brani esclusi';

  @override
  String get settingsSecHistory => 'Cronologia';

  @override
  String get settingsSecVolume => 'Volume';

  @override
  String get settingsSecFolders => 'Cartelle';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Spazio e controlli';

  @override
  String get settingsSecImporting => 'Importazione';

  @override
  String get settingsSecSongData => 'Dati dei brani';

  @override
  String get settingsSecCharts => 'Classifiche';

  @override
  String get settingsSecDownload => 'Download';

  @override
  String get settingsSecOnlineData => 'Dati online';

  @override
  String get settingsSecPodcast => 'Podcast';

  @override
  String get settingsSecMobileData => 'Dati mobili';

  @override
  String get settingsSecOtherDevices => 'Altri dispositivi';

  @override
  String get settingsSecConnection => 'Collegamento';

  @override
  String get settingsSecThisDevice => 'Questo dispositivo';

  @override
  String get settingsSecBackupCopy => 'Copia di sicurezza';

  @override
  String get settingsSecPlaylists => 'Playlist';

  @override
  String get settingsSecOtherDevice => 'Altro dispositivo';

  @override
  String get settingsSecVersion => 'Versione';

  @override
  String get settingsSecHelp => 'Aiuto';

  @override
  String get settingsSecKeyboard => 'Tastiera';

  @override
  String get audioPermissionTitle => 'Permesso di leggere l’audio';

  @override
  String get crossfadeDurationTitle => 'Durata della dissolvenza';

  @override
  String get offlineListsTitle => 'Liste da tenere offline';

  @override
  String get offlineSpaceUsedTitle => 'Offline: spazio usato';

  @override
  String get shuffleEveryTitle => 'Casuale+: ogni quanti brani';

  @override
  String get ytDlpTitle => 'Programma di download';

  @override
  String get daylistSlotsTitle => 'Fasce del giorno';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count impostazioni che servono di rado.',
      one: '1 impostazione che serve di rado.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Vale per tutti i download. Prima c’erano due scelte, «Qualità» e «Formato», che si contraddicevano.';

  @override
  String summaryTextSize(String size) {
    return 'Testo $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Download: $choice';
  }

  @override
  String get summaryMobileOn => 'Dati mobili accesi';

  @override
  String get summaryWifiOnly => 'Solo Wi-Fi';

  @override
  String summaryBackupLast(String date) {
    return 'Ultimo backup: $date';
  }

  @override
  String get summaryShortcuts => 'Tasti rapidi (solo computer)';

  @override
  String summaryMemory(String size) {
    return '$size di musica';
  }

  @override
  String get summaryMemoryIdle => 'Spazio occupato dalla musica';

  @override
  String get summaryLogIdle => 'Cosa ha fatto l’app';

  @override
  String get freeSpaceHint => 'Vedi cosa occupa spazio';

  @override
  String get lcheckHint => 'Duplicati, errori, brani senza copertina';

  @override
  String get qualityDownloadHint => 'Un’unica scelta per qualità e formato';

  @override
  String get settingsKwA1 => 'scuro chiaro notte nero modalità scura';

  @override
  String get settingsKwA2 => 'colori personalizza creare tema mio sfondo';

  @override
  String get settingsKwA3 => 'copia salva file cancella tema cambia colori';

  @override
  String get settingsKwA4 => 'carica tema apri file tema';

  @override
  String get settingsKwA5 => 'colore tinta evidenziare';

  @override
  String get settingsKwA6 => 'trasparenza vetro sfocatura effetto';

  @override
  String get settingsKwA7 => 'icona launcher schermata home';

  @override
  String get settingsKwA8 =>
      'testo grande caratteri ingrandire leggere meglio font carattere';

  @override
  String get settingsKwA9 => 'righe spazi più brani insieme densità compatta';

  @override
  String get settingsKwA10 => 'movimento effetti fermare animazioni';

  @override
  String get settingsKwA11 => 'disco giradischi rotazione';

  @override
  String get settingsKwA12 => 'italiano inglese idioma';

  @override
  String get settingsKwA13 =>
      'barre onde player animazione musica spettro copertina';

  @override
  String get settingsKwR1 => 'bassi alti suono preset';

  @override
  String get settingsKwR2 => 'sfumare crossfade pause gapless';

  @override
  String get settingsKwR3 => 'secondi sfumatura';

  @override
  String get settingsKwR4 => 'album senza sovrapporre';

  @override
  String get settingsKwR6 => 'suggeriti consigli mix shuffle casuale';

  @override
  String get settingsKwR9 => 'blocca escludi non voglio più non mi piace';

  @override
  String get settingsKwR10 => 'microfono cantare voce';

  @override
  String get settingsKwR11 => 'storia ascolti privacy statistiche';

  @override
  String get settingsKwR12 => 'undo avviso rimettere a posto';

  @override
  String get settingsKwR13 =>
      'normalizza livellare brani troppo forti replaygain';

  @override
  String get settingsKwR14 => 'muto silenzio volume zero';

  @override
  String get settingsKwR15 =>
      'cuffie auto bluetooth riprendere cassa cuffia auricolari';

  @override
  String get settingsKwR16 =>
      'automatico bluetooth conferma cuffie cuffia auricolari';

  @override
  String get settingsKwI1 => 'pc computer tray sottofondo chiudere finestra';

  @override
  String get settingsKwI5 => 'reset velocità ritardo reimposta';

  @override
  String get settingsKwL1 => 'permessi accesso non vedo la musica';

  @override
  String get settingsKwL2 => 'cartella musica percorso togliere cartella';

  @override
  String get settingsKwL3 => 'nuova cartella scheda sd';

  @override
  String get settingsKwL4 => 'aggiorna riscansiona scansione brani mancanti';

  @override
  String get settingsKwL5 => 'streaming scaricare occupare spazio';

  @override
  String get settingsKwL6 => 'cache memoria liberare';

  @override
  String get settingsKwL12 => 'audio qualità risparmiare dati';

  @override
  String get settingsKwL13 => 'memoria piena pulizia cancellare';

  @override
  String get settingsKwL14 => 'duplicati errori brani senza copertina';

  @override
  String get settingsKwL15 => 'nascosti rimossi ripristina brano';

  @override
  String get settingsKwL16 => 'tag titolo artista id3 scrivere';

  @override
  String get settingsKwL17 => 'tag download metadati';

  @override
  String get settingsKwL18 =>
      'backup tag ripristina originale annulla modifica';

  @override
  String get settingsKwI2 => 'import soglia abbinare brani sicuro';

  @override
  String get settingsKwI3 => 'import da verificare soglia';

  @override
  String get settingsKwI4 => 'reimposta reset';

  @override
  String get settingsKwL7 => 'senza rete in aereo viaggio offline';

  @override
  String get settingsKwL8 => 'preferiti liste ultimi 50';

  @override
  String get settingsKwL9 => 'memoria limite';

  @override
  String get settingsKwL10 => 'scarica subito scaricamento';

  @override
  String get settingsKwL11 => 'cancella offline libera spazio';

  @override
  String get settingsKwO1 =>
      'copertine testi metadati scarica info arricchisci';

  @override
  String get settingsKwO2 => 'top hit nazione regione';

  @override
  String get settingsKwO3 => 'copertine info automatico arricchimento';

  @override
  String get settingsKwO4 => 'parole lyrics canzone';

  @override
  String get settingsKwO5 => 'wikipedia storie sapere';

  @override
  String get settingsKwO6 => 'deezer copertine album';

  @override
  String get settingsKwO7 => 'acoustid shazam brano sconosciuto impronta';

  @override
  String get settingsKwO8 => 'crediti compositore produttore';

  @override
  String get settingsKwO9 => 'artisti seguire novità';

  @override
  String get settingsKwO10 => 'avvisi album nuovi notifica';

  @override
  String get settingsKwO11 => 'doppioni artisti separa profili';

  @override
  String get settingsKwO12 => 'episodi nuovi puntate';

  @override
  String get settingsKwO13 => 'cartella scheda sd memoria interna';

  @override
  String get settingsKwO14 =>
      'qualità kbps dimensione file mp3 m4a formato scaricamento';

  @override
  String get settingsKwO15 => 'yt-dlp aggiornare non scarica';

  @override
  String get settingsKwO16 => 'insieme velocità quanti per volta';

  @override
  String get settingsKwO18 => 'banda rallentare kb/s';

  @override
  String get settingsKwO19 => 'cancella ricerche risultati salvati';

  @override
  String get settingsKwO20 => 'playlist del giorno mattina sera';

  @override
  String get settingsKwO22 => 'reimposta daylist';

  @override
  String get settingsKwO23 => 'traduzione cinese karaoke modelli traduci';

  @override
  String get settingsKwN1 => '4g 5g wifi risparmio dati giga traffico';

  @override
  String get settingsKwN2 => 'anticipare brani giga dati mobili';

  @override
  String get settingsKwN3 => 'copertine testi giga dati mobili';

  @override
  String get settingsKwN4 => 'consigli mix giga dati mobili';

  @override
  String get settingsKwN5 => 'novità artisti giga dati mobili';

  @override
  String get settingsKwN6 =>
      'altro telefono inviare brani sincronizzare jam condividi';

  @override
  String get settingsKwN7 => 'ip pin codice ricevere';

  @override
  String get settingsKwN8 => 'continua sull’altro telefono riprendi';

  @override
  String get settingsKwN9 => 'jam amici lontani server broker';

  @override
  String get settingsKwN10 => 'jam vicine bluetooth';

  @override
  String get settingsKwN11 => 'amici jam ingresso';

  @override
  String get settingsKwN12 => 'impronta associazione abbinamento verifica';

  @override
  String get settingsKwN13 => 'nome telefono come mi vedono';

  @override
  String get settingsKwN14 => 'fidati revoca associati abbinati';

  @override
  String get settingsKwN15 => 'bloccati sblocca';

  @override
  String get settingsKwN16 => 'cassa bluetooth altoparlante';

  @override
  String get settingsKwB1 => 'copia di sicurezza salvataggio cartella';

  @override
  String get settingsKwB2 => 'salva libreria esporta tutto esportare';

  @override
  String get settingsKwB3 =>
      'recupera nuovo telefono importa importare ripristino';

  @override
  String get settingsKwB4 => 'file playlist m3u esportare condividi';

  @override
  String get settingsKwB5 => 'spotify csv carica playlist importare';

  @override
  String get settingsKwB6 =>
      'trasloco cambio telefono trasferire trasferimento';

  @override
  String get settingsKwI6 => 'numero versione';

  @override
  String get settingsKwI7 => 'licenza open source gpl';

  @override
  String get settingsKwI8 => 'dizionario cinese';

  @override
  String get settingsKwI9 => 'nuova versione aggiorna app';

  @override
  String get settingsKwI10 => 'cosa cambia changelog';

  @override
  String get settingsKwI11 => 'aggiornamenti automatici';

  @override
  String get settingsKwI12 => 'log errori diagnostica esporta';

  @override
  String get settingsKwI13 => 'bug errore contattare';

  @override
  String get settingsKwS1 => 'tasti comandi tastiera pc computer';

  @override
  String get settingsKwMemory => 'spazio giga pulizia svuota';

  @override
  String get settingsKwLog => 'errori attività storico';

  @override
  String get settingsKwRomanization => 'pinyin romaji lettere latine pronuncia';

  @override
  String get settingsKwLibrarySort =>
      'ordine ordinare crescente decrescente verso';

  @override
  String get settingsKwPlaybackSpeed => 'veloce lento rallentare accelerare';

  @override
  String get settingsSearchTry1 => 'tema';

  @override
  String get settingsSearchTry2 => 'cuffie';

  @override
  String get settingsSearchTry3 => 'dati mobili';

  @override
  String get settingsSearchHint => 'Cerca nelle impostazioni';

  @override
  String settingsSearchNone(String q) {
    return 'Niente trovato per «$q»';
  }

  @override
  String settingsSearchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n risultati',
      one: '1 risultato',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchChangedFrom(String where) {
    return 'Si cambia da: $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Apri un brano per cambiarla';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Trovato come «$word»';
  }

  @override
  String get syncSettingListSorts => 'Ordine degli elenchi';

  @override
  String get sortName => 'Nome';

  @override
  String get sortAddedDate => 'Data di aggiunta';

  @override
  String get sortLastPlayed => 'Ultimo ascolto';

  @override
  String get sortAlbumCount => 'Numero di album';

  @override
  String get sortFavorited => 'Aggiunti ai preferiti';

  @override
  String get sortFollowed => 'Seguiti da poco';

  @override
  String get sortLastEpisode => 'Ultimo episodio';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Prima i più recenti';

  @override
  String get sortOldestFirst => 'Prima i meno recenti';

  @override
  String get sortHighestFirst => 'Dal più alto';

  @override
  String get sortLowestFirst => 'Dal più basso';

  @override
  String searchInName(String name) {
    return 'Cerca in $name';
  }

  @override
  String get librarySearchEverything => 'Cerca in tutta la libreria';

  @override
  String get libraryNoPermissionTitle =>
      'Serve il permesso di leggere la musica';

  @override
  String get libraryNoPermissionHelp =>
      'Senza il permesso FreeKmusic non vede i tuoi brani. Non carica nulla fuori dal telefono.';

  @override
  String get libraryAllowAccess => 'Consenti l’accesso';

  @override
  String get libraryNoFolderTitle => 'Nessuna cartella di musica';

  @override
  String get libraryNoFolderHelp =>
      'Scegli la cartella con i tuoi brani: FreeKmusic la legge e non copia nulla.';

  @override
  String get libraryReadFailed => 'Non riesco a leggere la libreria';

  @override
  String get libraryScanTitle => 'Scansione della musica';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done di circa $total brani, $folder';
  }

  @override
  String libraryRadiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salvate',
      one: '1 salvata',
      zero: '0 salvate',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoAlbums => 'Nessun album';

  @override
  String get libraryNoArtists => 'Nessun artista';

  @override
  String get libraryCreatePlaylist => 'Crea playlist';

  @override
  String get playlistsFilterLabel => 'Quali playlist mostrare';

  @override
  String get playlistsAll => 'Tutte';

  @override
  String get playlistsMine => 'Create da te';

  @override
  String get playlistsSmart => 'Intelligenti';

  @override
  String get settingsSearchListSortHint =>
      '“Ordina per” si cambia dentro ogni pagina della Libreria';

  @override
  String showAllOf(String group) {
    return 'Tutti: $group';
  }

  @override
  String get followedNoNews => 'Nessuna novità';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uscite nuove',
      one: '1 uscita nuova',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'cestino file sostituiti ripristina';

  @override
  String noResultsFor(String query) {
    return 'Nessun risultato per “$query”';
  }

  @override
  String get genreEmpty => 'Nessun brano di questo genere';

  @override
  String get genresEmpty => 'Nessun genere';

  @override
  String get genreSuggestedTitle => 'Suggeriti online';

  @override
  String get genreMixOnTitle => 'Casuale+ attivo';

  @override
  String get genreMixOnHelp =>
      'Dopo i tuoi brani compaiono suggerimenti online, segnati «Suggerito». Non vengono salvati.';

  @override
  String get genreMixNone => 'Nessun suggerimento trovato per questo genere';

  @override
  String get searchNoMusic => 'Questa versione non cerca musica online';

  @override
  String get searchTopArtistsTitle => 'I tuoi artisti più ascoltati';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Apri la Top 100';

  @override
  String get searchChangeCountry => 'Cambia paese';

  @override
  String get podcastLiked => 'Episodio tra quelli che ti piacciono';

  @override
  String get podcastUnliked => 'Rimosso da quelli che ti piacciono';

  @override
  String get podcastLikedTitle => 'Episodi che mi piacciono';

  @override
  String get podcastLikedEmpty => 'Nessun episodio con il cuore';

  @override
  String get podcastLikedEmptyHelp =>
      'Tocca il cuore su un episodio: lo ritrovi qui, anche se poi smetti di seguire il podcast.';

  @override
  String get podcastNotFollowed => 'Podcast che non segui più';

  @override
  String get podcastEmptyHelp =>
      'Cercali per nome o per categoria, oppure aggiungi un programma con l’indirizzo del suo feed.';

  @override
  String get podcastAddByAddress => 'Aggiungi per indirizzo';

  @override
  String get podcastAddHint =>
      'Incolla l’indirizzo del feed (RSS) del podcast.';

  @override
  String get podcastLoadFailed => 'Non riesco a leggere i tuoi podcast';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcast non si aggiornano',
      one: '1 podcast non si aggiorna',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il loro indirizzo non risponde. Gli episodi che hai già restano.',
      one: 'Il suo indirizzo non risponde. Gli episodi che hai già restano.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Feed non raggiungibile';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current di $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'Nessun podcast seguito con «$query»';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Cerco solo tra i podcast che segui. Per trovarne di nuovi usa Cerca.';

  @override
  String podcastSearchInSearch(String query) {
    return 'Cerca «$query» in Podcast';
  }

  @override
  String podcastsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcast',
      one: '1 podcast',
    );
    return '$_temp0';
  }

  @override
  String get sortToListen => 'Da ascoltare';

  @override
  String get sortEpisodeDate => 'Data dell’episodio';

  @override
  String get sortHeartDate => 'Data del cuore';

  @override
  String get podcastWorld => 'Nel mondo';

  @override
  String get podcastMoreCountries => 'Altri paesi…';

  @override
  String get podcastCategories => 'Categorie';

  @override
  String podcastCollecting(int done, int total) {
    return 'Raccolta da $done di $total paesi';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Raccolta da $count paesi, aggiornata $date',
      one: 'Raccolta da 1 paese, aggiornata $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Narrativa';

  @override
  String get podcastGenreLeisure => 'Tempo libero';

  @override
  String get radioChange => 'Cambia';

  @override
  String get radioChangeRegion => 'Cambia regione';

  @override
  String get radioRegionWhy =>
      'Per vedere le radio della tua zona. La posizione non viene letta.';

  @override
  String get radioLoadMore => 'Carica altre';

  @override
  String get radioLoadMoreFailed => 'Non riesco a caricarne altre';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radio',
      one: '1 radio',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Cerca radio';

  @override
  String get radioSavedEmpty => 'Nessuna radio salvata';

  @override
  String get radioSavedEmptyHelp =>
      'Trova una radio per nome, per genere o nella tua zona e salvala con il cuore: comparirà qui.';

  @override
  String get radioSavedLoadFailed => 'Non riesco a leggere le radio';

  @override
  String radioSavedNoneMatch(String query) {
    return 'Nessuna radio salvata con «$query»';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Cerco solo tra le radio salvate. Per trovarne di nuove usa Cerca.';

  @override
  String radioSearchInSearch(String query) {
    return 'Cerca «$query» in Radio';
  }

  @override
  String radioOnAirLine(String title) {
    return 'In onda: $title';
  }

  @override
  String get sortMyOrder => 'Il mio ordine';

  @override
  String get radioSearchTooShort => 'Scrivi almeno 2 caratteri per cercare.';

  @override
  String get historyEmptyTitle => 'La cronologia è vuota';

  @override
  String get historyEmptyHelp =>
      'I brani che ascolti compaiono qui, divisi per giorno. Podcast e radio non ci sono.';

  @override
  String get historyReadError => 'Non riesco a leggere la cronologia';

  @override
  String get historySearchHint => 'Cerca nella cronologia';

  @override
  String historyNoResults(String query) {
    return 'Nessun ascolto con «$query»';
  }

  @override
  String get historyNoResultsHelp =>
      'Cerco nel titolo, nell’artista e nell’album dei brani ascoltati.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trovati',
      one: '1 trovato',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'Vedi statistiche di $month';
  }

  @override
  String get historyLoadingMore => 'Carico altri ascolti…';

  @override
  String get historyMoreFailed => 'Non riesco a leggere altri ascolti.';

  @override
  String get historyEnd => 'Questi sono tutti gli ascolti';

  @override
  String get historyNoListens => 'Nessun ascolto';

  @override
  String get historyNoListensDay => 'Quel giorno non hai ascoltato niente.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count volte di fila';
  }

  @override
  String get historyPrevMonth => 'Mese prima';

  @override
  String get historyNextMonth => 'Mese dopo';

  @override
  String get historyPrevYear => 'Anno prima';

  @override
  String get historyNextYear => 'Anno dopo';

  @override
  String get historyGoToMonth => 'Vai a un mese';

  @override
  String get historyOpenCalendar => 'Apri il calendario';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Meno';

  @override
  String get historyLegendMore =>
      'Più ascolti (anche i puntini sotto il numero)';

  @override
  String get historyDaySelected => 'scelto';

  @override
  String get historyRemove => 'Rimuovi dalla cronologia';

  @override
  String get historyRemoveOne => 'Rimuovi un ascolto';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rimuovi tutti e $count gli ascolti',
      one: 'Rimuovi l’ascolto',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'Esce anche dalle statistiche';

  @override
  String get historyRemoveAllNote => 'Escono anche dalle statistiche';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ascolti rimossi dalla cronologia',
      one: 'Ascolto rimosso dalla cronologia',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed => 'Operazione non riuscita. Riprova.';

  @override
  String get historyUndoGone =>
      'Il brano non c’è più: l’ascolto non è tornato nella cronologia.';

  @override
  String get logAreaAll => 'Tutto';

  @override
  String get logAreaSongs => 'Brani';

  @override
  String get logAreaOnline => 'Online';

  @override
  String get logAreaSystem => 'Sistema';

  @override
  String get logAttention => 'Da guardare';

  @override
  String get logLead => 'Cosa ha fatto l’app, negli ultimi 30 giorni.';

  @override
  String get logUnknownTitle => 'Attività sconosciuta';

  @override
  String get logUnknownSub => 'scritta da una versione più nuova dell’app';

  @override
  String get logNoCause =>
      'Non è stata registrata la causa: la voce è di una versione vecchia dell’app.';

  @override
  String get logNoCauseShort => 'causa non registrata';

  @override
  String get logStateDone => 'Fatto';

  @override
  String get logStateFailed => 'Non riuscito';

  @override
  String get logStateStopped => 'Fermato';

  @override
  String get logStateWarning => 'Con avviso';

  @override
  String get logStateRunning => 'In corso';

  @override
  String get logEmptyHelp =>
      'Qui compaiono scansioni, download, aggiornamenti, backup e correzioni, per 30 giorni.';

  @override
  String get logLoadingMore => 'Carico altre voci…';

  @override
  String get logReadFailed => 'Non riesco a leggere il Registro';

  @override
  String get logReadFailedHelp =>
      'Il database non risponde. Il problema è stato annotato nel File di diagnostica.';

  @override
  String logAreaEmpty(String area) {
    return 'Niente in «$area»';
  }

  @override
  String get logAreaEmptyHelp =>
      'Negli ultimi 30 giorni non c’è nessuna voce di questo tipo.';

  @override
  String get logShowAll => 'Mostra tutto';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count importazioni da finire, apri Attività',
      one: '1 importazione da finire, apri Attività',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'Cosa è successo';

  @override
  String get logRetrying => 'Riprovo…';

  @override
  String get logRetryFailed =>
      'Non sono riuscito a rimettere il download in coda. Riprova tra poco.';

  @override
  String get logRetryOld =>
      'La voce è di una versione vecchia: cerca di nuovo il brano.';

  @override
  String get logRetryNoYoutube => 'Questa versione non scarica da YouTube.';

  @override
  String get logRetryDone => 'Hai già riprovato: guarda la voce più recente.';

  @override
  String get logRetryBusy => 'Già in corso';

  @override
  String get logRetryAlready => 'Il brano è già sul dispositivo.';

  @override
  String get logSearchSong => 'Cerca il brano';

  @override
  String get logResultTitle => 'Esito';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed confermati',
      one: '1 confermato',
    );
    return '$_temp0, $review da rivedere';
  }

  @override
  String get logSoToReview => 'Da rivedere';

  @override
  String get logSoGone =>
      'L’elenco non c’è più: il Registro tiene solo il riepilogo.';

  @override
  String get logGiroAdded => 'Cosa ha aggiunto';

  @override
  String logSummaryAttention(int count) {
    return '$count da guardare';
  }

  @override
  String get logSummaryOk => 'Tutto a posto';

  @override
  String get logRetryGone =>
      'L’episodio non c’è più: segui di nuovo il podcast e riprova.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Download, $title, nuovo tentativo a breve ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'Analisi in corso';

  @override
  String get markSaving => 'Salvataggio in corso';

  @override
  String get markSaved => 'In Libreria, tocca per rimuovere';

  @override
  String get markOnDevice =>
      'In Libreria e sul dispositivo, tocca per rimuovere';

  @override
  String get markUserFile => 'In Libreria e sul dispositivo';

  @override
  String get markError => 'Salvataggio non riuscito, tocca per riprovare';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiungi i $count brani mancanti alla libreria',
      one: 'Aggiungi 1 brano mancante alla libreria',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => 'Rimuovere anche il file?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count brani sono sul dispositivo. Se li rimuovi dalla libreria, i file scaricati vengono eliminati.',
      one: 'Il brano è sul dispositivo. Se lo rimuovi dalla libreria, il file scaricato viene eliminato.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'Il file non è stato rimosso: è in riproduzione o è cambiato';

  @override
  String markWaitingStop(int percent) {
    return 'Cerco le canzoni, $percent %: tocca per fermare';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani non trovati',
      one: '1 brano non trovato',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'nei preferiti';

  @override
  String get panelEpisode => 'Episodio';

  @override
  String get panelChapters => 'Capitoli';

  @override
  String get panelOtherEpisodes => 'Altri episodi';

  @override
  String get skipBack15 => 'Indietro di 15 secondi';

  @override
  String get skipAhead30 => 'Avanti di 30 secondi';

  @override
  String chapterOf(int n, int total) {
    return '$n di $total';
  }

  @override
  String chapterNumber(int n) {
    return 'Capitolo $n';
  }

  @override
  String chapterPlaying(String time) {
    return 'In ascolto, restano $time';
  }

  @override
  String get episodeNoDescription => 'Nessuna descrizione';

  @override
  String get episodeNoDescriptionHint =>
      'Il podcast non ne ha scritta una per questo episodio.';

  @override
  String get episodeWebPage => 'Pagina dell’episodio';

  @override
  String get goToPodcast => 'Vai al podcast';

  @override
  String get episodeNext => 'Il prossimo';

  @override
  String get episodeStreaming => 'in streaming';

  @override
  String episodeJumped(String time) {
    return 'Spostato a $time';
  }

  @override
  String get shortcutSkipBack => 'Indietro di 15 secondi (episodi)';

  @override
  String get shortcutSkipAhead => 'Avanti di 30 secondi (episodi)';

  @override
  String get radioOnAirNow => 'In onda ora';

  @override
  String get radioSongOnAir => 'Brano in onda';

  @override
  String get radioNoSong => 'La radio non dice cosa sta suonando.';

  @override
  String get radioWait => 'Un momento';

  @override
  String get radioWaitHint => 'Appena arriva il suono vedrai qui il brano.';

  @override
  String get radioConnecting => 'Mi collego…';

  @override
  String get radioLost => 'Connessione persa';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'La radio si è fermata. Riprovo fra $seconds secondi.',
      one: 'La radio si è fermata. Riprovo fra 1 secondo.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, in diretta';
  }

  @override
  String get panelAired => 'Appena passati';

  @override
  String get panelSimilar => 'Simili';

  @override
  String get radioSimilarTitle => 'Radio simili';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Stesso genere ($genre) e stessa zona ($country).';
  }

  @override
  String get radioSimilarNone => 'Nessuna radio simile';

  @override
  String get radioAiredNone => 'Ancora nessun brano';

  @override
  String get radioAiredNote =>
      'Solo quello che è andato in onda mentre ascoltavi. Resta 7 giorni, solo su questo dispositivo.';

  @override
  String get radioAiredOff =>
      'La cronologia degli ascolti è spenta: qui non si salva nulla.';

  @override
  String get radioAiredClear => 'Svuota';

  @override
  String get radioAiredClearAsk => 'Svuotare «Appena passati»?';

  @override
  String get radioNow => 'Ora';

  @override
  String get radioListening => 'In ascolto';

  @override
  String get radioPickTitle => 'Quale brano?';

  @override
  String get radioSongAlready => 'È già nella tua libreria';

  @override
  String get radioSearchFailed =>
      'La ricerca non è riuscita: controlla la connessione.';

  @override
  String get radioInfo => 'Informazioni sulla radio';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Elettronica';

  @override
  String get genreBigRnb => 'R&B e soul';

  @override
  String get genreBigSongwriters => 'Cantautori';

  @override
  String get genreBigItalian => 'Musica italiana';

  @override
  String get genreBigLatin => 'Latina';

  @override
  String get genreBigReggae => 'Reggae';

  @override
  String get genreBigJazz => 'Jazz';

  @override
  String get genreBigBlues => 'Blues';

  @override
  String get genreBigClassical => 'Classica';

  @override
  String get genreBigSoundtrack => 'Colonne sonore';

  @override
  String get genreBigFolk => 'Folk e country';

  @override
  String get genreBigReligious => 'Musica religiosa';

  @override
  String get genreBigKids => 'Bambini';

  @override
  String get genreBigOther => 'Altri';

  @override
  String get genreStyleItalianRap => 'Rap italiano';

  @override
  String get genreStyleChristmas => 'Natale';

  @override
  String get genreRecheck => 'Ricontrolla i generi';

  @override
  String get genreRecheckHelp =>
      'Chiede di nuovo a MusicBrainz e Discogs per tutti i brani; le tue scelte restano.';

  @override
  String get genreWaitOff => 'Il completamento automatico è spento';

  @override
  String get genreWaitOffline => 'Nessuna rete';

  @override
  String get genreWaitIdle => 'Aspetto che tu lasci stare l’app per un momento';

  @override
  String get genreWaitOtherFirst => 'Prima completo gli altri dati';

  @override
  String get genreWaitResting =>
      'Una fonte si sta riposando, riprovo tra qualche minuto';

  @override
  String get genreSourcesTitle => 'Fonti dei generi';

  @override
  String get discogsKeyTitle => 'Chiave Discogs, facoltativa';

  @override
  String get discogsKeyWhat =>
      'Con la chiave gli stili sono più precisi, album per album, e tornano le curiosità sugli album. Senza, l’app usa MusicBrainz e Apple.';

  @override
  String get discogsKeyWhere =>
      'La chiave è gratuita: crea un account su discogs.com, apri Impostazioni, Sviluppatori e genera un token.';

  @override
  String get discogsOpenPage => 'Apri la pagina di Discogs';

  @override
  String get discogsKeyHint => 'Incolla qui la chiave';

  @override
  String get discogsKeyTest => 'Prova la chiave';

  @override
  String get discogsKeyWorks => 'La chiave funziona.';

  @override
  String get discogsKeyRefused =>
      'Discogs ha rifiutato la chiave. Controlla di averla copiata tutta.';

  @override
  String get discogsKeyUnreachable =>
      'Ora non si riesce a controllare la chiave. Riprova più tardi.';

  @override
  String get discogsRowOff => 'MusicBrainz e Apple';

  @override
  String get discogsRowOn => 'Con la chiave Discogs';

  @override
  String get discogsOpenFailed =>
      'Non si riesce ad aprire il browser. Vai su discogs.com.';

  @override
  String get settingsKwO24 => 'discogs chiave token generi stili musicbrainz';

  @override
  String get enrichPartGenres => 'Generi';

  @override
  String get genresSearchHint => 'Cerca nei generi';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, $percent% della Libreria';
  }

  @override
  String get genreStylesTitle => 'Stili';

  @override
  String genreStylesCount(int count) {
    return 'Stili, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Rimuovi il filtro $style';
  }

  @override
  String get genreStylesShowAll => 'Mostra tutti gli stili';

  @override
  String get genreStyleRest => 'Altro';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count brani su $total',
      one: '$name, 1 brano su $total',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'Senza genere';

  @override
  String get genreNoneHelp =>
      'Nessuna fonte li ha riconosciuti: tocca i tre puntini di un brano per dargli un genere.';

  @override
  String genreProgress(int done, int total) {
    return 'Sto cercando generi più precisi, $done di $total';
  }

  @override
  String get genreProgressHelp =>
      'Puoi continuare ad ascoltare, l’elenco si aggiorna da solo.';

  @override
  String get genreMergeGenre => 'Unisci a un altro genere';

  @override
  String get genreMergeStyle => 'Unisci a un altro stile';

  @override
  String genreMergeTitle(String name) {
    return 'Unisci $name a';
  }

  @override
  String genreMergeNote(int count, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'I $count brani passano in $to, anche quelli che arriveranno. I file non cambiano.',
      one:
          'Il brano passa in $to, anche quelli che arriveranno. I file non cambiano.',
    );
    return '$_temp0';
  }

  @override
  String get genreMergeAction => 'Unisci';

  @override
  String genreMerged(String from, String to) {
    return '$from unito a $to';
  }

  @override
  String genreSeparate(String name) {
    return 'Separa $name';
  }

  @override
  String get genreRenamed => 'Nome cambiato';

  @override
  String get genreOriginalName => 'Torna al nome originale';

  @override
  String genreStyleGroup(String name) {
    return 'Stile $name';
  }

  @override
  String genreSheetTitle(String title) {
    return 'Genere di «$title»';
  }

  @override
  String genreSheetMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Genere di $count brani',
      one: 'Genere di 1 brano',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'Il file non cambia, la scelta vale nell’app e resta anche dopo le ricerche.';

  @override
  String genreSheetStyle(String genre) {
    return 'Stile in $genre';
  }

  @override
  String get genreStyleNone => 'Nessuno';

  @override
  String get genreStyleNew => 'Nuovo stile';

  @override
  String get genreAuto => 'Torna alla scelta automatica';

  @override
  String get discogsKeyKept => 'La chiave salvata resta e funziona.';

  @override
  String get genreStylePopItalian => 'Pop italiano';

  @override
  String get genreStyleFrenchRap => 'Rap francese';

  @override
  String get genreStyleItalianRock => 'Rock italiano';

  @override
  String get genreStyleBaroque => 'Barocca';

  @override
  String get genreStyleRomantic => 'Romantica';

  @override
  String get genreStyleOpera => 'Opera';

  @override
  String get genreStyleContemporaryClassical => 'Classica contemporanea';

  @override
  String get genreStyleClassicalPiano => 'Piano classico';

  @override
  String get genreStyleChoral => 'Corale';

  @override
  String get genreStyleGames => 'Musica per videogiochi';

  @override
  String get genreStyleCeltic => 'Celtica';

  @override
  String get genreStyleLiturgical => 'Liturgica';

  @override
  String get genreStyleLullabies => 'Ninne nanne';

  @override
  String get genreStyleNeapolitan => 'Canzone napoletana';

  @override
  String get genreStyleItalianFolk => 'Musica popolare italiana';

  @override
  String get genreStyleItalianLight => 'Musica leggera';

  @override
  String genreRenameTaken(String name) {
    return '«$name» esiste già. Per metterli insieme usa «Unisci».';
  }

  @override
  String get importHaveFile => 'Hai già il file?';

  @override
  String get importFormats =>
      'CSV di Exportify, TuneMyMusic, Soundiiz o Last.fm, playlist M3U, M3U8 o XSPF, oppure lo ZIP con tutte le playlist.';

  @override
  String get importReading => 'Leggo il file…';

  @override
  String get importFromSpotify => 'Da Spotify, con Exportify';

  @override
  String get csvImportStep1 =>
      'Apri exportify.net: è gratis e non serve nessuna app.';

  @override
  String get csvImportStepExport =>
      'Tocca «Export» accanto alla playlist, oppure «Export All» per averle tutte in uno ZIP.';

  @override
  String get exportM3u8Hint => 'Per aprirla in altri lettori musicali';

  @override
  String get exportCsvHint => 'Come Exportify, per portarla su altri servizi';

  @override
  String get exportJsonHint =>
      'Formato FreeKmusic: titolo, artista, durata e posizione di ogni brano';

  @override
  String get exportAllHint =>
      'Un file per playlist, preferiti compresi, tutti in uno ZIP';

  @override
  String get releasesToListen => 'Da ascoltare';

  @override
  String get releasesSeen => 'Già viste';

  @override
  String get releaseFoundToday => 'trovata oggi';

  @override
  String get releaseFoundYesterday => 'trovata ieri';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'trovata $count giorni fa';
  }

  @override
  String releaseFoundOn(String date) {
    return 'trovata: $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'brano $n di $m';
  }

  @override
  String get syncSortArtistTracks => 'Brani di un artista';

  @override
  String daylistChangesAt(String time) {
    return 'cambia alle $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'La fascia «$slot» è spenta';
  }

  @override
  String get daylistSlotOffHelp =>
      'Accendila nelle impostazioni della daylist.';

  @override
  String daylistFewTitle(String slot) {
    return 'Pochi brani per «$slot»';
  }

  @override
  String daylistFewHelp(int count) {
    return 'Nella libreria ce ne sono meno di $count adatti. Cambia i generi o i filtri di questa fascia.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivi pronti',
      one: '1 dispositivo pronto',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non raggiungibili',
      one: '1 non raggiungibile',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'Acceso';

  @override
  String get deviceOnPaused => 'Acceso, in pausa';

  @override
  String devicePlayingNow(String title) {
    return 'Sta suonando «$title»';
  }

  @override
  String get deviceNoAnswer => 'Acceso, non risponde';

  @override
  String get deviceOfflineHint =>
      'Accendilo o portalo sulla stessa rete Wi-Fi.';

  @override
  String get devicesNotPaired => 'Vicini, non associati';

  @override
  String get devicesContinueThere => 'Continua là';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'Invia a $name';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Sincronizza con $name';
  }

  @override
  String devicesJamWith(String name) {
    return 'Avvia una Jam con $name';
  }

  @override
  String devicesPairWith(String name) {
    return 'Associa $name';
  }

  @override
  String get devicesInviteJam => 'Invita chi è vicino nella Jam';

  @override
  String get devicesEnterJam => 'Entra in una Jam con un codice';

  @override
  String get shareConnecting => 'Mi collego…';

  @override
  String shareConnectingTo(String host) {
    return 'Collegamento a $host in corso.';
  }

  @override
  String get shareSaving => 'Salvo i brani…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani usciranno da «$name» su questo dispositivo',
      one: '1 brano uscirà da «$name» su questo dispositivo',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani usciranno dalle playlist di questo dispositivo',
      one: '1 brano uscirà dalle playlist di questo dispositivo',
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
    return 'La Jam suona su $name';
  }

  @override
  String get jamVolume => 'Volume';

  @override
  String jamVolumeOf(String name) {
    return 'Volume di $name';
  }

  @override
  String get jamDelayTitle => 'Ritardo audio';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Riduci il ritardo audio';

  @override
  String get jamDelayMore => 'Aumenta il ritardo audio';

  @override
  String get jamDelayHelp =>
      'Se senti un’eco fra i dispositivi, cambia il ritardo di questa uscita.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non rispondono',
      one: '1 non risponde',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return 'Rimuovi $count e chiedi i mancanti';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlist saranno rimosse da questo dispositivo: $names',
      one: '1 playlist sarà rimossa da questo dispositivo: $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Sincronizzazione applicata, ma non sono riuscito a chiedere i brani mancanti.';

  @override
  String get syncNotPaired =>
      'Il dispositivo non è più associato: non è cambiato niente.';

  @override
  String get importDiffSameLength => 'Stessa durata';

  @override
  String get importDiffMatches => 'Coincide';

  @override
  String importDiffVersion(String name) {
    return 'Versione $name';
  }

  @override
  String get importDiffOtherVersion => 'Versione diversa';

  @override
  String importDiffLonger(int n) {
    return '$n s più lungo';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s più corto';
  }

  @override
  String get importWantedLabel => 'Cercavi';

  @override
  String importDownloadNamed(String title, String duration) {
    return 'Scarica $title, $duration';
  }

  @override
  String importManualNamed(String title) {
    return 'Cerca a mano $title';
  }

  @override
  String importSkipNamed(String title) {
    return 'Salta $title';
  }

  @override
  String importMoreResults(String title) {
    return 'Altri risultati per $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani da sistemare',
      one: '1 brano da sistemare',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n da scegliere';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non trovati',
      one: '1 non trovato',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n con errori';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani scelti',
      one: '1 brano scelto',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n da controllare';
  }

  @override
  String get importStatusPaused => 'In pausa';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready brani su $total pronti',
      one: '1 brano su $total pronto',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n in corso';
  }

  @override
  String importStatusToFix(int n) {
    return '$n da sistemare';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sistema $n brani',
      one: 'Sistema 1 brano',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Brani controllati';

  @override
  String get csvImportStartFailed =>
      'Non riesco ad avviare il download: riprova.';

  @override
  String get csvImportSyncFailed => 'Non riesco a controllare le differenze';

  @override
  String get importManualFailed => 'Ricerca non riuscita: riprova.';

  @override
  String get exportifySyncSelectAll => 'Seleziona tutte';

  @override
  String get exportifySyncPickFirst => 'Scegli le playlist';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlist nuove da scegliere',
      one: '1 playlist nuova da scegliere',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlist da scegliere',
      one: '1 playlist da scegliere',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlist scelte su $total nuove',
      one: '1 playlist scelta su $total nuove',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlist scelte su $total',
      one: '1 playlist scelta su $total',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n già aggiornate',
      one: '1 già aggiornata',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '«$title» è di nuovo in libreria';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani nascosti dalla libreria',
      one: '1 brano nascosto dalla libreria',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return 'Ripristina $title';
  }

  @override
  String get dupKeeps => 'Si tiene';

  @override
  String get dupHides => 'Si nasconde';

  @override
  String get dupKeepThis => 'Tieni questo';

  @override
  String dupKeepThisName(String name) {
    return 'Tieni $name';
  }

  @override
  String detailsOf(String name) {
    return 'Dettagli di $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'Altre azioni per $name';
  }

  @override
  String get tagBackupsShortTitle => 'Copie dei file';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copie, $size',
      one: '1 copia, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'L’originale di ogni file riscritto. Si tengono le ultime $count, fino a $size.';
  }

  @override
  String get exportifySyncNewWord => 'Nuova';

  @override
  String dupNameIn(String name, String folder) {
    return '$name nella cartella $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count file non toccati: i brani non sono più nascosti o le copie tenute non ci sono più.',
      one: '1 file non toccato: il brano non è più nascosto o la copia tenuta non c’è più.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem => 'Non riuscito: riprova o cerca a mano';

  @override
  String get importDiffOtherTitle => 'Titolo diverso';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Niente da sincronizzare: $n già aggiornate',
      one: 'Niente da sincronizzare: 1 già aggiornata',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    return '$n in attesa della tua scelta';
  }

  @override
  String get duplicatesDeleteNone =>
      'Nessun file da eliminare: la copia tenuta non c’è più o è lo stesso file.';

  @override
  String get sidebarCollapse => 'Riduci la barra laterale';

  @override
  String get sidebarExpand => 'Allarga la barra laterale';

  @override
  String get shortcutSidebar => 'Riduci o allarga la barra laterale';

  @override
  String get shortcutQueue => 'Mostra o nascondi la coda';

  @override
  String get shortcutFullScreen => 'Schermo intero';

  @override
  String activityMeasure(int done, int total) {
    return 'Misura $done di $total';
  }

  @override
  String get measureNotificationText => 'Ritmo e intensità';

  @override
  String get measureCardTitle => 'Misura di ritmo e intensità';

  @override
  String measureCount(int done, int total) {
    return '$done di $total';
  }

  @override
  String get measureProgressLabel => 'Brani misurati';

  @override
  String get measureNow => 'Misura ora';

  @override
  String get measureRunning => 'Misura in corso.';

  @override
  String get measurePaused => 'In pausa. Il conto resta.';

  @override
  String get measureWaiting =>
      'Parte da sola quando il dispositivo è in carica. Puoi avviarla subito.';

  @override
  String get measureDone => 'Tutti i brani misurabili sono misurati.';

  @override
  String get measureEmpty => 'Non ci sono brani da misurare.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani non si possono misurare',
      one: '1 brano non si può misurare',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Formato non supportato (Opus, WebM)';

  @override
  String get measureBadFile => 'File non leggibile';

  @override
  String get traitIntensity => 'Intensità';

  @override
  String get traitVoice => 'Voce';

  @override
  String get traitLanguage => 'Lingua';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Bassa',
      'medium': 'Media',
      'other': 'Alta',
    });
    return '$_temp0';
  }

  @override
  String get traitSung => 'Cantato';

  @override
  String get traitInstrumental => 'Strumentale';

  @override
  String traitSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'manual': 'a mano',
      'measured': 'misurato',
      'deezer': 'Deezer',
      'lyrics': 'dal testo',
      'other': 'segnalato',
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
      'en': 'Inglese',
      'it': 'Italiano',
      'es': 'Spagnolo',
      'fr': 'Francese',
      'de': 'Tedesco',
      'pt': 'Portoghese',
      'ja': 'Giapponese',
      'ko': 'Coreano',
      'zh': 'Cinese',
      'ru': 'Russo',
      'ar': 'Arabo',
      'hi': 'Hindi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Parte quando lasci stare il telefono. Puoi avviarla subito.';

  @override
  String get measureIdleWaitDesktop =>
      'Parte quando non usi il computer. Puoi avviarla subito.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file non sono raggiungibili ora.',
      one: '1 file non è raggiungibile ora.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm ritmo intensità misurare';

  @override
  String get daylistPreferHint => 'uno basta';

  @override
  String get daylistAvoidChip => 'Evita';

  @override
  String get daylistTempo => 'Ritmo';

  @override
  String get daylistTempoHint => 'battiti al minuto';

  @override
  String get daylistBpmSlow => 'Lento';

  @override
  String get daylistBpmMedium => 'Medio';

  @override
  String get daylistBpmFast => 'Veloce';

  @override
  String get daylistBpmAll => 'Tutti';

  @override
  String daylistBpmUpTo(int max) {
    return 'fino a $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'da $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value o meno';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value o più';
  }

  @override
  String get daylistBpmMinHandle => 'Ritmo minimo';

  @override
  String get daylistBpmMaxHandle => 'Ritmo massimo';

  @override
  String get daylistBpmNoLimit => 'nessun limite';

  @override
  String get daylistIntensityHint => 'anche più di una';

  @override
  String get daylistEra => 'Epoca';

  @override
  String get daylistLyricsLanguage => 'Lingua del testo';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includi i $count brani senza BPM',
      one: 'Includi il brano senza BPM',
      zero: 'Includi i brani senza BPM',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includi i $count brani senza intensità',
      one: 'Includi il brano senza intensità',
      zero: 'Includi i brani senza intensità',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includi i $count brani senza anno',
      one: 'Includi il brano senza anno',
      zero: 'Includi i brani senza anno',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includi i $count brani senza dato sulla voce',
      one: 'Includi il brano senza dato sulla voce',
      zero: 'Includi i brani senza dato sulla voce',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includi i $count brani senza lingua',
      one: 'Includi il brano senza lingua',
      zero: 'Includi i brani senza lingua',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'intensità',
      'era': 'anno',
      'voice': 'dato sulla voce',
      'other': 'lingua',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count senza $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'compresi $count senza $what',
      one: 'compreso 1 senza $what',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'nessuno escluso per dati mancanti';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'brani adatti',
      one: 'brano adatto',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'apri l’elenco';

  @override
  String daylistTooFewNow(int min) {
    return 'Troppo pochi: ne servono $min, la daylist non si crea.';
  }

  @override
  String get daylistOneNotEnough => 'Togliere un solo filtro non basta.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Ritmo',
      'intensity': 'Intensità',
      'era': 'Epoca',
      'voice': 'Voce',
      'other': 'Lingua',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Senza $name: $count';
  }

  @override
  String get daylistDrop => 'Togli';

  @override
  String daylistMeasured(int done, int total) {
    return 'Misurati $done di $total';
  }

  @override
  String get daylistCopy => 'Copia da un’altra fascia';

  @override
  String daylistCopyNote(String slot) {
    return 'Sostituisce generi, evitati e filtri di $slot. Orario, quota e acceso restano.';
  }

  @override
  String get daylistCopyOff => 'fascia spenta';

  @override
  String get daylistAllGenres => 'Tutti i generi';

  @override
  String daylistFilterIntensity(String list) {
    return 'intensità $list';
  }

  @override
  String daylistFilterEra(String list) {
    return 'anni $list';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head e $last';
  }

  @override
  String get daylistNoSuitable => 'Nessun brano adatto';

  @override
  String get daylistNoSuitableHelp =>
      'Allarga i filtri o i generi della fascia.';

  @override
  String get traitsEditTitle => 'Correggi ritmo, voce e lingua';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani scelti',
      one: '1 brano scelto',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Ritmo (BPM)';

  @override
  String get traitsDouble => 'Raddoppia';

  @override
  String get traitsHalve => 'Dimezza';

  @override
  String get traitsLangTwo => 'Lingua, al massimo due';

  @override
  String get traitsBackToAuto => 'Torna automatico';

  @override
  String get traitsAutomatic => 'Automatico';

  @override
  String get traitsKeep => 'Non cambiare';

  @override
  String get traitsDiffer => 'Valori diversi';

  @override
  String get traitsUnknown => 'Non noto';

  @override
  String get traitsBpmError => 'Scrivi un numero fra 30 e 300';

  @override
  String get traitsSaveFailed => 'Correzione non salvata, riprova';

  @override
  String traitsSaveMany(int n) {
    return 'Salva su $n';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n correzioni di ritmo, voce e lingua',
      one: '1 correzione di ritmo, voce e lingua',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Continua in background';

  @override
  String get backgroundEnrichHint =>
      'In carica senza limiti, a batteria fino al 50 %.';

  @override
  String get backgroundEnrichNever => 'Ultima volta in background: mai';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brani completati',
      one: '1 brano completato',
    );
    return 'Ultima volta in background: $when, $_temp0';
  }

  @override
  String get logChipBackground => 'App in background';

  @override
  String get settingsKwO26 =>
      'sottofondo schermo spento carica batteria notifica';

  @override
  String get themeWallpaper => 'Sfondo del PC';

  @override
  String get themeWallpaperHint => 'Segue i colori dello sfondo del computer';
}
