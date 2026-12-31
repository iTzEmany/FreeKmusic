// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'Les modifications restent uniquement dans la bibliothèque ; les fichiers ne sont pas touchés. Vous pouvez le changer dans Paramètres, « Enregistrer les changements dans les fichiers audio ».';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Analyser';

  @override
  String get noTracks =>
      'Aucun titre. Choisissez un dossier et lancez l’analyse.';

  @override
  String get openSettings => 'Ouvrir les paramètres';

  @override
  String get permissionDenied => 'Autorisation de lecture audio refusée';

  @override
  String get permissionExplain =>
      'FreeKmusic a besoin de l’autorisation de lire les fichiers audio pour afficher votre musique.';

  @override
  String get navLibrary => 'Bibliothèque';

  @override
  String get navFavorites => 'Favoris';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSettings => 'Paramètres';

  @override
  String get tracks => 'Titres';

  @override
  String get albums => 'Albums';

  @override
  String get artists => 'Artistes';

  @override
  String get searchHint => 'Rechercher';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get sortBy => 'Trier par';

  @override
  String get addMusicFolder => 'Ajoutez votre dossier de musique';

  @override
  String get addFolder => 'Ajouter un dossier';

  @override
  String get folders => 'Dossiers de musique';

  @override
  String get refreshLibrary => 'Actualiser la bibliothèque';

  @override
  String get removeFolder => 'Retirer le dossier';

  @override
  String get unknownArtist => 'Artiste inconnu';

  @override
  String get unknownAlbum => 'Album inconnu';

  @override
  String get variousArtists => 'Artistes divers';

  @override
  String get play => 'Lire';

  @override
  String get shuffle => 'Aléatoire';

  @override
  String get queue => 'File d’attente';

  @override
  String get nowPlaying => 'Lecture en cours';

  @override
  String get nothingPlaying => 'Aucun titre en cours de lecture';

  @override
  String get mute => 'Muet';

  @override
  String get scanning => 'Analyse en cours…';

  @override
  String get emptyQueue => 'La file d’attente est vide';

  @override
  String get noResults => 'Aucun résultat';

  @override
  String get sortDefault => 'Par défaut';

  @override
  String get sortPersonal => 'Ordre personnel';

  @override
  String get sortTitle => 'Titre';

  @override
  String get sortArtist => 'Artiste';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortYear => 'Année';

  @override
  String get sortAdded => 'Ajoutés récemment';

  @override
  String get sortDuration => 'Durée';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titre',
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
      zero: '0 album',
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
      zero: '0 playlists',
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
      other: '$countString artistes',
      one: '1 artiste',
      zero: '0 artistes',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'Aucun titre';

  @override
  String get addedToFavorites => 'Ajouté aux favoris';

  @override
  String get removedFromFavorites => 'Retiré des favoris';

  @override
  String get undo => 'Annuler';

  @override
  String get favoritesEmptyTitle => 'Aucun favori pour l’instant';

  @override
  String get favoritesEmptyHelp =>
      'Touchez le cœur sur un titre et il apparaîtra ici.';

  @override
  String get openAllTracks => 'Ouvrir tous les titres';

  @override
  String get newPlaylist => 'Nouvelle playlist';

  @override
  String get playlistName => 'Nom de la playlist';

  @override
  String get create => 'Créer';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get rename => 'Renommer';

  @override
  String get noPlaylists => 'Aucune playlist. Créez-en une.';

  @override
  String get addToPlaylist => 'Ajouter à une playlist…';

  @override
  String addedToPlaylist(String name) {
    return 'Ajouté à « $name »';
  }

  @override
  String get addToQueue => 'Ajouter à la file d’attente';

  @override
  String get addedToQueue => 'Ajouté à la file d’attente';

  @override
  String get favorite => 'Favori';

  @override
  String get removeFromFavorites => 'Retirer des favoris';

  @override
  String get removeFromList => 'Retirer';

  @override
  String get editInfo => 'Modifier les données';

  @override
  String get details => 'Détails';

  @override
  String get showInFolder => 'Afficher dans le dossier';

  @override
  String get detailPath => 'Chemin';

  @override
  String get detailFormat => 'Format';

  @override
  String get detailSize => 'Taille';

  @override
  String get detailDuration => 'Durée';

  @override
  String get detailAdded => 'Ajouté le';

  @override
  String get detailPlays => 'Lectures';

  @override
  String get close => 'Fermer';

  @override
  String get fieldTitle => 'Titre';

  @override
  String get fieldArtist => 'Artiste';

  @override
  String get fieldAlbum => 'Album';

  @override
  String get fieldAlbumArtist => 'Artiste de l’album';

  @override
  String get fieldYear => 'Année';

  @override
  String get fieldTrackNumber => 'Numéro de piste';

  @override
  String get fieldGenre => 'Genre';

  @override
  String get restoreFromFile => 'Restaurer depuis les tags du fichier';

  @override
  String get titleRequired => 'Le titre ne peut pas être vide';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get themeNotte => 'Nuit violette';

  @override
  String get themeOled => 'Noir pur';

  @override
  String get settingsTextSize => 'Taille du texte';

  @override
  String get textSmall => 'Petit';

  @override
  String get textNormal => 'Normal';

  @override
  String get textLarge => 'Grand';

  @override
  String get settingsCompact => 'Listes plus serrées';

  @override
  String get settingsReducedMotion => 'Animations réduites';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get rescanNow => 'Chercher de nouveaux titres';

  @override
  String get coverCacheCleared => 'Cache des pochettes vidé';

  @override
  String get settingsOnline => 'En ligne';

  @override
  String get settingsPageAppearance => 'Apparence';

  @override
  String get settingsPagePlayback => 'Lecture';

  @override
  String get settingsPageLibrary => 'Bibliothèque';

  @override
  String get settingsPageOnline => 'En ligne et téléchargements';

  @override
  String get settingsPageNetwork => 'Réseau et appareils';

  @override
  String get settingsPageBackup => 'Sauvegarde';

  @override
  String get settingsPageAdvanced => 'Informations et aide';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders dossiers',
      one: '1 dossier',
      zero: '0 dossier',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks titres',
      one: '1 titre',
      zero: '0 titre',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String summaryTrusted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils',
      one: '1 appareil',
      zero: '0 appareils',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'même volume';

  @override
  String get summaryBackup => 'Exporter et restaurer la bibliothèque';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Ouvrir Lecture';

  @override
  String get autoEnrich => 'Compléter seul les nouveaux titres';

  @override
  String get autoEnrichHint =>
      'Recherche en ligne les métadonnées et les pochettes des nouveaux titres';

  @override
  String get autoLyrics => 'Paroles automatiques';

  @override
  String get autoLyricsHint =>
      'Télécharge les paroles depuis LRCLIB pour les nouveaux titres';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get licenses => 'Licences';

  @override
  String get aboutLicenseGpl => 'Licence : GNU GPLv3';

  @override
  String get removeFromLibrary => 'Retirer de la bibliothèque';

  @override
  String get ignore => 'Ignorer';

  @override
  String get retry => 'Réessayer';

  @override
  String scanFailed(String error) {
    return 'Échec de l’analyse : $error';
  }

  @override
  String playbackError(String reason, String title) {
    return 'Impossible de lire « $title » : $reason';
  }

  @override
  String get reasonFileMissing => 'fichier introuvable';

  @override
  String get reasonUnplayable => 'fichier illisible';

  @override
  String get reasonNotInLibrary => 'titre absent de la bibliothèque';

  @override
  String get reasonOnlineUnavailable => 'titre en ligne non disponible';

  @override
  String get reasonEpisodeUnavailable =>
      'épisode non disponible, vérifie la connexion';

  @override
  String get reasonAgeRestricted =>
      'restreint aux mineurs, aucune piste audio trouvée';

  @override
  String get searchWeb => 'Rechercher des infos sur le web';

  @override
  String get enrichPreviewTitle => 'Aperçu des informations';

  @override
  String get apply => 'Appliquer';

  @override
  String get nothingFound => 'Aucune information trouvée';

  @override
  String get userEditedLocked => 'Modifié par vous : ne sera pas écrasé';

  @override
  String get fieldCover => 'Pochette';

  @override
  String get fieldLyrics => 'Paroles';

  @override
  String get fieldCuriosity => 'Anecdotes';

  @override
  String get enrichAlbum => 'Enrichir l’album';

  @override
  String get enrichLibrary => 'Compléter les données de tous les titres';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated mis à jour, $notFound introuvables';
  }

  @override
  String get enrichBusy => 'Un enrichissement est déjà en cours';

  @override
  String get enrichNothingToDo =>
      'Rien à compléter : il ne manque rien aux morceaux';

  @override
  String get serviceUnavailable => 'Service indisponible, réessayez plus tard';

  @override
  String get lyrics => 'Paroles';

  @override
  String get searchLyrics => 'Rechercher les paroles';

  @override
  String get noLyrics => 'Aucune parole disponible';

  @override
  String get lyricsNotFound => 'Paroles introuvables';

  @override
  String get copy => 'Copier';

  @override
  String get copied => 'Copié';

  @override
  String get sourceWikipedia => 'Source : Wikipédia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Rechercher ou coller un lien';

  @override
  String get ytDownload => 'Télécharger';

  @override
  String get listenAction => 'Écouter';

  @override
  String get ytAlreadyInLibrary => 'Déjà dans la bibliothèque';

  @override
  String get ytNoResults => 'Aucun résultat';

  @override
  String get ytDownloading => 'Téléchargement en cours';

  @override
  String get ytErrUnavailable => 'Vidéo indisponible (âge/région/privée)';

  @override
  String get ytErrNetwork => 'Réseau indisponible';

  @override
  String get ytErrChanged =>
      'YouTube a changé quelque chose : mettez à jour l’application ou le paquet';

  @override
  String get ytNoFolder => 'Ajoutez d’abord un dossier de musique';

  @override
  String get ytLegal =>
      'Usage personnel uniquement. Respectez les droits d’auteur et les conditions d’utilisation de YouTube.';

  @override
  String get useDefaultFolder => 'Utiliser le dossier Musique de l’appareil';

  @override
  String get ytErrToolMissing =>
      'yt-dlp introuvable : installez-le (pip install -U yt-dlp) puis réessayez';

  @override
  String get ytErrRateLimited =>
      'YouTube demande de ralentir : réessayez dans quelques minutes';

  @override
  String get playlistChangeCover => 'Changer la pochette';

  @override
  String get playlistRemoveCover => 'Retirer la pochette';

  @override
  String get coverTooLarge => 'Image trop volumineuse (max 4 MB)';

  @override
  String get addSongs => 'Ajouter des titres';

  @override
  String addNSongs(int count) {
    return 'Ajouter ($count)';
  }

  @override
  String get allSongsInPlaylist => 'Tous les titres sont déjà dans la playlist';

  @override
  String get shareTitle => 'Connexion manuelle';

  @override
  String get shareAll => 'Toute la bibliothèque';

  @override
  String get sharePick => 'Choisir des titres';

  @override
  String get shareStart => 'Démarrer le partage';

  @override
  String get shareStop => 'Arrêter';

  @override
  String get shareActive => 'Partage actif';

  @override
  String get shareAddress => 'Adresse';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Se connecter';

  @override
  String shareDownloadSelected(int count) {
    return 'Télécharger la sélection ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Titre $done sur $total';
  }

  @override
  String shareDone(int count) {
    return '$count titres reçus';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Connecté à $name';
  }

  @override
  String get shareErrUnreachable =>
      'Appareil injoignable : vérifiez l’adresse et le Wi-Fi';

  @override
  String get shareErrPin => 'PIN incorrect';

  @override
  String get shareErrBlocked =>
      'Trop de tentatives : réessayez dans une minute';

  @override
  String get shareErrNotCodecore => 'Ce n’est pas un appareil FreeKmusic';

  @override
  String get shareErrFailed =>
      'Échec du transfert. Vérifiez la connexion et réessayez.';

  @override
  String get shareNoNetwork => 'Aucun réseau local trouvé';

  @override
  String get shareFirewall =>
      'Windows peut demander l’autorisation du pare-feu lors du premier partage.';

  @override
  String get shareHint =>
      'Démarrez ici, puis saisissez l’adresse et le PIN sur l’autre appareil. Même Wi-Fi.';

  @override
  String get shareAction => 'Partager';

  @override
  String get shareCopied => 'Texte copié dans le presse-papiers';

  @override
  String get sendToDeviceMenu => 'Envoyer à un appareil';

  @override
  String get shareDeviceName => 'Nom de l’appareil';

  @override
  String get sleepTimer => 'Minuteur d’arrêt';

  @override
  String sleepMinutes(int count) {
    return '$count minutes';
  }

  @override
  String get sleepEndOfTrack => 'À la fin du titre';

  @override
  String get sleepCancel => 'Annuler le minuteur';

  @override
  String get pause => 'Pause';

  @override
  String get nextTrack => 'Titre suivant';

  @override
  String get previousTrack => 'Titre précédent';

  @override
  String get repeat => 'Répéter';

  @override
  String get repeatModeOff => 'Répéter : désactivé';

  @override
  String get repeatModeAll => 'Répéter : tout';

  @override
  String get repeatModeOne => 'Répéter : titre';

  @override
  String get back => 'Retour';

  @override
  String get seekPosition => 'Position dans le morceau';

  @override
  String get normalizeVolume => 'Même volume pour tous les titres';

  @override
  String get normalizeVolumeHint => 'Égalise les titres enregistrés plus fort';

  @override
  String get searchingDevices => 'Recherche d’appareils sur le réseau…';

  @override
  String get noDevicesHint =>
      'Aucun appareil trouvé. Sur l’autre appareil, ouvrez l’appli sur le même réseau et activez-y « Recevoir depuis le réseau local ».';

  @override
  String sendToDevice(String name) {
    return 'Envoyer à $name';
  }

  @override
  String offerSent(String name) {
    return 'Demande envoyée à $name';
  }

  @override
  String get offerChooseFirst => 'Choisissez d’abord les titres à envoyer';

  @override
  String get sentRequests => 'Demandes envoyées';

  @override
  String get receivedRequests => 'Demandes reçues';

  @override
  String get offerPending => 'En attente de réponse';

  @override
  String get offerAccepted => 'Acceptée';

  @override
  String get offerDeclined => 'Refusée';

  @override
  String get offerCancelled => 'Annulée';

  @override
  String get offerExpired => 'Expirée';

  @override
  String get offerDone => 'Terminée';

  @override
  String get offerFailed => 'Échec';

  @override
  String incomingTitle(String name) {
    return '$name souhaite vous envoyer des titres';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count titres, $size MB';
  }

  @override
  String get accept => 'Accepter';

  @override
  String get decline => 'Refuser';

  @override
  String receivingProgress(int done, int total) {
    return 'Réception $done/$total';
  }

  @override
  String get receiveFromLan => 'Recevoir depuis le réseau local';

  @override
  String get receiveFromLanHint =>
      'Rend l’appareil visible et reçoit les demandes même en arrière-plan. Sur Android, une notification permanente permet de le désactiver';

  @override
  String get receiveServiceTitle => 'FreeKmusic est visible sur le réseau';

  @override
  String get receiveServiceText =>
      'Prêt à recevoir des titres des appareils à proximité';

  @override
  String get receiveServiceDisable => 'Désactiver';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'En attente de l’acceptation de $name…';
  }

  @override
  String jamDeclined(String name) {
    return '$name a refusé la Jam';
  }

  @override
  String jamBusy(String name) {
    return '$name a déjà une Jam en cours';
  }

  @override
  String get jamUnreachable => 'Appareil injoignable';

  @override
  String jamIncomingTitle(String name) {
    return '$name souhaite démarrer une Jam';
  }

  @override
  String get jamIncomingBody =>
      'Écoutez ensemble depuis une file d’attente partagée.';

  @override
  String get jamQueue => 'File d’attente partagée';

  @override
  String get jamModeHost => 'File de l’hôte';

  @override
  String get jamModeTogether => 'File commune';

  @override
  String get jamModeGuestHint => 'L’hôte choisit le mode de la file';

  @override
  String get jamSuggested => 'Suggéré';

  @override
  String get jamEmpty =>
      'Ajoutez des titres à la file depuis la bibliothèque ou la recherche';

  @override
  String jamOnlineFailed(String title) {
    return 'Impossible d’ajouter « $title » à la Jam';
  }

  @override
  String jamAddedBy(String name) {
    return 'ajouté par $name';
  }

  @override
  String get jamJumpHere => 'Passer ici';

  @override
  String get jamYou => 'vous';

  @override
  String get jamGuest => 'Invité';

  @override
  String get jamAddToJam => 'Ajouter à la Jam';

  @override
  String jamAdded(int count) {
    return 'Ajoutés à la Jam : $count';
  }

  @override
  String get jamOutput => 'Sortie audio';

  @override
  String get jamOutputHere => 'Cet appareil';

  @override
  String get jamEnd => 'Terminer la Jam';

  @override
  String get jamLeave => 'Quitter la Jam';

  @override
  String get jamEnded => 'La Jam est terminée';

  @override
  String get jamLost => 'Connexion perdue';

  @override
  String get jamNothingPlaying => 'Rien en cours de lecture';

  @override
  String get jamUnavailable => 'Indisponible';

  @override
  String get jamPlaying => 'La Jam est active';

  @override
  String get jamOpen => 'Ouvrir la Jam';

  @override
  String jamSynced(int ms) {
    return 'Synchronisé, décalage $ms ms';
  }

  @override
  String get jamSyncing => 'Synchronisation du son…';

  @override
  String get renamePlaylist => 'Renommer la playlist';

  @override
  String get confirmRemoveFolderTitle => 'Retirer le dossier ?';

  @override
  String get confirmClearCoversTitle => 'Vider le cache des pochettes ?';

  @override
  String get confirmClearCoversBody =>
      'Les pochettes seront recréées à la prochaine analyse.';

  @override
  String get confirmRestoreTitle => 'Restaurer depuis les tags du fichier ?';

  @override
  String get confirmRestoreBody =>
      'Vos modifications de ce titre seront remplacées par les données du fichier.';

  @override
  String get removedFromPlaylist => 'Retiré de la playlist';

  @override
  String get removedFromQueue => 'Retiré de la file d’attente';

  @override
  String get ytSearchPrompt => 'Recherchez un titre ou collez un lien';

  @override
  String get loadFailed => 'Impossible de charger les données. Réessayez.';

  @override
  String get artistLoadingSongs => 'Chargement des titres…';

  @override
  String get artistTopMissing => 'Top indisponible';

  @override
  String get navHome => 'Accueil';

  @override
  String get navSearch => 'Rechercher';

  @override
  String get devicesTitle => 'Appareils';

  @override
  String get devicesJamActive => 'Jam active';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n personnes',
      one: 'Jam, 1 personne',
      zero: 'Jam, 0 personnes',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Recevoir depuis le réseau local';

  @override
  String get devicesVisibleHint =>
      'Pour recevoir des titres ou lancer une Jam, les autres appareils doivent pouvoir vous voir sur le réseau.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Envoyer';

  @override
  String get devicesMore => 'IP, PIN et réception';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n personnes',
      one: '1 personne',
      zero: '0 personne',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'Lecture depuis';

  @override
  String get playContextSearch => 'Recherche';

  @override
  String get allTracks => 'Tous les titres';

  @override
  String get trackInfo => 'Détails';

  @override
  String get searchCuriosity => 'Rechercher des anecdotes';

  @override
  String get copyLink => 'Copier le lien';

  @override
  String get moreActions => 'Autres actions';

  @override
  String get sleepChipEnd => 'fin du titre';

  @override
  String get yourLibrary => 'Votre bibliothèque';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Playlist de $n titres',
      one: 'Playlist de 1 titre',
      zero: 'Playlist de 0 titre',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Écoutés récemment';

  @override
  String get sortAddedRecently => 'Ajoutés récemment';

  @override
  String get sortTitleAToZ => 'Titre A–Z';

  @override
  String get sortMostPlayed => 'Les plus écoutés';

  @override
  String get sortTrackCount => 'Nombre de titres';

  @override
  String get sortAscending => 'Croissant';

  @override
  String get sortDescending => 'Décroissant';

  @override
  String get viewAsGrid => 'Afficher en grille';

  @override
  String get viewAsList => 'Afficher en liste';

  @override
  String get kindAlbum => 'Album';

  @override
  String get kindArtist => 'Artiste';

  @override
  String get kindPlaylist => 'Playlist';

  @override
  String discN(int n) {
    return 'Disque $n';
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
  String get mostPlayed => 'Les plus écoutés';

  @override
  String get albumsSection => 'Albums';

  @override
  String get editOrder => 'Modifier l’ordre';

  @override
  String get finishEditing => 'Terminé';

  @override
  String get removeFromPlaylistAction => 'Retirer de la playlist';

  @override
  String get noTracksInPlaylist => 'Cette playlist est vide';

  @override
  String get greetingMorning => 'Bonjour';

  @override
  String get greetingAfternoon => 'Bon après-midi';

  @override
  String get greetingEvening => 'Bonsoir';

  @override
  String get resumeAreaTrack => 'Titre';

  @override
  String get homeResume => 'Reprendre';

  @override
  String get homeTopTracks => 'Les plus écoutés';

  @override
  String get homeRediscover => 'À redécouvrir';

  @override
  String get homeShuffleAll => 'Tout en aléatoire';

  @override
  String homeShuffleAllSub(String tracks, String hours) {
    return '$tracks, $hours';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures',
      one: '1 heure',
      zero: 'moins d’une heure',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Ajoutés depuis peu';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Titre $n sur $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source : titre $n sur $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il reste $count min',
      one: 'il reste 1 min',
      zero: 'il reste 0 min',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Afficher les titres ajoutés récemment';

  @override
  String get showAll => 'Tous';

  @override
  String get recentSearches => 'Recherches récentes';

  @override
  String get genresTitle => 'Genres';

  @override
  String get gotIt => 'Compris';

  @override
  String get searchEmptyLibrary => 'Aucun résultat dans la bibliothèque';

  @override
  String get ytInfoTooltip => 'Informations sur l’utilisation';

  @override
  String removeRecentSearch(String query) {
    return 'Retirer « $query » des recherches récentes';
  }

  @override
  String get groupGoTo => 'Aller à';

  @override
  String get goToAlbum => 'Aller à l’album';

  @override
  String get goToArtist => 'Aller à l’artiste';

  @override
  String get groupQueue => 'File d’attente';

  @override
  String get groupCollection => 'Collection';

  @override
  String get groupEdit => 'Modifier';

  @override
  String get groupOther => 'Autre';

  @override
  String get queueNowPlaying => 'Lecture en cours';

  @override
  String get queueNext => 'À suivre';

  @override
  String get queueClear => 'Vider';

  @override
  String get queueCleared => 'File d’attente vidée';

  @override
  String get jamHostTag => 'hôte';

  @override
  String get jamSeekInvalid => 'Position non valide pour ce titre';

  @override
  String get jamEndConfirmTitle => 'Terminer la Jam pour tous ?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Les $n invités seront déconnectés et la file partagée sera fermée.',
      one: 'L’invité sera déconnecté et la file partagée sera fermée.',
      zero: 'La file partagée sera fermée.',
    );
    return '$_temp0';
  }

  @override
  String get jamEndConfirmAction => 'Terminer';

  @override
  String jamParticipantsLabel(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n participants : $names',
      one: '1 participant : $names',
      zero: '0 participants : $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'Aucune Jam en cours';

  @override
  String get activityTitle => 'Activité';

  @override
  String activityScan(int done, int total) {
    return 'Analyse : $done sur $total';
  }

  @override
  String get activityScanIdle => 'Analyse en cours';

  @override
  String activityEnrich(int done, int total) {
    return 'Enrichissement : $done sur $total';
  }

  @override
  String activityDownload(String title) {
    return 'Téléchargement, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Envoi à $name, $n titres';
  }

  @override
  String get activityNone => 'Aucune activité';

  @override
  String get importPhaseSearching => 'Recherche…';

  @override
  String importPhaseDownloading(int percent) {
    return 'Téléchargement $percent %';
  }

  @override
  String get importPhaseRetry => 'Nouvel essai sous peu';

  @override
  String get importPhaseEnriching => 'Enrichissement…';

  @override
  String get importPhaseDownloadStart => 'Téléchargement…';

  @override
  String get importFilterAll => 'Tous';

  @override
  String get importFilterActive => 'En cours';

  @override
  String get importFilterProblems => 'À régler';

  @override
  String get importFilterDone => 'Faits';

  @override
  String get importRowsNone => 'Aucun titre ici';

  @override
  String get activityLog => 'Journal';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées',
      one: '1 entrée',
      zero: 'Vide',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Rien à afficher pour l’instant';

  @override
  String logImport(String name) {
    return 'Import « $name »';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done sur $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'YouTube demande une pause : reprise à $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'Pas de réseau : nouvel essai à $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Importation « $name » en pause';
  }

  @override
  String get downloadsNotificationTitle => 'Téléchargements en cours';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n activités en cours';
  }

  @override
  String get removeAll => 'Tout retirer';

  @override
  String get csvImportMenu => 'Importer depuis Exportify (CSV)';

  @override
  String get csvImportIntroTitle => 'Importer une playlist';

  @override
  String get csvImportStep2 =>
      'Appuyez sur « Get Started » et connectez-vous avec votre compte Spotify.';

  @override
  String get csvImportNote =>
      'FreeKmusic recherche les titres dans votre bibliothèque et télécharge les autres depuis YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Seuls les titres déjà présents dans votre bibliothèque seront liés.';

  @override
  String get csvImportCopy => 'Copier l’adresse';

  @override
  String get csvImportCopied => 'Adresse copiée';

  @override
  String get csvImportPick => 'Choisir un fichier';

  @override
  String get csvImportNotExportify =>
      'Format non reconnu. Choisissez un CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) ou une playlist M3U/M3U8/XSPF.';

  @override
  String get csvImportReadFailed => 'Impossible de lire le fichier.';

  @override
  String get csvImportPreviewTitle => 'Importer la playlist';

  @override
  String get csvImportName => 'Nom de la playlist';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total titres, $known déjà dans la bibliothèque, $todo à télécharger';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n lignes ignorées (podcasts ou fichiers locaux)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Durée estimée : environ $minutes min';
  }

  @override
  String get csvImportExists => 'Une playlist portant ce nom existe déjà';

  @override
  String get csvImportUpdate =>
      'Mettre à jour l’existante (n’ajoute que les nouveaux titres)';

  @override
  String get csvImportNew => 'Créer une nouvelle playlist';

  @override
  String get csvImportGo => 'Importer';

  @override
  String get csvImportStarted =>
      'Importation lancée : suivez-la dans le Centre d’activité';

  @override
  String activityImport(String name, int done, int total) {
    return 'Importation « $name » : $done sur $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Importation « $name » : en pause, $done sur $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing introuvables',
      one: '1 introuvable',
      zero: '0 introuvables',
    );
    return 'Importation : $done sur $total, $review à vérifier, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing introuvables',
      one: '1 introuvable',
      zero: '0 introuvables',
    );
    return 'Importation en pause : $done sur $total, $review à vérifier, $_temp0';
  }

  @override
  String get csvImportReview => 'Revoir';

  @override
  String get csvImportResume => 'Reprendre';

  @override
  String get csvImportPause => 'Pause';

  @override
  String get csvImportCancelTitle => 'Annuler l’importation ?';

  @override
  String get csvImportCancelBody =>
      'Les titres déjà téléchargés restent dans la playlist.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added ajoutés',
      one: '1 ajouté',
      zero: '0 ajoutés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing introuvables',
      one: '1 introuvable',
      zero: '0 introuvables',
    );
    return 'Importation terminée : $_temp0, $review à vérifier, $_temp1';
  }

  @override
  String get csvImportFailing =>
      'Trop d’erreurs consécutives : importation en pause';

  @override
  String get csvImportReviewTitle => 'À régler';

  @override
  String get csvImportRetryAll => 'Tout réessayer';

  @override
  String get csvImportSkip => 'Passer';

  @override
  String get csvImportManual => 'Rechercher manuellement';

  @override
  String get csvImportNothing => 'Rien à revoir.';

  @override
  String get csvImportDownload => 'Télécharger';

  @override
  String get csvImportCancelGo => 'Annuler l’importation';

  @override
  String get exportLog => 'Exporter le diagnostic';

  @override
  String get exportLogHint =>
      'Fichier texte sans chemins personnels, adresses réseau ni PIN';

  @override
  String get exportLogDebugOnly =>
      'Disponible uniquement dans la version installée (en debug, le Fichier de diagnostic n’est pas écrit)';

  @override
  String get exportLogNone => 'Aucun diagnostic à exporter pour l’instant';

  @override
  String get exportLogSaved => 'Diagnostic enregistré';

  @override
  String get exportLogFailed => 'Impossible d’enregistrer le diagnostic';

  @override
  String get exportPlaylist => 'Exporter…';

  @override
  String get exportPlaylistTitle => 'Exporter la playlist';

  @override
  String get exportRelativePaths => 'Chemins relatifs';

  @override
  String get exportRelativeHint =>
      'Relatifs au dossier commun des titres : enregistrez-y le fichier';

  @override
  String get exportAction => 'Exporter';

  @override
  String get exportSaved => 'Playlist exportée';

  @override
  String get exportEmpty => 'La playlist est vide';

  @override
  String get exportFailed => 'Impossible d’exporter la playlist. Réessayez.';

  @override
  String get ytErrToolOutdated =>
      'yt-dlp est trop ancien : mettez-le à jour (Paramètres, En ligne et téléchargements, Téléchargements depuis YouTube, Mettre à jour) et réessayez';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'yt-dlp $version est trop ancien : les téléchargements pourraient ne pas fonctionner';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp introuvable';

  @override
  String get ytDlpUpdate => 'Mettre à jour';

  @override
  String ytDlpUpdating(int percent) {
    return 'Mise à jour… $percent %';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Mis à jour vers la version $version';
  }

  @override
  String get ytDlpTooOld => 'Trop ancien : appuyez sur Mettre à jour';

  @override
  String get ytDlpUpdateErrNetwork =>
      'Échec de la mise à jour : réseau injoignable';

  @override
  String get ytDlpUpdateErrHash =>
      'Mise à jour annulée : le fichier téléchargé n’a pas réussi la vérification d’intégrité';

  @override
  String get ytDlpUpdateErrOther =>
      'Échec de la mise à jour (détails dans le Fichier de diagnostic)';

  @override
  String get downloadParallel => 'Téléchargements simultanés';

  @override
  String get downloadParallelHint =>
      'Plus à la fois, c’est plus rapide, mais YouTube peut demander de ralentir';

  @override
  String get downloadRateLimit => 'Limite de vitesse';

  @override
  String get downloadRateNone => 'Aucune';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Vider le cache des recherches';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recherches enregistrées',
      one: '1 recherche enregistrée',
      zero: 'Vide',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Cache vidé';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Durée différente : $found au lieu de $wanted';
  }

  @override
  String get csvImportKeep => 'Garder celui-ci';

  @override
  String get csvImportTooBig =>
      'Le fichier est trop volumineux pour une playlist (5 MB et 10 000 titres maximum)';

  @override
  String get csvImportPlanned =>
      'Correspondances prêtes : vérifiez-les et téléchargez';

  @override
  String get csvImportLinkOnly => 'Lier uniquement (aucun téléchargement)';

  @override
  String get csvImportLinkOnlyHint =>
      'Crée la playlist avec ce que vous avez déjà, sans plus';

  @override
  String get csvImportPlanFirst => 'Vérifier avant de télécharger';

  @override
  String get csvImportPlanFirstHint =>
      'Recherche tout, puis vous choisissez quoi télécharger';

  @override
  String get csvImportPlanTitle => 'Correspondances';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Télécharger $n titres',
      one: 'Télécharger 1 titre',
      zero: 'Télécharger 0 titre',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'déjà téléchargé';

  @override
  String get csvImportPlanEmpty => 'Rien à télécharger';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres à télécharger',
      one: '1 titre à télécharger',
      zero: '0 titre à télécharger',
    );
    return 'Correspondances prêtes : $_temp0';
  }

  @override
  String get settingsAdvanced => 'Avancé';

  @override
  String get importSureThreshold =>
      'Importation : quand faire confiance sans demander';

  @override
  String get importSureThresholdHint =>
      'Au-dessus de ce score, un titre importé est téléchargé sans demander';

  @override
  String get importReviewThreshold =>
      'Importation : quand demander confirmation';

  @override
  String get importReviewThresholdHint =>
      'Entre ce score et le score sûr, le titre va dans « À vérifier » ; en dessous, dans « Introuvables »';

  @override
  String get importThresholdsReset => 'Valeurs par défaut de l’importation';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Durée estimée : environ $hours h $minutes min';
  }

  @override
  String csvImportBlocks(int size) {
    return 'Importer par blocs de $size';
  }

  @override
  String csvImportBigWarning(int n) {
    return '$n titres à télécharger : cela prendra des heures. Par blocs, l’un après l’autre, l’ordre de la playlist reste correct et vous pouvez vous arrêter entre deux blocs.';
  }

  @override
  String get etaLessThanMinute => 'moins de 1 min';

  @override
  String etaMinutes(int minutes) {
    return 'environ $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'environ $hours h $minutes min';
  }

  @override
  String get csvImportOwnFolder => 'Dossier pour cette playlist';

  @override
  String get csvImportOwnFolderHint =>
      'Enregistre les titres téléchargés dans un sous-dossier portant le nom de la playlist';

  @override
  String get csvImportNumberFiles => 'Numéroter les fichiers';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Artiste - Titre : le dossier se lit dans le bon ordre, même en dehors de FreeKmusic';

  @override
  String get csvImportFetchCovers => 'Rechercher les pochettes';

  @override
  String get csvImportFetchCoversHint =>
      'Après chaque téléchargement, recherche la pochette de l’album sur iTunes (album et artiste du fichier)';

  @override
  String get csvImportExport => 'Exporter le résultat';

  @override
  String get csvImportExported => 'Résultat enregistré';

  @override
  String get csvOutHeaderRow => 'Ligne';

  @override
  String get csvOutHeaderTitle => 'Titre';

  @override
  String get csvOutHeaderArtists => 'Artistes';

  @override
  String get csvOutHeaderAlbum => 'Album';

  @override
  String get csvOutHeaderDuration => 'Durée (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Résultat';

  @override
  String get csvOutHeaderNote => 'Motif';

  @override
  String get csvOutHeaderVideo => 'Vidéo choisie';

  @override
  String get csvOutHeaderScore => 'Score';

  @override
  String get importStatusPending => 'À rechercher';

  @override
  String get importStatusQueued => 'En attente';

  @override
  String get importStatusDownloaded => 'Téléchargé';

  @override
  String get importStatusLinked => 'Déjà dans la bibliothèque';

  @override
  String get importStatusReview => 'À vérifier';

  @override
  String get importStatusNotFound => 'Introuvable';

  @override
  String get importStatusFailed => 'Erreur';

  @override
  String get importStatusSkipped => 'Ignoré';

  @override
  String get importStatusPlanned => 'Planifié';

  @override
  String get importStatusRemoved => 'Retiré de la source';

  @override
  String get importNoteNoResults => 'Aucun résultat';

  @override
  String get importNoteLowScore => 'Correspondance peu sûre';

  @override
  String get importNoteLinkOnly => 'Liaison seule : non recherché';

  @override
  String get importNoteYoutubeOff => 'Téléchargement désactivé';

  @override
  String get importNoteDownloadFailed => 'Échec du téléchargement';

  @override
  String get importNoteLengthOff => 'Durée différente de celle du fichier';

  @override
  String get importNoteUnchanged => 'Déjà dans la playlist';

  @override
  String get csvImportSync => 'Synchroniser';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added nouveaux, $removed retirés de la playlist (les fichiers restent)';
  }

  @override
  String get csvImportSyncChecking => 'Vérification des différences…';

  @override
  String get playbackSpeed => 'Vitesse de lecture';

  @override
  String get playbackSpeedHint =>
      'La hauteur du son reste inchangée. Le minuteur d’arrêt compte le temps réel, pas celui du titre.';

  @override
  String resumeFrom(String time) {
    return 'reprendre à $time';
  }

  @override
  String get restartFromBeginning => 'Recommencer depuis le début';

  @override
  String get previewTrack => 'Aperçu de 20 s';

  @override
  String get equalizer => 'Égaliseur';

  @override
  String get eqOutputSpeaker => 'Haut-parleur';

  @override
  String get eqOutputHeadphones => 'Casque';

  @override
  String get eqHint =>
      'Chaque sortie mémorise sa courbe : elle change toute seule quand vous branchez un casque.';

  @override
  String get eqPresetFlat => 'Plat';

  @override
  String get eqPresetBass => 'Basses';

  @override
  String get eqPresetVoice => 'Voix';

  @override
  String get eqPresetTreble => 'Aigus';

  @override
  String get eqPresetCustom => 'Personnalisé';

  @override
  String get eqReset => 'Réinitialiser';

  @override
  String get eqWaiting =>
      'Les bandes apparaissent au démarrage du premier titre.';

  @override
  String get eqUnavailable =>
      'L’égaliseur n’est pas disponible sur cet appareil.';

  @override
  String get transitionMode => 'Entre deux titres';

  @override
  String get transitionNormal => 'Normal';

  @override
  String get transitionGapless => 'Sans pause';

  @override
  String get transitionCrossfade => 'Fondu enchaîné';

  @override
  String get transitionHint =>
      'Le mode Sans pause fonctionne mieux avec des titres du même format (par exemple tous en FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Durée du fondu enchaîné : $seconds s';
  }

  @override
  String get crossfadePlainInAlbum => 'Pas de fondu dans un même album';

  @override
  String get crossfadePlainInAlbumHint =>
      'Dans un album, les titres s’enchaînent sans pause et sans chevauchement.';

  @override
  String get selectedRow => 'Sélectionné';

  @override
  String selectedRowAt(int position) {
    return 'Sélectionné, numéro $position';
  }

  @override
  String get curiositySong => 'Sur le morceau';

  @override
  String get curiosityArtist => 'Sur l’artiste';

  @override
  String get showMore => 'Tout afficher';

  @override
  String get showLess => 'Afficher moins';

  @override
  String get curiosityNoSong => 'Aucune page sur ce morceau';

  @override
  String get curiosityNoArtist => 'Aucune page sur l’artiste';

  @override
  String get themeNew => 'Créer votre thème';

  @override
  String get themeEdit => 'Modifier';

  @override
  String get themeDuplicate => 'Dupliquer';

  @override
  String get themeDelete => 'Supprimer';

  @override
  String get themeExport => 'Exporter';

  @override
  String get themeImport => 'Importer un thème';

  @override
  String get themeName => 'Nom du thème';

  @override
  String get themeBase => 'Partir de';

  @override
  String get themeModeSimple => 'Simple';

  @override
  String get themeModeAdvanced => 'Avancé';

  @override
  String get themeSave => 'Enregistrer';

  @override
  String get themeEditorTitle => 'Thème personnalisé';

  @override
  String get themeDiscardTitle => 'Abandonner les modifications ?';

  @override
  String get themeDiscardBody =>
      'Les modifications de ce thème ne sont pas enregistrées.';

  @override
  String get themeDiscard => 'Abandonner';

  @override
  String get smartDiscardBody =>
      'Les modifications de cette playlist n’ont pas été enregistrées.';

  @override
  String get themePreview => 'Aperçu';

  @override
  String get themeResetColor => 'Rétablir la couleur';

  @override
  String get themeContrastTitle => 'Lisibilité';

  @override
  String get themeContrastLow => 'Peu lisible';

  @override
  String get themeContrastOk => 'Lisible';

  @override
  String get themeFix => 'Corriger';

  @override
  String get themeSaved => 'Thème enregistré';

  @override
  String get themeLimit => 'Vous avez déjà 20 thèmes : supprimez-en un';

  @override
  String get themeImported => 'Thème importé';

  @override
  String get themeImportFailed => 'Le fichier n’est pas un thème valide';

  @override
  String get themeDeleted => 'Thème supprimé';

  @override
  String get tokenBg => 'Arrière-plan';

  @override
  String get tokenSurface1 => 'Surface 1';

  @override
  String get tokenSurface2 => 'Surface 2';

  @override
  String get tokenSurface3 => 'Surface 3';

  @override
  String get tokenAccent => 'Accent';

  @override
  String get tokenAccentSoft => 'Accent doux';

  @override
  String get tokenOnAccent => 'Texte sur l’accent';

  @override
  String get tokenText => 'Texte';

  @override
  String get tokenTextMuted => 'Texte secondaire';

  @override
  String get tokenTextFaint => 'Texte discret';

  @override
  String get tokenHero => 'Fond du lecteur';

  @override
  String get tokenError => 'Erreur';

  @override
  String get pickerHue => 'Teinte';

  @override
  String get pickerSv => 'Saturation et luminosité';

  @override
  String get pickerAlpha => 'Transparence';

  @override
  String get pickerHex => 'Code couleur';

  @override
  String get pickerInvalid => 'Code non valide';

  @override
  String get pickerRecent => 'Utilisées récemment';

  @override
  String get contrastTextBg => 'Texte sur arrière-plan';

  @override
  String get contrastMutedSurface => 'Texte secondaire sur surface';

  @override
  String get contrastOnAccent => 'Texte sur l’accent';

  @override
  String get contrastAccentBg => 'Accent sur l’arrière-plan';

  @override
  String get contrastDangerSurface => 'Danger sur surface';

  @override
  String get themeBackground => 'Arrière-plan des pages';

  @override
  String get bgSolid => 'Couleur unie';

  @override
  String get bgGradient => 'Dégradé';

  @override
  String get bgImage => 'Image';

  @override
  String get bgGradientEnd => 'Couleur finale';

  @override
  String get bgAngle => 'Direction';

  @override
  String get bgPickImage => 'Choisir une image…';

  @override
  String get bgRemoveImage => 'Retirer l’image';

  @override
  String get bgDim => 'Assombrissement';

  @override
  String get bgBlur => 'Flou';

  @override
  String get bgCoverBackdrop => 'Lecture : teinte de la pochette';

  @override
  String get blurredChrome => 'Barres floutées';

  @override
  String get blurredChromeHint => 'Dock et en-têtes avec un effet verre';

  @override
  String get bgImageFailed =>
      'Impossible d’utiliser l’image. Choisissez-en une autre.';

  @override
  String themeCopyName(String name) {
    return '$name (copie)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '1 sélectionné',
      zero: '0 sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get exitSelection => 'Quitter la sélection';

  @override
  String get bulkActions => 'Actions';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ajoutés à la file d’attente',
      one: '1 titre ajouté à la file d’attente',
      zero: '0 titre ajouté à la file d’attente',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ajoutés à « $name »',
      one: '1 titre ajouté à « $name »',
      zero: '0 titre ajouté à « $name »',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added ajoutés à « $name », $skipped déjà présents';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'Ils étaient déjà tous dans « $name »';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ajoutés aux favoris',
      one: '1 titre ajouté aux favoris',
      zero: '0 titre ajouté aux favoris',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés des favoris',
      one: '1 titre retiré des favoris',
      zero: '0 titre retiré des favoris',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Ajouter aux favoris';

  @override
  String get bulkRemoveFromFavorites => 'Retirer des favoris';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retirer $count titres de la playlist ?',
      one: 'Retirer 1 titre de la playlist ?',
      zero: 'Retirer 0 titre de la playlist ?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'Les fichiers et la bibliothèque ne sont pas modifiés.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés',
      one: '1 titre retiré',
      zero: '0 titre retiré',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retirer $count titres de la bibliothèque ?',
      one: 'Retirer 1 titre de la bibliothèque ?',
      zero: 'Retirer 0 titre de la bibliothèque ?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'Les fichiers n’existent plus : ils disparaissent seulement de la bibliothèque (les favoris et playlists de ces titres seront perdus).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés de la bibliothèque',
      one: '1 titre retiré de la bibliothèque',
      zero: '0 titre retiré de la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count téléchargements lancés',
      one: '1 téléchargement lancé',
      zero: '0 téléchargement lancé',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started téléchargements lancés, $skipped déjà dans la bibliothèque ou en cours';
  }

  @override
  String get ytNothingToDownload =>
      'Tous sont déjà dans la bibliothèque ou en cours';

  @override
  String get themeChiaro => 'Clair';

  @override
  String get settingsAccent => 'Couleur d’accent';

  @override
  String get accentViola => 'Violet';

  @override
  String get accentBlu => 'Bleu';

  @override
  String get accentAcqua => 'Turquoise';

  @override
  String get accentVerde => 'Vert';

  @override
  String get accentAmbra => 'Ambre';

  @override
  String get accentArancio => 'Orange';

  @override
  String get accentRosa => 'Rose';

  @override
  String get accentRosso => 'Rouge';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingStart => 'Commencer';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Page $page sur $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page sur $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Bienvenue dans FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'Votre lecteur de musique personnel : sans compte et sans serveur. Votre musique reste sur votre appareil.';

  @override
  String get onboardingFoldersTitle => 'Votre musique';

  @override
  String get onboardingFoldersBody =>
      'Choisissez les dossiers où se trouvent vos titres. FreeKmusic les lit seulement : il ne les modifie ni ne les déplace.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers ajoutés',
      one: '1 dossier ajouté',
      zero: '0 dossiers ajoutés',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess => 'Autoriser l’accès aux fichiers audio';

  @override
  String get onboardingAccessGranted => 'Accès autorisé';

  @override
  String get onboardingOnlineTitle => 'Fonctions en ligne';

  @override
  String get onboardingOnlineBody =>
      'Elles sont activées : elles enrichissent vos titres avec des données en ligne. Vous pouvez les désactiver ici ou plus tard dans les Paramètres.';

  @override
  String get onboardingShareTitle => 'Téléchargements, Jam et partage';

  @override
  String get onboardingYoutubeBody =>
      'Vous pouvez télécharger des titres depuis YouTube sur votre appareil et les écouter comme le reste de votre musique.';

  @override
  String get onboardingJamBody =>
      'Avec une Jam, vous écoutez la même musique avec un autre appareil du même réseau.';

  @override
  String get onboardingSendBody =>
      'Vous pouvez envoyer des titres à d’autres appareils proches avec un PIN, sans passer par Internet.';

  @override
  String get historyTitle => 'Historique';

  @override
  String get historyToday => 'Aujourd’hui';

  @override
  String get historyYesterday => 'Hier';

  @override
  String get historyOff =>
      'L’historique est désactivé : activez-le dans Paramètres, Lecture, Plus d’options.';

  @override
  String get historyClear => 'Vider l’historique';

  @override
  String get historyClearTitle => 'Vider l’historique de cet appareil ?';

  @override
  String get historyClearBody =>
      'Toutes les écoutes sont retirées, des statistiques aussi. Les favoris, les playlists et les compteurs des titres restent. Vos autres appareils gardent leur historique.';

  @override
  String get historyCleared => 'Historique vidé';

  @override
  String get settingsRecordHistory => 'Se souvenir de mes écoutes';

  @override
  String get settingsRecordHistoryHint =>
      'Il reste sur l’appareil. Désactivé, plus rien n’est ajouté à la liste.';

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get statsMonth => 'Mois';

  @override
  String get statsYear => 'Année';

  @override
  String get statsPrevious => 'Période précédente';

  @override
  String get statsNext => 'Période suivante';

  @override
  String get statsEmpty => 'Aucune écoute sur cette période.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes',
      one: '1 écoute',
      zero: '0 écoute',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres différents',
      one: '1 titre différent',
      zero: '0 titre différent',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get statsTopTracks => 'Titres les plus écoutés';

  @override
  String get statsTopArtists => 'Artistes les plus écoutés';

  @override
  String get statsTopAlbums => 'Albums les plus écoutés';

  @override
  String get statsFavouriteHour => 'Heure préférée';

  @override
  String get statsFirstListen => 'Première écoute';

  @override
  String get statsYourMonth => 'Votre mois';

  @override
  String ruleWarning(String term) {
    return 'Je ne comprends pas « $term » : je le cherche comme du texte.';
  }

  @override
  String get smartPlaylistNew => 'Nouvelle playlist intelligente';

  @override
  String get smartPlaylistEdit => 'Modifier la playlist intelligente';

  @override
  String get smartPlaylistLabel => 'Playlist intelligente';

  @override
  String get smartName => 'Nom';

  @override
  String get smartNameRequired => 'Saisissez un nom';

  @override
  String get smartNoRules =>
      'Sans règles, la playlist contient toute la bibliothèque.';

  @override
  String get smartSortBy => 'Trier par';

  @override
  String get smartSortMostPlayed => 'Les plus écoutés';

  @override
  String get smartSortRandom => 'Aléatoire';

  @override
  String get smartTemplates => 'Modèles';

  @override
  String get smartTplNever => 'Jamais écoutés';

  @override
  String get smartTplRecent => 'Ajoutés récemment';

  @override
  String get smartTplTop => 'Les plus écoutés';

  @override
  String get smartTpl90s => 'Les années 90';

  @override
  String get smartConvert => 'Convertir en playlist normale';

  @override
  String smartConverted(String name) {
    return 'Playlist « $name » créée avec la liste actuelle';
  }

  @override
  String get smartAutoNote => 'La liste se met à jour toute seule.';

  @override
  String get duplicatesTitle => 'Doublons';

  @override
  String get duplicatesExactBadge => 'Identiques';

  @override
  String get duplicatesProbableBadge => 'Probables';

  @override
  String get duplicatesMerge => 'Fusionner';

  @override
  String get duplicatesNotDuplicates => 'Pas des doublons';

  @override
  String get duplicatesDeleteListTitle => 'Supprimer ces fichiers ?';

  @override
  String get duplicatesDeleteListBody =>
      'Ils seront supprimés de l’appareil et ne pourront pas être récupérés. Les morceaux conservés restent où ils sont.';

  @override
  String get duplicatesDeleteContinue => 'Continuer';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer définitivement $count fichiers ?',
      one: 'Supprimer définitivement 1 fichier ?',
      zero: 'Supprimer définitivement 0 fichiers ?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Espace libéré : $size. Cette action est irréversible.';
  }

  @override
  String get duplicatesDeleteGo => 'Supprimer définitivement';

  @override
  String get duplicatesDeleteDoneTitle => 'Terminé';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers supprimés',
      one: '1 fichier supprimé',
      zero: '0 fichiers supprimés',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers non supprimés :',
      one: '1 fichier non supprimé :',
      zero: '0 fichiers non supprimés :',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fichiers laissés tels quels : c’est le même fichier que le morceau conservé.',
      one: '1 fichier laissé tel quel : c’est le même fichier que le morceau conservé.',
      zero: '0 fichiers laissés tels quels : c’est le même fichier que le morceau conservé.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'Sur Android, seuls les fichiers des dossiers accessibles à l’appli peuvent être supprimés.';

  @override
  String activityCleanup(int done, int total) {
    return 'Recherche de doublons : $done sur $total';
  }

  @override
  String get unnamedPlaylist => 'Sans nom';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count masqués exclus',
      one: '1 masqué exclu',
      zero: '0 masqués exclus',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Morceaux masqués';

  @override
  String hiddenTracksCount(int count) {
    return 'Morceaux masqués ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'Aucun morceau masqué';

  @override
  String get hiddenTracksHint =>
      'Les doublons fusionnés n’apparaissent pas dans la bibliothèque. « Rétablir » les remet en place.';

  @override
  String get hiddenRestore => 'Rétablir';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux rétablis',
      one: '1 morceau rétabli',
      zero: '0 morceaux rétablis',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Fusionner avec…';

  @override
  String get albumMergeTitle => 'Fusionner des albums';

  @override
  String albumMergeIntro(String name) {
    return 'Choisis les albums à fusionner avec « $name ». Les morceaux passent dans un seul album, avec le titre et l’artiste indiqués ; la pochette reste celle de « $name ».';
  }

  @override
  String get albumMergeSearch => 'Chercher un album';

  @override
  String get albumMergeNone => 'Il n’y a pas d’autres albums';

  @override
  String get albumFieldTitle => 'Titre de l’album';

  @override
  String get albumFieldArtist => 'Artiste de l’album';

  @override
  String get albumMergeAction => 'Fusionner les albums';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums fusionnés dans « $name »',
      one: '1 album fusionné dans « $name »',
      zero: '0 albums fusionnés dans « $name »',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'Déplacer vers un nouvel album…';

  @override
  String get moveToAlbumTitle => 'Déplacer vers un album';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux iront',
      one: '1 morceau ira',
      zero: '0 morceaux iront',
    );
    return '$_temp0 dans l’album indiqué. S’il existe déjà, ils le rejoindront.';
  }

  @override
  String get moveToAlbumGo => 'Déplacer';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux déplacés vers « $name »',
      one: '1 morceau déplacé vers « $name »',
      zero: '0 morceaux déplacés vers « $name »',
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
  String get playlistSourceTitle => 'Playlist ou chaîne YouTube';

  @override
  String get playlistSourceLoading => 'Lecture de la liste des vidéos…';

  @override
  String get playlistSourceName => 'Nom de la playlist';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vidéos',
      one: '1 vidéo',
      zero: '0 vidéos',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vidéos indisponibles (privées ou supprimées)',
      one: '1 vidéo indisponible (privée ou supprimée)',
      zero: '0 vidéos indisponibles (privées ou supprimées)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'Affichage des $count premières vidéos.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'Cela fait $count vidéos : il faudra $time.';
  }

  @override
  String get playlistSourceEmpty => 'Il n’y a aucune vidéo à télécharger ici.';

  @override
  String playlistSourceGo(int count) {
    return 'Télécharger dans une playlist ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Téléchargements lancés dans la playlist « $name »';
  }

  @override
  String get podcastsTitle => 'Podcasts';

  @override
  String podcastsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suivis',
      one: '1 suivi',
      zero: '0 suivi',
    );
    return '$_temp0';
  }

  @override
  String get podcastsEmpty => 'Tu ne suis encore aucun podcast.';

  @override
  String get podcastRefreshAll => 'Tout actualiser';

  @override
  String get podcastRefresh => 'Actualiser';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux épisodes',
      one: '1 nouvel épisode',
      zero: 'Aucun nouvel épisode',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts non actualisés',
      one: '1 podcast non actualisé',
      zero: '0 podcasts non actualisés',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'Adresse du flux';

  @override
  String get podcastSubscribe => 'Suivre';

  @override
  String get podcastSearchHint => 'Chercher un podcast par nom';

  @override
  String get podcastSearchNone => 'Aucun podcast trouvé';

  @override
  String podcastSubscribed(String name) {
    return 'Tu suis maintenant « $name »';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes',
      one: '1 épisode',
      zero: '0 épisodes',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count à écouter';
  }

  @override
  String get podcastNoEpisodes => 'Aucun épisode.';

  @override
  String get podcastStateDownloaded => 'Téléchargé';

  @override
  String podcastStateDownloading(int percent) {
    return 'Téléchargement… $percent %';
  }

  @override
  String get podcastStateHeard => 'Écouté';

  @override
  String podcastStateRemaining(String time) {
    return 'Il reste $time';
  }

  @override
  String get podcastMarkHeard => 'Marquer comme écouté';

  @override
  String get podcastMarkNotHeard => 'Marquer comme non écouté';

  @override
  String get podcastDeleteFile => 'Supprimer le fichier';

  @override
  String get podcastAutoDelete => 'Supprimer les épisodes écoutés';

  @override
  String get podcastAutoDeleteNever => 'Jamais';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
      zero: '0 jours',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Supprimer le podcast';

  @override
  String get podcastUnsubscribeTitle => 'Supprimer le podcast ?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Le podcast et $count épisodes téléchargés seront supprimés de l’appareil.',
      one: 'Le podcast et 1 épisode téléchargé seront supprimés de l’appareil.',
      zero: 'Le podcast sera supprimé de l’appareil.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Actualisé $when';
  }

  @override
  String get podcastNeverChecked => 'Jamais actualisé';

  @override
  String get podcastErrInvalidUrl =>
      'Cela ne ressemble pas à une adresse web valide.';

  @override
  String get podcastErrTooLarge => 'Le flux est trop volumineux.';

  @override
  String get podcastErrNetwork =>
      'Impossible de joindre le serveur. Vérifiez la connexion et réessayez.';

  @override
  String get podcastErrNotFeed => 'Cette adresse n’est pas un flux de podcast.';

  @override
  String get podcastErrUnsupportedFormat => 'Format audio non pris en charge.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'L’épisode est trop volumineux ou l’espace libre est insuffisant.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles playlists',
      one: '1 nouvelle playlist',
      zero: '0 nouvelle playlist',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mises à jour',
      one: '1 mise à jour',
      zero: '0 mises à jour',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres manquants',
      one: '1 titre manquant',
      zero: '0 titres manquants',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Les playlists sont déjà synchronisées';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count playlists sont plus récentes ici et restent telles quelles',
      one: '1 playlist est plus récente ici et reste telle quelle',
      zero: '0 playlists sont plus récentes ici et restent telles quelles',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'Les playlists mises à jour remplacent celles de cet appareil.';

  @override
  String get syncTagNew => 'Nouvelle';

  @override
  String get syncTagUpdated => 'Mise à jour';

  @override
  String get syncDetailRenamed => 'renommée';

  @override
  String get syncDetailReordered => 'réordonnée';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés',
      one: '1 titre retiré',
      zero: '0 titres retirés',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Demander les titres manquants';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists synchronisées',
      one: '1 playlist synchronisée',
      zero: '0 playlists synchronisées',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Appareils associés';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Empreinte $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Associé le $date';
  }

  @override
  String get trustedAutoAccept => 'Accepter automatiquement';

  @override
  String get trustedAutoAcceptHint =>
      'Recevoir les titres de cet appareil sans demander.';

  @override
  String get trustedMine => 'Mon appareil';

  @override
  String get trustedMineHint =>
      'Les suppressions de playlists, de favoris et de titres enregistrés ne circulent qu’entre mes appareils. Les fichiers sur le disque ne sont jamais supprimés.';

  @override
  String get trustedRevoke => 'Révoquer';

  @override
  String trustedRevokeTitle(String name) {
    return 'Révoquer « $name » ?';
  }

  @override
  String get trustedRevokeBody =>
      'Pour envoyer de nouveau sans PIN, il faudra vous associer à nouveau.';

  @override
  String get carMode => 'Mode voiture';

  @override
  String get carExit => 'Quitter';

  @override
  String get carKeepAwake => 'Écran toujours allumé';

  @override
  String get carPlaylists => 'Playlists';

  @override
  String get carNothing => 'Rien en lecture';

  @override
  String get updateCheck => 'Rechercher des mises à jour';

  @override
  String get updateCheckHint =>
      'Demande à GitHub la dernière version, seulement quand tu le demandes.';

  @override
  String get updateOnStart => 'Vérifier au démarrage';

  @override
  String get updateOnStartHint =>
      'Au plus une fois par jour. S’il y a une nouvelle version, tu peux mettre à jour depuis l’avis.';

  @override
  String get updateChecking => 'Vérification…';

  @override
  String updateAvailable(String version) {
    return 'La version $version est disponible';
  }

  @override
  String updateUpToDate(String version) {
    return 'Tu as la dernière version ($version)';
  }

  @override
  String get updateRateLimited =>
      'GitHub demande d’attendre : réessaie plus tard.';

  @override
  String get updateFailed =>
      'Impossible de lire la dernière version. Vérifie la connexion.';

  @override
  String get updateDo => 'Mettre à jour';

  @override
  String get updateFromBrowser => 'Télécharger depuis le navigateur';

  @override
  String updateProgress(int done, int total) {
    return '$done sur $total Mo';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'Tu utilises les données mobiles. Le fichier fait $size Mo : le télécharger ?';
  }

  @override
  String get updateDownload => 'Télécharger';

  @override
  String get updateInterruptedTitle => 'Téléchargement interrompu';

  @override
  String get updateInterruptedBody =>
      'La connexion manque. L’appli reste comme elle est.';

  @override
  String get updateCorruptTitle => 'Fichier endommagé';

  @override
  String get updateCorruptBody =>
      'Le fichier téléchargé ne correspond pas à celui de la Release et a été supprimé.';

  @override
  String get updateSignatureTitle => 'Signature non valide';

  @override
  String get updateSignatureBody =>
      'Le fichier téléchargé n’a pas de signature FreeKmusic valide : il n’a pas été installé et a été supprimé.';

  @override
  String get updateDifferentSignerTitle => 'Signature différente';

  @override
  String get updateDifferentSignerBody =>
      'Cette copie de l’appli ne vient pas de la Release GitHub (build de test ou de débogage) : Android ne peut pas la mettre à jour. Désinstalle-la et installe la version de la Release.';

  @override
  String get updateInstallFailed => 'Impossible de lancer l’installation.';

  @override
  String get updatePermissionBody =>
      'Autorise FreeKmusic à installer des applis : le réglage d’Android s’ouvre, puis tu reviens ici.';

  @override
  String get updateInstalling => 'Installation en cours…';

  @override
  String get backupCreate => 'Créer une sauvegarde';

  @override
  String get backupCreateHint =>
      'Playlists, favoris, paroles et modifications dans un zip. Sans musique.';

  @override
  String get backupRestore => 'Restaurer une sauvegarde';

  @override
  String get backupRestoreHint =>
      'Remplacer cette bibliothèque ou fusionner les données d’un autre appareil.';

  @override
  String get backupCreating => 'Création de la sauvegarde…';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupFailed =>
      'Échec de la sauvegarde. Réessayez ou vérifiez l’espace libre.';

  @override
  String get restoreTitle => 'Restaurer une sauvegarde';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'Du $date, app $version, $tracks titres, $playlists playlists';
  }

  @override
  String get restoreReplace => 'Tout remplacer (même appareil)';

  @override
  String get restoreMerge => 'Fusionner avec cette bibliothèque';

  @override
  String get restoreMergeHint =>
      'Ajoute favoris, playlists, paroles et modifications aux titres trouvés. Ne supprime rien.';

  @override
  String get restoreReplaceConfirmTitle => 'Remplacer toute la bibliothèque ?';

  @override
  String get restoreReplaceConfirmBody =>
      'Au prochain démarrage, les données de l’app deviennent celles de la sauvegarde. Les actuelles restent dans une copie de sécurité à côté de la base.';

  @override
  String get restoreReplaceGo => 'Remplacer';

  @override
  String get restoreNotBackup =>
      'Ce fichier n’est pas une sauvegarde FreeKmusic lisible.';

  @override
  String get restoreRestartNeeded =>
      'Prêt : ferme l’app et rouvre-la pour terminer la restauration.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Fusion faite : $recognized titres reconnus, $missing introuvables, $playlists playlists créées, $favorites favoris ajoutés.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes ajoutées à l’historique',
      one: '1 écoute ajoutée à l’historique',
      zero: '0 écoutes ajoutées à l’historique',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists intelligentes ajoutées',
      one: '1 playlist intelligente ajoutée',
      zero: '0 playlists intelligentes ajoutées',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts ajoutés',
      one: '1 podcast ajouté',
      zero: '0 podcasts ajoutés',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes non liées',
      one: '1 écoute non liée',
      zero: '0 écoutes non liées',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thèmes personnalisés non ajoutés : limite atteinte',
      one: '1 thème personnalisé non ajouté : limite atteinte',
      zero: '0 thèmes personnalisés non ajoutés : limite atteinte',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'La base de données de la sauvegarde est illisible : historique, playlists intelligentes et podcasts n’ont pas été fusionnés.';

  @override
  String get restoreNotFound => 'Titres introuvables';

  @override
  String get restoreCopyList => 'Copier la liste';

  @override
  String get restoreFailed =>
      'Échec de la restauration. Réessayez avec une autre sauvegarde.';

  @override
  String get exportAllPlaylists => 'Exporter toutes les playlists';

  @override
  String get shareErrIdentity =>
      'L’identité de cet appareil a changé : retire-le des appareils de confiance et associe-le à nouveau.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (de confiance)';
  }

  @override
  String get pairAction => 'Associer';

  @override
  String pairPinTitle(String name) {
    return 'Association avec $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Saisis le code PIN à 6 chiffres affiché sur $name.';
  }

  @override
  String pairPinWrong(int count) {
    return 'Code PIN incorrect. Essais restants : $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Empreinte : $fingerprint';
  }

  @override
  String get pairCompare =>
      'Vérifie que l’empreinte est la même sur l’autre écran.';

  @override
  String pairRequestTitle(String name) {
    return '$name veut s’associer';
  }

  @override
  String get pairRequestBody =>
      'Saisis ce code PIN sur l’autre appareil, puis touche Confirmer.';

  @override
  String get pairConfirm => 'Confirmer';

  @override
  String pairDone(String name) {
    return 'Associé avec $name';
  }

  @override
  String get pairBlocked => 'Trop d’essais incorrects : réessaie plus tard.';

  @override
  String get pairRejected => 'Association refusée.';

  @override
  String get pairExpired => 'La demande a expiré : réessaie.';

  @override
  String get pairFailed =>
      'Échec de l’appairage. Vérifiez la connexion et réessayez.';

  @override
  String get syncDevice => 'Synchroniser les playlists';

  @override
  String get syncUnreachable =>
      'L’appareil n’est pas visible sur le réseau local.';

  @override
  String get syncFailed => 'Échec de la synchronisation. Réessayez.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Demande envoyée : $count titres en route',
      one: 'Demande envoyée : 1 titre en route',
      zero: 'Aucun des titres n’est sur l’autre appareil',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Traduire';

  @override
  String get translateLyricsFrom => 'Langue des paroles';

  @override
  String get translateLyricsHint =>
      'Traduit sur le téléphone, aucun texte n’est envoyé sur le réseau.';

  @override
  String get translateRemove => 'Afficher seulement l’original';

  @override
  String translateDownloadTitle(String language) {
    return 'Télécharger le modèle $language ?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'Environ $mb Mo par langue, de préférence en Wi-Fi. Il se télécharge une seule fois, puis fonctionne aussi hors ligne.';
  }

  @override
  String get translateDownload => 'Télécharger';

  @override
  String translateDownloading(String language) {
    return 'Téléchargement du modèle $language…';
  }

  @override
  String get translateDownloadFailed =>
      'Modèle non téléchargé. Vérifie la connexion et l’espace libre.';

  @override
  String get translateFailed =>
      'La traduction a échoué. Vérifiez la connexion et réessayez.';

  @override
  String get translateSameLanguage =>
      'Les paroles sont déjà dans cette langue.';

  @override
  String get translationModels => 'Modèles de traduction';

  @override
  String get scanCode => 'Scanner le code';

  @override
  String get scanTitle => 'Vise le code QR';

  @override
  String get scanNotCodecore => 'Ce code n’est pas de FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'L’autorisation de la caméra est nécessaire pour lire le code.';

  @override
  String get scanOpenSettings => 'Ouvrir les réglages';

  @override
  String get ownFingerprint => 'Code de contrôle de cet appareil';

  @override
  String get ownFingerprintHint =>
      'Compare-la avec celle de l’autre écran lors de l’association.';

  @override
  String get writeTagsToFiles =>
      'Enregistrer les changements dans les fichiers audio';

  @override
  String get writeTagsToFilesHint =>
      'Le titre, l’artiste, l’album, l’année, le genre et la piste modifiés ici sont aussi écrits dans les fichiers MP3, FLAC, M4A et OGG. L’original de chaque fichier est conservé. Désactivé par défaut.';

  @override
  String get writeTagsAfterDownload =>
      'Écrire les tags dans les fichiers téléchargés';

  @override
  String get writeTagsAfterDownloadHint =>
      'Uniquement dans les fichiers que FreeKmusic a téléchargés ou reçus. L’ISRC reste dans l’appli.';

  @override
  String get writeTagsWarnTitle =>
      'Écrire les modifications dans les fichiers ?';

  @override
  String get writeTagsWarnBody =>
      'À l’enregistrement d’une modification, les tags sont aussi réécrits dans le fichier musical (MP3, FLAC, M4A, OGG). On travaille sur une copie, on vérifie le résultat et le fichier n’est remplacé que si tout concorde ; l’original est d’abord sauvegardé dans « Copies des fichiers avant modification » (les 200 derniers ou 2 Go). La pochette, les paroles et le ReplayGain ne sont pas touchés. Avant d’activer, faites une sauvegarde de la bibliothèque (Réglages, Sauvegarde).';

  @override
  String get writeTagsEnable => 'Activer';

  @override
  String get tagsAlsoInFile => 'Écrire aussi dans le fichier';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'Format non modifiable ($format) : seule la bibliothèque change';
  }

  @override
  String get tagsNoWriteReadOnly =>
      'Fichier en lecture seule : seule la bibliothèque change';

  @override
  String get tagsNoWriteMissing =>
      'Fichier introuvable : seule la bibliothèque change';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers n’ont pas été modifiés',
      one: '1 fichier n’a pas été modifié',
      zero: '0 fichiers n’ont pas été modifiés',
    );
    return 'Enregistré dans la bibliothèque, mais $_temp0 : $reason';
  }

  @override
  String get tagReasonUnsupported => 'format non pris en charge';

  @override
  String get tagReasonNotFound => 'fichier introuvable';

  @override
  String get tagReasonReadOnly => 'fichier en lecture seule';

  @override
  String get tagReasonVerifyFailed =>
      'la vérification après l’écriture a échoué, le fichier est resté tel quel';

  @override
  String get tagReasonWriteFailed =>
      'l’écriture a échoué, le fichier est resté tel quel';

  @override
  String get tagReasonBackupFailed =>
      'la sauvegarde de l’original a échoué, le fichier est resté tel quel';

  @override
  String get tagReasonIoError => 'erreur de disque ou de droits';

  @override
  String get tagBackupsTitle => 'Copies des fichiers avant modification';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copies des fichiers avant modification ($count)',
      one: 'Copies des fichiers avant modification (1)',
      zero: 'Copies des fichiers avant modification',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty =>
      'Aucune sauvegarde : aucun fichier n’a encore été réécrit.';

  @override
  String get tagBackupRestore => 'Restaurer l’original';

  @override
  String tagBackupRestoreBody(String name) {
    return 'Le fichier « $name » revient tel qu’il était avant la modification. La bibliothèque garde les modifications faites dans l’appli.';
  }

  @override
  String get tagBackupRestored => 'Original restauré';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'Échec de la restauration : $reason';
  }

  @override
  String get tagBackupDelete => 'Supprimer la sauvegarde';

  @override
  String get tagBackupDeleteBody =>
      'Vous ne pourrez plus remettre le fichier tel qu’il était avant la modification.';

  @override
  String get tagBackupDeleted => 'Sauvegarde supprimée';

  @override
  String get deleteFromDevice => 'Supprimer de l’appareil';

  @override
  String deleteTrackTitle(String title) {
    return 'Supprimer « $title » ?';
  }

  @override
  String get deleteTrackBody =>
      'Le fichier est supprimé de l’appareil et le titre disparaît de la bibliothèque, des playlists, des favoris et de l’historique. Cette action est irréversible.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count titres ?',
      one: 'Supprimer 1 titre ?',
      zero: 'Supprimer 0 titre ?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'Les fichiers sont supprimés de l’appareil et les titres disparaissent de la bibliothèque, des playlists, des favoris et de l’historique. Cette action est irréversible.';

  @override
  String get deleteConfirm => 'Supprimer';

  @override
  String get trackDeleted => 'Titre supprimé';

  @override
  String trackDeleteFailed(String reason) {
    return 'Impossible de supprimer le fichier : $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres supprimés',
      one: '1 titre supprimé',
      zero: '0 titre supprimé',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres supprimés',
      one: '1 titre supprimé',
      zero: '0 titre supprimé',
    );
    return '$_temp0, $failed non supprimés';
  }

  @override
  String get trackDeleteRefused =>
      'Android n’a pas autorisé la suppression du fichier';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return 'Recherche lancée pour $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés de la liste',
      one: '1 titre retiré de la liste',
      zero: '0 titres retirés de la liste',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Second avis : $done sur $total';
  }

  @override
  String get secondOpinionLogTitle => 'Second avis';

  @override
  String get secondOpinionLogEmpty => 'Aucun titre vérifié';

  @override
  String get secondOpinionConfirmed => 'Confirmé, rien à ajouter';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Confirmé, ajouté : $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'Non confirmé';

  @override
  String get secondOpinionNetwork => 'Réseau indisponible, à réessayer';

  @override
  String get secondOpinionThrottled => 'YouTube Music a demandé de ralentir';

  @override
  String get sourceYoutubeMusic => 'Source : YouTube Music';

  @override
  String get curiositySourceDiscogs => 'De l’album, via Discogs';

  @override
  String get navMemory => 'Stockage';

  @override
  String get memoryMusicLabel => 'Musique';

  @override
  String get memoryOtherLabel => 'Autre';

  @override
  String get memoryFreeLabel => 'Libre';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free libres sur $total';
  }

  @override
  String get memoryPlaylists => 'Playlists';

  @override
  String get memoryPlaylistsNote =>
      'Un titre présent dans plusieurs playlists compte dans chacune : la somme peut dépasser le total.';

  @override
  String get memoryByFormat => 'Formats';

  @override
  String get memoryByFolder => 'Dossiers';

  @override
  String get memoryNoFolder => 'Hors des dossiers';

  @override
  String get memoryHeaviest => 'Les plus lourds';

  @override
  String get memoryHeaviestTracks => 'Titres';

  @override
  String get memoryHeaviestAlbums => 'Albums';

  @override
  String get memoryNeverPlayed => 'Jamais écoutés';

  @override
  String get memoryNeverPlayedHint =>
      'Titres jamais lus. Sélectionnez-en pour les supprimer de l’appareil.';

  @override
  String get memoryNeverPlayedNone => 'Vous avez tout écouté';

  @override
  String get memoryAppData => 'Données de l’app';

  @override
  String get memoryCovers => 'Pochettes';

  @override
  String get memoryDatabase => 'Bibliothèque';

  @override
  String get memoryImageMemory => 'Images en mémoire';

  @override
  String get memoryJamCache => 'Cache du Jam';

  @override
  String get memorySearchCache => 'Cache des recherches';

  @override
  String get memoryCatalogCache => 'Catalogue en ligne';

  @override
  String get memoryBlurCopies => 'Arrière-plans floutés';

  @override
  String get memoryTagBackups => 'Copies des fichiers avant modification';

  @override
  String get memoryLog => 'Fichier de diagnostic';

  @override
  String get memoryPodcasts => 'Épisodes de podcast';

  @override
  String memoryCleared(String size) {
    return '$size libérés';
  }

  @override
  String memoryClearedJamKept(String size) {
    return '$size libérés. Le cache Jam est utilisé et n’a pas été touché';
  }

  @override
  String get memoryClearFailed => 'Impossible de vider le cache. Réessayez.';

  @override
  String get memoryOfMusic => 'de musique';

  @override
  String get memoryShowAll => 'Tout afficher';

  @override
  String get memoryCache => 'Cache';

  @override
  String get memoryCacheHint => 'Images, recherches, Jam';

  @override
  String get memoryDatabaseHint =>
      'La base de données avec les titres et les écoutes';

  @override
  String get memoryTagBackupsHint => 'Avant chaque modification des fichiers';

  @override
  String get memoryTinyNote =>
      'Les données de moins de 1 Mo ne sont pas listées.';

  @override
  String get memoryTools => 'Outils';

  @override
  String get memoryUnavailable => 'Indisponible';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Artiste, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Hors ligne, données du $date';
  }

  @override
  String get ytmArtistNotFound => 'Artiste introuvable';

  @override
  String get ytmPageUnreadable =>
      'La page est illisible (YouTube a changé quelque chose)';

  @override
  String get ytmArtistUnreadable =>
      'La page de l’artiste est illisible (YouTube a changé quelque chose)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Chercher les titres de $name';
  }

  @override
  String get ytmInYourLibrary => 'Dans ta bibliothèque';

  @override
  String get ytmAbout => 'À propos';

  @override
  String get ytmMore => 'Plus';

  @override
  String get ytmLess => 'Moins';

  @override
  String get ytmDownloadAlbum => 'Télécharger l’album';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return 'Télécharger « $album » ?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return '$_temp0, $duration, environ $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres sont déjà dans la bibliothèque et seront liés',
      one: '1 titre est déjà dans la bibliothèque et sera lié',
      zero: '0 titres sont déjà dans la bibliothèque et seront liés',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Import « $name » démarré';
  }

  @override
  String get ytmShowImport => 'Afficher';

  @override
  String get ytmOnYoutubeMusic => 'Sur YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Artiste sur YouTube Music';

  @override
  String get ytmSearchingArtist => 'Recherche sur YouTube Music…';

  @override
  String get ytmPickArtist => 'Quel artiste ?';

  @override
  String get ytmArtistNone => 'Aucun artiste trouvé sur YouTube Music';

  @override
  String get suggestedBadge => 'Suggéré';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Suggéré: proche de « $seed »';
  }

  @override
  String get suggestionDownloadStarted => 'Téléchargement lancé';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'Je le télécharge et l’ajoute à « $name »';
  }

  @override
  String get dislikesTitle => 'Titres et artistes exclus';

  @override
  String get dislikesHint =>
      'Ce que tu ne veux pas dans les suggestions. Les titres ne reviennent que s’ils sont très proches de ce que tu écoutes ; les artistes, jamais.';

  @override
  String dislikesTracksTab(int count) {
    return 'Titres $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Artistes $count';
  }

  @override
  String get dislikesEmptyTracks => 'Aucun titre exclu';

  @override
  String get dislikesEmptyArtists => 'Aucun artiste exclu';

  @override
  String get dislikesEmptyHint =>
      'Quand tu touches « Je n’aime pas » sur une suggestion, elle apparaît ici et tu peux la retirer.';

  @override
  String get dislikesRemove => 'Retirer';

  @override
  String dislikesRemoveLabel(String name) {
    return 'Retirer « $name » de Je n’aime pas';
  }

  @override
  String dislikesRemoved(String name) {
    return '« $name » retiré de Je n’aime pas';
  }

  @override
  String get dislikesTileHint => 'Ceux que tu as marqués « Je n’aime pas »';

  @override
  String get suggestionDislike => 'Je n’aime pas';

  @override
  String get suggestionDisliked => 'Il ne sera plus suggéré';

  @override
  String get removeFromQueueAction => 'Retirer de la file';

  @override
  String get shuffleModeOff => 'Aléatoire : désactivé';

  @override
  String get shuffleModeOn => 'Aléatoire : activé';

  @override
  String get shuffleModePlus =>
      'Casuale+ : activé (appui long pour les réglages)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'S’active depuis le bouton aléatoire (troisième appui). Indisponible pour les albums en streaming, Jam et radio';

  @override
  String shufflePlusEvery(int n) {
    return 'Une suggestion tous les $n titres';
  }

  @override
  String get shufflePlusData =>
      'Consommation estimée : environ 15 Mo par heure avec une suggestion tous les 4 titres.';

  @override
  String get shufflePlusActive =>
      'Actif : les suggestions arrivent pendant l’écoute.';

  @override
  String get shufflePlusOff => 'Désactivé : l’aléatoire reste normal.';

  @override
  String get shufflePlusBlockJam => 'Inactif pendant une Jam';

  @override
  String get shufflePlusBlockShort => 'Il faut une liste d’au moins 5 titres';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp indisponible';

  @override
  String get shufflePlusBlockMetered => 'En pause : données mobiles';

  @override
  String get shufflePlusBlockStopped =>
      'Désactivé jusqu’au redémarrage : trop d’erreurs de lecture';

  @override
  String get shufflePlusBlockOnline =>
      'Indisponible pour un album en streaming';

  @override
  String get shufflePlusBlockRadio => 'Indisponible avec la radio';

  @override
  String get shufflePlusNoticeRateLimited =>
      'YouTube demande de ralentir : suggestions en pause pendant 15 minutes';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Trop d’erreurs de lecture : suggestions désactivées jusqu’au redémarrage';

  @override
  String get suggestionsRecentTitle => 'Suggestions récentes';

  @override
  String get suggestionsRecentEmpty =>
      'Aucune suggestion pour l’instant. Les titres apparaissent ici quand vous utilisez Casuale+.';

  @override
  String get suggestionsClear => 'Vider les suggestions';

  @override
  String get suggestionsClearBody =>
      'Oublie les suggestions et les « Je n’aime pas » : les titres pourront revenir.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'proche de « $seed », $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'Dans la file';

  @override
  String get suggestionOutcomeSkipped => 'Passé';

  @override
  String get suggestionOutcomeHeard => 'Écouté';

  @override
  String get suggestionOutcomeDownloaded => 'Téléchargé';

  @override
  String get suggestionOutcomeDisliked => 'Je n’aime pas';

  @override
  String get memorySuggestions => 'Suggestions d’Casuale+';

  @override
  String searchOnline(String query) {
    return 'Rechercher « $query » en ligne';
  }

  @override
  String get onlineBestResults => 'Meilleurs résultats';

  @override
  String onlineOthersChip(int count) {
    return 'Autres résultats ($count)';
  }

  @override
  String get onlineNoneSure => 'Aucun résultat sûr';

  @override
  String get onlineInLibrary => 'Dans votre bibliothèque';

  @override
  String onlineShowAllCount(int count) {
    return 'Tout afficher ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Titres de $artist';
  }

  @override
  String get onlineFilterAll => 'Toutes';

  @override
  String onlineFromSource(String source) {
    return 'Depuis $source';
  }

  @override
  String get onlineAlsoVideo => 'aussi en vidéo';

  @override
  String get onlineListenVideo => 'Écouter la vidéo';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source demande une pause : résultats uniquement de $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source n’a pas répondu : résultats uniquement de $other';
  }

  @override
  String get radioTitle => 'Radio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radios enregistrées',
      one: '1 radio enregistrée',
      zero: 'Aucune radio enregistrée',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Rechercher une radio';

  @override
  String radioOnlyCountry(String country) {
    return 'Seulement $country';
  }

  @override
  String get radioMine => 'Radios enregistrées';

  @override
  String get radioNearYou => 'Près de chez moi';

  @override
  String get radioGenres => 'Genres';

  @override
  String get radioTopListened => 'Les plus écoutées';

  @override
  String get radioChooseRegion => 'Choisir la région';

  @override
  String get radioRegionHint =>
      'Les radios proches viennent du pays et de la région que vous choisissez : l’application n’utilise pas votre position.';

  @override
  String radioCountryChip(String country) {
    return 'Pays : $country';
  }

  @override
  String get radioChooseCountry => 'Choisir le pays';

  @override
  String radioOfflineList(String date) {
    return 'Hors ligne, liste du $date';
  }

  @override
  String get radioLoadFailed => 'Impossible de charger les radios';

  @override
  String get radioNoResults => 'Aucune radio trouvée';

  @override
  String get radioResults => 'Résultats';

  @override
  String get radioSave => 'Enregistrer la radio';

  @override
  String get radioUnsave => 'Retirer des radios enregistrées';

  @override
  String get radioSavedDone => 'Radio enregistrée';

  @override
  String get radioRemovedDone => 'Radio retirée';

  @override
  String get radioNotResponding => 'ne répond pas';

  @override
  String get radioLive => 'En direct';

  @override
  String get reasonRadioUnavailable => 'la radio ne répond pas';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb Mo par heure';
  }

  @override
  String get radioSite => 'Site de la radio';

  @override
  String get radioSiteCopied => 'Adresse du site copiée';

  @override
  String get radioSearchSong => 'Rechercher ce titre';

  @override
  String get radioRenameTitle => 'Nom de la radio';

  @override
  String get radioMobileNotice =>
      'La radio utilise environ 1 Mo de données par minute.';

  @override
  String get radioAddAddress => 'Ajouter par adresse';

  @override
  String get radioAddName => 'Nom';

  @override
  String get radioAddUrl => 'Adresse du flux';

  @override
  String get radioAddTest => 'Essayer 10 secondes';

  @override
  String get radioAddTesting =>
      'Essai en cours… si vous l’entendez, enregistrez-la.';

  @override
  String get radioLinkEmpty => 'Saisissez l’adresse du flux';

  @override
  String get radioLinkNotAnAddress =>
      'Cela ne ressemble pas à une adresse : saisissez-la en entier, par exemple https://…';

  @override
  String get radioLinkBadScheme =>
      'L’adresse doit commencer par http:// ou https://';

  @override
  String get radioLinkNoEntries =>
      'Le fichier ne contient aucune adresse à lire';

  @override
  String get radioLinkTooBig =>
      'Le fichier est trop volumineux pour être une liste de radios';

  @override
  String get radioLinkFetchFailed =>
      'Impossible de télécharger le fichier. Vérifiez la connexion et réessayez.';

  @override
  String get radioReorder => 'Faites glisser pour réorganiser';

  @override
  String get radioReorderFailed =>
      'Impossible d’enregistrer le nouvel ordre. Réessayez.';

  @override
  String get memoryRadio => 'Radio (listes de radios)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Rock classique';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Classique';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Électro';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip-hop';

  @override
  String get radioGenreLoFi => 'Lo-fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => 'Années 60';

  @override
  String get radioGenreSeventies => 'Années 70';

  @override
  String get radioGenreEighties => 'Années 80';

  @override
  String get radioGenreNineties => 'Années 90';

  @override
  String get radioGenreOldies => 'Oldies';

  @override
  String get radioGenreMetal => 'Metal';

  @override
  String get radioGenreReggae => 'Reggae';

  @override
  String get radioGenreLatin => 'Latino';

  @override
  String get radioGenreSoul => 'Soul';

  @override
  String get radioGenreNews => 'Infos';

  @override
  String get radioGenreTalk => 'Talk';

  @override
  String get radioGenreSports => 'Sport';

  @override
  String get newReleasesTitle => 'Nouveautés';

  @override
  String get releasesTopArtists => 'Suivre automatiquement les plus écoutés';

  @override
  String get releasesTopArtistsHint =>
      'Les 15 artistes les plus écoutés ces 90 derniers jours, cherchés sur YouTube Music.';

  @override
  String get releasesNotify => 'Notifications de nouveautés';

  @override
  String get releasesNotifyHint =>
      'Une par jour au maximum, sur Android et sur l’ordinateur.';

  @override
  String get releasesTopCardTitle =>
      'Tu veux savoir quand tes artistes les plus écoutés sortent de nouveaux titres ?';

  @override
  String get releasesTopCardYes => 'Activer';

  @override
  String get releasesTopCardNo => 'Non merci';

  @override
  String get releasesCheckNow => 'Vérifier maintenant';

  @override
  String releasesLastCheck(String when) {
    return 'Dernière vérification : $when';
  }

  @override
  String get releasesNeverChecked => 'Jamais vérifié';

  @override
  String releasesPaused(String time) {
    return 'YouTube demande une pause : nouvel essai à $time';
  }

  @override
  String get releasesChecking => 'Vérification en cours…';

  @override
  String get releasesCheckNone => 'Aucune nouveauté';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveautés',
      one: '1 nouveauté',
      zero: '0 nouveautés',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'Impossible de vérifier maintenant : pas de réseau ou aucun artiste suivi.';

  @override
  String get releasesChanged =>
      'YouTube Music a changé de format : nouvel essai au prochain tour.';

  @override
  String get releasesEmpty =>
      'Aucune nouveauté ces 90 derniers jours. Ouvre la page d’un artiste et touche « Suivre ».';

  @override
  String get releasesAllArtists => 'Tous';

  @override
  String get releasesFollowedLibrary => 'Artistes suivis';

  @override
  String get followedEmpty =>
      'Tu ne suis encore aucun artiste. Ouvre la page d’un artiste et touche « Suivre ».';

  @override
  String get followAction => 'Suivre';

  @override
  String get followingAction => 'Suivi';

  @override
  String followStopTitle(String name) {
    return 'Ne plus suivre $name ?';
  }

  @override
  String get followStopBody => 'Ses nouveautés ne seront plus signalées.';

  @override
  String get followStop => 'Ne plus suivre';

  @override
  String followedNow(String name) {
    return 'Tu suis maintenant $name';
  }

  @override
  String get followMute => 'Couper les notifications';

  @override
  String get followUnmute => 'Réactiver les notifications';

  @override
  String get followedTopListened => 'Le plus écouté';

  @override
  String get followedToConfirm => 'À confirmer';

  @override
  String get followedNotFound => 'Introuvable';

  @override
  String get followedRetry => 'Réessayer';

  @override
  String get releaseAlbumPlain => 'Album';

  @override
  String get releaseSinglePlain => 'Single';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'et $count autres versions',
      one: 'et 1 autre version',
      zero: 'et 0 autres versions',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Vérification des nouveautés';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'Nouveauté : $title de $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count nouveautés : $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count nouveautés : $a et $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count nouveautés : $a, $b et $others autres';
  }

  @override
  String get releaseNotifyShow => 'Afficher';

  @override
  String get reportIssue => 'Signaler un problème';

  @override
  String get reportIssueHint => 'Ouvre GitHub avec le texte déjà prêt';

  @override
  String get reportKindBug => 'Défaut';

  @override
  String get reportKindIdea => 'Idée';

  @override
  String get reportTitleLabel => 'Titre';

  @override
  String get reportDescLabel => 'Description';

  @override
  String reportDescHelper(int n) {
    return 'Ce qui s’est passé et comment le reproduire (au moins $n caractères)';
  }

  @override
  String get reportAttach => 'Joindre les informations techniques';

  @override
  String get reportAttachPreview => 'Voici exactement ce qui sera envoyé :';

  @override
  String get reportOpen => 'Ouvrir sur GitHub';

  @override
  String get reportCopy => 'Copier le texte';

  @override
  String get reportCopied => 'Texte copié';

  @override
  String get reportGithubNote =>
      'Un compte GitHub est nécessaire ; sinon, copiez le texte et envoyez-le comme vous voulez.';

  @override
  String get reportOpenFailed =>
      'Impossible d’ouvrir le navigateur : le texte a été copié';

  @override
  String get reportSend => 'Envoyer';

  @override
  String get reportSending => 'Envoi en cours';

  @override
  String get reportSent => 'Signalement envoyé, merci. Vous le trouvez ici :';

  @override
  String get reportOpenSent => 'Ouvrir le signalement';

  @override
  String get reportSendFailed =>
      'Échec de l’envoi. Copiez le texte, ou ouvrez-le sur GitHub.';

  @override
  String get reportLogShortened =>
      'Le diagnostic a été raccourci pour respecter les limites d’envoi.';

  @override
  String get reportSendRateLimited =>
      'Trop d’envois récents : réessaie dans une heure, ou copie le texte.';

  @override
  String get reportSendUnsure =>
      'Pas de réponse : le signalement est peut-être déjà arrivé. Vérifie sur GitHub avant de réessayer, ou copie le texte.';

  @override
  String get reportAnonNote =>
      'Envoi anonyme : crée aussitôt un ticket public sur GitHub ; le service intermédiaire voit votre adresse IP (GitHub non), aucun compte requis.';

  @override
  String reportWhyDisabled(int n) {
    return 'Pour envoyer, écrivez un titre et une description d’au moins $n caractères.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'Pour copier, écrivez un titre et une description d’au moins $n caractères.';
  }

  @override
  String get reportNoLog =>
      'Aucun avertissement ni erreur récente dans le Fichier de diagnostic';

  @override
  String get iconAskTitle => 'Changer aussi l’icône de l’app ?';

  @override
  String get iconProblems =>
      'L’icône change quand tu quittes l’app. Problèmes possibles :\n• le launcher peut mettre quelques secondes à la mettre à jour, ou afficher un instant deux icônes ou aucune ;\n• sur certains launchers, l’icône de l’écran d’accueil est retirée ou déplacée et doit être remise à la main (les widgets restent) ;\n• les raccourcis d’accueil créés avec l’ancienne icône peuvent cesser de fonctionner ;\n• l’app peut disparaître un instant des apps récentes ;\n• rarement, Android ferme l’app et la musique s’arrête.\nSur l’ordinateur, l’icône ne change pas.';

  @override
  String get iconChange => 'Changer l’icône';

  @override
  String get iconKeep => 'Laisser tel quel';

  @override
  String get iconDontAsk => 'Ne plus demander';

  @override
  String get iconFollowTitle => 'L’icône de l’app change de couleur';

  @override
  String get iconFollowSubtitle =>
      'L’icône suit le thème et la couleur quand tu quittes l’app';

  @override
  String get exportifySyncTitle => 'Synchroniser depuis Spotify';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added nouveaux, −$removed retirés';
  }

  @override
  String get exportifySyncNew => 'Nouvelle playlist';

  @override
  String get exportifySyncChoose => 'À choisir';

  @override
  String get exportifySyncNoChanges => 'Aucun changement';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers ignorés : playlists illisibles',
      one: '1 fichier ignoré : playlist illisible',
      zero: '0 fichiers ignorés : playlists illisibles',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Synchroniser $n playlists',
      one: 'Synchroniser 1 playlist',
      zero: 'Synchroniser 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n playlists en cours de synchronisation : suivez-les dans le Centre d’activité';
  }

  @override
  String get exportifySyncEmpty => 'Aucune playlist dans le ZIP';

  @override
  String get exportifySyncPickTitle => 'Choisir la playlist';

  @override
  String get csvImportOpenExportify => 'Ouvrir exportify.net';

  @override
  String get csvImportOpenFailed => 'Impossible d’ouvrir le navigateur';

  @override
  String get exportifySyncFailed =>
      'Échec de la synchronisation. Vérifiez le ZIP et réessayez.';

  @override
  String get exportifySyncEntryFailed => 'Impossible de lire cette playlist';

  @override
  String get exportifySyncLoadFailed =>
      'Impossible de lire les playlists du ZIP';

  @override
  String get deezerMeta => 'Pochettes et numéros de piste de Deezer';

  @override
  String get deezerMetaHint =>
      'Données seulement (pochettes, numéros de piste), jamais de musique';

  @override
  String get deezerMetaNote =>
      'Usage privé et non commercial. Les conditions de Deezer interdisent de promouvoir le téléchargement non autorisé, et FreeKmusic télécharge depuis YouTube : le risque est le vôtre.';

  @override
  String get acoustId => 'Reconnaître les titres au son';

  @override
  String get acoustIdHint =>
      'Seule l’empreinte du morceau est envoyée, jamais l’audio';

  @override
  String get settingsSpinCover => 'Pochette qui tourne';

  @override
  String get settingsSpinCoverHint => 'Dans le lecteur, comme un disque';

  @override
  String get themeLowContrastWarning =>
      'Certaines couleurs de texte se lisent mal sur le fond (moins de 4,5:1). Le thème reste tel quel.';

  @override
  String get streamCacheTitle => 'Espace pour le streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used sur $limit';
  }

  @override
  String get streamCacheClear => 'Vider';

  @override
  String get streamCacheCleared => 'Cache du streaming vidé';

  @override
  String get playerLoading => 'Chargement…';

  @override
  String get karaokeVideoLabel => 'Vidéo karaoké';

  @override
  String get karaokeVideoLoading => 'Chargement de la vidéo…';

  @override
  String get karaokeVideoFailed =>
      'Vidéo indisponible : seule la bande instrumentale joue.';

  @override
  String get addedToLibrary => 'Ajouté à la bibliothèque';

  @override
  String get promoteNoSpace => 'Espace insuffisant pour télécharger le titre';

  @override
  String get promoteFailed => 'Impossible de déplacer le titre. Réessayez.';

  @override
  String get creditsDetails => 'Auteurs et producteurs des titres';

  @override
  String get creditsDetailsHint => 'Auteurs, producteurs et détails des titres';

  @override
  String get creditsDetailsNote =>
      'Utilise aussi une API Deezer non officielle';

  @override
  String get creditRoleVocals => 'Chant';

  @override
  String get creditRoleBackingVocals => 'Chœurs';

  @override
  String get creditRoleGuitar => 'Guitare';

  @override
  String get creditRoleBassGuitar => 'Basse';

  @override
  String get creditRoleDrums => 'Batterie';

  @override
  String get creditRoleKeyboard => 'Claviers';

  @override
  String get creditRolePiano => 'Piano';

  @override
  String get creditRoleSynthesizer => 'Synthétiseur';

  @override
  String get creditRoleComposer => 'Compositeur';

  @override
  String get creditRoleAuthor => 'Auteur';

  @override
  String get creditRoleLyricist => 'Parolier';

  @override
  String get creditRoleArranger => 'Arrangeur';

  @override
  String get creditRoleProducer => 'Producteur';

  @override
  String get creditRoleAdditionalProducer => 'Producteur additionnel';

  @override
  String get creditRoleMix => 'Mixage';

  @override
  String get creditRoleMastering => 'Mastering';

  @override
  String get creditRoleRecording => 'Enregistrement';

  @override
  String get creditRoleEngineer => 'Ingénieur du son';

  @override
  String get creditRoleProgramming => 'Programmation';

  @override
  String get creditRoleDrumProgrammer => 'Programmation de batterie';

  @override
  String get creditRoleMusicPublisher => 'Éditeur musical';

  @override
  String get creditsGroupPerformers => 'Interprètes et instruments';

  @override
  String get creditsGroupWriters => 'Auteurs';

  @override
  String get creditsGroupProduction => 'Production et techniciens';

  @override
  String get creditsGroupOther => 'Autres';

  @override
  String get creditsTitle => 'Crédits et détails';

  @override
  String get creditsShowAll => 'Tout afficher';

  @override
  String get creditsRefresh => 'Actualiser';

  @override
  String get creditsAppearsAs => 'Apparaît comme';

  @override
  String get creditsInCredits => 'Dans les crédits';

  @override
  String get creditsRefreshFailed => 'Échec de l’actualisation';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Label';

  @override
  String get creditsDigitalRelease => 'Sortie numérique';

  @override
  String get creditsPhysicalRelease => 'Sortie physique';

  @override
  String get creditsKindSingle => 'Single';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Classement';

  @override
  String get creditsAlbumFans => 'Fans de l’album';

  @override
  String get creditsExplicit => 'Explicite';

  @override
  String creditsOpenArtist(String name) {
    return 'Ouvrir $name';
  }

  @override
  String get autoCuriosities => 'Anecdotes automatiques';

  @override
  String get autoCuriositiesHint =>
      'Cherche des anecdotes sur Wikipédia pour les nouveaux titres';

  @override
  String memoryEnrichment(String size) {
    return 'Enrichissement : $size';
  }

  @override
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  ) {
    return 'Paroles $lyrics, anecdotes $curiosities, crédits $credits';
  }

  @override
  String get activityPodcastRefresh => 'Mise à jour des podcasts';

  @override
  String get activityRadio => 'Vérification des radios enregistrées';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'Complétion de l’enrichissement : $done sur $total';
  }

  @override
  String get enrichRoundTitle => 'Passage d’enrichissement';

  @override
  String get enrichRoundUpdated => 'Mis à jour';

  @override
  String get enrichRoundNone => 'Sans résultat';

  @override
  String get enrichRoundGone => 'Aucun morceau à afficher';

  @override
  String get enrichPartMeta => 'Infos du morceau';

  @override
  String get enrichPartLyrics => 'Paroles';

  @override
  String get enrichPartSynced => 'Paroles synchronisées';

  @override
  String get enrichPartCurio => 'Anecdotes';

  @override
  String get enrichPartCredits => 'Crédits';

  @override
  String get coverChange => 'Changer la pochette';

  @override
  String get coverRestoreOriginal => 'Rétablir la pochette d’origine';

  @override
  String get artistImageRestore => 'Rétablir l’image automatique';

  @override
  String get coverSourceDevice => 'Depuis l’appareil';

  @override
  String get coverSourceLibrary => 'Depuis la bibliothèque';

  @override
  String get coverSourceOnline => 'En ligne';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Autorisation Bluetooth';

  @override
  String get speakerPermBody =>
      'Pour reconnaître ton enceinte, FreeKmusic doit voir quels appareils Bluetooth sont connectés. Il ne lit rien d’autre.';

  @override
  String get speakerPermAllow => 'Autoriser';

  @override
  String get speakerNotNow => 'Pas maintenant';

  @override
  String speakerAskTitle(String name) {
    return '$name est-elle une enceinte ?';
  }

  @override
  String get speakerAskBody =>
      'Si oui, FreeKmusic ouvre tout seul une Jam à la connexion, que les autres peuvent rejoindre.';

  @override
  String get speakerYes => 'Oui';

  @override
  String get speakerNo => 'Non';

  @override
  String get speakerJamSection => 'Jam sur l’enceinte';

  @override
  String get speakerJamHint =>
      'Quand une enceinte Bluetooth se connecte, FreeKmusic ouvre tout seul une Jam que les autres peuvent rejoindre.';

  @override
  String get speakerNoDevices => 'Aucun appareil enregistré pour l’instant';

  @override
  String get speakerIsSpeaker => 'Enceinte';

  @override
  String get speakerNotSpeaker => 'Pas une enceinte';

  @override
  String get speakerPermDenied => 'Autorisation Bluetooth refusée';

  @override
  String get speakerPermRetry => 'Touche pour la redemander';

  @override
  String speakerChange(String name) {
    return 'Modifier $name';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Rejoindre la Jam de $name';
  }

  @override
  String get jamInviteDismiss => 'Masquer';

  @override
  String get speakerAwayNotice => 'Connecte une enceinte';

  @override
  String get jamFull => 'La Jam est pleine';

  @override
  String get jamAddFailed => 'Non ajouté à la Jam';

  @override
  String get jamNotFoundOnline => 'Introuvable en ligne, impossible à ajouter';

  @override
  String get jamLeft => 'Vous avez quitté la Jam';

  @override
  String get speakerContinueOnPhone => 'Continuer sur le téléphone';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Continuer sur le téléphone : la Jam joue sur le haut-parleur de ce téléphone, sans l’enceinte';

  @override
  String get speakerOfferTitle => 'Jouer la Jam sur ton enceinte ?';

  @override
  String get speakerOfferBody =>
      'Ton enceinte est connectée et la Jam est en pause. Si tu veux, la musique repart d’ici.';

  @override
  String get jamRemoteTitle => 'Jam par internet';

  @override
  String get jamRemoteHint =>
      'Les serveurs de la Jam par internet, par ordre de préférence.';

  @override
  String get jamBrokerAdd => 'Ajouter un serveur';

  @override
  String get jamBrokerHost => 'Adresse';

  @override
  String get jamBrokerPort => 'Port';

  @override
  String get jamBrokerTls => 'Connexion protégée';

  @override
  String get jamBrokerNoTls =>
      'Sans connexion protégée, n’importe qui sur le réseau peut lire ce qui passe par le serveur. À n’utiliser que si tu sais ce que tu fais.';

  @override
  String get jamBrokerInvalid => 'Adresse ou port non valides';

  @override
  String get jamBrokerTest => 'Tester la connexion';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker : connexion réussie';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker : connexion impossible (réseau, certificat ou serveur injoignable)';
  }

  @override
  String get jamBrokerRestore => 'Rétablir';

  @override
  String get jamBrokerMoveUp => 'Monter';

  @override
  String get jamBrokerRemove => 'Retirer';

  @override
  String get jamBlock => 'Bloquer';

  @override
  String get jamSuspendTitle => 'Suspendre pour combien de temps ?';

  @override
  String get jamUntilJamEnds => 'Jusqu’à la fin de la Jam';

  @override
  String get jamBlockedTitle => 'Appareils bloqués';

  @override
  String get jamSuspendedTitle => 'Suspendus';

  @override
  String get jamUnblock => 'Débloquer';

  @override
  String jamSuspendedUntil(String time) {
    return 'Jusqu’à $time';
  }

  @override
  String get jamTooSoon => 'Attends un instant avant de réessayer';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Enrichissement interrompu par une erreur : $updated mis à jour, $notFound introuvables';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count morceaux à compléter, environ $minutes minutes';
  }

  @override
  String get enrichLibraryComplete => 'Bibliothèque complète';

  @override
  String get enrichLibraryStop => 'Interrompre';

  @override
  String get activityEnrichWaiting => 'Complétion : en attente';

  @override
  String logRecogSources(String list) {
    return 'Reconnus : $list';
  }

  @override
  String get recogSrcTags => 'tags';

  @override
  String get recogSrcVideo => 'vidéo';

  @override
  String get recogSrcText => 'texte';

  @override
  String recogIdent(String title, String artist) {
    return '$title – $artist';
  }

  @override
  String recogProposal(String identity) {
    return 'Proposition : $identity';
  }

  @override
  String get recogAccept => 'Accepter';

  @override
  String get recogDiscard => 'Ignorer';

  @override
  String recogAcceptSem(String identity) {
    return 'Accepter la proposition $identity';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Ignorer la proposition $identity';
  }

  @override
  String get recogCover => 'Reprise';

  @override
  String recogCoverOf(String identity) {
    return 'Reprise de $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'À confirmer ($count)';
  }

  @override
  String get recogNoProposals => 'Tout est confirmé';

  @override
  String recogFromTo(String from, String to) {
    return 'De $from à $to';
  }

  @override
  String get logRevert => 'Rétablir';

  @override
  String get recogActionFailed => 'L’action a échoué. Réessayez.';

  @override
  String get logRevertFailed =>
      'Impossible de rétablir cette correction. Réessayez.';

  @override
  String get jamInviteNearby => 'Inviter les personnes à proximité';

  @override
  String get jamInviteHint =>
      'Quiconque scanne le QR ou saisit le code rejoint la Jam.';

  @override
  String get jamBridgeConnecting => 'Connexion…';

  @override
  String get jamBridgeRetrying => 'Liaison interrompue, nouvel essai…';

  @override
  String get jamBridgeUnreachable => 'Serveur injoignable';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Expire dans $seconds s';
  }

  @override
  String get jamEnterCode => 'Rejoindre avec un code';

  @override
  String get jamCodeLabel => 'Code';

  @override
  String get jamScanQr => 'Scanner le QR';

  @override
  String get jamJoinAction => 'Rejoindre';

  @override
  String get jamCodeInvalid => 'Code non valide';

  @override
  String get jamCodeExpired => 'Code expiré, demandez-en un nouveau';

  @override
  String get jamHostNoAnswer => 'L’hôte n’a pas répondu';

  @override
  String get jamCustomBroker =>
      'Cette Jam utilise un serveur personnalisé : scannez le QR';

  @override
  String get jamLinkReconnecting => 'Connexion perdue, nouvel essai…';

  @override
  String get jamLinkUnreachable =>
      'Serveur injoignable : vérifie le réseau ou quitte la Jam';

  @override
  String get jamHostSilent => 'Hôte injoignable, nouvel essai…';

  @override
  String get jamMemberUnreachable => 'injoignable';

  @override
  String get jamRemoteActive => 'Jam à distance active';

  @override
  String get jamRemoteEnd => 'Terminer';

  @override
  String get jamDeclinedHost => 'L’hôte a refusé la demande';

  @override
  String get jamBusyHost => 'L’hôte a déjà une Jam en cours';

  @override
  String get jamWaitingHost => 'En attente de l’acceptation de l’hôte…';

  @override
  String get jamFriendsTitle => 'Amis de la Jam';

  @override
  String get jamFriendsEmpty =>
      'Aucun ami. Après la première entrée acceptée, les deux appareils s’enregistrent mutuellement.';

  @override
  String get jamFriendRemove => 'Retirer';

  @override
  String jamFriendRemoveTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get jamFriendRemoveBody =>
      'Vous ne vous reconnaîtrez plus sans demander. Cet appareil change sa clé d’annonce.';

  @override
  String get jamAutoAcceptFriends => 'Accepter les amis sans demander';

  @override
  String get jamAutoAcceptFriendsHint =>
      'Si le téléphone d’un ami est volé, son détenteur peut entrer dans ta Jam à proximité.';

  @override
  String get jamFriendBadge => 'Ami';

  @override
  String get jamNearbyJoin => 'Rejoindre une Jam à proximité';

  @override
  String get jamBleTitle => 'Chercher des Jams à proximité';

  @override
  String get jamBleBody12 =>
      'Android demande l’autorisation « Appareils à proximité » pour chercher et annoncer des Jams en Bluetooth. L’app ne lit pas où vous êtes.';

  @override
  String get jamBleBody11 =>
      'L’autorisation de localisation est nécessaire : Android l’exige pour chercher en Bluetooth ; l’app ne lit pas où vous êtes.';

  @override
  String get jamBleAllow => 'Autoriser';

  @override
  String get jamBleNotNow => 'Pas maintenant';

  @override
  String get jamBleLocationOff =>
      'Activez la localisation d’Android : elle est nécessaire pour chercher des Jams en Bluetooth. En attendant, utilisez le code ou le QR.';

  @override
  String get jamNearbyScanTitle => 'Chercher des Jams proches';

  @override
  String get jamNearbyScanHint => 'En Bluetooth, uniquement app ouverte';

  @override
  String get streamCardsUnavailable => 'Indisponible';

  @override
  String get streamCardsUnavailableBody =>
      'Les paroles, les anecdotes et les crédits de ce titre ne sont pas arrivés. Cela peut venir du réseau ou de la source.';

  @override
  String get closeKeyboard => 'Fermer le clavier';

  @override
  String get loadingContent => 'Chargement…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ choisit $count titres…',
      one: 'Casuale+ choisit 1 titre…',
      zero: 'Casuale+ choisit 0 titres…',
    );
    return '$_temp0';
  }

  @override
  String statsBarValue(String when, String time) {
    return '$when, $time';
  }

  @override
  String get homeRadioLive => 'En direct';

  @override
  String get closeSearch => 'Fermer la recherche';

  @override
  String get librarySearchHint => 'Rechercher dans la bibliothèque';

  @override
  String get genreMixTag => 'Suggéré';

  @override
  String get genreMixOffJam => 'Suggestions désactivées : Jam en cours';

  @override
  String get genreMixOffMetered => 'Suggestions désactivées : données mobiles';

  @override
  String get genreMixOffOffline => 'Suggestions désactivées : pas de réseau';

  @override
  String get genreMixOffNoTool =>
      'Suggestions désactivées : outil en ligne absent';

  @override
  String get genreMixOffRateLimited =>
      'Suggestions en pause : trop de requêtes';

  @override
  String get playerEmptyTitle => 'Rien en lecture';

  @override
  String get playerEmptyHint => 'Choisis par où reprendre.';

  @override
  String get playerEmptyNoQueue => 'Choisis un titre pour commencer';

  @override
  String playerLastQueue(String name) {
    return 'Dernière file d’attente : $name';
  }

  @override
  String get playerResumeLastQueue => 'Reprendre la dernière file d’attente';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ de la bibliothèque';

  @override
  String get playerShufflePlusLibrarySub =>
      'Ta bibliothèque en aléatoire, avec des suggestions';

  @override
  String get playerRecentlyAdded => 'Ajoutés depuis peu';

  @override
  String get recogTitle => 'À confirmer';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count corrections suggérées. Passez-les en revue une par une ou acceptez-les toutes.',
      one: '1 correction suggérée',
      zero: '0 corrections suggérées. Passez-les en revue une par une ou acceptez-les toutes.',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Tout accepter ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corrections acceptées',
      one: '1 correction acceptée',
      zero: '0 corrections acceptées',
    );
    return '$_temp0. Les fichiers se mettent à jour en arrière-plan.';
  }

  @override
  String get recogNoProposalsHint => 'Il n’y a plus rien à vérifier.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées',
      one: '1 entrée',
      zero: '0 entrées',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'Le journal garde les 30 derniers jours. Les écoutes n’y sont pas : elles sont dans l’historique.';

  @override
  String get logPickEntry => 'Choisissez une entrée pour voir les détails.';

  @override
  String get logClearMenu => 'Vider le Journal';

  @override
  String get logPauseAll => 'Tout mettre en pause';

  @override
  String get logCancelAll => 'Tout annuler';

  @override
  String get logImportsActionFailed =>
      'L’opération a échoué sur certaines importations (détails dans le Fichier de diagnostic)';

  @override
  String get logCancelAllTitle => 'Annuler toutes les importations ?';

  @override
  String get logCancelAllBody =>
      'Les importations en cours s’arrêtent définitivement. Les titres déjà téléchargés restent.';

  @override
  String get logCancelAllConfirm => 'Tout annuler';

  @override
  String get logClearTitle => 'Vider le Journal ?';

  @override
  String get logClearConfirm => 'Vider';

  @override
  String get logPendingSub =>
      'Propositions de l’application : à revoir, elles ne sont pas dans le Journal';

  @override
  String get logHowTitle => 'Comment corriger';

  @override
  String get logTechTitle => 'Détail technique';

  @override
  String get logOpenSongs => 'Voir les titres';

  @override
  String logHowSettings(String settings, String page) {
    return 'Ouvrez $settings, puis « $page ».';
  }

  @override
  String logHowUpdate(String button) {
    return 'Touchez « $button » à côté de yt-dlp.';
  }

  @override
  String get logHowWait => 'Attendez quelques minutes.';

  @override
  String get logHowOnline => 'Vérifiez que vous êtes en ligne.';

  @override
  String get logDlDone => 'Titre téléchargé';

  @override
  String get logDlFailed => 'Téléchargement échoué';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres téléchargés',
      one: '1 titre téléchargé',
      zero: '0 titres téléchargés',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Afficher les titres';

  @override
  String get logDlGroupHide => 'Masquer les titres';

  @override
  String get logTransferDone => 'Titres envoyés';

  @override
  String get logTransferFailed => 'Envoi échoué';

  @override
  String get logScanDone => 'Bibliothèque mise à jour';

  @override
  String get logScanDoneSub => 'Tous les dossiers ont été vérifiés.';

  @override
  String get logScanStopped => 'Analyse arrêtée';

  @override
  String get logScanFailed => 'Analyse échouée';

  @override
  String get logStoppedSub => 'Il s’est arrêté avant la fin.';

  @override
  String get logFailedSub => 'Il s’est arrêté à cause d’une erreur.';

  @override
  String get logEnrichDone => 'Enrichissement terminé';

  @override
  String get logEnrichInterrupted => 'Enrichissement interrompu';

  @override
  String get logEnrichInterruptedSub =>
      'Il s’est arrêté à cause d’une erreur ; le travail fait est sauvegardé.';

  @override
  String get logBgDone => 'Paroles et pochettes ajoutées';

  @override
  String get logBgDoneSub => 'Complétion en arrière-plan.';

  @override
  String get logBgStopped => 'Complétion arrêtée';

  @override
  String get logBgStoppedSub => 'Aucune source ne répond pour le moment.';

  @override
  String get logBgFailed => 'Complétion échouée';

  @override
  String get logBgFailedSub => 'Une erreur l’a arrêtée.';

  @override
  String get logSecondOpinion => 'Second avis de YouTube Music';

  @override
  String get logSecondOpinionSub => 'Les titres incertains ont été vérifiés.';

  @override
  String get logSecondOpinionFailed => 'Second avis interrompu';

  @override
  String get logCleanup => 'Doublons recherchés';

  @override
  String get logCleanupSub => 'Les titres de la bibliothèque ont été comparés.';

  @override
  String get logGenres => 'Genres des titres relus';

  @override
  String get logGenresSub =>
      'Les tags des titres ont été relus pour trouver tous les genres.';

  @override
  String get logCountries => 'Pays des artistes recherchés';

  @override
  String get logCountriesSub =>
      'Le pays d’origine des artistes de la bibliothèque a été recherché.';

  @override
  String get logReleases => 'Nouveautés vérifiées';

  @override
  String get logReleasesSub =>
      'Nouvelles sorties des artistes que vous suivez recherchées.';

  @override
  String get logPodcasts => 'Podcasts mis à jour';

  @override
  String get logRadio => 'Radios vérifiées';

  @override
  String get logTaskFailed => 'Tâche échouée';

  @override
  String logImportDone(String name) {
    return 'Playlist « $name » importée';
  }

  @override
  String logImportReady(String name) {
    return 'Playlist « $name » prête';
  }

  @override
  String get logImportFailed => 'Import échoué';

  @override
  String get logImportRate => 'Import ralenti par YouTube';

  @override
  String get logImportPaused => 'Import en pause';

  @override
  String get logWhyToolMissing =>
      'Le composant pour télécharger depuis YouTube est absent.';

  @override
  String get logWhyToolOld =>
      'Le composant pour télécharger depuis YouTube est trop ancien.';

  @override
  String get logWhyNetwork => 'Réseau indisponible.';

  @override
  String get logWhyRate => 'YouTube a demandé de ralentir.';

  @override
  String get logWhyFailing =>
      'Trop d’erreurs d’affilée : elle a été mise en pause.';

  @override
  String get logCorrectionTitle => 'Titre et artiste corrigés';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return '$_temp0';
  }

  @override
  String logChipArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artistes',
      one: '1 artiste',
      zero: '0 artistes',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done sur $total titres';
  }

  @override
  String logChipUpdated(int count) {
    return '$count mis à jour';
  }

  @override
  String logChipNotFound(int count) {
    return '$count introuvables';
  }

  @override
  String logChipNoResult(int count) {
    return '$count sans résultat';
  }

  @override
  String get logFileTitle => 'Correction enregistrée, fichier non mis à jour';

  @override
  String get logHowFileMissing =>
      'Vérifiez que le titre est toujours dans son dossier.';

  @override
  String get logHowFileReadOnly =>
      'Retirez la lecture seule du fichier ou de son dossier, puis corrigez de nouveau le titre.';

  @override
  String get logHowFileRetry =>
      'Vérifiez qu’il reste de la place sur le disque et que le fichier n’est pas utilisé, puis corrigez de nouveau le titre.';

  @override
  String get logClearBody =>
      'Toutes les entrées sont supprimées et les téléchargements terminés quittent la liste. Vous ne pourrez plus rétablir les corrections. Vos titres restent où ils sont.';

  @override
  String logHowResume(String button) {
    return 'Touchez « $button » sur l’import en pause, dans la liste des activités.';
  }

  @override
  String get logEnrichStopped => 'Enrichissement arrêté';

  @override
  String logCorrectionSem(String from, String to) {
    return 'De $from à $to';
  }

  @override
  String get smartAll => 'Toutes les conditions';

  @override
  String get smartAny => 'Au moins une';

  @override
  String get smartAllNote => 'Les titres doivent respecter tous les filtres.';

  @override
  String get smartAnyNote => 'Un seul filtre suffit.';

  @override
  String get smartAddFilter => 'Ajouter un filtre';

  @override
  String get smartGroupMusic => 'Musique';

  @override
  String get smartGroupListening => 'Écoute';

  @override
  String get smartGroupFile => 'Fichier';

  @override
  String get smartFieldAlbumArtist => 'Artiste de l’album';

  @override
  String get smartFieldCountry => 'Nationalité';

  @override
  String get smartFieldPlays => 'Écoutes';

  @override
  String get smartFieldLastPlayed => 'Dernière écoute';

  @override
  String get smartFieldAdded => 'Ajouté';

  @override
  String get smartFieldBitrate => 'Débit';

  @override
  String get smartFieldFolder => 'Dossier';

  @override
  String get smartFlagLyrics => 'Avec paroles';

  @override
  String get smartEnrichedOnly => 'Seulement pour les titres enrichis';

  @override
  String get smartInclude => 'Inclure';

  @override
  String get smartExclude => 'Exclure';

  @override
  String get smartPickValues => 'Choisir des valeurs';

  @override
  String get smartAddValue => 'Ajouter';

  @override
  String get smartValueHint => 'Saisissez une valeur';

  @override
  String get smartDone => 'Terminé';

  @override
  String get smartIncomplete =>
      'Incomplet : terminez-le ou retirez-le pour enregistrer.';

  @override
  String get smartRemoveFilter => 'Retirer le filtre';

  @override
  String smartRemoveValue(String value) {
    return 'Retirer $value';
  }

  @override
  String get smartFrom => 'De';

  @override
  String get smartTo => 'À';

  @override
  String get smartMoreThan => 'Plus de';

  @override
  String get smartLessThan => 'Moins de';

  @override
  String get smartEqualTo => 'Égal à';

  @override
  String get smartAgeRecent => 'Dans les derniers';

  @override
  String get smartAgeOlder => 'Depuis plus de';

  @override
  String get smartDays => 'jours';

  @override
  String get smartMinutes => 'minutes';

  @override
  String get smartContains => 'Contient';

  @override
  String get smartAdvancedNote => 'Le texte de la règle, en lecture seule.';

  @override
  String get smartNotVisual =>
      'Cette règle est trop élaborée pour l’éditeur de filtres. Elle reste telle quelle : vous la voyez dans Avancé et, enregistrée sans modification, elle ne change pas.';

  @override
  String get smartNoFilters => 'Ajoutez un filtre pour commencer.';

  @override
  String get smartLimitShort => 'Maximum';

  @override
  String get smartIs => 'Est';

  @override
  String get smartRestart => 'Recommencer avec des filtres';

  @override
  String get smartRestarted => 'Règle supprimée';

  @override
  String get smartCountError => 'Comptage indisponible. Vérifiez les règles.';

  @override
  String artistMergedNote(int count) {
    return '$count profils réunis';
  }

  @override
  String get artistSplit => 'Séparer les profils';

  @override
  String get artistMergeWith => 'Réunir avec…';

  @override
  String artistSameWarn(String name) {
    return 'Il semble s’agir du même artiste qu’un autre profil ($name).';
  }

  @override
  String get artistMergeYes => 'Réunir';

  @override
  String get artistNotSame => 'Ils sont différents';

  @override
  String get artistMerged => 'Profils réunis.';

  @override
  String get artistSplitDone => 'Profils séparés.';

  @override
  String get artistNotSameDone =>
      'D’accord, je ne redemanderai plus pour ces deux profils.';

  @override
  String get artistMergePick => 'Avec quel profil ?';

  @override
  String get mergedSheetTitle => 'Profils réunis';

  @override
  String get artistMainProfile => 'Principal';

  @override
  String artistOtherProfileOf(String name) {
    return 'Autre profil de $name';
  }

  @override
  String get artistSeparate => 'Séparer';

  @override
  String get artistSeparated => 'Profil séparé.';

  @override
  String get settingsMergedArtists => 'Artistes réunis';

  @override
  String get settingsMergedArtistsHint =>
      'Voir les profils réunis et les séparer, ou retirer les marques « différents ».';

  @override
  String get mergedArtistsEmpty => 'Aucun artiste réuni.';

  @override
  String get mergedArtistsEmptyHelp =>
      'Quand vous réunissez deux profils du même artiste, ils apparaissent ici.';

  @override
  String get mergedArtistsSplitAll => 'Tout séparer';

  @override
  String get notSameTitle => 'Marqués comme différents';

  @override
  String get notSameRemove => 'Retirer';

  @override
  String get podcastSearchLens => 'Chercher un podcast';

  @override
  String get podcastSubscribedLabel => 'Suivi';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'Le classement ne répond pas. Cela arrive, ce n’est pas de votre faute.';

  @override
  String get podcastNoFeed => 'Apple n’a pas de flux pour ce podcast.';

  @override
  String get podcastGenreArts => 'Arts';

  @override
  String get podcastGenreBusiness => 'Économie';

  @override
  String get podcastGenreComedy => 'Humour';

  @override
  String get podcastGenreEducation => 'Éducation';

  @override
  String get podcastGenreKids => 'Enfants et famille';

  @override
  String get podcastGenreHealth => 'Santé et forme';

  @override
  String get podcastGenreTvFilm => 'TV et cinéma';

  @override
  String get podcastGenreMusic => 'Musique';

  @override
  String get podcastGenreNews => 'Actualités';

  @override
  String get podcastGenreReligion => 'Religion et spiritualité';

  @override
  String get podcastGenreScience => 'Sciences';

  @override
  String get podcastGenreSports => 'Sport';

  @override
  String get podcastGenreTechnology => 'Technologie';

  @override
  String get podcastGenreSociety => 'Société et culture';

  @override
  String get podcastGenreGovernment => 'Gouvernement';

  @override
  String get podcastGenreHistory => 'Histoire';

  @override
  String get podcastGenreTrueCrime => 'True crime';

  @override
  String podcastSubscribeTo(String name) {
    return 'Suivre $name';
  }

  @override
  String get searchSimilarLooking => 'Recherche de morceaux similaires…';

  @override
  String searchSimilarQueued(String title) {
    return 'File : « $title » et morceaux similaires';
  }

  @override
  String searchSimilarNone(String title) {
    return 'Aucun morceau similaire : lecture de « $title » seul';
  }

  @override
  String get searchSeeQueue => 'Voir la file';

  @override
  String queueSimilarTo(String title) {
    return 'Similaires à « $title »';
  }

  @override
  String get queueSimilarTag => 'radio de YouTube Music';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux',
      one: '1 morceau',
      zero: '0 morceaux',
    );
    return '$_temp0, $owned déjà dans la bibliothèque';
  }

  @override
  String get queueSimilarSearching => 'Recherche de morceaux similaires…';

  @override
  String get dislikeSheetTitle => 'Vous n’aimez pas le titre ou l’artiste ?';

  @override
  String get dislikeSheetTrack => 'Seulement ce titre';

  @override
  String dislikeSheetTrackHint(String title) {
    return '« $title » ne reviendra pas, sauf s’il est très proche de ce que vous écoutez.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'Tout $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'Aucun titre de $artist ne vous sera plus suggéré.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist ne vous sera plus suggéré';
  }

  @override
  String get artistBlockedLabel => 'Artiste bloqué';

  @override
  String dislikesBlockedOn(String date) {
    return 'Exclu le $date';
  }

  @override
  String get podcastFollow => 'Suivre';

  @override
  String get podcastFollowing => 'Suivi';

  @override
  String podcastFollowLabel(String name) {
    return 'Suivre $name';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return 'Ne plus suivre $name';
  }

  @override
  String get podcastPreviewNote =>
      'Aperçu : vous ne le suivez pas encore. Les épisodes se lisent en streaming.';

  @override
  String get podcastPreviewFollowed =>
      'Il est maintenant dans vos podcasts. Votre position de reprise reste enregistrée.';

  @override
  String get podcastFollowedMsg => 'Ajouté à vos podcasts';

  @override
  String get podcastUnfollowedMsg =>
      'Vous ne le suivez plus. Les épisodes restent lisibles';

  @override
  String podcastPlayStream(String title) {
    return 'Lire en streaming : $title';
  }

  @override
  String get podcastStreamUnavailable =>
      'Ce podcast ne peut pas encore être lu en streaming.';

  @override
  String get podcastUnfollowTitle => 'Ne plus suivre ?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vous avez $count épisodes téléchargés. Les garder ou les supprimer ?',
      one: 'Vous avez 1 épisode téléchargé. Le garder ou le supprimer ?',
      zero: 'Vous avez 0 épisodes téléchargés. Les garder ou les supprimer ?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Garder';

  @override
  String get podcastDeleteDownloads => 'Supprimer';

  @override
  String get lyricsWrite => 'Écrire';

  @override
  String get lyricsEdit => 'Modifier les paroles';

  @override
  String get lyricsDelete => 'Supprimer les paroles';

  @override
  String get lyricsSyncSwitch => 'Paroles synchronisées';

  @override
  String get lyricsEditorTitle => 'Paroles du morceau';

  @override
  String get lyricsEditorLabel => 'Collez ou écrivez ici';

  @override
  String get lyricsEditorHint =>
      'Écrivez ou collez les paroles, une ligne par vers.';

  @override
  String get lyricsEditorInfo =>
      'Si les lignes commencent par un temps, comme [01:23.45], le texte est reconnu comme synchronisé et suit le morceau. Sinon il reste du texte simple. L’enregistrer ici empêche la recherche automatique de le remplacer.';

  @override
  String get lyricsEditorSaveA11y => 'Enregistrer les paroles';

  @override
  String get lyricsDetectNone => 'Rien à enregistrer pour l’instant';

  @override
  String lyricsDetectSynced(int count) {
    return 'Reconnu comme synchronisé : $count lignes avec temps';
  }

  @override
  String get lyricsDetectPlain => 'Texte simple, sans temps';

  @override
  String get lyricsEmptyWarn => 'Écrivez quelque chose avant d’enregistrer';

  @override
  String get lyricsSavedSynced => 'Paroles enregistrées, synchronisées';

  @override
  String get lyricsSavedPlain => 'Paroles enregistrées, texte simple';

  @override
  String get lyricsDeleted => 'Paroles supprimées';

  @override
  String get lyricsSyncedKept =>
      'La version synchronisée est conservée : réactivez-la depuis le menu.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Ouvrir le dossier $name dans le gestionnaire de fichiers. $path';
  }

  @override
  String get memoryOpenFolderFailed =>
      'Impossible d’ouvrir le dossier : chemin copié';

  @override
  String get lyricsSyncStateOn => 'activé';

  @override
  String get lyricsSyncStateOff => 'désactivé';

  @override
  String get lyricsDeleteFailed => 'Impossible de supprimer les paroles';

  @override
  String get lyricsSaveFailed => 'Impossible d’enregistrer les paroles';

  @override
  String get daylistSlot0 => 'Tôt le matin';

  @override
  String get daylistSlot1 => 'Fin de matinée';

  @override
  String get daylistSlot2 => 'Début d’après-midi';

  @override
  String get daylistSlot3 => 'Fin d’après-midi';

  @override
  String get daylistSlot4 => 'Soirée';

  @override
  String get daylistSlot5 => 'Fin de soirée';

  @override
  String get daylistSlot6 => 'Nuit';

  @override
  String get daylistSlot7 => 'Nuit profonde';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, maintenant';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return 'Daylist : $name. $_temp0. Mise à jour à $time';
  }

  @override
  String get daylistPlay => 'Lire la daylist';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Mise à jour à $time avec « $slot »';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Seulement $count titres : la bibliothèque en a peu pour ce moment.',
      one: 'Seulement 1 titre : la bibliothèque en a peu pour ce moment.',
      zero: 'Seulement 0 titres : la bibliothèque en a peu pour ce moment.',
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
      zero: '0 suggestions',
    );
    return '$_temp0 de YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Réglages de la daylist';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'Une playlist de 50 titres qui change à chaque moment de la journée. Touche un moment pour choisir ses genres.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moments actifs',
      one: '1 moment actif',
      zero: '0 moments actifs',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, part $percent%';
  }

  @override
  String get daylistSlotOff => 'Éteinte';

  @override
  String get daylistTooFewWarn => 'Moins de 15 titres : pas de daylist';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, active';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, inactive';
  }

  @override
  String get daylistResetAll => 'Rétablir les valeurs par défaut';

  @override
  String get daylistResetTitle => 'Tout rétablir ?';

  @override
  String get daylistResetBody =>
      'Horaires, genres, filtres et parts de tous les moments reviennent aux valeurs par défaut. Les daylists déjà créées restent jusqu’au prochain changement.';

  @override
  String get daylistResetGo => 'Rétablir';

  @override
  String get daylistSlotSwitch => 'Daylist à ce moment';

  @override
  String daylistRegenAt(Object time) {
    return 'Régénérée à $time';
  }

  @override
  String get daylistNoCard => 'Pas de carte sur l’accueil';

  @override
  String get daylistStartsAt => 'Commence à';

  @override
  String daylistEndsAt(Object time) {
    return 'Finit à $time';
  }

  @override
  String get daylistEarlier => 'Une heure plus tôt';

  @override
  String get daylistLater => 'Une heure plus tard';

  @override
  String get daylistPrefer => 'Genres';

  @override
  String get daylistAvoid => 'Genres à éviter';

  @override
  String get daylistAdd => 'Ajouter';

  @override
  String get daylistAddPrefer => 'Ajouter un genre à privilégier';

  @override
  String get daylistAddAvoid => 'Ajouter un genre à éviter';

  @override
  String daylistAddNamed(Object genre) {
    return 'Ajouter $genre';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, à privilégier, touche pour retirer';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, à éviter, touche pour retirer';
  }

  @override
  String get daylistShare => 'Part de suggestions en ligne';

  @override
  String get daylistShareFrom => 'Suggérés par YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own à moi + $suggested suggérés';
  }

  @override
  String get daylistResetSlot => 'Rétablir ce moment aux valeurs par défaut';

  @override
  String get romanization => 'Translittération';

  @override
  String get romanizationEdit => 'Modifier la translittération';

  @override
  String get romanizationDelete => 'Supprimer la translittération';

  @override
  String get romanizationDeleted => 'Translittération supprimée';

  @override
  String get romanizationDeleteFailed =>
      'Impossible de supprimer la translittération';

  @override
  String get romanizationSaveFailed =>
      'Impossible d’enregistrer la translittération';

  @override
  String get romanizationEditorTitle => 'Translittération des paroles';

  @override
  String get romanizationEditorLabel =>
      'Une ligne pour chaque ligne des paroles';

  @override
  String get romanizationEditorHint =>
      'Écrivez la translittération, une ligne pour chaque ligne des paroles.';

  @override
  String get romanizationEditorInfo =>
      'Les lignes suivent l’ordre des paroles ; laissez vide une ligne sans translittération. Ce que vous écrivez ici prime sur celle trouvée.';

  @override
  String get romanizationEmptyWarn => 'Rien à enregistrer';

  @override
  String get romanizationSaveA11y => 'Enregistrer la translittération';

  @override
  String get romanizationSaved => 'Translittération enregistrée';

  @override
  String get romanizationUnavailable =>
      'Translittération indisponible pour ces paroles';

  @override
  String get romanizationDownloading =>
      'Téléchargement du dictionnaire chinois…';

  @override
  String get chineseDictionary => 'Dictionnaire chinois';

  @override
  String get chineseDictionaryDownload => 'Télécharger';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, le dictionnaire chinois de MDBG utilisé pour la translittération. Licence CC BY-SA 4.0 : https://creativecommons.org/licenses/by-sa/4.0/ Source : https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody =>
      'Les modifications n’ont pas été enregistrées.';

  @override
  String get queueUpNext => 'Ensuite dans la file';

  @override
  String get downloadedNoPlaylist => 'Téléchargés hors playlist';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Tous les titres téléchargés sont déjà dans une playlist';

  @override
  String get pauseOnZeroVolume => 'Mettre en pause quand le volume est à zéro';

  @override
  String get extMatching => 'association en cours';

  @override
  String get extFindByHand => 'Chercher à la main';

  @override
  String get extNotFoundLabel => 'introuvable, chercher à la main';

  @override
  String get extDownloadAll => 'Tout télécharger';

  @override
  String get extNotPublic =>
      'Cette playlist n’est pas publique ou n’existe pas';

  @override
  String get extUnreadable =>
      'Impossible de lire cette playlist (la page a changé)';

  @override
  String get extExportifyFull => 'Importer la playlist complète avec Exportify';

  @override
  String extTruncated(int count) {
    return 'Je montre les $count premiers titres.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'En remontant le volume, la musique reprend, seulement si cette fonction l’a mise en pause.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Position $n sur $total';
  }

  @override
  String get queueReorderHandle => 'Faites glisser pour réorganiser';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '1 résultat',
      zero: '0 résultat',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Enregistrée sous « $name »';
  }

  @override
  String get extSaveNothing => 'Aucun titre prêt à enregistrer';

  @override
  String get shareLinkInvalid => 'Ce lien de partage n’est pas valide';

  @override
  String get shareImportBusy => 'Une importation est déjà en cours';

  @override
  String get shareImportNeedsYoutube =>
      'Pour écouter, il faut la version complète de FreeKmusic.';

  @override
  String get shareImportOffline =>
      'Une connexion est nécessaire pour importer les titres';

  @override
  String get shareImportNetwork => 'Vérifie ta connexion et réessaie';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return 'Recherche de $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Enregistrée sous « $name » : $found sur $total';
  }

  @override
  String get extRefresh => 'Actualiser';

  @override
  String shazamAdded(String title) {
    return 'Ajouté à Da Shazam : $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Déjà dans Da Shazam : $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'Introuvable sur YouTube Music : $title';
  }

  @override
  String get shazamOffline =>
      'Pas de connexion : le titre de Shazam n’a pas été ajouté.';

  @override
  String get ytErrInternal =>
      'Erreur interne de l’application (pas de YouTube) : redémarrez l’application et réessayez';

  @override
  String get activityYtDlp => 'Téléchargement de yt-dlp';

  @override
  String get ytDlpMissingBanner =>
      'yt-dlp est absent : il faut pour chercher et télécharger en ligne';

  @override
  String get csvImportNoPortal =>
      'Le sélecteur de fichiers ne répond pas : installez xdg-desktop-portal-gtk (ou xdg-desktop-portal-kde) et redémarrez la session';

  @override
  String get logPlayFailed => 'Lecture impossible';

  @override
  String logPlayFailedSub(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get chartGenrePop => 'Pop';

  @override
  String get chartGenreRap => 'Rap et Hip-hop';

  @override
  String get chartGenreRock => 'Rock';

  @override
  String get chartGenreDance => 'Dance et Électronique';

  @override
  String get chartGenreRnb => 'R&B et Soul';

  @override
  String get chartGenreLatin => 'Latine et Reggaeton';

  @override
  String get chartGenreItalian => 'Italienne';

  @override
  String get chartGenreIndie => 'Indie et Alternatif';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Classique';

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
    return 'Classement Deezer, mis à jour $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Classement Apple Music, $country, mis à jour $when';
  }

  @override
  String get chartGridTitle => 'Top 20 par genre';

  @override
  String get chartCountryTitle => 'Pays des classements';

  @override
  String get chartCountryAuto => 'Automatique (région de l’appareil)';

  @override
  String get storageWhere => 'Où tu gardes ta musique';

  @override
  String get storageModeDevice => 'Sur l’appareil';

  @override
  String get storageModeStream => 'En streaming';

  @override
  String get downloadFolder => 'Où enregistrer les téléchargements';

  @override
  String get downloadFolderDefault => 'Le dossier Musique (par défaut)';

  @override
  String get downloadFolderReset => 'Revenir au dossier par défaut';

  @override
  String get downloadMemory => 'Stockage des téléchargements';

  @override
  String get downloadMemoryInternal => 'Stockage interne';

  @override
  String downloadMemorySd(String name) {
    return 'Carte SD ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'Carte SD absente ($name)';
  }

  @override
  String get downloadMemoryRestart =>
      'Le changement s’applique au prochain démarrage.';

  @override
  String get downloadMemorySdLegacy =>
      'Sur cette version d’Android, les fichiers de la carte SD sont dans le dossier de l’appli et disparaissent si vous la désinstallez.';

  @override
  String get onboardingStorageSdHint =>
      'Garder téléchargements et cache sur la carte SD.';

  @override
  String get onboardingStorageTitle => 'Où gardes-tu ta musique ?';

  @override
  String get onboardingStorageBody =>
      'Tu peux garder les titres comme fichiers sur l’appareil, ou les enregistrer et les écouter en streaming. Tu peux changer à tout moment dans les réglages.';

  @override
  String onboardingStorageFree(String size) {
    return 'Espace libre : $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '« Ajouter » télécharge le fichier : il reste sur l’appareil et se lit sans réseau.';

  @override
  String get onboardingStorageStreamHint =>
      '« Ajouter » enregistre le titre dans la bibliothèque sans fichier : il se lit en streaming et prend peu de place.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres sur $total disponibles',
      one: '1 titre sur $total disponible',
      zero: '0 titre sur $total disponible',
    );
    return 'Hors ligne : $_temp0';
  }

  @override
  String get addToLibrary => 'Ajouter à la bibliothèque';

  @override
  String get ytDownloadOnDevice => 'Télécharger sur l’appareil';

  @override
  String get libraryFilterLabel => 'Filtre de la bibliothèque';

  @override
  String get libraryAddFailed =>
      'Impossible d’ajouter le titre à la bibliothèque';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added ajoutés à la bibliothèque, $failed en échec';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ajoutés à la bibliothèque',
      one: '1 titre ajouté à la bibliothèque',
      zero: '0 titres ajoutés à la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added ajoutés à la bibliothèque, $skipped déjà présents ou en cours';
  }

  @override
  String get noStreamedTracks =>
      'Aucun titre en streaming. Utilisez « Ajouter à la bibliothèque » sur un titre en ligne.';

  @override
  String get autoBackup => 'Sauvegarde automatique';

  @override
  String get autoBackupHint =>
      'Une fois par semaine, une sauvegarde est enregistrée dans le dossier choisi, en gardant les 3 dernières.';

  @override
  String get autoBackupFolder => 'Dossier de la sauvegarde';

  @override
  String get autoBackupNever => 'jamais';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, dernière : $last';
  }

  @override
  String get logBackup => 'Sauvegarde automatique';

  @override
  String get logBackupSub => 'Enregistrée dans le dossier choisi.';

  @override
  String get autoBackupHintAndroid =>
      'Les sauvegardes vont dans Documents/FreeKmusic : copiez-les ailleurs pour les garder en sécurité.';

  @override
  String get logBackupFailed => 'Échec de la sauvegarde automatique';

  @override
  String get qualityDownload => 'Qualité des téléchargements';

  @override
  String get qualityStream => 'Qualité du streaming';

  @override
  String get qualityHigh => 'Haute';

  @override
  String get qualityMedium => 'Moyenne (~128 kbps)';

  @override
  String get qualityLow => 'Basse (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Libérer de l’espace';

  @override
  String get freeSpaceIntro =>
      'Ces titres passent en streaming : le fichier est supprimé, les favoris, les playlists et les écoutes restent.';

  @override
  String get freeSpaceStale => 'Non écoutés depuis 90 jours';

  @override
  String get freeSpaceOthers => 'Autres téléchargements';

  @override
  String freeSpaceAll(int n, String size) {
    return 'Tous les téléchargements ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return 'Libérer $size';
  }

  @override
  String get freeSpaceEmpty => 'Aucun téléchargement à libérer.';

  @override
  String get freeSpaceBusy =>
      'Une analyse est en cours : réessayez quand elle sera terminée.';

  @override
  String get freeSpaceConfirmTitle => 'Libérer l’espace ?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres passent en streaming et leurs fichiers sont supprimés.',
      one: '1 titre passe en streaming et son fichier est supprimé.',
      zero: '0 titres passent en streaming et leurs fichiers sont supprimés.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres libérés',
      one: '1 titre libéré',
      zero: '0 titres libérés',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n titres n’ont pas été libérés : leurs fichiers sont toujours là.',
      one: '1 titre n’a pas été libéré : son fichier est toujours là.',
      zero: '0 titres n’ont pas été libérés : leurs fichiers sont toujours là.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres en téléchargement',
      one: '1 titre en téléchargement',
      zero: '0 titres en téléchargement',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Déjà tout hors ligne';

  @override
  String logVanishedReplaced(String name) {
    return 'Titre remplacé : $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Titre plus disponible : $name';
  }

  @override
  String get karaoke => 'Karaoke';

  @override
  String get karaokeVoice => 'Voix';

  @override
  String karaokePercent(int percent) {
    return '$percent %';
  }

  @override
  String karaokePill(int percent) {
    return 'Voix $percent %';
  }

  @override
  String get karaokeBypassed => 'Désactivé sur les épisodes et la radio';

  @override
  String get karaokeHighQualityNote =>
      'Séparation sur le téléphone, environ 1 à 2 minutes.';

  @override
  String get karaokeHighQualityModel => 'Téléchargement du modèle';

  @override
  String get karaokeHighQualitySeparating => 'Séparation sur le téléphone';

  @override
  String get karaokeHighQualityWaiting =>
      'En attente du téléchargement du titre';

  @override
  String get karaokeHighQualityFailed =>
      'Séparation échouée : l’original continue.';

  @override
  String get showKaraoke => 'Afficher le karaoké';

  @override
  String get showKaraokeHint => 'Le bouton micro dans le lecteur';

  @override
  String karaokeCostModel(int mb) {
    return 'Télécharge $mb Mo la première fois';
  }

  @override
  String get karaokeCostTrack => 'Le titre doit être téléchargé en entier';

  @override
  String get karaokeStart => 'Lancer';

  @override
  String get karaokeRetry => 'Réessayer';

  @override
  String get grantPermission => 'Autoriser';

  @override
  String get audioPermissionBanner =>
      'Sans l’autorisation de lire l’audio, FreeKmusic ne voit pas votre musique.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres illisibles',
      one: '1 titre illisible',
      zero: '0 titres illisibles',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder =>
      'Karaoké activé depuis 20 minutes sans être utilisé';

  @override
  String get karaokeTurnOff => 'Désactiver';

  @override
  String get instrumentalTrack => 'Morceau instrumental';

  @override
  String get backupContents =>
      'La sauvegarde contient : bibliothèque, pochettes, playlists (intelligentes aussi) et favoris, écoutes, paroles, radios, podcasts, artistes suivis, réglages et thèmes. La musique n’y est pas.';

  @override
  String get backupExportPlaylists => 'Exporter les playlists';

  @override
  String get backupExportPlaylistsHint =>
      'Un fichier par playlist, à utiliser ailleurs.';

  @override
  String get backupImportPlaylists => 'Importer des playlists';

  @override
  String get backupImportPlaylistsHint =>
      'Depuis un fichier de playlist (CSV).';

  @override
  String get restoreRestarting =>
      'Prêt : l’app redémarre pour terminer la restauration.';

  @override
  String get restoreSearchOnline => 'Chercher en ligne';

  @override
  String get restoreListCopied => 'Liste copiée dans le presse-papiers';

  @override
  String get deselectAll => 'Tout désélectionner';

  @override
  String get downloadBarDone => 'Téléchargé';

  @override
  String downloadBarProgress(int percent) {
    return 'Téléchargement… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Télécharger aussi les fichiers';

  @override
  String get csvImportDownloadTooHint =>
      'Les titres sont normalement enregistrés en streaming, sans fichier. Activé, ils sont aussi téléchargés sur l’appareil.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'Les titres que vous téléchargez vont dans le dossier FreeKmusic, à l’intérieur du dossier choisi ici.';

  @override
  String get albumMissingTitle => 'Autres titres de l’album';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres en streaming',
      one: '1 titre en streaming',
      zero: '0 titres en streaming',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return 'Tu utilises les données mobiles. $_temp0, environ $mb Mo : télécharger ?';
  }

  @override
  String get modelsTitle => 'Traductions et dictionnaires téléchargés';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count installés, $size',
      one: '1 installé, $size',
      zero: 'Aucun installé',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Espace occupé : $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Installé, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'Non installé, environ $size';
  }

  @override
  String get modelsDownloading => 'Téléchargement…';

  @override
  String get modelsQueued => 'En attente';

  @override
  String get modelsOffline =>
      'Une connexion est nécessaire pour télécharger les modèles.';

  @override
  String get modelsLoadFailed => 'Impossible de lire les modèles.';

  @override
  String get modelsCancelled =>
      'Annulé. Le téléchargement d’une langue déjà lancé ne peut pas être arrêté.';

  @override
  String modelsDeleteOne(String name) {
    return 'Supprimer $name';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Télécharger la sélection ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Supprimer la sélection ($count)';
  }

  @override
  String get modelsDownloadTitle => 'Télécharger les modèles sélectionnés ?';

  @override
  String modelsDownloadBody(String size) {
    return 'Environ $size seront téléchargés.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'Vous utilisez les données mobiles. Environ $size seront téléchargés : continuer ?';
  }

  @override
  String get modelsDeleteTitle => 'Supprimer les modèles sélectionnés ?';

  @override
  String modelsDeleteBody(String size) {
    return 'Environ $size seront libérés. Vous pourrez les retélécharger ici.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Échec du téléchargement : $name. Vérifiez la connexion et réessayez.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'Suppression impossible : $name. Réessayez.';
  }

  @override
  String get syncNow => 'Synchroniser maintenant';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists retirées',
      one: '1 playlist retirée',
      zero: '0 playlist retirée',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoris ajoutés',
      one: '1 favori ajouté',
      zero: '0 favoris ajoutés',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoris retirés',
      one: '1 favori retiré',
      zero: '0 favoris retirés',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres enregistrés',
      one: '1 titre enregistré',
      zero: '0 titres enregistrés',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés des enregistrés',
      one: '1 titre retiré des enregistrés',
      zero: '0 titres retirés des enregistrés',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cœurs ajoutés',
      one: '1 cœur ajouté',
      zero: '0 cœurs ajoutés',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cœurs retirés',
      one: '1 cœur retiré',
      zero: '0 cœurs retirés',
    );
    return '$_temp0';
  }

  @override
  String syncTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paroles',
      one: '1 parole',
      zero: '0 paroles',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes',
      one: '1 écoute',
      zero: '0 écoutes',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'À recevoir : $items';
  }

  @override
  String get syncSettingsTitle =>
      'Réglages différents (choisis lesquels appliquer)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'ici : $local, là : $remote';
  }

  @override
  String get syncOn => 'activé';

  @override
  String get syncOff => 'désactivé';

  @override
  String get syncSettingUndo => 'Afficher « Annuler » après une action';

  @override
  String get syncSettingSortDirection => 'Sens du tri';

  @override
  String get syncSettingShuffleEvery =>
      'Casuale+: une suggestion tous les combien de titres';

  @override
  String get syncSettingCrossfade => 'Durée du fondu enchaîné';

  @override
  String get syncRemovalNote =>
      'Certains éléments seront retirés de la bibliothèque de cet appareil. Les fichiers ne sont jamais supprimés.';

  @override
  String syncApplyRemoving(int count) {
    return 'Appliquer et retirer $count';
  }

  @override
  String get syncNotMineNote =>
      'Seules les playlists arrivent. Si tu attendais plus, marque cet appareil comme le tien aussi sur l’autre.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Synchronisés : $count éléments',
      one: 'Synchronisé : 1 élément',
      zero: 'Rien à synchroniser',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return 'La $version est arrivée';
  }

  @override
  String updateFrom(String version) {
    return 'depuis la $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Mettre à jour ($size Mo)';
  }

  @override
  String get updateSelfHint =>
      'L’appli se ferme, se met à jour et se rouvre. Tes données restent.';

  @override
  String get updateBrowserHint =>
      'Le navigateur s’ouvre pour télécharger le fichier. Tes données restent.';

  @override
  String get updateKeepListening => 'Tu peux continuer à écouter.';

  @override
  String get updateHighlight => 'À la une';

  @override
  String get updateAlsoHere => 'Aussi dans cette version';

  @override
  String updateFixes(int count) {
    return 'Corrections ($count)';
  }

  @override
  String get updateFixesGeneric => 'Corrections et améliorations';

  @override
  String get updateAllChanges => 'Toutes les modifications sur GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Mise à jour vers la $version';
  }

  @override
  String get whatsNewSafe =>
      'La bibliothèque, les playlists et les réglages sont là où vous les aviez laissés.';

  @override
  String get whatsNewStart => 'Terminé';

  @override
  String get whatsNewTile => 'Nouveautés de la version';

  @override
  String get updateNews => 'Nouveautés';

  @override
  String get updateNew => 'nouvelle';

  @override
  String get shareKindTrack => 'Titre';

  @override
  String get shareUntitled => 'Sans titre';

  @override
  String get libraryHistorySub => 'Écoutés récemment';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count genres',
      one: '1 genre',
      zero: '0 genres',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers sont hors des dossiers de la bibliothèque',
      one: 'Le fichier est hors des dossiers de la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Ajouter à la bibliothèque';

  @override
  String get openPortalFile =>
      'Le fichier est hors des dossiers que l’app peut lire : ajoutez son dossier depuis la Bibliothèque';

  @override
  String get flatpakDataTitle => 'Données d’une autre version ?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'Cette app Flatpak utilise son propre dossier de données, vide. Si vous utilisiez AppImage ou deb, votre bibliothèque est dans $oldDir. Pour l’amener ici, fermez l’app, collez cette commande dans un terminal (hors Flatpak), puis rouvrez l’app : données et réglages iront dans $newDir. L’app ne copie rien toute seule.';
  }

  @override
  String get flatpakDataCopy => 'Copier la commande';

  @override
  String get updateFlatpakHint =>
      'Je télécharge le fichier ; fermez ensuite l’app et collez la commande dans un terminal.';

  @override
  String tableSortBy(String column) {
    return 'Trier par $column';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, croissant';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, décroissant';
  }

  @override
  String get tableNumberColumn => 'Numéro';

  @override
  String get viewDensity => 'Densité de la grille';

  @override
  String get densitySmall => 'petite';

  @override
  String get densityMedium => 'moyenne';

  @override
  String get densityLarge => 'grande';

  @override
  String get settingsPageShortcuts => 'Raccourcis';

  @override
  String get shortcutGroupPlayback => 'Lecture';

  @override
  String get shortcutGroupNavigation => 'Navigation';

  @override
  String get shortcutGroupSearch => 'Recherche';

  @override
  String get shortcutGroupApp => 'Application';

  @override
  String get shortcutPlayPause => 'Lecture ou pause';

  @override
  String get shortcutPrevious => 'Titre précédent';

  @override
  String get shortcutNext => 'Titre suivant';

  @override
  String get shortcutVolumeDown => 'Baisser le volume';

  @override
  String get shortcutVolumeUp => 'Augmenter le volume';

  @override
  String get shortcutBack => 'Retour';

  @override
  String get shortcutForward => 'Avancer';

  @override
  String get shortcutReload => 'Recharger la page';

  @override
  String get shortcutSettings => 'Ouvrir les réglages';

  @override
  String get shortcutSearch => 'Aller à la recherche';

  @override
  String get shortcutPasteLink => 'Rechercher et coller un lien';

  @override
  String get shortcutShowList => 'Afficher la liste des raccourcis';

  @override
  String get shortcutQuit => 'Quitter FreeKmusic';

  @override
  String get shortcutKeySpace => 'Espace';

  @override
  String get trayPlayPause => 'Lecture/Pause';

  @override
  String get trayNext => 'Suivant';

  @override
  String get trayShowHide => 'Afficher/Masquer';

  @override
  String get trayQuit => 'Quitter';

  @override
  String get closeToTray => 'La musique continue quand on ferme la fenêtre';

  @override
  String get closeToTrayHint =>
      'Fermer la fenêtre laisse la musique en arrière-plan, avec le menu dans la zone de notification. Désactivé sous Linux : GNOME n’affiche la zone qu’avec l’extension AppIndicator.';

  @override
  String get closeToTrayUnavailable =>
      'Ce bureau n’a pas de zone de notification : la fenêtre se ferme toujours.';

  @override
  String get dropHint => 'Déposez pour écouter';

  @override
  String get dropRejected =>
      'Déposez uniquement des fichiers audio, pas des dossiers';

  @override
  String get playlistSearchOrCreate => 'Chercher ou créer une playlist';

  @override
  String playlistCreateNamed(String name) {
    return 'Créer « $name »';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ajouter à $n playlists',
      one: 'Ajouter à 1 playlist',
      zero: 'Ajouter à 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Déjà présent';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ajouté à $n playlists',
      one: 'Ajouté à 1 playlist',
      zero: 'Ajouté à 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'Aucune playlist nommée « $name »';
  }

  @override
  String get playlistAddFailed =>
      'Impossible d’ajouter les titres à une playlist';

  @override
  String get smartMixSwitch =>
      'Ajouter des titres similaires que vous n’avez pas';

  @override
  String get offerNothingToSend => 'Aucun de ces titres ne peut être envoyé';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent titres envoyés',
      one: '1 titre envoyé',
      zero: '0 titres envoyés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fichiers manquants',
      one: '1 fichier manquant',
      zero: '0 fichiers manquants',
    );
    return '$_temp0 sur $total à $name : $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent titres envoyés',
      one: '1 titre envoyé',
      zero: '0 titres envoyés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n flux non YouTube non envoyables',
      one: '1 flux non YouTube non envoyable',
      zero: '0 flux non YouTube non envoyables',
    );
    return '$_temp0 sur $total à $name : $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent titres envoyés',
      one: '1 titre envoyé',
      zero: '0 titres envoyés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non disponibles sur cet appareil',
      one: '1 non disponible sur cet appareil',
      zero: '0 non disponibles sur cet appareil',
    );
    return '$_temp0 sur $total à $name : $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent titres envoyés',
      one: '1 titre envoyé',
      zero: '0 titres envoyés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n non envoyables',
      one: '1 non envoyable',
      zero: '0 non envoyables',
    );
    return '$_temp0 sur $total à $name : $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'Playlist « $name »';
  }

  @override
  String continueOn(String name) {
    return 'Continuer sur $name';
  }

  @override
  String continueFrom(String name) {
    return 'Continuer ici depuis $name';
  }

  @override
  String get continueUnreachable => 'Injoignable';

  @override
  String get continueOutdated => 'Mets l’app à jour pour continuer ici';

  @override
  String get continueJamNote => 'Quitte la Jam pour continuer ailleurs';

  @override
  String continueListeningOn(String name) {
    return 'Écoute sur $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'Écoute sur $name : continuer ici';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Continuer ici : $track';
  }

  @override
  String continueArrived(String name) {
    return 'Suite depuis $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ignorés',
      one: '1 titre ignoré',
      zero: '0 titres ignorés',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'Suite depuis $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Continuer sur $name : fait';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name est injoignable';
  }

  @override
  String continueFailRefused(String name) {
    return '$name a refusé';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name n’a pas répondu à temps';
  }

  @override
  String get continueFailBusy => 'Un transfert est déjà en cours';

  @override
  String continueFailOutdated(String name) {
    return 'Mets l’app à jour sur $name pour continuer';
  }

  @override
  String get continueFailNothing => 'Rien n’est en lecture';

  @override
  String continueSharingWith(String name) {
    return 'Partage de titres avec $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return '$name joue $track';
  }

  @override
  String get continueSuggestionAction => 'Continuer ici';

  @override
  String get continueSuggestionDismiss => 'Pas maintenant';

  @override
  String get continueSuggestSetting => 'Suggérer de continuer ici';

  @override
  String get continueSuggestSettingHint =>
      'Affiche une invite quand un autre de vos appareils joue de la musique';

  @override
  String get playlistDeleted => 'Playlist supprimée';

  @override
  String get podcastDeleteFileTitle => 'Supprimer le fichier ?';

  @override
  String get podcastDeleteFileBody => 'Vous pourrez le télécharger à nouveau.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count fichiers ?',
      one: 'Supprimer 1 fichier ?',
      zero: 'Supprimer 0 fichiers ?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody =>
      'Vous pourrez les télécharger à nouveau.';

  @override
  String get podcastDeleteFiles => 'Supprimer les fichiers';

  @override
  String get podcastMarkHeardMany => 'Marquer comme écoutés';

  @override
  String get podcastMarkNotHeardMany => 'Marquer comme non écoutés';

  @override
  String get podcastStateStarted => 'Commencé';

  @override
  String get podcastStateNotDownloaded => 'Non téléchargé';

  @override
  String get podcastNoDescription => 'Aucune description.';

  @override
  String get podcastFilterUnplayed => 'Non écoutés';

  @override
  String get podcastFilterDownloaded => 'Téléchargés';

  @override
  String get podcastFilterStarted => 'Commencés';

  @override
  String get podcastEpisodeSearchHint => 'Rechercher dans les épisodes';

  @override
  String get podcastOrderNewest => 'Afficher les plus récents d’abord';

  @override
  String get podcastOrderOldest => 'Afficher les plus anciens d’abord';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers non supprimés',
      one: '1 fichier non supprimé',
      zero: '0 fichiers non supprimés',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'L’action a échoué sur certains épisodes';

  @override
  String get offlineAutoTitle => 'Télécharger seul les titres des listes';

  @override
  String get offlineAutoSub =>
      'Télécharge seul les titres des listes choisies, sans les données mobiles';

  @override
  String get offlineBatteryNotice =>
      'Le téléchargement automatique consomme de la batterie';

  @override
  String get offlineListFavorites => 'Favoris';

  @override
  String get offlineListDaylist => 'Daylist du moment';

  @override
  String get offlineListRecent => '50 derniers écoutés';

  @override
  String get offlineCapTitle => 'Espace pour le hors ligne';

  @override
  String offlineRowTitle(String size) {
    return 'Hors ligne : $size';
  }

  @override
  String get offlineCleared => 'Zone hors ligne vidée';

  @override
  String get offlineDownloadNow => 'Télécharger maintenant';

  @override
  String get offlineMeteredAsk =>
      'Vous utilisez les données mobiles. Télécharger quand même ?';

  @override
  String get offlineSection => 'Hors ligne';

  @override
  String offlineProgress(int done, int total) {
    return '$done titres sur $total';
  }

  @override
  String get offlineClearFailed => 'Impossible de vider la zone hors ligne';

  @override
  String get offlineClearAsk =>
      'Vider la zone Hors ligne ? Les titres repassent en streaming.';

  @override
  String get offlineNoNetwork => 'Pas de connexion : téléchargement impossible';

  @override
  String get resumeSection => 'Reprendre quand je branche le casque';

  @override
  String get resumeHint =>
      'La file reprend où elle était quand l’appareil choisi se connecte';

  @override
  String get resumeNoDevices =>
      'Aucun appareil Bluetooth associé : associe-en un dans les réglages d’Android';

  @override
  String get resumePermission =>
      'L’autorisation Bluetooth est nécessaire pour voir les appareils';

  @override
  String get resumePermissionDenied =>
      'Autorisation refusée : active-la dans les réglages de l’app';

  @override
  String get resumeReadFailed => 'Impossible de lire les appareils Bluetooth';

  @override
  String get resumeAuto => 'Reprendre tout seul';

  @override
  String get resumeAutoHint =>
      'Android demande de confirmer chaque appareil, une seule fois';

  @override
  String resumeDevice(String name) {
    return 'Reprendre avec $name';
  }

  @override
  String get betterMenu => 'Chercher une meilleure version';

  @override
  String get betterTitle => 'Meilleure version';

  @override
  String get betterSearching => 'Recherche en ligne…';

  @override
  String get betterDownloading => 'Téléchargement de la version trouvée…';

  @override
  String get betterNotFound => 'Il n’y a pas de meilleure version en ligne.';

  @override
  String get betterNow => 'Actuel';

  @override
  String get betterFound => 'Trouvée en ligne';

  @override
  String get betterQuality => 'Qualité';

  @override
  String get betterDuration => 'Durée';

  @override
  String get betterFormat => 'Format';

  @override
  String get betterListenNow => 'Écouter le fichier actuel';

  @override
  String get betterListenFound => 'Écouter la version trouvée';

  @override
  String betterTruncated(int seconds) {
    return 'Votre fichier se termine $seconds s avant la version trouvée : il est tronqué.';
  }

  @override
  String get betterTrashNote =>
      'L’ancien fichier va dans la corbeille de l’app pendant 30 jours : vous pouvez l’y restaurer. Playlists, écoutes, favori et paroles restent avec le titre. Les tags ne sont écrits dans le nouveau fichier que si l’écriture des tags est activée.';

  @override
  String get betterListenFirst =>
      'Écoutez la version trouvée avant de remplacer.';

  @override
  String get betterReplace => 'Remplacer';

  @override
  String get betterDiscard => 'Écarter';

  @override
  String get betterReplaced =>
      'Fichier remplacé. L’ancien est dans la corbeille de l’app.';

  @override
  String get betterErrNetwork =>
      'Réseau ou téléchargement en échec : le titre est inchangé.';

  @override
  String get betterErrDeleteRefused =>
      'Le système a refusé de supprimer l’ancien fichier : le titre est inchangé.';

  @override
  String get betterErrIo => 'Erreur de fichier : le titre est inchangé.';

  @override
  String get trashTitle => 'Corbeille de l’app';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers, conservés 30 jours',
      one: '1 fichier, conservé 30 jours',
      zero: 'Vide',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'La corbeille est vide.';

  @override
  String get trashRestore => 'Restaurer';

  @override
  String trashRestoreLabel(String title) {
    return 'Restaurer $title';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expire dans $days jours',
      one: 'Expire dans 1 jour',
      zero: 'Expire dans 0 jours',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'Fichier restauré.';

  @override
  String get trashRestoreFailed => 'Échec de la restauration. Réessayez.';

  @override
  String get healthBetterVersion => 'Meilleure version';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count ans',
      one: 'Il y a 1 an',
      zero: 'Il y a 0 ans',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Téléchargé ici';

  @override
  String get smartFlagStreamOnly => 'Streaming uniquement';

  @override
  String get smartFlagOffline => 'Disponible hors ligne';

  @override
  String get smartFieldDevice => 'Sur l’appareil';

  @override
  String smartDeviceUpdated(String date) {
    return 'mis à jour le $date';
  }

  @override
  String get smartDeviceNeverSynced => 'pas encore synchronisé';

  @override
  String get smartDeviceUnknown => 'appareil inconnu';

  @override
  String get smartDeviceNone =>
      'Aucun appareil à vous : marquez un appareil associé comme le vôtre dans les réglages.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lire les titres d’il y a $count ans',
      one: 'Lire les titres d’il y a 1 an',
      zero: 'Lire les titres d’il y a 0 ans',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Tout déplacer vers un autre appareil';

  @override
  String get moveSectionHint =>
      'Déplace tout vers un autre appareil du même réseau. Celui-ci reste tel quel.';

  @override
  String get moveSend => 'Envoyer d’ici';

  @override
  String get moveSendHint =>
      'C’est l’ancien : les données et les fichiers partent d’ici.';

  @override
  String get moveReceive => 'Recevoir ici';

  @override
  String get moveReceiveHint =>
      'C’est le nouveau : il attend un autre appareil.';

  @override
  String get moveOfferTitle => 'Tu viens d’un autre appareil ?';

  @override
  String get moveOfferBody =>
      'Apporte ici ta bibliothèque, tes playlists, podcasts et fichiers audio depuis l’ancien téléphone ou ordinateur. Le même Wi-Fi suffit.';

  @override
  String get moveOfferNote =>
      'L’ancien appareil ne perd rien. Tu le retrouves plus tard dans Réglages, sous Tout déplacer vers un autre appareil.';

  @override
  String get moveSkip => 'Passer';

  @override
  String get movePhasePair => 'Associer';

  @override
  String get movePhaseCheck => 'Vérifier';

  @override
  String get movePhaseCopy => 'Transférer';

  @override
  String get movePhaseDone => 'Terminé';

  @override
  String get movePinTitle => 'Saisis ce code PIN sur l’ancien';

  @override
  String get movePinBody =>
      'Sur l’ancien, ouvre Paramètres, Sauvegarde, Tout déplacer vers un autre appareil, Envoyer d’ici et choisis cet appareil.';

  @override
  String get moveWaitingPin => 'En attente de l’ancien appareil';

  @override
  String get movePickTitle => 'Choisis le nouvel appareil';

  @override
  String get movePickBody => 'Le code PIN s’affiche sur l’appareil qui reçoit.';

  @override
  String get moveNoPeers => 'Aucun appareil trouvé sur le même réseau.';

  @override
  String get moveChecking => 'Vérification des deux appareils';

  @override
  String get moveAskingOld => 'Réponds sur l’ancien appareil';

  @override
  String get moveAskingOldBody =>
      'L’ancien affiche la question « Tout envoyer ici ? ».';

  @override
  String moveConfirmTitle(String name) {
    return 'Tout envoyer à $name ?';
  }

  @override
  String get moveConfirmBody =>
      'Bibliothèque, playlists, podcasts et fichiers audio y sont copiés. Cet appareil reste tel quel.';

  @override
  String get moveConfirmSend => 'Envoyer';

  @override
  String get moveSpaceTitle => 'Espace insuffisant';

  @override
  String moveSpaceBody(String needed, String free) {
    return 'Il faut $needed, $free libres. Libère de la place sur le nouveau et réessaie : rien n’a été copié.';
  }

  @override
  String get moveExistsTitle => 'Il y a déjà des titres ici';

  @override
  String get moveExistsBody => 'Que dois-je en faire ?';

  @override
  String get moveReplace => 'Remplacer';

  @override
  String get moveReplaceHint =>
      'Le nouveau devient identique à l’ancien. Ce qui s’y trouve est supprimé et l’app redémarre.';

  @override
  String get moveMerge => 'Fusionner';

  @override
  String get moveMergeHint => 'Ce qui manque est ajouté, sans rien supprimer.';

  @override
  String get moveCopying => 'Copie des fichiers audio';

  @override
  String moveProgress(String done, String total) {
    return '$done sur $total';
  }

  @override
  String moveCurrent(String name) {
    return 'En cours : $name';
  }

  @override
  String get moveApplying => 'Mise en place de la bibliothèque et des données';

  @override
  String get moveDoneTitle => 'Déménagement terminé';

  @override
  String get moveNeedsUpdate => 'Mets l’app à jour pour le déménagement';

  @override
  String get moveNeedsUpdateBody =>
      'L’autre appareil a une version de l’app sans le déménagement. Mets-la à jour et réessaie.';

  @override
  String get moveUpdateThis => 'Mets l’app à jour sur cet appareil';

  @override
  String get moveUpdateThisBody =>
      'Les données de l’autre appareil sont plus récentes que cette app. Mets à jour et réessaie.';

  @override
  String get moveDeclined => 'L’ancien appareil a refusé.';

  @override
  String get moveRefused => 'Ces deux appareils ne sont pas associés.';

  @override
  String get moveBusy => 'Un autre déménagement est déjà en cours.';

  @override
  String get moveFailed => 'Un problème est survenu : réessaie.';

  @override
  String get moveUnreachable =>
      'L’autre appareil ne répond pas. Vérifie le réseau.';

  @override
  String get moveSendWait => 'En attente du nouveau';

  @override
  String get moveSendWaitBody =>
      'Lance le déménagement sur le nouveau : la question s’affichera ici.';

  @override
  String get moveSending => 'Envoi de la bibliothèque';

  @override
  String get moveSendingBody =>
      'Aucun fichier ni donnée de cet appareil n’est touché.';

  @override
  String get moveProgressLabel => 'Progression du déménagement';

  @override
  String movePinFrom(String name) {
    return 'Demande de $name';
  }

  @override
  String get moveIssuesTitle => 'Non copiés ou renommés';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name : $reason';
  }

  @override
  String get moveReasonRenamedExists => 'renommé : le nom existait déjà';

  @override
  String get moveReasonRenamedRefused =>
      'renommé : le système de fichiers a refusé le nom';

  @override
  String get moveReasonUnreadable => 'non lu depuis l’ancien appareil';

  @override
  String get moveReasonHashMismatch => 'contenu différent après le transfert';

  @override
  String get moveReasonNoSpace => 'plus d’espace';

  @override
  String get moveReasonWriteFailed => 'écriture impossible';

  @override
  String get moveReasonCancelled => 'annulé';

  @override
  String get moveSendEnded => 'Le déménagement est terminé';

  @override
  String get moveSendEndedBody =>
      'Le nouvel appareil a clos le déménagement (terminé ou annulé). Tu peux fermer cette page.';

  @override
  String get moveKeepTitle => 'Transfert en cours';

  @override
  String get moveKeepText => 'FreeKmusic transfère la bibliothèque.';

  @override
  String get moveKeepStop => 'Arrêter';

  @override
  String get moveStageData => 'Données';

  @override
  String get moveStageFiles => 'Fichiers';

  @override
  String moveFilesCount(String done, String total) {
    return '$done sur $total fichiers';
  }

  @override
  String get moveEtaLabel => 'Temps estimé';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'environ $minutes minutes',
      one: 'environ 1 minute',
      zero: 'moins d’une minute',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'Tu peux éteindre l’écran : si le réseau tombe, ça reprend là où c’était.';

  @override
  String moveAnnounce(int percent) {
    return 'Transfert : $percent %';
  }

  @override
  String get moveLiteTitle => 'Version lite';

  @override
  String get moveLiteBody =>
      'Les titres en streaming ne seront pas lus dans cette version.';

  @override
  String get moveLiteContinue => 'Continuer';

  @override
  String get moveResumeTitle => 'Reprendre le transfert ?';

  @override
  String moveResumeBody(String name) {
    return 'Le transfert depuis $name a été interrompu. Les fichiers déjà copiés et vérifiés ne sont pas copiés à nouveau.';
  }

  @override
  String get moveResume => 'Reprendre';

  @override
  String get moveRestart => 'Recommencer';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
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
      zero: '0 playlists',
    );
    return '$_temp0';
  }

  @override
  String moveSumCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers copiés',
      one: '1 fichier copié',
      zero: '0 fichiers copiés',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers ignorés',
      one: '1 fichier ignoré',
      zero: '0 fichiers ignorés',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'Sur l’autre appareil, ouvre « Envoyer d’ici » : j’attends qu’il soit prêt.';

  @override
  String get moveStoppedByOld =>
      'L’autre appareil a arrêté le déménagement. Ce qui est déjà arrivé reste : tu peux reprendre plus tard.';

  @override
  String get lcheckTitle => 'Contrôle de la bibliothèque';

  @override
  String get lcheckInOrder => 'Titres en ordre';

  @override
  String lcheckOutOf(String total) {
    return 'sur $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ont',
      one: '1 titre a',
      zero: '0 titres ont',
    );
    return '$_temp0 au moins un problème. Un titre peut figurer dans plusieurs sections.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder titres en ordre sur $total';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contrôles, une règle chacun',
      one: '1 contrôle, une règle',
      zero: '0 contrôles, une règle chacun',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Rien trouvé en ligne';

  @override
  String get lcheckNothingFoundSub => 'La recherche en ligne n’a rien donné';

  @override
  String get lcheckNothingFoundRule =>
      'Règle : la recherche en ligne n’a rien trouvé et vous n’avez pas choisi « C’est bon comme ça ».';

  @override
  String get lcheckNothingFoundEmpty => 'Aucun titre sans résultat en ligne.';

  @override
  String get lcheckMissingTagsTitle => 'Sans données';

  @override
  String get lcheckMissingTagsSub =>
      'Artiste, album, année ou genre manquant dans les tags';

  @override
  String get lcheckMissingTagsRule =>
      'Règle : les tags n’ont pas l’artiste, l’album, l’année ou le genre.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Tous les titres ont artiste, album, année et genre.';

  @override
  String get lcheckNoCoverTitle => 'Sans pochette';

  @override
  String get lcheckNoCoverSub => 'Aucune image dans le fichier ni le dossier';

  @override
  String get lcheckNoCoverRule => 'Règle : le titre n’a pas de pochette.';

  @override
  String get lcheckNoCoverEmpty => 'Tous les titres ont une pochette.';

  @override
  String get lcheckNoLyricsTitle => 'Sans paroles';

  @override
  String get lcheckNoLyricsSub => 'Ni synchronisées ni simples';

  @override
  String get lcheckNoLyricsRule =>
      'Règle : le titre n’a ni paroles synchronisées ni paroles simples.';

  @override
  String get lcheckNoLyricsEmpty => 'Tous les titres ont des paroles.';

  @override
  String get lcheckMissingTitle => 'Introuvables';

  @override
  String get lcheckMissingSub => 'Fichier absent de l’appareil';

  @override
  String get lcheckMissingRule =>
      'Règle : le fichier n’est plus au chemin enregistré. Le titre reste dans les playlists tant que vous ne le retirez pas.';

  @override
  String get lcheckMissingEmpty => 'Tous les fichiers sont à leur place.';

  @override
  String get lcheckDuplicatesTitle => 'Doublons';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '1 groupe',
      zero: '0 groupes',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Règle : même enregistrement, durée à 3 s près. Les groupes marqués « Pas des doublons » ne comptent pas.';

  @override
  String get lcheckDuplicatesEmpty => 'Aucun doublon à fusionner.';

  @override
  String get lcheckBrokenTitle => 'Fichiers corrompus';

  @override
  String get lcheckBrokenSub => 'Ne s’ouvrent pas ou sont abîmés';

  @override
  String get lcheckBrokenRule =>
      'Règle : le fichier est là mais sans durée lisible ou vide.';

  @override
  String get lcheckBrokenEmpty => 'Aucun fichier corrompu.';

  @override
  String get lcheckLowQualityTitle => 'Basse qualité';

  @override
  String get lcheckLowQualitySub => 'Moins de 128 kbps';

  @override
  String get lcheckLowQualityRule => 'Règle : format avec perte sous 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'Aucun titre sous 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'Plus disponibles en ligne';

  @override
  String get lcheckUnavailableSub => 'Titre retiré du catalogue en ligne';

  @override
  String get lcheckUnavailableRule =>
      'Règle : le titre enregistré depuis YouTube ne s’ouvre plus en ligne.';

  @override
  String get lcheckUnavailableEmpty =>
      'Tous les titres enregistrés sont encore en ligne.';

  @override
  String get lcheckSearch => 'Chercher';

  @override
  String lcheckSearchAll(int count) {
    return 'Tout chercher ($count)';
  }

  @override
  String get lcheckRetry => 'Réessayer';

  @override
  String get lcheckRelocate => 'Retrouver';

  @override
  String get lcheckHide => 'Masquer';

  @override
  String get lcheckDismiss => 'C’est bon comme ça';

  @override
  String get lcheckIgnoreAll => 'Ignorer…';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorer $count titres ?',
      one: 'Ignorer 1 titre ?',
      zero: 'Ignorer 0 titres ?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'Les titres quittent cette section. Les masqués reviennent depuis « Titres masqués ».';

  @override
  String lcheckShowMore(int count) {
    return 'Afficher $count de plus';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Retirer de la bibliothèque ($count)';
  }

  @override
  String get lcheckRemoveNote =>
      'Une confirmation est demandée : le fichier n’est pas touché.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retirer $count titres de la bibliothèque ?',
      one: 'Retirer 1 titre de la bibliothèque ?',
      zero: 'Retirer 0 titres de la bibliothèque ?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'Les fichiers n’existent plus. Vous perdez favoris et playlists de ces titres.';

  @override
  String get lcheckRemoveBodyStreams =>
      'Ils restent dans les playlists et l’historique ; ils quittent seulement la bibliothèque.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés de la bibliothèque',
      one: '1 titre retiré de la bibliothèque',
      zero: '0 titres retirés de la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres masqués',
      one: '1 titre masqué',
      zero: '0 titres masqués',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres ignorés',
      one: '1 titre ignoré',
      zero: '0 titres ignorés',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Supprimer aussi les fichiers ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies masquées',
      one: '1 copie masquée',
      zero: '0 copies masquées',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Analyse lancée : les fichiers déplacés dans les dossiers de la bibliothèque reviennent seuls.';

  @override
  String get lcheckCheckNow => 'Vérifier maintenant';

  @override
  String get lcheckNotChecked => 'Non vérifié.';

  @override
  String get lcheckNotCheckedBody =>
      'Le contrôle utilise le réseau et ne démarre pas seul : aucun chiffre tant que vous ne le lancez pas.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get lcheckPartial =>
      'Contrôle interrompu : YouTube a demandé de ralentir. Le résultat est partiel.';

  @override
  String get lcheckRecheck => 'Revérifier';

  @override
  String lcheckCheckedOn(int count) {
    return '$count titres vérifiés.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Empreinte $fingerprint, associé le $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Retirer les anciens « $name » ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anciens appareils',
      one: '1 ancien appareil',
      zero: '0 anciens appareils',
    );
    return 'Retirer $_temp0 « $name » ?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Seul le plus récent (associé le $date) reste. Pour envoyer de nouveau aux autres sans code, il faudra vous associer à nouveau.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils marqués « à moi » restent',
      one: '1 appareil marqué « à moi » reste',
      zero: '0 appareils marqués « à moi » restent',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return 'Retirer le serveur $broker ?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'Il sort de la liste ; vous pouvez le rajouter ou rétablir ceux par défaut.';

  @override
  String get devicesSyncShort => 'Synchroniser';

  @override
  String get devicesOtherSection => 'Autre';

  @override
  String get devicesSettingsHint =>
      'Envoyer, Continuer ici, Jam, Synchroniser : tout depuis là';

  @override
  String get manualConnectionOn => 'Recevoir depuis le réseau local : activé';

  @override
  String get shareManualIntro =>
      'Utile seulement si les appareils ne se trouvent pas seuls';

  @override
  String get shareOpenDevices => 'Ouvrir Appareils';

  @override
  String get shareConnectTitle => 'Récupérer d’un autre appareil';

  @override
  String get shareAddressHelp =>
      'Saisissez ce qu’affiche l’autre dans « Connexion manuelle ».';

  @override
  String get sharePinHelp => '6 chiffres, change à chaque demande.';

  @override
  String get shareMineTitle => 'Laisser récupérer';

  @override
  String get offlineChoiceHint =>
      'Choisissez comment garder ces titres sans réseau';

  @override
  String get offlineForever => 'Pour toujours';

  @override
  String get offlineManaged => 'Gérés par l’app';

  @override
  String get offlineNone => 'Ne pas garder hors ligne';

  @override
  String get offlineAutoAsk =>
      'Activer « Télécharger seul les titres des listes » ?';

  @override
  String get offlineAutoAskBody =>
      'Il est désactivé : les titres gérés ne seront pas téléchargés tant que vous ne l’activez pas. Valable pour toutes les listes gérées.';

  @override
  String get offlineAutoAskYes => 'Activer';

  @override
  String get mobileDataTitle => 'Utiliser les données mobiles';

  @override
  String get mobileDataOnHint =>
      'Activé : tout peut utiliser les données mobiles.';

  @override
  String get mobileDataOffHint =>
      'Désactivé : tout attend le Wi-Fi, sauf les exceptions choisies dans « Plus d’options ».';

  @override
  String get mobileDataExceptions => 'Aussi avec les données mobiles';

  @override
  String get mobileDataPrefetch => 'Précharger les titres de la file';

  @override
  String get mobileDataPrefetchHint => 'Jusqu’à 3 titres d’avance';

  @override
  String get mobileDataEnrich =>
      'Compléter les données aussi en données mobiles';

  @override
  String get mobileDataEnrichHint =>
      'Pochettes, paroles et tags depuis le réseau';

  @override
  String get mobileDataSuggestions => 'Suggestions, Casuale+ et Daylist';

  @override
  String get mobileDataSuggestionsHint =>
      'Propositions téléchargées depuis le réseau';

  @override
  String get mobileDataReleases => 'Nouveautés';

  @override
  String get mobileDataReleasesHint =>
      'Vérification des nouveautés des artistes';

  @override
  String get mobileDataNoteFree =>
      'Seulement avec « Utiliser les données mobiles » désactivé : chaque fonction choisie utilise les données même hors Wi-Fi.';

  @override
  String get mobileDataWhyWaiting =>
      'Préchargement, enrichissement, suggestions et nouveautés ne démarrent pas avec les données mobiles : ils attendent le Wi-Fi.';

  @override
  String get shufflePlusMobileDataHint =>
      'Réglé dans Réseau et appareils, Autres options, Données mobiles : exceptions';

  @override
  String get offlineManagedOn => 'Gérés par l’app, activé';

  @override
  String get offlineMenuOn => 'Hors ligne, activé';

  @override
  String get offlineMenuOff => 'Hors ligne, désactivé';

  @override
  String get memoryCacheGeneral => 'Cache général';

  @override
  String get memoryStreamCache => 'Streaming';

  @override
  String get memoryStreamCacheHint => 'Titres écoutés en ligne';

  @override
  String get memoryCoversHint => 'Recréées au prochain scan';

  @override
  String get memoryClearGeneralTitle => 'Vider le cache général ?';

  @override
  String get memoryClearGeneralBody =>
      'Les images, recherches, le catalogue en ligne et le cache Jam seront retéléchargés au besoin. Titres, pochettes et écoutes restent.';

  @override
  String get memoryClearStreamTitle => 'Vider le cache du streaming ?';

  @override
  String get memoryClearStreamBody =>
      'Les titres écoutés en ligne seront retéléchargés à la prochaine écoute. Le titre en cours et la file restent.';

  @override
  String get themeSystem => 'Système';

  @override
  String get autoBackupChooseFolder => 'Choisis où l’enregistrer';

  @override
  String get rememberedValuesReset =>
      'Remettre vitesse, décalage et karaoké comme au début';

  @override
  String get rememberedValuesHint =>
      'La vitesse de lecture, la latence du Jam et le niveau du karaoké reviennent à leur valeur de départ.';

  @override
  String get rememberedValuesDone => 'Valeurs réinitialisées';

  @override
  String searchOnlineRow(String query) {
    return 'Rechercher en ligne : $query';
  }

  @override
  String get podcastsBackground => 'Mettre à jour les podcasts en arrière-plan';

  @override
  String get podcastsBackgroundHint =>
      'Une fois par jour, en Wi-Fi seulement (ou avec les données mobiles activées). Sur l’ordinateur, prévient des nouveaux épisodes.';

  @override
  String get podcastsNewEpisodesTitle => 'Nouveaux épisodes';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux épisodes',
      one: '1 nouvel épisode',
      zero: '0 nouveaux épisodes',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Répété : même titre que ci-dessus';

  @override
  String get newerDatabaseTitle => 'Bibliothèque d’une version plus récente';

  @override
  String get newerDatabaseBody =>
      'Les données de cette app ont été enregistrées par une version plus récente. Pour ne pas les abîmer, cette version ne les ouvre pas et ne les modifie pas. Réinstalle la version récente ou restaure une sauvegarde.';

  @override
  String get confirmRemoveFolderHides =>
      'Les titres du dossier sont masqués de la bibliothèque ; l’historique et les playlists restent ; ils reviennent si tu ajoutes de nouveau le dossier. Les fichiers ne sont pas touchés.';

  @override
  String get databaseErrorTitle => 'La bibliothèque n’a pas pu être ouverte';

  @override
  String get databaseErrorBody =>
      'Une erreur s’est produite à l’ouverture des données de l’app. Redémarre l’app ; si l’erreur persiste, réinstalle la version la plus récente ou restaure une sauvegarde.';

  @override
  String get settingsNoticeBackup =>
      'Réglages restaurés depuis la copie de secours';

  @override
  String get settingsNoticePlugin =>
      'Réglages restaurés depuis le fichier précédent';

  @override
  String get settingsNoticeReset =>
      'Réglages réinitialisés : le fichier était illisible';

  @override
  String get memoryTagCopies => 'Copies des tags';

  @override
  String get memoryClearTagCopiesTitle => 'Supprimer les copies des tags ?';

  @override
  String get memoryClearTagCopiesBody =>
      'Les copies des fichiers originaux enregistrées avant chaque modification des tags seront supprimées : vous ne pourrez plus restaurer les tags précédents. Les titres ne changent pas.';

  @override
  String get memoryTagCopiesCleared => 'Copies des tags supprimées';

  @override
  String get moveReasonAlreadyThere =>
      'déjà présent avec le même contenu : non recopié';

  @override
  String get restoreNewerApp =>
      'Cette sauvegarde vient d’une version plus récente de FreeKmusic : mets l’appli à jour et réessaie.';

  @override
  String get memoryBeforeRestore => 'Copie avant la restauration';

  @override
  String get memoryBeforeRestoreHint =>
      'L’ancienne base de données, gardée quelques démarrages';

  @override
  String get memoryClearBeforeRestoreTitle =>
      'Supprimer la copie d’avant la restauration ?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'La base de données d’avant la restauration sera supprimée : tu ne pourras plus revenir en arrière. La musique ne change pas.';

  @override
  String get memoryBeforeRestoreCleared => 'Copie supprimée';

  @override
  String get jamCommandUnreachable => 'Hôte injoignable : commande non envoyée';

  @override
  String get jamCommandRefused => 'La Jam a refusé la commande';

  @override
  String get continueNotRestored => 'Impossible de remettre la file précédente';

  @override
  String get settingsNotSaved =>
      'Impossible d’enregistrer les réglages : les derniers changements peuvent être perdus au redémarrage';

  @override
  String get podcastErrOffline =>
      'Connexion impossible : vérifiez votre connexion internet.';

  @override
  String get logMixDiffers =>
      'Mix ou version différente : vérifiez avant d’accepter.';

  @override
  String get smartNoFilterShort => 'Aucun filtre';

  @override
  String get daylistSaveAsPlaylist => 'Enregistrer comme playlist';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les $count titres actuels, une copie qui ne changera plus.',
      one: 'Le titre actuel, une copie qui ne changera plus.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Playlist « $name » créée';
  }

  @override
  String get daylistSavedOpen => 'Ouvrir';

  @override
  String get daylistSaveFailed =>
      'Impossible d’enregistrer la playlist. Réessayez.';

  @override
  String get daylistRegenerate => 'Régénérer';

  @override
  String highlightsMonthSemantics(String time) {
    return 'Ce mois-ci, vous avez écouté $time';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'Ce mois-ci, vous avez écouté $time, $delta';
  }

  @override
  String get excludeFromStats => 'Exclure des statistiques';

  @override
  String get includeInStats => 'Réintégrer dans les statistiques';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres exclus des statistiques',
      one: '1 titre exclu des statistiques',
      zero: '0 titres exclus des statistiques',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres réintégrés dans les statistiques',
      one: '1 titre réintégré dans les statistiques',
      zero: '0 titres réintégrés dans les statistiques',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Exclus des statistiques ($count)';
  }

  @override
  String get statsReadmit => 'Réintégrer';

  @override
  String statsReadmitLabel(String title) {
    return 'Réintégrer $title dans les statistiques';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres exclus ou réadmis dans les statistiques',
      one: '1 titre exclu ou réadmis dans les statistiques',
      zero: '0 titres exclus ou réadmis dans les statistiques',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Exclus des statistiques';

  @override
  String get statsExcludedHelp =>
      'Ces titres ne comptent pas dans les écoutes, les plus écoutés ni le temps total. Ils restent dans la bibliothèque et se lisent comme d’habitude.';

  @override
  String get statsExcludedEmpty =>
      'Aucun titre exclu. Depuis le menu ⋮ d’un titre, vous pouvez l’exclure des statistiques.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Classique';

  @override
  String get eqPresetElectronic => 'Électronique';

  @override
  String get eqPresetHiphop => 'Hip-hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Acoustique';

  @override
  String get eqPresetPodcast => 'Voix/Podcast';

  @override
  String get eqPresetBassBoost => 'Basses renforcées';

  @override
  String get eqUnavailableDesktop =>
      'L’égaliseur n’est pas disponible sur l’ordinateur.';

  @override
  String get shazamNote =>
      'Vous trouvez ici les titres que vous partagez depuis Shazam. Il n’y a pas de lien automatique : dans Shazam, touchez Partager et choisissez FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres à vérifier',
      one: '1 titre à vérifier',
      zero: '0 titres à vérifier',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count profils',
      one: '1 profil',
      zero: '0 profils',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Fusionnés le $date';
  }

  @override
  String get artistUnknownProfile => 'Profil inconnu';

  @override
  String get smartPreviewTitle => 'Aperçu';

  @override
  String smartPreviewMatches(String cards) {
    return 'Correspond à : $cards';
  }

  @override
  String get smartPreviewEmpty => 'Aucun titre ne correspond aux règles.';

  @override
  String get smartPreviewError => 'Aperçu indisponible. Vérifiez les règles.';

  @override
  String get smartPreviewLoading => 'Chargement de l’aperçu';

  @override
  String get trimSection => 'Découpe';

  @override
  String get trimStart => 'Début';

  @override
  String get trimEnd => 'Fin';

  @override
  String trimHelp(String duration) {
    return 'Format m:ss. Vide = aucun point. Partie lue : $duration.';
  }

  @override
  String get trimRestoreWhole => 'Rétablir en entier';

  @override
  String get trimErrFormat =>
      'Écrivez le temps sous la forme m:ss, par exemple 3:50';

  @override
  String get trimErrNegative => 'Le temps ne peut pas être négatif';

  @override
  String trimErrPastEnd(String duration) {
    return 'Au-delà de la fin du fichier ($duration)';
  }

  @override
  String get trimErrTooShort => 'Il resterait moins de 5 secondes';

  @override
  String get trimErrEpisode => 'Les épisodes ne se découpent pas';

  @override
  String get trimmedLabel => 'découpé';

  @override
  String get listenWhole => 'Écouter en entier';

  @override
  String get trimDroppedNotice =>
      'Le fichier a changé : la découpe a été retirée.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titres',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Format inconnu';

  @override
  String get memoryFormatEmpty => 'Aucun titre dans ce format';

  @override
  String get trimErrNotFound =>
      'Le titre a changé ou n’existe plus : non enregistré';

  @override
  String get trimMenuEntry => 'Couper début/fin';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, fichier entier $duration';
  }

  @override
  String get trimPlayedLabel => 'Durée';

  @override
  String trimStepBack(String field) {
    return '$field : 1 seconde en arrière';
  }

  @override
  String trimStepForward(String field) {
    return '$field : 1 seconde en avant';
  }

  @override
  String get trimPreviewStart => 'Écouter depuis le début';

  @override
  String get trimPreviewEnd => 'Écouter la fin';

  @override
  String get trimOpenEditor => 'Ouvrir l’éditeur';

  @override
  String get bulkTrimEntry => 'Ignorer début/fin…';

  @override
  String get bulkTrimClear => 'Retirer la coupe';

  @override
  String get bulkTrimTitle => 'Ignorer début/fin';

  @override
  String get bulkTrimSkipStart => 'Ignorer les premières (secondes)';

  @override
  String get bulkTrimCutEnd => 'Retirer les dernières (secondes)';

  @override
  String get bulkTrimNote =>
      'Identique pour tous. Les titres qui feraient moins de 5 secondes et les épisodes ne sont pas modifiés.';

  @override
  String get bulkTrimApply => 'Appliquer';

  @override
  String get bulkTrimCleared => 'Coupes retirées';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed coupés',
      one: '1 coupé',
      zero: '0 coupés',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped ignorés',
      one: '1 ignoré',
      zero: '0 ignoré',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n découpes de titres',
      one: '1 découpe de titre',
      zero: '0 découpes de titres',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'écoutés jusqu’ici';

  @override
  String get highlightsLongestDay => 'Jour le plus long :';

  @override
  String get shareNoQrNote =>
      'Pas de code QR : la liste est trop longue pour un QR lisible. Utilise le lien.';

  @override
  String get sharedPlaylistBar => 'Playlist partagée';

  @override
  String get sharedTrackBar => 'Titre partagé';

  @override
  String get sharedViaLink => 'Partagée par un lien';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '1 titre',
      zero: '0 titre',
    );
    return '$_temp0, $minutes min';
  }

  @override
  String get sharedLinkingTitle => 'Liaison des titres à YouTube Music…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done sur $total. Tu peux déjà appuyer sur Lecture.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres introuvables',
      one: '1 titre introuvable',
      zero: '0 titre introuvable',
    );
    return '$_temp0 sur YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'Ils restent dans la liste : cherche-les un par un.';

  @override
  String get sharedOfflineTitle => 'Tu es hors ligne.';

  @override
  String get sharedOfflineListBody =>
      'La liste est là, mais pour écouter et enregistrer il faut le réseau.';

  @override
  String get sharedOfflineTrackBody =>
      'Le titre et l’artiste sont là, pour écouter il faut le réseau.';

  @override
  String get sharedLiteTitle => 'Cette version ne lit pas depuis YouTube.';

  @override
  String get sharedLiteListBody =>
      'Tu vois la liste et peux copier le lien ; pour écouter il faut la version complète de FreeKmusic.';

  @override
  String get sharedFullVersion => 'Version complète';

  @override
  String get sharedNotFoundRow => 'introuvable';

  @override
  String get sharedFind => 'Chercher';

  @override
  String sharedFindLabel(String title) {
    return 'Chercher $title';
  }

  @override
  String get sharedUntitledRow => 'Titre de YouTube Music';

  @override
  String get sharedSavedBtn => 'Enregistré';

  @override
  String get sharedSavedNoteTitle => 'Dans la bibliothèque.';

  @override
  String get sharedSavedNoteBody =>
      'Tu le retrouves aussi hors ligne : titre, artiste et pochette restent.';

  @override
  String get sharedTrackGoneTitle =>
      'Ce titre n’est plus disponible sur YouTube Music.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'Tu peux chercher « $query » dans le catalogue.';
  }

  @override
  String get sharedFindCatalog => 'Chercher dans le catalogue';

  @override
  String sharedMoreOf(String artist) {
    return 'Plus de titres de $artist';
  }

  @override
  String get sharedOpenYtm => 'Ouvrir sur YouTube Music';

  @override
  String get sharedOpenWebPage => 'Ouvrir la page';

  @override
  String get sharedInLibrary => 'Dans la bibliothèque';

  @override
  String get sharedCheckTitle => 'Certains titres n’ont pas pu être vérifiés.';

  @override
  String get sharedCheckBody =>
      'YouTube Music n’a pas répondu. Réessaie dans un instant.';

  @override
  String get sharedCheckRow => 'à revérifier';

  @override
  String sharedRetryLabel(String title) {
    return 'Réessayer $title';
  }

  @override
  String get sharedFileBar => 'Fichier reçu';

  @override
  String sharedFileFrom(String folder) {
    return 'Fichier reçu de « $folder »';
  }

  @override
  String get sharedImport => 'Importer';

  @override
  String get sharedImportedBtn => 'Importée';

  @override
  String sharedFileNoteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres.',
      one: '$count titre.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sont déjà dans ta bibliothèque.',
      one: '$count est déjà dans ta bibliothèque.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return 'Le fichier porte aussi les paroles de $_temp0 : elles restent avec la playlist.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found titres sur $total prêts.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count titres sont introuvables : tu peux les chercher ci-dessous.',
      one: 'Un titre est introuvable : tu peux le chercher ci-dessous.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres',
      one: '$count titre',
    );
    return 'Playlist importée : $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Playlist importée : $found titres sur $total';
  }

  @override
  String get sharedFileOpen => 'Ouvrir';

  @override
  String get sharedFileUnreadable => 'Ce fichier est illisible';

  @override
  String get sharedFileEmpty => 'Le fichier ne contient aucun titre';

  @override
  String get translateSaved => 'Traduction enregistrée';

  @override
  String get translateAgain => 'Traduire à nouveau';

  @override
  String get panelsLabel => 'Panneaux';

  @override
  String get lyricsEdgeHint =>
      'Touchez ou faites glisser vers le haut pour ouvrir';

  @override
  String get lyricsSynced => 'Synchronisées';

  @override
  String get lyricsNotSynced => 'Non synchronisées';

  @override
  String get lyricsNotSyncedNote =>
      'Ces paroles ne sont pas synchronisées : faites-les défiler pendant l’écoute.';

  @override
  String get lyricsEmptyTitle => 'Aucune parole pour ce titre';

  @override
  String get lyricsEmptyHelp =>
      'Vous pouvez les chercher en ligne ou les écrire.';

  @override
  String get lyricsSearching => 'Recherche des paroles…';

  @override
  String get lyricsSearchingHelp => 'Quelques secondes suffisent en général.';

  @override
  String get panelServiceDown => 'Service indisponible';

  @override
  String get lyricsSearchFailedHelp =>
      'Impossible de chercher les paroles pour le moment. Vérifiez la connexion et réessayez.';

  @override
  String get instrumentalHelp => 'Il n’y a rien à chanter ici.';

  @override
  String get lyricsWriteAnyway => 'Écrire quand même des paroles';

  @override
  String get curiosityNever => 'Anecdotes pas encore recherchées';

  @override
  String get curiosityNeverHelp =>
      'Cherche une histoire sur le morceau et son auteur.';

  @override
  String get curiositySearching => 'Recherche d’anecdotes…';

  @override
  String get curiosityNone => 'Aucune anecdote trouvée';

  @override
  String get curiosityNoneHelp =>
      'Rien n’a été trouvé sur le morceau ni sur l’artiste.';

  @override
  String get curiosityFailedHelp =>
      'Les sources sont injoignables. Réessayez dans un instant.';

  @override
  String get searchAgain => 'Chercher à nouveau';

  @override
  String get creditsLoading => 'Mise à jour des crédits…';

  @override
  String get creditsEmpty => 'Aucun crédit pour ce titre';

  @override
  String get creditsKeptHelp =>
      'Les crédits enregistrés restent ici. Réessayez quand le réseau revient.';

  @override
  String get creditsPeople => 'Personnes';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
      zero: '0 personne',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'Ensuite';

  @override
  String get queueEmptyHelp =>
      'Ajoutez des titres depuis la bibliothèque ou un album.';

  @override
  String get panelRadioEmpty =>
      'La radio en direct n’a ni paroles, ni anecdotes, ni crédits.';

  @override
  String get lyricsMoreActions => 'Plus sur les paroles';

  @override
  String get lyricsMore => 'Plus';

  @override
  String get creditRoleArtist => 'Artiste';

  @override
  String get creditsType => 'Type';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Contenu';

  @override
  String get settingsPlayerBars => 'Barres de fréquence';

  @override
  String get settingsPlayerBarsHint =>
      'Dans le lecteur, des barres autour de la pochette qui suivent la musique';

  @override
  String get memorySpectra => 'Analyses pour les barres';

  @override
  String jamOfHost(String name) {
    return 'Jam de $name';
  }

  @override
  String get jamInviteShort => 'Inviter';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n personnes',
      one: '$n personne',
      zero: '$n personne',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Ajouté par $name';
  }

  @override
  String get jamStatHere => 'Joue ici';

  @override
  String jamStatHereAnd(String names) {
    return 'et $names';
  }

  @override
  String get jamStatNotHere => 'Ne joue pas ici :';

  @override
  String jamStatFrom(String names) {
    return 'le son sort de $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'décalage $ms ms';
  }

  @override
  String get jamOutputsShort => 'Sorties';

  @override
  String get jamTrackDetails => 'Détails du titre';

  @override
  String get jamShareLink => 'Partager le lien';

  @override
  String get jamEndForAll => 'Terminer la Jam pour tous';

  @override
  String get jamWaitingSomeone => 'Vous attendez quelqu’un ?';

  @override
  String get jamAddSongs => 'Ajouter des titres';

  @override
  String get jamMetaLoading => 'Chargement des infos…';

  @override
  String jamTurnsOrder(String names) {
    return 'À tour de rôle : $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'Au tour de $name';
  }

  @override
  String get jamShuffleTogether => 'Aléatoire : désactivé en « File commune »';

  @override
  String get jamTogetherModesNote =>
      '« File commune » : les tours suivent l’ordre, donc l’aléatoire est désactivé et « Répéter » ne vaut que pour un titre.';

  @override
  String get jamHostTooOld =>
      'L’app de l’hôte est plus ancienne : bouton retiré';

  @override
  String get jamSleepNote => 'Seul votre téléphone s’arrête.';

  @override
  String jamHeartFileOf(String name) {
    return 'fichier de $name';
  }

  @override
  String get bgMesh => '3-4 couleurs';

  @override
  String get bgBlobs => 'Taches floues';

  @override
  String get bgWaves => 'Vagues';

  @override
  String get bgCover => 'D’après la pochette';

  @override
  String get bgStyle => 'Style';

  @override
  String get bgMeshA => 'Doux';

  @override
  String get bgMeshB => 'En bandes';

  @override
  String get bgBlobsA => 'Nuages';

  @override
  String get bgBlobsB => 'Gouttes';

  @override
  String get bgWavesA => 'Couches';

  @override
  String get bgWavesB => 'Courbes de niveau';

  @override
  String get bgCoverA => 'Couleurs fondues';

  @override
  String get bgCoverB => 'Pochette floutée';

  @override
  String bgColors(int count) {
    return 'Couleurs ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Couleur $n';
  }

  @override
  String get bgAddColor => 'Ajouter une couleur';

  @override
  String get bgRemoveColor => 'Retirer une couleur';

  @override
  String get bgPresetSunset => 'Crépuscule';

  @override
  String get bgPresetLagoon => 'Lagune';

  @override
  String get bgPresetForest => 'Forêt';

  @override
  String get bgPresetRaspberry => 'Framboise';

  @override
  String get bgPresetPaper => 'Papier';

  @override
  String get bgPresetEmber => 'Braise';

  @override
  String get bgCoverColors =>
      'Tirées de la pochette du titre en cours : elles changent avec le titre.';

  @override
  String get bgIntensity => 'Intensité';

  @override
  String get bgAnimated => 'Fond animé';

  @override
  String get bgAnimatedHint => 'S’arrête avec les animations réduites';

  @override
  String get themeColorAdapted => 'adaptée pour la lisibilité';

  @override
  String get themeFaintAsMuted =>
      'sur les fonds colorés, identique au texte secondaire';

  @override
  String get bgIntensityHint =>
      'Plus basse : couleurs plus proches du thème. Le texte reste lisible à toute valeur.';

  @override
  String get bgAdapted => 'Adaptées pour bien lire';

  @override
  String get bgNoneAdapted => 'Aucune couleur à adapter';

  @override
  String bgRatio(String ratio) {
    return 'Texte secondaire $ratio:1, lisible';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Texte secondaire $ratio:1, lisible, couleurs assombries';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Texte secondaire $ratio:1, lisible, couleurs éclaircies';
  }

  @override
  String get statsArtistOfMonth => 'Artiste du mois';

  @override
  String get statsArtistOfYear => 'Artiste de l’année';

  @override
  String get statsShowAll => 'Tout afficher';

  @override
  String get statsShowAllArtists => 'Afficher tous les artistes';

  @override
  String get statsShowAllTracks => 'Afficher tous les titres';

  @override
  String get statsShowAllAlbums => 'Afficher tous les albums';

  @override
  String get statsPlayedTracks => 'Titres écoutés';

  @override
  String get statsFewNote =>
      'Avec moins de 10 écoutes, seuls le temps et les titres sont affichés. Artistes, albums et heures apparaissent à partir de 10 écoutes.';

  @override
  String get statsEmptyHelp => 'Écoutez un titre et revenez ici.';

  @override
  String get statsTableToggle => 'Voir les données en tableau';

  @override
  String get statsBarPrevious => 'Valeur précédente';

  @override
  String get statsBarNext => 'Valeur suivante';

  @override
  String get statsLongestDay => 'Jour le plus long';

  @override
  String get statsLongestMonth => 'Mois le plus long';

  @override
  String get statsHoursTitle => 'Vos heures d’écoute';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, plus qu’à toute autre heure';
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
    return 'par rapport à $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'Autant que $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time de plus';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time de moins';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours h';
  }

  @override
  String statsToday(String day) {
    return '$day (aujourd’hui)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'par rapport à $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name veut rejoindre ta Jam';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes pour ta Jam',
      one: '1 demande pour ta Jam',
      zero: '0 demande pour ta Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes pour rejoindre',
      one: '1 demande pour rejoindre',
      zero: '0 demande pour rejoindre',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Ouvrir les demandes';

  @override
  String get jamRequestsTitle => 'Demandes pour rejoindre';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Demandes pour rejoindre ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes pour rejoindre',
      one: '$count demande pour rejoindre',
      zero: '0 demande pour rejoindre',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ils veulent rejoindre votre Jam.',
      one: 'Veut rejoindre votre Jam.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ils veulent lancer une Jam : la musique part de cet appareil.',
      one: 'Veut lancer une Jam : la musique part de cet appareil.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes pour lancer une Jam',
      one: '$count demande pour lancer une Jam',
      zero: '0 demande pour lancer une Jam',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'Voir';

  @override
  String get jamRequestsEmpty => 'Aucune demande';

  @override
  String get jamRequestLan => 'Réseau local';

  @override
  String get jamRequestRemote => 'À distance';

  @override
  String get jamRequestLeft => 'restantes';

  @override
  String get jamRequestEnding => 'expire bientôt';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Expirée à $time';
  }

  @override
  String get jamRequestRemove => 'Retirer de la liste';

  @override
  String jamRequestMore(String name) {
    return 'Plus sur $name';
  }

  @override
  String jamRequestAccept(String name) {
    return 'Accepter $name';
  }

  @override
  String jamRequestDecline(String name) {
    return 'Refuser $name';
  }

  @override
  String get jamAcceptAlways => 'Toujours accepter';

  @override
  String get jamDoNotDisturb => 'Ne pas déranger un moment';

  @override
  String get jamAlwaysTitle => 'Entrent sans demander';

  @override
  String get jamAlwaysRemove => 'Retirer';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Si la demande est acceptée, vous entrez automatiquement. Il reste $count minutes pour répondre.',
      one:
          'Si la demande est acceptée, vous entrez automatiquement. Il reste $count minute pour répondre.',
      zero: 'Si la demande est acceptée, vous entrez automatiquement.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Expire dans $time';
  }

  @override
  String get jamRequestCancelled => 'Demande annulée';

  @override
  String get jamLooking => 'Recherche de la Jam…';

  @override
  String get settingsMoreOptions => 'Plus d’options';

  @override
  String settingsMoreTitle(String page) {
    return '$page : plus d’options';
  }

  @override
  String get settingsAvFiles => 'Gestion des fichiers et importation';

  @override
  String get settingsAvExceptions => 'Données mobiles : exceptions';

  @override
  String get settingsAvSongData => 'Données des titres en ligne';

  @override
  String get settingsAvReleases => 'Nouveautés et podcasts';

  @override
  String get settingsAvDownloader => 'Téléchargements depuis YouTube';

  @override
  String get settingsAvConnections => 'Connexions avancées';

  @override
  String get mobileDataNotNeeded =>
      'Les exceptions sont inutiles pour le moment : vous utilisez déjà les données mobiles pour tout';

  @override
  String get mobileDataTurnOff => 'Désactiver les données mobiles';

  @override
  String get settingsCompactHint => 'Lignes sans sous-titre';

  @override
  String get settingsReducedMotionHint => 'Arrête les effets et les animations';

  @override
  String get settingsSpinCoverReduced => 'Désactivée par Animations réduites';

  @override
  String get showUndoHint => 'Pour rétablir ce que vous venez de modifier';

  @override
  String get karaokeUnavailable =>
      'Le karaoké n’est pas disponible sur cet appareil';

  @override
  String get iconFollowUnavailable =>
      'L’écran d’accueil de ce téléphone ne le permet pas';

  @override
  String get downloadChoiceOriginal => 'Original';

  @override
  String get downloadChoiceOriginalHint =>
      'Garde le fichier tel qu’il est sur YouTube Music, sans le convertir. Meilleure qualité, fichiers plus lourds.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Convertit en M4A. Bonne qualité, fichiers moyens, s’ouvre presque partout.';

  @override
  String get downloadChoiceMp3High => 'MP3 haute';

  @override
  String get downloadChoiceMp3HighHint =>
      'Convertit en MP3 de haute qualité. S’ouvre sur tout lecteur, fichiers un peu plus lourds que M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 légère';

  @override
  String get downloadChoiceMp3LightHint =>
      'Convertit en MP3 de qualité inférieure. Petits fichiers, avec un bon casque la différence s’entend.';

  @override
  String get downloadChoiceSaveSpace => 'Économiser de l’espace';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'Le plus petit fichier possible. Bien pour écouter, pas pour conserver sa musique.';

  @override
  String get settingsSecThemeColors => 'Thème et couleurs';

  @override
  String get settingsSecTextLanguage => 'Texte et langue';

  @override
  String get settingsSecMotion => 'Mouvement';

  @override
  String get settingsSecBarsIcon => 'Barres et icône';

  @override
  String get settingsSecLists => 'Listes';

  @override
  String get settingsSecMyThemes => 'Vos thèmes';

  @override
  String get settingsSecSound => 'Son';

  @override
  String get settingsSecHeadphones => 'Casque et Bluetooth';

  @override
  String get settingsSecPlayer => 'Lecteur';

  @override
  String get settingsSecComputer => 'Sur l’ordinateur';

  @override
  String get settingsSecExcluded => 'Titres exclus';

  @override
  String get settingsSecHistory => 'Historique';

  @override
  String get settingsSecVolume => 'Volume';

  @override
  String get settingsSecFolders => 'Dossiers';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Espace et contrôles';

  @override
  String get settingsSecImporting => 'Importation';

  @override
  String get settingsSecSongData => 'Données des titres';

  @override
  String get settingsSecCharts => 'Classements';

  @override
  String get settingsSecDownload => 'Téléchargements';

  @override
  String get settingsSecOnlineData => 'Données en ligne';

  @override
  String get settingsSecPodcast => 'Podcasts';

  @override
  String get settingsSecMobileData => 'Données mobiles';

  @override
  String get settingsSecOtherDevices => 'Autres appareils';

  @override
  String get settingsSecConnection => 'Connexion';

  @override
  String get settingsSecThisDevice => 'Cet appareil';

  @override
  String get settingsSecBackupCopy => 'Copie de sécurité';

  @override
  String get settingsSecPlaylists => 'Playlists';

  @override
  String get settingsSecOtherDevice => 'Autre appareil';

  @override
  String get settingsSecVersion => 'Version';

  @override
  String get settingsSecHelp => 'Aide';

  @override
  String get settingsSecKeyboard => 'Clavier';

  @override
  String get audioPermissionTitle => 'Autorisation de lire l’audio';

  @override
  String get crossfadeDurationTitle => 'Durée du fondu enchaîné';

  @override
  String get offlineListsTitle => 'Listes à garder hors ligne';

  @override
  String get offlineSpaceUsedTitle => 'Hors ligne : espace utilisé';

  @override
  String get shuffleEveryTitle => 'Casuale+ : tous les combien de titres';

  @override
  String get ytDlpTitle => 'Programme de téléchargement';

  @override
  String get daylistSlotsTitle => 'Moments de la journée';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réglages rarement utiles.',
      one: '1 réglage rarement utile.',
      zero: '0 réglages rarement utiles.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Vaut pour tous les téléchargements. Il y avait auparavant deux choix, « Qualité » et « Format », qui se contredisaient.';

  @override
  String summaryTextSize(String size) {
    return 'Texte $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Téléchargement : $choice';
  }

  @override
  String get summaryMobileOn => 'Données mobiles activées';

  @override
  String get summaryWifiOnly => 'Wi-Fi uniquement';

  @override
  String summaryBackupLast(String date) {
    return 'Dernière sauvegarde : $date';
  }

  @override
  String get summaryShortcuts => 'Raccourcis clavier (ordinateur seulement)';

  @override
  String summaryMemory(String size) {
    return '$size de musique';
  }

  @override
  String get summaryMemoryIdle => 'Espace occupé par la musique';

  @override
  String get summaryLogIdle => 'Ce que l’app a fait';

  @override
  String get freeSpaceHint => 'Vois ce qui prend de la place';

  @override
  String get lcheckHint => 'Doublons, erreurs, titres sans pochette';

  @override
  String get qualityDownloadHint =>
      'Un seul choix pour la qualité et le format';

  @override
  String get settingsKwA1 => 'sombre clair nuit noir mode thème';

  @override
  String get settingsKwA2 => 'couleurs personnaliser créer mon thème';

  @override
  String get settingsKwA3 =>
      'copier enregistrer fichier supprimer thème changer couleurs';

  @override
  String get settingsKwA4 => 'charger ouvrir fichier de thème';

  @override
  String get settingsKwA5 => 'couleur accent teinte surbrillance';

  @override
  String get settingsKwA6 => 'transparence verre flou effet';

  @override
  String get settingsKwA7 => 'icône lanceur écran d’accueil';

  @override
  String get settingsKwA8 => 'grand texte police taille agrandir mieux lire';

  @override
  String get settingsKwA9 =>
      'lignes espacement plus de titres à la fois densité compact';

  @override
  String get settingsKwA10 => 'mouvement effets arrêter les animations';

  @override
  String get settingsKwA11 => 'disque vinyle platine tourner rotation';

  @override
  String get settingsKwA12 => 'langue français anglais';

  @override
  String get settingsKwA13 =>
      'barres ondes lecteur animation musique spectre pochette';

  @override
  String get settingsKwR1 => 'graves aigus son préréglage EQ';

  @override
  String get settingsKwR2 => 'fondu enchaîné pauses sans blanc';

  @override
  String get settingsKwR3 => 'secondes fondu durée';

  @override
  String get settingsKwR4 => 'album sans chevauchement';

  @override
  String get settingsKwR6 => 'suggestions recommandations mix aléatoire';

  @override
  String get settingsKwR9 => 'bloquer exclure ne plus jamais je n’aime pas';

  @override
  String get settingsKwR10 => 'micro chanter voix';

  @override
  String get settingsKwR11 => 'historique écoutes vie privée statistiques';

  @override
  String get settingsKwR12 => 'annuler avis rétablir';

  @override
  String get settingsKwR13 => 'normaliser niveler titres trop forts replaygain';

  @override
  String get settingsKwR14 => 'muet silence volume zéro';

  @override
  String get settingsKwR15 =>
      'casque écouteurs voiture bluetooth reprendre enceinte';

  @override
  String get settingsKwR16 => 'automatique bluetooth confirmation casque';

  @override
  String get settingsKwI1 =>
      'pc ordinateur zone de notification arrière-plan fermer fenêtre';

  @override
  String get settingsKwI5 => 'réinitialiser vitesse retard rétablir';

  @override
  String get settingsKwL1 => 'autorisation accès je ne vois pas la musique';

  @override
  String get settingsKwL2 => 'dossier musique chemin retirer dossier';

  @override
  String get settingsKwL3 => 'nouveau dossier carte sd';

  @override
  String get settingsKwL4 => 'actualiser analyser rechercher titres manquants';

  @override
  String get settingsKwL5 => 'streaming télécharger occuper de l’espace';

  @override
  String get settingsKwL6 => 'cache mémoire libérer';

  @override
  String get settingsKwL12 => 'audio qualité économiser des données';

  @override
  String get settingsKwL13 => 'mémoire pleine nettoyage supprimer';

  @override
  String get settingsKwL14 => 'doublons erreurs titres sans pochette';

  @override
  String get settingsKwL15 => 'masqués retirés restaurer un titre';

  @override
  String get settingsKwL16 => 'balises titre artiste id3 écrire';

  @override
  String get settingsKwL17 => 'balises téléchargements métadonnées';

  @override
  String get settingsKwL18 =>
      'sauvegarde balises restaurer original annuler modification';

  @override
  String get settingsKwI2 => 'importation seuil associer les titres sûr';

  @override
  String get settingsKwI3 => 'importation à vérifier seuil';

  @override
  String get settingsKwI4 => 'réinitialiser valeurs par défaut';

  @override
  String get settingsKwL7 => 'sans réseau avion voyage hors ligne';

  @override
  String get settingsKwL8 => 'favoris listes 50 derniers';

  @override
  String get settingsKwL9 => 'mémoire limite';

  @override
  String get settingsKwL10 => 'télécharger maintenant';

  @override
  String get settingsKwL11 => 'supprimer hors ligne libérer de l’espace';

  @override
  String get settingsKwO1 =>
      'pochettes paroles métadonnées télécharger infos compléter';

  @override
  String get settingsKwO2 => 'tubes pays région classement';

  @override
  String get settingsKwO3 => 'pochettes infos automatique enrichissement';

  @override
  String get settingsKwO4 => 'paroles chanson';

  @override
  String get settingsKwO5 => 'wikipedia histoires anecdotes savoir';

  @override
  String get settingsKwO6 => 'deezer pochettes album';

  @override
  String get settingsKwO7 => 'acoustid shazam titre inconnu empreinte';

  @override
  String get settingsKwO8 => 'crédits compositeur producteur';

  @override
  String get settingsKwO9 => 'artistes suivre nouveautés';

  @override
  String get settingsKwO10 => 'alertes nouveaux albums notification';

  @override
  String get settingsKwO11 => 'artistes en double séparer profils';

  @override
  String get settingsKwO12 => 'nouveaux épisodes';

  @override
  String get settingsKwO13 => 'dossier carte sd mémoire interne';

  @override
  String get settingsKwO14 => 'qualité kbps taille de fichier mp3 m4a format';

  @override
  String get settingsKwO15 => 'yt-dlp mettre à jour ne télécharge pas';

  @override
  String get settingsKwO16 => 'en même temps vitesse combien simultanés';

  @override
  String get settingsKwO18 => 'bande passante ralentir ko/s';

  @override
  String get settingsKwO19 => 'effacer recherches résultats enregistrés';

  @override
  String get settingsKwO20 => 'playlist du jour matin soir';

  @override
  String get settingsKwO22 => 'réinitialiser daylist';

  @override
  String get settingsKwO23 => 'traduction chinois karaoké modèles traduire';

  @override
  String get settingsKwN1 => '4g 5g wifi économie de données giga trafic';

  @override
  String get settingsKwN2 => 'précharger titres giga données mobiles';

  @override
  String get settingsKwN3 => 'pochettes paroles giga données mobiles';

  @override
  String get settingsKwN4 => 'recommandations mix giga données mobiles';

  @override
  String get settingsKwN5 => 'nouveautés artistes giga données mobiles';

  @override
  String get settingsKwN6 =>
      'autre téléphone envoyer des titres synchroniser jam partager';

  @override
  String get settingsKwN7 => 'ip pin code recevoir';

  @override
  String get settingsKwN8 => 'continuer sur l’autre téléphone reprendre';

  @override
  String get settingsKwN9 => 'jam amis distants serveur broker';

  @override
  String get settingsKwN10 => 'jam à proximité bluetooth';

  @override
  String get settingsKwN11 => 'amis jam entrée';

  @override
  String get settingsKwN12 => 'empreinte association vérifier';

  @override
  String get settingsKwN13 => 'nom du téléphone comment on me voit';

  @override
  String get settingsKwN14 => 'de confiance révoquer associés';

  @override
  String get settingsKwN15 => 'bloqués débloquer';

  @override
  String get settingsKwN16 => 'enceinte bluetooth haut-parleur';

  @override
  String get settingsKwB1 => 'copie de sécurité sauvegarde dossier';

  @override
  String get settingsKwB2 => 'enregistrer bibliothèque tout exporter';

  @override
  String get settingsKwB3 =>
      'récupérer nouveau téléphone importer restauration';

  @override
  String get settingsKwB4 => 'fichier de playlist m3u partager';

  @override
  String get settingsKwB5 => 'spotify csv charger playlist';

  @override
  String get settingsKwB6 =>
      'déménagement changer de téléphone transférer transfert';

  @override
  String get settingsKwI6 => 'numéro de version';

  @override
  String get settingsKwI7 => 'licence open source gpl';

  @override
  String get settingsKwI8 => 'dictionnaire chinois';

  @override
  String get settingsKwI9 => 'nouvelle version mettre à jour l’application';

  @override
  String get settingsKwI10 => 'quoi de neuf changements changelog';

  @override
  String get settingsKwI11 => 'mises à jour automatiques';

  @override
  String get settingsKwI12 => 'journal erreurs diagnostic exporter';

  @override
  String get settingsKwI13 => 'bogue erreur contacter';

  @override
  String get settingsKwS1 => 'touches raccourcis clavier pc ordinateur';

  @override
  String get settingsKwMemory => 'espace giga nettoyage vider';

  @override
  String get settingsKwLog => 'erreurs activité historique';

  @override
  String get settingsKwRomanization =>
      'pinyin romaji lettres latines prononciation';

  @override
  String get settingsKwLibrarySort => 'ordre trier croissant décroissant sens';

  @override
  String get settingsKwPlaybackSpeed => 'rapide lent ralentir accélérer';

  @override
  String get settingsSearchTry1 => 'thème';

  @override
  String get settingsSearchTry2 => 'casque';

  @override
  String get settingsSearchTry3 => 'données mobiles';

  @override
  String get settingsSearchHint => 'Rechercher dans les réglages';

  @override
  String settingsSearchNone(String q) {
    return 'Aucun résultat pour « $q »';
  }

  @override
  String settingsSearchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n résultats',
      one: '1 résultat',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchChangedFrom(String where) {
    return 'Se modifie depuis : $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Ouvrez un titre pour la modifier';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Trouvé avec « $word »';
  }

  @override
  String get syncSettingListSorts => 'Ordre des listes';

  @override
  String get sortName => 'Nom';

  @override
  String get sortAddedDate => 'Date d’ajout';

  @override
  String get sortLastPlayed => 'Dernière écoute';

  @override
  String get sortAlbumCount => 'Nombre d’albums';

  @override
  String get sortFavorited => 'Ajoutés aux favoris';

  @override
  String get sortFollowed => 'Suivis récemment';

  @override
  String get sortLastEpisode => 'Dernier épisode';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Les plus récents d’abord';

  @override
  String get sortOldestFirst => 'Les plus anciens d’abord';

  @override
  String get sortHighestFirst => 'Du plus élevé au plus bas';

  @override
  String get sortLowestFirst => 'Du plus bas au plus élevé';

  @override
  String searchInName(String name) {
    return 'Rechercher dans $name';
  }

  @override
  String get librarySearchEverything => 'Rechercher dans toute la bibliothèque';

  @override
  String get libraryNoPermissionTitle =>
      'Il faut l’autorisation de lire la musique';

  @override
  String get libraryNoPermissionHelp =>
      'Sans elle, FreeKmusic ne voit pas tes morceaux. Rien n’est envoyé hors du téléphone.';

  @override
  String get libraryAllowAccess => 'Autoriser l’accès';

  @override
  String get libraryNoFolderTitle => 'Aucun dossier de musique';

  @override
  String get libraryNoFolderHelp =>
      'Choisis le dossier avec tes morceaux : FreeKmusic le lit et ne copie rien.';

  @override
  String get libraryReadFailed => 'Impossible de lire la bibliothèque';

  @override
  String get libraryScanTitle => 'Analyse de la musique';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done sur environ $total morceaux, $folder';
  }

  @override
  String libraryRadiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrées',
      one: '1 enregistrée',
      zero: '0 enregistrée',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoAlbums => 'Aucun album';

  @override
  String get libraryNoArtists => 'Aucun artiste';

  @override
  String get libraryCreatePlaylist => 'Créer une playlist';

  @override
  String get playlistsFilterLabel => 'Playlists à afficher';

  @override
  String get playlistsAll => 'Toutes';

  @override
  String get playlistsMine => 'Les vôtres';

  @override
  String get playlistsSmart => 'Intelligentes';

  @override
  String get settingsSearchListSortHint =>
      '“Trier par” se change dans chaque page de la bibliothèque';

  @override
  String showAllOf(String group) {
    return 'Tout : $group';
  }

  @override
  String get followedNoNews => 'Rien de nouveau';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles sorties',
      one: '1 nouvelle sortie',
      zero: '0 nouvelle sortie',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'corbeille fichiers remplacés restaurer';

  @override
  String noResultsFor(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get genreEmpty => 'Aucun titre de ce genre';

  @override
  String get genresEmpty => 'Aucun genre';

  @override
  String get genreSuggestedTitle => 'Suggestions en ligne';

  @override
  String get genreMixOnTitle => 'Casuale+ activé';

  @override
  String get genreMixOnHelp =>
      'Après vos titres viennent des suggestions en ligne, marquées « Suggéré ». Elles ne sont pas enregistrées.';

  @override
  String get genreMixNone => 'Aucune suggestion trouvée pour ce genre';

  @override
  String get searchNoMusic =>
      'Cette version ne recherche pas de musique en ligne';

  @override
  String get searchTopArtistsTitle => 'Vos artistes les plus écoutés';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Ouvrir le Top 100';

  @override
  String get searchChangeCountry => 'Changer de pays';

  @override
  String get podcastLiked => 'Épisode ajouté à ceux que tu aimes';

  @override
  String get podcastUnliked => 'Retiré de ceux que tu aimes';

  @override
  String get podcastLikedTitle => 'Épisodes que j’aime';

  @override
  String get podcastLikedEmpty => 'Aucun épisode avec un cœur';

  @override
  String get podcastLikedEmptyHelp =>
      'Touche le cœur d’un épisode : tu le retrouves ici, même si tu ne suis plus le podcast.';

  @override
  String get podcastNotFollowed => 'Podcast que tu ne suis plus';

  @override
  String get podcastEmptyHelp =>
      'Cherche par nom ou par catégorie, ou ajoute une émission avec l’adresse de son flux.';

  @override
  String get podcastAddByAddress => 'Ajouter par adresse';

  @override
  String get podcastAddHint => 'Colle l’adresse du flux (RSS) du podcast.';

  @override
  String get podcastLoadFailed => 'Impossible de lire tes podcasts';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts ne s’actualisent pas',
      one: '1 podcast ne s’actualise pas',
      zero: '0 podcast ne s’actualise',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leurs adresses ne répondent pas. Les épisodes que tu as restent.',
      one: 'Son adresse ne répond pas. Les épisodes que tu as restent.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Flux injoignable';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current sur $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'Aucun podcast suivi avec « $query »';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Je cherche seulement parmi les podcasts que tu suis. Pour en trouver d’autres, utilise Rechercher.';

  @override
  String podcastSearchInSearch(String query) {
    return 'Chercher « $query » dans Podcasts';
  }

  @override
  String podcastsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts',
      one: '1 podcast',
      zero: '0 podcast',
    );
    return '$_temp0';
  }

  @override
  String get sortToListen => 'À écouter';

  @override
  String get sortEpisodeDate => 'Date de l’épisode';

  @override
  String get sortHeartDate => 'Date du cœur';

  @override
  String get podcastWorld => 'Dans le monde';

  @override
  String get podcastMoreCountries => 'Autres pays…';

  @override
  String get podcastCategories => 'Catégories';

  @override
  String podcastCollecting(int done, int total) {
    return 'Établi à partir de $done pays sur $total';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Établi à partir de $count pays, mis à jour $date',
      one: 'Établi à partir de 1 pays, mis à jour $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Fiction';

  @override
  String get podcastGenreLeisure => 'Loisirs';

  @override
  String get radioChange => 'Modifier';

  @override
  String get radioChangeRegion => 'Changer de région';

  @override
  String get radioRegionWhy =>
      'Pour voir les radios de votre région. Votre position n’est pas lue.';

  @override
  String get radioLoadMore => 'Charger plus';

  @override
  String get radioLoadMoreFailed => 'Impossible d’en charger d’autres';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count radios',
      one: '1 radio',
      zero: '0 radio',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Rechercher des radios';

  @override
  String get radioSavedEmpty => 'Aucune radio enregistrée';

  @override
  String get radioSavedEmptyHelp =>
      'Trouvez une radio par nom, par genre ou dans votre région et enregistrez-la avec le cœur : elle apparaîtra ici.';

  @override
  String get radioSavedLoadFailed => 'Impossible de lire les radios';

  @override
  String radioSavedNoneMatch(String query) {
    return 'Aucune radio enregistrée avec « $query »';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Seules les radios enregistrées sont parcourues. Pour en trouver d’autres, utilisez Rechercher.';

  @override
  String radioSearchInSearch(String query) {
    return 'Rechercher « $query » dans Radio';
  }

  @override
  String radioOnAirLine(String title) {
    return 'À l’antenne : $title';
  }

  @override
  String get sortMyOrder => 'Mon ordre';

  @override
  String get radioSearchTooShort =>
      'Saisissez au moins 2 caractères pour chercher.';

  @override
  String get historyEmptyTitle => 'L’historique est vide';

  @override
  String get historyEmptyHelp =>
      'Les titres que vous écoutez apparaissent ici, jour par jour. Les podcasts et la radio n’y sont pas.';

  @override
  String get historyReadError => 'Impossible de lire l’historique';

  @override
  String get historySearchHint => 'Rechercher dans l’historique';

  @override
  String historyNoResults(String query) {
    return 'Aucune écoute avec « $query »';
  }

  @override
  String get historyNoResultsHelp =>
      'La recherche porte sur le titre, l’artiste et l’album des titres écoutés.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trouvés',
      one: '1 trouvé',
      zero: '0 trouvé',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'Voir les statistiques : $month';
  }

  @override
  String get historyLoadingMore => 'Chargement…';

  @override
  String get historyMoreFailed => 'Impossible de lire la suite.';

  @override
  String get historyEnd => 'Ce sont toutes les écoutes';

  @override
  String get historyNoListens => 'Aucune écoute';

  @override
  String get historyNoListensDay => 'Vous n’avez rien écouté ce jour-là.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count fois de suite';
  }

  @override
  String get historyPrevMonth => 'Mois précédent';

  @override
  String get historyNextMonth => 'Mois suivant';

  @override
  String get historyPrevYear => 'Année précédente';

  @override
  String get historyNextYear => 'Année suivante';

  @override
  String get historyGoToMonth => 'Aller à un mois';

  @override
  String get historyOpenCalendar => 'Ouvrir le calendrier';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Moins';

  @override
  String get historyLegendMore =>
      'Plus d’écoutes (aussi les points sous le nombre)';

  @override
  String get historyDaySelected => 'choisi';

  @override
  String get historyRemove => 'Retirer de l’historique';

  @override
  String get historyRemoveOne => 'Retirer une écoute';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retirer les $count écoutes',
      one: 'Retirer l’écoute',
      zero: 'Retirer les écoutes',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'Sort aussi des statistiques';

  @override
  String get historyRemoveAllNote => 'Elles sortent aussi des statistiques';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes retirées de l’historique',
      one: 'Écoute retirée de l’historique',
      zero: '0 écoute retirée',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed => 'L’opération a échoué. Réessayez.';

  @override
  String get historyUndoGone =>
      'Le titre n’est plus là : l’écoute n’a pas pu revenir dans l’historique.';

  @override
  String get logAreaAll => 'Tout';

  @override
  String get logAreaSongs => 'Titres';

  @override
  String get logAreaOnline => 'En ligne';

  @override
  String get logAreaSystem => 'Système';

  @override
  String get logAttention => 'À vérifier';

  @override
  String get logLead => 'Ce que l’appli a fait ces 30 derniers jours.';

  @override
  String get logUnknownTitle => 'Activité inconnue';

  @override
  String get logUnknownSub => 'écrite par une version plus récente de l’appli';

  @override
  String get logNoCause =>
      'La cause n’a pas été enregistrée : l’entrée vient d’une ancienne version de l’appli.';

  @override
  String get logNoCauseShort => 'cause non enregistrée';

  @override
  String get logStateDone => 'Terminé';

  @override
  String get logStateFailed => 'Échec';

  @override
  String get logStateStopped => 'Arrêté';

  @override
  String get logStateWarning => 'Avec avertissement';

  @override
  String get logStateRunning => 'En cours';

  @override
  String get logEmptyHelp =>
      'Les analyses, téléchargements, mises à jour, sauvegardes et corrections apparaissent ici pendant 30 jours.';

  @override
  String get logLoadingMore => 'Chargement d’autres entrées…';

  @override
  String get logReadFailed => 'Impossible de lire le Journal';

  @override
  String get logReadFailedHelp =>
      'La base de données ne répond pas. Le problème a été noté dans le Fichier de diagnostic.';

  @override
  String logAreaEmpty(String area) {
    return 'Rien dans « $area »';
  }

  @override
  String get logAreaEmptyHelp =>
      'Aucune entrée de ce type ces 30 derniers jours.';

  @override
  String get logShowAll => 'Tout afficher';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count importations à terminer, ouvrir Activité',
      one: '1 importation à terminer, ouvrir Activité',
      zero: '0 importations à terminer, ouvrir Activité',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'Ce qui s’est passé';

  @override
  String get logRetrying => 'Nouvel essai…';

  @override
  String get logRetryFailed =>
      'Impossible de remettre le téléchargement en file. Réessayez dans un instant.';

  @override
  String get logRetryOld =>
      'L’entrée vient d’une ancienne version : cherchez à nouveau le titre.';

  @override
  String get logRetryNoYoutube =>
      'Cette version ne télécharge pas depuis YouTube.';

  @override
  String get logRetryDone => 'Déjà réessayé : voyez l’entrée la plus récente.';

  @override
  String get logRetryBusy => 'Déjà en cours';

  @override
  String get logRetryAlready => 'Le titre est déjà sur l’appareil.';

  @override
  String get logSearchSong => 'Chercher le titre';

  @override
  String get logResultTitle => 'Résultat';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed confirmés',
      one: '1 confirmé',
      zero: '0 confirmés',
    );
    return '$_temp0, $review à revoir';
  }

  @override
  String get logSoToReview => 'À revoir';

  @override
  String get logSoGone =>
      'La liste n’existe plus : le Journal ne garde que le résumé.';

  @override
  String get logGiroAdded => 'Ce qui a été ajouté';

  @override
  String logSummaryAttention(int count) {
    return '$count à vérifier';
  }

  @override
  String get logSummaryOk => 'Tout va bien';

  @override
  String get logRetryGone =>
      'L’épisode n’est plus là : suivez à nouveau le podcast et réessayez.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Téléchargement, $title, nouvel essai dans un instant ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'Analyse en cours';

  @override
  String get markSaving => 'Enregistrement en cours';

  @override
  String get markSaved => 'Dans la bibliothèque, toucher pour retirer';

  @override
  String get markOnDevice =>
      'Dans la bibliothèque et sur l’appareil, toucher pour retirer';

  @override
  String get markUserFile => 'Dans la bibliothèque et sur l’appareil';

  @override
  String get markError => 'Échec de l’enregistrement, toucher pour réessayer';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajouter les $count titres manquants à la bibliothèque',
      one: 'Ajouter le $count titre manquant à la bibliothèque',
      zero: 'Ajouter les titres manquants à la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => 'Supprimer aussi le fichier ?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count titres sont sur l’appareil. Si vous les retirez de la bibliothèque, les fichiers téléchargés sont supprimés.',
      one:
          '$count titre est sur l’appareil. Si vous le retirez de la bibliothèque, le fichier téléchargé est supprimé.',
      zero: 'Aucun titre sur l’appareil.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'Le fichier n’a pas été supprimé : il est en cours de lecture ou a changé';

  @override
  String markWaitingStop(int percent) {
    return 'Recherche des titres, $percent % : touchez pour arrêter';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres introuvables',
      one: '$count titre introuvable',
      zero: '0 titre introuvable',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'dans les favoris';

  @override
  String get panelEpisode => 'Épisode';

  @override
  String get panelChapters => 'Chapitres';

  @override
  String get panelOtherEpisodes => 'Autres épisodes';

  @override
  String get skipBack15 => 'Reculer de 15 secondes';

  @override
  String get skipAhead30 => 'Avancer de 30 secondes';

  @override
  String chapterOf(int n, int total) {
    return '$n sur $total';
  }

  @override
  String chapterNumber(int n) {
    return 'Chapitre $n';
  }

  @override
  String chapterPlaying(String time) {
    return 'En écoute, encore $time';
  }

  @override
  String get episodeNoDescription => 'Aucune description';

  @override
  String get episodeNoDescriptionHint =>
      'Le podcast n’en a pas écrit pour cet épisode.';

  @override
  String get episodeWebPage => 'Page de l’épisode';

  @override
  String get goToPodcast => 'Aller au podcast';

  @override
  String get episodeNext => 'Le suivant';

  @override
  String get episodeStreaming => 'en streaming';

  @override
  String episodeJumped(String time) {
    return 'Déplacé à $time';
  }

  @override
  String get shortcutSkipBack => 'Reculer de 15 secondes (épisodes)';

  @override
  String get shortcutSkipAhead => 'Avancer de 30 secondes (épisodes)';

  @override
  String get radioOnAirNow => 'À l’antenne';

  @override
  String get radioSongOnAir => 'Titre à l’antenne';

  @override
  String get radioNoSong => 'La radio n’indique pas ce qu’elle diffuse.';

  @override
  String get radioWait => 'Un instant';

  @override
  String get radioWaitHint => 'Le titre s’affichera ici dès que le son arrive.';

  @override
  String get radioConnecting => 'Connexion…';

  @override
  String get radioLost => 'Connexion perdue';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'La radio s’est arrêtée. Nouvel essai dans $seconds secondes.',
      one: 'La radio s’est arrêtée. Nouvel essai dans $seconds seconde.',
      zero: 'La radio s’est arrêtée. Nouvel essai dans 0 seconde.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, en direct';
  }

  @override
  String get panelAired => 'Déjà diffusés';

  @override
  String get panelSimilar => 'Similaires';

  @override
  String get radioSimilarTitle => 'Radios similaires';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Même genre ($genre) et même zone ($country).';
  }

  @override
  String get radioSimilarNone => 'Aucune radio similaire';

  @override
  String get radioAiredNone => 'Aucun titre pour l’instant';

  @override
  String get radioAiredNote =>
      'Seulement ce qui est passé pendant votre écoute. Gardé 7 jours, sur cet appareil uniquement.';

  @override
  String get radioAiredOff =>
      'L’historique d’écoute est désactivé : rien n’est enregistré ici.';

  @override
  String get radioAiredClear => 'Vider';

  @override
  String get radioAiredClearAsk => 'Vider « Déjà diffusés » ?';

  @override
  String get radioNow => 'En cours';

  @override
  String get radioListening => 'En écoute';

  @override
  String get radioPickTitle => 'Quel titre ?';

  @override
  String get radioSongAlready => 'Déjà dans votre bibliothèque';

  @override
  String get radioSearchFailed =>
      'La recherche a échoué : vérifiez la connexion.';

  @override
  String get radioInfo => 'Infos sur la radio';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip-hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Électronique';

  @override
  String get genreBigRnb => 'R&B et soul';

  @override
  String get genreBigSongwriters => 'Auteurs-compositeurs';

  @override
  String get genreBigItalian => 'Musique italienne';

  @override
  String get genreBigLatin => 'Musique latine';

  @override
  String get genreBigReggae => 'Reggae';

  @override
  String get genreBigJazz => 'Jazz';

  @override
  String get genreBigBlues => 'Blues';

  @override
  String get genreBigClassical => 'Classique';

  @override
  String get genreBigSoundtrack => 'Bandes originales';

  @override
  String get genreBigFolk => 'Folk et country';

  @override
  String get genreBigReligious => 'Musique religieuse';

  @override
  String get genreBigKids => 'Enfants';

  @override
  String get genreBigOther => 'Autres';

  @override
  String get genreStyleItalianRap => 'Rap italien';

  @override
  String get genreStyleChristmas => 'Noël';

  @override
  String get genreRecheck => 'Revérifier les genres';

  @override
  String get genreRecheckHelp =>
      'Interroge à nouveau MusicBrainz et Discogs pour tous les morceaux ; vos choix sont conservés.';

  @override
  String get genreWaitOff => 'La complétion automatique est désactivée';

  @override
  String get genreWaitOffline => 'Pas de réseau';

  @override
  String get genreWaitIdle =>
      'J’attends que vous laissiez l’application tranquille un instant';

  @override
  String get genreWaitOtherFirst => 'Je complète d’abord les autres données';

  @override
  String get genreWaitResting =>
      'Une source fait une pause, je réessaie dans quelques minutes';

  @override
  String get genreSourcesTitle => 'Sources des genres';

  @override
  String get discogsKeyTitle => 'Clé Discogs, facultative';

  @override
  String get discogsKeyWhat =>
      'Avec la clé, les styles sont plus précis, album par album, et les anecdotes sur les albums reviennent. Sans elle, l’application utilise MusicBrainz et Apple.';

  @override
  String get discogsKeyWhere =>
      'La clé est gratuite : créez un compte sur discogs.com, ouvrez Paramètres, Développeurs et générez un jeton.';

  @override
  String get discogsOpenPage => 'Ouvrir la page de Discogs';

  @override
  String get discogsKeyHint => 'Collez la clé ici';

  @override
  String get discogsKeyTest => 'Tester la clé';

  @override
  String get discogsKeyWorks => 'La clé fonctionne.';

  @override
  String get discogsKeyRefused =>
      'Discogs a refusé la clé. Vérifiez que vous l’avez copiée en entier.';

  @override
  String get discogsKeyUnreachable =>
      'Impossible de vérifier la clé pour le moment. Réessayez plus tard.';

  @override
  String get discogsRowOff => 'MusicBrainz et Apple';

  @override
  String get discogsRowOn => 'Avec la clé Discogs';

  @override
  String get discogsOpenFailed =>
      'Impossible d’ouvrir le navigateur. Allez sur discogs.com.';

  @override
  String get settingsKwO24 => 'discogs clé jeton genres styles musicbrainz';

  @override
  String get enrichPartGenres => 'Genres';

  @override
  String get genresSearchHint => 'Rechercher dans les genres';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, $percent % de la Bibliothèque';
  }

  @override
  String get genreStylesTitle => 'Styles';

  @override
  String genreStylesCount(int count) {
    return 'Styles, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Supprimer le filtre $style';
  }

  @override
  String get genreStylesShowAll => 'Afficher tous les styles';

  @override
  String get genreStyleRest => 'Autres';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count titres sur $total',
      one: '$name, 1 titre sur $total',
      zero: '$name, 0 titres sur $total',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'Sans genre';

  @override
  String get genreNoneHelp =>
      'Aucune source ne les a reconnus : touchez les trois points d’un titre pour lui donner un genre.';

  @override
  String genreProgress(int done, int total) {
    return 'Recherche de genres plus précis, $done sur $total';
  }

  @override
  String get genreProgressHelp =>
      'Continuez d’écouter, la liste se met à jour toute seule.';

  @override
  String get genreMergeGenre => 'Fusionner avec un autre genre';

  @override
  String get genreMergeStyle => 'Fusionner avec un autre style';

  @override
  String genreMergeTitle(String name) {
    return 'Fusionner $name avec';
  }

  @override
  String genreMergeNote(int count, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les $count titres passent dans $to, les prochains aussi. Les fichiers ne changent pas.',
      one:
          'Le titre passe dans $to, les prochains aussi. Les fichiers ne changent pas.',
      zero:
          'Les 0 titres passent dans $to, les prochains aussi. Les fichiers ne changent pas.',
    );
    return '$_temp0';
  }

  @override
  String get genreMergeAction => 'Fusionner';

  @override
  String genreMerged(String from, String to) {
    return '$from fusionné avec $to';
  }

  @override
  String genreSeparate(String name) {
    return 'Séparer $name';
  }

  @override
  String get genreRenamed => 'Nom modifié';

  @override
  String get genreOriginalName => 'Revenir au nom d’origine';

  @override
  String genreStyleGroup(String name) {
    return 'Style $name';
  }

  @override
  String genreSheetTitle(String title) {
    return 'Genre de « $title »';
  }

  @override
  String genreSheetMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Genre de $count titres',
      one: 'Genre de 1 titre',
      zero: 'Genre de 0 titres',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'Le fichier ne change pas ; le choix vaut dans l’application et reste après les recherches.';

  @override
  String genreSheetStyle(String genre) {
    return 'Style dans $genre';
  }

  @override
  String get genreStyleNone => 'Aucun';

  @override
  String get genreStyleNew => 'Nouveau style';

  @override
  String get genreAuto => 'Revenir au choix automatique';

  @override
  String get discogsKeyKept =>
      'La clé enregistrée est conservée et fonctionne toujours.';

  @override
  String get genreStylePopItalian => 'Pop italienne';

  @override
  String get genreStyleFrenchRap => 'Rap français';

  @override
  String get genreStyleItalianRock => 'Rock italien';

  @override
  String get genreStyleBaroque => 'Baroque';

  @override
  String get genreStyleRomantic => 'Romantique';

  @override
  String get genreStyleOpera => 'Opéra';

  @override
  String get genreStyleContemporaryClassical => 'Classique contemporaine';

  @override
  String get genreStyleClassicalPiano => 'Piano classique';

  @override
  String get genreStyleChoral => 'Chorale';

  @override
  String get genreStyleGames => 'Musiques de jeux vidéo';

  @override
  String get genreStyleCeltic => 'Celtique';

  @override
  String get genreStyleLiturgical => 'Liturgique';

  @override
  String get genreStyleLullabies => 'Berceuses';

  @override
  String get genreStyleNeapolitan => 'Chanson napolitaine';

  @override
  String get genreStyleItalianFolk => 'Folk italien';

  @override
  String get genreStyleItalianLight => 'Variété italienne';

  @override
  String genreRenameTaken(String name) {
    return '« $name » existe déjà. Pour les réunir, utilisez « Fusionner ».';
  }

  @override
  String get importHaveFile => 'Vous avez déjà le fichier ?';

  @override
  String get importFormats =>
      'CSV d’Exportify, TuneMyMusic, Soundiiz ou Last.fm, playlists M3U, M3U8 ou XSPF, ou le ZIP avec toutes les playlists.';

  @override
  String get importReading => 'Lecture du fichier…';

  @override
  String get importFromSpotify => 'Depuis Spotify, avec Exportify';

  @override
  String get csvImportStep1 =>
      'Ouvrez exportify.net : c’est gratuit, sans application.';

  @override
  String get csvImportStepExport =>
      'Touchez «Export» à côté de la playlist, ou «Export All» pour les avoir toutes dans un ZIP.';

  @override
  String get exportM3u8Hint =>
      'Pour l’ouvrir dans d’autres lecteurs de musique';

  @override
  String get exportCsvHint =>
      'Comme Exportify, pour la porter sur d’autres services';

  @override
  String get exportJsonHint =>
      'Format FreeKmusic : titre, artiste, durée et emplacement de chaque titre';

  @override
  String get exportAllHint =>
      'Un fichier par playlist, favoris compris, le tout dans un ZIP';

  @override
  String get releasesToListen => 'À écouter';

  @override
  String get releasesSeen => 'Déjà vues';

  @override
  String get releaseFoundToday => 'trouvée aujourd’hui';

  @override
  String get releaseFoundYesterday => 'trouvée hier';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'trouvée il y a $count jours';
  }

  @override
  String releaseFoundOn(String date) {
    return 'trouvée : $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'titre $n sur $m';
  }

  @override
  String get syncSortArtistTracks => 'Titres d’un artiste';

  @override
  String daylistChangesAt(String time) {
    return 'change à $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'La tranche « $slot » est désactivée';
  }

  @override
  String get daylistSlotOffHelp =>
      'Activez-la dans les réglages de la daylist.';

  @override
  String daylistFewTitle(String slot) {
    return 'Trop peu de titres pour « $slot »';
  }

  @override
  String daylistFewHelp(int count) {
    return 'La bibliothèque en compte moins de $count adaptés. Changez les genres ou les filtres de cette tranche.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils prêts',
      one: '1 appareil prêt',
      zero: '0 appareil prêt',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count injoignables',
      one: '1 injoignable',
      zero: '0 injoignable',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'Allumé';

  @override
  String get deviceOnPaused => 'Allumé, en pause';

  @override
  String devicePlayingNow(String title) {
    return 'Lecture de « $title »';
  }

  @override
  String get deviceNoAnswer => 'Allumé, ne répond pas';

  @override
  String get deviceOfflineHint =>
      'Allumez-le ou connectez-le au même réseau Wi-Fi.';

  @override
  String get devicesNotPaired => 'À proximité, non associés';

  @override
  String get devicesContinueThere => 'Continuer là-bas';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'Envoyer à $name';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Synchroniser avec $name';
  }

  @override
  String devicesJamWith(String name) {
    return 'Lancer une Jam avec $name';
  }

  @override
  String devicesPairWith(String name) {
    return 'Associer $name';
  }

  @override
  String get devicesInviteJam =>
      'Inviter les personnes à proximité dans la Jam';

  @override
  String get devicesEnterJam => 'Rejoindre une Jam avec un code';

  @override
  String get shareConnecting => 'Connexion…';

  @override
  String shareConnectingTo(String host) {
    return 'Connexion à $host en cours.';
  }

  @override
  String get shareSaving => 'Enregistrement des titres…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres quitteront « $name » sur cet appareil',
      one: '1 titre quittera « $name » sur cet appareil',
      zero: '0 titre quittera « $name » sur cet appareil',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres quitteront les playlists de cet appareil',
      one: '1 titre quittera les playlists de cet appareil',
      zero: '0 titre quittera les playlists de cet appareil',
    );
    return '$_temp0';
  }

  @override
  String syncRemovedList(String removed, String names) {
    return '$removed : $names';
  }

  @override
  String syncNamedTrack(String title, String artist) {
    return '$title, $artist';
  }

  @override
  String jamPlayingOn(String name) {
    return 'La Jam joue sur $name';
  }

  @override
  String get jamVolume => 'Volume';

  @override
  String jamVolumeOf(String name) {
    return 'Volume de $name';
  }

  @override
  String get jamDelayTitle => 'Décalage audio';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Réduire le décalage audio';

  @override
  String get jamDelayMore => 'Augmenter le décalage audio';

  @override
  String get jamDelayHelp =>
      'Si vous entendez un écho entre les appareils, modifiez le décalage de cette sortie.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ne répondent pas',
      one: '1 ne répond pas',
      zero: '0 ne répond pas',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return 'Retirer $count et demander les manquants';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists seront retirées de cet appareil : $names',
      one: '1 playlist sera retirée de cet appareil : $names',
      zero: '0 playlist sera retirée de cet appareil : $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Synchronisation appliquée, mais je n’ai pas pu demander les titres manquants.';

  @override
  String get syncNotPaired =>
      'L’appareil n’est plus associé : rien n’a changé.';

  @override
  String get importDiffSameLength => 'Même durée';

  @override
  String get importDiffMatches => 'Correspond';

  @override
  String importDiffVersion(String name) {
    return 'Version $name';
  }

  @override
  String get importDiffOtherVersion => 'Autre version';

  @override
  String importDiffLonger(int n) {
    return '$n s de plus';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s de moins';
  }

  @override
  String get importWantedLabel => 'Recherché';

  @override
  String importDownloadNamed(String title, String duration) {
    return 'Télécharger $title, $duration';
  }

  @override
  String importManualNamed(String title) {
    return 'Rechercher manuellement $title';
  }

  @override
  String importSkipNamed(String title) {
    return 'Passer $title';
  }

  @override
  String importMoreResults(String title) {
    return 'Autres résultats pour $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres à régler',
      one: '1 titre à régler',
      zero: '0 titres à régler',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n à choisir';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n introuvables',
      one: '1 introuvable',
      zero: '0 introuvables',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n en erreur';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres choisis',
      one: '1 titre choisi',
      zero: '0 titres choisis',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n à vérifier';
  }

  @override
  String get importStatusPaused => 'En pause';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready titres sur $total prêts',
      one: '1 titre sur $total prêt',
      zero: '0 titres sur $total prêts',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n en cours';
  }

  @override
  String importStatusToFix(int n) {
    return '$n à régler';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Régler $n titres',
      one: 'Régler 1 titre',
      zero: 'Régler 0 titres',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Titres vérifiés';

  @override
  String get csvImportStartFailed =>
      'Impossible de lancer le téléchargement : réessaie.';

  @override
  String get csvImportSyncFailed => 'Impossible de vérifier les différences';

  @override
  String get importManualFailed => 'La recherche a échoué : réessaie.';

  @override
  String get exportifySyncSelectAll => 'Tout sélectionner';

  @override
  String get exportifySyncPickFirst => 'Choisis les playlists';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nouvelles playlists à choisir',
      one: '1 nouvelle playlist à choisir',
      zero: '0 nouvelles playlists à choisir',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlists à choisir',
      one: '1 playlist à choisir',
      zero: '0 playlists à choisir',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nouvelles playlists choisies sur $total',
      one: '1 nouvelle playlist choisie sur $total',
      zero: '0 nouvelles playlists choisies sur $total',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlists choisies sur $total',
      one: '1 playlist choisie sur $total',
      zero: '0 playlists choisies sur $total',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n déjà à jour',
      one: '1 déjà à jour',
      zero: '0 déjà à jour',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '« $title » est de retour dans la bibliothèque';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres masqués de la bibliothèque',
      one: '1 titre masqué de la bibliothèque',
      zero: '0 titre masqué de la bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return 'Restaurer $title';
  }

  @override
  String get dupKeeps => 'Conservé';

  @override
  String get dupHides => 'Sera masqué';

  @override
  String get dupKeepThis => 'Garder celui-ci';

  @override
  String dupKeepThisName(String name) {
    return 'Garder $name';
  }

  @override
  String detailsOf(String name) {
    return 'Détails de $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'Plus d’actions pour $name';
  }

  @override
  String get tagBackupsShortTitle => 'Copies des fichiers';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies, $size',
      one: '1 copie, $size',
      zero: '0 copie, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'L’original de chaque fichier réécrit. Les $count dernières sont gardées, jusqu’à $size.';
  }

  @override
  String get exportifySyncNewWord => 'Nouvelle';

  @override
  String dupNameIn(String name, String folder) {
    return '$name dans le dossier $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fichiers laissés tels quels : les titres ne sont plus masqués ou les copies conservées n’existent plus.',
      one: '1 fichier laissé tel quel : le titre n’est plus masqué ou la copie conservée n’existe plus.',
      zero: '0 fichier laissé tel quel.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem => 'Échec : réessaie ou recherche manuellement';

  @override
  String get importDiffOtherTitle => 'Autre titre';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Rien à synchroniser : $n déjà à jour',
      one: 'Rien à synchroniser : 1 déjà à jour',
      zero: 'Rien à synchroniser : 0 déjà à jour',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    return '$n en attente de votre choix';
  }

  @override
  String get duplicatesDeleteNone =>
      'Aucun fichier à supprimer : la copie conservée n’existe plus ou c’est le même fichier.';

  @override
  String get sidebarCollapse => 'Réduire la barre latérale';

  @override
  String get sidebarExpand => 'Agrandir la barre latérale';

  @override
  String get shortcutSidebar => 'Réduire ou agrandir la barre latérale';

  @override
  String get shortcutQueue => 'Afficher ou masquer la file d’attente';

  @override
  String get shortcutFullScreen => 'Plein écran';

  @override
  String activityMeasure(int done, int total) {
    return 'Mesure $done sur $total';
  }

  @override
  String get measureNotificationText => 'Tempo et intensité';

  @override
  String get measureCardTitle => 'Mesure du tempo et de l’intensité';

  @override
  String measureCount(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get measureProgressLabel => 'Morceaux mesurés';

  @override
  String get measureNow => 'Mesurer maintenant';

  @override
  String get measureRunning => 'Mesure en cours.';

  @override
  String get measurePaused => 'En pause. Le compte est conservé.';

  @override
  String get measureWaiting =>
      'Elle démarre toute seule quand l’appareil est en charge. Vous pouvez aussi la lancer maintenant.';

  @override
  String get measureDone => 'Tous les morceaux mesurables sont mesurés.';

  @override
  String get measureEmpty => 'Aucun morceau à mesurer.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ne peuvent pas être mesurés',
      one: '1 morceau ne peut pas être mesuré',
      zero: '$count morceau ne peut pas être mesuré',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Format non pris en charge (Opus, WebM)';

  @override
  String get measureBadFile => 'Fichier illisible';

  @override
  String get traitIntensity => 'Intensité';

  @override
  String get traitVoice => 'Voix';

  @override
  String get traitLanguage => 'Langue';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Faible',
      'medium': 'Moyenne',
      'other': 'Élevée',
    });
    return '$_temp0';
  }

  @override
  String get traitSung => 'Chanté';

  @override
  String get traitInstrumental => 'Instrumental';

  @override
  String traitSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'manual': 'à la main',
      'measured': 'mesuré',
      'deezer': 'Deezer',
      'lyrics': 'd’après les paroles',
      'other': 'signalé',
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
      'en': 'Anglais',
      'it': 'Italien',
      'es': 'Espagnol',
      'fr': 'Français',
      'de': 'Allemand',
      'pt': 'Portugais',
      'ja': 'Japonais',
      'ko': 'Coréen',
      'zh': 'Chinois',
      'ru': 'Russe',
      'ar': 'Arabe',
      'hi': 'Hindi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Démarre quand vous laissez le téléphone tranquille. Vous pouvez la lancer tout de suite.';

  @override
  String get measureIdleWaitDesktop =>
      'Démarre quand vous n’utilisez pas l’ordinateur. Vous pouvez la lancer tout de suite.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers sont inaccessibles pour le moment.',
      one: '1 fichier est inaccessible pour le moment.',
      zero: '$count fichier est inaccessible pour le moment.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm tempo intensité mesurer';

  @override
  String get daylistPreferHint => 'un seul suffit';

  @override
  String get daylistAvoidChip => 'Éviter';

  @override
  String get daylistTempo => 'Rythme';

  @override
  String get daylistTempoHint => 'battements par minute';

  @override
  String get daylistBpmSlow => 'Lent';

  @override
  String get daylistBpmMedium => 'Moyen';

  @override
  String get daylistBpmFast => 'Rapide';

  @override
  String get daylistBpmAll => 'Tous';

  @override
  String daylistBpmUpTo(int max) {
    return 'jusqu’à $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'à partir de $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value ou moins';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value ou plus';
  }

  @override
  String get daylistBpmMinHandle => 'Rythme minimal';

  @override
  String get daylistBpmMaxHandle => 'Rythme maximal';

  @override
  String get daylistBpmNoLimit => 'sans limite';

  @override
  String get daylistIntensityHint => 'une ou plusieurs';

  @override
  String get daylistEra => 'Époque';

  @override
  String get daylistLyricsLanguage => 'Langue des paroles';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inclure les $count titres sans BPM',
      one: 'Inclure le titre sans BPM',
      zero: 'Inclure les titres sans BPM',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inclure les $count titres sans intensité',
      one: 'Inclure le titre sans intensité',
      zero: 'Inclure les titres sans intensité',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inclure les $count titres sans année',
      one: 'Inclure le titre sans année',
      zero: 'Inclure les titres sans année',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inclure les $count titres sans information sur la voix',
      one: 'Inclure le titre sans information sur la voix',
      zero: 'Inclure les titres sans information sur la voix',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inclure les $count titres sans langue',
      one: 'Inclure le titre sans langue',
      zero: 'Inclure les titres sans langue',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'intensité',
      'era': 'année',
      'voice': 'information sur la voix',
      'other': 'langue',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count sans $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sans $what inclus',
      one: '1 sans $what inclus',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'aucun exclu pour données manquantes';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'titres adaptés',
      one: 'titre adapté',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'ouvrir la liste';

  @override
  String daylistTooFewNow(int min) {
    return 'Trop peu : il en faut $min, la daylist n’est pas créée.';
  }

  @override
  String get daylistOneNotEnough => 'Retirer un seul filtre ne suffit pas.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Rythme',
      'intensity': 'Intensité',
      'era': 'Époque',
      'voice': 'Voix',
      'other': 'Langue',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Sans $name : $count';
  }

  @override
  String get daylistDrop => 'Retirer';

  @override
  String daylistMeasured(int done, int total) {
    return '$done sur $total mesurés';
  }

  @override
  String get daylistCopy => 'Copier d’une autre plage';

  @override
  String daylistCopyNote(String slot) {
    return 'Remplace les genres, les genres évités et les filtres de $slot. L’heure, la part et l’activation restent.';
  }

  @override
  String get daylistCopyOff => 'désactivée';

  @override
  String get daylistAllGenres => 'Tous les genres';

  @override
  String daylistFilterIntensity(String list) {
    return 'intensité $list';
  }

  @override
  String daylistFilterEra(String list) {
    return 'années $list';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head et $last';
  }

  @override
  String get daylistNoSuitable => 'Aucun titre adapté';

  @override
  String get daylistNoSuitableHelp =>
      'Élargissez les filtres ou les genres de la plage.';

  @override
  String get traitsEditTitle => 'Corriger tempo, voix et langue';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n titres choisis',
      one: '$n titre choisi',
      zero: '0 titre choisi',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Tempo (BPM)';

  @override
  String get traitsDouble => 'Doubler';

  @override
  String get traitsHalve => 'Diviser par deux';

  @override
  String get traitsLangTwo => 'Langue, deux au maximum';

  @override
  String get traitsBackToAuto => 'Revenir à l’automatique';

  @override
  String get traitsAutomatic => 'Automatique';

  @override
  String get traitsKeep => 'Ne pas changer';

  @override
  String get traitsDiffer => 'Valeurs différentes';

  @override
  String get traitsUnknown => 'Inconnu';

  @override
  String get traitsBpmError => 'Saisissez un nombre entre 30 et 300';

  @override
  String get traitsSaveFailed => 'Correction non enregistrée, réessayez';

  @override
  String traitsSaveMany(int n) {
    return 'Enregistrer sur $n';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n corrections de tempo, voix et langue',
      one: '$n correction de tempo, voix et langue',
      zero: '0 correction de tempo, voix et langue',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Continuer en arrière-plan';

  @override
  String get backgroundEnrichHint =>
      'Sans limites en charge, sur batterie jusqu’à 50 %.';

  @override
  String get backgroundEnrichNever => 'Dernière fois en arrière-plan : jamais';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres complétés',
      one: '1 titre complété',
      zero: '0 titre complété',
    );
    return 'Dernière fois en arrière-plan : $when, $_temp0';
  }

  @override
  String get logChipBackground => 'Appli en arrière-plan';

  @override
  String get settingsKwO26 =>
      'arrière-plan écran éteint charge batterie notification';

  @override
  String get themeWallpaper => 'Fond d’écran du PC';

  @override
  String get themeWallpaperHint =>
      'Suit les couleurs du fond d’écran de l’ordinateur';
}
