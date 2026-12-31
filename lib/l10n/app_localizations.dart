import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
  ];

  /// No description provided for @tagsLibraryOnly.
  ///
  /// In it, this message translates to:
  /// **'Le modifiche restano solo nella libreria; i file non vengono toccati. Puoi cambiarlo in Impostazioni, «Salva le modifiche dentro i file musicali».'**
  String get tagsLibraryOnly;

  /// No description provided for @appName.
  ///
  /// In it, this message translates to:
  /// **'FreeKmusic'**
  String get appName;

  /// No description provided for @scan.
  ///
  /// In it, this message translates to:
  /// **'Scansiona'**
  String get scan;

  /// No description provided for @noTracks.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano. Scegli una cartella e scansiona.'**
  String get noTracks;

  /// No description provided for @openSettings.
  ///
  /// In it, this message translates to:
  /// **'Apri impostazioni'**
  String get openSettings;

  /// No description provided for @permissionDenied.
  ///
  /// In it, this message translates to:
  /// **'Permesso di lettura audio negato'**
  String get permissionDenied;

  /// No description provided for @permissionExplain.
  ///
  /// In it, this message translates to:
  /// **'FreeKmusic ha bisogno del permesso di leggere i file audio per mostrare la tua musica.'**
  String get permissionExplain;

  /// No description provided for @navLibrary.
  ///
  /// In it, this message translates to:
  /// **'Libreria'**
  String get navLibrary;

  /// No description provided for @navFavorites.
  ///
  /// In it, this message translates to:
  /// **'Preferiti'**
  String get navFavorites;

  /// No description provided for @navPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Playlist'**
  String get navPlaylists;

  /// No description provided for @navSettings.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni'**
  String get navSettings;

  /// No description provided for @tracks.
  ///
  /// In it, this message translates to:
  /// **'Brani'**
  String get tracks;

  /// No description provided for @albums.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get albums;

  /// No description provided for @artists.
  ///
  /// In it, this message translates to:
  /// **'Artisti'**
  String get artists;

  /// No description provided for @searchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In it, this message translates to:
  /// **'Cancella ricerca'**
  String get clearSearch;

  /// No description provided for @sortBy.
  ///
  /// In it, this message translates to:
  /// **'Ordina per'**
  String get sortBy;

  /// No description provided for @addMusicFolder.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi la tua cartella musicale'**
  String get addMusicFolder;

  /// No description provided for @addFolder.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi cartella'**
  String get addFolder;

  /// No description provided for @folders.
  ///
  /// In it, this message translates to:
  /// **'Cartelle musicali'**
  String get folders;

  /// No description provided for @refreshLibrary.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna libreria'**
  String get refreshLibrary;

  /// No description provided for @removeFolder.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi cartella'**
  String get removeFolder;

  /// No description provided for @unknownArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista sconosciuto'**
  String get unknownArtist;

  /// No description provided for @unknownAlbum.
  ///
  /// In it, this message translates to:
  /// **'Album sconosciuto'**
  String get unknownAlbum;

  /// No description provided for @variousArtists.
  ///
  /// In it, this message translates to:
  /// **'Artisti vari'**
  String get variousArtists;

  /// No description provided for @play.
  ///
  /// In it, this message translates to:
  /// **'Riproduci'**
  String get play;

  /// No description provided for @shuffle.
  ///
  /// In it, this message translates to:
  /// **'Casuale'**
  String get shuffle;

  /// No description provided for @queue.
  ///
  /// In it, this message translates to:
  /// **'Coda'**
  String get queue;

  /// No description provided for @nowPlaying.
  ///
  /// In it, this message translates to:
  /// **'In riproduzione'**
  String get nowPlaying;

  /// No description provided for @nothingPlaying.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano in riproduzione'**
  String get nothingPlaying;

  /// No description provided for @mute.
  ///
  /// In it, this message translates to:
  /// **'Muto'**
  String get mute;

  /// No description provided for @scanning.
  ///
  /// In it, this message translates to:
  /// **'Scansione in corso…'**
  String get scanning;

  /// No description provided for @emptyQueue.
  ///
  /// In it, this message translates to:
  /// **'La coda è vuota'**
  String get emptyQueue;

  /// No description provided for @noResults.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato'**
  String get noResults;

  /// No description provided for @sortDefault.
  ///
  /// In it, this message translates to:
  /// **'Predefinito'**
  String get sortDefault;

  /// No description provided for @sortPersonal.
  ///
  /// In it, this message translates to:
  /// **'Ordine personale'**
  String get sortPersonal;

  /// No description provided for @sortTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo'**
  String get sortTitle;

  /// No description provided for @sortArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista'**
  String get sortArtist;

  /// No description provided for @sortAlbum.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get sortAlbum;

  /// No description provided for @sortYear.
  ///
  /// In it, this message translates to:
  /// **'Anno'**
  String get sortYear;

  /// No description provided for @sortAdded.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti di recente'**
  String get sortAdded;

  /// No description provided for @sortDuration.
  ///
  /// In it, this message translates to:
  /// **'Durata'**
  String get sortDuration;

  /// No description provided for @tracksCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano} other{{count} brani}}'**
  String tracksCount(int count);

  /// No description provided for @albumsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 album} other{{count} album}}'**
  String albumsCount(int count);

  /// No description provided for @playlistsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist} other{{count} playlist}}'**
  String playlistsCount(int count);

  /// No description provided for @artistsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 artista} other{{count} artisti}}'**
  String artistsCount(int count);

  /// No description provided for @collectionNoTracks.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano'**
  String get collectionNoTracks;

  /// No description provided for @addedToFavorites.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto ai preferiti'**
  String get addedToFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In it, this message translates to:
  /// **'Rimosso dai preferiti'**
  String get removedFromFavorites;

  /// No description provided for @undo.
  ///
  /// In it, this message translates to:
  /// **'Annulla'**
  String get undo;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In it, this message translates to:
  /// **'Nessun preferito, per ora'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Tocca il cuore su un brano e lo trovi qui.'**
  String get favoritesEmptyHelp;

  /// No description provided for @openAllTracks.
  ///
  /// In it, this message translates to:
  /// **'Apri tutti i brani'**
  String get openAllTracks;

  /// No description provided for @newPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Nuova playlist'**
  String get newPlaylist;

  /// No description provided for @playlistName.
  ///
  /// In it, this message translates to:
  /// **'Nome della playlist'**
  String get playlistName;

  /// No description provided for @create.
  ///
  /// In it, this message translates to:
  /// **'Crea'**
  String get create;

  /// No description provided for @cancel.
  ///
  /// In it, this message translates to:
  /// **'Annulla'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In it, this message translates to:
  /// **'Salva'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get delete;

  /// No description provided for @rename.
  ///
  /// In it, this message translates to:
  /// **'Rinomina'**
  String get rename;

  /// No description provided for @noPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Nessuna playlist. Creane una.'**
  String get noPlaylists;

  /// No description provided for @addToPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi a playlist…'**
  String get addToPlaylist;

  /// No description provided for @addedToPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto a «{name}»'**
  String addedToPlaylist(String name);

  /// No description provided for @addToQueue.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi in coda'**
  String get addToQueue;

  /// No description provided for @addedToQueue.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto in coda'**
  String get addedToQueue;

  /// No description provided for @favorite.
  ///
  /// In it, this message translates to:
  /// **'Preferito'**
  String get favorite;

  /// No description provided for @removeFromFavorites.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dai preferiti'**
  String get removeFromFavorites;

  /// No description provided for @removeFromList.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi'**
  String get removeFromList;

  /// No description provided for @editInfo.
  ///
  /// In it, this message translates to:
  /// **'Modifica dati'**
  String get editInfo;

  /// No description provided for @details.
  ///
  /// In it, this message translates to:
  /// **'Dettagli'**
  String get details;

  /// No description provided for @showInFolder.
  ///
  /// In it, this message translates to:
  /// **'Mostra nella cartella'**
  String get showInFolder;

  /// No description provided for @detailPath.
  ///
  /// In it, this message translates to:
  /// **'Percorso'**
  String get detailPath;

  /// No description provided for @detailFormat.
  ///
  /// In it, this message translates to:
  /// **'Formato'**
  String get detailFormat;

  /// No description provided for @detailSize.
  ///
  /// In it, this message translates to:
  /// **'Dimensione'**
  String get detailSize;

  /// No description provided for @detailDuration.
  ///
  /// In it, this message translates to:
  /// **'Durata'**
  String get detailDuration;

  /// No description provided for @detailAdded.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto il'**
  String get detailAdded;

  /// No description provided for @detailPlays.
  ///
  /// In it, this message translates to:
  /// **'Riproduzioni'**
  String get detailPlays;

  /// No description provided for @close.
  ///
  /// In it, this message translates to:
  /// **'Chiudi'**
  String get close;

  /// No description provided for @fieldTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo'**
  String get fieldTitle;

  /// No description provided for @fieldArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista'**
  String get fieldArtist;

  /// No description provided for @fieldAlbum.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get fieldAlbum;

  /// No description provided for @fieldAlbumArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista album'**
  String get fieldAlbumArtist;

  /// No description provided for @fieldYear.
  ///
  /// In it, this message translates to:
  /// **'Anno'**
  String get fieldYear;

  /// No description provided for @fieldTrackNumber.
  ///
  /// In it, this message translates to:
  /// **'Numero traccia'**
  String get fieldTrackNumber;

  /// No description provided for @fieldGenre.
  ///
  /// In it, this message translates to:
  /// **'Genere'**
  String get fieldGenre;

  /// No description provided for @restoreFromFile.
  ///
  /// In it, this message translates to:
  /// **'Ripristina dai tag del file'**
  String get restoreFromFile;

  /// No description provided for @titleRequired.
  ///
  /// In it, this message translates to:
  /// **'Il titolo non può essere vuoto'**
  String get titleRequired;

  /// No description provided for @settingsTheme.
  ///
  /// In it, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @themeNotte.
  ///
  /// In it, this message translates to:
  /// **'Notte viola'**
  String get themeNotte;

  /// No description provided for @themeOled.
  ///
  /// In it, this message translates to:
  /// **'Nero puro'**
  String get themeOled;

  /// No description provided for @settingsTextSize.
  ///
  /// In it, this message translates to:
  /// **'Dimensione testo'**
  String get settingsTextSize;

  /// No description provided for @textSmall.
  ///
  /// In it, this message translates to:
  /// **'Piccolo'**
  String get textSmall;

  /// No description provided for @textNormal.
  ///
  /// In it, this message translates to:
  /// **'Normale'**
  String get textNormal;

  /// No description provided for @textLarge.
  ///
  /// In it, this message translates to:
  /// **'Grande'**
  String get textLarge;

  /// No description provided for @settingsCompact.
  ///
  /// In it, this message translates to:
  /// **'Elenchi più stretti'**
  String get settingsCompact;

  /// No description provided for @settingsReducedMotion.
  ///
  /// In it, this message translates to:
  /// **'Animazioni ridotte'**
  String get settingsReducedMotion;

  /// No description provided for @settingsLanguage.
  ///
  /// In it, this message translates to:
  /// **'Lingua'**
  String get settingsLanguage;

  /// No description provided for @rescanNow.
  ///
  /// In it, this message translates to:
  /// **'Cerca nuovi brani'**
  String get rescanNow;

  /// No description provided for @coverCacheCleared.
  ///
  /// In it, this message translates to:
  /// **'Cache copertine svuotata'**
  String get coverCacheCleared;

  /// No description provided for @settingsOnline.
  ///
  /// In it, this message translates to:
  /// **'Online'**
  String get settingsOnline;

  /// No description provided for @settingsPageAppearance.
  ///
  /// In it, this message translates to:
  /// **'Aspetto'**
  String get settingsPageAppearance;

  /// No description provided for @settingsPagePlayback.
  ///
  /// In it, this message translates to:
  /// **'Riproduzione'**
  String get settingsPagePlayback;

  /// No description provided for @settingsPageLibrary.
  ///
  /// In it, this message translates to:
  /// **'Libreria'**
  String get settingsPageLibrary;

  /// No description provided for @settingsPageOnline.
  ///
  /// In it, this message translates to:
  /// **'Online e download'**
  String get settingsPageOnline;

  /// No description provided for @settingsPageNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete e dispositivi'**
  String get settingsPageNetwork;

  /// No description provided for @settingsPageBackup.
  ///
  /// In it, this message translates to:
  /// **'Backup'**
  String get settingsPageBackup;

  /// No description provided for @settingsPageAdvanced.
  ///
  /// In it, this message translates to:
  /// **'Informazioni e aiuto'**
  String get settingsPageAdvanced;

  /// No description provided for @summaryLibrary.
  ///
  /// In it, this message translates to:
  /// **'{folders, plural, =1{1 cartella} other{{folders} cartelle}}, {tracks, plural, =1{1 brano} other{{tracks} brani}}'**
  String summaryLibrary(int folders, int tracks);

  /// No description provided for @summaryTrusted.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 dispositivo} other{{count} dispositivi}}'**
  String summaryTrusted(int count);

  /// No description provided for @summaryNormalizeOn.
  ///
  /// In it, this message translates to:
  /// **'stesso volume'**
  String get summaryNormalizeOn;

  /// No description provided for @summaryBackup.
  ///
  /// In it, this message translates to:
  /// **'Esporta e ripristina la libreria'**
  String get summaryBackup;

  /// No description provided for @summaryCrossfade.
  ///
  /// In it, this message translates to:
  /// **'{seconds} s'**
  String summaryCrossfade(int seconds);

  /// No description provided for @openPlaybackSettings.
  ///
  /// In it, this message translates to:
  /// **'Apri Riproduzione'**
  String get openPlaybackSettings;

  /// No description provided for @autoEnrich.
  ///
  /// In it, this message translates to:
  /// **'Completa da solo i brani nuovi'**
  String get autoEnrich;

  /// No description provided for @autoEnrichHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca metadati e copertine online per i brani nuovi'**
  String get autoEnrichHint;

  /// No description provided for @autoLyrics.
  ///
  /// In it, this message translates to:
  /// **'Testi automatici'**
  String get autoLyrics;

  /// No description provided for @autoLyricsHint.
  ///
  /// In it, this message translates to:
  /// **'Scarica i testi da LRCLIB per i brani nuovi'**
  String get autoLyricsHint;

  /// No description provided for @appVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione {version}'**
  String appVersion(String version);

  /// No description provided for @licenses.
  ///
  /// In it, this message translates to:
  /// **'Licenze'**
  String get licenses;

  /// No description provided for @aboutLicenseGpl.
  ///
  /// In it, this message translates to:
  /// **'Licenza: GNU GPLv3'**
  String get aboutLicenseGpl;

  /// No description provided for @removeFromLibrary.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalla libreria'**
  String get removeFromLibrary;

  /// No description provided for @ignore.
  ///
  /// In it, this message translates to:
  /// **'Ignora'**
  String get ignore;

  /// No description provided for @retry.
  ///
  /// In it, this message translates to:
  /// **'Riprova'**
  String get retry;

  /// No description provided for @scanFailed.
  ///
  /// In it, this message translates to:
  /// **'Scansione non riuscita: {error}'**
  String scanFailed(String error);

  /// No description provided for @playbackError.
  ///
  /// In it, this message translates to:
  /// **'Impossibile riprodurre «{title}»: {reason}'**
  String playbackError(String reason, String title);

  /// No description provided for @reasonFileMissing.
  ///
  /// In it, this message translates to:
  /// **'file non trovato'**
  String get reasonFileMissing;

  /// No description provided for @reasonUnplayable.
  ///
  /// In it, this message translates to:
  /// **'file non riproducibile'**
  String get reasonUnplayable;

  /// No description provided for @reasonNotInLibrary.
  ///
  /// In it, this message translates to:
  /// **'brano non presente in libreria'**
  String get reasonNotInLibrary;

  /// No description provided for @reasonOnlineUnavailable.
  ///
  /// In it, this message translates to:
  /// **'brano online non disponibile'**
  String get reasonOnlineUnavailable;

  /// No description provided for @reasonEpisodeUnavailable.
  ///
  /// In it, this message translates to:
  /// **'episodio non disponibile, controlla la connessione'**
  String get reasonEpisodeUnavailable;

  /// No description provided for @reasonAgeRestricted.
  ///
  /// In it, this message translates to:
  /// **'vietato ai minori, nessuna traccia audio trovata'**
  String get reasonAgeRestricted;

  /// No description provided for @searchWeb.
  ///
  /// In it, this message translates to:
  /// **'Cerca info sul web'**
  String get searchWeb;

  /// No description provided for @enrichPreviewTitle.
  ///
  /// In it, this message translates to:
  /// **'Anteprima informazioni'**
  String get enrichPreviewTitle;

  /// No description provided for @apply.
  ///
  /// In it, this message translates to:
  /// **'Applica'**
  String get apply;

  /// No description provided for @nothingFound.
  ///
  /// In it, this message translates to:
  /// **'Nessuna informazione trovata'**
  String get nothingFound;

  /// No description provided for @userEditedLocked.
  ///
  /// In it, this message translates to:
  /// **'Modificato da te: non viene sovrascritto'**
  String get userEditedLocked;

  /// No description provided for @fieldCover.
  ///
  /// In it, this message translates to:
  /// **'Copertina'**
  String get fieldCover;

  /// No description provided for @fieldLyrics.
  ///
  /// In it, this message translates to:
  /// **'Testo'**
  String get fieldLyrics;

  /// No description provided for @fieldCuriosity.
  ///
  /// In it, this message translates to:
  /// **'Curiosità'**
  String get fieldCuriosity;

  /// No description provided for @enrichAlbum.
  ///
  /// In it, this message translates to:
  /// **'Arricchisci album'**
  String get enrichAlbum;

  /// No description provided for @enrichLibrary.
  ///
  /// In it, this message translates to:
  /// **'Completa i dati di tutti i brani'**
  String get enrichLibrary;

  /// No description provided for @enrichResult.
  ///
  /// In it, this message translates to:
  /// **'{updated} aggiornati, {notFound} non trovati'**
  String enrichResult(int notFound, int updated);

  /// No description provided for @enrichBusy.
  ///
  /// In it, this message translates to:
  /// **'Un arricchimento è già in corso'**
  String get enrichBusy;

  /// No description provided for @enrichNothingToDo.
  ///
  /// In it, this message translates to:
  /// **'Niente da arricchire: ai brani non manca nulla'**
  String get enrichNothingToDo;

  /// No description provided for @serviceUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Servizio non disponibile, riprova più tardi'**
  String get serviceUnavailable;

  /// No description provided for @lyrics.
  ///
  /// In it, this message translates to:
  /// **'Testo'**
  String get lyrics;

  /// No description provided for @searchLyrics.
  ///
  /// In it, this message translates to:
  /// **'Cerca testo'**
  String get searchLyrics;

  /// No description provided for @noLyrics.
  ///
  /// In it, this message translates to:
  /// **'Nessun testo disponibile'**
  String get noLyrics;

  /// No description provided for @lyricsNotFound.
  ///
  /// In it, this message translates to:
  /// **'Testo non trovato'**
  String get lyricsNotFound;

  /// No description provided for @copy.
  ///
  /// In it, this message translates to:
  /// **'Copia'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In it, this message translates to:
  /// **'Copiato'**
  String get copied;

  /// No description provided for @sourceWikipedia.
  ///
  /// In it, this message translates to:
  /// **'Fonte: Wikipedia (CC BY-SA)'**
  String get sourceWikipedia;

  /// No description provided for @youtube.
  ///
  /// In it, this message translates to:
  /// **'YouTube'**
  String get youtube;

  /// No description provided for @ytHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca o incolla un link'**
  String get ytHint;

  /// No description provided for @ytDownload.
  ///
  /// In it, this message translates to:
  /// **'Scarica'**
  String get ytDownload;

  /// No description provided for @listenAction.
  ///
  /// In it, this message translates to:
  /// **'Ascolta'**
  String get listenAction;

  /// No description provided for @ytAlreadyInLibrary.
  ///
  /// In it, this message translates to:
  /// **'Già in libreria'**
  String get ytAlreadyInLibrary;

  /// No description provided for @ytNoResults.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato'**
  String get ytNoResults;

  /// No description provided for @ytDownloading.
  ///
  /// In it, this message translates to:
  /// **'Download in corso'**
  String get ytDownloading;

  /// No description provided for @ytErrUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Video non disponibile (età/regione/privato)'**
  String get ytErrUnavailable;

  /// No description provided for @ytErrNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete non disponibile'**
  String get ytErrNetwork;

  /// No description provided for @ytErrChanged.
  ///
  /// In it, this message translates to:
  /// **'YouTube ha cambiato qualcosa: aggiorna l’app o il pacchetto'**
  String get ytErrChanged;

  /// No description provided for @ytNoFolder.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi prima una cartella musicale'**
  String get ytNoFolder;

  /// No description provided for @ytLegal.
  ///
  /// In it, this message translates to:
  /// **'Solo per uso personale. Rispetta i diritti d’autore e i termini di YouTube.'**
  String get ytLegal;

  /// No description provided for @useDefaultFolder.
  ///
  /// In it, this message translates to:
  /// **'Usa la cartella Musica del dispositivo'**
  String get useDefaultFolder;

  /// No description provided for @ytErrToolMissing.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp non trovato: installalo (pip install -U yt-dlp) e riprova'**
  String get ytErrToolMissing;

  /// No description provided for @ytErrRateLimited.
  ///
  /// In it, this message translates to:
  /// **'YouTube ha chiesto di rallentare: riprova tra qualche minuto'**
  String get ytErrRateLimited;

  /// No description provided for @playlistChangeCover.
  ///
  /// In it, this message translates to:
  /// **'Cambia copertina'**
  String get playlistChangeCover;

  /// No description provided for @playlistRemoveCover.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi copertina'**
  String get playlistRemoveCover;

  /// No description provided for @coverTooLarge.
  ///
  /// In it, this message translates to:
  /// **'Immagine troppo grande (max 4 MB)'**
  String get coverTooLarge;

  /// No description provided for @addSongs.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi brani'**
  String get addSongs;

  /// No description provided for @addNSongs.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi ({count})'**
  String addNSongs(int count);

  /// No description provided for @allSongsInPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani sono già nella playlist'**
  String get allSongsInPlaylist;

  /// No description provided for @shareTitle.
  ///
  /// In it, this message translates to:
  /// **'Collega a mano'**
  String get shareTitle;

  /// No description provided for @shareAll.
  ///
  /// In it, this message translates to:
  /// **'Tutta la libreria'**
  String get shareAll;

  /// No description provided for @sharePick.
  ///
  /// In it, this message translates to:
  /// **'Scegli brani'**
  String get sharePick;

  /// No description provided for @shareStart.
  ///
  /// In it, this message translates to:
  /// **'Avvia condivisione'**
  String get shareStart;

  /// No description provided for @shareStop.
  ///
  /// In it, this message translates to:
  /// **'Ferma'**
  String get shareStop;

  /// No description provided for @shareActive.
  ///
  /// In it, this message translates to:
  /// **'Condivisione attiva'**
  String get shareActive;

  /// No description provided for @shareAddress.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo'**
  String get shareAddress;

  /// No description provided for @sharePin.
  ///
  /// In it, this message translates to:
  /// **'PIN'**
  String get sharePin;

  /// No description provided for @shareConnect.
  ///
  /// In it, this message translates to:
  /// **'Connetti'**
  String get shareConnect;

  /// No description provided for @shareDownloadSelected.
  ///
  /// In it, this message translates to:
  /// **'Scarica selezionati ({count})'**
  String shareDownloadSelected(int count);

  /// No description provided for @shareProgress.
  ///
  /// In it, this message translates to:
  /// **'Brano {done} di {total}'**
  String shareProgress(int done, int total);

  /// No description provided for @shareDone.
  ///
  /// In it, this message translates to:
  /// **'{count} brani ricevuti'**
  String shareDone(int count);

  /// No description provided for @shareConnectedTo.
  ///
  /// In it, this message translates to:
  /// **'Connesso a {name}'**
  String shareConnectedTo(String name);

  /// No description provided for @shareErrUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Dispositivo non raggiungibile: controlla indirizzo e Wi-Fi'**
  String get shareErrUnreachable;

  /// No description provided for @shareErrPin.
  ///
  /// In it, this message translates to:
  /// **'PIN errato'**
  String get shareErrPin;

  /// No description provided for @shareErrBlocked.
  ///
  /// In it, this message translates to:
  /// **'Troppi tentativi: riprova tra un minuto'**
  String get shareErrBlocked;

  /// No description provided for @shareErrNotCodecore.
  ///
  /// In it, this message translates to:
  /// **'Non è un dispositivo FreeKmusic'**
  String get shareErrNotCodecore;

  /// No description provided for @shareErrFailed.
  ///
  /// In it, this message translates to:
  /// **'Trasferimento non riuscito. Controlla la connessione e riprova.'**
  String get shareErrFailed;

  /// No description provided for @shareNoNetwork.
  ///
  /// In it, this message translates to:
  /// **'Nessuna rete locale trovata'**
  String get shareNoNetwork;

  /// No description provided for @shareFirewall.
  ///
  /// In it, this message translates to:
  /// **'Windows può chiedere il permesso del firewall alla prima condivisione.'**
  String get shareFirewall;

  /// No description provided for @shareHint.
  ///
  /// In it, this message translates to:
  /// **'Avvia qui, poi scrivi indirizzo e PIN sull’altro dispositivo. Stesso Wi-Fi.'**
  String get shareHint;

  /// No description provided for @shareAction.
  ///
  /// In it, this message translates to:
  /// **'Condividi'**
  String get shareAction;

  /// No description provided for @shareCopied.
  ///
  /// In it, this message translates to:
  /// **'Testo copiato negli appunti'**
  String get shareCopied;

  /// No description provided for @sendToDeviceMenu.
  ///
  /// In it, this message translates to:
  /// **'Invia a un dispositivo'**
  String get sendToDeviceMenu;

  /// No description provided for @shareDeviceName.
  ///
  /// In it, this message translates to:
  /// **'Nome dispositivo'**
  String get shareDeviceName;

  /// No description provided for @sleepTimer.
  ///
  /// In it, this message translates to:
  /// **'Timer di spegnimento'**
  String get sleepTimer;

  /// No description provided for @sleepMinutes.
  ///
  /// In it, this message translates to:
  /// **'{count} minuti'**
  String sleepMinutes(int count);

  /// No description provided for @sleepEndOfTrack.
  ///
  /// In it, this message translates to:
  /// **'A fine brano'**
  String get sleepEndOfTrack;

  /// No description provided for @sleepCancel.
  ///
  /// In it, this message translates to:
  /// **'Annulla timer'**
  String get sleepCancel;

  /// No description provided for @pause.
  ///
  /// In it, this message translates to:
  /// **'Pausa'**
  String get pause;

  /// No description provided for @nextTrack.
  ///
  /// In it, this message translates to:
  /// **'Brano successivo'**
  String get nextTrack;

  /// No description provided for @previousTrack.
  ///
  /// In it, this message translates to:
  /// **'Brano precedente'**
  String get previousTrack;

  /// No description provided for @repeat.
  ///
  /// In it, this message translates to:
  /// **'Ripeti'**
  String get repeat;

  /// No description provided for @repeatModeOff.
  ///
  /// In it, this message translates to:
  /// **'Ripeti: spenta'**
  String get repeatModeOff;

  /// No description provided for @repeatModeAll.
  ///
  /// In it, this message translates to:
  /// **'Ripeti: tutto'**
  String get repeatModeAll;

  /// No description provided for @repeatModeOne.
  ///
  /// In it, this message translates to:
  /// **'Ripeti: brano'**
  String get repeatModeOne;

  /// No description provided for @back.
  ///
  /// In it, this message translates to:
  /// **'Indietro'**
  String get back;

  /// No description provided for @seekPosition.
  ///
  /// In it, this message translates to:
  /// **'Posizione nel brano'**
  String get seekPosition;

  /// No description provided for @normalizeVolume.
  ///
  /// In it, this message translates to:
  /// **'Stesso volume per tutti i brani'**
  String get normalizeVolume;

  /// No description provided for @normalizeVolumeHint.
  ///
  /// In it, this message translates to:
  /// **'Livella i brani registrati più forti'**
  String get normalizeVolumeHint;

  /// No description provided for @searchingDevices.
  ///
  /// In it, this message translates to:
  /// **'Ricerca di dispositivi sulla rete…'**
  String get searchingDevices;

  /// No description provided for @noDevicesHint.
  ///
  /// In it, this message translates to:
  /// **'Nessun dispositivo trovato. Sull’altro dispositivo apri l’app sulla stessa rete e attiva «Ricevi dalla rete locale».'**
  String get noDevicesHint;

  /// No description provided for @sendToDevice.
  ///
  /// In it, this message translates to:
  /// **'Invia a {name}'**
  String sendToDevice(String name);

  /// No description provided for @offerSent.
  ///
  /// In it, this message translates to:
  /// **'Richiesta inviata a {name}'**
  String offerSent(String name);

  /// No description provided for @offerChooseFirst.
  ///
  /// In it, this message translates to:
  /// **'Scegli prima i brani da inviare'**
  String get offerChooseFirst;

  /// No description provided for @sentRequests.
  ///
  /// In it, this message translates to:
  /// **'Richieste inviate'**
  String get sentRequests;

  /// No description provided for @receivedRequests.
  ///
  /// In it, this message translates to:
  /// **'Richieste ricevute'**
  String get receivedRequests;

  /// No description provided for @offerPending.
  ///
  /// In it, this message translates to:
  /// **'In attesa di risposta'**
  String get offerPending;

  /// No description provided for @offerAccepted.
  ///
  /// In it, this message translates to:
  /// **'Accettata'**
  String get offerAccepted;

  /// No description provided for @offerDeclined.
  ///
  /// In it, this message translates to:
  /// **'Rifiutata'**
  String get offerDeclined;

  /// No description provided for @offerCancelled.
  ///
  /// In it, this message translates to:
  /// **'Annullata'**
  String get offerCancelled;

  /// No description provided for @offerExpired.
  ///
  /// In it, this message translates to:
  /// **'Scaduta'**
  String get offerExpired;

  /// No description provided for @offerDone.
  ///
  /// In it, this message translates to:
  /// **'Completata'**
  String get offerDone;

  /// No description provided for @offerFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riuscita'**
  String get offerFailed;

  /// No description provided for @incomingTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} vuole inviarti dei brani'**
  String incomingTitle(String name);

  /// No description provided for @incomingBody.
  ///
  /// In it, this message translates to:
  /// **'{count} brani, {size} MB'**
  String incomingBody(int count, String size);

  /// No description provided for @accept.
  ///
  /// In it, this message translates to:
  /// **'Accetta'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In it, this message translates to:
  /// **'Rifiuta'**
  String get decline;

  /// No description provided for @receivingProgress.
  ///
  /// In it, this message translates to:
  /// **'Ricezione {done}/{total}'**
  String receivingProgress(int done, int total);

  /// No description provided for @receiveFromLan.
  ///
  /// In it, this message translates to:
  /// **'Ricevi dalla rete locale'**
  String get receiveFromLan;

  /// No description provided for @receiveFromLanHint.
  ///
  /// In it, this message translates to:
  /// **'Rende il dispositivo visibile e riceve richieste anche in background. Su Android mostra una notifica fissa con cui puoi disattivarlo'**
  String get receiveFromLanHint;

  /// No description provided for @receiveServiceTitle.
  ///
  /// In it, this message translates to:
  /// **'FreeKmusic è visibile sulla rete'**
  String get receiveServiceTitle;

  /// No description provided for @receiveServiceText.
  ///
  /// In it, this message translates to:
  /// **'Pronto a ricevere brani dai dispositivi vicini'**
  String get receiveServiceText;

  /// No description provided for @receiveServiceDisable.
  ///
  /// In it, this message translates to:
  /// **'Disattiva'**
  String get receiveServiceDisable;

  /// No description provided for @jamTitle.
  ///
  /// In it, this message translates to:
  /// **'Jam'**
  String get jamTitle;

  /// No description provided for @jamWaiting.
  ///
  /// In it, this message translates to:
  /// **'In attesa che {name} accetti…'**
  String jamWaiting(String name);

  /// No description provided for @jamDeclined.
  ///
  /// In it, this message translates to:
  /// **'{name} ha rifiutato la Jam'**
  String jamDeclined(String name);

  /// No description provided for @jamBusy.
  ///
  /// In it, this message translates to:
  /// **'{name} ha già una Jam in corso'**
  String jamBusy(String name);

  /// No description provided for @jamUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Dispositivo non raggiungibile'**
  String get jamUnreachable;

  /// No description provided for @jamIncomingTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} vuole avviare una Jam'**
  String jamIncomingTitle(String name);

  /// No description provided for @jamIncomingBody.
  ///
  /// In it, this message translates to:
  /// **'Ascoltate insieme da una coda condivisa.'**
  String get jamIncomingBody;

  /// No description provided for @jamQueue.
  ///
  /// In it, this message translates to:
  /// **'Coda condivisa'**
  String get jamQueue;

  /// No description provided for @jamModeHost.
  ///
  /// In it, this message translates to:
  /// **'Coda dell’host'**
  String get jamModeHost;

  /// No description provided for @jamModeTogether.
  ///
  /// In it, this message translates to:
  /// **'Coda insieme'**
  String get jamModeTogether;

  /// No description provided for @jamModeGuestHint.
  ///
  /// In it, this message translates to:
  /// **'La modalità della coda la sceglie l’host'**
  String get jamModeGuestHint;

  /// No description provided for @jamSuggested.
  ///
  /// In it, this message translates to:
  /// **'Suggerito'**
  String get jamSuggested;

  /// No description provided for @jamEmpty.
  ///
  /// In it, this message translates to:
  /// **'Metti in coda dalla libreria o dalla ricerca'**
  String get jamEmpty;

  /// No description provided for @jamOnlineFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile aggiungere «{title}» alla Jam'**
  String jamOnlineFailed(String title);

  /// No description provided for @jamAddedBy.
  ///
  /// In it, this message translates to:
  /// **'aggiunto da {name}'**
  String jamAddedBy(String name);

  /// No description provided for @jamJumpHere.
  ///
  /// In it, this message translates to:
  /// **'Salta qui'**
  String get jamJumpHere;

  /// No description provided for @jamYou.
  ///
  /// In it, this message translates to:
  /// **'te'**
  String get jamYou;

  /// No description provided for @jamGuest.
  ///
  /// In it, this message translates to:
  /// **'Ospite'**
  String get jamGuest;

  /// No description provided for @jamAddToJam.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi alla Jam'**
  String get jamAddToJam;

  /// No description provided for @jamAdded.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti alla Jam: {count}'**
  String jamAdded(int count);

  /// No description provided for @jamOutput.
  ///
  /// In it, this message translates to:
  /// **'Uscita audio'**
  String get jamOutput;

  /// No description provided for @jamOutputHere.
  ///
  /// In it, this message translates to:
  /// **'Questo dispositivo'**
  String get jamOutputHere;

  /// No description provided for @jamEnd.
  ///
  /// In it, this message translates to:
  /// **'Termina Jam'**
  String get jamEnd;

  /// No description provided for @jamLeave.
  ///
  /// In it, this message translates to:
  /// **'Esci dalla Jam'**
  String get jamLeave;

  /// No description provided for @jamEnded.
  ///
  /// In it, this message translates to:
  /// **'La Jam è terminata'**
  String get jamEnded;

  /// No description provided for @jamLost.
  ///
  /// In it, this message translates to:
  /// **'Connessione persa'**
  String get jamLost;

  /// No description provided for @jamNothingPlaying.
  ///
  /// In it, this message translates to:
  /// **'Niente in riproduzione'**
  String get jamNothingPlaying;

  /// No description provided for @jamUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Non disponibile'**
  String get jamUnavailable;

  /// No description provided for @jamPlaying.
  ///
  /// In it, this message translates to:
  /// **'La Jam è attiva'**
  String get jamPlaying;

  /// No description provided for @jamOpen.
  ///
  /// In it, this message translates to:
  /// **'Apri la Jam'**
  String get jamOpen;

  /// No description provided for @jamSynced.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzato, scarto {ms} ms'**
  String jamSynced(int ms);

  /// No description provided for @jamSyncing.
  ///
  /// In it, this message translates to:
  /// **'Allineo il suono…'**
  String get jamSyncing;

  /// No description provided for @renamePlaylist.
  ///
  /// In it, this message translates to:
  /// **'Rinomina playlist'**
  String get renamePlaylist;

  /// No description provided for @confirmRemoveFolderTitle.
  ///
  /// In it, this message translates to:
  /// **'Rimuovere la cartella?'**
  String get confirmRemoveFolderTitle;

  /// No description provided for @confirmClearCoversTitle.
  ///
  /// In it, this message translates to:
  /// **'Svuotare la cache delle copertine?'**
  String get confirmClearCoversTitle;

  /// No description provided for @confirmClearCoversBody.
  ///
  /// In it, this message translates to:
  /// **'Le copertine verranno ricreate alla prossima scansione.'**
  String get confirmClearCoversBody;

  /// No description provided for @confirmRestoreTitle.
  ///
  /// In it, this message translates to:
  /// **'Ripristinare dai tag del file?'**
  String get confirmRestoreTitle;

  /// No description provided for @confirmRestoreBody.
  ///
  /// In it, this message translates to:
  /// **'Le tue modifiche a questo brano verranno sostituite con i dati del file.'**
  String get confirmRestoreBody;

  /// No description provided for @removedFromPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Rimosso dalla playlist'**
  String get removedFromPlaylist;

  /// No description provided for @removedFromQueue.
  ///
  /// In it, this message translates to:
  /// **'Rimosso dalla coda'**
  String get removedFromQueue;

  /// No description provided for @ytSearchPrompt.
  ///
  /// In it, this message translates to:
  /// **'Cerca un brano o incolla un link'**
  String get ytSearchPrompt;

  /// No description provided for @loadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a caricare i dati. Riprova.'**
  String get loadFailed;

  /// Label of Play on an artist page while the song list loads or the queue starts
  ///
  /// In it, this message translates to:
  /// **'Carico i brani…'**
  String get artistLoadingSongs;

  /// Notice on an artist page when the top songs could not be read: only downloaded songs play
  ///
  /// In it, this message translates to:
  /// **'Top non disponibile'**
  String get artistTopMissing;

  /// No description provided for @navHome.
  ///
  /// In it, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca'**
  String get navSearch;

  /// No description provided for @devicesTitle.
  ///
  /// In it, this message translates to:
  /// **'Dispositivi'**
  String get devicesTitle;

  /// No description provided for @devicesJamActive.
  ///
  /// In it, this message translates to:
  /// **'Jam attiva'**
  String get devicesJamActive;

  /// No description provided for @jamPeople.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Jam, 1 persona} other{Jam, {n} persone}}'**
  String jamPeople(int n);

  /// No description provided for @devicesVisibleTitle.
  ///
  /// In it, this message translates to:
  /// **'Ricevi dalla rete locale'**
  String get devicesVisibleTitle;

  /// No description provided for @devicesVisibleHint.
  ///
  /// In it, this message translates to:
  /// **'Per ricevere brani o fare una Jam, gli altri dispositivi devono poterti vedere sulla rete.'**
  String get devicesVisibleHint;

  /// No description provided for @devicesJamShort.
  ///
  /// In it, this message translates to:
  /// **'Jam'**
  String get devicesJamShort;

  /// No description provided for @devicesSendShort.
  ///
  /// In it, this message translates to:
  /// **'Invia'**
  String get devicesSendShort;

  /// No description provided for @devicesMore.
  ///
  /// In it, this message translates to:
  /// **'IP, PIN e ricezione'**
  String get devicesMore;

  /// No description provided for @jamParticipantsCount.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 persona} other{{n} persone}}'**
  String jamParticipantsCount(int n);

  /// No description provided for @playingFrom.
  ///
  /// In it, this message translates to:
  /// **'In riproduzione da'**
  String get playingFrom;

  /// No description provided for @playContextSearch.
  ///
  /// In it, this message translates to:
  /// **'Ricerca'**
  String get playContextSearch;

  /// No description provided for @allTracks.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani'**
  String get allTracks;

  /// No description provided for @trackInfo.
  ///
  /// In it, this message translates to:
  /// **'Dettagli'**
  String get trackInfo;

  /// No description provided for @searchCuriosity.
  ///
  /// In it, this message translates to:
  /// **'Cerca curiosità'**
  String get searchCuriosity;

  /// No description provided for @copyLink.
  ///
  /// In it, this message translates to:
  /// **'Copia link'**
  String get copyLink;

  /// No description provided for @moreActions.
  ///
  /// In it, this message translates to:
  /// **'Altre azioni'**
  String get moreActions;

  /// No description provided for @sleepChipEnd.
  ///
  /// In it, this message translates to:
  /// **'fine brano'**
  String get sleepChipEnd;

  /// No description provided for @yourLibrary.
  ///
  /// In it, this message translates to:
  /// **'La tua libreria'**
  String get yourLibrary;

  /// No description provided for @playlistCountLabel.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Playlist di 1 brano} other{Playlist di {n} brani}}'**
  String playlistCountLabel(int n);

  /// No description provided for @sortRecent.
  ///
  /// In it, this message translates to:
  /// **'Ascoltati di recente'**
  String get sortRecent;

  /// No description provided for @sortAddedRecently.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti di recente'**
  String get sortAddedRecently;

  /// No description provided for @sortTitleAToZ.
  ///
  /// In it, this message translates to:
  /// **'Titolo A–Z'**
  String get sortTitleAToZ;

  /// No description provided for @sortMostPlayed.
  ///
  /// In it, this message translates to:
  /// **'Più ascoltati'**
  String get sortMostPlayed;

  /// No description provided for @sortTrackCount.
  ///
  /// In it, this message translates to:
  /// **'Numero di brani'**
  String get sortTrackCount;

  /// No description provided for @sortAscending.
  ///
  /// In it, this message translates to:
  /// **'Crescente'**
  String get sortAscending;

  /// No description provided for @sortDescending.
  ///
  /// In it, this message translates to:
  /// **'Decrescente'**
  String get sortDescending;

  /// No description provided for @viewAsGrid.
  ///
  /// In it, this message translates to:
  /// **'Mostra come griglia'**
  String get viewAsGrid;

  /// No description provided for @viewAsList.
  ///
  /// In it, this message translates to:
  /// **'Mostra come elenco'**
  String get viewAsList;

  /// No description provided for @kindAlbum.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get kindAlbum;

  /// No description provided for @kindArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista'**
  String get kindArtist;

  /// No description provided for @kindPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Playlist'**
  String get kindPlaylist;

  /// No description provided for @discN.
  ///
  /// In it, this message translates to:
  /// **'Disco {n}'**
  String discN(int n);

  /// No description provided for @durationMinutes.
  ///
  /// In it, this message translates to:
  /// **'{n} min'**
  String durationMinutes(int n);

  /// No description provided for @tracksAndDuration.
  ///
  /// In it, this message translates to:
  /// **'{tracks}, {duration}'**
  String tracksAndDuration(String tracks, String duration);

  /// No description provided for @mostPlayed.
  ///
  /// In it, this message translates to:
  /// **'Più ascoltati'**
  String get mostPlayed;

  /// No description provided for @albumsSection.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get albumsSection;

  /// No description provided for @editOrder.
  ///
  /// In it, this message translates to:
  /// **'Modifica ordine'**
  String get editOrder;

  /// No description provided for @finishEditing.
  ///
  /// In it, this message translates to:
  /// **'Fine'**
  String get finishEditing;

  /// No description provided for @removeFromPlaylistAction.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalla playlist'**
  String get removeFromPlaylistAction;

  /// No description provided for @noTracksInPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Questa playlist è vuota'**
  String get noTracksInPlaylist;

  /// No description provided for @greetingMorning.
  ///
  /// In it, this message translates to:
  /// **'Buongiorno'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In it, this message translates to:
  /// **'Buon pomeriggio'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In it, this message translates to:
  /// **'Buonasera'**
  String get greetingEvening;

  /// No description provided for @resumeAreaTrack.
  ///
  /// In it, this message translates to:
  /// **'Brano'**
  String get resumeAreaTrack;

  /// No description provided for @homeResume.
  ///
  /// In it, this message translates to:
  /// **'Riprendi'**
  String get homeResume;

  /// No description provided for @homeTopTracks.
  ///
  /// In it, this message translates to:
  /// **'I più ascoltati'**
  String get homeTopTracks;

  /// No description provided for @homeRediscover.
  ///
  /// In it, this message translates to:
  /// **'Da riscoprire'**
  String get homeRediscover;

  /// No description provided for @homeShuffleAll.
  ///
  /// In it, this message translates to:
  /// **'Casuale su tutto'**
  String get homeShuffleAll;

  /// No description provided for @homeShuffleAllSub.
  ///
  /// In it, this message translates to:
  /// **'{tracks}, {hours}'**
  String homeShuffleAllSub(String tracks, String hours);

  /// No description provided for @hoursCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{meno di un’ora} one{1 ora} other{{count} ore}}'**
  String hoursCount(int count);

  /// No description provided for @homeAddedLately.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti da poco'**
  String get homeAddedLately;

  /// No description provided for @homeResumeQueue.
  ///
  /// In it, this message translates to:
  /// **'Brano {n} di {m}'**
  String homeResumeQueue(int n, int m);

  /// No description provided for @homeResumeQueueFrom.
  ///
  /// In it, this message translates to:
  /// **'{source}: brano {n} di {m}'**
  String homeResumeQueueFrom(String source, int n, int m);

  /// No description provided for @homeEpisodeLeft.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{manca 1 min} other{mancano {count} min}}'**
  String homeEpisodeLeft(int count);

  /// No description provided for @homeFanOpen.
  ///
  /// In it, this message translates to:
  /// **'Mostra i brani aggiunti da poco'**
  String get homeFanOpen;

  /// No description provided for @showAll.
  ///
  /// In it, this message translates to:
  /// **'Tutti'**
  String get showAll;

  /// No description provided for @recentSearches.
  ///
  /// In it, this message translates to:
  /// **'Ricerche recenti'**
  String get recentSearches;

  /// No description provided for @genresTitle.
  ///
  /// In it, this message translates to:
  /// **'Generi'**
  String get genresTitle;

  /// No description provided for @gotIt.
  ///
  /// In it, this message translates to:
  /// **'Ho capito'**
  String get gotIt;

  /// No description provided for @searchEmptyLibrary.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato in libreria'**
  String get searchEmptyLibrary;

  /// No description provided for @ytInfoTooltip.
  ///
  /// In it, this message translates to:
  /// **'Informazioni sull’uso'**
  String get ytInfoTooltip;

  /// No description provided for @removeRecentSearch.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi «{query}» dalle ricerche recenti'**
  String removeRecentSearch(String query);

  /// No description provided for @groupGoTo.
  ///
  /// In it, this message translates to:
  /// **'Vai a'**
  String get groupGoTo;

  /// No description provided for @goToAlbum.
  ///
  /// In it, this message translates to:
  /// **'Vai all’album'**
  String get goToAlbum;

  /// No description provided for @goToArtist.
  ///
  /// In it, this message translates to:
  /// **'Vai all’artista'**
  String get goToArtist;

  /// No description provided for @groupQueue.
  ///
  /// In it, this message translates to:
  /// **'Coda'**
  String get groupQueue;

  /// No description provided for @groupCollection.
  ///
  /// In it, this message translates to:
  /// **'Raccolta'**
  String get groupCollection;

  /// No description provided for @groupEdit.
  ///
  /// In it, this message translates to:
  /// **'Modifica'**
  String get groupEdit;

  /// No description provided for @groupOther.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get groupOther;

  /// No description provided for @queueNowPlaying.
  ///
  /// In it, this message translates to:
  /// **'In riproduzione'**
  String get queueNowPlaying;

  /// No description provided for @queueNext.
  ///
  /// In it, this message translates to:
  /// **'Prossimi'**
  String get queueNext;

  /// No description provided for @queueClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota'**
  String get queueClear;

  /// No description provided for @queueCleared.
  ///
  /// In it, this message translates to:
  /// **'Coda svuotata'**
  String get queueCleared;

  /// No description provided for @jamHostTag.
  ///
  /// In it, this message translates to:
  /// **'host'**
  String get jamHostTag;

  /// No description provided for @jamSeekInvalid.
  ///
  /// In it, this message translates to:
  /// **'Posizione non valida per questo brano'**
  String get jamSeekInvalid;

  /// No description provided for @jamEndConfirmTitle.
  ///
  /// In it, this message translates to:
  /// **'Terminare la Jam per tutti?'**
  String get jamEndConfirmTitle;

  /// No description provided for @jamEndConfirmBody.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, =0{La coda condivisa verrà chiusa.} one{L’ospite verrà disconnesso e la coda condivisa verrà chiusa.} other{I {n} ospiti verranno disconnessi e la coda condivisa verrà chiusa.}}'**
  String jamEndConfirmBody(int n);

  /// No description provided for @jamEndConfirmAction.
  ///
  /// In it, this message translates to:
  /// **'Termina'**
  String get jamEndConfirmAction;

  /// No description provided for @jamParticipantsLabel.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 partecipante: {names}} other{{n} partecipanti: {names}}}'**
  String jamParticipantsLabel(int n, String names);

  /// No description provided for @jamWaitingEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna Jam in corso'**
  String get jamWaitingEmpty;

  /// No description provided for @activityTitle.
  ///
  /// In it, this message translates to:
  /// **'Attività'**
  String get activityTitle;

  /// No description provided for @activityScan.
  ///
  /// In it, this message translates to:
  /// **'Scansione: {done} di {total}'**
  String activityScan(int done, int total);

  /// No description provided for @activityScanIdle.
  ///
  /// In it, this message translates to:
  /// **'Scansione in corso'**
  String get activityScanIdle;

  /// No description provided for @activityEnrich.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento: {done} di {total}'**
  String activityEnrich(int done, int total);

  /// No description provided for @activityDownload.
  ///
  /// In it, this message translates to:
  /// **'Download, {title}'**
  String activityDownload(String title);

  /// No description provided for @activityTransfer.
  ///
  /// In it, this message translates to:
  /// **'Invio a {name}, {n} brani'**
  String activityTransfer(String name, int n);

  /// No description provided for @activityNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuna attività'**
  String get activityNone;

  /// No description provided for @importPhaseSearching.
  ///
  /// In it, this message translates to:
  /// **'In ricerca…'**
  String get importPhaseSearching;

  /// No description provided for @importPhaseDownloading.
  ///
  /// In it, this message translates to:
  /// **'Download {percent} %'**
  String importPhaseDownloading(int percent);

  /// No description provided for @importPhaseRetry.
  ///
  /// In it, this message translates to:
  /// **'Nuovo tentativo a breve'**
  String get importPhaseRetry;

  /// No description provided for @importPhaseEnriching.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento…'**
  String get importPhaseEnriching;

  /// No description provided for @importPhaseDownloadStart.
  ///
  /// In it, this message translates to:
  /// **'Download…'**
  String get importPhaseDownloadStart;

  /// No description provided for @importFilterAll.
  ///
  /// In it, this message translates to:
  /// **'Tutti'**
  String get importFilterAll;

  /// No description provided for @importFilterActive.
  ///
  /// In it, this message translates to:
  /// **'In corso'**
  String get importFilterActive;

  /// No description provided for @importFilterProblems.
  ///
  /// In it, this message translates to:
  /// **'Da sistemare'**
  String get importFilterProblems;

  /// No description provided for @importFilterDone.
  ///
  /// In it, this message translates to:
  /// **'Fatti'**
  String get importFilterDone;

  /// No description provided for @importRowsNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano qui'**
  String get importRowsNone;

  /// No description provided for @activityLog.
  ///
  /// In it, this message translates to:
  /// **'Registro'**
  String get activityLog;

  /// No description provided for @activityLogCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Vuoto} one{1 voce} other{{count} voci}}'**
  String activityLogCount(int count);

  /// No description provided for @activityLogEmpty.
  ///
  /// In it, this message translates to:
  /// **'Ancora niente da mostrare'**
  String get activityLogEmpty;

  /// No description provided for @logImport.
  ///
  /// In it, this message translates to:
  /// **'Importazione «{name}»'**
  String logImport(String name);

  /// No description provided for @importNotificationText.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total}'**
  String importNotificationText(int done, int total);

  /// No description provided for @importWaitRateLimited.
  ///
  /// In it, this message translates to:
  /// **'YouTube chiede una pausa: riprendo alle {time}'**
  String importWaitRateLimited(String time);

  /// No description provided for @importWaitNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete assente: riprovo alle {time}'**
  String importWaitNetwork(String time);

  /// No description provided for @importPausedTitle.
  ///
  /// In it, this message translates to:
  /// **'Importazione «{name}» in pausa'**
  String importPausedTitle(String name);

  /// No description provided for @downloadsNotificationTitle.
  ///
  /// In it, this message translates to:
  /// **'Download in corso'**
  String get downloadsNotificationTitle;

  /// No description provided for @downloadsNotificationText.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 brano} other{{count} brani}}'**
  String downloadsNotificationText(int count);

  /// No description provided for @activityRunning.
  ///
  /// In it, this message translates to:
  /// **'{n} attività in corso'**
  String activityRunning(int n);

  /// No description provided for @removeAll.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi tutti'**
  String get removeAll;

  /// No description provided for @csvImportMenu.
  ///
  /// In it, this message translates to:
  /// **'Importa da Exportify (CSV)'**
  String get csvImportMenu;

  /// No description provided for @csvImportIntroTitle.
  ///
  /// In it, this message translates to:
  /// **'Importa una playlist'**
  String get csvImportIntroTitle;

  /// No description provided for @csvImportStep2.
  ///
  /// In it, this message translates to:
  /// **'Tocca «Get Started» e accedi con il tuo account Spotify.'**
  String get csvImportStep2;

  /// No description provided for @csvImportNote.
  ///
  /// In it, this message translates to:
  /// **'FreeKmusic cerca i brani nella tua libreria e scarica gli altri da YouTube Music.'**
  String get csvImportNote;

  /// No description provided for @csvImportNoteOffline.
  ///
  /// In it, this message translates to:
  /// **'Verranno collegati solo i brani già presenti nella tua libreria.'**
  String get csvImportNoteOffline;

  /// No description provided for @csvImportCopy.
  ///
  /// In it, this message translates to:
  /// **'Copia indirizzo'**
  String get csvImportCopy;

  /// No description provided for @csvImportCopied.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo copiato'**
  String get csvImportCopied;

  /// No description provided for @csvImportPick.
  ///
  /// In it, this message translates to:
  /// **'Scegli file'**
  String get csvImportPick;

  /// No description provided for @csvImportNotExportify.
  ///
  /// In it, this message translates to:
  /// **'Formato non riconosciuto. Scegli un CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) o una playlist M3U/M3U8/XSPF.'**
  String get csvImportNotExportify;

  /// No description provided for @csvImportReadFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile leggere il file.'**
  String get csvImportReadFailed;

  /// No description provided for @csvImportPreviewTitle.
  ///
  /// In it, this message translates to:
  /// **'Importa playlist'**
  String get csvImportPreviewTitle;

  /// No description provided for @csvImportName.
  ///
  /// In it, this message translates to:
  /// **'Nome della playlist'**
  String get csvImportName;

  /// No description provided for @csvImportSummary.
  ///
  /// In it, this message translates to:
  /// **'{total} brani, {known} già in libreria, {todo} da scaricare'**
  String csvImportSummary(int total, int known, int todo);

  /// No description provided for @csvImportSkipped.
  ///
  /// In it, this message translates to:
  /// **'{n} righe ignorate (podcast o file locali)'**
  String csvImportSkipped(int n);

  /// No description provided for @csvImportEstimate.
  ///
  /// In it, this message translates to:
  /// **'Tempo stimato: circa {minutes} min'**
  String csvImportEstimate(int minutes);

  /// No description provided for @csvImportExists.
  ///
  /// In it, this message translates to:
  /// **'Esiste già una playlist con questo nome'**
  String get csvImportExists;

  /// No description provided for @csvImportUpdate.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna quella esistente (aggiunge solo i brani nuovi)'**
  String get csvImportUpdate;

  /// No description provided for @csvImportNew.
  ///
  /// In it, this message translates to:
  /// **'Crea una nuova playlist'**
  String get csvImportNew;

  /// No description provided for @csvImportGo.
  ///
  /// In it, this message translates to:
  /// **'Importa'**
  String get csvImportGo;

  /// No description provided for @csvImportStarted.
  ///
  /// In it, this message translates to:
  /// **'Importazione avviata: la segui in Attività'**
  String get csvImportStarted;

  /// No description provided for @activityImport.
  ///
  /// In it, this message translates to:
  /// **'Importazione «{name}»: {done} di {total}'**
  String activityImport(String name, int done, int total);

  /// No description provided for @activityImportPaused.
  ///
  /// In it, this message translates to:
  /// **'Importazione «{name}»: in pausa, {done} di {total}'**
  String activityImportPaused(String name, int done, int total);

  /// No description provided for @csvImportBanner.
  ///
  /// In it, this message translates to:
  /// **'Importazione: {done} di {total}, {review} da verificare, {missing, plural, one{1 non trovato} other{{missing} non trovati}}'**
  String csvImportBanner(int done, int total, int review, int missing);

  /// No description provided for @csvImportBannerPaused.
  ///
  /// In it, this message translates to:
  /// **'Importazione in pausa: {done} di {total}, {review} da verificare, {missing, plural, one{1 non trovato} other{{missing} non trovati}}'**
  String csvImportBannerPaused(int done, int total, int review, int missing);

  /// No description provided for @csvImportReview.
  ///
  /// In it, this message translates to:
  /// **'Rivedi'**
  String get csvImportReview;

  /// No description provided for @csvImportResume.
  ///
  /// In it, this message translates to:
  /// **'Riprendi'**
  String get csvImportResume;

  /// No description provided for @csvImportPause.
  ///
  /// In it, this message translates to:
  /// **'Pausa'**
  String get csvImportPause;

  /// No description provided for @csvImportCancelTitle.
  ///
  /// In it, this message translates to:
  /// **'Annullare l’importazione?'**
  String get csvImportCancelTitle;

  /// No description provided for @csvImportCancelBody.
  ///
  /// In it, this message translates to:
  /// **'I brani già scaricati restano nella playlist.'**
  String get csvImportCancelBody;

  /// No description provided for @csvImportDone.
  ///
  /// In it, this message translates to:
  /// **'Importazione completata: {added, plural, one{1 aggiunto} other{{added} aggiunti}}, {review} da verificare, {missing, plural, one{1 non trovato} other{{missing} non trovati}}'**
  String csvImportDone(int added, int review, int missing);

  /// No description provided for @csvImportFailing.
  ///
  /// In it, this message translates to:
  /// **'Troppi errori di fila: importazione in pausa'**
  String get csvImportFailing;

  /// No description provided for @csvImportReviewTitle.
  ///
  /// In it, this message translates to:
  /// **'Da sistemare'**
  String get csvImportReviewTitle;

  /// No description provided for @csvImportRetryAll.
  ///
  /// In it, this message translates to:
  /// **'Riprova tutti'**
  String get csvImportRetryAll;

  /// No description provided for @csvImportSkip.
  ///
  /// In it, this message translates to:
  /// **'Salta'**
  String get csvImportSkip;

  /// No description provided for @csvImportManual.
  ///
  /// In it, this message translates to:
  /// **'Cerca a mano'**
  String get csvImportManual;

  /// No description provided for @csvImportNothing.
  ///
  /// In it, this message translates to:
  /// **'Niente da rivedere.'**
  String get csvImportNothing;

  /// No description provided for @csvImportDownload.
  ///
  /// In it, this message translates to:
  /// **'Scarica'**
  String get csvImportDownload;

  /// No description provided for @csvImportCancelGo.
  ///
  /// In it, this message translates to:
  /// **'Annulla importazione'**
  String get csvImportCancelGo;

  /// No description provided for @exportLog.
  ///
  /// In it, this message translates to:
  /// **'Esporta diagnostica'**
  String get exportLog;

  /// No description provided for @exportLogHint.
  ///
  /// In it, this message translates to:
  /// **'File di testo senza percorsi personali, indirizzi di rete né PIN'**
  String get exportLogHint;

  /// No description provided for @exportLogDebugOnly.
  ///
  /// In it, this message translates to:
  /// **'Disponibile solo nella versione installata (in debug il File di diagnostica non viene scritto)'**
  String get exportLogDebugOnly;

  /// No description provided for @exportLogNone.
  ///
  /// In it, this message translates to:
  /// **'Non c’è ancora nessuna diagnostica da esportare'**
  String get exportLogNone;

  /// No description provided for @exportLogSaved.
  ///
  /// In it, this message translates to:
  /// **'Diagnostica salvata'**
  String get exportLogSaved;

  /// No description provided for @exportLogFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile salvare la diagnostica'**
  String get exportLogFailed;

  /// No description provided for @exportPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Esporta…'**
  String get exportPlaylist;

  /// No description provided for @exportPlaylistTitle.
  ///
  /// In it, this message translates to:
  /// **'Esporta playlist'**
  String get exportPlaylistTitle;

  /// No description provided for @exportRelativePaths.
  ///
  /// In it, this message translates to:
  /// **'Percorsi relativi'**
  String get exportRelativePaths;

  /// No description provided for @exportRelativeHint.
  ///
  /// In it, this message translates to:
  /// **'Rispetto alla cartella comune dei brani: salva il file lì'**
  String get exportRelativeHint;

  /// No description provided for @exportAction.
  ///
  /// In it, this message translates to:
  /// **'Esporta'**
  String get exportAction;

  /// No description provided for @exportSaved.
  ///
  /// In it, this message translates to:
  /// **'Playlist esportata'**
  String get exportSaved;

  /// No description provided for @exportEmpty.
  ///
  /// In it, this message translates to:
  /// **'La playlist è vuota'**
  String get exportEmpty;

  /// No description provided for @exportFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile esportare la playlist. Riprova.'**
  String get exportFailed;

  /// No description provided for @ytErrToolOutdated.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp è troppo vecchio: aggiornalo (Impostazioni, Online e download, Download da YouTube, Aggiorna) e riprova'**
  String get ytErrToolOutdated;

  /// No description provided for @ytDlpOutdatedBanner.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp {version} è troppo vecchio: i download potrebbero non funzionare'**
  String ytDlpOutdatedBanner(String version);

  /// No description provided for @ytDlpVersion.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp {version}'**
  String ytDlpVersion(String version);

  /// No description provided for @ytDlpUnknownVersion.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp non trovato'**
  String get ytDlpUnknownVersion;

  /// No description provided for @ytDlpUpdate.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna'**
  String get ytDlpUpdate;

  /// No description provided for @ytDlpUpdating.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento… {percent}%'**
  String ytDlpUpdating(int percent);

  /// No description provided for @ytDlpUpdated.
  ///
  /// In it, this message translates to:
  /// **'Aggiornato alla versione {version}'**
  String ytDlpUpdated(String version);

  /// No description provided for @ytDlpTooOld.
  ///
  /// In it, this message translates to:
  /// **'Troppo vecchio: tocca Aggiorna'**
  String get ytDlpTooOld;

  /// No description provided for @ytDlpUpdateErrNetwork.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento non riuscito: rete non raggiungibile'**
  String get ytDlpUpdateErrNetwork;

  /// No description provided for @ytDlpUpdateErrHash.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento annullato: il file scaricato non ha superato il controllo di integrità'**
  String get ytDlpUpdateErrHash;

  /// No description provided for @ytDlpUpdateErrOther.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento non riuscito (dettagli nel File di diagnostica)'**
  String get ytDlpUpdateErrOther;

  /// No description provided for @downloadParallel.
  ///
  /// In it, this message translates to:
  /// **'Download contemporanei'**
  String get downloadParallel;

  /// No description provided for @downloadParallelHint.
  ///
  /// In it, this message translates to:
  /// **'Più insieme è più veloce, ma YouTube può chiedere di rallentare'**
  String get downloadParallelHint;

  /// No description provided for @downloadRateLimit.
  ///
  /// In it, this message translates to:
  /// **'Limite di velocità'**
  String get downloadRateLimit;

  /// No description provided for @downloadRateNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuno'**
  String get downloadRateNone;

  /// No description provided for @downloadRateKb.
  ///
  /// In it, this message translates to:
  /// **'{kb} KB/s'**
  String downloadRateKb(int kb);

  /// No description provided for @downloadRateMb.
  ///
  /// In it, this message translates to:
  /// **'{mb} MB/s'**
  String downloadRateMb(int mb);

  /// No description provided for @searchCacheClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota cache ricerche'**
  String get searchCacheClear;

  /// No description provided for @searchCacheCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Vuota} one{1 ricerca salvata} other{{count} ricerche salvate}}'**
  String searchCacheCount(int count);

  /// No description provided for @searchCacheCleared.
  ///
  /// In it, this message translates to:
  /// **'Cache svuotata'**
  String get searchCacheCleared;

  /// No description provided for @csvImportLengthOff.
  ///
  /// In it, this message translates to:
  /// **'Durata diversa: {found} invece di {wanted}'**
  String csvImportLengthOff(String found, String wanted);

  /// No description provided for @csvImportKeep.
  ///
  /// In it, this message translates to:
  /// **'Tieni questo'**
  String get csvImportKeep;

  /// No description provided for @csvImportTooBig.
  ///
  /// In it, this message translates to:
  /// **'Il file è troppo grande per essere una playlist (massimo 5 MB e 10.000 brani)'**
  String get csvImportTooBig;

  /// No description provided for @csvImportPlanned.
  ///
  /// In it, this message translates to:
  /// **'Abbinamenti pronti: controllali e scarica'**
  String get csvImportPlanned;

  /// No description provided for @csvImportLinkOnly.
  ///
  /// In it, this message translates to:
  /// **'Solo collega (nessun download)'**
  String get csvImportLinkOnly;

  /// No description provided for @csvImportLinkOnlyHint.
  ///
  /// In it, this message translates to:
  /// **'Crea la playlist con quello che hai già e basta'**
  String get csvImportLinkOnlyHint;

  /// No description provided for @csvImportPlanFirst.
  ///
  /// In it, this message translates to:
  /// **'Rivedi prima di scaricare'**
  String get csvImportPlanFirst;

  /// No description provided for @csvImportPlanFirstHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca tutto, poi scegli cosa scaricare'**
  String get csvImportPlanFirstHint;

  /// No description provided for @csvImportPlanTitle.
  ///
  /// In it, this message translates to:
  /// **'Abbinamenti'**
  String get csvImportPlanTitle;

  /// No description provided for @csvImportPlanGo.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Scarica 1 brano} other{Scarica {n} brani}}'**
  String csvImportPlanGo(int n);

  /// No description provided for @csvImportPlanKnown.
  ///
  /// In it, this message translates to:
  /// **'già scaricato'**
  String get csvImportPlanKnown;

  /// No description provided for @csvImportPlanEmpty.
  ///
  /// In it, this message translates to:
  /// **'Niente da scaricare'**
  String get csvImportPlanEmpty;

  /// No description provided for @csvImportBannerPlanned.
  ///
  /// In it, this message translates to:
  /// **'Abbinamenti pronti: {n, plural, one{1 brano da scaricare} other{{n} brani da scaricare}}'**
  String csvImportBannerPlanned(int n);

  /// No description provided for @settingsAdvanced.
  ///
  /// In it, this message translates to:
  /// **'Avanzate'**
  String get settingsAdvanced;

  /// No description provided for @importSureThreshold.
  ///
  /// In it, this message translates to:
  /// **'Importazione: quando fidarsi senza chiedere'**
  String get importSureThreshold;

  /// No description provided for @importSureThresholdHint.
  ///
  /// In it, this message translates to:
  /// **'Sopra questo punteggio un brano dell’importazione si scarica senza chiedere'**
  String get importSureThresholdHint;

  /// No description provided for @importReviewThreshold.
  ///
  /// In it, this message translates to:
  /// **'Importazione: quando chiedere conferma'**
  String get importReviewThreshold;

  /// No description provided for @importReviewThresholdHint.
  ///
  /// In it, this message translates to:
  /// **'Tra questo punteggio e quello sicuro il brano finisce in «Da verificare»; sotto, in «Non trovati»'**
  String get importReviewThresholdHint;

  /// No description provided for @importThresholdsReset.
  ///
  /// In it, this message translates to:
  /// **'Valori predefiniti dell’importazione'**
  String get importThresholdsReset;

  /// No description provided for @csvImportEstimateHours.
  ///
  /// In it, this message translates to:
  /// **'Tempo stimato: circa {hours} h {minutes} min'**
  String csvImportEstimateHours(int hours, int minutes);

  /// No description provided for @csvImportBlocks.
  ///
  /// In it, this message translates to:
  /// **'Importa a blocchi da {size}'**
  String csvImportBlocks(int size);

  /// No description provided for @csvImportBigWarning.
  ///
  /// In it, this message translates to:
  /// **'Sono {n} brani da scaricare: ci vorranno ore. A blocchi, uno dopo l’altro, l’ordine della playlist resta giusto e puoi fermarti tra un blocco e l’altro.'**
  String csvImportBigWarning(int n);

  /// No description provided for @etaLessThanMinute.
  ///
  /// In it, this message translates to:
  /// **'meno di 1 min'**
  String get etaLessThanMinute;

  /// No description provided for @etaMinutes.
  ///
  /// In it, this message translates to:
  /// **'circa {minutes} min'**
  String etaMinutes(int minutes);

  /// No description provided for @etaHours.
  ///
  /// In it, this message translates to:
  /// **'circa {hours} h {minutes} min'**
  String etaHours(int hours, int minutes);

  /// No description provided for @csvImportOwnFolder.
  ///
  /// In it, this message translates to:
  /// **'Cartella per questa playlist'**
  String get csvImportOwnFolder;

  /// No description provided for @csvImportOwnFolderHint.
  ///
  /// In it, this message translates to:
  /// **'Salva i brani scaricati in una sottocartella col nome della playlist'**
  String get csvImportOwnFolderHint;

  /// No description provided for @csvImportNumberFiles.
  ///
  /// In it, this message translates to:
  /// **'Numera i file'**
  String get csvImportNumberFiles;

  /// No description provided for @csvImportNumberFilesHint.
  ///
  /// In it, this message translates to:
  /// **'07 - Artista - Titolo: la cartella si ascolta nell’ordine giusto anche fuori da FreeKmusic'**
  String get csvImportNumberFilesHint;

  /// No description provided for @csvImportFetchCovers.
  ///
  /// In it, this message translates to:
  /// **'Cerca le copertine'**
  String get csvImportFetchCovers;

  /// No description provided for @csvImportFetchCoversHint.
  ///
  /// In it, this message translates to:
  /// **'Dopo ogni download cerca la copertina dell’album su iTunes (album e artista del file)'**
  String get csvImportFetchCoversHint;

  /// No description provided for @csvImportExport.
  ///
  /// In it, this message translates to:
  /// **'Esporta esito'**
  String get csvImportExport;

  /// No description provided for @csvImportExported.
  ///
  /// In it, this message translates to:
  /// **'Esito salvato'**
  String get csvImportExported;

  /// No description provided for @csvOutHeaderRow.
  ///
  /// In it, this message translates to:
  /// **'Riga'**
  String get csvOutHeaderRow;

  /// No description provided for @csvOutHeaderTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo'**
  String get csvOutHeaderTitle;

  /// No description provided for @csvOutHeaderArtists.
  ///
  /// In it, this message translates to:
  /// **'Artisti'**
  String get csvOutHeaderArtists;

  /// No description provided for @csvOutHeaderAlbum.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get csvOutHeaderAlbum;

  /// No description provided for @csvOutHeaderDuration.
  ///
  /// In it, this message translates to:
  /// **'Durata (ms)'**
  String get csvOutHeaderDuration;

  /// No description provided for @csvOutHeaderIsrc.
  ///
  /// In it, this message translates to:
  /// **'ISRC'**
  String get csvOutHeaderIsrc;

  /// No description provided for @csvOutHeaderStatus.
  ///
  /// In it, this message translates to:
  /// **'Esito'**
  String get csvOutHeaderStatus;

  /// No description provided for @csvOutHeaderNote.
  ///
  /// In it, this message translates to:
  /// **'Motivo'**
  String get csvOutHeaderNote;

  /// No description provided for @csvOutHeaderVideo.
  ///
  /// In it, this message translates to:
  /// **'Video scelto'**
  String get csvOutHeaderVideo;

  /// No description provided for @csvOutHeaderScore.
  ///
  /// In it, this message translates to:
  /// **'Punteggio'**
  String get csvOutHeaderScore;

  /// No description provided for @importStatusPending.
  ///
  /// In it, this message translates to:
  /// **'Da cercare'**
  String get importStatusPending;

  /// No description provided for @importStatusQueued.
  ///
  /// In it, this message translates to:
  /// **'In coda'**
  String get importStatusQueued;

  /// No description provided for @importStatusDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Scaricato'**
  String get importStatusDownloaded;

  /// No description provided for @importStatusLinked.
  ///
  /// In it, this message translates to:
  /// **'Già in libreria'**
  String get importStatusLinked;

  /// No description provided for @importStatusReview.
  ///
  /// In it, this message translates to:
  /// **'Da verificare'**
  String get importStatusReview;

  /// No description provided for @importStatusNotFound.
  ///
  /// In it, this message translates to:
  /// **'Non trovato'**
  String get importStatusNotFound;

  /// No description provided for @importStatusFailed.
  ///
  /// In it, this message translates to:
  /// **'Errore'**
  String get importStatusFailed;

  /// No description provided for @importStatusSkipped.
  ///
  /// In it, this message translates to:
  /// **'Saltato'**
  String get importStatusSkipped;

  /// No description provided for @importStatusPlanned.
  ///
  /// In it, this message translates to:
  /// **'Pianificato'**
  String get importStatusPlanned;

  /// No description provided for @importStatusRemoved.
  ///
  /// In it, this message translates to:
  /// **'Rimosso dalla sorgente'**
  String get importStatusRemoved;

  /// No description provided for @importNoteNoResults.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato'**
  String get importNoteNoResults;

  /// No description provided for @importNoteLowScore.
  ///
  /// In it, this message translates to:
  /// **'Abbinamento poco sicuro'**
  String get importNoteLowScore;

  /// No description provided for @importNoteLinkOnly.
  ///
  /// In it, this message translates to:
  /// **'Solo collegamento: non cercato'**
  String get importNoteLinkOnly;

  /// No description provided for @importNoteYoutubeOff.
  ///
  /// In it, this message translates to:
  /// **'Download disattivato'**
  String get importNoteYoutubeOff;

  /// No description provided for @importNoteDownloadFailed.
  ///
  /// In it, this message translates to:
  /// **'Download non riuscito'**
  String get importNoteDownloadFailed;

  /// No description provided for @importNoteLengthOff.
  ///
  /// In it, this message translates to:
  /// **'Durata diversa dal file'**
  String get importNoteLengthOff;

  /// No description provided for @importNoteUnchanged.
  ///
  /// In it, this message translates to:
  /// **'Già nella playlist'**
  String get importNoteUnchanged;

  /// No description provided for @csvImportSync.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza'**
  String get csvImportSync;

  /// No description provided for @csvImportSyncCounts.
  ///
  /// In it, this message translates to:
  /// **'{added} nuovi, {removed} rimossi dalla playlist (i file restano)'**
  String csvImportSyncCounts(int added, int removed);

  /// No description provided for @csvImportSyncChecking.
  ///
  /// In it, this message translates to:
  /// **'Controllo le differenze…'**
  String get csvImportSyncChecking;

  /// No description provided for @playbackSpeed.
  ///
  /// In it, this message translates to:
  /// **'Velocità di riproduzione'**
  String get playbackSpeed;

  /// No description provided for @playbackSpeedHint.
  ///
  /// In it, this message translates to:
  /// **'Il tono resta quello originale. Il timer di spegnimento conta il tempo reale, non quello del brano.'**
  String get playbackSpeedHint;

  /// No description provided for @resumeFrom.
  ///
  /// In it, this message translates to:
  /// **'riprendi da {time}'**
  String resumeFrom(String time);

  /// No description provided for @restartFromBeginning.
  ///
  /// In it, this message translates to:
  /// **'Ricomincia dall’inizio'**
  String get restartFromBeginning;

  /// No description provided for @previewTrack.
  ///
  /// In it, this message translates to:
  /// **'Anteprima 20 s'**
  String get previewTrack;

  /// No description provided for @equalizer.
  ///
  /// In it, this message translates to:
  /// **'Equalizzatore'**
  String get equalizer;

  /// No description provided for @eqOutputSpeaker.
  ///
  /// In it, this message translates to:
  /// **'Altoparlante'**
  String get eqOutputSpeaker;

  /// No description provided for @eqOutputHeadphones.
  ///
  /// In it, this message translates to:
  /// **'Cuffie'**
  String get eqOutputHeadphones;

  /// No description provided for @eqHint.
  ///
  /// In it, this message translates to:
  /// **'Ogni uscita ricorda la sua curva: cambia da sola quando colleghi le cuffie.'**
  String get eqHint;

  /// No description provided for @eqPresetFlat.
  ///
  /// In it, this message translates to:
  /// **'Piatto'**
  String get eqPresetFlat;

  /// No description provided for @eqPresetBass.
  ///
  /// In it, this message translates to:
  /// **'Bassi'**
  String get eqPresetBass;

  /// No description provided for @eqPresetVoice.
  ///
  /// In it, this message translates to:
  /// **'Voce'**
  String get eqPresetVoice;

  /// No description provided for @eqPresetTreble.
  ///
  /// In it, this message translates to:
  /// **'Acuti'**
  String get eqPresetTreble;

  /// No description provided for @eqPresetCustom.
  ///
  /// In it, this message translates to:
  /// **'Personalizzato'**
  String get eqPresetCustom;

  /// No description provided for @eqReset.
  ///
  /// In it, this message translates to:
  /// **'Reimposta'**
  String get eqReset;

  /// No description provided for @eqWaiting.
  ///
  /// In it, this message translates to:
  /// **'Le bande compaiono quando parte il primo brano.'**
  String get eqWaiting;

  /// No description provided for @eqUnavailable.
  ///
  /// In it, this message translates to:
  /// **'L’equalizzatore non è disponibile su questo dispositivo.'**
  String get eqUnavailable;

  /// No description provided for @transitionMode.
  ///
  /// In it, this message translates to:
  /// **'Tra un brano e l’altro'**
  String get transitionMode;

  /// No description provided for @transitionNormal.
  ///
  /// In it, this message translates to:
  /// **'Normale'**
  String get transitionNormal;

  /// No description provided for @transitionGapless.
  ///
  /// In it, this message translates to:
  /// **'Senza pause'**
  String get transitionGapless;

  /// No description provided for @transitionCrossfade.
  ///
  /// In it, this message translates to:
  /// **'Dissolvenza'**
  String get transitionCrossfade;

  /// No description provided for @transitionHint.
  ///
  /// In it, this message translates to:
  /// **'Senza pause funziona meglio con brani dello stesso formato (per esempio tutti FLAC).'**
  String get transitionHint;

  /// No description provided for @crossfadeLength.
  ///
  /// In it, this message translates to:
  /// **'Durata della dissolvenza: {seconds} s'**
  String crossfadeLength(int seconds);

  /// No description provided for @crossfadePlainInAlbum.
  ///
  /// In it, this message translates to:
  /// **'Non sfumare nello stesso album'**
  String get crossfadePlainInAlbum;

  /// No description provided for @crossfadePlainInAlbumHint.
  ///
  /// In it, this message translates to:
  /// **'Dentro un album i brani si susseguono senza pause, senza sovrapporsi.'**
  String get crossfadePlainInAlbumHint;

  /// No description provided for @selectedRow.
  ///
  /// In it, this message translates to:
  /// **'Selezionato'**
  String get selectedRow;

  /// No description provided for @selectedRowAt.
  ///
  /// In it, this message translates to:
  /// **'Selezionato, numero {position}'**
  String selectedRowAt(int position);

  /// No description provided for @curiositySong.
  ///
  /// In it, this message translates to:
  /// **'Sul brano'**
  String get curiositySong;

  /// No description provided for @curiosityArtist.
  ///
  /// In it, this message translates to:
  /// **'Sull’artista'**
  String get curiosityArtist;

  /// No description provided for @showMore.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutto'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In it, this message translates to:
  /// **'Mostra meno'**
  String get showLess;

  /// No description provided for @curiosityNoSong.
  ///
  /// In it, this message translates to:
  /// **'Nessuna pagina dedicata a questo brano'**
  String get curiosityNoSong;

  /// No description provided for @curiosityNoArtist.
  ///
  /// In it, this message translates to:
  /// **'Nessuna pagina sull’artista'**
  String get curiosityNoArtist;

  /// No description provided for @themeNew.
  ///
  /// In it, this message translates to:
  /// **'Crea un tema tuo'**
  String get themeNew;

  /// No description provided for @themeEdit.
  ///
  /// In it, this message translates to:
  /// **'Modifica'**
  String get themeEdit;

  /// No description provided for @themeDuplicate.
  ///
  /// In it, this message translates to:
  /// **'Duplica'**
  String get themeDuplicate;

  /// No description provided for @themeDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get themeDelete;

  /// No description provided for @themeExport.
  ///
  /// In it, this message translates to:
  /// **'Esporta'**
  String get themeExport;

  /// No description provided for @themeImport.
  ///
  /// In it, this message translates to:
  /// **'Importa tema'**
  String get themeImport;

  /// No description provided for @themeName.
  ///
  /// In it, this message translates to:
  /// **'Nome del tema'**
  String get themeName;

  /// No description provided for @themeBase.
  ///
  /// In it, this message translates to:
  /// **'Parti da'**
  String get themeBase;

  /// No description provided for @themeModeSimple.
  ///
  /// In it, this message translates to:
  /// **'Semplice'**
  String get themeModeSimple;

  /// No description provided for @themeModeAdvanced.
  ///
  /// In it, this message translates to:
  /// **'Avanzata'**
  String get themeModeAdvanced;

  /// No description provided for @themeSave.
  ///
  /// In it, this message translates to:
  /// **'Salva'**
  String get themeSave;

  /// No description provided for @themeEditorTitle.
  ///
  /// In it, this message translates to:
  /// **'Tema personalizzato'**
  String get themeEditorTitle;

  /// No description provided for @themeDiscardTitle.
  ///
  /// In it, this message translates to:
  /// **'Scartare le modifiche?'**
  String get themeDiscardTitle;

  /// No description provided for @themeDiscardBody.
  ///
  /// In it, this message translates to:
  /// **'Le modifiche a questo tema non sono state salvate.'**
  String get themeDiscardBody;

  /// No description provided for @themeDiscard.
  ///
  /// In it, this message translates to:
  /// **'Scarta'**
  String get themeDiscard;

  /// No description provided for @smartDiscardBody.
  ///
  /// In it, this message translates to:
  /// **'Le modifiche a questa playlist non sono state salvate.'**
  String get smartDiscardBody;

  /// No description provided for @themePreview.
  ///
  /// In it, this message translates to:
  /// **'Anteprima'**
  String get themePreview;

  /// No description provided for @themeResetColor.
  ///
  /// In it, this message translates to:
  /// **'Ripristina il colore'**
  String get themeResetColor;

  /// No description provided for @themeContrastTitle.
  ///
  /// In it, this message translates to:
  /// **'Leggibilità'**
  String get themeContrastTitle;

  /// No description provided for @themeContrastLow.
  ///
  /// In it, this message translates to:
  /// **'Poco leggibile'**
  String get themeContrastLow;

  /// No description provided for @themeContrastOk.
  ///
  /// In it, this message translates to:
  /// **'Leggibile'**
  String get themeContrastOk;

  /// No description provided for @themeFix.
  ///
  /// In it, this message translates to:
  /// **'Correggi'**
  String get themeFix;

  /// No description provided for @themeSaved.
  ///
  /// In it, this message translates to:
  /// **'Tema salvato'**
  String get themeSaved;

  /// No description provided for @themeLimit.
  ///
  /// In it, this message translates to:
  /// **'Hai già 20 temi: eliminane uno'**
  String get themeLimit;

  /// No description provided for @themeImported.
  ///
  /// In it, this message translates to:
  /// **'Tema importato'**
  String get themeImported;

  /// No description provided for @themeImportFailed.
  ///
  /// In it, this message translates to:
  /// **'Il file non è un tema valido'**
  String get themeImportFailed;

  /// No description provided for @themeDeleted.
  ///
  /// In it, this message translates to:
  /// **'Tema eliminato'**
  String get themeDeleted;

  /// No description provided for @tokenBg.
  ///
  /// In it, this message translates to:
  /// **'Sfondo'**
  String get tokenBg;

  /// No description provided for @tokenSurface1.
  ///
  /// In it, this message translates to:
  /// **'Superficie 1'**
  String get tokenSurface1;

  /// No description provided for @tokenSurface2.
  ///
  /// In it, this message translates to:
  /// **'Superficie 2'**
  String get tokenSurface2;

  /// No description provided for @tokenSurface3.
  ///
  /// In it, this message translates to:
  /// **'Superficie 3'**
  String get tokenSurface3;

  /// No description provided for @tokenAccent.
  ///
  /// In it, this message translates to:
  /// **'Accento'**
  String get tokenAccent;

  /// No description provided for @tokenAccentSoft.
  ///
  /// In it, this message translates to:
  /// **'Accento chiaro'**
  String get tokenAccentSoft;

  /// No description provided for @tokenOnAccent.
  ///
  /// In it, this message translates to:
  /// **'Testo sull’accento'**
  String get tokenOnAccent;

  /// No description provided for @tokenText.
  ///
  /// In it, this message translates to:
  /// **'Testo'**
  String get tokenText;

  /// No description provided for @tokenTextMuted.
  ///
  /// In it, this message translates to:
  /// **'Testo secondario'**
  String get tokenTextMuted;

  /// No description provided for @tokenTextFaint.
  ///
  /// In it, this message translates to:
  /// **'Testo tenue'**
  String get tokenTextFaint;

  /// No description provided for @tokenHero.
  ///
  /// In it, this message translates to:
  /// **'Sfondo del lettore'**
  String get tokenHero;

  /// No description provided for @tokenError.
  ///
  /// In it, this message translates to:
  /// **'Errore'**
  String get tokenError;

  /// No description provided for @pickerHue.
  ///
  /// In it, this message translates to:
  /// **'Tonalità'**
  String get pickerHue;

  /// No description provided for @pickerSv.
  ///
  /// In it, this message translates to:
  /// **'Saturazione e luminosità'**
  String get pickerSv;

  /// No description provided for @pickerAlpha.
  ///
  /// In it, this message translates to:
  /// **'Trasparenza'**
  String get pickerAlpha;

  /// No description provided for @pickerHex.
  ///
  /// In it, this message translates to:
  /// **'Codice colore'**
  String get pickerHex;

  /// No description provided for @pickerInvalid.
  ///
  /// In it, this message translates to:
  /// **'Codice non valido'**
  String get pickerInvalid;

  /// No description provided for @pickerRecent.
  ///
  /// In it, this message translates to:
  /// **'Usati di recente'**
  String get pickerRecent;

  /// No description provided for @contrastTextBg.
  ///
  /// In it, this message translates to:
  /// **'Testo su sfondo'**
  String get contrastTextBg;

  /// No description provided for @contrastMutedSurface.
  ///
  /// In it, this message translates to:
  /// **'Testo secondario su superficie'**
  String get contrastMutedSurface;

  /// No description provided for @contrastOnAccent.
  ///
  /// In it, this message translates to:
  /// **'Testo sull’accento'**
  String get contrastOnAccent;

  /// No description provided for @contrastAccentBg.
  ///
  /// In it, this message translates to:
  /// **'Accento su sfondo'**
  String get contrastAccentBg;

  /// No description provided for @contrastDangerSurface.
  ///
  /// In it, this message translates to:
  /// **'Pericolo su superficie'**
  String get contrastDangerSurface;

  /// No description provided for @themeBackground.
  ///
  /// In it, this message translates to:
  /// **'Sfondo delle pagine'**
  String get themeBackground;

  /// No description provided for @bgSolid.
  ///
  /// In it, this message translates to:
  /// **'Tinta unita'**
  String get bgSolid;

  /// No description provided for @bgGradient.
  ///
  /// In it, this message translates to:
  /// **'Sfumatura'**
  String get bgGradient;

  /// No description provided for @bgImage.
  ///
  /// In it, this message translates to:
  /// **'Immagine'**
  String get bgImage;

  /// No description provided for @bgGradientEnd.
  ///
  /// In it, this message translates to:
  /// **'Colore finale'**
  String get bgGradientEnd;

  /// No description provided for @bgAngle.
  ///
  /// In it, this message translates to:
  /// **'Direzione'**
  String get bgAngle;

  /// No description provided for @bgPickImage.
  ///
  /// In it, this message translates to:
  /// **'Scegli immagine…'**
  String get bgPickImage;

  /// No description provided for @bgRemoveImage.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi immagine'**
  String get bgRemoveImage;

  /// No description provided for @bgDim.
  ///
  /// In it, this message translates to:
  /// **'Oscuramento'**
  String get bgDim;

  /// No description provided for @bgBlur.
  ///
  /// In it, this message translates to:
  /// **'Sfocatura'**
  String get bgBlur;

  /// No description provided for @bgCoverBackdrop.
  ///
  /// In it, this message translates to:
  /// **'In riproduzione: tinta della copertina'**
  String get bgCoverBackdrop;

  /// No description provided for @blurredChrome.
  ///
  /// In it, this message translates to:
  /// **'Barre sfocate'**
  String get blurredChrome;

  /// No description provided for @blurredChromeHint.
  ///
  /// In it, this message translates to:
  /// **'Dock e intestazioni con effetto vetro'**
  String get blurredChromeHint;

  /// No description provided for @bgImageFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile usare l’immagine. Scegline un’altra.'**
  String get bgImageFailed;

  /// No description provided for @themeCopyName.
  ///
  /// In it, this message translates to:
  /// **'{name} (copia)'**
  String themeCopyName(String name);

  /// No description provided for @selectedCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 selezionato} other{{count} selezionati}}'**
  String selectedCount(int count);

  /// No description provided for @selectAll.
  ///
  /// In it, this message translates to:
  /// **'Seleziona tutto'**
  String get selectAll;

  /// No description provided for @exitSelection.
  ///
  /// In it, this message translates to:
  /// **'Esci dalla selezione'**
  String get exitSelection;

  /// No description provided for @bulkActions.
  ///
  /// In it, this message translates to:
  /// **'Azioni'**
  String get bulkActions;

  /// No description provided for @addedToQueueMany.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano aggiunto in coda} other{{count} brani aggiunti in coda}}'**
  String addedToQueueMany(int count);

  /// No description provided for @addedToPlaylistMany.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano aggiunto a «{name}»} other{{count} brani aggiunti a «{name}»}}'**
  String addedToPlaylistMany(int count, String name);

  /// No description provided for @addedToPlaylistSkipped.
  ///
  /// In it, this message translates to:
  /// **'{added} aggiunti a «{name}», {skipped} già presenti'**
  String addedToPlaylistSkipped(int added, int skipped, String name);

  /// No description provided for @allAlreadyInPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Erano già tutti in «{name}»'**
  String allAlreadyInPlaylist(String name);

  /// No description provided for @favoritesAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano nei preferiti} other{{count} brani nei preferiti}}'**
  String favoritesAdded(int count);

  /// No description provided for @favoritesRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso dai preferiti} other{{count} brani rimossi dai preferiti}}'**
  String favoritesRemoved(int count);

  /// No description provided for @bulkAddToFavorites.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi ai preferiti'**
  String get bulkAddToFavorites;

  /// No description provided for @bulkRemoveFromFavorites.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dai preferiti'**
  String get bulkRemoveFromFavorites;

  /// No description provided for @removeManyFromPlaylistTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Rimuovere 1 brano dalla playlist?} other{Rimuovere {count} brani dalla playlist?}}'**
  String removeManyFromPlaylistTitle(int count);

  /// No description provided for @removeManyFromPlaylistBody.
  ///
  /// In it, this message translates to:
  /// **'I file e la libreria non vengono toccati.'**
  String get removeManyFromPlaylistBody;

  /// No description provided for @removedManyFromPlaylist.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso} other{{count} brani rimossi}}'**
  String removedManyFromPlaylist(int count);

  /// No description provided for @removeManyFromLibraryTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Rimuovere 1 brano dalla libreria?} other{Rimuovere {count} brani dalla libreria?}}'**
  String removeManyFromLibraryTitle(int count);

  /// No description provided for @removeManyFromLibraryBody.
  ///
  /// In it, this message translates to:
  /// **'I file non esistono più: spariscono solo dalla libreria (perdi preferiti e playlist di questi brani).'**
  String get removeManyFromLibraryBody;

  /// No description provided for @removedManyFromLibrary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso dalla libreria} other{{count} brani rimossi dalla libreria}}'**
  String removedManyFromLibrary(int count);

  /// No description provided for @ytDownloadsStarted.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 download avviato} other{{count} download avviati}}'**
  String ytDownloadsStarted(int count);

  /// No description provided for @ytDownloadsSkipped.
  ///
  /// In it, this message translates to:
  /// **'{started} download avviati, {skipped} già in libreria o in corso'**
  String ytDownloadsSkipped(int started, int skipped);

  /// No description provided for @ytNothingToDownload.
  ///
  /// In it, this message translates to:
  /// **'Sono già tutti in libreria o in corso'**
  String get ytNothingToDownload;

  /// No description provided for @themeChiaro.
  ///
  /// In it, this message translates to:
  /// **'Chiaro'**
  String get themeChiaro;

  /// No description provided for @settingsAccent.
  ///
  /// In it, this message translates to:
  /// **'Colore d’accento'**
  String get settingsAccent;

  /// No description provided for @accentViola.
  ///
  /// In it, this message translates to:
  /// **'Viola'**
  String get accentViola;

  /// No description provided for @accentBlu.
  ///
  /// In it, this message translates to:
  /// **'Blu'**
  String get accentBlu;

  /// No description provided for @accentAcqua.
  ///
  /// In it, this message translates to:
  /// **'Verde acqua'**
  String get accentAcqua;

  /// No description provided for @accentVerde.
  ///
  /// In it, this message translates to:
  /// **'Verde'**
  String get accentVerde;

  /// No description provided for @accentAmbra.
  ///
  /// In it, this message translates to:
  /// **'Ambra'**
  String get accentAmbra;

  /// No description provided for @accentArancio.
  ///
  /// In it, this message translates to:
  /// **'Arancio'**
  String get accentArancio;

  /// No description provided for @accentRosa.
  ///
  /// In it, this message translates to:
  /// **'Rosa'**
  String get accentRosa;

  /// No description provided for @accentRosso.
  ///
  /// In it, this message translates to:
  /// **'Rosso'**
  String get accentRosso;

  /// No description provided for @onboardingNext.
  ///
  /// In it, this message translates to:
  /// **'Avanti'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In it, this message translates to:
  /// **'Inizia'**
  String get onboardingStart;

  /// No description provided for @onboardingPageOf.
  ///
  /// In it, this message translates to:
  /// **'Pagina {page} di {total}'**
  String onboardingPageOf(int page, int total);

  /// No description provided for @onboardingStepOf.
  ///
  /// In it, this message translates to:
  /// **'{page} di {total}'**
  String onboardingStepOf(int page, int total);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In it, this message translates to:
  /// **'Benvenuto in FreeKmusic'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In it, this message translates to:
  /// **'Il tuo lettore musicale personale: niente account, niente server. La musica resta sul tuo dispositivo.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingFoldersTitle.
  ///
  /// In it, this message translates to:
  /// **'La tua musica'**
  String get onboardingFoldersTitle;

  /// No description provided for @onboardingFoldersBody.
  ///
  /// In it, this message translates to:
  /// **'Scegli le cartelle dove tieni i brani. FreeKmusic li legge: non li modifica e non li sposta.'**
  String get onboardingFoldersBody;

  /// No description provided for @onboardingFoldersAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 cartella aggiunta} other{{count} cartelle aggiunte}}'**
  String onboardingFoldersAdded(int count);

  /// No description provided for @onboardingAllowAccess.
  ///
  /// In it, this message translates to:
  /// **'Consenti l’accesso ai file audio'**
  String get onboardingAllowAccess;

  /// No description provided for @onboardingAccessGranted.
  ///
  /// In it, this message translates to:
  /// **'Accesso consentito'**
  String get onboardingAccessGranted;

  /// No description provided for @onboardingOnlineTitle.
  ///
  /// In it, this message translates to:
  /// **'Funzioni online'**
  String get onboardingOnlineTitle;

  /// No description provided for @onboardingOnlineBody.
  ///
  /// In it, this message translates to:
  /// **'Sono accese: arricchiscono i brani con dati online. Puoi spegnerle qui o più tardi dalle Impostazioni.'**
  String get onboardingOnlineBody;

  /// No description provided for @onboardingShareTitle.
  ///
  /// In it, this message translates to:
  /// **'Download, Jam e condivisione'**
  String get onboardingShareTitle;

  /// No description provided for @onboardingYoutubeBody.
  ///
  /// In it, this message translates to:
  /// **'Puoi scaricare brani da YouTube sul tuo dispositivo, per ascoltarli come il resto della tua musica.'**
  String get onboardingYoutubeBody;

  /// No description provided for @onboardingJamBody.
  ///
  /// In it, this message translates to:
  /// **'Con una Jam ascolti la stessa musica insieme a un altro dispositivo sulla stessa rete.'**
  String get onboardingJamBody;

  /// No description provided for @onboardingSendBody.
  ///
  /// In it, this message translates to:
  /// **'Puoi inviare brani ad altri dispositivi vicini, con un PIN, senza passare da Internet.'**
  String get onboardingSendBody;

  /// No description provided for @historyTitle.
  ///
  /// In it, this message translates to:
  /// **'Cronologia'**
  String get historyTitle;

  /// No description provided for @historyToday.
  ///
  /// In it, this message translates to:
  /// **'Oggi'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In it, this message translates to:
  /// **'Ieri'**
  String get historyYesterday;

  /// No description provided for @historyOff.
  ///
  /// In it, this message translates to:
  /// **'La cronologia è spenta: attivala in Impostazioni, Riproduzione, Altre opzioni.'**
  String get historyOff;

  /// No description provided for @historyClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota cronologia'**
  String get historyClear;

  /// No description provided for @historyClearTitle.
  ///
  /// In it, this message translates to:
  /// **'Svuotare la cronologia di questo dispositivo?'**
  String get historyClearTitle;

  /// No description provided for @historyClearBody.
  ///
  /// In it, this message translates to:
  /// **'Si rimuovono tutti gli ascolti, anche dalle statistiche. Preferiti, playlist e conteggi dei brani restano. Gli altri tuoi dispositivi tengono la loro cronologia.'**
  String get historyClearBody;

  /// No description provided for @historyCleared.
  ///
  /// In it, this message translates to:
  /// **'Cronologia svuotata'**
  String get historyCleared;

  /// No description provided for @settingsRecordHistory.
  ///
  /// In it, this message translates to:
  /// **'Ricorda cosa ascolto'**
  String get settingsRecordHistory;

  /// No description provided for @settingsRecordHistoryHint.
  ///
  /// In it, this message translates to:
  /// **'Resta sul dispositivo. Spenta, non si aggiunge nient’altro all’elenco.'**
  String get settingsRecordHistoryHint;

  /// No description provided for @statsTitle.
  ///
  /// In it, this message translates to:
  /// **'Statistiche'**
  String get statsTitle;

  /// No description provided for @statsMonth.
  ///
  /// In it, this message translates to:
  /// **'Mese'**
  String get statsMonth;

  /// No description provided for @statsYear.
  ///
  /// In it, this message translates to:
  /// **'Anno'**
  String get statsYear;

  /// No description provided for @statsPrevious.
  ///
  /// In it, this message translates to:
  /// **'Periodo precedente'**
  String get statsPrevious;

  /// No description provided for @statsNext.
  ///
  /// In it, this message translates to:
  /// **'Periodo successivo'**
  String get statsNext;

  /// No description provided for @statsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun ascolto in questo periodo.'**
  String get statsEmpty;

  /// No description provided for @statsPlays.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 ascolto} other{{count} ascolti}}'**
  String statsPlays(int count);

  /// No description provided for @statsDistinct.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano diverso} other{{count} brani diversi}}'**
  String statsDistinct(int count);

  /// No description provided for @statsHoursMinutes.
  ///
  /// In it, this message translates to:
  /// **'{hours} h {minutes} min'**
  String statsHoursMinutes(int hours, int minutes);

  /// No description provided for @statsTopTracks.
  ///
  /// In it, this message translates to:
  /// **'Brani più ascoltati'**
  String get statsTopTracks;

  /// No description provided for @statsTopArtists.
  ///
  /// In it, this message translates to:
  /// **'Artisti più ascoltati'**
  String get statsTopArtists;

  /// No description provided for @statsTopAlbums.
  ///
  /// In it, this message translates to:
  /// **'Album più ascoltati'**
  String get statsTopAlbums;

  /// No description provided for @statsFavouriteHour.
  ///
  /// In it, this message translates to:
  /// **'Ora preferita'**
  String get statsFavouriteHour;

  /// No description provided for @statsFirstListen.
  ///
  /// In it, this message translates to:
  /// **'Primo ascolto'**
  String get statsFirstListen;

  /// No description provided for @statsYourMonth.
  ///
  /// In it, this message translates to:
  /// **'Il tuo mese'**
  String get statsYourMonth;

  /// No description provided for @ruleWarning.
  ///
  /// In it, this message translates to:
  /// **'Non capisco «{term}»: lo cerco come testo.'**
  String ruleWarning(String term);

  /// No description provided for @smartPlaylistNew.
  ///
  /// In it, this message translates to:
  /// **'Nuova playlist intelligente'**
  String get smartPlaylistNew;

  /// No description provided for @smartPlaylistEdit.
  ///
  /// In it, this message translates to:
  /// **'Modifica playlist intelligente'**
  String get smartPlaylistEdit;

  /// No description provided for @smartPlaylistLabel.
  ///
  /// In it, this message translates to:
  /// **'Playlist intelligente'**
  String get smartPlaylistLabel;

  /// No description provided for @smartName.
  ///
  /// In it, this message translates to:
  /// **'Nome'**
  String get smartName;

  /// No description provided for @smartNameRequired.
  ///
  /// In it, this message translates to:
  /// **'Scrivi un nome'**
  String get smartNameRequired;

  /// No description provided for @smartNoRules.
  ///
  /// In it, this message translates to:
  /// **'Senza regole la playlist contiene tutta la libreria.'**
  String get smartNoRules;

  /// No description provided for @smartSortBy.
  ///
  /// In it, this message translates to:
  /// **'Ordina per'**
  String get smartSortBy;

  /// No description provided for @smartSortMostPlayed.
  ///
  /// In it, this message translates to:
  /// **'Più ascoltati'**
  String get smartSortMostPlayed;

  /// No description provided for @smartSortRandom.
  ///
  /// In it, this message translates to:
  /// **'A caso'**
  String get smartSortRandom;

  /// No description provided for @smartTemplates.
  ///
  /// In it, this message translates to:
  /// **'Modelli'**
  String get smartTemplates;

  /// No description provided for @smartTplNever.
  ///
  /// In it, this message translates to:
  /// **'Mai ascoltati'**
  String get smartTplNever;

  /// No description provided for @smartTplRecent.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti di recente'**
  String get smartTplRecent;

  /// No description provided for @smartTplTop.
  ///
  /// In it, this message translates to:
  /// **'I più ascoltati'**
  String get smartTplTop;

  /// No description provided for @smartTpl90s.
  ///
  /// In it, this message translates to:
  /// **'Anni ’90'**
  String get smartTpl90s;

  /// No description provided for @smartConvert.
  ///
  /// In it, this message translates to:
  /// **'Converti in playlist normale'**
  String get smartConvert;

  /// No description provided for @smartConverted.
  ///
  /// In it, this message translates to:
  /// **'Creata la playlist «{name}» con l’elenco attuale'**
  String smartConverted(String name);

  /// No description provided for @smartAutoNote.
  ///
  /// In it, this message translates to:
  /// **'L’elenco si aggiorna da solo.'**
  String get smartAutoNote;

  /// No description provided for @duplicatesTitle.
  ///
  /// In it, this message translates to:
  /// **'Duplicati'**
  String get duplicatesTitle;

  /// No description provided for @duplicatesExactBadge.
  ///
  /// In it, this message translates to:
  /// **'Identici'**
  String get duplicatesExactBadge;

  /// No description provided for @duplicatesProbableBadge.
  ///
  /// In it, this message translates to:
  /// **'Probabili'**
  String get duplicatesProbableBadge;

  /// No description provided for @duplicatesMerge.
  ///
  /// In it, this message translates to:
  /// **'Unisci'**
  String get duplicatesMerge;

  /// No description provided for @duplicatesNotDuplicates.
  ///
  /// In it, this message translates to:
  /// **'Non sono duplicati'**
  String get duplicatesNotDuplicates;

  /// No description provided for @duplicatesDeleteListTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare questi file?'**
  String get duplicatesDeleteListTitle;

  /// No description provided for @duplicatesDeleteListBody.
  ///
  /// In it, this message translates to:
  /// **'Verranno eliminati dal dispositivo e non si possono recuperare. I brani che tieni restano dove sono.'**
  String get duplicatesDeleteListBody;

  /// No description provided for @duplicatesDeleteContinue.
  ///
  /// In it, this message translates to:
  /// **'Continua'**
  String get duplicatesDeleteContinue;

  /// No description provided for @duplicatesDeleteFinalTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Eliminare definitivamente 1 file?} other{Eliminare definitivamente {count} file?}}'**
  String duplicatesDeleteFinalTitle(int count);

  /// No description provided for @duplicatesDeleteFinalBody.
  ///
  /// In it, this message translates to:
  /// **'Spazio liberato: {size}. Questa azione non si può annullare.'**
  String duplicatesDeleteFinalBody(String size);

  /// No description provided for @duplicatesDeleteGo.
  ///
  /// In it, this message translates to:
  /// **'Elimina definitivamente'**
  String get duplicatesDeleteGo;

  /// No description provided for @duplicatesDeleteDoneTitle.
  ///
  /// In it, this message translates to:
  /// **'Fatto'**
  String get duplicatesDeleteDoneTitle;

  /// No description provided for @duplicatesDeleteDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file eliminato} other{{count} file eliminati}} ({size}).'**
  String duplicatesDeleteDone(int count, String size);

  /// No description provided for @duplicatesDeleteFailed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file non eliminato:} other{{count} file non eliminati:}}'**
  String duplicatesDeleteFailed(int count);

  /// No description provided for @duplicatesDeleteSkipped.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file non toccato: è lo stesso file del brano tenuto.} other{{count} file non toccati: sono lo stesso file del brano tenuto.}}'**
  String duplicatesDeleteSkipped(int count);

  /// No description provided for @duplicatesDeleteAndroidHint.
  ///
  /// In it, this message translates to:
  /// **'Su Android si possono eliminare solo i file nelle cartelle a cui l’app ha accesso.'**
  String get duplicatesDeleteAndroidHint;

  /// No description provided for @activityCleanup.
  ///
  /// In it, this message translates to:
  /// **'Ricerca duplicati: {done} di {total}'**
  String activityCleanup(int done, int total);

  /// No description provided for @unnamedPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Senza nome'**
  String get unnamedPlaylist;

  /// No description provided for @hiddenExcludedNote.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{escluso 1 nascosto} other{esclusi {count} nascosti}}'**
  String hiddenExcludedNote(int count);

  /// No description provided for @hiddenTracksTitle.
  ///
  /// In it, this message translates to:
  /// **'Brani nascosti'**
  String get hiddenTracksTitle;

  /// No description provided for @hiddenTracksCount.
  ///
  /// In it, this message translates to:
  /// **'Brani nascosti ({count})'**
  String hiddenTracksCount(int count);

  /// No description provided for @hiddenTracksEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano nascosto'**
  String get hiddenTracksEmpty;

  /// No description provided for @hiddenTracksHint.
  ///
  /// In it, this message translates to:
  /// **'I doppioni uniti non compaiono in libreria. «Ripristina» li rimette al loro posto.'**
  String get hiddenTracksHint;

  /// No description provided for @hiddenRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina'**
  String get hiddenRestore;

  /// No description provided for @hiddenRestored.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano ripristinato} other{{count} brani ripristinati}}'**
  String hiddenRestored(int count);

  /// No description provided for @albumMergeWith.
  ///
  /// In it, this message translates to:
  /// **'Unisci con…'**
  String get albumMergeWith;

  /// No description provided for @albumMergeTitle.
  ///
  /// In it, this message translates to:
  /// **'Unisci album'**
  String get albumMergeTitle;

  /// No description provided for @albumMergeIntro.
  ///
  /// In it, this message translates to:
  /// **'Scegli gli album da unire a «{name}». I brani passano a un solo album con il titolo e l’artista che indichi; la copertina resta quella di «{name}».'**
  String albumMergeIntro(String name);

  /// No description provided for @albumMergeSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca un album'**
  String get albumMergeSearch;

  /// No description provided for @albumMergeNone.
  ///
  /// In it, this message translates to:
  /// **'Non ci sono altri album'**
  String get albumMergeNone;

  /// No description provided for @albumFieldTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo dell’album'**
  String get albumFieldTitle;

  /// No description provided for @albumFieldArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista dell’album'**
  String get albumFieldArtist;

  /// No description provided for @albumMergeAction.
  ///
  /// In it, this message translates to:
  /// **'Unisci album'**
  String get albumMergeAction;

  /// No description provided for @albumMerged.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 album unito in «{name}»} other{{count} album uniti in «{name}»}}'**
  String albumMerged(int count, String name);

  /// No description provided for @moveToAlbum.
  ///
  /// In it, this message translates to:
  /// **'Sposta in un nuovo album…'**
  String get moveToAlbum;

  /// No description provided for @moveToAlbumTitle.
  ///
  /// In it, this message translates to:
  /// **'Sposta in un album'**
  String get moveToAlbumTitle;

  /// No description provided for @moveToAlbumBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano andrà} other{{count} brani andranno}} nell’album indicato. Se esiste già, si uniranno ad esso.'**
  String moveToAlbumBody(int count);

  /// No description provided for @moveToAlbumGo.
  ///
  /// In it, this message translates to:
  /// **'Sposta'**
  String get moveToAlbumGo;

  /// No description provided for @movedToAlbum.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano spostato in «{name}»} other{{count} brani spostati in «{name}»}}'**
  String movedToAlbum(int count, String name);

  /// No description provided for @searchSourceYoutube.
  ///
  /// In it, this message translates to:
  /// **'YouTube'**
  String get searchSourceYoutube;

  /// No description provided for @searchSourceYoutubeMusic.
  ///
  /// In it, this message translates to:
  /// **'YouTube Music'**
  String get searchSourceYoutubeMusic;

  /// No description provided for @searchSourceSoundcloud.
  ///
  /// In it, this message translates to:
  /// **'SoundCloud'**
  String get searchSourceSoundcloud;

  /// No description provided for @playlistSourceTitle.
  ///
  /// In it, this message translates to:
  /// **'Playlist o canale YouTube'**
  String get playlistSourceTitle;

  /// No description provided for @playlistSourceLoading.
  ///
  /// In it, this message translates to:
  /// **'Leggo l’elenco dei video…'**
  String get playlistSourceLoading;

  /// No description provided for @playlistSourceName.
  ///
  /// In it, this message translates to:
  /// **'Nome della playlist'**
  String get playlistSourceName;

  /// No description provided for @playlistSourceCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 video} other{{count} video}}'**
  String playlistSourceCount(int count);

  /// No description provided for @playlistSourceUnavailable.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 video non disponibile (privato o rimosso)} other{{count} video non disponibili (privati o rimossi)}}'**
  String playlistSourceUnavailable(int count);

  /// No description provided for @playlistSourceTruncated.
  ///
  /// In it, this message translates to:
  /// **'Mostro i primi {count} video.'**
  String playlistSourceTruncated(int count);

  /// No description provided for @playlistSourceLong.
  ///
  /// In it, this message translates to:
  /// **'Sono {count} video: ci vorrà {time}.'**
  String playlistSourceLong(int count, String time);

  /// No description provided for @playlistSourceEmpty.
  ///
  /// In it, this message translates to:
  /// **'Non ci sono video da scaricare qui.'**
  String get playlistSourceEmpty;

  /// No description provided for @playlistSourceGo.
  ///
  /// In it, this message translates to:
  /// **'Scarica in una playlist ({count})'**
  String playlistSourceGo(int count);

  /// No description provided for @playlistSourceStarted.
  ///
  /// In it, this message translates to:
  /// **'Download avviati nella playlist «{name}»'**
  String playlistSourceStarted(String name);

  /// No description provided for @podcastsTitle.
  ///
  /// In it, this message translates to:
  /// **'Podcast'**
  String get podcastsTitle;

  /// No description provided for @podcastsSubtitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{0 seguiti} one{1 seguito} other{{count} seguiti}}'**
  String podcastsSubtitle(int count);

  /// No description provided for @podcastsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Non segui ancora nessun podcast.'**
  String get podcastsEmpty;

  /// No description provided for @podcastRefreshAll.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna tutti'**
  String get podcastRefreshAll;

  /// No description provided for @podcastRefresh.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna'**
  String get podcastRefresh;

  /// No description provided for @podcastRefreshed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessun episodio nuovo} one{1 episodio nuovo} other{{count} episodi nuovi}}'**
  String podcastRefreshed(int count);

  /// No description provided for @podcastRefreshFailed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 podcast non aggiornato} other{{count} podcast non aggiornati}}'**
  String podcastRefreshFailed(int count);

  /// No description provided for @podcastFeedUrl.
  ///
  /// In it, this message translates to:
  /// **'URL del feed'**
  String get podcastFeedUrl;

  /// No description provided for @podcastSubscribe.
  ///
  /// In it, this message translates to:
  /// **'Segui'**
  String get podcastSubscribe;

  /// No description provided for @podcastSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca un podcast per nome'**
  String get podcastSearchHint;

  /// No description provided for @podcastSearchNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun podcast trovato'**
  String get podcastSearchNone;

  /// No description provided for @podcastSubscribed.
  ///
  /// In it, this message translates to:
  /// **'Ora segui «{name}»'**
  String podcastSubscribed(String name);

  /// No description provided for @podcastEpisodesCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 episodio} other{{count} episodi}}'**
  String podcastEpisodesCount(int count);

  /// No description provided for @podcastToListen.
  ///
  /// In it, this message translates to:
  /// **'{count} da ascoltare'**
  String podcastToListen(int count);

  /// No description provided for @podcastNoEpisodes.
  ///
  /// In it, this message translates to:
  /// **'Nessun episodio.'**
  String get podcastNoEpisodes;

  /// No description provided for @podcastStateDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Scaricato'**
  String get podcastStateDownloaded;

  /// No description provided for @podcastStateDownloading.
  ///
  /// In it, this message translates to:
  /// **'Scarico… {percent}%'**
  String podcastStateDownloading(int percent);

  /// No description provided for @podcastStateHeard.
  ///
  /// In it, this message translates to:
  /// **'Ascoltato'**
  String get podcastStateHeard;

  /// No description provided for @podcastStateRemaining.
  ///
  /// In it, this message translates to:
  /// **'Mancano {time}'**
  String podcastStateRemaining(String time);

  /// No description provided for @podcastMarkHeard.
  ///
  /// In it, this message translates to:
  /// **'Segna come ascoltato'**
  String get podcastMarkHeard;

  /// No description provided for @podcastMarkNotHeard.
  ///
  /// In it, this message translates to:
  /// **'Segna come non ascoltato'**
  String get podcastMarkNotHeard;

  /// No description provided for @podcastDeleteFile.
  ///
  /// In it, this message translates to:
  /// **'Elimina il file'**
  String get podcastDeleteFile;

  /// No description provided for @podcastAutoDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina gli episodi ascoltati'**
  String get podcastAutoDelete;

  /// No description provided for @podcastAutoDeleteNever.
  ///
  /// In it, this message translates to:
  /// **'Mai'**
  String get podcastAutoDeleteNever;

  /// No description provided for @podcastAutoDeleteAfter.
  ///
  /// In it, this message translates to:
  /// **'{days, plural, one{1 giorno} other{{days} giorni}}'**
  String podcastAutoDeleteAfter(int days);

  /// No description provided for @podcastUnsubscribe.
  ///
  /// In it, this message translates to:
  /// **'Elimina podcast'**
  String get podcastUnsubscribe;

  /// No description provided for @podcastUnsubscribeTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare il podcast?'**
  String get podcastUnsubscribeTitle;

  /// No description provided for @podcastUnsubscribeBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Il podcast verrà eliminato dal dispositivo.} one{Il podcast e 1 episodio scaricato verranno eliminati dal dispositivo.} other{Il podcast e {count} episodi scaricati verranno eliminati dal dispositivo.}}'**
  String podcastUnsubscribeBody(int count);

  /// No description provided for @podcastLastChecked.
  ///
  /// In it, this message translates to:
  /// **'Aggiornato {when}'**
  String podcastLastChecked(String when);

  /// No description provided for @podcastNeverChecked.
  ///
  /// In it, this message translates to:
  /// **'Mai aggiornato'**
  String get podcastNeverChecked;

  /// No description provided for @podcastErrInvalidUrl.
  ///
  /// In it, this message translates to:
  /// **'Questo non sembra un indirizzo web valido.'**
  String get podcastErrInvalidUrl;

  /// No description provided for @podcastErrTooLarge.
  ///
  /// In it, this message translates to:
  /// **'Il feed è troppo grande.'**
  String get podcastErrTooLarge;

  /// No description provided for @podcastErrNetwork.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a raggiungere il server. Controlla la connessione e riprova.'**
  String get podcastErrNetwork;

  /// No description provided for @podcastErrNotFeed.
  ///
  /// In it, this message translates to:
  /// **'Questo indirizzo non è un feed di podcast.'**
  String get podcastErrNotFeed;

  /// No description provided for @podcastErrUnsupportedFormat.
  ///
  /// In it, this message translates to:
  /// **'Formato audio non supportato.'**
  String get podcastErrUnsupportedFormat;

  /// No description provided for @podcastErrEpisodeTooLarge.
  ///
  /// In it, this message translates to:
  /// **'Episodio troppo grande o spazio libero insufficiente.'**
  String get podcastErrEpisodeTooLarge;

  /// No description provided for @syncAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist nuova} other{{count} playlist nuove}}'**
  String syncAdded(int count);

  /// No description provided for @syncUpdated.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 aggiornata} other{{count} aggiornate}}'**
  String syncUpdated(int count);

  /// No description provided for @syncMissing.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano mancante} other{{count} brani mancanti}}'**
  String syncMissing(int count);

  /// No description provided for @syncUpToDate.
  ///
  /// In it, this message translates to:
  /// **'Le playlist sono già allineate'**
  String get syncUpToDate;

  /// No description provided for @syncKept.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist è più recente qui e resta com’è} other{{count} playlist sono più recenti qui e restano come sono}}'**
  String syncKept(int count);

  /// No description provided for @syncReplaceNote.
  ///
  /// In it, this message translates to:
  /// **'Le playlist aggiornate sostituiscono quelle di questo dispositivo.'**
  String get syncReplaceNote;

  /// No description provided for @syncTagNew.
  ///
  /// In it, this message translates to:
  /// **'Nuova'**
  String get syncTagNew;

  /// No description provided for @syncTagUpdated.
  ///
  /// In it, this message translates to:
  /// **'Aggiornata'**
  String get syncTagUpdated;

  /// No description provided for @syncDetailRenamed.
  ///
  /// In it, this message translates to:
  /// **'rinominata'**
  String get syncDetailRenamed;

  /// No description provided for @syncDetailReordered.
  ///
  /// In it, this message translates to:
  /// **'riordinata'**
  String get syncDetailReordered;

  /// No description provided for @syncDetailRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso} other{{count} brani rimossi}}'**
  String syncDetailRemoved(int count);

  /// No description provided for @syncAskMissing.
  ///
  /// In it, this message translates to:
  /// **'Chiedi i brani mancanti'**
  String get syncAskMissing;

  /// No description provided for @syncApplied.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist sincronizzata} other{{count} playlist sincronizzate}}'**
  String syncApplied(int count);

  /// No description provided for @trustedSection.
  ///
  /// In it, this message translates to:
  /// **'Dispositivi associati'**
  String get trustedSection;

  /// No description provided for @trustedFingerprint.
  ///
  /// In it, this message translates to:
  /// **'Impronta {fingerprint}'**
  String trustedFingerprint(String fingerprint);

  /// No description provided for @trustedPairedOn.
  ///
  /// In it, this message translates to:
  /// **'Associato il {date}'**
  String trustedPairedOn(String date);

  /// No description provided for @trustedAutoAccept.
  ///
  /// In it, this message translates to:
  /// **'Accetta automaticamente'**
  String get trustedAutoAccept;

  /// No description provided for @trustedAutoAcceptHint.
  ///
  /// In it, this message translates to:
  /// **'Ricevi i brani da questo dispositivo senza chiedere.'**
  String get trustedAutoAcceptHint;

  /// No description provided for @trustedMine.
  ///
  /// In it, this message translates to:
  /// **'Mio dispositivo'**
  String get trustedMine;

  /// No description provided for @trustedMineHint.
  ///
  /// In it, this message translates to:
  /// **'Le eliminazioni di playlist, preferiti e brani salvati viaggiano solo fra i dispositivi miei. I file sul disco non si eliminano mai.'**
  String get trustedMineHint;

  /// No description provided for @trustedRevoke.
  ///
  /// In it, this message translates to:
  /// **'Revoca'**
  String get trustedRevoke;

  /// No description provided for @trustedRevokeTitle.
  ///
  /// In it, this message translates to:
  /// **'Revocare «{name}»?'**
  String trustedRevokeTitle(String name);

  /// No description provided for @trustedRevokeBody.
  ///
  /// In it, this message translates to:
  /// **'Per inviare di nuovo senza PIN dovrete associarvi ancora.'**
  String get trustedRevokeBody;

  /// No description provided for @carMode.
  ///
  /// In it, this message translates to:
  /// **'Modalità in auto'**
  String get carMode;

  /// No description provided for @carExit.
  ///
  /// In it, this message translates to:
  /// **'Esci'**
  String get carExit;

  /// No description provided for @carKeepAwake.
  ///
  /// In it, this message translates to:
  /// **'Schermo sempre acceso'**
  String get carKeepAwake;

  /// No description provided for @carPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Playlist'**
  String get carPlaylists;

  /// No description provided for @carNothing.
  ///
  /// In it, this message translates to:
  /// **'Niente in riproduzione'**
  String get carNothing;

  /// No description provided for @updateCheck.
  ///
  /// In it, this message translates to:
  /// **'Controlla aggiornamenti'**
  String get updateCheck;

  /// No description provided for @updateCheckHint.
  ///
  /// In it, this message translates to:
  /// **'Chiede a GitHub l’ultima versione, solo quando lo chiedi.'**
  String get updateCheckHint;

  /// No description provided for @updateOnStart.
  ///
  /// In it, this message translates to:
  /// **'Controlla all’avvio'**
  String get updateOnStart;

  /// No description provided for @updateOnStartHint.
  ///
  /// In it, this message translates to:
  /// **'Al più una volta al giorno. Se c’è una versione nuova, puoi aggiornare dall’avviso.'**
  String get updateOnStartHint;

  /// No description provided for @updateChecking.
  ///
  /// In it, this message translates to:
  /// **'Controllo in corso…'**
  String get updateChecking;

  /// No description provided for @updateAvailable.
  ///
  /// In it, this message translates to:
  /// **'Disponibile la versione {version}'**
  String updateAvailable(String version);

  /// No description provided for @updateUpToDate.
  ///
  /// In it, this message translates to:
  /// **'Hai l’ultima versione ({version})'**
  String updateUpToDate(String version);

  /// No description provided for @updateRateLimited.
  ///
  /// In it, this message translates to:
  /// **'GitHub chiede di aspettare: riprova più tardi.'**
  String get updateRateLimited;

  /// No description provided for @updateFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere l’ultima versione. Controlla la connessione.'**
  String get updateFailed;

  /// No description provided for @updateDo.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna'**
  String get updateDo;

  /// No description provided for @updateFromBrowser.
  ///
  /// In it, this message translates to:
  /// **'Scarica dal browser'**
  String get updateFromBrowser;

  /// No description provided for @updateProgress.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total} MB'**
  String updateProgress(int done, int total);

  /// No description provided for @updateMeteredAsk.
  ///
  /// In it, this message translates to:
  /// **'Stai usando i dati mobili. Il file pesa {size} MB: scaricarlo?'**
  String updateMeteredAsk(int size);

  /// No description provided for @updateDownload.
  ///
  /// In it, this message translates to:
  /// **'Scarica'**
  String get updateDownload;

  /// No description provided for @updateInterruptedTitle.
  ///
  /// In it, this message translates to:
  /// **'Download interrotto'**
  String get updateInterruptedTitle;

  /// No description provided for @updateInterruptedBody.
  ///
  /// In it, this message translates to:
  /// **'Manca la connessione. L’app resta com’è.'**
  String get updateInterruptedBody;

  /// No description provided for @updateCorruptTitle.
  ///
  /// In it, this message translates to:
  /// **'File danneggiato'**
  String get updateCorruptTitle;

  /// No description provided for @updateCorruptBody.
  ///
  /// In it, this message translates to:
  /// **'Il file scaricato non corrisponde a quello della Release ed è stato eliminato.'**
  String get updateCorruptBody;

  /// No description provided for @updateSignatureTitle.
  ///
  /// In it, this message translates to:
  /// **'Firma non valida'**
  String get updateSignatureTitle;

  /// No description provided for @updateSignatureBody.
  ///
  /// In it, this message translates to:
  /// **'Il file scaricato non ha una firma valida di FreeKmusic: non è stato installato ed è stato eliminato.'**
  String get updateSignatureBody;

  /// No description provided for @updateDifferentSignerTitle.
  ///
  /// In it, this message translates to:
  /// **'Firma diversa'**
  String get updateDifferentSignerTitle;

  /// No description provided for @updateDifferentSignerBody.
  ///
  /// In it, this message translates to:
  /// **'Questa copia dell’app non viene dalla Release di GitHub (build di prova o di debug): Android non può aggiornarla. Disinstallala e installa la versione della Release.'**
  String get updateDifferentSignerBody;

  /// No description provided for @updateInstallFailed.
  ///
  /// In it, this message translates to:
  /// **'Non sono riuscito ad avviare l’installazione.'**
  String get updateInstallFailed;

  /// No description provided for @updatePermissionBody.
  ///
  /// In it, this message translates to:
  /// **'Consenti a FreeKmusic di installare app: si apre l’impostazione di Android, poi torni qui.'**
  String get updatePermissionBody;

  /// No description provided for @updateInstalling.
  ///
  /// In it, this message translates to:
  /// **'Installazione in corso…'**
  String get updateInstalling;

  /// No description provided for @backupCreate.
  ///
  /// In it, this message translates to:
  /// **'Crea backup'**
  String get backupCreate;

  /// No description provided for @backupCreateHint.
  ///
  /// In it, this message translates to:
  /// **'Playlist, preferiti, testi e modifiche in un file zip. La musica non c’è.'**
  String get backupCreateHint;

  /// No description provided for @backupRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina da backup'**
  String get backupRestore;

  /// No description provided for @backupRestoreHint.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci questa libreria o unisci i dati di un altro dispositivo.'**
  String get backupRestoreHint;

  /// No description provided for @backupCreating.
  ///
  /// In it, this message translates to:
  /// **'Creo il backup…'**
  String get backupCreating;

  /// No description provided for @backupSaved.
  ///
  /// In it, this message translates to:
  /// **'Backup salvato'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In it, this message translates to:
  /// **'Backup non riuscito. Riprova o controlla lo spazio libero.'**
  String get backupFailed;

  /// No description provided for @restoreTitle.
  ///
  /// In it, this message translates to:
  /// **'Ripristina da backup'**
  String get restoreTitle;

  /// No description provided for @restoreInfo.
  ///
  /// In it, this message translates to:
  /// **'Del {date}, app {version}, {tracks} brani, {playlists} playlist'**
  String restoreInfo(String date, String version, int tracks, int playlists);

  /// No description provided for @restoreReplace.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci tutto (stesso dispositivo)'**
  String get restoreReplace;

  /// No description provided for @restoreMerge.
  ///
  /// In it, this message translates to:
  /// **'Unisci a questa libreria'**
  String get restoreMerge;

  /// No description provided for @restoreMergeHint.
  ///
  /// In it, this message translates to:
  /// **'Aggiunge preferiti, playlist, testi e modifiche ai brani che trova. Non elimina niente.'**
  String get restoreMergeHint;

  /// No description provided for @restoreReplaceConfirmTitle.
  ///
  /// In it, this message translates to:
  /// **'Sostituire tutta la libreria?'**
  String get restoreReplaceConfirmTitle;

  /// No description provided for @restoreReplaceConfirmBody.
  ///
  /// In it, this message translates to:
  /// **'Al prossimo avvio i dati di questa app diventano quelli del backup. Quelli attuali restano in una copia di sicurezza accanto al database.'**
  String get restoreReplaceConfirmBody;

  /// No description provided for @restoreReplaceGo.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci'**
  String get restoreReplaceGo;

  /// No description provided for @restoreNotBackup.
  ///
  /// In it, this message translates to:
  /// **'Questo file non è un backup di FreeKmusic che posso leggere.'**
  String get restoreNotBackup;

  /// No description provided for @restoreRestartNeeded.
  ///
  /// In it, this message translates to:
  /// **'Pronto: chiudi l’app e riaprila per completare il ripristino.'**
  String get restoreRestartNeeded;

  /// No description provided for @restoreMergeDone.
  ///
  /// In it, this message translates to:
  /// **'Unione fatta: {recognized} brani riconosciuti, {missing} non trovati, {playlists} playlist create, {favorites} preferiti aggiunti.'**
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  );

  /// No description provided for @restoreMergePlays.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 ascolto aggiunto allo storico} other{{count} ascolti aggiunti allo storico}}'**
  String restoreMergePlays(int count);

  /// No description provided for @restoreMergeSmart.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist smart aggiunta} other{{count} playlist smart aggiunte}}'**
  String restoreMergeSmart(int count);

  /// No description provided for @restoreMergePodcasts.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 podcast aggiunto} other{{count} podcast aggiunti}}'**
  String restoreMergePodcasts(int count);

  /// No description provided for @restoreMergeUnlinked.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 ascolto non collegato} other{{count} ascolti non collegati}}'**
  String restoreMergeUnlinked(int count);

  /// No description provided for @restoreMergeThemesDropped.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 tema personalizzato non aggiunto: limite raggiunto} other{{count} temi personalizzati non aggiunti: limite raggiunto}}'**
  String restoreMergeThemesDropped(int count);

  /// No description provided for @restoreMergeDbUnreadable.
  ///
  /// In it, this message translates to:
  /// **'Il database del backup non si legge: storico, playlist smart e podcast non sono stati uniti.'**
  String get restoreMergeDbUnreadable;

  /// No description provided for @restoreNotFound.
  ///
  /// In it, this message translates to:
  /// **'Brani non trovati'**
  String get restoreNotFound;

  /// No description provided for @restoreCopyList.
  ///
  /// In it, this message translates to:
  /// **'Copia elenco'**
  String get restoreCopyList;

  /// No description provided for @restoreFailed.
  ///
  /// In it, this message translates to:
  /// **'Ripristino non riuscito. Riprova con un altro backup.'**
  String get restoreFailed;

  /// No description provided for @exportAllPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Esporta tutte le playlist'**
  String get exportAllPlaylists;

  /// No description provided for @shareErrIdentity.
  ///
  /// In it, this message translates to:
  /// **'L’identità di questo dispositivo è cambiata: rimuovilo dai fidati e associalo di nuovo.'**
  String get shareErrIdentity;

  /// No description provided for @incomingTrustedTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} (fidato)'**
  String incomingTrustedTitle(String name);

  /// No description provided for @pairAction.
  ///
  /// In it, this message translates to:
  /// **'Associa'**
  String get pairAction;

  /// No description provided for @pairPinTitle.
  ///
  /// In it, this message translates to:
  /// **'Associazione con {name}'**
  String pairPinTitle(String name);

  /// No description provided for @pairPinHint.
  ///
  /// In it, this message translates to:
  /// **'Scrivi il PIN di 6 cifre mostrato su {name}.'**
  String pairPinHint(String name);

  /// No description provided for @pairPinWrong.
  ///
  /// In it, this message translates to:
  /// **'PIN sbagliato. Tentativi rimasti: {count}.'**
  String pairPinWrong(int count);

  /// No description provided for @pairFingerprint.
  ///
  /// In it, this message translates to:
  /// **'Impronta: {fingerprint}'**
  String pairFingerprint(String fingerprint);

  /// No description provided for @pairCompare.
  ///
  /// In it, this message translates to:
  /// **'Controlla che l’impronta sia la stessa sull’altro schermo.'**
  String get pairCompare;

  /// No description provided for @pairRequestTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} vuole associarsi'**
  String pairRequestTitle(String name);

  /// No description provided for @pairRequestBody.
  ///
  /// In it, this message translates to:
  /// **'Scrivi questo PIN sull’altro dispositivo, poi tocca Conferma.'**
  String get pairRequestBody;

  /// No description provided for @pairConfirm.
  ///
  /// In it, this message translates to:
  /// **'Conferma'**
  String get pairConfirm;

  /// No description provided for @pairDone.
  ///
  /// In it, this message translates to:
  /// **'Associato con {name}'**
  String pairDone(String name);

  /// No description provided for @pairBlocked.
  ///
  /// In it, this message translates to:
  /// **'Troppi tentativi sbagliati: riprova più tardi.'**
  String get pairBlocked;

  /// No description provided for @pairRejected.
  ///
  /// In it, this message translates to:
  /// **'Associazione rifiutata.'**
  String get pairRejected;

  /// No description provided for @pairExpired.
  ///
  /// In it, this message translates to:
  /// **'Richiesta scaduta: riprova.'**
  String get pairExpired;

  /// No description provided for @pairFailed.
  ///
  /// In it, this message translates to:
  /// **'Associazione non riuscita. Controlla la connessione e riprova.'**
  String get pairFailed;

  /// No description provided for @syncDevice.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza playlist'**
  String get syncDevice;

  /// No description provided for @syncUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Il dispositivo non è visibile sulla rete locale.'**
  String get syncUnreachable;

  /// No description provided for @syncFailed.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzazione non riuscita. Riprova.'**
  String get syncFailed;

  /// No description provided for @syncAsked.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessuno dei brani è sull’altro dispositivo} one{Richiesta inviata: 1 brano in arrivo} other{Richiesta inviata: {count} brani in arrivo}}'**
  String syncAsked(int count);

  /// No description provided for @translateLyrics.
  ///
  /// In it, this message translates to:
  /// **'Traduci'**
  String get translateLyrics;

  /// No description provided for @translateLyricsFrom.
  ///
  /// In it, this message translates to:
  /// **'Lingua del testo'**
  String get translateLyricsFrom;

  /// No description provided for @translateLyricsHint.
  ///
  /// In it, this message translates to:
  /// **'Traduzione sul telefono, nessun testo viene inviato in rete.'**
  String get translateLyricsHint;

  /// No description provided for @translateRemove.
  ///
  /// In it, this message translates to:
  /// **'Mostra solo l’originale'**
  String get translateRemove;

  /// No description provided for @translateDownloadTitle.
  ///
  /// In it, this message translates to:
  /// **'Scaricare il modello {language}?'**
  String translateDownloadTitle(String language);

  /// No description provided for @translateDownloadBody.
  ///
  /// In it, this message translates to:
  /// **'Servono circa {mb} MB per ogni lingua, meglio con il Wi-Fi. Si scarica una volta sola e poi funziona anche offline.'**
  String translateDownloadBody(int mb);

  /// No description provided for @translateDownload.
  ///
  /// In it, this message translates to:
  /// **'Scarica'**
  String get translateDownload;

  /// No description provided for @translateDownloading.
  ///
  /// In it, this message translates to:
  /// **'Scarico il modello {language}…'**
  String translateDownloading(String language);

  /// No description provided for @translateDownloadFailed.
  ///
  /// In it, this message translates to:
  /// **'Modello non scaricato. Controlla la connessione e lo spazio.'**
  String get translateDownloadFailed;

  /// No description provided for @translateFailed.
  ///
  /// In it, this message translates to:
  /// **'Traduzione non riuscita. Controlla la connessione e riprova.'**
  String get translateFailed;

  /// No description provided for @translateSameLanguage.
  ///
  /// In it, this message translates to:
  /// **'Il testo è già in questa lingua.'**
  String get translateSameLanguage;

  /// No description provided for @translationModels.
  ///
  /// In it, this message translates to:
  /// **'Modelli di traduzione'**
  String get translationModels;

  /// No description provided for @scanCode.
  ///
  /// In it, this message translates to:
  /// **'Scansiona codice'**
  String get scanCode;

  /// No description provided for @scanTitle.
  ///
  /// In it, this message translates to:
  /// **'Inquadra il codice QR'**
  String get scanTitle;

  /// No description provided for @scanNotCodecore.
  ///
  /// In it, this message translates to:
  /// **'Questo codice non è di FreeKmusic.'**
  String get scanNotCodecore;

  /// No description provided for @scanCameraDenied.
  ///
  /// In it, this message translates to:
  /// **'Serve il permesso della fotocamera per leggere il codice.'**
  String get scanCameraDenied;

  /// No description provided for @scanOpenSettings.
  ///
  /// In it, this message translates to:
  /// **'Apri impostazioni'**
  String get scanOpenSettings;

  /// No description provided for @ownFingerprint.
  ///
  /// In it, this message translates to:
  /// **'Codice di controllo di questo dispositivo'**
  String get ownFingerprint;

  /// No description provided for @ownFingerprintHint.
  ///
  /// In it, this message translates to:
  /// **'Si confronta con quella mostrata sull’altro schermo quando ci si associa.'**
  String get ownFingerprintHint;

  /// No description provided for @writeTagsToFiles.
  ///
  /// In it, this message translates to:
  /// **'Salva le modifiche dentro i file musicali'**
  String get writeTagsToFiles;

  /// No description provided for @writeTagsToFilesHint.
  ///
  /// In it, this message translates to:
  /// **'Titolo, artista, album, anno, genere e traccia modificati qui vengono scritti anche in MP3, FLAC, M4A e OGG. Di ogni file si conserva l’originale. Spenta di default.'**
  String get writeTagsToFilesHint;

  /// No description provided for @writeTagsAfterDownload.
  ///
  /// In it, this message translates to:
  /// **'Scrivi i tag nei file scaricati'**
  String get writeTagsAfterDownload;

  /// No description provided for @writeTagsAfterDownloadHint.
  ///
  /// In it, this message translates to:
  /// **'Solo nei file che FreeKmusic ha scaricato o ricevuto. L’ISRC resta nell’app.'**
  String get writeTagsAfterDownloadHint;

  /// No description provided for @writeTagsWarnTitle.
  ///
  /// In it, this message translates to:
  /// **'Scrivere le modifiche nei file?'**
  String get writeTagsWarnTitle;

  /// No description provided for @writeTagsWarnBody.
  ///
  /// In it, this message translates to:
  /// **'Salvando una modifica, i tag vengono riscritti anche nel file musicale (MP3, FLAC, M4A, OGG). Si lavora su una copia, si controlla il risultato e il file viene sostituito solo se tutto torna; prima l’originale è salvato in «Copie dei file prima della modifica» (gli ultimi 200 o 2 GB). Copertina, testi e ReplayGain non vengono toccati. Prima di attivare conviene fare un backup della libreria (Impostazioni, Backup).'**
  String get writeTagsWarnBody;

  /// No description provided for @writeTagsEnable.
  ///
  /// In it, this message translates to:
  /// **'Attiva'**
  String get writeTagsEnable;

  /// No description provided for @tagsAlsoInFile.
  ///
  /// In it, this message translates to:
  /// **'Scrivi anche nel file'**
  String get tagsAlsoInFile;

  /// No description provided for @tagsNoWriteUnsupported.
  ///
  /// In it, this message translates to:
  /// **'Formato non modificabile ({format}): cambia solo la libreria'**
  String tagsNoWriteUnsupported(String format);

  /// No description provided for @tagsNoWriteReadOnly.
  ///
  /// In it, this message translates to:
  /// **'File in sola lettura: cambia solo la libreria'**
  String get tagsNoWriteReadOnly;

  /// No description provided for @tagsNoWriteMissing.
  ///
  /// In it, this message translates to:
  /// **'File non trovato: cambia solo la libreria'**
  String get tagsNoWriteMissing;

  /// No description provided for @tagsFileWriteFailed.
  ///
  /// In it, this message translates to:
  /// **'Salvato nella libreria, ma {count, plural, one{1 file non è stato modificato} other{{count} file non sono stati modificati}}: {reason}'**
  String tagsFileWriteFailed(int count, String reason);

  /// No description provided for @tagReasonUnsupported.
  ///
  /// In it, this message translates to:
  /// **'formato non supportato'**
  String get tagReasonUnsupported;

  /// No description provided for @tagReasonNotFound.
  ///
  /// In it, this message translates to:
  /// **'file non trovato'**
  String get tagReasonNotFound;

  /// No description provided for @tagReasonReadOnly.
  ///
  /// In it, this message translates to:
  /// **'file in sola lettura'**
  String get tagReasonReadOnly;

  /// No description provided for @tagReasonVerifyFailed.
  ///
  /// In it, this message translates to:
  /// **'il controllo dopo la scrittura è fallito, il file è rimasto com’era'**
  String get tagReasonVerifyFailed;

  /// No description provided for @tagReasonWriteFailed.
  ///
  /// In it, this message translates to:
  /// **'scrittura non riuscita, il file è rimasto com’era'**
  String get tagReasonWriteFailed;

  /// No description provided for @tagReasonBackupFailed.
  ///
  /// In it, this message translates to:
  /// **'backup dell’originale non riuscito, il file è rimasto com’era'**
  String get tagReasonBackupFailed;

  /// No description provided for @tagReasonIoError.
  ///
  /// In it, this message translates to:
  /// **'errore del disco o dei permessi'**
  String get tagReasonIoError;

  /// No description provided for @tagBackupsTitle.
  ///
  /// In it, this message translates to:
  /// **'Copie dei file prima della modifica'**
  String get tagBackupsTitle;

  /// No description provided for @tagBackupsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Copie dei file prima della modifica} one{Copie dei file prima della modifica (1)} other{Copie dei file prima della modifica ({count})}}'**
  String tagBackupsCount(int count);

  /// No description provided for @tagBackupsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun backup: i file non sono ancora stati riscritti.'**
  String get tagBackupsEmpty;

  /// No description provided for @tagBackupRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina originale'**
  String get tagBackupRestore;

  /// No description provided for @tagBackupRestoreBody.
  ///
  /// In it, this message translates to:
  /// **'Il file «{name}» torna com’era prima della modifica. La libreria tiene le modifiche fatte nell’app.'**
  String tagBackupRestoreBody(String name);

  /// No description provided for @tagBackupRestored.
  ///
  /// In it, this message translates to:
  /// **'Originale ripristinato'**
  String get tagBackupRestored;

  /// No description provided for @tagBackupRestoreFailed.
  ///
  /// In it, this message translates to:
  /// **'Ripristino non riuscito: {reason}'**
  String tagBackupRestoreFailed(String reason);

  /// No description provided for @tagBackupDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina backup'**
  String get tagBackupDelete;

  /// No description provided for @tagBackupDeleteBody.
  ///
  /// In it, this message translates to:
  /// **'Non potrai più riportare il file a com’era prima della modifica.'**
  String get tagBackupDeleteBody;

  /// No description provided for @tagBackupDeleted.
  ///
  /// In it, this message translates to:
  /// **'Backup eliminato'**
  String get tagBackupDeleted;

  /// No description provided for @deleteFromDevice.
  ///
  /// In it, this message translates to:
  /// **'Elimina dal dispositivo'**
  String get deleteFromDevice;

  /// No description provided for @deleteTrackTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare «{title}»?'**
  String deleteTrackTitle(String title);

  /// No description provided for @deleteTrackBody.
  ///
  /// In it, this message translates to:
  /// **'Il file viene eliminato dal dispositivo e il brano sparisce dalla libreria, dalle playlist, dai preferiti e dalla cronologia. Non si può annullare.'**
  String get deleteTrackBody;

  /// No description provided for @deleteTracksTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Eliminare 1 brano?} other{Eliminare {count} brani?}}'**
  String deleteTracksTitle(int count);

  /// No description provided for @deleteTracksBody.
  ///
  /// In it, this message translates to:
  /// **'I file vengono eliminati dal dispositivo e i brani spariscono dalla libreria, dalle playlist, dai preferiti e dalla cronologia. Non si può annullare.'**
  String get deleteTracksBody;

  /// No description provided for @deleteConfirm.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get deleteConfirm;

  /// No description provided for @trackDeleted.
  ///
  /// In it, this message translates to:
  /// **'Brano eliminato'**
  String get trackDeleted;

  /// No description provided for @trackDeleteFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile eliminare il file: {reason}'**
  String trackDeleteFailed(String reason);

  /// No description provided for @tracksDeleted.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano eliminato} other{{count} brani eliminati}}'**
  String tracksDeleted(int count);

  /// No description provided for @tracksDeletedSome.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano eliminato} other{{count} brani eliminati}}, {failed} non eliminati'**
  String tracksDeletedSome(int count, int failed);

  /// No description provided for @trackDeleteRefused.
  ///
  /// In it, this message translates to:
  /// **'Android non ha permesso di eliminare il file'**
  String get trackDeleteRefused;

  /// No description provided for @reviewRetryStarted.
  ///
  /// In it, this message translates to:
  /// **'Ricerca avviata per {count, plural, one{1 brano} other{{count} brani}}'**
  String reviewRetryStarted(int count);

  /// No description provided for @reviewDismissed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso dall’elenco} other{{count} brani rimossi dall’elenco}}'**
  String reviewDismissed(int count);

  /// No description provided for @activitySecondOpinion.
  ///
  /// In it, this message translates to:
  /// **'Secondo parere: {done} di {total}'**
  String activitySecondOpinion(int done, int total);

  /// No description provided for @secondOpinionLogTitle.
  ///
  /// In it, this message translates to:
  /// **'Secondo parere'**
  String get secondOpinionLogTitle;

  /// No description provided for @secondOpinionLogEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano controllato'**
  String get secondOpinionLogEmpty;

  /// No description provided for @secondOpinionConfirmed.
  ///
  /// In it, this message translates to:
  /// **'Confermato, niente da aggiungere'**
  String get secondOpinionConfirmed;

  /// No description provided for @secondOpinionConfirmedFields.
  ///
  /// In it, this message translates to:
  /// **'Confermato, aggiunto: {fields}'**
  String secondOpinionConfirmedFields(String fields);

  /// No description provided for @secondOpinionNotConfirmed.
  ///
  /// In it, this message translates to:
  /// **'Non confermato'**
  String get secondOpinionNotConfirmed;

  /// No description provided for @secondOpinionNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete non disponibile, da riprovare'**
  String get secondOpinionNetwork;

  /// No description provided for @secondOpinionThrottled.
  ///
  /// In it, this message translates to:
  /// **'YouTube Music ha chiesto di rallentare'**
  String get secondOpinionThrottled;

  /// No description provided for @sourceYoutubeMusic.
  ///
  /// In it, this message translates to:
  /// **'Fonte: YouTube Music'**
  String get sourceYoutubeMusic;

  /// No description provided for @curiositySourceDiscogs.
  ///
  /// In it, this message translates to:
  /// **'Dall’album, da Discogs'**
  String get curiositySourceDiscogs;

  /// No description provided for @navMemory.
  ///
  /// In it, this message translates to:
  /// **'Memoria'**
  String get navMemory;

  /// No description provided for @memoryMusicLabel.
  ///
  /// In it, this message translates to:
  /// **'Musica'**
  String get memoryMusicLabel;

  /// No description provided for @memoryOtherLabel.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get memoryOtherLabel;

  /// No description provided for @memoryFreeLabel.
  ///
  /// In it, this message translates to:
  /// **'Libero'**
  String get memoryFreeLabel;

  /// No description provided for @memoryDeviceLine.
  ///
  /// In it, this message translates to:
  /// **'{free} liberi su {total}'**
  String memoryDeviceLine(String free, String total);

  /// No description provided for @memoryPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Playlist'**
  String get memoryPlaylists;

  /// No description provided for @memoryPlaylistsNote.
  ///
  /// In it, this message translates to:
  /// **'Un brano presente in più playlist conta in ognuna: la somma può superare il totale.'**
  String get memoryPlaylistsNote;

  /// No description provided for @memoryByFormat.
  ///
  /// In it, this message translates to:
  /// **'Formati'**
  String get memoryByFormat;

  /// No description provided for @memoryByFolder.
  ///
  /// In it, this message translates to:
  /// **'Cartelle'**
  String get memoryByFolder;

  /// No description provided for @memoryNoFolder.
  ///
  /// In it, this message translates to:
  /// **'Fuori dalle cartelle'**
  String get memoryNoFolder;

  /// No description provided for @memoryHeaviest.
  ///
  /// In it, this message translates to:
  /// **'I più pesanti'**
  String get memoryHeaviest;

  /// No description provided for @memoryHeaviestTracks.
  ///
  /// In it, this message translates to:
  /// **'Brani'**
  String get memoryHeaviestTracks;

  /// No description provided for @memoryHeaviestAlbums.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get memoryHeaviestAlbums;

  /// No description provided for @memoryNeverPlayed.
  ///
  /// In it, this message translates to:
  /// **'Mai ascoltati'**
  String get memoryNeverPlayed;

  /// No description provided for @memoryNeverPlayedHint.
  ///
  /// In it, this message translates to:
  /// **'Brani senza nemmeno un ascolto. Selezionane alcuni per eliminarli dal dispositivo.'**
  String get memoryNeverPlayedHint;

  /// No description provided for @memoryNeverPlayedNone.
  ///
  /// In it, this message translates to:
  /// **'Hai ascoltato tutta la musica'**
  String get memoryNeverPlayedNone;

  /// No description provided for @memoryAppData.
  ///
  /// In it, this message translates to:
  /// **'Dati dell’app'**
  String get memoryAppData;

  /// No description provided for @memoryCovers.
  ///
  /// In it, this message translates to:
  /// **'Copertine'**
  String get memoryCovers;

  /// No description provided for @memoryDatabase.
  ///
  /// In it, this message translates to:
  /// **'Libreria'**
  String get memoryDatabase;

  /// No description provided for @memoryImageMemory.
  ///
  /// In it, this message translates to:
  /// **'Immagini in memoria'**
  String get memoryImageMemory;

  /// No description provided for @memoryJamCache.
  ///
  /// In it, this message translates to:
  /// **'Cache Jam'**
  String get memoryJamCache;

  /// No description provided for @memorySearchCache.
  ///
  /// In it, this message translates to:
  /// **'Cache delle ricerche'**
  String get memorySearchCache;

  /// No description provided for @memoryCatalogCache.
  ///
  /// In it, this message translates to:
  /// **'Catalogo online'**
  String get memoryCatalogCache;

  /// No description provided for @memoryBlurCopies.
  ///
  /// In it, this message translates to:
  /// **'Sfondi sfocati'**
  String get memoryBlurCopies;

  /// No description provided for @memoryTagBackups.
  ///
  /// In it, this message translates to:
  /// **'Copie dei file prima della modifica'**
  String get memoryTagBackups;

  /// No description provided for @memoryLog.
  ///
  /// In it, this message translates to:
  /// **'File di diagnostica'**
  String get memoryLog;

  /// No description provided for @memoryPodcasts.
  ///
  /// In it, this message translates to:
  /// **'Episodi dei podcast'**
  String get memoryPodcasts;

  /// No description provided for @memoryCleared.
  ///
  /// In it, this message translates to:
  /// **'Liberati {size}'**
  String memoryCleared(String size);

  /// No description provided for @memoryClearedJamKept.
  ///
  /// In it, this message translates to:
  /// **'Liberati {size}. La cache Jam è in uso e non è stata toccata'**
  String memoryClearedJamKept(String size);

  /// No description provided for @memoryClearFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile svuotare la cache. Riprova.'**
  String get memoryClearFailed;

  /// No description provided for @memoryOfMusic.
  ///
  /// In it, this message translates to:
  /// **'di musica'**
  String get memoryOfMusic;

  /// No description provided for @memoryShowAll.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti'**
  String get memoryShowAll;

  /// No description provided for @memoryCache.
  ///
  /// In it, this message translates to:
  /// **'Cache'**
  String get memoryCache;

  /// No description provided for @memoryCacheHint.
  ///
  /// In it, this message translates to:
  /// **'Immagini, ricerche, Jam'**
  String get memoryCacheHint;

  /// No description provided for @memoryDatabaseHint.
  ///
  /// In it, this message translates to:
  /// **'Il database con brani e ascolti'**
  String get memoryDatabaseHint;

  /// No description provided for @memoryTagBackupsHint.
  ///
  /// In it, this message translates to:
  /// **'Prima di ogni modifica ai file'**
  String get memoryTagBackupsHint;

  /// No description provided for @memoryTinyNote.
  ///
  /// In it, this message translates to:
  /// **'I dati sotto 1 MB non sono elencati.'**
  String get memoryTinyNote;

  /// No description provided for @memoryTools.
  ///
  /// In it, this message translates to:
  /// **'Strumenti'**
  String get memoryTools;

  /// No description provided for @memoryUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Non disponibile'**
  String get memoryUnavailable;

  /// No description provided for @ytmArtistWithAudience.
  ///
  /// In it, this message translates to:
  /// **'Artista, {audience}'**
  String ytmArtistWithAudience(String audience);

  /// No description provided for @ytmOffline.
  ///
  /// In it, this message translates to:
  /// **'Non in linea, dati del {date}'**
  String ytmOffline(String date);

  /// No description provided for @ytmArtistNotFound.
  ///
  /// In it, this message translates to:
  /// **'Artista non trovato'**
  String get ytmArtistNotFound;

  /// No description provided for @ytmPageUnreadable.
  ///
  /// In it, this message translates to:
  /// **'La pagina non si legge (YouTube ha cambiato qualcosa)'**
  String get ytmPageUnreadable;

  /// No description provided for @ytmArtistUnreadable.
  ///
  /// In it, this message translates to:
  /// **'La pagina dell’artista non si legge (YouTube ha cambiato qualcosa)'**
  String get ytmArtistUnreadable;

  /// No description provided for @ytmSearchSongsOf.
  ///
  /// In it, this message translates to:
  /// **'Cerca i brani di {name}'**
  String ytmSearchSongsOf(String name);

  /// No description provided for @ytmInYourLibrary.
  ///
  /// In it, this message translates to:
  /// **'Nella tua libreria'**
  String get ytmInYourLibrary;

  /// No description provided for @ytmAbout.
  ///
  /// In it, this message translates to:
  /// **'Informazioni'**
  String get ytmAbout;

  /// No description provided for @ytmMore.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get ytmMore;

  /// No description provided for @ytmLess.
  ///
  /// In it, this message translates to:
  /// **'Meno'**
  String get ytmLess;

  /// No description provided for @ytmDownloadAlbum.
  ///
  /// In it, this message translates to:
  /// **'Scarica album'**
  String get ytmDownloadAlbum;

  /// No description provided for @ytmDownloadAlbumTitle.
  ///
  /// In it, this message translates to:
  /// **'Scaricare «{album}»?'**
  String ytmDownloadAlbumTitle(String album);

  /// No description provided for @ytmAlbumConfirmBody.
  ///
  /// In it, this message translates to:
  /// **'{tracks, plural, one{1 brano} other{{tracks} brani}}, {duration}, circa {size}'**
  String ytmAlbumConfirmBody(int tracks, String duration, String size);

  /// No description provided for @ytmAlbumConfirmOwned.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano è già in libreria e verrà collegato} other{{count} brani sono già in libreria e verranno collegati}}'**
  String ytmAlbumConfirmOwned(int count);

  /// No description provided for @ytmAlbumStarted.
  ///
  /// In it, this message translates to:
  /// **'Importazione «{name}» avviata'**
  String ytmAlbumStarted(String name);

  /// No description provided for @ytmShowImport.
  ///
  /// In it, this message translates to:
  /// **'Mostra'**
  String get ytmShowImport;

  /// No description provided for @ytmOnYoutubeMusic.
  ///
  /// In it, this message translates to:
  /// **'Su YouTube Music'**
  String get ytmOnYoutubeMusic;

  /// No description provided for @ytmArtistOnYoutubeMusic.
  ///
  /// In it, this message translates to:
  /// **'Artista su YouTube Music'**
  String get ytmArtistOnYoutubeMusic;

  /// No description provided for @ytmSearchingArtist.
  ///
  /// In it, this message translates to:
  /// **'Cerco su YouTube Music…'**
  String get ytmSearchingArtist;

  /// No description provided for @ytmPickArtist.
  ///
  /// In it, this message translates to:
  /// **'Quale artista?'**
  String get ytmPickArtist;

  /// No description provided for @ytmArtistNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun artista trovato su YouTube Music'**
  String get ytmArtistNone;

  /// No description provided for @suggestedBadge.
  ///
  /// In it, this message translates to:
  /// **'Suggerito'**
  String get suggestedBadge;

  /// No description provided for @suggestedSimilarTo.
  ///
  /// In it, this message translates to:
  /// **'Suggerito: simile a «{seed}»'**
  String suggestedSimilarTo(String seed);

  /// No description provided for @suggestionDownloadStarted.
  ///
  /// In it, this message translates to:
  /// **'Download avviato'**
  String get suggestionDownloadStarted;

  /// No description provided for @suggestionAddWhenDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Lo scarico e lo aggiungo a «{name}»'**
  String suggestionAddWhenDownloaded(String name);

  /// No description provided for @dislikesTitle.
  ///
  /// In it, this message translates to:
  /// **'Brani e artisti esclusi'**
  String get dislikesTitle;

  /// No description provided for @dislikesHint.
  ///
  /// In it, this message translates to:
  /// **'Cosa non vuoi tra i suggeriti. I brani possono tornare solo se molto vicini a ciò che ascolti; gli artisti mai più.'**
  String get dislikesHint;

  /// No description provided for @dislikesTracksTab.
  ///
  /// In it, this message translates to:
  /// **'Brani {count}'**
  String dislikesTracksTab(int count);

  /// No description provided for @dislikesArtistsTab.
  ///
  /// In it, this message translates to:
  /// **'Artisti {count}'**
  String dislikesArtistsTab(int count);

  /// No description provided for @dislikesEmptyTracks.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano escluso'**
  String get dislikesEmptyTracks;

  /// No description provided for @dislikesEmptyArtists.
  ///
  /// In it, this message translates to:
  /// **'Nessun artista escluso'**
  String get dislikesEmptyArtists;

  /// No description provided for @dislikesEmptyHint.
  ///
  /// In it, this message translates to:
  /// **'Quando tocchi «Non mi piace» su un suggerito, lo trovi qui e puoi rimuoverlo.'**
  String get dislikesEmptyHint;

  /// No description provided for @dislikesRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi'**
  String get dislikesRemove;

  /// No description provided for @dislikesRemoveLabel.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi «{name}» dai non mi piace'**
  String dislikesRemoveLabel(String name);

  /// No description provided for @dislikesRemoved.
  ///
  /// In it, this message translates to:
  /// **'«{name}» rimosso dai non mi piace'**
  String dislikesRemoved(String name);

  /// No description provided for @dislikesTileHint.
  ///
  /// In it, this message translates to:
  /// **'Quelli che hai segnato «Non mi piace»'**
  String get dislikesTileHint;

  /// No description provided for @suggestionDislike.
  ///
  /// In it, this message translates to:
  /// **'Non mi piace'**
  String get suggestionDislike;

  /// No description provided for @suggestionDisliked.
  ///
  /// In it, this message translates to:
  /// **'Non te lo suggerirò più'**
  String get suggestionDisliked;

  /// No description provided for @removeFromQueueAction.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalla coda'**
  String get removeFromQueueAction;

  /// No description provided for @shuffleModeOff.
  ///
  /// In it, this message translates to:
  /// **'Casuale: spenta'**
  String get shuffleModeOff;

  /// No description provided for @shuffleModeOn.
  ///
  /// In it, this message translates to:
  /// **'Casuale: attiva'**
  String get shuffleModeOn;

  /// No description provided for @shuffleModePlus.
  ///
  /// In it, this message translates to:
  /// **'Casuale+: attiva (premi a lungo per le impostazioni)'**
  String get shuffleModePlus;

  /// No description provided for @shufflePlusTitle.
  ///
  /// In it, this message translates to:
  /// **'Casuale+'**
  String get shufflePlusTitle;

  /// No description provided for @shufflePlusNote.
  ///
  /// In it, this message translates to:
  /// **'Si attiva dal pulsante shuffle (terzo tocco). Non disponibile per album in streaming, Jam e radio'**
  String get shufflePlusNote;

  /// No description provided for @shufflePlusEvery.
  ///
  /// In it, this message translates to:
  /// **'Un suggerito ogni {n} brani'**
  String shufflePlusEvery(int n);

  /// No description provided for @shufflePlusData.
  ///
  /// In it, this message translates to:
  /// **'Consumo stimato: circa 15 MB all’ora con un suggerito ogni 4 brani.'**
  String get shufflePlusData;

  /// No description provided for @shufflePlusActive.
  ///
  /// In it, this message translates to:
  /// **'Attivo: i suggeriti arrivano mentre ascolti.'**
  String get shufflePlusActive;

  /// No description provided for @shufflePlusOff.
  ///
  /// In it, this message translates to:
  /// **'Spento: la casuale resta normale.'**
  String get shufflePlusOff;

  /// No description provided for @shufflePlusBlockJam.
  ///
  /// In it, this message translates to:
  /// **'Non attivo durante una Jam'**
  String get shufflePlusBlockJam;

  /// No description provided for @shufflePlusBlockShort.
  ///
  /// In it, this message translates to:
  /// **'Serve una lista di almeno 5 brani'**
  String get shufflePlusBlockShort;

  /// No description provided for @shufflePlusBlockNoTool.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp non disponibile'**
  String get shufflePlusBlockNoTool;

  /// No description provided for @shufflePlusBlockMetered.
  ///
  /// In it, this message translates to:
  /// **'In pausa: dati mobili'**
  String get shufflePlusBlockMetered;

  /// No description provided for @shufflePlusBlockStopped.
  ///
  /// In it, this message translates to:
  /// **'Spento fino al riavvio: troppi errori di riproduzione'**
  String get shufflePlusBlockStopped;

  /// No description provided for @shufflePlusBlockOnline.
  ///
  /// In it, this message translates to:
  /// **'Non disponibile per un album in streaming'**
  String get shufflePlusBlockOnline;

  /// No description provided for @shufflePlusBlockRadio.
  ///
  /// In it, this message translates to:
  /// **'Non disponibile con la radio'**
  String get shufflePlusBlockRadio;

  /// No description provided for @shufflePlusNoticeRateLimited.
  ///
  /// In it, this message translates to:
  /// **'YouTube chiede di rallentare: i suggeriti sono in pausa per 15 minuti'**
  String get shufflePlusNoticeRateLimited;

  /// No description provided for @shufflePlusNoticeTooManyErrors.
  ///
  /// In it, this message translates to:
  /// **'Troppi errori di riproduzione: i suggeriti sono spenti fino al riavvio'**
  String get shufflePlusNoticeTooManyErrors;

  /// No description provided for @suggestionsRecentTitle.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti recenti'**
  String get suggestionsRecentTitle;

  /// No description provided for @suggestionsRecentEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun suggerito per ora. Compaiono qui quando usi Casuale+.'**
  String get suggestionsRecentEmpty;

  /// No description provided for @suggestionsClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota suggeriti'**
  String get suggestionsClear;

  /// No description provided for @suggestionsClearBody.
  ///
  /// In it, this message translates to:
  /// **'Dimentica i suggeriti e i «Non mi piace»: potranno tornare.'**
  String get suggestionsClearBody;

  /// No description provided for @suggestionsRowNote.
  ///
  /// In it, this message translates to:
  /// **'simile a «{seed}», {outcome}'**
  String suggestionsRowNote(String seed, String outcome);

  /// No description provided for @suggestionOutcomeQueued.
  ///
  /// In it, this message translates to:
  /// **'In coda'**
  String get suggestionOutcomeQueued;

  /// No description provided for @suggestionOutcomeSkipped.
  ///
  /// In it, this message translates to:
  /// **'Saltato'**
  String get suggestionOutcomeSkipped;

  /// No description provided for @suggestionOutcomeHeard.
  ///
  /// In it, this message translates to:
  /// **'Ascoltato'**
  String get suggestionOutcomeHeard;

  /// No description provided for @suggestionOutcomeDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Scaricato'**
  String get suggestionOutcomeDownloaded;

  /// No description provided for @suggestionOutcomeDisliked.
  ///
  /// In it, this message translates to:
  /// **'Non mi piace'**
  String get suggestionOutcomeDisliked;

  /// No description provided for @memorySuggestions.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti di Casuale+'**
  String get memorySuggestions;

  /// No description provided for @searchOnline.
  ///
  /// In it, this message translates to:
  /// **'Cerca «{query}» online'**
  String searchOnline(String query);

  /// No description provided for @onlineBestResults.
  ///
  /// In it, this message translates to:
  /// **'Migliori risultati'**
  String get onlineBestResults;

  /// No description provided for @onlineOthersChip.
  ///
  /// In it, this message translates to:
  /// **'Altri risultati ({count})'**
  String onlineOthersChip(int count);

  /// No description provided for @onlineNoneSure.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato sicuro'**
  String get onlineNoneSure;

  /// No description provided for @onlineInLibrary.
  ///
  /// In it, this message translates to:
  /// **'Nella tua libreria'**
  String get onlineInLibrary;

  /// No description provided for @onlineShowAllCount.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti ({count})'**
  String onlineShowAllCount(int count);

  /// No description provided for @onlineArtistSongs.
  ///
  /// In it, this message translates to:
  /// **'Brani di {artist}'**
  String onlineArtistSongs(String artist);

  /// No description provided for @onlineFilterAll.
  ///
  /// In it, this message translates to:
  /// **'Tutte'**
  String get onlineFilterAll;

  /// No description provided for @onlineFromSource.
  ///
  /// In it, this message translates to:
  /// **'Da {source}'**
  String onlineFromSource(String source);

  /// No description provided for @onlineAlsoVideo.
  ///
  /// In it, this message translates to:
  /// **'anche come video'**
  String get onlineAlsoVideo;

  /// No description provided for @onlineListenVideo.
  ///
  /// In it, this message translates to:
  /// **'Ascolta il video'**
  String get onlineListenVideo;

  /// No description provided for @onlineNoticeRateLimited.
  ///
  /// In it, this message translates to:
  /// **'{source} chiede una pausa: risultati solo da {other}'**
  String onlineNoticeRateLimited(String source, String other);

  /// No description provided for @onlineNoticeFailed.
  ///
  /// In it, this message translates to:
  /// **'{source} non ha risposto: risultati solo da {other}'**
  String onlineNoticeFailed(String source, String other);

  /// No description provided for @radioTitle.
  ///
  /// In it, this message translates to:
  /// **'Radio'**
  String get radioTitle;

  /// No description provided for @radioLibrarySubtitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessuna radio salvata} one{1 radio salvata} other{{count} radio salvate}}'**
  String radioLibrarySubtitle(int count);

  /// No description provided for @radioSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca una radio'**
  String get radioSearchHint;

  /// No description provided for @radioOnlyCountry.
  ///
  /// In it, this message translates to:
  /// **'Solo {country}'**
  String radioOnlyCountry(String country);

  /// No description provided for @radioMine.
  ///
  /// In it, this message translates to:
  /// **'Radio salvate'**
  String get radioMine;

  /// No description provided for @radioNearYou.
  ///
  /// In it, this message translates to:
  /// **'Vicino a me'**
  String get radioNearYou;

  /// No description provided for @radioGenres.
  ///
  /// In it, this message translates to:
  /// **'Generi'**
  String get radioGenres;

  /// No description provided for @radioTopListened.
  ///
  /// In it, this message translates to:
  /// **'Le più ascoltate'**
  String get radioTopListened;

  /// No description provided for @radioChooseRegion.
  ///
  /// In it, this message translates to:
  /// **'Scegli la regione'**
  String get radioChooseRegion;

  /// No description provided for @radioRegionHint.
  ///
  /// In it, this message translates to:
  /// **'Le radio vicine si trovano dal paese e dalla regione che scegli: l’app non usa la tua posizione.'**
  String get radioRegionHint;

  /// No description provided for @radioCountryChip.
  ///
  /// In it, this message translates to:
  /// **'Paese: {country}'**
  String radioCountryChip(String country);

  /// No description provided for @radioChooseCountry.
  ///
  /// In it, this message translates to:
  /// **'Scegli il paese'**
  String get radioChooseCountry;

  /// No description provided for @radioOfflineList.
  ///
  /// In it, this message translates to:
  /// **'Non in linea, elenco del {date}'**
  String radioOfflineList(String date);

  /// No description provided for @radioLoadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a caricare le radio'**
  String get radioLoadFailed;

  /// No description provided for @radioNoResults.
  ///
  /// In it, this message translates to:
  /// **'Nessuna radio trovata'**
  String get radioNoResults;

  /// No description provided for @radioResults.
  ///
  /// In it, this message translates to:
  /// **'Risultati'**
  String get radioResults;

  /// No description provided for @radioSave.
  ///
  /// In it, this message translates to:
  /// **'Salva la radio'**
  String get radioSave;

  /// No description provided for @radioUnsave.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalle radio salvate'**
  String get radioUnsave;

  /// No description provided for @radioSavedDone.
  ///
  /// In it, this message translates to:
  /// **'Radio salvata'**
  String get radioSavedDone;

  /// No description provided for @radioRemovedDone.
  ///
  /// In it, this message translates to:
  /// **'Radio rimossa'**
  String get radioRemovedDone;

  /// No description provided for @radioNotResponding.
  ///
  /// In it, this message translates to:
  /// **'non risponde'**
  String get radioNotResponding;

  /// No description provided for @radioLive.
  ///
  /// In it, this message translates to:
  /// **'In diretta'**
  String get radioLive;

  /// No description provided for @reasonRadioUnavailable.
  ///
  /// In it, this message translates to:
  /// **'la radio non risponde'**
  String get reasonRadioUnavailable;

  /// No description provided for @radioDataPerHour.
  ///
  /// In it, this message translates to:
  /// **'≈ {mb} MB all’ora'**
  String radioDataPerHour(String mb);

  /// No description provided for @radioSite.
  ///
  /// In it, this message translates to:
  /// **'Sito della radio'**
  String get radioSite;

  /// No description provided for @radioSiteCopied.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo del sito copiato'**
  String get radioSiteCopied;

  /// No description provided for @radioSearchSong.
  ///
  /// In it, this message translates to:
  /// **'Cerca questo brano'**
  String get radioSearchSong;

  /// No description provided for @radioRenameTitle.
  ///
  /// In it, this message translates to:
  /// **'Nome della radio'**
  String get radioRenameTitle;

  /// No description provided for @radioMobileNotice.
  ///
  /// In it, this message translates to:
  /// **'La radio usa circa 1 MB al minuto di dati.'**
  String get radioMobileNotice;

  /// No description provided for @radioAddAddress.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi per indirizzo'**
  String get radioAddAddress;

  /// No description provided for @radioAddName.
  ///
  /// In it, this message translates to:
  /// **'Nome'**
  String get radioAddName;

  /// No description provided for @radioAddUrl.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo dello stream'**
  String get radioAddUrl;

  /// No description provided for @radioAddTest.
  ///
  /// In it, this message translates to:
  /// **'Prova 10 secondi'**
  String get radioAddTest;

  /// No description provided for @radioAddTesting.
  ///
  /// In it, this message translates to:
  /// **'Provo… se la senti, puoi salvarla.'**
  String get radioAddTesting;

  /// No description provided for @radioLinkEmpty.
  ///
  /// In it, this message translates to:
  /// **'Scrivi l’indirizzo dello stream'**
  String get radioLinkEmpty;

  /// No description provided for @radioLinkNotAnAddress.
  ///
  /// In it, this message translates to:
  /// **'Non sembra un indirizzo: scrivilo per intero, per esempio https://…'**
  String get radioLinkNotAnAddress;

  /// No description provided for @radioLinkBadScheme.
  ///
  /// In it, this message translates to:
  /// **'L’indirizzo deve iniziare con http:// o https://'**
  String get radioLinkBadScheme;

  /// No description provided for @radioLinkNoEntries.
  ///
  /// In it, this message translates to:
  /// **'Nel file non c’è nessun indirizzo da ascoltare'**
  String get radioLinkNoEntries;

  /// No description provided for @radioLinkTooBig.
  ///
  /// In it, this message translates to:
  /// **'Il file è troppo grande per essere una lista di radio'**
  String get radioLinkTooBig;

  /// No description provided for @radioLinkFetchFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a scaricare il file. Controlla la connessione e riprova.'**
  String get radioLinkFetchFailed;

  /// No description provided for @radioReorder.
  ///
  /// In it, this message translates to:
  /// **'Trascina per riordinare'**
  String get radioReorder;

  /// No description provided for @radioReorderFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a salvare il nuovo ordine. Riprova.'**
  String get radioReorderFailed;

  /// No description provided for @memoryRadio.
  ///
  /// In it, this message translates to:
  /// **'Radio (elenchi di radio)'**
  String get memoryRadio;

  /// No description provided for @radioGenrePop.
  ///
  /// In it, this message translates to:
  /// **'Pop'**
  String get radioGenrePop;

  /// No description provided for @radioGenreRock.
  ///
  /// In it, this message translates to:
  /// **'Rock'**
  String get radioGenreRock;

  /// No description provided for @radioGenreClassicRock.
  ///
  /// In it, this message translates to:
  /// **'Rock classico'**
  String get radioGenreClassicRock;

  /// No description provided for @radioGenreJazz.
  ///
  /// In it, this message translates to:
  /// **'Jazz'**
  String get radioGenreJazz;

  /// No description provided for @radioGenreBlues.
  ///
  /// In it, this message translates to:
  /// **'Blues'**
  String get radioGenreBlues;

  /// No description provided for @radioGenreClassical.
  ///
  /// In it, this message translates to:
  /// **'Classica'**
  String get radioGenreClassical;

  /// No description provided for @radioGenreDance.
  ///
  /// In it, this message translates to:
  /// **'Dance'**
  String get radioGenreDance;

  /// No description provided for @radioGenreElectronic.
  ///
  /// In it, this message translates to:
  /// **'Elettronica'**
  String get radioGenreElectronic;

  /// No description provided for @radioGenreHouse.
  ///
  /// In it, this message translates to:
  /// **'House'**
  String get radioGenreHouse;

  /// No description provided for @radioGenreHipHop.
  ///
  /// In it, this message translates to:
  /// **'Hip hop'**
  String get radioGenreHipHop;

  /// No description provided for @radioGenreLoFi.
  ///
  /// In it, this message translates to:
  /// **'Lo-fi'**
  String get radioGenreLoFi;

  /// No description provided for @radioGenreChillout.
  ///
  /// In it, this message translates to:
  /// **'Chillout'**
  String get radioGenreChillout;

  /// No description provided for @radioGenreSixties.
  ///
  /// In it, this message translates to:
  /// **'Anni 60'**
  String get radioGenreSixties;

  /// No description provided for @radioGenreSeventies.
  ///
  /// In it, this message translates to:
  /// **'Anni 70'**
  String get radioGenreSeventies;

  /// No description provided for @radioGenreEighties.
  ///
  /// In it, this message translates to:
  /// **'Anni 80'**
  String get radioGenreEighties;

  /// No description provided for @radioGenreNineties.
  ///
  /// In it, this message translates to:
  /// **'Anni 90'**
  String get radioGenreNineties;

  /// No description provided for @radioGenreOldies.
  ///
  /// In it, this message translates to:
  /// **'Oldies'**
  String get radioGenreOldies;

  /// No description provided for @radioGenreMetal.
  ///
  /// In it, this message translates to:
  /// **'Metal'**
  String get radioGenreMetal;

  /// No description provided for @radioGenreReggae.
  ///
  /// In it, this message translates to:
  /// **'Reggae'**
  String get radioGenreReggae;

  /// No description provided for @radioGenreLatin.
  ///
  /// In it, this message translates to:
  /// **'Latina'**
  String get radioGenreLatin;

  /// No description provided for @radioGenreSoul.
  ///
  /// In it, this message translates to:
  /// **'Soul'**
  String get radioGenreSoul;

  /// No description provided for @radioGenreNews.
  ///
  /// In it, this message translates to:
  /// **'Notizie'**
  String get radioGenreNews;

  /// No description provided for @radioGenreTalk.
  ///
  /// In it, this message translates to:
  /// **'Parlato'**
  String get radioGenreTalk;

  /// No description provided for @radioGenreSports.
  ///
  /// In it, this message translates to:
  /// **'Sport'**
  String get radioGenreSports;

  /// No description provided for @newReleasesTitle.
  ///
  /// In it, this message translates to:
  /// **'Nuove uscite'**
  String get newReleasesTitle;

  /// No description provided for @releasesTopArtists.
  ///
  /// In it, this message translates to:
  /// **'Segui in automatico i più ascoltati'**
  String get releasesTopArtists;

  /// No description provided for @releasesTopArtistsHint.
  ///
  /// In it, this message translates to:
  /// **'I 15 artisti più ascoltati negli ultimi 90 giorni, cercati su YouTube Music.'**
  String get releasesTopArtistsHint;

  /// No description provided for @releasesNotify.
  ///
  /// In it, this message translates to:
  /// **'Notifiche delle nuove uscite'**
  String get releasesNotify;

  /// No description provided for @releasesNotifyHint.
  ///
  /// In it, this message translates to:
  /// **'Una al giorno al massimo, su Android e sul computer.'**
  String get releasesNotifyHint;

  /// No description provided for @releasesTopCardTitle.
  ///
  /// In it, this message translates to:
  /// **'Vuoi sapere quando escono brani nuovi dei tuoi artisti più ascoltati?'**
  String get releasesTopCardTitle;

  /// No description provided for @releasesTopCardYes.
  ///
  /// In it, this message translates to:
  /// **'Attiva'**
  String get releasesTopCardYes;

  /// No description provided for @releasesTopCardNo.
  ///
  /// In it, this message translates to:
  /// **'No, grazie'**
  String get releasesTopCardNo;

  /// No description provided for @releasesCheckNow.
  ///
  /// In it, this message translates to:
  /// **'Controlla ora'**
  String get releasesCheckNow;

  /// No description provided for @releasesLastCheck.
  ///
  /// In it, this message translates to:
  /// **'Ultimo controllo: {when}'**
  String releasesLastCheck(String when);

  /// No description provided for @releasesNeverChecked.
  ///
  /// In it, this message translates to:
  /// **'Mai controllato'**
  String get releasesNeverChecked;

  /// No description provided for @releasesPaused.
  ///
  /// In it, this message translates to:
  /// **'YouTube chiede una pausa: riprovo alle {time}'**
  String releasesPaused(String time);

  /// No description provided for @releasesChecking.
  ///
  /// In it, this message translates to:
  /// **'Controllo in corso…'**
  String get releasesChecking;

  /// No description provided for @releasesCheckNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuna nuova uscita'**
  String get releasesCheckNone;

  /// No description provided for @releasesCheckFound.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 nuova uscita} other{{count} nuove uscite}}'**
  String releasesCheckFound(int count);

  /// No description provided for @releasesCantCheck.
  ///
  /// In it, this message translates to:
  /// **'Non posso controllare ora: manca la rete o non segui nessun artista.'**
  String get releasesCantCheck;

  /// No description provided for @releasesChanged.
  ///
  /// In it, this message translates to:
  /// **'YouTube Music ha cambiato formato: riprovo al prossimo giro.'**
  String get releasesChanged;

  /// No description provided for @releasesEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna nuova uscita negli ultimi 90 giorni. Apri la pagina di un artista e tocca «Segui».'**
  String get releasesEmpty;

  /// No description provided for @releasesAllArtists.
  ///
  /// In it, this message translates to:
  /// **'Tutti'**
  String get releasesAllArtists;

  /// No description provided for @releasesFollowedLibrary.
  ///
  /// In it, this message translates to:
  /// **'Artisti seguiti'**
  String get releasesFollowedLibrary;

  /// No description provided for @followedEmpty.
  ///
  /// In it, this message translates to:
  /// **'Non segui ancora nessun artista. Apri la pagina di un artista e tocca «Segui».'**
  String get followedEmpty;

  /// No description provided for @followAction.
  ///
  /// In it, this message translates to:
  /// **'Segui'**
  String get followAction;

  /// No description provided for @followingAction.
  ///
  /// In it, this message translates to:
  /// **'Segui già'**
  String get followingAction;

  /// No description provided for @followStopTitle.
  ///
  /// In it, this message translates to:
  /// **'Smettere di seguire {name}?'**
  String followStopTitle(String name);

  /// No description provided for @followStopBody.
  ///
  /// In it, this message translates to:
  /// **'Non riceverai più le sue nuove uscite.'**
  String get followStopBody;

  /// No description provided for @followStop.
  ///
  /// In it, this message translates to:
  /// **'Smetti di seguire'**
  String get followStop;

  /// No description provided for @followedNow.
  ///
  /// In it, this message translates to:
  /// **'Ora segui {name}'**
  String followedNow(String name);

  /// No description provided for @followMute.
  ///
  /// In it, this message translates to:
  /// **'Silenzia notifiche'**
  String get followMute;

  /// No description provided for @followUnmute.
  ///
  /// In it, this message translates to:
  /// **'Riattiva notifiche'**
  String get followUnmute;

  /// No description provided for @followedTopListened.
  ///
  /// In it, this message translates to:
  /// **'Più ascoltato'**
  String get followedTopListened;

  /// No description provided for @followedToConfirm.
  ///
  /// In it, this message translates to:
  /// **'Da confermare'**
  String get followedToConfirm;

  /// No description provided for @followedNotFound.
  ///
  /// In it, this message translates to:
  /// **'Non trovato'**
  String get followedNotFound;

  /// No description provided for @followedRetry.
  ///
  /// In it, this message translates to:
  /// **'Riprova'**
  String get followedRetry;

  /// No description provided for @releaseAlbumPlain.
  ///
  /// In it, this message translates to:
  /// **'Album'**
  String get releaseAlbumPlain;

  /// No description provided for @releaseSinglePlain.
  ///
  /// In it, this message translates to:
  /// **'Singolo'**
  String get releaseSinglePlain;

  /// No description provided for @releaseVariants.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{e un’altra versione} other{e altre {count} versioni}}'**
  String releaseVariants(int count);

  /// No description provided for @activityReleases.
  ///
  /// In it, this message translates to:
  /// **'Controllo nuove uscite'**
  String get activityReleases;

  /// No description provided for @releaseNotifyOne.
  ///
  /// In it, this message translates to:
  /// **'Nuova uscita: {title} di {artist}'**
  String releaseNotifyOne(String title, String artist);

  /// No description provided for @releaseNotifyMany1.
  ///
  /// In it, this message translates to:
  /// **'{count} nuove uscite: {a}'**
  String releaseNotifyMany1(int count, String a);

  /// No description provided for @releaseNotifyMany2.
  ///
  /// In it, this message translates to:
  /// **'{count} nuove uscite: {a} e {b}'**
  String releaseNotifyMany2(int count, String a, String b);

  /// No description provided for @releaseNotifyManyMore.
  ///
  /// In it, this message translates to:
  /// **'{count} nuove uscite: {a}, {b} e altri {others}'**
  String releaseNotifyManyMore(int count, String a, String b, int others);

  /// No description provided for @releaseNotifyShow.
  ///
  /// In it, this message translates to:
  /// **'Mostra'**
  String get releaseNotifyShow;

  /// No description provided for @reportIssue.
  ///
  /// In it, this message translates to:
  /// **'Segnala un problema'**
  String get reportIssue;

  /// No description provided for @reportIssueHint.
  ///
  /// In it, this message translates to:
  /// **'Apre GitHub con il testo già pronto'**
  String get reportIssueHint;

  /// No description provided for @reportKindBug.
  ///
  /// In it, this message translates to:
  /// **'Difetto'**
  String get reportKindBug;

  /// No description provided for @reportKindIdea.
  ///
  /// In it, this message translates to:
  /// **'Idea'**
  String get reportKindIdea;

  /// No description provided for @reportTitleLabel.
  ///
  /// In it, this message translates to:
  /// **'Titolo'**
  String get reportTitleLabel;

  /// No description provided for @reportDescLabel.
  ///
  /// In it, this message translates to:
  /// **'Descrizione'**
  String get reportDescLabel;

  /// No description provided for @reportDescHelper.
  ///
  /// In it, this message translates to:
  /// **'Cosa è successo e come riprodurlo (almeno {n} caratteri)'**
  String reportDescHelper(int n);

  /// No description provided for @reportAttach.
  ///
  /// In it, this message translates to:
  /// **'Allega informazioni tecniche'**
  String get reportAttach;

  /// No description provided for @reportAttachPreview.
  ///
  /// In it, this message translates to:
  /// **'Verrà inviato esattamente questo:'**
  String get reportAttachPreview;

  /// No description provided for @reportOpen.
  ///
  /// In it, this message translates to:
  /// **'Apri su GitHub'**
  String get reportOpen;

  /// No description provided for @reportCopy.
  ///
  /// In it, this message translates to:
  /// **'Copia testo'**
  String get reportCopy;

  /// No description provided for @reportCopied.
  ///
  /// In it, this message translates to:
  /// **'Testo copiato'**
  String get reportCopied;

  /// No description provided for @reportGithubNote.
  ///
  /// In it, this message translates to:
  /// **'Serve un account GitHub; senza, copia il testo e mandalo come preferisci.'**
  String get reportGithubNote;

  /// No description provided for @reportOpenFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile aprire il browser: il testo è stato copiato'**
  String get reportOpenFailed;

  /// No description provided for @reportSend.
  ///
  /// In it, this message translates to:
  /// **'Invia'**
  String get reportSend;

  /// No description provided for @reportSending.
  ///
  /// In it, this message translates to:
  /// **'Invio in corso'**
  String get reportSending;

  /// No description provided for @reportSent.
  ///
  /// In it, this message translates to:
  /// **'Segnalazione inviata, grazie. La trovi qui:'**
  String get reportSent;

  /// No description provided for @reportOpenSent.
  ///
  /// In it, this message translates to:
  /// **'Apri la segnalazione'**
  String get reportOpenSent;

  /// No description provided for @reportSendFailed.
  ///
  /// In it, this message translates to:
  /// **'Invio non riuscito. Copia il testo, oppure aprilo su GitHub.'**
  String get reportSendFailed;

  /// No description provided for @reportLogShortened.
  ///
  /// In it, this message translates to:
  /// **'La diagnostica è stata accorciata per stare nei limiti dell’invio.'**
  String get reportLogShortened;

  /// No description provided for @reportSendRateLimited.
  ///
  /// In it, this message translates to:
  /// **'Troppi invii di recente: riprova fra un’ora, oppure copia il testo.'**
  String get reportSendRateLimited;

  /// No description provided for @reportSendUnsure.
  ///
  /// In it, this message translates to:
  /// **'Nessuna risposta: la segnalazione potrebbe essere già arrivata. Controlla su GitHub prima di riprovare, oppure copia il testo.'**
  String get reportSendUnsure;

  /// No description provided for @reportAnonNote.
  ///
  /// In it, this message translates to:
  /// **'Invio anonimo: crea subito una segnalazione pubblica su GitHub; il servizio intermedio vede l’indirizzo IP (GitHub no), nessun account richiesto.'**
  String get reportAnonNote;

  /// No description provided for @reportWhyDisabled.
  ///
  /// In it, this message translates to:
  /// **'Per inviare scrivi un titolo e una descrizione di almeno {n} caratteri.'**
  String reportWhyDisabled(int n);

  /// No description provided for @reportWhyDisabledCopy.
  ///
  /// In it, this message translates to:
  /// **'Per copiare scrivi un titolo e una descrizione di almeno {n} caratteri.'**
  String reportWhyDisabledCopy(int n);

  /// No description provided for @reportNoLog.
  ///
  /// In it, this message translates to:
  /// **'Nessun avviso o errore recente nel File di diagnostica'**
  String get reportNoLog;

  /// No description provided for @iconAskTitle.
  ///
  /// In it, this message translates to:
  /// **'Cambiare anche l’icona dell’app?'**
  String get iconAskTitle;

  /// No description provided for @iconProblems.
  ///
  /// In it, this message translates to:
  /// **'L’icona cambia quando esci dall’app. Possibili problemi:\n• il launcher può metterci qualche secondo ad aggiornarla, o mostrare per un attimo due icone o nessuna;\n• su alcuni launcher l’icona sulla schermata Home viene rimossa o spostata e va rimessa a mano (i widget restano);\n• le scorciatoie sulla Home create con la vecchia icona possono smettere di funzionare;\n• l’app può sparire per un attimo dalle app recenti;\n• raramente Android chiude l’app e la musica si ferma.\nSul computer l’icona non cambia.'**
  String get iconProblems;

  /// No description provided for @iconChange.
  ///
  /// In it, this message translates to:
  /// **'Cambia l’icona'**
  String get iconChange;

  /// No description provided for @iconKeep.
  ///
  /// In it, this message translates to:
  /// **'Lascia com’è'**
  String get iconKeep;

  /// No description provided for @iconDontAsk.
  ///
  /// In it, this message translates to:
  /// **'Non chiederlo più'**
  String get iconDontAsk;

  /// No description provided for @iconFollowTitle.
  ///
  /// In it, this message translates to:
  /// **'L’icona dell’app cambia colore'**
  String get iconFollowTitle;

  /// No description provided for @iconFollowSubtitle.
  ///
  /// In it, this message translates to:
  /// **'L’icona segue tema e colore quando esci dall’app'**
  String get iconFollowSubtitle;

  /// No description provided for @exportifySyncTitle.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza da Spotify'**
  String get exportifySyncTitle;

  /// No description provided for @exportifySyncChanges.
  ///
  /// In it, this message translates to:
  /// **'+{added} nuovi, −{removed} rimossi'**
  String exportifySyncChanges(int added, int removed);

  /// No description provided for @exportifySyncNew.
  ///
  /// In it, this message translates to:
  /// **'Nuova playlist'**
  String get exportifySyncNew;

  /// No description provided for @exportifySyncChoose.
  ///
  /// In it, this message translates to:
  /// **'Da scegliere'**
  String get exportifySyncChoose;

  /// No description provided for @exportifySyncNoChanges.
  ///
  /// In it, this message translates to:
  /// **'Senza cambiamenti'**
  String get exportifySyncNoChanges;

  /// No description provided for @exportifySyncSkipped.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 file saltato: non è una playlist leggibile} other{{n} file saltati: non sono playlist leggibili}}'**
  String exportifySyncSkipped(int n);

  /// No description provided for @exportifySyncGo.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Sincronizza 1 playlist} other{Sincronizza {n} playlist}}'**
  String exportifySyncGo(int n);

  /// No description provided for @exportifySyncDone.
  ///
  /// In it, this message translates to:
  /// **'{n} playlist in sincronizzazione: le segui in Attività'**
  String exportifySyncDone(int n);

  /// No description provided for @exportifySyncEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna playlist nello ZIP'**
  String get exportifySyncEmpty;

  /// No description provided for @exportifySyncPickTitle.
  ///
  /// In it, this message translates to:
  /// **'Scegli la playlist'**
  String get exportifySyncPickTitle;

  /// No description provided for @csvImportOpenExportify.
  ///
  /// In it, this message translates to:
  /// **'Apri exportify.net'**
  String get csvImportOpenExportify;

  /// No description provided for @csvImportOpenFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco ad aprire il browser'**
  String get csvImportOpenFailed;

  /// No description provided for @exportifySyncFailed.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzazione non riuscita. Controlla lo ZIP e riprova.'**
  String get exportifySyncFailed;

  /// No description provided for @exportifySyncEntryFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere questa playlist'**
  String get exportifySyncEntryFailed;

  /// No description provided for @exportifySyncLoadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere le playlist dello ZIP'**
  String get exportifySyncLoadFailed;

  /// No description provided for @deezerMeta.
  ///
  /// In it, this message translates to:
  /// **'Copertine e numeri di traccia da Deezer'**
  String get deezerMeta;

  /// No description provided for @deezerMetaHint.
  ///
  /// In it, this message translates to:
  /// **'Solo dati (copertine, numeri di traccia), mai musica'**
  String get deezerMetaHint;

  /// No description provided for @deezerMetaNote.
  ///
  /// In it, this message translates to:
  /// **'Uso privato e non commerciale. Le condizioni di Deezer vietano di promuovere lo scaricamento non autorizzato, e FreeKmusic scarica da YouTube: è un rischio tuo.'**
  String get deezerMetaNote;

  /// No description provided for @acoustId.
  ///
  /// In it, this message translates to:
  /// **'Riconosci i brani dal suono'**
  String get acoustId;

  /// No description provided for @acoustIdHint.
  ///
  /// In it, this message translates to:
  /// **'Parte solo l’impronta del brano, mai l’audio'**
  String get acoustIdHint;

  /// No description provided for @settingsSpinCover.
  ///
  /// In it, this message translates to:
  /// **'Copertina che ruota'**
  String get settingsSpinCover;

  /// No description provided for @settingsSpinCoverHint.
  ///
  /// In it, this message translates to:
  /// **'Nel player, come un disco'**
  String get settingsSpinCoverHint;

  /// No description provided for @themeLowContrastWarning.
  ///
  /// In it, this message translates to:
  /// **'Alcuni colori del testo si leggono male sullo sfondo (sotto 4,5:1). Il tema resta com’è.'**
  String get themeLowContrastWarning;

  /// No description provided for @streamCacheTitle.
  ///
  /// In it, this message translates to:
  /// **'Spazio per lo streaming'**
  String get streamCacheTitle;

  /// No description provided for @streamCacheUsage.
  ///
  /// In it, this message translates to:
  /// **'{used} su {limit}'**
  String streamCacheUsage(String used, String limit);

  /// No description provided for @streamCacheClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota'**
  String get streamCacheClear;

  /// No description provided for @streamCacheCleared.
  ///
  /// In it, this message translates to:
  /// **'Cache dello streaming svuotata'**
  String get streamCacheCleared;

  /// No description provided for @playerLoading.
  ///
  /// In it, this message translates to:
  /// **'Caricamento…'**
  String get playerLoading;

  /// No description provided for @karaokeVideoLabel.
  ///
  /// In it, this message translates to:
  /// **'Video karaoke'**
  String get karaokeVideoLabel;

  /// No description provided for @karaokeVideoLoading.
  ///
  /// In it, this message translates to:
  /// **'Carico il video…'**
  String get karaokeVideoLoading;

  /// No description provided for @karaokeVideoFailed.
  ///
  /// In it, this message translates to:
  /// **'Video non disponibile: suona solo la base.'**
  String get karaokeVideoFailed;

  /// No description provided for @addedToLibrary.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto alla libreria'**
  String get addedToLibrary;

  /// No description provided for @promoteNoSpace.
  ///
  /// In it, this message translates to:
  /// **'Spazio insufficiente per scaricare il brano'**
  String get promoteNoSpace;

  /// No description provided for @promoteFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile spostare il brano. Riprova.'**
  String get promoteFailed;

  /// No description provided for @creditsDetails.
  ///
  /// In it, this message translates to:
  /// **'Autori e produttori dei brani'**
  String get creditsDetails;

  /// No description provided for @creditsDetailsHint.
  ///
  /// In it, this message translates to:
  /// **'Autori, produttori e dettagli dei brani'**
  String get creditsDetailsHint;

  /// No description provided for @creditsDetailsNote.
  ///
  /// In it, this message translates to:
  /// **'Usa anche un’API non ufficiale di Deezer'**
  String get creditsDetailsNote;

  /// No description provided for @creditRoleVocals.
  ///
  /// In it, this message translates to:
  /// **'Voce'**
  String get creditRoleVocals;

  /// No description provided for @creditRoleBackingVocals.
  ///
  /// In it, this message translates to:
  /// **'Cori'**
  String get creditRoleBackingVocals;

  /// No description provided for @creditRoleGuitar.
  ///
  /// In it, this message translates to:
  /// **'Chitarra'**
  String get creditRoleGuitar;

  /// No description provided for @creditRoleBassGuitar.
  ///
  /// In it, this message translates to:
  /// **'Basso'**
  String get creditRoleBassGuitar;

  /// No description provided for @creditRoleDrums.
  ///
  /// In it, this message translates to:
  /// **'Batteria'**
  String get creditRoleDrums;

  /// No description provided for @creditRoleKeyboard.
  ///
  /// In it, this message translates to:
  /// **'Tastiere'**
  String get creditRoleKeyboard;

  /// No description provided for @creditRolePiano.
  ///
  /// In it, this message translates to:
  /// **'Piano'**
  String get creditRolePiano;

  /// No description provided for @creditRoleSynthesizer.
  ///
  /// In it, this message translates to:
  /// **'Sintetizzatore'**
  String get creditRoleSynthesizer;

  /// No description provided for @creditRoleComposer.
  ///
  /// In it, this message translates to:
  /// **'Compositore'**
  String get creditRoleComposer;

  /// No description provided for @creditRoleAuthor.
  ///
  /// In it, this message translates to:
  /// **'Autore'**
  String get creditRoleAuthor;

  /// No description provided for @creditRoleLyricist.
  ///
  /// In it, this message translates to:
  /// **'Paroliere'**
  String get creditRoleLyricist;

  /// No description provided for @creditRoleArranger.
  ///
  /// In it, this message translates to:
  /// **'Arrangiatore'**
  String get creditRoleArranger;

  /// No description provided for @creditRoleProducer.
  ///
  /// In it, this message translates to:
  /// **'Produttore'**
  String get creditRoleProducer;

  /// No description provided for @creditRoleAdditionalProducer.
  ///
  /// In it, this message translates to:
  /// **'Produttore aggiuntivo'**
  String get creditRoleAdditionalProducer;

  /// No description provided for @creditRoleMix.
  ///
  /// In it, this message translates to:
  /// **'Mixaggio'**
  String get creditRoleMix;

  /// No description provided for @creditRoleMastering.
  ///
  /// In it, this message translates to:
  /// **'Mastering'**
  String get creditRoleMastering;

  /// No description provided for @creditRoleRecording.
  ///
  /// In it, this message translates to:
  /// **'Registrazione'**
  String get creditRoleRecording;

  /// No description provided for @creditRoleEngineer.
  ///
  /// In it, this message translates to:
  /// **'Tecnico del suono'**
  String get creditRoleEngineer;

  /// No description provided for @creditRoleProgramming.
  ///
  /// In it, this message translates to:
  /// **'Programmazione'**
  String get creditRoleProgramming;

  /// No description provided for @creditRoleDrumProgrammer.
  ///
  /// In it, this message translates to:
  /// **'Programmazione batteria'**
  String get creditRoleDrumProgrammer;

  /// No description provided for @creditRoleMusicPublisher.
  ///
  /// In it, this message translates to:
  /// **'Editore musicale'**
  String get creditRoleMusicPublisher;

  /// No description provided for @creditsGroupPerformers.
  ///
  /// In it, this message translates to:
  /// **'Interpreti e strumenti'**
  String get creditsGroupPerformers;

  /// No description provided for @creditsGroupWriters.
  ///
  /// In it, this message translates to:
  /// **'Autori'**
  String get creditsGroupWriters;

  /// No description provided for @creditsGroupProduction.
  ///
  /// In it, this message translates to:
  /// **'Produzione e tecnici'**
  String get creditsGroupProduction;

  /// No description provided for @creditsGroupOther.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get creditsGroupOther;

  /// No description provided for @creditsTitle.
  ///
  /// In it, this message translates to:
  /// **'Crediti e dettagli'**
  String get creditsTitle;

  /// No description provided for @creditsShowAll.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutto'**
  String get creditsShowAll;

  /// No description provided for @creditsRefresh.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna'**
  String get creditsRefresh;

  /// No description provided for @creditsAppearsAs.
  ///
  /// In it, this message translates to:
  /// **'Compare come'**
  String get creditsAppearsAs;

  /// No description provided for @creditsInCredits.
  ///
  /// In it, this message translates to:
  /// **'Nei crediti'**
  String get creditsInCredits;

  /// No description provided for @creditsRefreshFailed.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento non riuscito'**
  String get creditsRefreshFailed;

  /// No description provided for @creditsBpm.
  ///
  /// In it, this message translates to:
  /// **'BPM'**
  String get creditsBpm;

  /// No description provided for @creditsLabel.
  ///
  /// In it, this message translates to:
  /// **'Etichetta'**
  String get creditsLabel;

  /// No description provided for @creditsDigitalRelease.
  ///
  /// In it, this message translates to:
  /// **'Uscita digitale'**
  String get creditsDigitalRelease;

  /// No description provided for @creditsPhysicalRelease.
  ///
  /// In it, this message translates to:
  /// **'Uscita fisica'**
  String get creditsPhysicalRelease;

  /// No description provided for @creditsKindSingle.
  ///
  /// In it, this message translates to:
  /// **'Singolo'**
  String get creditsKindSingle;

  /// No description provided for @creditsKindEp.
  ///
  /// In it, this message translates to:
  /// **'EP'**
  String get creditsKindEp;

  /// No description provided for @creditsRank.
  ///
  /// In it, this message translates to:
  /// **'Classifica'**
  String get creditsRank;

  /// No description provided for @creditsAlbumFans.
  ///
  /// In it, this message translates to:
  /// **'Fan dell’album'**
  String get creditsAlbumFans;

  /// No description provided for @creditsExplicit.
  ///
  /// In it, this message translates to:
  /// **'Esplicito'**
  String get creditsExplicit;

  /// No description provided for @creditsOpenArtist.
  ///
  /// In it, this message translates to:
  /// **'Apri {name}'**
  String creditsOpenArtist(String name);

  /// No description provided for @autoCuriosities.
  ///
  /// In it, this message translates to:
  /// **'Curiosità automatiche'**
  String get autoCuriosities;

  /// No description provided for @autoCuriositiesHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca le curiosità su Wikipedia per i brani nuovi'**
  String get autoCuriositiesHint;

  /// No description provided for @memoryEnrichment.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento: {size}'**
  String memoryEnrichment(String size);

  /// No description provided for @memoryEnrichmentDetail.
  ///
  /// In it, this message translates to:
  /// **'Testi {lyrics}, curiosità {curiosities}, crediti {credits}'**
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  );

  /// No description provided for @activityPodcastRefresh.
  ///
  /// In it, this message translates to:
  /// **'Aggiornamento dei podcast'**
  String get activityPodcastRefresh;

  /// No description provided for @activityRadio.
  ///
  /// In it, this message translates to:
  /// **'Controllo delle radio salvate'**
  String get activityRadio;

  /// No description provided for @activityEnrichBackground.
  ///
  /// In it, this message translates to:
  /// **'Completamento dell’arricchimento: {done} di {total}'**
  String activityEnrichBackground(int done, int total);

  /// No description provided for @enrichRoundTitle.
  ///
  /// In it, this message translates to:
  /// **'Giro di arricchimento'**
  String get enrichRoundTitle;

  /// No description provided for @enrichRoundUpdated.
  ///
  /// In it, this message translates to:
  /// **'Aggiornati'**
  String get enrichRoundUpdated;

  /// No description provided for @enrichRoundNone.
  ///
  /// In it, this message translates to:
  /// **'Senza risultato'**
  String get enrichRoundNone;

  /// No description provided for @enrichRoundGone.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano da mostrare'**
  String get enrichRoundGone;

  /// No description provided for @enrichPartMeta.
  ///
  /// In it, this message translates to:
  /// **'Dati del brano'**
  String get enrichPartMeta;

  /// No description provided for @enrichPartLyrics.
  ///
  /// In it, this message translates to:
  /// **'Testo'**
  String get enrichPartLyrics;

  /// No description provided for @enrichPartSynced.
  ///
  /// In it, this message translates to:
  /// **'Testo sincronizzato'**
  String get enrichPartSynced;

  /// No description provided for @enrichPartCurio.
  ///
  /// In it, this message translates to:
  /// **'Curiosità'**
  String get enrichPartCurio;

  /// No description provided for @enrichPartCredits.
  ///
  /// In it, this message translates to:
  /// **'Crediti'**
  String get enrichPartCredits;

  /// No description provided for @coverChange.
  ///
  /// In it, this message translates to:
  /// **'Cambia copertina'**
  String get coverChange;

  /// No description provided for @coverRestoreOriginal.
  ///
  /// In it, this message translates to:
  /// **'Ripristina copertina originale'**
  String get coverRestoreOriginal;

  /// No description provided for @artistImageRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina immagine automatica'**
  String get artistImageRestore;

  /// No description provided for @coverSourceDevice.
  ///
  /// In it, this message translates to:
  /// **'Dal dispositivo'**
  String get coverSourceDevice;

  /// No description provided for @coverSourceLibrary.
  ///
  /// In it, this message translates to:
  /// **'Dalla libreria'**
  String get coverSourceLibrary;

  /// No description provided for @coverSourceOnline.
  ///
  /// In it, this message translates to:
  /// **'Online'**
  String get coverSourceOnline;

  /// No description provided for @coverSizePx.
  ///
  /// In it, this message translates to:
  /// **'{w} × {h}'**
  String coverSizePx(int w, int h);

  /// No description provided for @speakerPermTitle.
  ///
  /// In it, this message translates to:
  /// **'Permesso Bluetooth'**
  String get speakerPermTitle;

  /// No description provided for @speakerPermBody.
  ///
  /// In it, this message translates to:
  /// **'Per riconoscere la tua cassa, FreeKmusic deve vedere quali dispositivi Bluetooth sono collegati. Non legge altro.'**
  String get speakerPermBody;

  /// No description provided for @speakerPermAllow.
  ///
  /// In it, this message translates to:
  /// **'Consenti'**
  String get speakerPermAllow;

  /// No description provided for @speakerNotNow.
  ///
  /// In it, this message translates to:
  /// **'Non ora'**
  String get speakerNotNow;

  /// No description provided for @speakerAskTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} è una cassa?'**
  String speakerAskTitle(String name);

  /// No description provided for @speakerAskBody.
  ///
  /// In it, this message translates to:
  /// **'Se lo è, quando si collega FreeKmusic apre da solo una Jam a cui gli altri possono unirsi.'**
  String get speakerAskBody;

  /// No description provided for @speakerYes.
  ///
  /// In it, this message translates to:
  /// **'Sì'**
  String get speakerYes;

  /// No description provided for @speakerNo.
  ///
  /// In it, this message translates to:
  /// **'No'**
  String get speakerNo;

  /// No description provided for @speakerJamSection.
  ///
  /// In it, this message translates to:
  /// **'Jam sulla cassa'**
  String get speakerJamSection;

  /// No description provided for @speakerJamHint.
  ///
  /// In it, this message translates to:
  /// **'Quando si collega una cassa Bluetooth, apre da solo una Jam a cui gli altri possono unirsi.'**
  String get speakerJamHint;

  /// No description provided for @speakerNoDevices.
  ///
  /// In it, this message translates to:
  /// **'Nessun dispositivo segnato finora'**
  String get speakerNoDevices;

  /// No description provided for @speakerIsSpeaker.
  ///
  /// In it, this message translates to:
  /// **'Cassa'**
  String get speakerIsSpeaker;

  /// No description provided for @speakerNotSpeaker.
  ///
  /// In it, this message translates to:
  /// **'Non è una cassa'**
  String get speakerNotSpeaker;

  /// No description provided for @speakerPermDenied.
  ///
  /// In it, this message translates to:
  /// **'Permesso Bluetooth negato'**
  String get speakerPermDenied;

  /// No description provided for @speakerPermRetry.
  ///
  /// In it, this message translates to:
  /// **'Tocca per chiederlo di nuovo'**
  String get speakerPermRetry;

  /// No description provided for @speakerChange.
  ///
  /// In it, this message translates to:
  /// **'Cambia {name}'**
  String speakerChange(String name);

  /// No description provided for @jamInviteBanner.
  ///
  /// In it, this message translates to:
  /// **'Unisciti alla Jam di {name}'**
  String jamInviteBanner(String name);

  /// No description provided for @jamInviteDismiss.
  ///
  /// In it, this message translates to:
  /// **'Nascondi'**
  String get jamInviteDismiss;

  /// No description provided for @speakerAwayNotice.
  ///
  /// In it, this message translates to:
  /// **'Collega una cassa'**
  String get speakerAwayNotice;

  /// No description provided for @jamFull.
  ///
  /// In it, this message translates to:
  /// **'La Jam è piena'**
  String get jamFull;

  /// No description provided for @jamAddFailed.
  ///
  /// In it, this message translates to:
  /// **'Non aggiunto alla Jam'**
  String get jamAddFailed;

  /// No description provided for @jamNotFoundOnline.
  ///
  /// In it, this message translates to:
  /// **'Non trovato online, non si può aggiungere'**
  String get jamNotFoundOnline;

  /// No description provided for @jamLeft.
  ///
  /// In it, this message translates to:
  /// **'Sei uscito dalla Jam'**
  String get jamLeft;

  /// No description provided for @speakerContinueOnPhone.
  ///
  /// In it, this message translates to:
  /// **'Continua sul telefono'**
  String get speakerContinueOnPhone;

  /// No description provided for @speakerContinueOnPhoneLabel.
  ///
  /// In it, this message translates to:
  /// **'Continua sul telefono: la Jam suona dall’altoparlante di questo telefono, senza la cassa'**
  String get speakerContinueOnPhoneLabel;

  /// No description provided for @speakerOfferTitle.
  ///
  /// In it, this message translates to:
  /// **'Suonare la Jam sulla tua cassa?'**
  String get speakerOfferTitle;

  /// No description provided for @speakerOfferBody.
  ///
  /// In it, this message translates to:
  /// **'La tua cassa è collegata e la Jam è ferma. Se vuoi, la musica riparte da qui.'**
  String get speakerOfferBody;

  /// No description provided for @jamRemoteTitle.
  ///
  /// In it, this message translates to:
  /// **'Jam via internet'**
  String get jamRemoteTitle;

  /// No description provided for @jamRemoteHint.
  ///
  /// In it, this message translates to:
  /// **'I server per la Jam via internet, in ordine di preferenza.'**
  String get jamRemoteHint;

  /// No description provided for @jamBrokerAdd.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi server'**
  String get jamBrokerAdd;

  /// No description provided for @jamBrokerHost.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo'**
  String get jamBrokerHost;

  /// No description provided for @jamBrokerPort.
  ///
  /// In it, this message translates to:
  /// **'Porta'**
  String get jamBrokerPort;

  /// No description provided for @jamBrokerTls.
  ///
  /// In it, this message translates to:
  /// **'Connessione protetta'**
  String get jamBrokerTls;

  /// No description provided for @jamBrokerNoTls.
  ///
  /// In it, this message translates to:
  /// **'Senza connessione protetta chiunque sulla rete può leggere ciò che passa dal server. Usalo solo se sai cosa fai.'**
  String get jamBrokerNoTls;

  /// No description provided for @jamBrokerInvalid.
  ///
  /// In it, this message translates to:
  /// **'Indirizzo o porta non validi'**
  String get jamBrokerInvalid;

  /// No description provided for @jamBrokerTest.
  ///
  /// In it, this message translates to:
  /// **'Prova connessione'**
  String get jamBrokerTest;

  /// No description provided for @jamBrokerTestOk.
  ///
  /// In it, this message translates to:
  /// **'{broker}: connessione riuscita'**
  String jamBrokerTestOk(String broker);

  /// No description provided for @jamBrokerTestFail.
  ///
  /// In it, this message translates to:
  /// **'{broker}: non riesco a collegarmi (rete, certificato o server non raggiungibile)'**
  String jamBrokerTestFail(String broker);

  /// No description provided for @jamBrokerRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina'**
  String get jamBrokerRestore;

  /// No description provided for @jamBrokerMoveUp.
  ///
  /// In it, this message translates to:
  /// **'Sposta su'**
  String get jamBrokerMoveUp;

  /// No description provided for @jamBrokerRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi'**
  String get jamBrokerRemove;

  /// No description provided for @jamBlock.
  ///
  /// In it, this message translates to:
  /// **'Blocca'**
  String get jamBlock;

  /// No description provided for @jamSuspendTitle.
  ///
  /// In it, this message translates to:
  /// **'Sospendi per quanto tempo?'**
  String get jamSuspendTitle;

  /// No description provided for @jamUntilJamEnds.
  ///
  /// In it, this message translates to:
  /// **'Fino alla fine della Jam'**
  String get jamUntilJamEnds;

  /// No description provided for @jamBlockedTitle.
  ///
  /// In it, this message translates to:
  /// **'Dispositivi bloccati'**
  String get jamBlockedTitle;

  /// No description provided for @jamSuspendedTitle.
  ///
  /// In it, this message translates to:
  /// **'Sospesi'**
  String get jamSuspendedTitle;

  /// No description provided for @jamUnblock.
  ///
  /// In it, this message translates to:
  /// **'Sblocca'**
  String get jamUnblock;

  /// No description provided for @jamSuspendedUntil.
  ///
  /// In it, this message translates to:
  /// **'Fino alle {time}'**
  String jamSuspendedUntil(String time);

  /// No description provided for @jamTooSoon.
  ///
  /// In it, this message translates to:
  /// **'Aspetta un momento prima di riprovare'**
  String get jamTooSoon;

  /// No description provided for @enrichInterrupted.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento interrotto da un errore: {updated} aggiornati, {notFound} non trovati'**
  String enrichInterrupted(int updated, int notFound);

  /// No description provided for @enrichLibraryDue.
  ///
  /// In it, this message translates to:
  /// **'{count} brani da completare, circa {minutes} minuti'**
  String enrichLibraryDue(int count, int minutes);

  /// No description provided for @enrichLibraryComplete.
  ///
  /// In it, this message translates to:
  /// **'Libreria completa'**
  String get enrichLibraryComplete;

  /// No description provided for @enrichLibraryStop.
  ///
  /// In it, this message translates to:
  /// **'Interrompi'**
  String get enrichLibraryStop;

  /// No description provided for @activityEnrichWaiting.
  ///
  /// In it, this message translates to:
  /// **'Completamento: in attesa'**
  String get activityEnrichWaiting;

  /// No description provided for @logRecogSources.
  ///
  /// In it, this message translates to:
  /// **'Riconosciuti: {list}'**
  String logRecogSources(String list);

  /// No description provided for @recogSrcTags.
  ///
  /// In it, this message translates to:
  /// **'tag'**
  String get recogSrcTags;

  /// No description provided for @recogSrcVideo.
  ///
  /// In it, this message translates to:
  /// **'video'**
  String get recogSrcVideo;

  /// No description provided for @recogSrcText.
  ///
  /// In it, this message translates to:
  /// **'testo'**
  String get recogSrcText;

  /// No description provided for @recogIdent.
  ///
  /// In it, this message translates to:
  /// **'{title} – {artist}'**
  String recogIdent(String title, String artist);

  /// No description provided for @recogProposal.
  ///
  /// In it, this message translates to:
  /// **'Proposta: {identity}'**
  String recogProposal(String identity);

  /// No description provided for @recogAccept.
  ///
  /// In it, this message translates to:
  /// **'Accetta'**
  String get recogAccept;

  /// No description provided for @recogDiscard.
  ///
  /// In it, this message translates to:
  /// **'Scarta'**
  String get recogDiscard;

  /// No description provided for @recogAcceptSem.
  ///
  /// In it, this message translates to:
  /// **'Accetta la proposta {identity}'**
  String recogAcceptSem(String identity);

  /// No description provided for @recogDiscardSem.
  ///
  /// In it, this message translates to:
  /// **'Scarta la proposta {identity}'**
  String recogDiscardSem(String identity);

  /// No description provided for @recogCover.
  ///
  /// In it, this message translates to:
  /// **'Cover'**
  String get recogCover;

  /// No description provided for @recogCoverOf.
  ///
  /// In it, this message translates to:
  /// **'Cover di {identity}'**
  String recogCoverOf(String identity);

  /// No description provided for @recogToConfirm.
  ///
  /// In it, this message translates to:
  /// **'Da confermare ({count})'**
  String recogToConfirm(int count);

  /// No description provided for @recogNoProposals.
  ///
  /// In it, this message translates to:
  /// **'Tutto confermato'**
  String get recogNoProposals;

  /// No description provided for @recogFromTo.
  ///
  /// In it, this message translates to:
  /// **'Da {from} a {to}'**
  String recogFromTo(String from, String to);

  /// No description provided for @logRevert.
  ///
  /// In it, this message translates to:
  /// **'Ripristina'**
  String get logRevert;

  /// No description provided for @recogActionFailed.
  ///
  /// In it, this message translates to:
  /// **'Operazione non riuscita. Riprova.'**
  String get recogActionFailed;

  /// No description provided for @logRevertFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile ripristinare questa correzione. Riprova.'**
  String get logRevertFailed;

  /// No description provided for @jamInviteNearby.
  ///
  /// In it, this message translates to:
  /// **'Invita chi è vicino'**
  String get jamInviteNearby;

  /// No description provided for @jamInviteHint.
  ///
  /// In it, this message translates to:
  /// **'Chi inquadra il QR o scrive il codice entra nella Jam.'**
  String get jamInviteHint;

  /// No description provided for @jamBridgeConnecting.
  ///
  /// In it, this message translates to:
  /// **'Mi collego…'**
  String get jamBridgeConnecting;

  /// No description provided for @jamBridgeRetrying.
  ///
  /// In it, this message translates to:
  /// **'Ponte interrotto, riprovo…'**
  String get jamBridgeRetrying;

  /// No description provided for @jamBridgeUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Server irraggiungibile'**
  String get jamBridgeUnreachable;

  /// No description provided for @jamCodeExpiresIn.
  ///
  /// In it, this message translates to:
  /// **'Scade tra {seconds} s'**
  String jamCodeExpiresIn(int seconds);

  /// No description provided for @jamEnterCode.
  ///
  /// In it, this message translates to:
  /// **'Entra con un codice'**
  String get jamEnterCode;

  /// No description provided for @jamCodeLabel.
  ///
  /// In it, this message translates to:
  /// **'Codice'**
  String get jamCodeLabel;

  /// No description provided for @jamScanQr.
  ///
  /// In it, this message translates to:
  /// **'Inquadra il QR'**
  String get jamScanQr;

  /// No description provided for @jamJoinAction.
  ///
  /// In it, this message translates to:
  /// **'Entra'**
  String get jamJoinAction;

  /// No description provided for @jamCodeInvalid.
  ///
  /// In it, this message translates to:
  /// **'Codice non valido'**
  String get jamCodeInvalid;

  /// No description provided for @jamCodeExpired.
  ///
  /// In it, this message translates to:
  /// **'Codice scaduto, chiedi quello nuovo'**
  String get jamCodeExpired;

  /// No description provided for @jamHostNoAnswer.
  ///
  /// In it, this message translates to:
  /// **'L’host non ha risposto'**
  String get jamHostNoAnswer;

  /// No description provided for @jamCustomBroker.
  ///
  /// In it, this message translates to:
  /// **'Questa Jam usa un server personalizzato: inquadra il QR'**
  String get jamCustomBroker;

  /// No description provided for @jamLinkReconnecting.
  ///
  /// In it, this message translates to:
  /// **'Connessione persa, riprovo…'**
  String get jamLinkReconnecting;

  /// No description provided for @jamLinkUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Server irraggiungibile: controlla la rete o esci dalla Jam'**
  String get jamLinkUnreachable;

  /// No description provided for @jamHostSilent.
  ///
  /// In it, this message translates to:
  /// **'Host non raggiungibile, riprovo…'**
  String get jamHostSilent;

  /// No description provided for @jamMemberUnreachable.
  ///
  /// In it, this message translates to:
  /// **'non raggiungibile'**
  String get jamMemberUnreachable;

  /// No description provided for @jamRemoteActive.
  ///
  /// In it, this message translates to:
  /// **'Jam a distanza attiva'**
  String get jamRemoteActive;

  /// No description provided for @jamRemoteEnd.
  ///
  /// In it, this message translates to:
  /// **'Termina'**
  String get jamRemoteEnd;

  /// No description provided for @jamDeclinedHost.
  ///
  /// In it, this message translates to:
  /// **'L’host ha rifiutato la richiesta'**
  String get jamDeclinedHost;

  /// No description provided for @jamBusyHost.
  ///
  /// In it, this message translates to:
  /// **'L’host ha già una Jam in corso'**
  String get jamBusyHost;

  /// No description provided for @jamWaitingHost.
  ///
  /// In it, this message translates to:
  /// **'In attesa che l’host accetti…'**
  String get jamWaitingHost;

  /// No description provided for @jamFriendsTitle.
  ///
  /// In it, this message translates to:
  /// **'Amici della Jam'**
  String get jamFriendsTitle;

  /// No description provided for @jamFriendsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun amico. Dopo il primo ingresso accettato, i due dispositivi si salvano a vicenda.'**
  String get jamFriendsEmpty;

  /// No description provided for @jamFriendRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi'**
  String get jamFriendRemove;

  /// No description provided for @jamFriendRemoveTitle.
  ///
  /// In it, this message translates to:
  /// **'Rimuovere {name}?'**
  String jamFriendRemoveTitle(String name);

  /// No description provided for @jamFriendRemoveBody.
  ///
  /// In it, this message translates to:
  /// **'Non vi riconoscerete più senza chiedere. Questo dispositivo cambia la sua chiave d’annuncio.'**
  String get jamFriendRemoveBody;

  /// No description provided for @jamAutoAcceptFriends.
  ///
  /// In it, this message translates to:
  /// **'Accetta gli amici senza chiedere'**
  String get jamAutoAcceptFriends;

  /// No description provided for @jamAutoAcceptFriendsHint.
  ///
  /// In it, this message translates to:
  /// **'Se il telefono di un amico viene rubato, chi lo ha può entrare nella tua Jam stando vicino.'**
  String get jamAutoAcceptFriendsHint;

  /// No description provided for @jamFriendBadge.
  ///
  /// In it, this message translates to:
  /// **'Amico'**
  String get jamFriendBadge;

  /// No description provided for @jamNearbyJoin.
  ///
  /// In it, this message translates to:
  /// **'Unisciti a una Jam qui vicino'**
  String get jamNearbyJoin;

  /// No description provided for @jamBleTitle.
  ///
  /// In it, this message translates to:
  /// **'Cerca le Jam vicine'**
  String get jamBleTitle;

  /// No description provided for @jamBleBody12.
  ///
  /// In it, this message translates to:
  /// **'Android chiede il permesso «Dispositivi vicini» per cercare e annunciare le Jam via Bluetooth. L’app non legge dove sei.'**
  String get jamBleBody12;

  /// No description provided for @jamBleBody11.
  ///
  /// In it, this message translates to:
  /// **'Serve il permesso della posizione: Android la richiede per cercare via Bluetooth; l’app non legge dove sei.'**
  String get jamBleBody11;

  /// No description provided for @jamBleAllow.
  ///
  /// In it, this message translates to:
  /// **'Consenti'**
  String get jamBleAllow;

  /// No description provided for @jamBleNotNow.
  ///
  /// In it, this message translates to:
  /// **'Non ora'**
  String get jamBleNotNow;

  /// No description provided for @jamBleLocationOff.
  ///
  /// In it, this message translates to:
  /// **'Accendi la posizione di Android: serve per cercare le Jam via Bluetooth. Intanto puoi usare il codice o il QR.'**
  String get jamBleLocationOff;

  /// No description provided for @jamNearbyScanTitle.
  ///
  /// In it, this message translates to:
  /// **'Cerca Jam vicine'**
  String get jamNearbyScanTitle;

  /// No description provided for @jamNearbyScanHint.
  ///
  /// In it, this message translates to:
  /// **'Via Bluetooth, solo con l’app aperta'**
  String get jamNearbyScanHint;

  /// Title of the single card shown when a streamed track's lyrics, trivia and credits did not arrive in time.
  ///
  /// In it, this message translates to:
  /// **'Non disponibile'**
  String get streamCardsUnavailable;

  /// Body of that card, above the Retry button.
  ///
  /// In it, this message translates to:
  /// **'Testo, curiosità e crediti di questo brano non sono arrivati. Può dipendere dalla rete o dalla fonte.'**
  String get streamCardsUnavailableBody;

  /// Tooltip of the ✕ of an empty, focused search field: it hides the keyboard.
  ///
  /// In it, this message translates to:
  /// **'Chiudi tastiera'**
  String get closeKeyboard;

  /// Single screen-reader label of a skeleton placeholder while content loads.
  ///
  /// In it, this message translates to:
  /// **'Caricamento…'**
  String get loadingContent;

  /// Screen-reader label of the placeholder rows of the queue: Casuale+ suggestions still on their way.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Casuale+ sta scegliendo 1 brano…} other{Casuale+ sta scegliendo {count} brani…}}'**
  String shufflePlusChoosing(int count);

  /// Label of a stats bar (touch and screen reader): day or month, then the time listened.
  ///
  /// In it, this message translates to:
  /// **'{when}, {time}'**
  String statsBarValue(String when, String time);

  /// No description provided for @homeRadioLive.
  ///
  /// In it, this message translates to:
  /// **'In diretta'**
  String get homeRadioLive;

  /// Tooltip of the ✕ of an empty search field in the Library: it closes the search.
  ///
  /// In it, this message translates to:
  /// **'Chiudi la ricerca'**
  String get closeSearch;

  /// Hint of the Library search field.
  ///
  /// In it, this message translates to:
  /// **'Cerca nella libreria'**
  String get librarySearchHint;

  /// Label of a suggested online song in a genre page, next to the online icon.
  ///
  /// In it, this message translates to:
  /// **'Suggerito'**
  String get genreMixTag;

  /// Short notice of a genre page without suggestions: a Jam is on.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti spenti: Jam in corso'**
  String get genreMixOffJam;

  /// Short notice of a genre page without suggestions: metered network.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti spenti: dati mobili'**
  String get genreMixOffMetered;

  /// Short notice of a genre page without suggestions: no network.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti spenti: nessuna rete'**
  String get genreMixOffOffline;

  /// Short notice of a genre page without suggestions: the online tool (yt-dlp) is missing.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti spenti: strumento online assente'**
  String get genreMixOffNoTool;

  /// Short notice of a genre page without suggestions: the online service asked to slow down.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti in pausa: troppe richieste'**
  String get genreMixOffRateLimited;

  /// No description provided for @playerEmptyTitle.
  ///
  /// In it, this message translates to:
  /// **'Niente in riproduzione'**
  String get playerEmptyTitle;

  /// No description provided for @playerEmptyHint.
  ///
  /// In it, this message translates to:
  /// **'Scegli da dove ripartire.'**
  String get playerEmptyHint;

  /// No description provided for @playerEmptyNoQueue.
  ///
  /// In it, this message translates to:
  /// **'Scegli un brano per iniziare'**
  String get playerEmptyNoQueue;

  /// No description provided for @playerLastQueue.
  ///
  /// In it, this message translates to:
  /// **'Ultima coda: {name}'**
  String playerLastQueue(String name);

  /// No description provided for @playerResumeLastQueue.
  ///
  /// In it, this message translates to:
  /// **'Riprendi l’ultima coda'**
  String get playerResumeLastQueue;

  /// No description provided for @playerResumeLastQueueSub.
  ///
  /// In it, this message translates to:
  /// **'{name}, {tracks}'**
  String playerResumeLastQueueSub(String name, String tracks);

  /// No description provided for @playerShufflePlusLibrary.
  ///
  /// In it, this message translates to:
  /// **'Casuale+ della libreria'**
  String get playerShufflePlusLibrary;

  /// No description provided for @playerShufflePlusLibrarySub.
  ///
  /// In it, this message translates to:
  /// **'Libreria in casuale con brani suggeriti'**
  String get playerShufflePlusLibrarySub;

  /// No description provided for @playerRecentlyAdded.
  ///
  /// In it, this message translates to:
  /// **'Ultimi aggiunti'**
  String get playerRecentlyAdded;

  /// No description provided for @recogTitle.
  ///
  /// In it, this message translates to:
  /// **'Da confermare'**
  String get recogTitle;

  /// No description provided for @recogSuggested.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 correzione suggerita} other{{count} correzioni suggerite. Controllale una per una o accettale tutte.}}'**
  String recogSuggested(int count);

  /// No description provided for @recogAcceptAllCount.
  ///
  /// In it, this message translates to:
  /// **'Accetta tutte ({count})'**
  String recogAcceptAllCount(int count);

  /// No description provided for @recogAcceptedAll.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 correzione accettata} other{{count} correzioni accettate}}. I file si aggiornano in sottofondo.'**
  String recogAcceptedAll(int count);

  /// No description provided for @recogNoProposalsHint.
  ///
  /// In it, this message translates to:
  /// **'Non c’è più niente da controllare.'**
  String get recogNoProposalsHint;

  /// No description provided for @logDayCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 voce} other{{count} voci}}'**
  String logDayCount(int count);

  /// No description provided for @logRetention.
  ///
  /// In it, this message translates to:
  /// **'Il Registro tiene gli ultimi 30 giorni. Gli ascolti non ci sono: stanno in Cronologia.'**
  String get logRetention;

  /// No description provided for @logPickEntry.
  ///
  /// In it, this message translates to:
  /// **'Scegli una voce per vedere i dettagli.'**
  String get logPickEntry;

  /// No description provided for @logClearMenu.
  ///
  /// In it, this message translates to:
  /// **'Svuota il Registro'**
  String get logClearMenu;

  /// No description provided for @logPauseAll.
  ///
  /// In it, this message translates to:
  /// **'Ferma tutto'**
  String get logPauseAll;

  /// No description provided for @logCancelAll.
  ///
  /// In it, this message translates to:
  /// **'Annulla tutto'**
  String get logCancelAll;

  /// No description provided for @logImportsActionFailed.
  ///
  /// In it, this message translates to:
  /// **'Operazione non riuscita su alcune importazioni (dettagli nel File di diagnostica)'**
  String get logImportsActionFailed;

  /// No description provided for @logCancelAllTitle.
  ///
  /// In it, this message translates to:
  /// **'Annullare tutte le importazioni?'**
  String get logCancelAllTitle;

  /// No description provided for @logCancelAllBody.
  ///
  /// In it, this message translates to:
  /// **'Le importazioni in corso si fermano per sempre. I brani già scaricati restano.'**
  String get logCancelAllBody;

  /// No description provided for @logCancelAllConfirm.
  ///
  /// In it, this message translates to:
  /// **'Annulla tutto'**
  String get logCancelAllConfirm;

  /// No description provided for @logClearTitle.
  ///
  /// In it, this message translates to:
  /// **'Svuotare il Registro?'**
  String get logClearTitle;

  /// No description provided for @logClearConfirm.
  ///
  /// In it, this message translates to:
  /// **'Svuota'**
  String get logClearConfirm;

  /// No description provided for @logPendingSub.
  ///
  /// In it, this message translates to:
  /// **'Proposte dell’app: da rivedere, non sono nel Registro'**
  String get logPendingSub;

  /// No description provided for @logHowTitle.
  ///
  /// In it, this message translates to:
  /// **'Come risolvere'**
  String get logHowTitle;

  /// No description provided for @logTechTitle.
  ///
  /// In it, this message translates to:
  /// **'Dettaglio tecnico'**
  String get logTechTitle;

  /// No description provided for @logOpenSongs.
  ///
  /// In it, this message translates to:
  /// **'Vedi i brani'**
  String get logOpenSongs;

  /// No description provided for @logHowSettings.
  ///
  /// In it, this message translates to:
  /// **'Apri {settings}, poi «{page}».'**
  String logHowSettings(String settings, String page);

  /// No description provided for @logHowUpdate.
  ///
  /// In it, this message translates to:
  /// **'Tocca «{button}» accanto a yt-dlp.'**
  String logHowUpdate(String button);

  /// No description provided for @logHowWait.
  ///
  /// In it, this message translates to:
  /// **'Aspetta qualche minuto.'**
  String get logHowWait;

  /// No description provided for @logHowOnline.
  ///
  /// In it, this message translates to:
  /// **'Controlla di essere online.'**
  String get logHowOnline;

  /// No description provided for @logDlDone.
  ///
  /// In it, this message translates to:
  /// **'Brano scaricato'**
  String get logDlDone;

  /// No description provided for @logDlFailed.
  ///
  /// In it, this message translates to:
  /// **'Download non riuscito'**
  String get logDlFailed;

  /// No description provided for @logDlGroup.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano scaricato} other{{count} brani scaricati}}'**
  String logDlGroup(int count);

  /// No description provided for @logDlGroupShow.
  ///
  /// In it, this message translates to:
  /// **'Mostra i brani'**
  String get logDlGroupShow;

  /// No description provided for @logDlGroupHide.
  ///
  /// In it, this message translates to:
  /// **'Nascondi i brani'**
  String get logDlGroupHide;

  /// No description provided for @logTransferDone.
  ///
  /// In it, this message translates to:
  /// **'Brani inviati'**
  String get logTransferDone;

  /// No description provided for @logTransferFailed.
  ///
  /// In it, this message translates to:
  /// **'Invio non riuscito'**
  String get logTransferFailed;

  /// No description provided for @logScanDone.
  ///
  /// In it, this message translates to:
  /// **'Libreria aggiornata'**
  String get logScanDone;

  /// No description provided for @logScanDoneSub.
  ///
  /// In it, this message translates to:
  /// **'Controllate tutte le cartelle.'**
  String get logScanDoneSub;

  /// No description provided for @logScanStopped.
  ///
  /// In it, this message translates to:
  /// **'Scansione fermata'**
  String get logScanStopped;

  /// No description provided for @logScanFailed.
  ///
  /// In it, this message translates to:
  /// **'Scansione non riuscita'**
  String get logScanFailed;

  /// No description provided for @logStoppedSub.
  ///
  /// In it, this message translates to:
  /// **'Si è fermato prima della fine.'**
  String get logStoppedSub;

  /// No description provided for @logFailedSub.
  ///
  /// In it, this message translates to:
  /// **'Si è fermato per un errore.'**
  String get logFailedSub;

  /// No description provided for @logEnrichDone.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento finito'**
  String get logEnrichDone;

  /// No description provided for @logEnrichInterrupted.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento interrotto'**
  String get logEnrichInterrupted;

  /// No description provided for @logEnrichInterruptedSub.
  ///
  /// In it, this message translates to:
  /// **'Si è fermato per un errore; il lavoro fatto è salvo.'**
  String get logEnrichInterruptedSub;

  /// No description provided for @logBgDone.
  ///
  /// In it, this message translates to:
  /// **'Testi e copertine aggiunti'**
  String get logBgDone;

  /// No description provided for @logBgDoneSub.
  ///
  /// In it, this message translates to:
  /// **'Completamento in sottofondo.'**
  String get logBgDoneSub;

  /// No description provided for @logBgStopped.
  ///
  /// In it, this message translates to:
  /// **'Completamento fermato'**
  String get logBgStopped;

  /// No description provided for @logBgStoppedSub.
  ///
  /// In it, this message translates to:
  /// **'Nessuna fonte risponde in questo momento.'**
  String get logBgStoppedSub;

  /// No description provided for @logBgFailed.
  ///
  /// In it, this message translates to:
  /// **'Completamento non riuscito'**
  String get logBgFailed;

  /// No description provided for @logBgFailedSub.
  ///
  /// In it, this message translates to:
  /// **'Un errore lo ha fermato.'**
  String get logBgFailedSub;

  /// No description provided for @logSecondOpinion.
  ///
  /// In it, this message translates to:
  /// **'Secondo parere da YouTube Music'**
  String get logSecondOpinion;

  /// No description provided for @logSecondOpinionSub.
  ///
  /// In it, this message translates to:
  /// **'Controllati i brani incerti.'**
  String get logSecondOpinionSub;

  /// No description provided for @logSecondOpinionFailed.
  ///
  /// In it, this message translates to:
  /// **'Secondo parere interrotto'**
  String get logSecondOpinionFailed;

  /// No description provided for @logCleanup.
  ///
  /// In it, this message translates to:
  /// **'Doppioni cercati'**
  String get logCleanup;

  /// No description provided for @logCleanupSub.
  ///
  /// In it, this message translates to:
  /// **'Confrontati i brani della libreria.'**
  String get logCleanupSub;

  /// No description provided for @logGenres.
  ///
  /// In it, this message translates to:
  /// **'Generi dei brani riletti'**
  String get logGenres;

  /// No description provided for @logGenresSub.
  ///
  /// In it, this message translates to:
  /// **'Letti i tag dei brani per trovare tutti i generi.'**
  String get logGenresSub;

  /// No description provided for @logCountries.
  ///
  /// In it, this message translates to:
  /// **'Paesi degli artisti cercati'**
  String get logCountries;

  /// No description provided for @logCountriesSub.
  ///
  /// In it, this message translates to:
  /// **'Cercato il paese d’origine degli artisti della libreria.'**
  String get logCountriesSub;

  /// No description provided for @logReleases.
  ///
  /// In it, this message translates to:
  /// **'Nuove uscite controllate'**
  String get logReleases;

  /// No description provided for @logReleasesSub.
  ///
  /// In it, this message translates to:
  /// **'Cercate le nuove uscite degli artisti che segui.'**
  String get logReleasesSub;

  /// No description provided for @logPodcasts.
  ///
  /// In it, this message translates to:
  /// **'Podcast aggiornati'**
  String get logPodcasts;

  /// No description provided for @logRadio.
  ///
  /// In it, this message translates to:
  /// **'Radio controllate'**
  String get logRadio;

  /// No description provided for @logTaskFailed.
  ///
  /// In it, this message translates to:
  /// **'Attività non riuscita'**
  String get logTaskFailed;

  /// No description provided for @logImportDone.
  ///
  /// In it, this message translates to:
  /// **'Playlist «{name}» importata'**
  String logImportDone(String name);

  /// No description provided for @logImportReady.
  ///
  /// In it, this message translates to:
  /// **'Playlist «{name}» pronta'**
  String logImportReady(String name);

  /// No description provided for @logImportFailed.
  ///
  /// In it, this message translates to:
  /// **'Importazione non riuscita'**
  String get logImportFailed;

  /// No description provided for @logImportRate.
  ///
  /// In it, this message translates to:
  /// **'Importazione rallentata da YouTube'**
  String get logImportRate;

  /// No description provided for @logImportPaused.
  ///
  /// In it, this message translates to:
  /// **'Importazione in pausa'**
  String get logImportPaused;

  /// No description provided for @logWhyToolMissing.
  ///
  /// In it, this message translates to:
  /// **'Manca il componente per scaricare da YouTube.'**
  String get logWhyToolMissing;

  /// No description provided for @logWhyToolOld.
  ///
  /// In it, this message translates to:
  /// **'Il componente per scaricare da YouTube è troppo vecchio.'**
  String get logWhyToolOld;

  /// No description provided for @logWhyNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete non disponibile.'**
  String get logWhyNetwork;

  /// No description provided for @logWhyRate.
  ///
  /// In it, this message translates to:
  /// **'YouTube ha chiesto di rallentare.'**
  String get logWhyRate;

  /// No description provided for @logWhyFailing.
  ///
  /// In it, this message translates to:
  /// **'Troppi errori di fila: è stata messa in pausa.'**
  String get logWhyFailing;

  /// No description provided for @logCorrectionTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo e artista corretti'**
  String get logCorrectionTitle;

  /// No description provided for @logChipSongs.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano} other{{count} brani}}'**
  String logChipSongs(int count);

  /// No description provided for @logChipArtists.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 artista} other{{count} artisti}}'**
  String logChipArtists(int count);

  /// No description provided for @logChipSongsOf.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total} brani'**
  String logChipSongsOf(int done, int total);

  /// No description provided for @logChipUpdated.
  ///
  /// In it, this message translates to:
  /// **'{count} aggiornati'**
  String logChipUpdated(int count);

  /// No description provided for @logChipNotFound.
  ///
  /// In it, this message translates to:
  /// **'{count} non trovati'**
  String logChipNotFound(int count);

  /// No description provided for @logChipNoResult.
  ///
  /// In it, this message translates to:
  /// **'{count} senza risultato'**
  String logChipNoResult(int count);

  /// No description provided for @logFileTitle.
  ///
  /// In it, this message translates to:
  /// **'Correzione salvata, file non aggiornato'**
  String get logFileTitle;

  /// No description provided for @logHowFileMissing.
  ///
  /// In it, this message translates to:
  /// **'Controlla che il brano sia ancora nella sua cartella.'**
  String get logHowFileMissing;

  /// No description provided for @logHowFileReadOnly.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi la sola lettura al file o alla sua cartella, poi correggi di nuovo il brano.'**
  String get logHowFileReadOnly;

  /// No description provided for @logHowFileRetry.
  ///
  /// In it, this message translates to:
  /// **'Controlla che ci sia spazio sul disco e che il file non sia in uso, poi correggi di nuovo il brano.'**
  String get logHowFileRetry;

  /// No description provided for @logClearBody.
  ///
  /// In it, this message translates to:
  /// **'Svuoto tutte le voci e rimuovo dalla lista i download finiti. Dopo non potrai più ripristinare le correzioni. I brani restano dove sono.'**
  String get logClearBody;

  /// No description provided for @logHowResume.
  ///
  /// In it, this message translates to:
  /// **'Tocca «{button}» sull’importazione in pausa, nell’elenco delle attività.'**
  String logHowResume(String button);

  /// No description provided for @logEnrichStopped.
  ///
  /// In it, this message translates to:
  /// **'Arricchimento fermato'**
  String get logEnrichStopped;

  /// No description provided for @logCorrectionSem.
  ///
  /// In it, this message translates to:
  /// **'Da {from} a {to}'**
  String logCorrectionSem(String from, String to);

  /// No description provided for @smartAll.
  ///
  /// In it, this message translates to:
  /// **'Tutte le condizioni'**
  String get smartAll;

  /// No description provided for @smartAny.
  ///
  /// In it, this message translates to:
  /// **'Almeno una'**
  String get smartAny;

  /// No description provided for @smartAllNote.
  ///
  /// In it, this message translates to:
  /// **'I brani devono rispettare tutti i filtri.'**
  String get smartAllNote;

  /// No description provided for @smartAnyNote.
  ///
  /// In it, this message translates to:
  /// **'Basta che un filtro sia rispettato.'**
  String get smartAnyNote;

  /// No description provided for @smartAddFilter.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi filtro'**
  String get smartAddFilter;

  /// No description provided for @smartGroupMusic.
  ///
  /// In it, this message translates to:
  /// **'Musica'**
  String get smartGroupMusic;

  /// No description provided for @smartGroupListening.
  ///
  /// In it, this message translates to:
  /// **'Ascolto'**
  String get smartGroupListening;

  /// No description provided for @smartGroupFile.
  ///
  /// In it, this message translates to:
  /// **'File'**
  String get smartGroupFile;

  /// No description provided for @smartFieldAlbumArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista dell’album'**
  String get smartFieldAlbumArtist;

  /// No description provided for @smartFieldCountry.
  ///
  /// In it, this message translates to:
  /// **'Nazionalità'**
  String get smartFieldCountry;

  /// No description provided for @smartFieldPlays.
  ///
  /// In it, this message translates to:
  /// **'Ascolti'**
  String get smartFieldPlays;

  /// No description provided for @smartFieldLastPlayed.
  ///
  /// In it, this message translates to:
  /// **'Ultimo ascolto'**
  String get smartFieldLastPlayed;

  /// No description provided for @smartFieldAdded.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto'**
  String get smartFieldAdded;

  /// No description provided for @smartFieldBitrate.
  ///
  /// In it, this message translates to:
  /// **'Bitrate'**
  String get smartFieldBitrate;

  /// No description provided for @smartFieldFolder.
  ///
  /// In it, this message translates to:
  /// **'Cartella'**
  String get smartFieldFolder;

  /// No description provided for @smartFlagLyrics.
  ///
  /// In it, this message translates to:
  /// **'Con testo'**
  String get smartFlagLyrics;

  /// No description provided for @smartEnrichedOnly.
  ///
  /// In it, this message translates to:
  /// **'Solo per i brani arricchiti'**
  String get smartEnrichedOnly;

  /// No description provided for @smartInclude.
  ///
  /// In it, this message translates to:
  /// **'Includi'**
  String get smartInclude;

  /// No description provided for @smartExclude.
  ///
  /// In it, this message translates to:
  /// **'Escludi'**
  String get smartExclude;

  /// No description provided for @smartPickValues.
  ///
  /// In it, this message translates to:
  /// **'Scegli i valori'**
  String get smartPickValues;

  /// No description provided for @smartAddValue.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi'**
  String get smartAddValue;

  /// No description provided for @smartValueHint.
  ///
  /// In it, this message translates to:
  /// **'Scrivi un valore'**
  String get smartValueHint;

  /// No description provided for @smartDone.
  ///
  /// In it, this message translates to:
  /// **'Fatto'**
  String get smartDone;

  /// No description provided for @smartIncomplete.
  ///
  /// In it, this message translates to:
  /// **'Incompleto: completalo o rimuovilo per salvare.'**
  String get smartIncomplete;

  /// No description provided for @smartRemoveFilter.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi filtro'**
  String get smartRemoveFilter;

  /// No description provided for @smartRemoveValue.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi {value}'**
  String smartRemoveValue(String value);

  /// No description provided for @smartFrom.
  ///
  /// In it, this message translates to:
  /// **'Da'**
  String get smartFrom;

  /// No description provided for @smartTo.
  ///
  /// In it, this message translates to:
  /// **'A'**
  String get smartTo;

  /// No description provided for @smartMoreThan.
  ///
  /// In it, this message translates to:
  /// **'Più di'**
  String get smartMoreThan;

  /// No description provided for @smartLessThan.
  ///
  /// In it, this message translates to:
  /// **'Meno di'**
  String get smartLessThan;

  /// No description provided for @smartEqualTo.
  ///
  /// In it, this message translates to:
  /// **'Uguale a'**
  String get smartEqualTo;

  /// No description provided for @smartAgeRecent.
  ///
  /// In it, this message translates to:
  /// **'Negli ultimi'**
  String get smartAgeRecent;

  /// No description provided for @smartAgeOlder.
  ///
  /// In it, this message translates to:
  /// **'Da più di'**
  String get smartAgeOlder;

  /// No description provided for @smartDays.
  ///
  /// In it, this message translates to:
  /// **'giorni'**
  String get smartDays;

  /// No description provided for @smartMinutes.
  ///
  /// In it, this message translates to:
  /// **'minuti'**
  String get smartMinutes;

  /// No description provided for @smartContains.
  ///
  /// In it, this message translates to:
  /// **'Contiene'**
  String get smartContains;

  /// No description provided for @smartAdvancedNote.
  ///
  /// In it, this message translates to:
  /// **'Il testo della regola, in sola lettura.'**
  String get smartAdvancedNote;

  /// No description provided for @smartNotVisual.
  ///
  /// In it, this message translates to:
  /// **'Questa regola è troppo articolata per l’editor a filtri. Resta com’è: la vedi in Avanzate e, se la salvi senza toccarla, non cambia.'**
  String get smartNotVisual;

  /// No description provided for @smartNoFilters.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi un filtro per iniziare.'**
  String get smartNoFilters;

  /// No description provided for @smartLimitShort.
  ///
  /// In it, this message translates to:
  /// **'Limite'**
  String get smartLimitShort;

  /// No description provided for @smartIs.
  ///
  /// In it, this message translates to:
  /// **'È'**
  String get smartIs;

  /// No description provided for @smartRestart.
  ///
  /// In it, this message translates to:
  /// **'Ricomincia con i filtri'**
  String get smartRestart;

  /// No description provided for @smartRestarted.
  ///
  /// In it, this message translates to:
  /// **'Regola azzerata'**
  String get smartRestarted;

  /// No description provided for @smartCountError.
  ///
  /// In it, this message translates to:
  /// **'Conteggio non disponibile. Controlla le regole.'**
  String get smartCountError;

  /// No description provided for @artistMergedNote.
  ///
  /// In it, this message translates to:
  /// **'{count} profili uniti'**
  String artistMergedNote(int count);

  /// No description provided for @artistSplit.
  ///
  /// In it, this message translates to:
  /// **'Separa profili'**
  String get artistSplit;

  /// No description provided for @artistMergeWith.
  ///
  /// In it, this message translates to:
  /// **'Unisci con…'**
  String get artistMergeWith;

  /// No description provided for @artistSameWarn.
  ///
  /// In it, this message translates to:
  /// **'Sembra lo stesso artista di un altro profilo ({name}).'**
  String artistSameWarn(String name);

  /// No description provided for @artistMergeYes.
  ///
  /// In it, this message translates to:
  /// **'Unisci'**
  String get artistMergeYes;

  /// No description provided for @artistNotSame.
  ///
  /// In it, this message translates to:
  /// **'Sono diversi'**
  String get artistNotSame;

  /// No description provided for @artistMerged.
  ///
  /// In it, this message translates to:
  /// **'Profili uniti.'**
  String get artistMerged;

  /// No description provided for @artistSplitDone.
  ///
  /// In it, this message translates to:
  /// **'Profili separati.'**
  String get artistSplitDone;

  /// No description provided for @artistNotSameDone.
  ///
  /// In it, this message translates to:
  /// **'Va bene, non lo chiederò più per questi due profili.'**
  String get artistNotSameDone;

  /// No description provided for @artistMergePick.
  ///
  /// In it, this message translates to:
  /// **'Con quale profilo?'**
  String get artistMergePick;

  /// No description provided for @mergedSheetTitle.
  ///
  /// In it, this message translates to:
  /// **'Profili uniti'**
  String get mergedSheetTitle;

  /// No description provided for @artistMainProfile.
  ///
  /// In it, this message translates to:
  /// **'Principale'**
  String get artistMainProfile;

  /// No description provided for @artistOtherProfileOf.
  ///
  /// In it, this message translates to:
  /// **'Altro profilo di {name}'**
  String artistOtherProfileOf(String name);

  /// No description provided for @artistSeparate.
  ///
  /// In it, this message translates to:
  /// **'Separa'**
  String get artistSeparate;

  /// No description provided for @artistSeparated.
  ///
  /// In it, this message translates to:
  /// **'Profilo separato.'**
  String get artistSeparated;

  /// No description provided for @settingsMergedArtists.
  ///
  /// In it, this message translates to:
  /// **'Artisti uniti'**
  String get settingsMergedArtists;

  /// No description provided for @settingsMergedArtistsHint.
  ///
  /// In it, this message translates to:
  /// **'Vedi i profili uniti e separali, o rimuovi i «diversi».'**
  String get settingsMergedArtistsHint;

  /// No description provided for @mergedArtistsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun artista unito.'**
  String get mergedArtistsEmpty;

  /// No description provided for @mergedArtistsEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Quando unisci due profili dello stesso artista, compaiono qui.'**
  String get mergedArtistsEmptyHelp;

  /// No description provided for @mergedArtistsSplitAll.
  ///
  /// In it, this message translates to:
  /// **'Separa tutto'**
  String get mergedArtistsSplitAll;

  /// No description provided for @notSameTitle.
  ///
  /// In it, this message translates to:
  /// **'Segnati come diversi'**
  String get notSameTitle;

  /// No description provided for @notSameRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi'**
  String get notSameRemove;

  /// No description provided for @podcastSearchLens.
  ///
  /// In it, this message translates to:
  /// **'Cerca podcast'**
  String get podcastSearchLens;

  /// No description provided for @podcastSubscribedLabel.
  ///
  /// In it, this message translates to:
  /// **'Già seguito'**
  String get podcastSubscribedLabel;

  /// No description provided for @podcastOriginApple.
  ///
  /// In it, this message translates to:
  /// **'Apple Podcasts'**
  String get podcastOriginApple;

  /// No description provided for @podcastChartError.
  ///
  /// In it, this message translates to:
  /// **'La classifica non risponde. Succede, non è colpa tua.'**
  String get podcastChartError;

  /// No description provided for @podcastNoFeed.
  ///
  /// In it, this message translates to:
  /// **'Apple non ha un feed per questo podcast.'**
  String get podcastNoFeed;

  /// No description provided for @podcastGenreArts.
  ///
  /// In it, this message translates to:
  /// **'Arti'**
  String get podcastGenreArts;

  /// No description provided for @podcastGenreBusiness.
  ///
  /// In it, this message translates to:
  /// **'Economia'**
  String get podcastGenreBusiness;

  /// No description provided for @podcastGenreComedy.
  ///
  /// In it, this message translates to:
  /// **'Comicità'**
  String get podcastGenreComedy;

  /// No description provided for @podcastGenreEducation.
  ///
  /// In it, this message translates to:
  /// **'Educazione'**
  String get podcastGenreEducation;

  /// No description provided for @podcastGenreKids.
  ///
  /// In it, this message translates to:
  /// **'Bambini e famiglia'**
  String get podcastGenreKids;

  /// No description provided for @podcastGenreHealth.
  ///
  /// In it, this message translates to:
  /// **'Salute e benessere'**
  String get podcastGenreHealth;

  /// No description provided for @podcastGenreTvFilm.
  ///
  /// In it, this message translates to:
  /// **'TV e cinema'**
  String get podcastGenreTvFilm;

  /// No description provided for @podcastGenreMusic.
  ///
  /// In it, this message translates to:
  /// **'Musica'**
  String get podcastGenreMusic;

  /// No description provided for @podcastGenreNews.
  ///
  /// In it, this message translates to:
  /// **'Notizie'**
  String get podcastGenreNews;

  /// No description provided for @podcastGenreReligion.
  ///
  /// In it, this message translates to:
  /// **'Religione e spiritualità'**
  String get podcastGenreReligion;

  /// No description provided for @podcastGenreScience.
  ///
  /// In it, this message translates to:
  /// **'Scienza'**
  String get podcastGenreScience;

  /// No description provided for @podcastGenreSports.
  ///
  /// In it, this message translates to:
  /// **'Sport'**
  String get podcastGenreSports;

  /// No description provided for @podcastGenreTechnology.
  ///
  /// In it, this message translates to:
  /// **'Tecnologia'**
  String get podcastGenreTechnology;

  /// No description provided for @podcastGenreSociety.
  ///
  /// In it, this message translates to:
  /// **'Società e cultura'**
  String get podcastGenreSociety;

  /// No description provided for @podcastGenreGovernment.
  ///
  /// In it, this message translates to:
  /// **'Governo'**
  String get podcastGenreGovernment;

  /// No description provided for @podcastGenreHistory.
  ///
  /// In it, this message translates to:
  /// **'Storia'**
  String get podcastGenreHistory;

  /// No description provided for @podcastGenreTrueCrime.
  ///
  /// In it, this message translates to:
  /// **'True crime'**
  String get podcastGenreTrueCrime;

  /// No description provided for @podcastSubscribeTo.
  ///
  /// In it, this message translates to:
  /// **'Segui {name}'**
  String podcastSubscribeTo(String name);

  /// Snackbar right after a pick in Search: the radio is being asked for similar songs.
  ///
  /// In it, this message translates to:
  /// **'Cerco brani simili…'**
  String get searchSimilarLooking;

  /// Snackbar once the pick plays with similar songs after it.
  ///
  /// In it, this message translates to:
  /// **'Coda: «{title}» e brani simili'**
  String searchSimilarQueued(String title);

  /// Snackbar when no similar song came (offline, source off or none found): only the pick plays.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano simile: suono solo «{title}»'**
  String searchSimilarNone(String title);

  /// Action of the snackbar: opens the queue sheet.
  ///
  /// In it, this message translates to:
  /// **'Vedi coda'**
  String get searchSeeQueue;

  /// Header of the queue sheet above the songs that follow a Search pick.
  ///
  /// In it, this message translates to:
  /// **'Simili a «{title}»'**
  String queueSimilarTo(String title);

  /// Small tag in the queue header after a Search pick: where the similar songs come from.
  ///
  /// In it, this message translates to:
  /// **'radio YouTube Music'**
  String get queueSimilarTag;

  /// Count line of the queue header after a Search pick: songs that follow, and how many are already in the library.
  ///
  /// In it, this message translates to:
  /// **'{total, plural, one{1 brano} other{{total} brani}}, {owned} già in libreria'**
  String queueSimilarCount(int total, int owned);

  /// Line of the queue header while the first similar songs are being asked.
  ///
  /// In it, this message translates to:
  /// **'Cerco i brani simili…'**
  String get queueSimilarSearching;

  /// No description provided for @dislikeSheetTitle.
  ///
  /// In it, this message translates to:
  /// **'Non ti piace il brano o l’artista?'**
  String get dislikeSheetTitle;

  /// No description provided for @dislikeSheetTrack.
  ///
  /// In it, this message translates to:
  /// **'Solo questo brano'**
  String get dislikeSheetTrack;

  /// No description provided for @dislikeSheetTrackHint.
  ///
  /// In it, this message translates to:
  /// **'«{title}» non torna, salvo che sia molto vicino a ciò che ascolti.'**
  String dislikeSheetTrackHint(String title);

  /// No description provided for @dislikeSheetArtist.
  ///
  /// In it, this message translates to:
  /// **'Tutto {artist}'**
  String dislikeSheetArtist(String artist);

  /// No description provided for @dislikeSheetArtistHint.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano di {artist} ti verrà più suggerito.'**
  String dislikeSheetArtistHint(String artist);

  /// No description provided for @dislikeArtistDone.
  ///
  /// In it, this message translates to:
  /// **'{artist} non ti verrà più suggerito'**
  String dislikeArtistDone(String artist);

  /// No description provided for @artistBlockedLabel.
  ///
  /// In it, this message translates to:
  /// **'Artista bloccato'**
  String get artistBlockedLabel;

  /// No description provided for @dislikesBlockedOn.
  ///
  /// In it, this message translates to:
  /// **'Escluso il {date}'**
  String dislikesBlockedOn(String date);

  /// No description provided for @podcastFollow.
  ///
  /// In it, this message translates to:
  /// **'Segui'**
  String get podcastFollow;

  /// No description provided for @podcastFollowing.
  ///
  /// In it, this message translates to:
  /// **'Già seguito'**
  String get podcastFollowing;

  /// No description provided for @podcastFollowLabel.
  ///
  /// In it, this message translates to:
  /// **'Segui {name}'**
  String podcastFollowLabel(String name);

  /// No description provided for @podcastUnfollowLabel.
  ///
  /// In it, this message translates to:
  /// **'Smetti di seguire {name}'**
  String podcastUnfollowLabel(String name);

  /// No description provided for @podcastPreviewNote.
  ///
  /// In it, this message translates to:
  /// **'Anteprima: non lo segui ancora. Gli episodi si ascoltano in streaming.'**
  String get podcastPreviewNote;

  /// No description provided for @podcastPreviewFollowed.
  ///
  /// In it, this message translates to:
  /// **'Ora è nei tuoi podcast. Il punto di ripresa resta salvato.'**
  String get podcastPreviewFollowed;

  /// No description provided for @podcastFollowedMsg.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto ai tuoi podcast'**
  String get podcastFollowedMsg;

  /// No description provided for @podcastUnfollowedMsg.
  ///
  /// In it, this message translates to:
  /// **'Non lo segui più. Gli episodi restano ascoltabili'**
  String get podcastUnfollowedMsg;

  /// No description provided for @podcastPlayStream.
  ///
  /// In it, this message translates to:
  /// **'Riproduci in streaming: {title}'**
  String podcastPlayStream(String title);

  /// No description provided for @podcastStreamUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Questo podcast non si ascolta ancora in streaming.'**
  String get podcastStreamUnavailable;

  /// No description provided for @podcastUnfollowTitle.
  ///
  /// In it, this message translates to:
  /// **'Smettere di seguire?'**
  String get podcastUnfollowTitle;

  /// No description provided for @podcastUnfollowBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Hai 1 episodio scaricato. Vuoi tenerlo o eliminarlo?} other{Hai {count} episodi scaricati. Vuoi tenerli o eliminarli?}}'**
  String podcastUnfollowBody(int count);

  /// No description provided for @podcastKeepDownloads.
  ///
  /// In it, this message translates to:
  /// **'Tieni'**
  String get podcastKeepDownloads;

  /// No description provided for @podcastDeleteDownloads.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get podcastDeleteDownloads;

  /// No description provided for @lyricsWrite.
  ///
  /// In it, this message translates to:
  /// **'Scrivi'**
  String get lyricsWrite;

  /// No description provided for @lyricsEdit.
  ///
  /// In it, this message translates to:
  /// **'Modifica testo'**
  String get lyricsEdit;

  /// No description provided for @lyricsDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina testo'**
  String get lyricsDelete;

  /// No description provided for @lyricsSyncSwitch.
  ///
  /// In it, this message translates to:
  /// **'Testo sincronizzato'**
  String get lyricsSyncSwitch;

  /// No description provided for @lyricsEditorTitle.
  ///
  /// In it, this message translates to:
  /// **'Testo del brano'**
  String get lyricsEditorTitle;

  /// No description provided for @lyricsEditorLabel.
  ///
  /// In it, this message translates to:
  /// **'Incolla o scrivi qui'**
  String get lyricsEditorLabel;

  /// No description provided for @lyricsEditorHint.
  ///
  /// In it, this message translates to:
  /// **'Scrivi o incolla il testo, una riga per verso.'**
  String get lyricsEditorHint;

  /// No description provided for @lyricsEditorInfo.
  ///
  /// In it, this message translates to:
  /// **'Se le righe iniziano con un tempo, come [01:23.45], il testo viene riconosciuto come sincronizzato e scorre con il brano. Altrimenti resta testo semplice. Salvarlo qui impedisce che la ricerca automatica lo sostituisca.'**
  String get lyricsEditorInfo;

  /// No description provided for @lyricsEditorSaveA11y.
  ///
  /// In it, this message translates to:
  /// **'Salva il testo'**
  String get lyricsEditorSaveA11y;

  /// No description provided for @lyricsDetectNone.
  ///
  /// In it, this message translates to:
  /// **'Niente da salvare ancora'**
  String get lyricsDetectNone;

  /// No description provided for @lyricsDetectSynced.
  ///
  /// In it, this message translates to:
  /// **'Riconosciuto come sincronizzato: {count} righe con tempo'**
  String lyricsDetectSynced(int count);

  /// No description provided for @lyricsDetectPlain.
  ///
  /// In it, this message translates to:
  /// **'Testo semplice, senza tempi'**
  String get lyricsDetectPlain;

  /// No description provided for @lyricsEmptyWarn.
  ///
  /// In it, this message translates to:
  /// **'Scrivi qualcosa prima di salvare'**
  String get lyricsEmptyWarn;

  /// No description provided for @lyricsSavedSynced.
  ///
  /// In it, this message translates to:
  /// **'Testo salvato, sincronizzato'**
  String get lyricsSavedSynced;

  /// No description provided for @lyricsSavedPlain.
  ///
  /// In it, this message translates to:
  /// **'Testo salvato, testo semplice'**
  String get lyricsSavedPlain;

  /// No description provided for @lyricsDeleted.
  ///
  /// In it, this message translates to:
  /// **'Testo eliminato'**
  String get lyricsDeleted;

  /// No description provided for @lyricsSyncedKept.
  ///
  /// In it, this message translates to:
  /// **'La versione sincronizzata è conservata: riattivala dal menu.'**
  String get lyricsSyncedKept;

  /// No description provided for @memoryOpenFolderLabel.
  ///
  /// In it, this message translates to:
  /// **'Apri la cartella {name} nel file manager. {path}'**
  String memoryOpenFolderLabel(String name, String path);

  /// No description provided for @memoryOpenFolderFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco ad aprire la cartella: percorso copiato'**
  String get memoryOpenFolderFailed;

  /// No description provided for @lyricsSyncStateOn.
  ///
  /// In it, this message translates to:
  /// **'attivo'**
  String get lyricsSyncStateOn;

  /// No description provided for @lyricsSyncStateOff.
  ///
  /// In it, this message translates to:
  /// **'disattivo'**
  String get lyricsSyncStateOff;

  /// No description provided for @lyricsDeleteFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile eliminare il testo'**
  String get lyricsDeleteFailed;

  /// No description provided for @lyricsSaveFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile salvare il testo'**
  String get lyricsSaveFailed;

  /// No description provided for @daylistSlot0.
  ///
  /// In it, this message translates to:
  /// **'Mattina presto'**
  String get daylistSlot0;

  /// No description provided for @daylistSlot1.
  ///
  /// In it, this message translates to:
  /// **'Tarda mattinata'**
  String get daylistSlot1;

  /// No description provided for @daylistSlot2.
  ///
  /// In it, this message translates to:
  /// **'Primo pomeriggio'**
  String get daylistSlot2;

  /// No description provided for @daylistSlot3.
  ///
  /// In it, this message translates to:
  /// **'Tardo pomeriggio'**
  String get daylistSlot3;

  /// No description provided for @daylistSlot4.
  ///
  /// In it, this message translates to:
  /// **'Sera'**
  String get daylistSlot4;

  /// No description provided for @daylistSlot5.
  ///
  /// In it, this message translates to:
  /// **'Tarda sera'**
  String get daylistSlot5;

  /// No description provided for @daylistSlot6.
  ///
  /// In it, this message translates to:
  /// **'Notte'**
  String get daylistSlot6;

  /// No description provided for @daylistSlot7.
  ///
  /// In it, this message translates to:
  /// **'Tarda notte'**
  String get daylistSlot7;

  /// No description provided for @daylistTitle.
  ///
  /// In it, this message translates to:
  /// **'Daylist'**
  String get daylistTitle;

  /// No description provided for @daylistNow.
  ///
  /// In it, this message translates to:
  /// **'Daylist, adesso'**
  String get daylistNow;

  /// No description provided for @daylistCardLabel.
  ///
  /// In it, this message translates to:
  /// **'Daylist: {name}. {count, plural, one{1 brano} other{{count} brani}}. Si aggiorna alle {time}'**
  String daylistCardLabel(num count, Object name, Object time);

  /// No description provided for @daylistPlay.
  ///
  /// In it, this message translates to:
  /// **'Riproduci la daylist'**
  String get daylistPlay;

  /// No description provided for @daylistUpdates.
  ///
  /// In it, this message translates to:
  /// **'Si aggiorna alle {time} con «{slot}»'**
  String daylistUpdates(Object slot, Object time);

  /// No description provided for @daylistShortNote.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Solo 1 brano: la libreria ne ha pochi per questa fascia.} other{Solo {count} brani: la libreria ne ha pochi per questa fascia.}}'**
  String daylistShortNote(num count);

  /// No description provided for @daylistSuggestedCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 suggerito} other{{count} suggeriti}} da YouTube Music'**
  String daylistSuggestedCount(num count);

  /// No description provided for @daylistSettingsOpen.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni daylist'**
  String get daylistSettingsOpen;

  /// No description provided for @settingsPageDaylist.
  ///
  /// In it, this message translates to:
  /// **'Daylist'**
  String get settingsPageDaylist;

  /// No description provided for @daylistIntro.
  ///
  /// In it, this message translates to:
  /// **'Una playlist da 50 brani che cambia a ogni fascia del giorno. Tocca una fascia per sceglierne i generi.'**
  String get daylistIntro;

  /// No description provided for @daylistSummaryPage.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 fascia attiva} other{{count} fasce attive}}'**
  String daylistSummaryPage(num count);

  /// No description provided for @daylistSlotSummary.
  ///
  /// In it, this message translates to:
  /// **'{genres}, quota {percent}%'**
  String daylistSlotSummary(Object genres, Object percent);

  /// No description provided for @daylistSlotOff.
  ///
  /// In it, this message translates to:
  /// **'Spenta'**
  String get daylistSlotOff;

  /// No description provided for @daylistTooFewWarn.
  ///
  /// In it, this message translates to:
  /// **'Meno di 15 brani: la daylist non si crea'**
  String get daylistTooFewWarn;

  /// No description provided for @daylistSlotRowLabel.
  ///
  /// In it, this message translates to:
  /// **'{name}, {time}, {summary}'**
  String daylistSlotRowLabel(Object name, Object summary, Object time);

  /// No description provided for @daylistSwitchOn.
  ///
  /// In it, this message translates to:
  /// **'{name}, acceso'**
  String daylistSwitchOn(Object name);

  /// No description provided for @daylistSwitchOff.
  ///
  /// In it, this message translates to:
  /// **'{name}, spento'**
  String daylistSwitchOff(Object name);

  /// No description provided for @daylistResetAll.
  ///
  /// In it, this message translates to:
  /// **'Ripristina i valori di serie'**
  String get daylistResetAll;

  /// No description provided for @daylistResetTitle.
  ///
  /// In it, this message translates to:
  /// **'Ripristinare tutto?'**
  String get daylistResetTitle;

  /// No description provided for @daylistResetBody.
  ///
  /// In it, this message translates to:
  /// **'Orari, generi, filtri e quote di tutte le fasce tornano ai valori di serie. Le daylist già generate restano fino al prossimo cambio.'**
  String get daylistResetBody;

  /// No description provided for @daylistResetGo.
  ///
  /// In it, this message translates to:
  /// **'Ripristina'**
  String get daylistResetGo;

  /// No description provided for @daylistSlotSwitch.
  ///
  /// In it, this message translates to:
  /// **'Daylist in questa fascia'**
  String get daylistSlotSwitch;

  /// No description provided for @daylistRegenAt.
  ///
  /// In it, this message translates to:
  /// **'Si rigenera alle {time}'**
  String daylistRegenAt(Object time);

  /// No description provided for @daylistNoCard.
  ///
  /// In it, this message translates to:
  /// **'Nessuna card in Home'**
  String get daylistNoCard;

  /// No description provided for @daylistStartsAt.
  ///
  /// In it, this message translates to:
  /// **'Inizia alle'**
  String get daylistStartsAt;

  /// No description provided for @daylistEndsAt.
  ///
  /// In it, this message translates to:
  /// **'Finisce alle {time}'**
  String daylistEndsAt(Object time);

  /// No description provided for @daylistEarlier.
  ///
  /// In it, this message translates to:
  /// **'Anticipa di un’ora'**
  String get daylistEarlier;

  /// No description provided for @daylistLater.
  ///
  /// In it, this message translates to:
  /// **'Posticipa di un’ora'**
  String get daylistLater;

  /// No description provided for @daylistPrefer.
  ///
  /// In it, this message translates to:
  /// **'Generi'**
  String get daylistPrefer;

  /// No description provided for @daylistAvoid.
  ///
  /// In it, this message translates to:
  /// **'Generi da evitare'**
  String get daylistAvoid;

  /// No description provided for @daylistAdd.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi'**
  String get daylistAdd;

  /// No description provided for @daylistAddPrefer.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi un genere da preferire'**
  String get daylistAddPrefer;

  /// No description provided for @daylistAddAvoid.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi un genere da evitare'**
  String get daylistAddAvoid;

  /// No description provided for @daylistAddNamed.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi {genre}'**
  String daylistAddNamed(Object genre);

  /// No description provided for @daylistRemovePrefer.
  ///
  /// In it, this message translates to:
  /// **'{genre}, da preferire, tocca per rimuovere'**
  String daylistRemovePrefer(Object genre);

  /// No description provided for @daylistRemoveAvoid.
  ///
  /// In it, this message translates to:
  /// **'{genre}, da evitare, tocca per rimuovere'**
  String daylistRemoveAvoid(Object genre);

  /// No description provided for @daylistShare.
  ///
  /// In it, this message translates to:
  /// **'Quota di suggeriti online'**
  String get daylistShare;

  /// No description provided for @daylistShareFrom.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti da YouTube Music'**
  String get daylistShareFrom;

  /// No description provided for @daylistShareSplit.
  ///
  /// In it, this message translates to:
  /// **'{own} brani miei + {suggested} suggeriti'**
  String daylistShareSplit(Object own, Object suggested);

  /// No description provided for @daylistResetSlot.
  ///
  /// In it, this message translates to:
  /// **'Riporta questa fascia ai valori di serie'**
  String get daylistResetSlot;

  /// No description provided for @romanization.
  ///
  /// In it, this message translates to:
  /// **'Traslitterazione'**
  String get romanization;

  /// No description provided for @romanizationEdit.
  ///
  /// In it, this message translates to:
  /// **'Modifica traslitterazione'**
  String get romanizationEdit;

  /// No description provided for @romanizationDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina traslitterazione'**
  String get romanizationDelete;

  /// No description provided for @romanizationDeleted.
  ///
  /// In it, this message translates to:
  /// **'Traslitterazione eliminata'**
  String get romanizationDeleted;

  /// No description provided for @romanizationDeleteFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile eliminare la traslitterazione'**
  String get romanizationDeleteFailed;

  /// No description provided for @romanizationSaveFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile salvare la traslitterazione'**
  String get romanizationSaveFailed;

  /// No description provided for @romanizationEditorTitle.
  ///
  /// In it, this message translates to:
  /// **'Traslitterazione del testo'**
  String get romanizationEditorTitle;

  /// No description provided for @romanizationEditorLabel.
  ///
  /// In it, this message translates to:
  /// **'Una riga per ogni riga del testo'**
  String get romanizationEditorLabel;

  /// No description provided for @romanizationEditorHint.
  ///
  /// In it, this message translates to:
  /// **'Scrivi la traslitterazione, una riga per ogni riga del testo.'**
  String get romanizationEditorHint;

  /// No description provided for @romanizationEditorInfo.
  ///
  /// In it, this message translates to:
  /// **'Le righe seguono l’ordine del testo; lascia vuota una riga senza traslitterazione. Quella scritta qui ha la precedenza su quella trovata.'**
  String get romanizationEditorInfo;

  /// No description provided for @romanizationEmptyWarn.
  ///
  /// In it, this message translates to:
  /// **'Niente da salvare'**
  String get romanizationEmptyWarn;

  /// No description provided for @romanizationSaveA11y.
  ///
  /// In it, this message translates to:
  /// **'Salva la traslitterazione'**
  String get romanizationSaveA11y;

  /// No description provided for @romanizationSaved.
  ///
  /// In it, this message translates to:
  /// **'Traslitterazione salvata'**
  String get romanizationSaved;

  /// No description provided for @romanizationUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Traslitterazione non disponibile per questo testo'**
  String get romanizationUnavailable;

  /// No description provided for @romanizationDownloading.
  ///
  /// In it, this message translates to:
  /// **'Scarico il dizionario cinese…'**
  String get romanizationDownloading;

  /// No description provided for @chineseDictionary.
  ///
  /// In it, this message translates to:
  /// **'Dizionario cinese'**
  String get chineseDictionary;

  /// No description provided for @chineseDictionaryDownload.
  ///
  /// In it, this message translates to:
  /// **'Scarica'**
  String get chineseDictionaryDownload;

  /// No description provided for @aboutCedictBody.
  ///
  /// In it, this message translates to:
  /// **'CC-CEDICT, dizionario cinese di MDBG usato per la traslitterazione. Licenza CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Fonte: https://www.mdbg.net/chinese/dictionary?page=cedict'**
  String get aboutCedictBody;

  /// No description provided for @editorDiscardBody.
  ///
  /// In it, this message translates to:
  /// **'Le modifiche non sono state salvate.'**
  String get editorDiscardBody;

  /// No description provided for @queueUpNext.
  ///
  /// In it, this message translates to:
  /// **'Prossimi in coda'**
  String get queueUpNext;

  /// No description provided for @downloadedNoPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Scaricati senza playlist'**
  String get downloadedNoPlaylist;

  /// No description provided for @downloadedNoPlaylistEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani scaricati stanno già in una playlist'**
  String get downloadedNoPlaylistEmpty;

  /// No description provided for @pauseOnZeroVolume.
  ///
  /// In it, this message translates to:
  /// **'Metti in pausa quando il volume è a zero'**
  String get pauseOnZeroVolume;

  /// No description provided for @extMatching.
  ///
  /// In it, this message translates to:
  /// **'in abbinamento'**
  String get extMatching;

  /// No description provided for @extFindByHand.
  ///
  /// In it, this message translates to:
  /// **'Cerca a mano'**
  String get extFindByHand;

  /// No description provided for @extNotFoundLabel.
  ///
  /// In it, this message translates to:
  /// **'non trovato, cerca a mano'**
  String get extNotFoundLabel;

  /// No description provided for @extDownloadAll.
  ///
  /// In it, this message translates to:
  /// **'Scarica tutto'**
  String get extDownloadAll;

  /// No description provided for @extNotPublic.
  ///
  /// In it, this message translates to:
  /// **'Questa playlist non è pubblica o non esiste'**
  String get extNotPublic;

  /// No description provided for @extUnreadable.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere questa playlist (la pagina è cambiata)'**
  String get extUnreadable;

  /// No description provided for @extExportifyFull.
  ///
  /// In it, this message translates to:
  /// **'Importa la playlist completa con Exportify'**
  String get extExportifyFull;

  /// No description provided for @extTruncated.
  ///
  /// In it, this message translates to:
  /// **'Mostro i primi {count} brani.'**
  String extTruncated(int count);

  /// No description provided for @pauseOnZeroVolumeHelp.
  ///
  /// In it, this message translates to:
  /// **'Alzando di nuovo il volume la musica riparte da sola, solo se l’ha fermata questa funzione.'**
  String get pauseOnZeroVolumeHelp;

  /// Spoken for a row of the queue block: its place among the entries added by the user.
  ///
  /// In it, this message translates to:
  /// **'Posizione {n} di {total}'**
  String queueBlockPosition(int n, int total);

  /// Name of the drag handle of a queue row, for TalkBack.
  ///
  /// In it, this message translates to:
  /// **'Trascina per riordinare'**
  String get queueReorderHandle;

  /// Number of rows a search in a list found.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 risultato} other{{count} risultati}}'**
  String resultsCount(int count);

  /// No description provided for @extSavedAs.
  ///
  /// In it, this message translates to:
  /// **'Salvata come «{name}»'**
  String extSavedAs(String name);

  /// No description provided for @extSaveNothing.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano pronto da salvare'**
  String get extSaveNothing;

  /// No description provided for @shareLinkInvalid.
  ///
  /// In it, this message translates to:
  /// **'Link di condivisione non valido'**
  String get shareLinkInvalid;

  /// No description provided for @shareImportBusy.
  ///
  /// In it, this message translates to:
  /// **'Importazione già in corso'**
  String get shareImportBusy;

  /// No description provided for @shareImportNeedsYoutube.
  ///
  /// In it, this message translates to:
  /// **'Per ascoltare serve la versione completa di FreeKmusic.'**
  String get shareImportNeedsYoutube;

  /// No description provided for @shareImportOffline.
  ///
  /// In it, this message translates to:
  /// **'Serve la connessione per importare i brani'**
  String get shareImportOffline;

  /// No description provided for @shareImportNetwork.
  ///
  /// In it, this message translates to:
  /// **'Controlla la connessione e riprova'**
  String get shareImportNetwork;

  /// No description provided for @shareImportSearching.
  ///
  /// In it, this message translates to:
  /// **'Cerco {count, plural, one{1 brano} other{{count} brani}}…'**
  String shareImportSearching(int count);

  /// No description provided for @extSavedPartial.
  ///
  /// In it, this message translates to:
  /// **'Salvata come «{name}»: {found} su {total}'**
  String extSavedPartial(String name, int found, int total);

  /// No description provided for @extRefresh.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna'**
  String get extRefresh;

  /// Snackbar of a song shared from Shazam.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto a Da Shazam: {title}'**
  String shazamAdded(String title);

  /// Snackbar of a song shared from Shazam.
  ///
  /// In it, this message translates to:
  /// **'Già in Da Shazam: {title}'**
  String shazamDuplicate(String title);

  /// Snackbar of a song shared from Shazam.
  ///
  /// In it, this message translates to:
  /// **'Non trovato su YouTube Music: {title}'**
  String shazamNotFound(String title);

  /// No description provided for @shazamOffline.
  ///
  /// In it, this message translates to:
  /// **'Nessuna connessione: il brano di Shazam non è stato aggiunto.'**
  String get shazamOffline;

  /// No description provided for @ytErrInternal.
  ///
  /// In it, this message translates to:
  /// **'Errore interno dell’app (non di YouTube): riavvia l’app e riprova'**
  String get ytErrInternal;

  /// No description provided for @activityYtDlp.
  ///
  /// In it, this message translates to:
  /// **'Scarico yt-dlp'**
  String get activityYtDlp;

  /// No description provided for @ytDlpMissingBanner.
  ///
  /// In it, this message translates to:
  /// **'Manca yt-dlp: serve per cercare e scaricare online'**
  String get ytDlpMissingBanner;

  /// No description provided for @csvImportNoPortal.
  ///
  /// In it, this message translates to:
  /// **'Il selettore file non risponde: installa xdg-desktop-portal-gtk (o xdg-desktop-portal-kde) e riavvia la sessione'**
  String get csvImportNoPortal;

  /// No description provided for @logPlayFailed.
  ///
  /// In it, this message translates to:
  /// **'Riproduzione non riuscita'**
  String get logPlayFailed;

  /// No description provided for @logPlayFailedSub.
  ///
  /// In it, this message translates to:
  /// **'{title}: {reason}'**
  String logPlayFailedSub(String title, String reason);

  /// No description provided for @chartGenrePop.
  ///
  /// In it, this message translates to:
  /// **'Pop'**
  String get chartGenrePop;

  /// No description provided for @chartGenreRap.
  ///
  /// In it, this message translates to:
  /// **'Rap e Hip-hop'**
  String get chartGenreRap;

  /// No description provided for @chartGenreRock.
  ///
  /// In it, this message translates to:
  /// **'Rock'**
  String get chartGenreRock;

  /// No description provided for @chartGenreDance.
  ///
  /// In it, this message translates to:
  /// **'Dance ed Elettronica'**
  String get chartGenreDance;

  /// No description provided for @chartGenreRnb.
  ///
  /// In it, this message translates to:
  /// **'R&B e Soul'**
  String get chartGenreRnb;

  /// No description provided for @chartGenreLatin.
  ///
  /// In it, this message translates to:
  /// **'Latina e Reggaeton'**
  String get chartGenreLatin;

  /// No description provided for @chartGenreItalian.
  ///
  /// In it, this message translates to:
  /// **'Italiana'**
  String get chartGenreItalian;

  /// No description provided for @chartGenreIndie.
  ///
  /// In it, this message translates to:
  /// **'Indie e Alternative'**
  String get chartGenreIndie;

  /// No description provided for @chartGenreJazz.
  ///
  /// In it, this message translates to:
  /// **'Jazz'**
  String get chartGenreJazz;

  /// No description provided for @chartGenreClassical.
  ///
  /// In it, this message translates to:
  /// **'Classica'**
  String get chartGenreClassical;

  /// No description provided for @chartGenreMetal.
  ///
  /// In it, this message translates to:
  /// **'Metal'**
  String get chartGenreMetal;

  /// No description provided for @chartGenreCountry.
  ///
  /// In it, this message translates to:
  /// **'Country'**
  String get chartGenreCountry;

  /// No description provided for @chartTitle.
  ///
  /// In it, this message translates to:
  /// **'Top 20: {genre}'**
  String chartTitle(String genre);

  /// No description provided for @chartSourceDeezer.
  ///
  /// In it, this message translates to:
  /// **'Classifica Deezer, aggiornata {when}'**
  String chartSourceDeezer(String when);

  /// No description provided for @chartSourceApple.
  ///
  /// In it, this message translates to:
  /// **'Classifica Apple Music, {country}, aggiornata {when}'**
  String chartSourceApple(String country, String when);

  /// No description provided for @chartGridTitle.
  ///
  /// In it, this message translates to:
  /// **'Top 20 per genere'**
  String get chartGridTitle;

  /// No description provided for @chartCountryTitle.
  ///
  /// In it, this message translates to:
  /// **'Paese delle classifiche'**
  String get chartCountryTitle;

  /// No description provided for @chartCountryAuto.
  ///
  /// In it, this message translates to:
  /// **'Automatico (regione del dispositivo)'**
  String get chartCountryAuto;

  /// No description provided for @storageWhere.
  ///
  /// In it, this message translates to:
  /// **'Dove tieni la musica'**
  String get storageWhere;

  /// No description provided for @storageModeDevice.
  ///
  /// In it, this message translates to:
  /// **'Sul dispositivo'**
  String get storageModeDevice;

  /// No description provided for @storageModeStream.
  ///
  /// In it, this message translates to:
  /// **'In streaming'**
  String get storageModeStream;

  /// No description provided for @downloadFolder.
  ///
  /// In it, this message translates to:
  /// **'Dove salvare i download'**
  String get downloadFolder;

  /// No description provided for @downloadFolderDefault.
  ///
  /// In it, this message translates to:
  /// **'Quella di Musica (predefinita)'**
  String get downloadFolderDefault;

  /// No description provided for @downloadFolderReset.
  ///
  /// In it, this message translates to:
  /// **'Torna alla cartella predefinita'**
  String get downloadFolderReset;

  /// No description provided for @downloadMemory.
  ///
  /// In it, this message translates to:
  /// **'Memoria dei download'**
  String get downloadMemory;

  /// No description provided for @downloadMemoryInternal.
  ///
  /// In it, this message translates to:
  /// **'Memoria interna'**
  String get downloadMemoryInternal;

  /// No description provided for @downloadMemorySd.
  ///
  /// In it, this message translates to:
  /// **'Scheda SD ({name})'**
  String downloadMemorySd(String name);

  /// No description provided for @downloadMemorySdMissing.
  ///
  /// In it, this message translates to:
  /// **'Scheda SD non inserita ({name})'**
  String downloadMemorySdMissing(String name);

  /// No description provided for @downloadMemoryRestart.
  ///
  /// In it, this message translates to:
  /// **'Il cambio vale dal prossimo avvio.'**
  String get downloadMemoryRestart;

  /// No description provided for @downloadMemorySdLegacy.
  ///
  /// In it, this message translates to:
  /// **'Sulla scheda SD in questa versione di Android i file stanno nella cartella dell’app e spariscono se la disinstalli.'**
  String get downloadMemorySdLegacy;

  /// No description provided for @onboardingStorageSdHint.
  ///
  /// In it, this message translates to:
  /// **'Salva i download e la cache sulla scheda SD.'**
  String get onboardingStorageSdHint;

  /// No description provided for @onboardingStorageTitle.
  ///
  /// In it, this message translates to:
  /// **'Dove tieni la musica?'**
  String get onboardingStorageTitle;

  /// No description provided for @onboardingStorageBody.
  ///
  /// In it, this message translates to:
  /// **'Puoi tenere i brani come file sul telefono o salvarli e ascoltarli in streaming. Si cambia quando vuoi nelle impostazioni.'**
  String get onboardingStorageBody;

  /// No description provided for @onboardingStorageFree.
  ///
  /// In it, this message translates to:
  /// **'Spazio libero: {size}'**
  String onboardingStorageFree(String size);

  /// No description provided for @onboardingStorageDeviceHint.
  ///
  /// In it, this message translates to:
  /// **'«Aggiungi» scarica il file: resta sul dispositivo e suona anche senza rete.'**
  String get onboardingStorageDeviceHint;

  /// No description provided for @onboardingStorageStreamHint.
  ///
  /// In it, this message translates to:
  /// **'«Aggiungi» salva il brano nella libreria senza file: si ascolta in streaming e occupa poco spazio.'**
  String get onboardingStorageStreamHint;

  /// No description provided for @queueOfflineBanner.
  ///
  /// In it, this message translates to:
  /// **'Senza rete: {count, plural, one{1 brano su {total} disponibile} other{{count} brani su {total} disponibili}}'**
  String queueOfflineBanner(int count, int total);

  /// No description provided for @addToLibrary.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi alla libreria'**
  String get addToLibrary;

  /// No description provided for @ytDownloadOnDevice.
  ///
  /// In it, this message translates to:
  /// **'Scarica sul dispositivo'**
  String get ytDownloadOnDevice;

  /// No description provided for @libraryFilterLabel.
  ///
  /// In it, this message translates to:
  /// **'Filtro della libreria'**
  String get libraryFilterLabel;

  /// No description provided for @libraryAddFailed.
  ///
  /// In it, this message translates to:
  /// **'Non sono riuscito ad aggiungere il brano alla libreria'**
  String get libraryAddFailed;

  /// No description provided for @libraryAddedSomeFailed.
  ///
  /// In it, this message translates to:
  /// **'{added} aggiunti alla libreria, {failed} non riusciti'**
  String libraryAddedSomeFailed(int added, int failed);

  /// No description provided for @libraryAddedMany.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano aggiunto alla libreria} other{{count} brani aggiunti alla libreria}}'**
  String libraryAddedMany(int count);

  /// No description provided for @libraryAddedSkipped.
  ///
  /// In it, this message translates to:
  /// **'{added} aggiunti alla libreria, {skipped} già presenti o in corso'**
  String libraryAddedSkipped(int added, int skipped);

  /// No description provided for @noStreamedTracks.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano in streaming. Usa «Aggiungi alla libreria» su un brano online.'**
  String get noStreamedTracks;

  /// No description provided for @autoBackup.
  ///
  /// In it, this message translates to:
  /// **'Backup automatico'**
  String get autoBackup;

  /// No description provided for @autoBackupHint.
  ///
  /// In it, this message translates to:
  /// **'Una volta a settimana salva un backup nella cartella che scegli, tenendo gli ultimi 3.'**
  String get autoBackupHint;

  /// No description provided for @autoBackupFolder.
  ///
  /// In it, this message translates to:
  /// **'Cartella del backup'**
  String get autoBackupFolder;

  /// No description provided for @autoBackupNever.
  ///
  /// In it, this message translates to:
  /// **'mai'**
  String get autoBackupNever;

  /// No description provided for @autoBackupSummary.
  ///
  /// In it, this message translates to:
  /// **'{folder}, ultimo: {last}'**
  String autoBackupSummary(String folder, String last);

  /// No description provided for @logBackup.
  ///
  /// In it, this message translates to:
  /// **'Backup automatico'**
  String get logBackup;

  /// No description provided for @logBackupSub.
  ///
  /// In it, this message translates to:
  /// **'Salvato nella cartella scelta.'**
  String get logBackupSub;

  /// No description provided for @autoBackupHintAndroid.
  ///
  /// In it, this message translates to:
  /// **'I backup vanno in Documenti/FreeKmusic: copiali altrove per tenerli al sicuro.'**
  String get autoBackupHintAndroid;

  /// No description provided for @logBackupFailed.
  ///
  /// In it, this message translates to:
  /// **'Backup automatico non riuscito'**
  String get logBackupFailed;

  /// No description provided for @qualityDownload.
  ///
  /// In it, this message translates to:
  /// **'Qualità dei download'**
  String get qualityDownload;

  /// No description provided for @qualityStream.
  ///
  /// In it, this message translates to:
  /// **'Qualità streaming'**
  String get qualityStream;

  /// No description provided for @qualityHigh.
  ///
  /// In it, this message translates to:
  /// **'Alta'**
  String get qualityHigh;

  /// No description provided for @qualityMedium.
  ///
  /// In it, this message translates to:
  /// **'Media (~128 kbps)'**
  String get qualityMedium;

  /// No description provided for @qualityLow.
  ///
  /// In it, this message translates to:
  /// **'Bassa (~64 kbps)'**
  String get qualityLow;

  /// No description provided for @freeSpaceTitle.
  ///
  /// In it, this message translates to:
  /// **'Libera spazio'**
  String get freeSpaceTitle;

  /// No description provided for @freeSpaceIntro.
  ///
  /// In it, this message translates to:
  /// **'Questi brani diventano in streaming: il file si elimina, restano preferiti, playlist e ascolti.'**
  String get freeSpaceIntro;

  /// No description provided for @freeSpaceStale.
  ///
  /// In it, this message translates to:
  /// **'Non ascoltati da 90 giorni'**
  String get freeSpaceStale;

  /// No description provided for @freeSpaceOthers.
  ///
  /// In it, this message translates to:
  /// **'Altri download'**
  String get freeSpaceOthers;

  /// No description provided for @freeSpaceAll.
  ///
  /// In it, this message translates to:
  /// **'Tutti i download ({n}) {size}'**
  String freeSpaceAll(int n, String size);

  /// No description provided for @freeSpaceButton.
  ///
  /// In it, this message translates to:
  /// **'Libera {size}'**
  String freeSpaceButton(String size);

  /// No description provided for @freeSpaceEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun download da liberare.'**
  String get freeSpaceEmpty;

  /// No description provided for @freeSpaceBusy.
  ///
  /// In it, this message translates to:
  /// **'Una scansione è in corso: riprova quando finisce.'**
  String get freeSpaceBusy;

  /// No description provided for @freeSpaceConfirmTitle.
  ///
  /// In it, this message translates to:
  /// **'Liberare lo spazio?'**
  String get freeSpaceConfirmTitle;

  /// No description provided for @freeSpaceConfirmBody.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano diventa in streaming e il suo file viene eliminato.} other{{n} brani diventano in streaming e i loro file vengono eliminati.}}'**
  String freeSpaceConfirmBody(int n);

  /// No description provided for @freeSpaceDone.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano liberato} other{{n} brani liberati}}, {size}'**
  String freeSpaceDone(int n, String size);

  /// No description provided for @freeSpaceFailed.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano non è stato liberato: il file è rimasto dov’è.} other{{n} brani non sono stati liberati: i file sono rimasti dove sono.}}'**
  String freeSpaceFailed(int n);

  /// No description provided for @keepOfflineQueued.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano in download} other{{n} brani in download}}'**
  String keepOfflineQueued(int n);

  /// No description provided for @keepOfflineAlready.
  ///
  /// In it, this message translates to:
  /// **'Già tutti offline'**
  String get keepOfflineAlready;

  /// No description provided for @logVanishedReplaced.
  ///
  /// In it, this message translates to:
  /// **'Brano sostituito: {name}'**
  String logVanishedReplaced(String name);

  /// No description provided for @logVanishedGone.
  ///
  /// In it, this message translates to:
  /// **'Brano non più disponibile: {name}'**
  String logVanishedGone(String name);

  /// No description provided for @karaoke.
  ///
  /// In it, this message translates to:
  /// **'Karaoke'**
  String get karaoke;

  /// No description provided for @karaokeVoice.
  ///
  /// In it, this message translates to:
  /// **'Voce'**
  String get karaokeVoice;

  /// No description provided for @karaokePercent.
  ///
  /// In it, this message translates to:
  /// **'{percent} %'**
  String karaokePercent(int percent);

  /// No description provided for @karaokePill.
  ///
  /// In it, this message translates to:
  /// **'Voce {percent} %'**
  String karaokePill(int percent);

  /// No description provided for @karaokeBypassed.
  ///
  /// In it, this message translates to:
  /// **'Spento su episodi e radio'**
  String get karaokeBypassed;

  /// No description provided for @karaokeHighQualityNote.
  ///
  /// In it, this message translates to:
  /// **'Separazione sul telefono, circa 1–2 minuti.'**
  String get karaokeHighQualityNote;

  /// No description provided for @karaokeHighQualityModel.
  ///
  /// In it, this message translates to:
  /// **'Scarico il modello'**
  String get karaokeHighQualityModel;

  /// No description provided for @karaokeHighQualitySeparating.
  ///
  /// In it, this message translates to:
  /// **'Separazione sul telefono'**
  String get karaokeHighQualitySeparating;

  /// No description provided for @karaokeHighQualityWaiting.
  ///
  /// In it, this message translates to:
  /// **'In attesa che il brano sia scaricato'**
  String get karaokeHighQualityWaiting;

  /// No description provided for @karaokeHighQualityFailed.
  ///
  /// In it, this message translates to:
  /// **'Separazione non riuscita: resta l’originale.'**
  String get karaokeHighQualityFailed;

  /// No description provided for @showKaraoke.
  ///
  /// In it, this message translates to:
  /// **'Mostra il karaoke'**
  String get showKaraoke;

  /// No description provided for @showKaraokeHint.
  ///
  /// In it, this message translates to:
  /// **'Il pulsante del microfono nel player'**
  String get showKaraokeHint;

  /// No description provided for @karaokeCostModel.
  ///
  /// In it, this message translates to:
  /// **'Scarica {mb} MB la prima volta'**
  String karaokeCostModel(int mb);

  /// No description provided for @karaokeCostTrack.
  ///
  /// In it, this message translates to:
  /// **'Il brano va scaricato per intero'**
  String get karaokeCostTrack;

  /// No description provided for @karaokeStart.
  ///
  /// In it, this message translates to:
  /// **'Avvia'**
  String get karaokeStart;

  /// No description provided for @karaokeRetry.
  ///
  /// In it, this message translates to:
  /// **'Riprova'**
  String get karaokeRetry;

  /// No description provided for @grantPermission.
  ///
  /// In it, this message translates to:
  /// **'Concedi'**
  String get grantPermission;

  /// No description provided for @audioPermissionBanner.
  ///
  /// In it, this message translates to:
  /// **'Senza il permesso di leggere l’audio, FreeKmusic non vede la tua musica.'**
  String get audioPermissionBanner;

  /// No description provided for @playbackErrorsInRow.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano non riproducibile} other{{count} brani non riproducibili}}'**
  String playbackErrorsInRow(int count);

  /// No description provided for @karaokeIdleReminder.
  ///
  /// In it, this message translates to:
  /// **'Karaoke acceso da 20 minuti senza usarlo'**
  String get karaokeIdleReminder;

  /// No description provided for @karaokeTurnOff.
  ///
  /// In it, this message translates to:
  /// **'Spegni'**
  String get karaokeTurnOff;

  /// No description provided for @instrumentalTrack.
  ///
  /// In it, this message translates to:
  /// **'Brano strumentale'**
  String get instrumentalTrack;

  /// No description provided for @backupContents.
  ///
  /// In it, this message translates to:
  /// **'Il backup contiene: libreria, copertine, playlist (anche intelligenti) e preferiti, ascolti, testi, radio, podcast, artisti seguiti, impostazioni e temi. La musica non c’è.'**
  String get backupContents;

  /// No description provided for @backupExportPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Esporta playlist'**
  String get backupExportPlaylists;

  /// No description provided for @backupExportPlaylistsHint.
  ///
  /// In it, this message translates to:
  /// **'Un file per playlist, per usarle altrove.'**
  String get backupExportPlaylistsHint;

  /// No description provided for @backupImportPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Importa playlist'**
  String get backupImportPlaylists;

  /// No description provided for @backupImportPlaylistsHint.
  ///
  /// In it, this message translates to:
  /// **'Da un file di playlist (CSV).'**
  String get backupImportPlaylistsHint;

  /// No description provided for @restoreRestarting.
  ///
  /// In it, this message translates to:
  /// **'Pronto: l’app si riavvia per completare il ripristino.'**
  String get restoreRestarting;

  /// No description provided for @restoreSearchOnline.
  ///
  /// In it, this message translates to:
  /// **'Cerca online'**
  String get restoreSearchOnline;

  /// No description provided for @restoreListCopied.
  ///
  /// In it, this message translates to:
  /// **'Elenco copiato negli appunti'**
  String get restoreListCopied;

  /// No description provided for @deselectAll.
  ///
  /// In it, this message translates to:
  /// **'Deseleziona tutto'**
  String get deselectAll;

  /// No description provided for @downloadBarDone.
  ///
  /// In it, this message translates to:
  /// **'Scaricato'**
  String get downloadBarDone;

  /// No description provided for @downloadBarProgress.
  ///
  /// In it, this message translates to:
  /// **'Scarico… {percent}%'**
  String downloadBarProgress(int percent);

  /// No description provided for @csvImportDownloadToo.
  ///
  /// In it, this message translates to:
  /// **'Scarica anche i file'**
  String get csvImportDownloadToo;

  /// No description provided for @csvImportDownloadTooHint.
  ///
  /// In it, this message translates to:
  /// **'Di norma i brani si salvano in streaming, senza file. Accesa, li scarica anche sul dispositivo.'**
  String get csvImportDownloadTooHint;

  /// No description provided for @onboardingFoldersDownloadsNote.
  ///
  /// In it, this message translates to:
  /// **'I brani che scarichi vanno nella cartella FreeKmusic, dentro la cartella che scegli qui.'**
  String get onboardingFoldersDownloadsNote;

  /// No description provided for @albumMissingTitle.
  ///
  /// In it, this message translates to:
  /// **'Altri brani dell’album'**
  String get albumMissingTitle;

  /// No description provided for @incomingStreams.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano in streaming} other{{n} brani in streaming}}'**
  String incomingStreams(int n);

  /// No description provided for @keepOfflineMeteredAsk.
  ///
  /// In it, this message translates to:
  /// **'Stai usando i dati mobili. {n, plural, one{1 brano} other{{n} brani}}, circa {mb} MB: scaricare?'**
  String keepOfflineMeteredAsk(int n, int mb);

  /// No description provided for @modelsTitle.
  ///
  /// In it, this message translates to:
  /// **'Traduzioni e dizionari scaricati'**
  String get modelsTitle;

  /// No description provided for @modelsSummary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Nessuno installato} one{1 installato, {size}} other{{count} installati, {size}}}'**
  String modelsSummary(int count, String size);

  /// No description provided for @modelsUsed.
  ///
  /// In it, this message translates to:
  /// **'Spazio occupato: {size}'**
  String modelsUsed(String size);

  /// No description provided for @modelsInstalledSize.
  ///
  /// In it, this message translates to:
  /// **'Installato, {size}'**
  String modelsInstalledSize(String size);

  /// No description provided for @modelsNotInstalledSize.
  ///
  /// In it, this message translates to:
  /// **'Non installato, circa {size}'**
  String modelsNotInstalledSize(String size);

  /// No description provided for @modelsDownloading.
  ///
  /// In it, this message translates to:
  /// **'In scaricamento…'**
  String get modelsDownloading;

  /// No description provided for @modelsQueued.
  ///
  /// In it, this message translates to:
  /// **'In coda'**
  String get modelsQueued;

  /// No description provided for @modelsOffline.
  ///
  /// In it, this message translates to:
  /// **'Serve la connessione per scaricare i modelli.'**
  String get modelsOffline;

  /// No description provided for @modelsLoadFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile leggere i modelli.'**
  String get modelsLoadFailed;

  /// No description provided for @modelsCancelled.
  ///
  /// In it, this message translates to:
  /// **'Annullato. Il download già partito di una lingua non si può fermare.'**
  String get modelsCancelled;

  /// No description provided for @modelsDeleteOne.
  ///
  /// In it, this message translates to:
  /// **'Elimina {name}'**
  String modelsDeleteOne(String name);

  /// No description provided for @modelsDownloadSelected.
  ///
  /// In it, this message translates to:
  /// **'Scarica selezionati ({count})'**
  String modelsDownloadSelected(int count);

  /// No description provided for @modelsDeleteSelected.
  ///
  /// In it, this message translates to:
  /// **'Elimina selezionati ({count})'**
  String modelsDeleteSelected(int count);

  /// No description provided for @modelsDownloadTitle.
  ///
  /// In it, this message translates to:
  /// **'Scaricare i modelli selezionati?'**
  String get modelsDownloadTitle;

  /// No description provided for @modelsDownloadBody.
  ///
  /// In it, this message translates to:
  /// **'Si scaricano circa {size}.'**
  String modelsDownloadBody(String size);

  /// No description provided for @modelsDownloadMeteredBody.
  ///
  /// In it, this message translates to:
  /// **'Stai usando i dati mobili. Si scaricano circa {size}: continuare?'**
  String modelsDownloadMeteredBody(String size);

  /// No description provided for @modelsDeleteTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare i modelli selezionati?'**
  String get modelsDeleteTitle;

  /// No description provided for @modelsDeleteBody.
  ///
  /// In it, this message translates to:
  /// **'Si liberano circa {size}. Si possono scaricare di nuovo da qui.'**
  String modelsDeleteBody(String size);

  /// No description provided for @modelsDownloadFailed.
  ///
  /// In it, this message translates to:
  /// **'Download non riuscito: {name}. Controlla la connessione e riprova.'**
  String modelsDownloadFailed(String name);

  /// No description provided for @modelsDeleteFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile eliminare: {name}. Riprova.'**
  String modelsDeleteFailed(String name);

  /// No description provided for @syncNow.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza ora'**
  String get syncNow;

  /// No description provided for @syncRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist rimossa} other{{count} playlist rimosse}}'**
  String syncRemoved(int count);

  /// No description provided for @syncFavAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 preferito aggiunto} other{{count} preferiti aggiunti}}'**
  String syncFavAdded(int count);

  /// No description provided for @syncFavRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 preferito rimosso} other{{count} preferiti rimossi}}'**
  String syncFavRemoved(int count);

  /// No description provided for @syncSavedAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano salvato} other{{count} brani salvati}}'**
  String syncSavedAdded(int count);

  /// No description provided for @syncSavedRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso dai salvati} other{{count} brani rimossi dai salvati}}'**
  String syncSavedRemoved(int count);

  /// No description provided for @syncHeartAdded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 cuore aggiunto} other{{count} cuori aggiunti}}'**
  String syncHeartAdded(int count);

  /// No description provided for @syncHeartRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 cuore rimosso} other{{count} cuori rimossi}}'**
  String syncHeartRemoved(int count);

  /// No description provided for @syncTexts.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 testo} other{{count} testi}}'**
  String syncTexts(int count);

  /// No description provided for @syncPlays.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 ascolto} other{{count} ascolti}}'**
  String syncPlays(int count);

  /// No description provided for @syncIncoming.
  ///
  /// In it, this message translates to:
  /// **'In arrivo: {items}'**
  String syncIncoming(String items);

  /// No description provided for @syncSettingsTitle.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni diverse (scegli quali applicare)'**
  String get syncSettingsTitle;

  /// No description provided for @syncSettingValues.
  ///
  /// In it, this message translates to:
  /// **'qui: {local}, lì: {remote}'**
  String syncSettingValues(String local, String remote);

  /// No description provided for @syncOn.
  ///
  /// In it, this message translates to:
  /// **'attivo'**
  String get syncOn;

  /// No description provided for @syncOff.
  ///
  /// In it, this message translates to:
  /// **'disattivo'**
  String get syncOff;

  /// No description provided for @syncSettingUndo.
  ///
  /// In it, this message translates to:
  /// **'Dopo un’azione mostra «Annulla»'**
  String get syncSettingUndo;

  /// No description provided for @syncSettingSortDirection.
  ///
  /// In it, this message translates to:
  /// **'Direzione dell’ordinamento'**
  String get syncSettingSortDirection;

  /// No description provided for @syncSettingShuffleEvery.
  ///
  /// In it, this message translates to:
  /// **'Casuale+: un suggerito ogni quanti brani'**
  String get syncSettingShuffleEvery;

  /// No description provided for @syncSettingCrossfade.
  ///
  /// In it, this message translates to:
  /// **'Durata della dissolvenza'**
  String get syncSettingCrossfade;

  /// No description provided for @syncRemovalNote.
  ///
  /// In it, this message translates to:
  /// **'Alcuni elementi verranno rimossi dalla libreria di questo dispositivo. I file non vengono mai eliminati.'**
  String get syncRemovalNote;

  /// No description provided for @syncApplyRemoving.
  ///
  /// In it, this message translates to:
  /// **'Applica e rimuovi {count}'**
  String syncApplyRemoving(int count);

  /// No description provided for @syncNotMineNote.
  ///
  /// In it, this message translates to:
  /// **'Arrivano solo le playlist. Se ti aspettavi altro, segna questo dispositivo come tuo anche sull’altro.'**
  String get syncNotMineNote;

  /// No description provided for @syncDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Niente da sincronizzare} one{Sincronizzato: 1 elemento} other{Sincronizzati: {count} elementi}}'**
  String syncDone(int count);

  /// No description provided for @updateArrived.
  ///
  /// In it, this message translates to:
  /// **'È arrivata la {version}'**
  String updateArrived(String version);

  /// No description provided for @updateFrom.
  ///
  /// In it, this message translates to:
  /// **'dalla {version}'**
  String updateFrom(String version);

  /// No description provided for @updateWithSize.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna ({size} MB)'**
  String updateWithSize(int size);

  /// No description provided for @updateSelfHint.
  ///
  /// In it, this message translates to:
  /// **'L’app si chiude, si aggiorna e si riapre. I tuoi dati restano.'**
  String get updateSelfHint;

  /// No description provided for @updateBrowserHint.
  ///
  /// In it, this message translates to:
  /// **'Si apre il browser per scaricare il file. I tuoi dati restano.'**
  String get updateBrowserHint;

  /// No description provided for @updateKeepListening.
  ///
  /// In it, this message translates to:
  /// **'Puoi continuare ad ascoltare.'**
  String get updateKeepListening;

  /// No description provided for @updateHighlight.
  ///
  /// In it, this message translates to:
  /// **'In evidenza'**
  String get updateHighlight;

  /// No description provided for @updateAlsoHere.
  ///
  /// In it, this message translates to:
  /// **'Anche in questa versione'**
  String get updateAlsoHere;

  /// No description provided for @updateFixes.
  ///
  /// In it, this message translates to:
  /// **'Correzioni ({count})'**
  String updateFixes(int count);

  /// No description provided for @updateFixesGeneric.
  ///
  /// In it, this message translates to:
  /// **'Correzioni e miglioramenti'**
  String get updateFixesGeneric;

  /// No description provided for @updateAllChanges.
  ///
  /// In it, this message translates to:
  /// **'Tutte le modifiche su GitHub'**
  String get updateAllChanges;

  /// No description provided for @whatsNewTitle.
  ///
  /// In it, this message translates to:
  /// **'Aggiornata alla {version}'**
  String whatsNewTitle(String version);

  /// No description provided for @whatsNewSafe.
  ///
  /// In it, this message translates to:
  /// **'La libreria, le playlist e le impostazioni sono dove le avevi lasciate.'**
  String get whatsNewSafe;

  /// No description provided for @whatsNewStart.
  ///
  /// In it, this message translates to:
  /// **'Fine'**
  String get whatsNewStart;

  /// No description provided for @whatsNewTile.
  ///
  /// In it, this message translates to:
  /// **'Novità della versione'**
  String get whatsNewTile;

  /// No description provided for @updateNews.
  ///
  /// In it, this message translates to:
  /// **'Novità'**
  String get updateNews;

  /// No description provided for @updateNew.
  ///
  /// In it, this message translates to:
  /// **'nuova'**
  String get updateNew;

  /// No description provided for @shareKindTrack.
  ///
  /// In it, this message translates to:
  /// **'Brano'**
  String get shareKindTrack;

  /// No description provided for @shareUntitled.
  ///
  /// In it, this message translates to:
  /// **'Senza titolo'**
  String get shareUntitled;

  /// No description provided for @libraryHistorySub.
  ///
  /// In it, this message translates to:
  /// **'Ultimi ascolti'**
  String get libraryHistorySub;

  /// No description provided for @genresCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 genere} other{{count} generi}}'**
  String genresCount(int count);

  /// No description provided for @openOutsideLibrary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Il file è fuori dalle cartelle della libreria} other{{count} file sono fuori dalle cartelle della libreria}}'**
  String openOutsideLibrary(int count);

  /// No description provided for @openAddToLibrary.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi alla libreria'**
  String get openAddToLibrary;

  /// No description provided for @openPortalFile.
  ///
  /// In it, this message translates to:
  /// **'Il file è fuori dalle cartelle che l’app può leggere: aggiungi la sua cartella dalla Libreria'**
  String get openPortalFile;

  /// No description provided for @flatpakDataTitle.
  ///
  /// In it, this message translates to:
  /// **'Dati di una versione precedente?'**
  String get flatpakDataTitle;

  /// No description provided for @flatpakDataBody.
  ///
  /// In it, this message translates to:
  /// **'Questa app Flatpak usa una cartella dati sua, vuota. Se prima usavi AppImage o deb, la tua libreria è in {oldDir}. Per portarla qui chiudi l’app, incolla in un terminale (fuori dal Flatpak) questo comando e poi riapri l’app: i dati e le impostazioni finiranno in {newDir}. L’app non copia nulla da sola.'**
  String flatpakDataBody(String oldDir, String newDir);

  /// No description provided for @flatpakDataCopy.
  ///
  /// In it, this message translates to:
  /// **'Copia comando'**
  String get flatpakDataCopy;

  /// No description provided for @updateFlatpakHint.
  ///
  /// In it, this message translates to:
  /// **'Scarico il file; poi chiudi l’app e incolla il comando in un terminale.'**
  String get updateFlatpakHint;

  /// No description provided for @tableSortBy.
  ///
  /// In it, this message translates to:
  /// **'Ordina per {column}'**
  String tableSortBy(String column);

  /// No description provided for @tableSortedAscending.
  ///
  /// In it, this message translates to:
  /// **'{column}, in ordine crescente'**
  String tableSortedAscending(String column);

  /// No description provided for @tableSortedDescending.
  ///
  /// In it, this message translates to:
  /// **'{column}, in ordine decrescente'**
  String tableSortedDescending(String column);

  /// No description provided for @tableNumberColumn.
  ///
  /// In it, this message translates to:
  /// **'Numero'**
  String get tableNumberColumn;

  /// No description provided for @viewDensity.
  ///
  /// In it, this message translates to:
  /// **'Densità della griglia'**
  String get viewDensity;

  /// No description provided for @densitySmall.
  ///
  /// In it, this message translates to:
  /// **'piccola'**
  String get densitySmall;

  /// No description provided for @densityMedium.
  ///
  /// In it, this message translates to:
  /// **'media'**
  String get densityMedium;

  /// No description provided for @densityLarge.
  ///
  /// In it, this message translates to:
  /// **'grande'**
  String get densityLarge;

  /// No description provided for @settingsPageShortcuts.
  ///
  /// In it, this message translates to:
  /// **'Scorciatoie'**
  String get settingsPageShortcuts;

  /// No description provided for @shortcutGroupPlayback.
  ///
  /// In it, this message translates to:
  /// **'Riproduzione'**
  String get shortcutGroupPlayback;

  /// No description provided for @shortcutGroupNavigation.
  ///
  /// In it, this message translates to:
  /// **'Navigazione'**
  String get shortcutGroupNavigation;

  /// No description provided for @shortcutGroupSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca'**
  String get shortcutGroupSearch;

  /// No description provided for @shortcutGroupApp.
  ///
  /// In it, this message translates to:
  /// **'Applicazione'**
  String get shortcutGroupApp;

  /// No description provided for @shortcutPlayPause.
  ///
  /// In it, this message translates to:
  /// **'Riproduci o metti in pausa'**
  String get shortcutPlayPause;

  /// No description provided for @shortcutPrevious.
  ///
  /// In it, this message translates to:
  /// **'Brano precedente'**
  String get shortcutPrevious;

  /// No description provided for @shortcutNext.
  ///
  /// In it, this message translates to:
  /// **'Brano successivo'**
  String get shortcutNext;

  /// No description provided for @shortcutVolumeDown.
  ///
  /// In it, this message translates to:
  /// **'Volume più basso'**
  String get shortcutVolumeDown;

  /// No description provided for @shortcutVolumeUp.
  ///
  /// In it, this message translates to:
  /// **'Volume più alto'**
  String get shortcutVolumeUp;

  /// No description provided for @shortcutBack.
  ///
  /// In it, this message translates to:
  /// **'Indietro'**
  String get shortcutBack;

  /// No description provided for @shortcutForward.
  ///
  /// In it, this message translates to:
  /// **'Avanti'**
  String get shortcutForward;

  /// No description provided for @shortcutReload.
  ///
  /// In it, this message translates to:
  /// **'Ricarica la pagina'**
  String get shortcutReload;

  /// No description provided for @shortcutSettings.
  ///
  /// In it, this message translates to:
  /// **'Apri le impostazioni'**
  String get shortcutSettings;

  /// No description provided for @shortcutSearch.
  ///
  /// In it, this message translates to:
  /// **'Vai a Cerca'**
  String get shortcutSearch;

  /// No description provided for @shortcutPasteLink.
  ///
  /// In it, this message translates to:
  /// **'Cerca e incolla un link'**
  String get shortcutPasteLink;

  /// No description provided for @shortcutShowList.
  ///
  /// In it, this message translates to:
  /// **'Mostra l’elenco delle scorciatoie'**
  String get shortcutShowList;

  /// No description provided for @shortcutQuit.
  ///
  /// In it, this message translates to:
  /// **'Chiudi FreeKmusic'**
  String get shortcutQuit;

  /// No description provided for @shortcutKeySpace.
  ///
  /// In it, this message translates to:
  /// **'Spazio'**
  String get shortcutKeySpace;

  /// No description provided for @trayPlayPause.
  ///
  /// In it, this message translates to:
  /// **'Riproduci/Pausa'**
  String get trayPlayPause;

  /// No description provided for @trayNext.
  ///
  /// In it, this message translates to:
  /// **'Successivo'**
  String get trayNext;

  /// No description provided for @trayShowHide.
  ///
  /// In it, this message translates to:
  /// **'Mostra/Nascondi'**
  String get trayShowHide;

  /// No description provided for @trayQuit.
  ///
  /// In it, this message translates to:
  /// **'Esci'**
  String get trayQuit;

  /// No description provided for @closeToTray.
  ///
  /// In it, this message translates to:
  /// **'Chiudendo la finestra la musica continua'**
  String get closeToTray;

  /// No description provided for @closeToTrayHint.
  ///
  /// In it, this message translates to:
  /// **'Chiudere la finestra lascia la musica in sottofondo, con il menu nella barra di sistema. Spento su Linux: GNOME mostra la barra solo con l’estensione AppIndicator.'**
  String get closeToTrayHint;

  /// No description provided for @closeToTrayUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Questo desktop non ha una barra di sistema: la finestra si chiude sempre.'**
  String get closeToTrayUnavailable;

  /// No description provided for @dropHint.
  ///
  /// In it, this message translates to:
  /// **'Rilascia per ascoltare'**
  String get dropHint;

  /// No description provided for @dropRejected.
  ///
  /// In it, this message translates to:
  /// **'Trascina solo file audio, non cartelle'**
  String get dropRejected;

  /// No description provided for @playlistSearchOrCreate.
  ///
  /// In it, this message translates to:
  /// **'Cerca o crea una playlist'**
  String get playlistSearchOrCreate;

  /// No description provided for @playlistCreateNamed.
  ///
  /// In it, this message translates to:
  /// **'Crea «{name}»'**
  String playlistCreateNamed(String name);

  /// No description provided for @addToNPlaylists.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Aggiungi a 1 playlist} other{Aggiungi a {n} playlist}}'**
  String addToNPlaylists(int n);

  /// No description provided for @alreadyPresent.
  ///
  /// In it, this message translates to:
  /// **'Già presente'**
  String get alreadyPresent;

  /// No description provided for @addedToNPlaylists.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Aggiunto a 1 playlist} other{Aggiunto a {n} playlist}}'**
  String addedToNPlaylists(int n);

  /// No description provided for @noPlaylistNamed.
  ///
  /// In it, this message translates to:
  /// **'Nessuna playlist chiamata «{name}»'**
  String noPlaylistNamed(String name);

  /// No description provided for @playlistAddFailed.
  ///
  /// In it, this message translates to:
  /// **'Non sono riuscito ad aggiungere i brani a una playlist'**
  String get playlistAddFailed;

  /// No description provided for @smartMixSwitch.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi brani simili che non hai'**
  String get smartMixSwitch;

  /// No description provided for @offerNothingToSend.
  ///
  /// In it, this message translates to:
  /// **'Nessuno di questi brani si può inviare'**
  String get offerNothingToSend;

  /// No description provided for @offerPartialMissing.
  ///
  /// In it, this message translates to:
  /// **'{sent, plural, one{Inviato 1 brano} other{Inviati {sent} brani}} su {total} a {name}: {n, plural, one{1 file mancante} other{{n} file mancanti}}'**
  String offerPartialMissing(int sent, int total, String name, int n);

  /// No description provided for @offerPartialUnsupported.
  ///
  /// In it, this message translates to:
  /// **'{sent, plural, one{Inviato 1 brano} other{Inviati {sent} brani}} su {total} a {name}: {n, plural, one{1 streaming non YouTube, non inviabile} other{{n} streaming non YouTube, non inviabili}}'**
  String offerPartialUnsupported(int sent, int total, String name, int n);

  /// No description provided for @offerPartialShadow.
  ///
  /// In it, this message translates to:
  /// **'{sent, plural, one{Inviato 1 brano} other{Inviati {sent} brani}} su {total} a {name}: {n, plural, one{1 non disponibile su questo dispositivo} other{{n} non disponibili su questo dispositivo}}'**
  String offerPartialShadow(int sent, int total, String name, int n);

  /// No description provided for @offerPartialMixed.
  ///
  /// In it, this message translates to:
  /// **'{sent, plural, one{Inviato 1 brano} other{Inviati {sent} brani}} su {total} a {name}: {n, plural, one{1 non si può inviare} other{{n} non si possono inviare}}'**
  String offerPartialMixed(int sent, int total, String name, int n);

  /// No description provided for @incomingPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Playlist «{name}»'**
  String incomingPlaylist(String name);

  /// No description provided for @continueOn.
  ///
  /// In it, this message translates to:
  /// **'Continua su {name}'**
  String continueOn(String name);

  /// No description provided for @continueFrom.
  ///
  /// In it, this message translates to:
  /// **'Continua qui da {name}'**
  String continueFrom(String name);

  /// No description provided for @continueUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Non raggiungibile'**
  String get continueUnreachable;

  /// No description provided for @continueOutdated.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna l’app per continuare qui'**
  String get continueOutdated;

  /// No description provided for @continueJamNote.
  ///
  /// In it, this message translates to:
  /// **'Esci dalla Jam per continuare altrove'**
  String get continueJamNote;

  /// No description provided for @continueListeningOn.
  ///
  /// In it, this message translates to:
  /// **'In ascolto su {name}'**
  String continueListeningOn(String name);

  /// No description provided for @continueListeningResume.
  ///
  /// In it, this message translates to:
  /// **'In ascolto su {name}: Continua qui'**
  String continueListeningResume(String name);

  /// No description provided for @continueResumeTrack.
  ///
  /// In it, this message translates to:
  /// **'Continua qui: {track}'**
  String continueResumeTrack(String track);

  /// No description provided for @continueArrived.
  ///
  /// In it, this message translates to:
  /// **'Continua da {name}'**
  String continueArrived(String name);

  /// No description provided for @continueSkipped.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano saltato} other{{count} brani saltati}}'**
  String continueSkipped(int count);

  /// No description provided for @continueArrivedSkipped.
  ///
  /// In it, this message translates to:
  /// **'Continua da {name}, {skipped}'**
  String continueArrivedSkipped(String name, String skipped);

  /// No description provided for @continueDone.
  ///
  /// In it, this message translates to:
  /// **'Continua su {name}: fatto'**
  String continueDone(String name);

  /// No description provided for @continueFailUnreachable.
  ///
  /// In it, this message translates to:
  /// **'{name} non è raggiungibile'**
  String continueFailUnreachable(String name);

  /// No description provided for @continueFailRefused.
  ///
  /// In it, this message translates to:
  /// **'{name} non ha accettato'**
  String continueFailRefused(String name);

  /// No description provided for @continueFailTimeout.
  ///
  /// In it, this message translates to:
  /// **'{name} non ha risposto in tempo'**
  String continueFailTimeout(String name);

  /// No description provided for @continueFailBusy.
  ///
  /// In it, this message translates to:
  /// **'Un passaggio è già in corso'**
  String get continueFailBusy;

  /// No description provided for @continueFailOutdated.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna l’app su {name} per continuare'**
  String continueFailOutdated(String name);

  /// No description provided for @continueFailNothing.
  ///
  /// In it, this message translates to:
  /// **'Non c’è niente in riproduzione'**
  String get continueFailNothing;

  /// No description provided for @continueSharingWith.
  ///
  /// In it, this message translates to:
  /// **'Condivido brani con {name}'**
  String continueSharingWith(String name);

  /// No description provided for @continueSuggestion.
  ///
  /// In it, this message translates to:
  /// **'Su {name} sta suonando {track}'**
  String continueSuggestion(String name, String track);

  /// No description provided for @continueSuggestionAction.
  ///
  /// In it, this message translates to:
  /// **'Continua qui'**
  String get continueSuggestionAction;

  /// No description provided for @continueSuggestionDismiss.
  ///
  /// In it, this message translates to:
  /// **'Non ora'**
  String get continueSuggestionDismiss;

  /// No description provided for @continueSuggestSetting.
  ///
  /// In it, this message translates to:
  /// **'Suggerisci di continuare qui'**
  String get continueSuggestSetting;

  /// No description provided for @continueSuggestSettingHint.
  ///
  /// In it, this message translates to:
  /// **'Mostra un avviso quando un altro tuo dispositivo sta suonando'**
  String get continueSuggestSettingHint;

  /// No description provided for @playlistDeleted.
  ///
  /// In it, this message translates to:
  /// **'Playlist eliminata'**
  String get playlistDeleted;

  /// No description provided for @podcastDeleteFileTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare il file?'**
  String get podcastDeleteFileTitle;

  /// No description provided for @podcastDeleteFileBody.
  ///
  /// In it, this message translates to:
  /// **'Potrai riscaricarla.'**
  String get podcastDeleteFileBody;

  /// No description provided for @podcastDeleteFilesTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Eliminare 1 file?} other{Eliminare {count} file?}}'**
  String podcastDeleteFilesTitle(int count);

  /// No description provided for @podcastDeleteFilesBody.
  ///
  /// In it, this message translates to:
  /// **'Potrai riscaricarle.'**
  String get podcastDeleteFilesBody;

  /// No description provided for @podcastDeleteFiles.
  ///
  /// In it, this message translates to:
  /// **'Elimina i file'**
  String get podcastDeleteFiles;

  /// No description provided for @podcastMarkHeardMany.
  ///
  /// In it, this message translates to:
  /// **'Segna come ascoltati'**
  String get podcastMarkHeardMany;

  /// No description provided for @podcastMarkNotHeardMany.
  ///
  /// In it, this message translates to:
  /// **'Segna come non ascoltati'**
  String get podcastMarkNotHeardMany;

  /// No description provided for @podcastStateStarted.
  ///
  /// In it, this message translates to:
  /// **'Iniziato'**
  String get podcastStateStarted;

  /// No description provided for @podcastStateNotDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Non scaricato'**
  String get podcastStateNotDownloaded;

  /// No description provided for @podcastNoDescription.
  ///
  /// In it, this message translates to:
  /// **'Nessuna descrizione.'**
  String get podcastNoDescription;

  /// No description provided for @podcastFilterUnplayed.
  ///
  /// In it, this message translates to:
  /// **'Non ascoltati'**
  String get podcastFilterUnplayed;

  /// No description provided for @podcastFilterDownloaded.
  ///
  /// In it, this message translates to:
  /// **'Scaricati'**
  String get podcastFilterDownloaded;

  /// No description provided for @podcastFilterStarted.
  ///
  /// In it, this message translates to:
  /// **'Iniziati'**
  String get podcastFilterStarted;

  /// No description provided for @podcastEpisodeSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca negli episodi'**
  String get podcastEpisodeSearchHint;

  /// No description provided for @podcastOrderNewest.
  ///
  /// In it, this message translates to:
  /// **'Mostra prima i più recenti'**
  String get podcastOrderNewest;

  /// No description provided for @podcastOrderOldest.
  ///
  /// In it, this message translates to:
  /// **'Mostra prima i più vecchi'**
  String get podcastOrderOldest;

  /// No description provided for @podcastFilesNotDeleted.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file non eliminato} other{{count} file non eliminati}}'**
  String podcastFilesNotDeleted(int count);

  /// No description provided for @podcastActionFailed.
  ///
  /// In it, this message translates to:
  /// **'Operazione non riuscita su alcuni episodi'**
  String get podcastActionFailed;

  /// No description provided for @offlineAutoTitle.
  ///
  /// In it, this message translates to:
  /// **'Scarica da solo i brani delle liste'**
  String get offlineAutoTitle;

  /// No description provided for @offlineAutoSub.
  ///
  /// In it, this message translates to:
  /// **'Scarica da solo i brani delle liste scelte, senza dati mobili'**
  String get offlineAutoSub;

  /// No description provided for @offlineBatteryNotice.
  ///
  /// In it, this message translates to:
  /// **'Scaricare in automatico consuma batteria'**
  String get offlineBatteryNotice;

  /// No description provided for @offlineListFavorites.
  ///
  /// In it, this message translates to:
  /// **'Preferiti'**
  String get offlineListFavorites;

  /// No description provided for @offlineListDaylist.
  ///
  /// In it, this message translates to:
  /// **'Daylist del momento'**
  String get offlineListDaylist;

  /// No description provided for @offlineListRecent.
  ///
  /// In it, this message translates to:
  /// **'Ultimi 50 ascoltati'**
  String get offlineListRecent;

  /// No description provided for @offlineCapTitle.
  ///
  /// In it, this message translates to:
  /// **'Spazio per l’Offline'**
  String get offlineCapTitle;

  /// No description provided for @offlineRowTitle.
  ///
  /// In it, this message translates to:
  /// **'Offline: {size}'**
  String offlineRowTitle(String size);

  /// No description provided for @offlineCleared.
  ///
  /// In it, this message translates to:
  /// **'Area Offline svuotata'**
  String get offlineCleared;

  /// No description provided for @offlineDownloadNow.
  ///
  /// In it, this message translates to:
  /// **'Scarica ora'**
  String get offlineDownloadNow;

  /// No description provided for @offlineMeteredAsk.
  ///
  /// In it, this message translates to:
  /// **'Stai usando dati mobili. Scaricare ora comunque?'**
  String get offlineMeteredAsk;

  /// No description provided for @offlineSection.
  ///
  /// In it, this message translates to:
  /// **'Offline'**
  String get offlineSection;

  /// No description provided for @offlineProgress.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total} brani'**
  String offlineProgress(int done, int total);

  /// No description provided for @offlineClearFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile svuotare l’area Offline'**
  String get offlineClearFailed;

  /// No description provided for @offlineClearAsk.
  ///
  /// In it, this message translates to:
  /// **'Svuotare l’area Offline? I brani torneranno in streaming.'**
  String get offlineClearAsk;

  /// No description provided for @offlineNoNetwork.
  ///
  /// In it, this message translates to:
  /// **'Nessuna connessione: impossibile scaricare ora'**
  String get offlineNoNetwork;

  /// No description provided for @resumeSection.
  ///
  /// In it, this message translates to:
  /// **'Riparti quando collego le cuffie'**
  String get resumeSection;

  /// No description provided for @resumeHint.
  ///
  /// In it, this message translates to:
  /// **'La coda riparte da dove era quando si collega il dispositivo scelto'**
  String get resumeHint;

  /// No description provided for @resumeNoDevices.
  ///
  /// In it, this message translates to:
  /// **'Nessun dispositivo Bluetooth abbinato: abbinane uno dalle impostazioni di Android'**
  String get resumeNoDevices;

  /// No description provided for @resumePermission.
  ///
  /// In it, this message translates to:
  /// **'Serve il permesso Bluetooth per vedere i dispositivi'**
  String get resumePermission;

  /// No description provided for @resumePermissionDenied.
  ///
  /// In it, this message translates to:
  /// **'Permesso negato: abilitalo dalle impostazioni dell’app'**
  String get resumePermissionDenied;

  /// No description provided for @resumeReadFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile leggere i dispositivi Bluetooth'**
  String get resumeReadFailed;

  /// No description provided for @resumeAuto.
  ///
  /// In it, this message translates to:
  /// **'Riprendi da solo'**
  String get resumeAuto;

  /// No description provided for @resumeAutoHint.
  ///
  /// In it, this message translates to:
  /// **'Android chiede una conferma per ogni dispositivo, una volta sola'**
  String get resumeAutoHint;

  /// No description provided for @resumeDevice.
  ///
  /// In it, this message translates to:
  /// **'Riprendi con {name}'**
  String resumeDevice(String name);

  /// No description provided for @betterMenu.
  ///
  /// In it, this message translates to:
  /// **'Cerca una versione migliore'**
  String get betterMenu;

  /// No description provided for @betterTitle.
  ///
  /// In it, this message translates to:
  /// **'Versione migliore'**
  String get betterTitle;

  /// No description provided for @betterSearching.
  ///
  /// In it, this message translates to:
  /// **'Cerco online…'**
  String get betterSearching;

  /// No description provided for @betterDownloading.
  ///
  /// In it, this message translates to:
  /// **'Scarico la versione trovata…'**
  String get betterDownloading;

  /// No description provided for @betterNotFound.
  ///
  /// In it, this message translates to:
  /// **'Online non c’è una versione migliore di questa.'**
  String get betterNotFound;

  /// No description provided for @betterNow.
  ///
  /// In it, this message translates to:
  /// **'Ora'**
  String get betterNow;

  /// No description provided for @betterFound.
  ///
  /// In it, this message translates to:
  /// **'Trovata online'**
  String get betterFound;

  /// No description provided for @betterQuality.
  ///
  /// In it, this message translates to:
  /// **'Qualità'**
  String get betterQuality;

  /// No description provided for @betterDuration.
  ///
  /// In it, this message translates to:
  /// **'Durata'**
  String get betterDuration;

  /// No description provided for @betterFormat.
  ///
  /// In it, this message translates to:
  /// **'Formato'**
  String get betterFormat;

  /// No description provided for @betterListenNow.
  ///
  /// In it, this message translates to:
  /// **'Ascolta il file attuale'**
  String get betterListenNow;

  /// No description provided for @betterListenFound.
  ///
  /// In it, this message translates to:
  /// **'Ascolta la versione trovata'**
  String get betterListenFound;

  /// No description provided for @betterTruncated.
  ///
  /// In it, this message translates to:
  /// **'Il file che hai finisce {seconds} s prima della versione trovata: è troncato.'**
  String betterTruncated(int seconds);

  /// No description provided for @betterTrashNote.
  ///
  /// In it, this message translates to:
  /// **'Il vecchio file va nel Cestino dell’app per 30 giorni: puoi ripristinarlo da lì. Playlist, ascolti, preferito e testi restano al brano. I tag si scrivono nel nuovo file solo se la scrittura dei tag è accesa.'**
  String get betterTrashNote;

  /// No description provided for @betterListenFirst.
  ///
  /// In it, this message translates to:
  /// **'Ascolta la versione trovata prima di sostituire.'**
  String get betterListenFirst;

  /// No description provided for @betterReplace.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci'**
  String get betterReplace;

  /// No description provided for @betterDiscard.
  ///
  /// In it, this message translates to:
  /// **'Scarta'**
  String get betterDiscard;

  /// No description provided for @betterReplaced.
  ///
  /// In it, this message translates to:
  /// **'File sostituito. Il vecchio è nel Cestino dell’app.'**
  String get betterReplaced;

  /// No description provided for @betterErrNetwork.
  ///
  /// In it, this message translates to:
  /// **'Rete o download non riusciti: il brano è rimasto com’è.'**
  String get betterErrNetwork;

  /// No description provided for @betterErrDeleteRefused.
  ///
  /// In it, this message translates to:
  /// **'Il sistema ha rifiutato l’eliminazione del vecchio file: il brano è rimasto com’è.'**
  String get betterErrDeleteRefused;

  /// No description provided for @betterErrIo.
  ///
  /// In it, this message translates to:
  /// **'Errore sul file: il brano è rimasto com’è.'**
  String get betterErrIo;

  /// No description provided for @trashTitle.
  ///
  /// In it, this message translates to:
  /// **'Cestino dell’app'**
  String get trashTitle;

  /// No description provided for @trashSubtitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Vuoto} one{1 file, restano 30 giorni} other{{count} file, restano 30 giorni}}'**
  String trashSubtitle(int count);

  /// No description provided for @trashEmpty.
  ///
  /// In it, this message translates to:
  /// **'Il Cestino è vuoto.'**
  String get trashEmpty;

  /// No description provided for @trashRestore.
  ///
  /// In it, this message translates to:
  /// **'Ripristina'**
  String get trashRestore;

  /// No description provided for @trashRestoreLabel.
  ///
  /// In it, this message translates to:
  /// **'Ripristina {title}'**
  String trashRestoreLabel(String title);

  /// No description provided for @trashDaysLeft.
  ///
  /// In it, this message translates to:
  /// **'{days, plural, one{Scade tra 1 giorno} other{Scade tra {days} giorni}}'**
  String trashDaysLeft(int days);

  /// No description provided for @trashRestored.
  ///
  /// In it, this message translates to:
  /// **'File ripristinato.'**
  String get trashRestored;

  /// No description provided for @trashRestoreFailed.
  ///
  /// In it, this message translates to:
  /// **'Ripristino non riuscito. Riprova.'**
  String get trashRestoreFailed;

  /// No description provided for @healthBetterVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione migliore'**
  String get healthBetterVersion;

  /// No description provided for @homeYearsAgo.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 anno fa} other{{count} anni fa}}'**
  String homeYearsAgo(int count);

  /// No description provided for @smartFlagDownloadedHere.
  ///
  /// In it, this message translates to:
  /// **'Scaricato qui'**
  String get smartFlagDownloadedHere;

  /// No description provided for @smartFlagStreamOnly.
  ///
  /// In it, this message translates to:
  /// **'Solo in streaming'**
  String get smartFlagStreamOnly;

  /// No description provided for @smartFlagOffline.
  ///
  /// In it, this message translates to:
  /// **'Disponibile offline'**
  String get smartFlagOffline;

  /// No description provided for @smartFieldDevice.
  ///
  /// In it, this message translates to:
  /// **'Presente su'**
  String get smartFieldDevice;

  /// No description provided for @smartDeviceUpdated.
  ///
  /// In it, this message translates to:
  /// **'aggiornato il {date}'**
  String smartDeviceUpdated(String date);

  /// No description provided for @smartDeviceNeverSynced.
  ///
  /// In it, this message translates to:
  /// **'non ancora sincronizzato'**
  String get smartDeviceNeverSynced;

  /// No description provided for @smartDeviceUnknown.
  ///
  /// In it, this message translates to:
  /// **'dispositivo sconosciuto'**
  String get smartDeviceUnknown;

  /// No description provided for @smartDeviceNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun tuo dispositivo: in Impostazioni segna un dispositivo associato come tuo.'**
  String get smartDeviceNone;

  /// No description provided for @homeYearsAgoPlay.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Riproduci i brani di 1 anno fa} other{Riproduci i brani di {count} anni fa}}'**
  String homeYearsAgoPlay(int count);

  /// No description provided for @moveSection.
  ///
  /// In it, this message translates to:
  /// **'Sposta tutto su un altro dispositivo'**
  String get moveSection;

  /// No description provided for @moveSectionHint.
  ///
  /// In it, this message translates to:
  /// **'Sposta tutto su un altro dispositivo, nella stessa rete. Questo resta com’è.'**
  String get moveSectionHint;

  /// No description provided for @moveSend.
  ///
  /// In it, this message translates to:
  /// **'Manda da qui'**
  String get moveSend;

  /// No description provided for @moveSendHint.
  ///
  /// In it, this message translates to:
  /// **'Questo è il vecchio: i dati e i file partono da qui.'**
  String get moveSendHint;

  /// No description provided for @moveReceive.
  ///
  /// In it, this message translates to:
  /// **'Ricevi qui'**
  String get moveReceive;

  /// No description provided for @moveReceiveHint.
  ///
  /// In it, this message translates to:
  /// **'Questo è il nuovo: aspetta da un altro dispositivo.'**
  String get moveReceiveHint;

  /// No description provided for @moveOfferTitle.
  ///
  /// In it, this message translates to:
  /// **'Vieni da un altro dispositivo?'**
  String get moveOfferTitle;

  /// No description provided for @moveOfferBody.
  ///
  /// In it, this message translates to:
  /// **'Porta qui libreria, playlist, podcast e file audio dal vecchio telefono o dal computer. Basta la stessa rete Wi-Fi.'**
  String get moveOfferBody;

  /// No description provided for @moveOfferNote.
  ///
  /// In it, this message translates to:
  /// **'Il vecchio dispositivo non perde nulla. Lo trovi anche dopo in Impostazioni, alla voce Sposta tutto su un altro dispositivo.'**
  String get moveOfferNote;

  /// No description provided for @moveSkip.
  ///
  /// In it, this message translates to:
  /// **'Salta'**
  String get moveSkip;

  /// No description provided for @movePhasePair.
  ///
  /// In it, this message translates to:
  /// **'Associa'**
  String get movePhasePair;

  /// No description provided for @movePhaseCheck.
  ///
  /// In it, this message translates to:
  /// **'Controlla'**
  String get movePhaseCheck;

  /// No description provided for @movePhaseCopy.
  ///
  /// In it, this message translates to:
  /// **'Trasferisci'**
  String get movePhaseCopy;

  /// No description provided for @movePhaseDone.
  ///
  /// In it, this message translates to:
  /// **'Fatto'**
  String get movePhaseDone;

  /// No description provided for @movePinTitle.
  ///
  /// In it, this message translates to:
  /// **'Scrivi questo PIN sul vecchio'**
  String get movePinTitle;

  /// No description provided for @movePinBody.
  ///
  /// In it, this message translates to:
  /// **'Sul vecchio apri Impostazioni, Backup, Sposta tutto su un altro dispositivo, Manda da qui e scegli questo dispositivo.'**
  String get movePinBody;

  /// No description provided for @moveWaitingPin.
  ///
  /// In it, this message translates to:
  /// **'In attesa del vecchio dispositivo'**
  String get moveWaitingPin;

  /// No description provided for @movePickTitle.
  ///
  /// In it, this message translates to:
  /// **'Scegli il nuovo dispositivo'**
  String get movePickTitle;

  /// No description provided for @movePickBody.
  ///
  /// In it, this message translates to:
  /// **'Il PIN lo trovi sul dispositivo che riceve.'**
  String get movePickBody;

  /// No description provided for @moveNoPeers.
  ///
  /// In it, this message translates to:
  /// **'Nessun dispositivo trovato sulla stessa rete.'**
  String get moveNoPeers;

  /// No description provided for @moveChecking.
  ///
  /// In it, this message translates to:
  /// **'Controllo i due dispositivi'**
  String get moveChecking;

  /// No description provided for @moveAskingOld.
  ///
  /// In it, this message translates to:
  /// **'Rispondi sul vecchio dispositivo'**
  String get moveAskingOld;

  /// No description provided for @moveAskingOldBody.
  ///
  /// In it, this message translates to:
  /// **'Sul vecchio compare la domanda «Mandare tutto qui?».'**
  String get moveAskingOldBody;

  /// No description provided for @moveConfirmTitle.
  ///
  /// In it, this message translates to:
  /// **'Mandare tutto a {name}?'**
  String moveConfirmTitle(String name);

  /// No description provided for @moveConfirmBody.
  ///
  /// In it, this message translates to:
  /// **'Libreria, playlist, podcast e file audio vengono copiati lì. Questo dispositivo resta com’è.'**
  String get moveConfirmBody;

  /// No description provided for @moveConfirmSend.
  ///
  /// In it, this message translates to:
  /// **'Manda'**
  String get moveConfirmSend;

  /// No description provided for @moveSpaceTitle.
  ///
  /// In it, this message translates to:
  /// **'Spazio non sufficiente'**
  String get moveSpaceTitle;

  /// No description provided for @moveSpaceBody.
  ///
  /// In it, this message translates to:
  /// **'Servono {needed}, liberi {free}. Libera spazio sul nuovo e riprova: nulla è stato copiato.'**
  String moveSpaceBody(String needed, String free);

  /// No description provided for @moveExistsTitle.
  ///
  /// In it, this message translates to:
  /// **'Qui ci sono già dei brani'**
  String get moveExistsTitle;

  /// No description provided for @moveExistsBody.
  ///
  /// In it, this message translates to:
  /// **'Come li tratto?'**
  String get moveExistsBody;

  /// No description provided for @moveReplace.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci'**
  String get moveReplace;

  /// No description provided for @moveReplaceHint.
  ///
  /// In it, this message translates to:
  /// **'Il nuovo diventa uguale al vecchio. Quello che c’è adesso viene eliminato e l’app si riavvia.'**
  String get moveReplaceHint;

  /// No description provided for @moveMerge.
  ///
  /// In it, this message translates to:
  /// **'Unisci'**
  String get moveMerge;

  /// No description provided for @moveMergeHint.
  ///
  /// In it, this message translates to:
  /// **'Si aggiunge quello che manca, senza eliminare nulla.'**
  String get moveMergeHint;

  /// No description provided for @moveCopying.
  ///
  /// In it, this message translates to:
  /// **'Sto copiando i file audio'**
  String get moveCopying;

  /// No description provided for @moveProgress.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total}'**
  String moveProgress(String done, String total);

  /// No description provided for @moveCurrent.
  ///
  /// In it, this message translates to:
  /// **'Ora: {name}'**
  String moveCurrent(String name);

  /// No description provided for @moveApplying.
  ///
  /// In it, this message translates to:
  /// **'Metto a posto libreria e dati'**
  String get moveApplying;

  /// No description provided for @moveDoneTitle.
  ///
  /// In it, this message translates to:
  /// **'Trasloco finito'**
  String get moveDoneTitle;

  /// No description provided for @moveNeedsUpdate.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna l’app per il trasloco'**
  String get moveNeedsUpdate;

  /// No description provided for @moveNeedsUpdateBody.
  ///
  /// In it, this message translates to:
  /// **'L’altro dispositivo ha una versione dell’app senza il trasloco. Aggiornala e riprova.'**
  String get moveNeedsUpdateBody;

  /// No description provided for @moveUpdateThis.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna l’app su questo dispositivo'**
  String get moveUpdateThis;

  /// No description provided for @moveUpdateThisBody.
  ///
  /// In it, this message translates to:
  /// **'I dati dell’altro dispositivo sono più nuovi di questa app. Aggiorna e riprova.'**
  String get moveUpdateThisBody;

  /// No description provided for @moveDeclined.
  ///
  /// In it, this message translates to:
  /// **'Il vecchio dispositivo ha detto di no.'**
  String get moveDeclined;

  /// No description provided for @moveRefused.
  ///
  /// In it, this message translates to:
  /// **'Questi due dispositivi non sono associati.'**
  String get moveRefused;

  /// No description provided for @moveBusy.
  ///
  /// In it, this message translates to:
  /// **'Un altro trasloco è già in corso.'**
  String get moveBusy;

  /// No description provided for @moveFailed.
  ///
  /// In it, this message translates to:
  /// **'Qualcosa è andato storto: riprova.'**
  String get moveFailed;

  /// No description provided for @moveUnreachable.
  ///
  /// In it, this message translates to:
  /// **'L’altro dispositivo non risponde. Controlla la rete.'**
  String get moveUnreachable;

  /// No description provided for @moveSendWait.
  ///
  /// In it, this message translates to:
  /// **'Aspetto il nuovo'**
  String get moveSendWait;

  /// No description provided for @moveSendWaitBody.
  ///
  /// In it, this message translates to:
  /// **'Sul nuovo avvia il trasloco: qui comparirà la domanda.'**
  String get moveSendWaitBody;

  /// No description provided for @moveSending.
  ///
  /// In it, this message translates to:
  /// **'Sto mandando la libreria'**
  String get moveSending;

  /// No description provided for @moveSendingBody.
  ///
  /// In it, this message translates to:
  /// **'Nessun file o dato di questo dispositivo viene toccato.'**
  String get moveSendingBody;

  /// No description provided for @moveProgressLabel.
  ///
  /// In it, this message translates to:
  /// **'Avanzamento del trasloco'**
  String get moveProgressLabel;

  /// No description provided for @movePinFrom.
  ///
  /// In it, this message translates to:
  /// **'Richiesta da {name}'**
  String movePinFrom(String name);

  /// No description provided for @moveIssuesTitle.
  ///
  /// In it, this message translates to:
  /// **'Non copiati o rinominati'**
  String get moveIssuesTitle;

  /// No description provided for @moveIssueLine.
  ///
  /// In it, this message translates to:
  /// **'{name}: {reason}'**
  String moveIssueLine(String name, String reason);

  /// No description provided for @moveReasonRenamedExists.
  ///
  /// In it, this message translates to:
  /// **'rinominato: il nome esisteva già'**
  String get moveReasonRenamedExists;

  /// No description provided for @moveReasonRenamedRefused.
  ///
  /// In it, this message translates to:
  /// **'rinominato: il file system rifiutava il nome'**
  String get moveReasonRenamedRefused;

  /// No description provided for @moveReasonUnreadable.
  ///
  /// In it, this message translates to:
  /// **'non letto dal vecchio dispositivo'**
  String get moveReasonUnreadable;

  /// No description provided for @moveReasonHashMismatch.
  ///
  /// In it, this message translates to:
  /// **'contenuto diverso dopo il trasferimento'**
  String get moveReasonHashMismatch;

  /// No description provided for @moveReasonNoSpace.
  ///
  /// In it, this message translates to:
  /// **'spazio esaurito'**
  String get moveReasonNoSpace;

  /// No description provided for @moveReasonWriteFailed.
  ///
  /// In it, this message translates to:
  /// **'scrittura non riuscita'**
  String get moveReasonWriteFailed;

  /// No description provided for @moveReasonCancelled.
  ///
  /// In it, this message translates to:
  /// **'annullato'**
  String get moveReasonCancelled;

  /// No description provided for @moveSendEnded.
  ///
  /// In it, this message translates to:
  /// **'Il trasloco è finito'**
  String get moveSendEnded;

  /// No description provided for @moveSendEndedBody.
  ///
  /// In it, this message translates to:
  /// **'Il nuovo dispositivo ha chiuso il trasloco (finito o annullato). Puoi chiudere questa pagina.'**
  String get moveSendEndedBody;

  /// No description provided for @moveKeepTitle.
  ///
  /// In it, this message translates to:
  /// **'Trasloco in corso'**
  String get moveKeepTitle;

  /// No description provided for @moveKeepText.
  ///
  /// In it, this message translates to:
  /// **'FreeKmusic sta spostando la libreria.'**
  String get moveKeepText;

  /// No description provided for @moveKeepStop.
  ///
  /// In it, this message translates to:
  /// **'Ferma'**
  String get moveKeepStop;

  /// No description provided for @moveStageData.
  ///
  /// In it, this message translates to:
  /// **'Dati'**
  String get moveStageData;

  /// No description provided for @moveStageFiles.
  ///
  /// In it, this message translates to:
  /// **'File'**
  String get moveStageFiles;

  /// No description provided for @moveFilesCount.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total} file'**
  String moveFilesCount(String done, String total);

  /// No description provided for @moveEtaLabel.
  ///
  /// In it, this message translates to:
  /// **'Tempo stimato'**
  String get moveEtaLabel;

  /// No description provided for @moveEta.
  ///
  /// In it, this message translates to:
  /// **'{minutes, plural, =0{meno di un minuto} one{circa 1 minuto} other{circa {minutes} minuti}}'**
  String moveEta(int minutes);

  /// No description provided for @moveKeepHint.
  ///
  /// In it, this message translates to:
  /// **'Puoi spegnere lo schermo: se la rete cade, riprende da dove era.'**
  String get moveKeepHint;

  /// No description provided for @moveAnnounce.
  ///
  /// In it, this message translates to:
  /// **'Trasloco: {percent}%'**
  String moveAnnounce(int percent);

  /// No description provided for @moveLiteTitle.
  ///
  /// In it, this message translates to:
  /// **'Versione lite'**
  String get moveLiteTitle;

  /// No description provided for @moveLiteBody.
  ///
  /// In it, this message translates to:
  /// **'I brani in streaming non suoneranno su questa versione.'**
  String get moveLiteBody;

  /// No description provided for @moveLiteContinue.
  ///
  /// In it, this message translates to:
  /// **'Continua'**
  String get moveLiteContinue;

  /// No description provided for @moveResumeTitle.
  ///
  /// In it, this message translates to:
  /// **'Riprendere il trasloco?'**
  String get moveResumeTitle;

  /// No description provided for @moveResumeBody.
  ///
  /// In it, this message translates to:
  /// **'Il trasloco da {name} si era interrotto. I file già copiati e controllati non si copiano di nuovo.'**
  String moveResumeBody(String name);

  /// No description provided for @moveResume.
  ///
  /// In it, this message translates to:
  /// **'Riprendi'**
  String get moveResume;

  /// No description provided for @moveRestart.
  ///
  /// In it, this message translates to:
  /// **'Ricomincia da capo'**
  String get moveRestart;

  /// No description provided for @moveSumTracks.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano} other{{count} brani}}'**
  String moveSumTracks(int count);

  /// No description provided for @moveSumPlaylists.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist} other{{count} playlist}}'**
  String moveSumPlaylists(int count);

  /// No description provided for @moveSumCopied.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file copiato} other{{count} file copiati}}'**
  String moveSumCopied(int count);

  /// No description provided for @moveSumSkipped.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file saltato} other{{count} file saltati}}'**
  String moveSumSkipped(int count);

  /// No description provided for @moveWaitOldBody.
  ///
  /// In it, this message translates to:
  /// **'Sull’altro dispositivo apri «Manda da qui»: aspetto che sia pronto.'**
  String get moveWaitOldBody;

  /// No description provided for @moveStoppedByOld.
  ///
  /// In it, this message translates to:
  /// **'L’altro dispositivo ha fermato il trasloco. Quello che è già arrivato resta: puoi riprendere più tardi.'**
  String get moveStoppedByOld;

  /// No description provided for @lcheckTitle.
  ///
  /// In it, this message translates to:
  /// **'Controllo libreria'**
  String get lcheckTitle;

  /// No description provided for @lcheckInOrder.
  ///
  /// In it, this message translates to:
  /// **'Brani in ordine'**
  String get lcheckInOrder;

  /// No description provided for @lcheckOutOf.
  ///
  /// In it, this message translates to:
  /// **'di {total}'**
  String lcheckOutOf(String total);

  /// No description provided for @lcheckSummary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano ha} other{{count} brani hanno}} almeno un problema. Un brano può stare in più sezioni.'**
  String lcheckSummary(int count);

  /// No description provided for @lcheckBarLabel.
  ///
  /// In it, this message translates to:
  /// **'{inOrder} brani in ordine su {total}'**
  String lcheckBarLabel(String total, String inOrder);

  /// No description provided for @lcheckSectionsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 controllo, una regola} other{{count} controlli, una regola ciascuno}}'**
  String lcheckSectionsCount(int count);

  /// No description provided for @lcheckNothingFoundTitle.
  ///
  /// In it, this message translates to:
  /// **'Niente trovato online'**
  String get lcheckNothingFoundTitle;

  /// No description provided for @lcheckNothingFoundSub.
  ///
  /// In it, this message translates to:
  /// **'La ricerca online non ha dato dati'**
  String get lcheckNothingFoundSub;

  /// No description provided for @lcheckNothingFoundRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: la ricerca online non ha trovato nulla e non hai scelto «Va bene così».'**
  String get lcheckNothingFoundRule;

  /// No description provided for @lcheckNothingFoundEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano senza risultati online.'**
  String get lcheckNothingFoundEmpty;

  /// No description provided for @lcheckMissingTagsTitle.
  ///
  /// In it, this message translates to:
  /// **'Senza dati'**
  String get lcheckMissingTagsTitle;

  /// No description provided for @lcheckMissingTagsSub.
  ///
  /// In it, this message translates to:
  /// **'Artista, album, anno o genere mancanti nei tag'**
  String get lcheckMissingTagsSub;

  /// No description provided for @lcheckMissingTagsRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: nei tag manca l’artista, l’album, l’anno o il genere.'**
  String get lcheckMissingTagsRule;

  /// No description provided for @lcheckMissingTagsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani hanno artista, album, anno e genere.'**
  String get lcheckMissingTagsEmpty;

  /// No description provided for @lcheckNoCoverTitle.
  ///
  /// In it, this message translates to:
  /// **'Senza copertina'**
  String get lcheckNoCoverTitle;

  /// No description provided for @lcheckNoCoverSub.
  ///
  /// In it, this message translates to:
  /// **'Nessuna immagine nel file né nella cartella'**
  String get lcheckNoCoverSub;

  /// No description provided for @lcheckNoCoverRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: il brano non ha una copertina.'**
  String get lcheckNoCoverRule;

  /// No description provided for @lcheckNoCoverEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani hanno una copertina.'**
  String get lcheckNoCoverEmpty;

  /// No description provided for @lcheckNoLyricsTitle.
  ///
  /// In it, this message translates to:
  /// **'Senza testo'**
  String get lcheckNoLyricsTitle;

  /// No description provided for @lcheckNoLyricsSub.
  ///
  /// In it, this message translates to:
  /// **'Né sincronizzato né semplice'**
  String get lcheckNoLyricsSub;

  /// No description provided for @lcheckNoLyricsRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: il brano non ha né testo sincronizzato né testo semplice.'**
  String get lcheckNoLyricsRule;

  /// No description provided for @lcheckNoLyricsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani hanno un testo.'**
  String get lcheckNoLyricsEmpty;

  /// No description provided for @lcheckMissingTitle.
  ///
  /// In it, this message translates to:
  /// **'Non trovati'**
  String get lcheckMissingTitle;

  /// No description provided for @lcheckMissingSub.
  ///
  /// In it, this message translates to:
  /// **'File non più presente sul dispositivo'**
  String get lcheckMissingSub;

  /// No description provided for @lcheckMissingRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: il file non è più nel percorso salvato. Il brano resta nelle playlist finché non lo rimuovi.'**
  String get lcheckMissingRule;

  /// No description provided for @lcheckMissingEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i file sono al loro posto.'**
  String get lcheckMissingEmpty;

  /// No description provided for @lcheckDuplicatesTitle.
  ///
  /// In it, this message translates to:
  /// **'Duplicati'**
  String get lcheckDuplicatesTitle;

  /// No description provided for @lcheckDuplicatesSub.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 gruppo} other{{count} gruppi}}'**
  String lcheckDuplicatesSub(int count);

  /// No description provided for @lcheckDuplicatesRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: stessa registrazione, durata entro 3 s. I gruppi segnati «Non sono duplicati» non si contano.'**
  String get lcheckDuplicatesRule;

  /// No description provided for @lcheckDuplicatesEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun duplicato da unire.'**
  String get lcheckDuplicatesEmpty;

  /// No description provided for @lcheckBrokenTitle.
  ///
  /// In it, this message translates to:
  /// **'File rotti'**
  String get lcheckBrokenTitle;

  /// No description provided for @lcheckBrokenSub.
  ///
  /// In it, this message translates to:
  /// **'Non si aprono o sono danneggiati'**
  String get lcheckBrokenSub;

  /// No description provided for @lcheckBrokenRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: il file c’è ma non ha una durata leggibile o è vuoto.'**
  String get lcheckBrokenRule;

  /// No description provided for @lcheckBrokenEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun file rotto.'**
  String get lcheckBrokenEmpty;

  /// No description provided for @lcheckLowQualityTitle.
  ///
  /// In it, this message translates to:
  /// **'Bassa qualità'**
  String get lcheckLowQualityTitle;

  /// No description provided for @lcheckLowQualitySub.
  ///
  /// In it, this message translates to:
  /// **'Sotto i 128 kbps'**
  String get lcheckLowQualitySub;

  /// No description provided for @lcheckLowQualityRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: formato con perdita sotto i 128 kbps.'**
  String get lcheckLowQualityRule;

  /// No description provided for @lcheckLowQualityEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano sotto i 128 kbps.'**
  String get lcheckLowQualityEmpty;

  /// No description provided for @lcheckUnavailableTitle.
  ///
  /// In it, this message translates to:
  /// **'Non più disponibili online'**
  String get lcheckUnavailableTitle;

  /// No description provided for @lcheckUnavailableSub.
  ///
  /// In it, this message translates to:
  /// **'Brano rimosso dal catalogo online'**
  String get lcheckUnavailableSub;

  /// No description provided for @lcheckUnavailableRule.
  ///
  /// In it, this message translates to:
  /// **'Regola: il brano salvato da YouTube non si apre più online.'**
  String get lcheckUnavailableRule;

  /// No description provided for @lcheckUnavailableEmpty.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani salvati sono ancora online.'**
  String get lcheckUnavailableEmpty;

  /// No description provided for @lcheckSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca'**
  String get lcheckSearch;

  /// No description provided for @lcheckSearchAll.
  ///
  /// In it, this message translates to:
  /// **'Cerca tutti ({count})'**
  String lcheckSearchAll(int count);

  /// No description provided for @lcheckRetry.
  ///
  /// In it, this message translates to:
  /// **'Riprova'**
  String get lcheckRetry;

  /// No description provided for @lcheckRelocate.
  ///
  /// In it, this message translates to:
  /// **'Ritrova'**
  String get lcheckRelocate;

  /// No description provided for @lcheckHide.
  ///
  /// In it, this message translates to:
  /// **'Nascondi'**
  String get lcheckHide;

  /// No description provided for @lcheckDismiss.
  ///
  /// In it, this message translates to:
  /// **'Va bene così'**
  String get lcheckDismiss;

  /// No description provided for @lcheckIgnoreAll.
  ///
  /// In it, this message translates to:
  /// **'Ignora…'**
  String get lcheckIgnoreAll;

  /// No description provided for @lcheckIgnoreTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Ignorare 1 brano?} other{Ignorare {count} brani?}}'**
  String lcheckIgnoreTitle(int count);

  /// No description provided for @lcheckIgnoreBody.
  ///
  /// In it, this message translates to:
  /// **'I brani escono da questa sezione. Quelli nascosti si ritrovano in «Brani nascosti».'**
  String get lcheckIgnoreBody;

  /// No description provided for @lcheckShowMore.
  ///
  /// In it, this message translates to:
  /// **'Mostra altri {count}'**
  String lcheckShowMore(int count);

  /// No description provided for @lcheckRemoveAll.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalla libreria ({count})'**
  String lcheckRemoveAll(int count);

  /// No description provided for @lcheckRemoveNote.
  ///
  /// In it, this message translates to:
  /// **'Si chiede conferma: il file non viene toccato.'**
  String get lcheckRemoveNote;

  /// No description provided for @lcheckRemoveTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Rimuovere 1 brano dalla libreria?} other{Rimuovere {count} brani dalla libreria?}}'**
  String lcheckRemoveTitle(int count);

  /// No description provided for @lcheckRemoveBodyFiles.
  ///
  /// In it, this message translates to:
  /// **'I file non ci sono più. Perdi preferiti e playlist di questi brani.'**
  String get lcheckRemoveBodyFiles;

  /// No description provided for @lcheckRemoveBodyStreams.
  ///
  /// In it, this message translates to:
  /// **'Restano nelle playlist e nella cronologia; escono solo dalla libreria.'**
  String get lcheckRemoveBodyStreams;

  /// No description provided for @lcheckRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano rimosso dalla libreria} other{{count} brani rimossi dalla libreria}}'**
  String lcheckRemoved(int count);

  /// No description provided for @lcheckHidden.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano nascosto} other{{count} brani nascosti}}'**
  String lcheckHidden(int count);

  /// No description provided for @lcheckDismissed.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano ignorato} other{{count} brani ignorati}}'**
  String lcheckDismissed(int count);

  /// No description provided for @duplicatesDeleteFiles.
  ///
  /// In it, this message translates to:
  /// **'Elimina anche i file ({count}, {size})'**
  String duplicatesDeleteFiles(int count, String size);

  /// No description provided for @lcheckMerged.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 copia nascosta} other{{count} copie nascoste}}'**
  String lcheckMerged(int count);

  /// No description provided for @lcheckRescanStarted.
  ///
  /// In it, this message translates to:
  /// **'Scansione avviata: i file spostati nelle cartelle della libreria tornano da soli.'**
  String get lcheckRescanStarted;

  /// No description provided for @lcheckCheckNow.
  ///
  /// In it, this message translates to:
  /// **'Controlla ora'**
  String get lcheckCheckNow;

  /// No description provided for @lcheckNotChecked.
  ///
  /// In it, this message translates to:
  /// **'Non controllata.'**
  String get lcheckNotChecked;

  /// No description provided for @lcheckNotCheckedBody.
  ///
  /// In it, this message translates to:
  /// **'Il controllo usa la rete e non parte da solo: nessun conteggio finché non lo avvii.'**
  String get lcheckNotCheckedBody;

  /// No description provided for @lcheckChecking.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total}'**
  String lcheckChecking(int done, int total);

  /// No description provided for @lcheckPartial.
  ///
  /// In it, this message translates to:
  /// **'Controllo interrotto: YouTube ha chiesto di rallentare. Il risultato è parziale.'**
  String get lcheckPartial;

  /// No description provided for @lcheckRecheck.
  ///
  /// In it, this message translates to:
  /// **'Ricontrolla'**
  String get lcheckRecheck;

  /// No description provided for @lcheckCheckedOn.
  ///
  /// In it, this message translates to:
  /// **'Controllo fatto su {count} brani.'**
  String lcheckCheckedOn(int count);

  /// No description provided for @trustedFpPaired.
  ///
  /// In it, this message translates to:
  /// **'Impronta {fingerprint}, associato il {date}'**
  String trustedFpPaired(String fingerprint, String date);

  /// No description provided for @trustedRemoveOld.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi i vecchi «{name}» ({count})'**
  String trustedRemoveOld(String name, int count);

  /// No description provided for @trustedRemoveOldTitle.
  ///
  /// In it, this message translates to:
  /// **'Rimuovere {count, plural, one{1 vecchio dispositivo} other{{count} vecchi dispositivi}} «{name}»?'**
  String trustedRemoveOldTitle(String name, int count);

  /// No description provided for @trustedRemoveOldBody.
  ///
  /// In it, this message translates to:
  /// **'Resta solo il più recente (associato il {date}). Per inviare di nuovo agli altri senza PIN dovrete associarvi ancora.'**
  String trustedRemoveOldBody(String date);

  /// No description provided for @trustedRemoveOldKept.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 dispositivo segnato come «mio» resta} other{{count} dispositivi segnati come «miei» restano}}.'**
  String trustedRemoveOldKept(int count);

  /// No description provided for @jamBrokerRemoveTitle.
  ///
  /// In it, this message translates to:
  /// **'Rimuovere il server {broker}?'**
  String jamBrokerRemoveTitle(String broker);

  /// No description provided for @jamBrokerRemoveBody.
  ///
  /// In it, this message translates to:
  /// **'Esce dalla lista; puoi aggiungerlo di nuovo o ripristinare quelli predefiniti.'**
  String get jamBrokerRemoveBody;

  /// No description provided for @devicesSyncShort.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza'**
  String get devicesSyncShort;

  /// No description provided for @devicesOtherSection.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get devicesOtherSection;

  /// No description provided for @devicesSettingsHint.
  ///
  /// In it, this message translates to:
  /// **'Invia, Continua qui, Jam, Sincronizza: tutto da lì'**
  String get devicesSettingsHint;

  /// No description provided for @manualConnectionOn.
  ///
  /// In it, this message translates to:
  /// **'Ricevi dalla rete locale: attivo'**
  String get manualConnectionOn;

  /// No description provided for @shareManualIntro.
  ///
  /// In it, this message translates to:
  /// **'Serve solo se i dispositivi non si trovano da soli'**
  String get shareManualIntro;

  /// No description provided for @shareOpenDevices.
  ///
  /// In it, this message translates to:
  /// **'Apri Dispositivi'**
  String get shareOpenDevices;

  /// No description provided for @shareConnectTitle.
  ///
  /// In it, this message translates to:
  /// **'Prendi da un altro dispositivo'**
  String get shareConnectTitle;

  /// No description provided for @shareAddressHelp.
  ///
  /// In it, this message translates to:
  /// **'Scrivi quello che vedi sull’altro, in «Collega a mano».'**
  String get shareAddressHelp;

  /// No description provided for @sharePinHelp.
  ///
  /// In it, this message translates to:
  /// **'6 cifre, cambia a ogni richiesta.'**
  String get sharePinHelp;

  /// No description provided for @shareMineTitle.
  ///
  /// In it, this message translates to:
  /// **'Fatti prendere'**
  String get shareMineTitle;

  /// No description provided for @offlineChoiceHint.
  ///
  /// In it, this message translates to:
  /// **'Scegli come tenere questi brani senza rete'**
  String get offlineChoiceHint;

  /// No description provided for @offlineForever.
  ///
  /// In it, this message translates to:
  /// **'Per sempre'**
  String get offlineForever;

  /// No description provided for @offlineManaged.
  ///
  /// In it, this message translates to:
  /// **'Gestiti da soli'**
  String get offlineManaged;

  /// No description provided for @offlineNone.
  ///
  /// In it, this message translates to:
  /// **'Non tenere offline'**
  String get offlineNone;

  /// No description provided for @offlineAutoAsk.
  ///
  /// In it, this message translates to:
  /// **'Accendere «Scarica da solo i brani delle liste»?'**
  String get offlineAutoAsk;

  /// No description provided for @offlineAutoAskBody.
  ///
  /// In it, this message translates to:
  /// **'È spento: i brani gestiti da soli non verranno scaricati finché non lo accendi. Vale per tutte le playlist gestite.'**
  String get offlineAutoAskBody;

  /// No description provided for @offlineAutoAskYes.
  ///
  /// In it, this message translates to:
  /// **'Accendi'**
  String get offlineAutoAskYes;

  /// No description provided for @mobileDataTitle.
  ///
  /// In it, this message translates to:
  /// **'Usa i dati mobili'**
  String get mobileDataTitle;

  /// No description provided for @mobileDataOnHint.
  ///
  /// In it, this message translates to:
  /// **'Acceso: tutto può usare i dati mobili.'**
  String get mobileDataOnHint;

  /// No description provided for @mobileDataOffHint.
  ///
  /// In it, this message translates to:
  /// **'Spento: tutto aspetta il Wi-Fi, tranne le eccezioni scelte in «Altre opzioni».'**
  String get mobileDataOffHint;

  /// No description provided for @mobileDataExceptions.
  ///
  /// In it, this message translates to:
  /// **'Anche con i dati mobili'**
  String get mobileDataExceptions;

  /// No description provided for @mobileDataPrefetch.
  ///
  /// In it, this message translates to:
  /// **'Pre-carica i brani in coda'**
  String get mobileDataPrefetch;

  /// No description provided for @mobileDataPrefetchHint.
  ///
  /// In it, this message translates to:
  /// **'Fino a 3 brani in anticipo'**
  String get mobileDataPrefetchHint;

  /// No description provided for @mobileDataEnrich.
  ///
  /// In it, this message translates to:
  /// **'Completa i dati anche con i dati mobili'**
  String get mobileDataEnrich;

  /// No description provided for @mobileDataEnrichHint.
  ///
  /// In it, this message translates to:
  /// **'Copertine, testi e tag dalla rete'**
  String get mobileDataEnrichHint;

  /// No description provided for @mobileDataSuggestions.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti, Casuale+ e Daylist'**
  String get mobileDataSuggestions;

  /// No description provided for @mobileDataSuggestionsHint.
  ///
  /// In it, this message translates to:
  /// **'Proposte che scaricano dalla rete'**
  String get mobileDataSuggestionsHint;

  /// No description provided for @mobileDataReleases.
  ///
  /// In it, this message translates to:
  /// **'Nuove uscite'**
  String get mobileDataReleases;

  /// No description provided for @mobileDataReleasesHint.
  ///
  /// In it, this message translates to:
  /// **'Controllo delle uscite degli artisti'**
  String get mobileDataReleasesHint;

  /// No description provided for @mobileDataNoteFree.
  ///
  /// In it, this message translates to:
  /// **'Attivi solo con «Usa i dati mobili» spento: ogni funzione scelta usa i dati anche fuori dal Wi-Fi.'**
  String get mobileDataNoteFree;

  /// No description provided for @mobileDataWhyWaiting.
  ///
  /// In it, this message translates to:
  /// **'Pre-carica, arricchimento, suggeriti e nuove uscite non partono con i dati mobili: aspettano il Wi-Fi.'**
  String get mobileDataWhyWaiting;

  /// No description provided for @shufflePlusMobileDataHint.
  ///
  /// In it, this message translates to:
  /// **'Si regola in Rete e dispositivi, Altre opzioni, Dati mobili: eccezioni'**
  String get shufflePlusMobileDataHint;

  /// No description provided for @offlineManagedOn.
  ///
  /// In it, this message translates to:
  /// **'Gestiti da soli, attivo'**
  String get offlineManagedOn;

  /// No description provided for @offlineMenuOn.
  ///
  /// In it, this message translates to:
  /// **'Offline, attivo'**
  String get offlineMenuOn;

  /// No description provided for @offlineMenuOff.
  ///
  /// In it, this message translates to:
  /// **'Offline, spento'**
  String get offlineMenuOff;

  /// No description provided for @memoryCacheGeneral.
  ///
  /// In it, this message translates to:
  /// **'Cache generale'**
  String get memoryCacheGeneral;

  /// No description provided for @memoryStreamCache.
  ///
  /// In it, this message translates to:
  /// **'Brani in streaming'**
  String get memoryStreamCache;

  /// No description provided for @memoryStreamCacheHint.
  ///
  /// In it, this message translates to:
  /// **'Brani ascoltati online'**
  String get memoryStreamCacheHint;

  /// No description provided for @memoryCoversHint.
  ///
  /// In it, this message translates to:
  /// **'Si ricreano alla prossima scansione'**
  String get memoryCoversHint;

  /// No description provided for @memoryClearGeneralTitle.
  ///
  /// In it, this message translates to:
  /// **'Svuotare la cache generale?'**
  String get memoryClearGeneralTitle;

  /// No description provided for @memoryClearGeneralBody.
  ///
  /// In it, this message translates to:
  /// **'Immagini, ricerche, catalogo online e cache Jam verranno scaricati di nuovo quando servono. Brani, copertine e ascolti restano.'**
  String get memoryClearGeneralBody;

  /// No description provided for @memoryClearStreamTitle.
  ///
  /// In it, this message translates to:
  /// **'Svuotare la cache dello streaming?'**
  String get memoryClearStreamTitle;

  /// No description provided for @memoryClearStreamBody.
  ///
  /// In it, this message translates to:
  /// **'I brani ascoltati online verranno scaricati di nuovo quando li riascolti. Il brano in corso e la coda restano.'**
  String get memoryClearStreamBody;

  /// No description provided for @themeSystem.
  ///
  /// In it, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @autoBackupChooseFolder.
  ///
  /// In it, this message translates to:
  /// **'Scegli dove salvarlo'**
  String get autoBackupChooseFolder;

  /// No description provided for @rememberedValuesReset.
  ///
  /// In it, this message translates to:
  /// **'Rimetti velocità, ritardo e karaoke come all’inizio'**
  String get rememberedValuesReset;

  /// No description provided for @rememberedValuesHint.
  ///
  /// In it, this message translates to:
  /// **'Velocità di riproduzione, latenza della Jam e livello del karaoke tornano al valore iniziale.'**
  String get rememberedValuesHint;

  /// No description provided for @rememberedValuesDone.
  ///
  /// In it, this message translates to:
  /// **'Valori ripristinati'**
  String get rememberedValuesDone;

  /// No description provided for @searchOnlineRow.
  ///
  /// In it, this message translates to:
  /// **'Cerca online: {query}'**
  String searchOnlineRow(String query);

  /// No description provided for @podcastsBackground.
  ///
  /// In it, this message translates to:
  /// **'Aggiorna i podcast in background'**
  String get podcastsBackground;

  /// No description provided for @podcastsBackgroundHint.
  ///
  /// In it, this message translates to:
  /// **'Una volta al giorno, solo con Wi-Fi (o con i dati mobili accesi). Sul computer avvisa dei nuovi episodi.'**
  String get podcastsBackgroundHint;

  /// No description provided for @podcastsNewEpisodesTitle.
  ///
  /// In it, this message translates to:
  /// **'Nuovi episodi'**
  String get podcastsNewEpisodesTitle;

  /// No description provided for @podcastsNewEpisodesBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 nuovo episodio} other{{count} nuovi episodi}}'**
  String podcastsNewEpisodesBody(int count);

  /// No description provided for @queueRepeated.
  ///
  /// In it, this message translates to:
  /// **'Ripetuto: stesso brano della riga sopra'**
  String get queueRepeated;

  /// No description provided for @newerDatabaseTitle.
  ///
  /// In it, this message translates to:
  /// **'Libreria di una versione più nuova'**
  String get newerDatabaseTitle;

  /// No description provided for @newerDatabaseBody.
  ///
  /// In it, this message translates to:
  /// **'I dati di questa app sono stati salvati da una versione più nuova. Per non rovinarli, questa versione non li apre e non li modifica. Reinstalla la versione nuova o ripristina un backup.'**
  String get newerDatabaseBody;

  /// No description provided for @confirmRemoveFolderHides.
  ///
  /// In it, this message translates to:
  /// **'I brani della cartella si nascondono dalla libreria; ascolti e playlist restano; tornano se la aggiungi di nuovo. I file non vengono toccati.'**
  String get confirmRemoveFolderHides;

  /// No description provided for @databaseErrorTitle.
  ///
  /// In it, this message translates to:
  /// **'La libreria non si è aperta'**
  String get databaseErrorTitle;

  /// No description provided for @databaseErrorBody.
  ///
  /// In it, this message translates to:
  /// **'Si è verificato un errore aprendo i dati dell’app. Riavvia l’app; se l’errore resta, reinstalla la versione più recente o ripristina un backup.'**
  String get databaseErrorBody;

  /// No description provided for @settingsNoticeBackup.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni ripristinate dalla copia di riserva'**
  String get settingsNoticeBackup;

  /// No description provided for @settingsNoticePlugin.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni ripristinate dal file precedente'**
  String get settingsNoticePlugin;

  /// No description provided for @settingsNoticeReset.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni azzerate: il file era illeggibile'**
  String get settingsNoticeReset;

  /// No description provided for @memoryTagCopies.
  ///
  /// In it, this message translates to:
  /// **'Copie dei tag'**
  String get memoryTagCopies;

  /// No description provided for @memoryClearTagCopiesTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare le copie dei tag?'**
  String get memoryClearTagCopiesTitle;

  /// No description provided for @memoryClearTagCopiesBody.
  ///
  /// In it, this message translates to:
  /// **'Le copie dei file originali prima di ogni modifica ai tag verranno eliminate: non potrai più ripristinare i tag precedenti. I brani non cambiano.'**
  String get memoryClearTagCopiesBody;

  /// No description provided for @memoryTagCopiesCleared.
  ///
  /// In it, this message translates to:
  /// **'Copie dei tag eliminate'**
  String get memoryTagCopiesCleared;

  /// No description provided for @moveReasonAlreadyThere.
  ///
  /// In it, this message translates to:
  /// **'già presente con lo stesso contenuto: non copiato di nuovo'**
  String get moveReasonAlreadyThere;

  /// No description provided for @restoreNewerApp.
  ///
  /// In it, this message translates to:
  /// **'Questo backup arriva da una versione più recente di FreeKmusic: aggiorna l’app e riprova.'**
  String get restoreNewerApp;

  /// No description provided for @memoryBeforeRestore.
  ///
  /// In it, this message translates to:
  /// **'Copia prima del ripristino'**
  String get memoryBeforeRestore;

  /// No description provided for @memoryBeforeRestoreHint.
  ///
  /// In it, this message translates to:
  /// **'Il database di prima, tenuto per qualche avvio'**
  String get memoryBeforeRestoreHint;

  /// No description provided for @memoryClearBeforeRestoreTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare la copia di prima del ripristino?'**
  String get memoryClearBeforeRestoreTitle;

  /// No description provided for @memoryClearBeforeRestoreBody.
  ///
  /// In it, this message translates to:
  /// **'Il database com’era prima del ripristino verrà eliminato: non potrai più tornare indietro. I brani non cambiano.'**
  String get memoryClearBeforeRestoreBody;

  /// No description provided for @memoryBeforeRestoreCleared.
  ///
  /// In it, this message translates to:
  /// **'Copia eliminata'**
  String get memoryBeforeRestoreCleared;

  /// No description provided for @jamCommandUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Host non raggiungibile: comando non inviato'**
  String get jamCommandUnreachable;

  /// No description provided for @jamCommandRefused.
  ///
  /// In it, this message translates to:
  /// **'La Jam ha rifiutato il comando'**
  String get jamCommandRefused;

  /// No description provided for @continueNotRestored.
  ///
  /// In it, this message translates to:
  /// **'Non sono riuscito a rimettere la coda di prima'**
  String get continueNotRestored;

  /// No description provided for @settingsNotSaved.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a salvare le impostazioni: le ultime modifiche potrebbero andare perse al riavvio'**
  String get settingsNotSaved;

  /// No description provided for @podcastErrOffline.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a collegarmi: controlla la connessione a internet.'**
  String get podcastErrOffline;

  /// No description provided for @logMixDiffers.
  ///
  /// In it, this message translates to:
  /// **'Mix o versione diversa: controlla prima di accettare.'**
  String get logMixDiffers;

  /// No description provided for @smartNoFilterShort.
  ///
  /// In it, this message translates to:
  /// **'Nessun filtro'**
  String get smartNoFilterShort;

  /// No description provided for @daylistSaveAsPlaylist.
  ///
  /// In it, this message translates to:
  /// **'Salva come playlist'**
  String get daylistSaveAsPlaylist;

  /// No description provided for @daylistSaveNote.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Il brano di adesso, una copia che non cambia più.} other{I {count} brani di adesso, una copia che non cambia più.}}'**
  String daylistSaveNote(int count);

  /// No description provided for @daylistSaved.
  ///
  /// In it, this message translates to:
  /// **'Playlist «{name}» creata'**
  String daylistSaved(String name);

  /// No description provided for @daylistSavedOpen.
  ///
  /// In it, this message translates to:
  /// **'Apri'**
  String get daylistSavedOpen;

  /// No description provided for @daylistSaveFailed.
  ///
  /// In it, this message translates to:
  /// **'Impossibile salvare la playlist. Riprova.'**
  String get daylistSaveFailed;

  /// No description provided for @daylistRegenerate.
  ///
  /// In it, this message translates to:
  /// **'Rigenera'**
  String get daylistRegenerate;

  /// No description provided for @highlightsMonthSemantics.
  ///
  /// In it, this message translates to:
  /// **'Questo mese hai ascoltato {time}'**
  String highlightsMonthSemantics(String time);

  /// No description provided for @highlightsMonthSemanticsDelta.
  ///
  /// In it, this message translates to:
  /// **'Questo mese hai ascoltato {time}, {delta}'**
  String highlightsMonthSemanticsDelta(String time, String delta);

  /// No description provided for @excludeFromStats.
  ///
  /// In it, this message translates to:
  /// **'Escludi dalle statistiche'**
  String get excludeFromStats;

  /// No description provided for @includeInStats.
  ///
  /// In it, this message translates to:
  /// **'Riammetti nelle statistiche'**
  String get includeInStats;

  /// No description provided for @statsExcludedDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano escluso dalle statistiche} other{{count} brani esclusi dalle statistiche}}'**
  String statsExcludedDone(int count);

  /// No description provided for @statsIncludedDone.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano riammesso nelle statistiche} other{{count} brani riammessi nelle statistiche}}'**
  String statsIncludedDone(int count);

  /// No description provided for @statsExcludedTitle.
  ///
  /// In it, this message translates to:
  /// **'Esclusi dalle statistiche ({count})'**
  String statsExcludedTitle(int count);

  /// No description provided for @statsReadmit.
  ///
  /// In it, this message translates to:
  /// **'Riammetti'**
  String get statsReadmit;

  /// No description provided for @statsReadmitLabel.
  ///
  /// In it, this message translates to:
  /// **'Riammetti {title} nelle statistiche'**
  String statsReadmitLabel(String title);

  /// No description provided for @syncExcluded.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano escluso o riammesso nelle statistiche} other{{n} brani esclusi o riammessi nelle statistiche}}'**
  String syncExcluded(int n);

  /// No description provided for @statsExcludedScreenTitle.
  ///
  /// In it, this message translates to:
  /// **'Esclusi dalle statistiche'**
  String get statsExcludedScreenTitle;

  /// No description provided for @statsExcludedHelp.
  ///
  /// In it, this message translates to:
  /// **'Questi brani non contano in ascolti, più ascoltati e tempo totale. Restano nella libreria e si possono ascoltare come sempre.'**
  String get statsExcludedHelp;

  /// No description provided for @statsExcludedEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano escluso. Dal menu ⋮ di un brano puoi escluderlo dalle statistiche.'**
  String get statsExcludedEmpty;

  /// No description provided for @eqPresetRock.
  ///
  /// In it, this message translates to:
  /// **'Rock'**
  String get eqPresetRock;

  /// No description provided for @eqPresetPop.
  ///
  /// In it, this message translates to:
  /// **'Pop'**
  String get eqPresetPop;

  /// No description provided for @eqPresetJazz.
  ///
  /// In it, this message translates to:
  /// **'Jazz'**
  String get eqPresetJazz;

  /// No description provided for @eqPresetClassical.
  ///
  /// In it, this message translates to:
  /// **'Classica'**
  String get eqPresetClassical;

  /// No description provided for @eqPresetElectronic.
  ///
  /// In it, this message translates to:
  /// **'Elettronica'**
  String get eqPresetElectronic;

  /// No description provided for @eqPresetHiphop.
  ///
  /// In it, this message translates to:
  /// **'Hip-hop'**
  String get eqPresetHiphop;

  /// No description provided for @eqPresetDance.
  ///
  /// In it, this message translates to:
  /// **'Dance'**
  String get eqPresetDance;

  /// No description provided for @eqPresetAcoustic.
  ///
  /// In it, this message translates to:
  /// **'Acustica'**
  String get eqPresetAcoustic;

  /// No description provided for @eqPresetPodcast.
  ///
  /// In it, this message translates to:
  /// **'Voce/Podcast'**
  String get eqPresetPodcast;

  /// No description provided for @eqPresetBassBoost.
  ///
  /// In it, this message translates to:
  /// **'Bassi potenziati'**
  String get eqPresetBassBoost;

  /// No description provided for @eqUnavailableDesktop.
  ///
  /// In it, this message translates to:
  /// **'L’equalizzatore non è disponibile sul computer.'**
  String get eqUnavailableDesktop;

  /// No description provided for @shazamNote.
  ///
  /// In it, this message translates to:
  /// **'Qui trovi i brani che condividi da Shazam. Non c’è un collegamento automatico: da Shazam tocca Condividi e scegli FreeKmusic.'**
  String get shazamNote;

  /// No description provided for @lcheckEntryMeta.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano da controllare} other{{count} brani da controllare}}'**
  String lcheckEntryMeta(int count);

  /// No description provided for @mergedProfilesCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 profilo} other{{count} profili}}'**
  String mergedProfilesCount(int count);

  /// No description provided for @mergedOnDate.
  ///
  /// In it, this message translates to:
  /// **'Uniti il {date}'**
  String mergedOnDate(String date);

  /// No description provided for @artistUnknownProfile.
  ///
  /// In it, this message translates to:
  /// **'Profilo sconosciuto'**
  String get artistUnknownProfile;

  /// No description provided for @smartPreviewTitle.
  ///
  /// In it, this message translates to:
  /// **'Anteprima'**
  String get smartPreviewTitle;

  /// No description provided for @smartPreviewMatches.
  ///
  /// In it, this message translates to:
  /// **'Corrisponde a: {cards}'**
  String smartPreviewMatches(String cards);

  /// No description provided for @smartPreviewEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano corrisponde alle regole.'**
  String get smartPreviewEmpty;

  /// No description provided for @smartPreviewError.
  ///
  /// In it, this message translates to:
  /// **'Anteprima non disponibile. Controlla le regole.'**
  String get smartPreviewError;

  /// No description provided for @smartPreviewLoading.
  ///
  /// In it, this message translates to:
  /// **'Caricamento dell’anteprima'**
  String get smartPreviewLoading;

  /// No description provided for @trimSection.
  ///
  /// In it, this message translates to:
  /// **'Taglio'**
  String get trimSection;

  /// No description provided for @trimStart.
  ///
  /// In it, this message translates to:
  /// **'Inizio'**
  String get trimStart;

  /// No description provided for @trimEnd.
  ///
  /// In it, this message translates to:
  /// **'Fine'**
  String get trimEnd;

  /// No description provided for @trimHelp.
  ///
  /// In it, this message translates to:
  /// **'Formato m:ss. Vuoto = nessun punto. Parte suonata: {duration}.'**
  String trimHelp(String duration);

  /// No description provided for @trimRestoreWhole.
  ///
  /// In it, this message translates to:
  /// **'Ripristina intero'**
  String get trimRestoreWhole;

  /// No description provided for @trimErrFormat.
  ///
  /// In it, this message translates to:
  /// **'Scrivi il tempo come m:ss, per esempio 3:50'**
  String get trimErrFormat;

  /// No description provided for @trimErrNegative.
  ///
  /// In it, this message translates to:
  /// **'Il tempo non può essere negativo'**
  String get trimErrNegative;

  /// No description provided for @trimErrPastEnd.
  ///
  /// In it, this message translates to:
  /// **'Oltre la fine del file ({duration})'**
  String trimErrPastEnd(String duration);

  /// No description provided for @trimErrTooShort.
  ///
  /// In it, this message translates to:
  /// **'Restano meno di 5 secondi'**
  String get trimErrTooShort;

  /// No description provided for @trimErrEpisode.
  ///
  /// In it, this message translates to:
  /// **'Gli episodi non si tagliano'**
  String get trimErrEpisode;

  /// No description provided for @trimmedLabel.
  ///
  /// In it, this message translates to:
  /// **'tagliato'**
  String get trimmedLabel;

  /// No description provided for @listenWhole.
  ///
  /// In it, this message translates to:
  /// **'Ascolta intero'**
  String get listenWhole;

  /// No description provided for @trimDroppedNotice.
  ///
  /// In it, this message translates to:
  /// **'Il file è cambiato: il taglio è stato rimosso.'**
  String get trimDroppedNotice;

  /// No description provided for @memoryFormatTitle.
  ///
  /// In it, this message translates to:
  /// **'{format} ({count, plural, one{1 brano} other{{count} brani}})'**
  String memoryFormatTitle(String format, int count);

  /// No description provided for @memoryFormatUnknown.
  ///
  /// In it, this message translates to:
  /// **'Formato sconosciuto'**
  String get memoryFormatUnknown;

  /// No description provided for @memoryFormatEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano in questo formato'**
  String get memoryFormatEmpty;

  /// No description provided for @trimErrNotFound.
  ///
  /// In it, this message translates to:
  /// **'Il brano è cambiato o non esiste più: non salvato'**
  String get trimErrNotFound;

  /// No description provided for @trimMenuEntry.
  ///
  /// In it, this message translates to:
  /// **'Taglia inizio/fine'**
  String get trimMenuEntry;

  /// No description provided for @trimSheetSubtitle.
  ///
  /// In it, this message translates to:
  /// **'{title}, file intero {duration}'**
  String trimSheetSubtitle(String title, String duration);

  /// No description provided for @trimPlayedLabel.
  ///
  /// In it, this message translates to:
  /// **'Durata'**
  String get trimPlayedLabel;

  /// No description provided for @trimStepBack.
  ///
  /// In it, this message translates to:
  /// **'{field}: 1 secondo indietro'**
  String trimStepBack(String field);

  /// No description provided for @trimStepForward.
  ///
  /// In it, this message translates to:
  /// **'{field}: 1 secondo avanti'**
  String trimStepForward(String field);

  /// No description provided for @trimPreviewStart.
  ///
  /// In it, this message translates to:
  /// **'Ascolta dall’inizio'**
  String get trimPreviewStart;

  /// No description provided for @trimPreviewEnd.
  ///
  /// In it, this message translates to:
  /// **'Ascolta la fine'**
  String get trimPreviewEnd;

  /// No description provided for @trimOpenEditor.
  ///
  /// In it, this message translates to:
  /// **'Apri editor'**
  String get trimOpenEditor;

  /// No description provided for @bulkTrimEntry.
  ///
  /// In it, this message translates to:
  /// **'Salta inizio/fine…'**
  String get bulkTrimEntry;

  /// No description provided for @bulkTrimClear.
  ///
  /// In it, this message translates to:
  /// **'Togli taglio'**
  String get bulkTrimClear;

  /// No description provided for @bulkTrimTitle.
  ///
  /// In it, this message translates to:
  /// **'Salta inizio/fine'**
  String get bulkTrimTitle;

  /// No description provided for @bulkTrimSkipStart.
  ///
  /// In it, this message translates to:
  /// **'Salta i primi (secondi)'**
  String get bulkTrimSkipStart;

  /// No description provided for @bulkTrimCutEnd.
  ///
  /// In it, this message translates to:
  /// **'Togli gli ultimi (secondi)'**
  String get bulkTrimCutEnd;

  /// No description provided for @bulkTrimNote.
  ///
  /// In it, this message translates to:
  /// **'Uguale per tutti. I brani che resterebbero sotto i 5 secondi e gli episodi non si toccano.'**
  String get bulkTrimNote;

  /// No description provided for @bulkTrimApply.
  ///
  /// In it, this message translates to:
  /// **'Applica'**
  String get bulkTrimApply;

  /// No description provided for @bulkTrimCleared.
  ///
  /// In it, this message translates to:
  /// **'Tagli rimossi'**
  String get bulkTrimCleared;

  /// No description provided for @bulkTrimResult.
  ///
  /// In it, this message translates to:
  /// **'{trimmed, plural, one{1 tagliato} other{{trimmed} tagliati}}, {skipped, plural, one{1 saltato} other{{skipped} saltati}}'**
  String bulkTrimResult(int trimmed, int skipped);

  /// No description provided for @syncTrims.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 taglio di un brano} other{{n} tagli di brani}}'**
  String syncTrims(int n);

  /// No description provided for @highlightsSoFar.
  ///
  /// In it, this message translates to:
  /// **'ascoltati finora'**
  String get highlightsSoFar;

  /// No description provided for @highlightsLongestDay.
  ///
  /// In it, this message translates to:
  /// **'Giorno più lungo:'**
  String get highlightsLongestDay;

  /// No description provided for @shareNoQrNote.
  ///
  /// In it, this message translates to:
  /// **'Senza codice QR: l’elenco è troppo lungo per un QR leggibile. Usa il link.'**
  String get shareNoQrNote;

  /// No description provided for @sharedPlaylistBar.
  ///
  /// In it, this message translates to:
  /// **'Playlist condivisa'**
  String get sharedPlaylistBar;

  /// No description provided for @sharedTrackBar.
  ///
  /// In it, this message translates to:
  /// **'Brano condiviso'**
  String get sharedTrackBar;

  /// No description provided for @sharedViaLink.
  ///
  /// In it, this message translates to:
  /// **'Condivisa con un link'**
  String get sharedViaLink;

  /// No description provided for @sharedCountMinutes.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano} other{{count} brani}}, {minutes} min'**
  String sharedCountMinutes(int count, int minutes);

  /// No description provided for @sharedLinkingTitle.
  ///
  /// In it, this message translates to:
  /// **'Collego i brani a YouTube Music…'**
  String get sharedLinkingTitle;

  /// No description provided for @sharedLinkingBody.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total}. Puoi già premere Riproduci.'**
  String sharedLinkingBody(int done, int total);

  /// No description provided for @sharedNotFoundTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano non trovato} other{{count} brani non trovati}} su YouTube Music.'**
  String sharedNotFoundTitle(int count);

  /// No description provided for @sharedNotFoundBody.
  ///
  /// In it, this message translates to:
  /// **'Restano nell’elenco: prova a cercarli uno per uno.'**
  String get sharedNotFoundBody;

  /// No description provided for @sharedOfflineTitle.
  ///
  /// In it, this message translates to:
  /// **'Sei offline.'**
  String get sharedOfflineTitle;

  /// No description provided for @sharedOfflineListBody.
  ///
  /// In it, this message translates to:
  /// **'L’elenco c’è, ma per ascoltare e salvare serve la rete.'**
  String get sharedOfflineListBody;

  /// No description provided for @sharedOfflineTrackBody.
  ///
  /// In it, this message translates to:
  /// **'Titolo e artista ci sono, per ascoltare serve la rete.'**
  String get sharedOfflineTrackBody;

  /// No description provided for @sharedLiteTitle.
  ///
  /// In it, this message translates to:
  /// **'Questa versione non ascolta da YouTube.'**
  String get sharedLiteTitle;

  /// No description provided for @sharedLiteListBody.
  ///
  /// In it, this message translates to:
  /// **'Vedi l’elenco e puoi copiare il link; per ascoltare serve la versione completa di FreeKmusic.'**
  String get sharedLiteListBody;

  /// No description provided for @sharedFullVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione completa'**
  String get sharedFullVersion;

  /// No description provided for @sharedNotFoundRow.
  ///
  /// In it, this message translates to:
  /// **'non trovato'**
  String get sharedNotFoundRow;

  /// No description provided for @sharedFind.
  ///
  /// In it, this message translates to:
  /// **'Cerca'**
  String get sharedFind;

  /// No description provided for @sharedFindLabel.
  ///
  /// In it, this message translates to:
  /// **'Cerca {title}'**
  String sharedFindLabel(String title);

  /// No description provided for @sharedUntitledRow.
  ///
  /// In it, this message translates to:
  /// **'Brano di YouTube Music'**
  String get sharedUntitledRow;

  /// No description provided for @sharedSavedBtn.
  ///
  /// In it, this message translates to:
  /// **'Salvato'**
  String get sharedSavedBtn;

  /// No description provided for @sharedSavedNoteTitle.
  ///
  /// In it, this message translates to:
  /// **'Nella libreria.'**
  String get sharedSavedNoteTitle;

  /// No description provided for @sharedSavedNoteBody.
  ///
  /// In it, this message translates to:
  /// **'Lo trovi anche offline: restano titolo, artista e copertina.'**
  String get sharedSavedNoteBody;

  /// No description provided for @sharedTrackGoneTitle.
  ///
  /// In it, this message translates to:
  /// **'Questo brano non è più disponibile su YouTube Music.'**
  String get sharedTrackGoneTitle;

  /// No description provided for @sharedTrackGoneBody.
  ///
  /// In it, this message translates to:
  /// **'Puoi cercare «{query}» nel catalogo.'**
  String sharedTrackGoneBody(String query);

  /// No description provided for @sharedFindCatalog.
  ///
  /// In it, this message translates to:
  /// **'Cerca nel catalogo'**
  String get sharedFindCatalog;

  /// No description provided for @sharedMoreOf.
  ///
  /// In it, this message translates to:
  /// **'Altri brani di {artist}'**
  String sharedMoreOf(String artist);

  /// No description provided for @sharedOpenYtm.
  ///
  /// In it, this message translates to:
  /// **'Apri su YouTube Music'**
  String get sharedOpenYtm;

  /// No description provided for @sharedOpenWebPage.
  ///
  /// In it, this message translates to:
  /// **'Apri la pagina'**
  String get sharedOpenWebPage;

  /// No description provided for @sharedInLibrary.
  ///
  /// In it, this message translates to:
  /// **'In libreria'**
  String get sharedInLibrary;

  /// No description provided for @sharedCheckTitle.
  ///
  /// In it, this message translates to:
  /// **'Alcuni brani non sono stati controllati.'**
  String get sharedCheckTitle;

  /// No description provided for @sharedCheckBody.
  ///
  /// In it, this message translates to:
  /// **'YouTube Music non ha risposto. Riprova tra poco.'**
  String get sharedCheckBody;

  /// No description provided for @sharedCheckRow.
  ///
  /// In it, this message translates to:
  /// **'da ricontrollare'**
  String get sharedCheckRow;

  /// No description provided for @sharedRetryLabel.
  ///
  /// In it, this message translates to:
  /// **'Riprova {title}'**
  String sharedRetryLabel(String title);

  /// No description provided for @sharedFileBar.
  ///
  /// In it, this message translates to:
  /// **'File ricevuto'**
  String get sharedFileBar;

  /// No description provided for @sharedFileFrom.
  ///
  /// In it, this message translates to:
  /// **'File ricevuto da «{folder}»'**
  String sharedFileFrom(String folder);

  /// No description provided for @sharedImport.
  ///
  /// In it, this message translates to:
  /// **'Importa'**
  String get sharedImport;

  /// No description provided for @sharedImportedBtn.
  ///
  /// In it, this message translates to:
  /// **'Importata'**
  String get sharedImportedBtn;

  /// No description provided for @sharedFileNoteTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano.} other{{count} brani.}}'**
  String sharedFileNoteTitle(int count);

  /// No description provided for @sharedFileNoteLibrary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 è già nella tua libreria.} other{{count} sono già nella tua libreria.}}'**
  String sharedFileNoteLibrary(int count);

  /// No description provided for @sharedFileNoteLyrics.
  ///
  /// In it, this message translates to:
  /// **'Il file porta anche i testi di {count, plural, one{1 brano} other{{count} brani}}: restano con la playlist.'**
  String sharedFileNoteLyrics(int count);

  /// No description provided for @sharedImportedTitle.
  ///
  /// In it, this message translates to:
  /// **'{found} brani su {total} pronti.'**
  String sharedImportedTitle(int found, int total);

  /// No description provided for @sharedImportedMissing.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Uno non l’ho trovato: puoi cercarlo qui sotto.} other{{count} non li ho trovati: puoi cercarli qui sotto.}}'**
  String sharedImportedMissing(int count);

  /// No description provided for @sharedFileImportedAll.
  ///
  /// In it, this message translates to:
  /// **'Playlist importata: {count, plural, one{1 brano} other{{count} brani}}'**
  String sharedFileImportedAll(int count);

  /// No description provided for @sharedFileImportedPartial.
  ///
  /// In it, this message translates to:
  /// **'Playlist importata: {found} brani su {total}'**
  String sharedFileImportedPartial(int found, int total);

  /// No description provided for @sharedFileOpen.
  ///
  /// In it, this message translates to:
  /// **'Apri'**
  String get sharedFileOpen;

  /// No description provided for @sharedFileUnreadable.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere questo file'**
  String get sharedFileUnreadable;

  /// No description provided for @sharedFileEmpty.
  ///
  /// In it, this message translates to:
  /// **'Il file non contiene brani'**
  String get sharedFileEmpty;

  /// No description provided for @translateSaved.
  ///
  /// In it, this message translates to:
  /// **'Traduzione salvata'**
  String get translateSaved;

  /// No description provided for @translateAgain.
  ///
  /// In it, this message translates to:
  /// **'Traduci di nuovo'**
  String get translateAgain;

  /// No description provided for @panelsLabel.
  ///
  /// In it, this message translates to:
  /// **'Pannelli'**
  String get panelsLabel;

  /// No description provided for @lyricsEdgeHint.
  ///
  /// In it, this message translates to:
  /// **'Tocca o trascina in su per aprire'**
  String get lyricsEdgeHint;

  /// No description provided for @lyricsSynced.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzato'**
  String get lyricsSynced;

  /// No description provided for @lyricsNotSynced.
  ///
  /// In it, this message translates to:
  /// **'Senza sincronia'**
  String get lyricsNotSynced;

  /// No description provided for @lyricsNotSyncedNote.
  ///
  /// In it, this message translates to:
  /// **'Questo testo non è sincronizzato: scorri tu mentre ascolti.'**
  String get lyricsNotSyncedNote;

  /// No description provided for @lyricsEmptyTitle.
  ///
  /// In it, this message translates to:
  /// **'Nessun testo per questo brano'**
  String get lyricsEmptyTitle;

  /// No description provided for @lyricsEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Puoi cercarlo online o scriverlo tu.'**
  String get lyricsEmptyHelp;

  /// No description provided for @lyricsSearching.
  ///
  /// In it, this message translates to:
  /// **'Cerco il testo…'**
  String get lyricsSearching;

  /// No description provided for @lyricsSearchingHelp.
  ///
  /// In it, this message translates to:
  /// **'Di solito basta qualche secondo.'**
  String get lyricsSearchingHelp;

  /// No description provided for @panelServiceDown.
  ///
  /// In it, this message translates to:
  /// **'Servizio non disponibile'**
  String get panelServiceDown;

  /// No description provided for @lyricsSearchFailedHelp.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a cercare il testo adesso. Controlla la connessione e riprova.'**
  String get lyricsSearchFailedHelp;

  /// No description provided for @instrumentalHelp.
  ///
  /// In it, this message translates to:
  /// **'Non c’è nulla da cantare qui.'**
  String get instrumentalHelp;

  /// No description provided for @lyricsWriteAnyway.
  ///
  /// In it, this message translates to:
  /// **'Scrivi comunque un testo'**
  String get lyricsWriteAnyway;

  /// No description provided for @curiosityNever.
  ///
  /// In it, this message translates to:
  /// **'Curiosità non ancora cercate'**
  String get curiosityNever;

  /// No description provided for @curiosityNeverHelp.
  ///
  /// In it, this message translates to:
  /// **'Cerco una storia sul brano e su chi l’ha scritto.'**
  String get curiosityNeverHelp;

  /// No description provided for @curiositySearching.
  ///
  /// In it, this message translates to:
  /// **'Cerco curiosità…'**
  String get curiositySearching;

  /// No description provided for @curiosityNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuna curiosità trovata'**
  String get curiosityNone;

  /// No description provided for @curiosityNoneHelp.
  ///
  /// In it, this message translates to:
  /// **'Non ho trovato nulla né sul brano né sull’artista.'**
  String get curiosityNoneHelp;

  /// No description provided for @curiosityFailedHelp.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a raggiungere le fonti. Riprova tra poco.'**
  String get curiosityFailedHelp;

  /// No description provided for @searchAgain.
  ///
  /// In it, this message translates to:
  /// **'Cerca ancora'**
  String get searchAgain;

  /// No description provided for @creditsLoading.
  ///
  /// In it, this message translates to:
  /// **'Aggiorno i crediti…'**
  String get creditsLoading;

  /// No description provided for @creditsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun credito per questo brano'**
  String get creditsEmpty;

  /// No description provided for @creditsKeptHelp.
  ///
  /// In it, this message translates to:
  /// **'I crediti già salvati restano qui. Riprova quando c’è rete.'**
  String get creditsKeptHelp;

  /// No description provided for @creditsPeople.
  ///
  /// In it, this message translates to:
  /// **'Persone'**
  String get creditsPeople;

  /// No description provided for @creditsPeopleCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 persona} other{{count} persone}}'**
  String creditsPeopleCount(int count);

  /// No description provided for @queueFollowing.
  ///
  /// In it, this message translates to:
  /// **'Seguono'**
  String get queueFollowing;

  /// No description provided for @queueEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi brani dalla libreria o da un album.'**
  String get queueEmptyHelp;

  /// No description provided for @panelRadioEmpty.
  ///
  /// In it, this message translates to:
  /// **'La radio in diretta non ha testo, curiosità o crediti.'**
  String get panelRadioEmpty;

  /// No description provided for @lyricsMoreActions.
  ///
  /// In it, this message translates to:
  /// **'Altro sul testo'**
  String get lyricsMoreActions;

  /// No description provided for @lyricsMore.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get lyricsMore;

  /// No description provided for @creditRoleArtist.
  ///
  /// In it, this message translates to:
  /// **'Artista'**
  String get creditRoleArtist;

  /// No description provided for @creditsType.
  ///
  /// In it, this message translates to:
  /// **'Tipo'**
  String get creditsType;

  /// No description provided for @creditsCopyright.
  ///
  /// In it, this message translates to:
  /// **'Copyright'**
  String get creditsCopyright;

  /// No description provided for @creditsContent.
  ///
  /// In it, this message translates to:
  /// **'Contenuto'**
  String get creditsContent;

  /// No description provided for @settingsPlayerBars.
  ///
  /// In it, this message translates to:
  /// **'Barre di frequenza'**
  String get settingsPlayerBars;

  /// No description provided for @settingsPlayerBarsHint.
  ///
  /// In it, this message translates to:
  /// **'Nel player, barre attorno alla copertina che seguono la musica'**
  String get settingsPlayerBarsHint;

  /// No description provided for @memorySpectra.
  ///
  /// In it, this message translates to:
  /// **'Analisi per le barre'**
  String get memorySpectra;

  /// No description provided for @jamOfHost.
  ///
  /// In it, this message translates to:
  /// **'Jam di {name}'**
  String jamOfHost(String name);

  /// No description provided for @jamInviteShort.
  ///
  /// In it, this message translates to:
  /// **'Invita'**
  String get jamInviteShort;

  /// No description provided for @jamPeopleShort.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 persona} other{{n} persone}}'**
  String jamPeopleShort(int n);

  /// No description provided for @jamPlayerAddedBy.
  ///
  /// In it, this message translates to:
  /// **'Aggiunto da {name}'**
  String jamPlayerAddedBy(String name);

  /// No description provided for @jamStatHere.
  ///
  /// In it, this message translates to:
  /// **'Suona da qui'**
  String get jamStatHere;

  /// No description provided for @jamStatHereAnd.
  ///
  /// In it, this message translates to:
  /// **'e {names}'**
  String jamStatHereAnd(String names);

  /// No description provided for @jamStatNotHere.
  ///
  /// In it, this message translates to:
  /// **'Non suona da qui:'**
  String get jamStatNotHere;

  /// No description provided for @jamStatFrom.
  ///
  /// In it, this message translates to:
  /// **'il suono esce da {names}'**
  String jamStatFrom(String names);

  /// No description provided for @jamStatDelay.
  ///
  /// In it, this message translates to:
  /// **'ritardo {ms} ms'**
  String jamStatDelay(int ms);

  /// No description provided for @jamOutputsShort.
  ///
  /// In it, this message translates to:
  /// **'Uscite'**
  String get jamOutputsShort;

  /// No description provided for @jamTrackDetails.
  ///
  /// In it, this message translates to:
  /// **'Dettagli del brano'**
  String get jamTrackDetails;

  /// No description provided for @jamShareLink.
  ///
  /// In it, this message translates to:
  /// **'Condividi il link'**
  String get jamShareLink;

  /// No description provided for @jamEndForAll.
  ///
  /// In it, this message translates to:
  /// **'Termina la Jam per tutti'**
  String get jamEndForAll;

  /// No description provided for @jamWaitingSomeone.
  ///
  /// In it, this message translates to:
  /// **'Aspetti qualcuno?'**
  String get jamWaitingSomeone;

  /// No description provided for @jamAddSongs.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi brani'**
  String get jamAddSongs;

  /// No description provided for @jamMetaLoading.
  ///
  /// In it, this message translates to:
  /// **'Carico le informazioni…'**
  String get jamMetaLoading;

  /// No description provided for @jamTurnsOrder.
  ///
  /// In it, this message translates to:
  /// **'A turno: {names}'**
  String jamTurnsOrder(String names);

  /// No description provided for @jamTurnsNext.
  ///
  /// In it, this message translates to:
  /// **'Tocca a {name}'**
  String jamTurnsNext(String name);

  /// No description provided for @jamShuffleTogether.
  ///
  /// In it, this message translates to:
  /// **'Casuale: spento in «Coda insieme»'**
  String get jamShuffleTogether;

  /// No description provided for @jamTogetherModesNote.
  ///
  /// In it, this message translates to:
  /// **'«Coda insieme»: i turni seguono l’ordine, quindi il casuale è spento e «Ripeti» vale solo per un brano.'**
  String get jamTogetherModesNote;

  /// No description provided for @jamHostTooOld.
  ///
  /// In it, this message translates to:
  /// **'Chi ospita ha un’app più vecchia: tasto nascosto'**
  String get jamHostTooOld;

  /// No description provided for @jamSleepNote.
  ///
  /// In it, this message translates to:
  /// **'Si ferma solo il tuo telefono.'**
  String get jamSleepNote;

  /// No description provided for @jamHeartFileOf.
  ///
  /// In it, this message translates to:
  /// **'file di {name}'**
  String jamHeartFileOf(String name);

  /// No description provided for @bgMesh.
  ///
  /// In it, this message translates to:
  /// **'3-4 colori'**
  String get bgMesh;

  /// No description provided for @bgBlobs.
  ///
  /// In it, this message translates to:
  /// **'Macchie sfumate'**
  String get bgBlobs;

  /// No description provided for @bgWaves.
  ///
  /// In it, this message translates to:
  /// **'Onde'**
  String get bgWaves;

  /// No description provided for @bgCover.
  ///
  /// In it, this message translates to:
  /// **'Dalla copertina'**
  String get bgCover;

  /// No description provided for @bgStyle.
  ///
  /// In it, this message translates to:
  /// **'Stile'**
  String get bgStyle;

  /// No description provided for @bgMeshA.
  ///
  /// In it, this message translates to:
  /// **'Morbido'**
  String get bgMeshA;

  /// No description provided for @bgMeshB.
  ///
  /// In it, this message translates to:
  /// **'A fasce'**
  String get bgMeshB;

  /// No description provided for @bgBlobsA.
  ///
  /// In it, this message translates to:
  /// **'Nuvole'**
  String get bgBlobsA;

  /// No description provided for @bgBlobsB.
  ///
  /// In it, this message translates to:
  /// **'Gocce'**
  String get bgBlobsB;

  /// No description provided for @bgWavesA.
  ///
  /// In it, this message translates to:
  /// **'Strati'**
  String get bgWavesA;

  /// No description provided for @bgWavesB.
  ///
  /// In it, this message translates to:
  /// **'Linee di livello'**
  String get bgWavesB;

  /// No description provided for @bgCoverA.
  ///
  /// In it, this message translates to:
  /// **'Colori sfumati'**
  String get bgCoverA;

  /// No description provided for @bgCoverB.
  ///
  /// In it, this message translates to:
  /// **'Copertina sfocata'**
  String get bgCoverB;

  /// No description provided for @bgColors.
  ///
  /// In it, this message translates to:
  /// **'Colori ({count})'**
  String bgColors(int count);

  /// No description provided for @bgColorN.
  ///
  /// In it, this message translates to:
  /// **'Colore {n}'**
  String bgColorN(int n);

  /// No description provided for @bgAddColor.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi un colore'**
  String get bgAddColor;

  /// No description provided for @bgRemoveColor.
  ///
  /// In it, this message translates to:
  /// **'Togli un colore'**
  String get bgRemoveColor;

  /// No description provided for @bgPresetSunset.
  ///
  /// In it, this message translates to:
  /// **'Tramonto'**
  String get bgPresetSunset;

  /// No description provided for @bgPresetLagoon.
  ///
  /// In it, this message translates to:
  /// **'Laguna'**
  String get bgPresetLagoon;

  /// No description provided for @bgPresetForest.
  ///
  /// In it, this message translates to:
  /// **'Bosco'**
  String get bgPresetForest;

  /// No description provided for @bgPresetRaspberry.
  ///
  /// In it, this message translates to:
  /// **'Lampone'**
  String get bgPresetRaspberry;

  /// No description provided for @bgPresetPaper.
  ///
  /// In it, this message translates to:
  /// **'Carta'**
  String get bgPresetPaper;

  /// No description provided for @bgPresetEmber.
  ///
  /// In it, this message translates to:
  /// **'Brace'**
  String get bgPresetEmber;

  /// No description provided for @bgCoverColors.
  ///
  /// In it, this message translates to:
  /// **'Presi dalla copertina del brano in riproduzione: cambiano con il brano.'**
  String get bgCoverColors;

  /// No description provided for @bgIntensity.
  ///
  /// In it, this message translates to:
  /// **'Intensità'**
  String get bgIntensity;

  /// No description provided for @bgAnimated.
  ///
  /// In it, this message translates to:
  /// **'Sfondo animato'**
  String get bgAnimated;

  /// No description provided for @bgAnimatedHint.
  ///
  /// In it, this message translates to:
  /// **'Si ferma con le animazioni ridotte'**
  String get bgAnimatedHint;

  /// No description provided for @themeColorAdapted.
  ///
  /// In it, this message translates to:
  /// **'adattato per la leggibilità'**
  String get themeColorAdapted;

  /// No description provided for @themeFaintAsMuted.
  ///
  /// In it, this message translates to:
  /// **'sugli sfondi a colori è uguale al testo secondario'**
  String get themeFaintAsMuted;

  /// No description provided for @bgIntensityHint.
  ///
  /// In it, this message translates to:
  /// **'Più bassa: colori più vicini al tema. Il testo resta leggibile a qualunque valore.'**
  String get bgIntensityHint;

  /// No description provided for @bgAdapted.
  ///
  /// In it, this message translates to:
  /// **'Adattati per leggere bene'**
  String get bgAdapted;

  /// No description provided for @bgNoneAdapted.
  ///
  /// In it, this message translates to:
  /// **'Nessun colore da adattare'**
  String get bgNoneAdapted;

  /// No description provided for @bgRatio.
  ///
  /// In it, this message translates to:
  /// **'Testo secondario {ratio}:1, leggibile'**
  String bgRatio(String ratio);

  /// No description provided for @bgRatioDarkened.
  ///
  /// In it, this message translates to:
  /// **'Testo secondario {ratio}:1, leggibile, colori scuriti'**
  String bgRatioDarkened(String ratio);

  /// No description provided for @bgRatioLightened.
  ///
  /// In it, this message translates to:
  /// **'Testo secondario {ratio}:1, leggibile, colori schiariti'**
  String bgRatioLightened(String ratio);

  /// No description provided for @statsArtistOfMonth.
  ///
  /// In it, this message translates to:
  /// **'Artista del mese'**
  String get statsArtistOfMonth;

  /// No description provided for @statsArtistOfYear.
  ///
  /// In it, this message translates to:
  /// **'Artista dell’anno'**
  String get statsArtistOfYear;

  /// No description provided for @statsShowAll.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti'**
  String get statsShowAll;

  /// No description provided for @statsShowAllArtists.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti gli artisti'**
  String get statsShowAllArtists;

  /// No description provided for @statsShowAllTracks.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti i brani'**
  String get statsShowAllTracks;

  /// No description provided for @statsShowAllAlbums.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti gli album'**
  String get statsShowAllAlbums;

  /// No description provided for @statsPlayedTracks.
  ///
  /// In it, this message translates to:
  /// **'Brani ascoltati'**
  String get statsPlayedTracks;

  /// No description provided for @statsFewNote.
  ///
  /// In it, this message translates to:
  /// **'Con meno di 10 ascolti si vedono solo il tempo e i brani. Artisti, album e ore compaiono da 10 ascolti in su.'**
  String get statsFewNote;

  /// No description provided for @statsEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Ascolta un brano e torna qui.'**
  String get statsEmptyHelp;

  /// No description provided for @statsTableToggle.
  ///
  /// In it, this message translates to:
  /// **'Vedi i dati come tabella'**
  String get statsTableToggle;

  /// No description provided for @statsBarPrevious.
  ///
  /// In it, this message translates to:
  /// **'Valore precedente'**
  String get statsBarPrevious;

  /// No description provided for @statsBarNext.
  ///
  /// In it, this message translates to:
  /// **'Valore successivo'**
  String get statsBarNext;

  /// No description provided for @statsLongestDay.
  ///
  /// In it, this message translates to:
  /// **'Giorno più lungo'**
  String get statsLongestDay;

  /// No description provided for @statsLongestMonth.
  ///
  /// In it, this message translates to:
  /// **'Mese più lungo'**
  String get statsLongestMonth;

  /// No description provided for @statsHoursTitle.
  ///
  /// In it, this message translates to:
  /// **'A che ora ascolti'**
  String get statsHoursTitle;

  /// No description provided for @statsPeakHour.
  ///
  /// In it, this message translates to:
  /// **'{range}, {plays}, più di ogni altra ora'**
  String statsPeakHour(String range, String plays);

  /// No description provided for @statsRangeDays.
  ///
  /// In it, this message translates to:
  /// **'{from}–{to} {month}'**
  String statsRangeDays(String from, String to, String month);

  /// No description provided for @statsRangeMonths.
  ///
  /// In it, this message translates to:
  /// **'{from}–{to} {year}'**
  String statsRangeMonths(String from, String to, String year);

  /// No description provided for @statsComparedTo.
  ///
  /// In it, this message translates to:
  /// **'rispetto a {range} ({time})'**
  String statsComparedTo(String range, String time);

  /// No description provided for @statsSameAs.
  ///
  /// In it, this message translates to:
  /// **'Stesso tempo di {range} ({time})'**
  String statsSameAs(String range, String time);

  /// No description provided for @statsDeltaMore.
  ///
  /// In it, this message translates to:
  /// **'{time} in più'**
  String statsDeltaMore(String time);

  /// No description provided for @statsDeltaLess.
  ///
  /// In it, this message translates to:
  /// **'{time} in meno'**
  String statsDeltaLess(String time);

  /// No description provided for @statsScaleHours.
  ///
  /// In it, this message translates to:
  /// **'{hours} h'**
  String statsScaleHours(int hours);

  /// No description provided for @statsToday.
  ///
  /// In it, this message translates to:
  /// **'{day} (oggi)'**
  String statsToday(String day);

  /// No description provided for @statsComparedToRange.
  ///
  /// In it, this message translates to:
  /// **'rispetto a {range}'**
  String statsComparedToRange(String range);

  /// No description provided for @jamNoticeJoinTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} vuole entrare nella tua Jam'**
  String jamNoticeJoinTitle(String name);

  /// No description provided for @jamNoticeSummary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 richiesta per la tua Jam} other{{count} richieste per la tua Jam}}'**
  String jamNoticeSummary(int count);

  /// No description provided for @jamNoticeDesktopTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 richiesta per entrare} other{{count} richieste per entrare}}'**
  String jamNoticeDesktopTitle(int count);

  /// No description provided for @jamNoticeOpen.
  ///
  /// In it, this message translates to:
  /// **'Apri le richieste'**
  String get jamNoticeOpen;

  /// No description provided for @jamRequestsTitle.
  ///
  /// In it, this message translates to:
  /// **'Richieste d’ingresso'**
  String get jamRequestsTitle;

  /// No description provided for @jamRequestsTitleCount.
  ///
  /// In it, this message translates to:
  /// **'Richieste d’ingresso ({count})'**
  String jamRequestsTitleCount(int count);

  /// No description provided for @jamRequestsCounter.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 richiesta d’ingresso} other{{count} richieste d’ingresso}}'**
  String jamRequestsCounter(int count);

  /// No description provided for @jamRequestsJoinHint.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Vuole entrare nella tua Jam.} other{Vogliono entrare nella tua Jam.}}'**
  String jamRequestsJoinHint(int count);

  /// No description provided for @jamRequestsStartHint.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Vuole avviare una Jam: la musica parte da questo dispositivo.} other{Vogliono avviare una Jam: la musica parte da questo dispositivo.}}'**
  String jamRequestsStartHint(int count);

  /// No description provided for @jamRequestsToStart.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 richiesta per avviare una Jam} other{{count} richieste per avviare una Jam}}'**
  String jamRequestsToStart(int count);

  /// No description provided for @jamRequestsSee.
  ///
  /// In it, this message translates to:
  /// **'Vedi'**
  String get jamRequestsSee;

  /// No description provided for @jamRequestsEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna richiesta'**
  String get jamRequestsEmpty;

  /// No description provided for @jamRequestLan.
  ///
  /// In it, this message translates to:
  /// **'Rete locale'**
  String get jamRequestLan;

  /// No description provided for @jamRequestRemote.
  ///
  /// In it, this message translates to:
  /// **'A distanza'**
  String get jamRequestRemote;

  /// No description provided for @jamRequestLeft.
  ///
  /// In it, this message translates to:
  /// **'rimasti'**
  String get jamRequestLeft;

  /// No description provided for @jamRequestEnding.
  ///
  /// In it, this message translates to:
  /// **'scade a breve'**
  String get jamRequestEnding;

  /// No description provided for @jamRequestExpiredAt.
  ///
  /// In it, this message translates to:
  /// **'Scaduta alle {time}'**
  String jamRequestExpiredAt(String time);

  /// No description provided for @jamRequestRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dall’elenco'**
  String get jamRequestRemove;

  /// No description provided for @jamRequestMore.
  ///
  /// In it, this message translates to:
  /// **'Altro su {name}'**
  String jamRequestMore(String name);

  /// No description provided for @jamRequestAccept.
  ///
  /// In it, this message translates to:
  /// **'Accetta {name}'**
  String jamRequestAccept(String name);

  /// No description provided for @jamRequestDecline.
  ///
  /// In it, this message translates to:
  /// **'Rifiuta {name}'**
  String jamRequestDecline(String name);

  /// No description provided for @jamAcceptAlways.
  ///
  /// In it, this message translates to:
  /// **'Accetta sempre'**
  String get jamAcceptAlways;

  /// No description provided for @jamDoNotDisturb.
  ///
  /// In it, this message translates to:
  /// **'Non disturbare per un po’'**
  String get jamDoNotDisturb;

  /// No description provided for @jamAlwaysTitle.
  ///
  /// In it, this message translates to:
  /// **'Entrano senza chiedere'**
  String get jamAlwaysTitle;

  /// No description provided for @jamAlwaysRemove.
  ///
  /// In it, this message translates to:
  /// **'Togli'**
  String get jamAlwaysRemove;

  /// No description provided for @jamAskHint.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Se accetta, entri da solo. Ha 1 minuto per rispondere.} other{Se accetta, entri da solo. Ha {count} minuti per rispondere.}}'**
  String jamAskHint(int count);

  /// No description provided for @jamAskLeft.
  ///
  /// In it, this message translates to:
  /// **'Scade tra {time}'**
  String jamAskLeft(String time);

  /// No description provided for @jamRequestCancelled.
  ///
  /// In it, this message translates to:
  /// **'Richiesta annullata'**
  String get jamRequestCancelled;

  /// No description provided for @jamLooking.
  ///
  /// In it, this message translates to:
  /// **'Cerco la Jam…'**
  String get jamLooking;

  /// No description provided for @settingsMoreOptions.
  ///
  /// In it, this message translates to:
  /// **'Altre opzioni'**
  String get settingsMoreOptions;

  /// No description provided for @settingsMoreTitle.
  ///
  /// In it, this message translates to:
  /// **'{page}: altre opzioni'**
  String settingsMoreTitle(String page);

  /// No description provided for @settingsAvFiles.
  ///
  /// In it, this message translates to:
  /// **'Gestione file e importazione'**
  String get settingsAvFiles;

  /// No description provided for @settingsAvExceptions.
  ///
  /// In it, this message translates to:
  /// **'Dati mobili: eccezioni'**
  String get settingsAvExceptions;

  /// No description provided for @settingsAvSongData.
  ///
  /// In it, this message translates to:
  /// **'Dati dei brani online'**
  String get settingsAvSongData;

  /// No description provided for @settingsAvReleases.
  ///
  /// In it, this message translates to:
  /// **'Nuove uscite e podcast'**
  String get settingsAvReleases;

  /// No description provided for @settingsAvDownloader.
  ///
  /// In it, this message translates to:
  /// **'Download da YouTube'**
  String get settingsAvDownloader;

  /// No description provided for @settingsAvConnections.
  ///
  /// In it, this message translates to:
  /// **'Collegamenti avanzati'**
  String get settingsAvConnections;

  /// No description provided for @mobileDataNotNeeded.
  ///
  /// In it, this message translates to:
  /// **'Le eccezioni non servono ora: usi già i dati mobili per tutto'**
  String get mobileDataNotNeeded;

  /// No description provided for @mobileDataTurnOff.
  ///
  /// In it, this message translates to:
  /// **'Spegni i dati mobili'**
  String get mobileDataTurnOff;

  /// No description provided for @settingsCompactHint.
  ///
  /// In it, this message translates to:
  /// **'Righe senza sottotitolo'**
  String get settingsCompactHint;

  /// No description provided for @settingsReducedMotionHint.
  ///
  /// In it, this message translates to:
  /// **'Ferma effetti e animazioni'**
  String get settingsReducedMotionHint;

  /// No description provided for @settingsSpinCoverReduced.
  ///
  /// In it, this message translates to:
  /// **'Spenta da Animazioni ridotte'**
  String get settingsSpinCoverReduced;

  /// No description provided for @showUndoHint.
  ///
  /// In it, this message translates to:
  /// **'Per rimettere a posto quello che hai appena cambiato'**
  String get showUndoHint;

  /// No description provided for @karaokeUnavailable.
  ///
  /// In it, this message translates to:
  /// **'Il karaoke non è disponibile su questo dispositivo'**
  String get karaokeUnavailable;

  /// No description provided for @iconFollowUnavailable.
  ///
  /// In it, this message translates to:
  /// **'La schermata Home di questo telefono non lo permette'**
  String get iconFollowUnavailable;

  /// No description provided for @downloadChoiceOriginal.
  ///
  /// In it, this message translates to:
  /// **'Originale'**
  String get downloadChoiceOriginal;

  /// No description provided for @downloadChoiceOriginalHint.
  ///
  /// In it, this message translates to:
  /// **'Tieni il file com’è su YouTube Music, senza convertirlo. Qualità migliore, file più grandi.'**
  String get downloadChoiceOriginalHint;

  /// No description provided for @downloadChoiceM4a.
  ///
  /// In it, this message translates to:
  /// **'M4A'**
  String get downloadChoiceM4a;

  /// No description provided for @downloadChoiceM4aHint.
  ///
  /// In it, this message translates to:
  /// **'Converte in M4A. Buona qualità, file medi, si apre quasi ovunque.'**
  String get downloadChoiceM4aHint;

  /// No description provided for @downloadChoiceMp3High.
  ///
  /// In it, this message translates to:
  /// **'MP3 alta'**
  String get downloadChoiceMp3High;

  /// No description provided for @downloadChoiceMp3HighHint.
  ///
  /// In it, this message translates to:
  /// **'Converte in MP3 con qualità alta. Si apre su qualsiasi lettore, file un po’ più grandi di M4A.'**
  String get downloadChoiceMp3HighHint;

  /// No description provided for @downloadChoiceMp3Light.
  ///
  /// In it, this message translates to:
  /// **'MP3 leggera'**
  String get downloadChoiceMp3Light;

  /// No description provided for @downloadChoiceMp3LightHint.
  ///
  /// In it, this message translates to:
  /// **'Converte in MP3 con qualità più bassa. File piccoli, con buone cuffie la differenza si sente.'**
  String get downloadChoiceMp3LightHint;

  /// No description provided for @downloadChoiceSaveSpace.
  ///
  /// In it, this message translates to:
  /// **'Risparmia spazio'**
  String get downloadChoiceSaveSpace;

  /// No description provided for @downloadChoiceSaveSpaceHint.
  ///
  /// In it, this message translates to:
  /// **'Il file più piccolo possibile. Va bene per ascoltare, non per conservare la musica.'**
  String get downloadChoiceSaveSpaceHint;

  /// No description provided for @settingsSecThemeColors.
  ///
  /// In it, this message translates to:
  /// **'Tema e colori'**
  String get settingsSecThemeColors;

  /// No description provided for @settingsSecTextLanguage.
  ///
  /// In it, this message translates to:
  /// **'Testo e lingua'**
  String get settingsSecTextLanguage;

  /// No description provided for @settingsSecMotion.
  ///
  /// In it, this message translates to:
  /// **'Movimento'**
  String get settingsSecMotion;

  /// No description provided for @settingsSecBarsIcon.
  ///
  /// In it, this message translates to:
  /// **'Barre e icona'**
  String get settingsSecBarsIcon;

  /// No description provided for @settingsSecLists.
  ///
  /// In it, this message translates to:
  /// **'Elenchi'**
  String get settingsSecLists;

  /// No description provided for @settingsSecMyThemes.
  ///
  /// In it, this message translates to:
  /// **'Temi tuoi'**
  String get settingsSecMyThemes;

  /// No description provided for @settingsSecSound.
  ///
  /// In it, this message translates to:
  /// **'Suono'**
  String get settingsSecSound;

  /// No description provided for @settingsSecHeadphones.
  ///
  /// In it, this message translates to:
  /// **'Cuffie e Bluetooth'**
  String get settingsSecHeadphones;

  /// No description provided for @settingsSecPlayer.
  ///
  /// In it, this message translates to:
  /// **'Player'**
  String get settingsSecPlayer;

  /// No description provided for @settingsSecComputer.
  ///
  /// In it, this message translates to:
  /// **'Sul computer'**
  String get settingsSecComputer;

  /// No description provided for @settingsSecExcluded.
  ///
  /// In it, this message translates to:
  /// **'Brani esclusi'**
  String get settingsSecExcluded;

  /// No description provided for @settingsSecHistory.
  ///
  /// In it, this message translates to:
  /// **'Cronologia'**
  String get settingsSecHistory;

  /// No description provided for @settingsSecVolume.
  ///
  /// In it, this message translates to:
  /// **'Volume'**
  String get settingsSecVolume;

  /// No description provided for @settingsSecFolders.
  ///
  /// In it, this message translates to:
  /// **'Cartelle'**
  String get settingsSecFolders;

  /// No description provided for @settingsSecStreaming.
  ///
  /// In it, this message translates to:
  /// **'Streaming'**
  String get settingsSecStreaming;

  /// No description provided for @settingsSecSpaceChecks.
  ///
  /// In it, this message translates to:
  /// **'Spazio e controlli'**
  String get settingsSecSpaceChecks;

  /// No description provided for @settingsSecImporting.
  ///
  /// In it, this message translates to:
  /// **'Importazione'**
  String get settingsSecImporting;

  /// No description provided for @settingsSecSongData.
  ///
  /// In it, this message translates to:
  /// **'Dati dei brani'**
  String get settingsSecSongData;

  /// No description provided for @settingsSecCharts.
  ///
  /// In it, this message translates to:
  /// **'Classifiche'**
  String get settingsSecCharts;

  /// No description provided for @settingsSecDownload.
  ///
  /// In it, this message translates to:
  /// **'Download'**
  String get settingsSecDownload;

  /// No description provided for @settingsSecOnlineData.
  ///
  /// In it, this message translates to:
  /// **'Dati online'**
  String get settingsSecOnlineData;

  /// No description provided for @settingsSecPodcast.
  ///
  /// In it, this message translates to:
  /// **'Podcast'**
  String get settingsSecPodcast;

  /// No description provided for @settingsSecMobileData.
  ///
  /// In it, this message translates to:
  /// **'Dati mobili'**
  String get settingsSecMobileData;

  /// No description provided for @settingsSecOtherDevices.
  ///
  /// In it, this message translates to:
  /// **'Altri dispositivi'**
  String get settingsSecOtherDevices;

  /// No description provided for @settingsSecConnection.
  ///
  /// In it, this message translates to:
  /// **'Collegamento'**
  String get settingsSecConnection;

  /// No description provided for @settingsSecThisDevice.
  ///
  /// In it, this message translates to:
  /// **'Questo dispositivo'**
  String get settingsSecThisDevice;

  /// No description provided for @settingsSecBackupCopy.
  ///
  /// In it, this message translates to:
  /// **'Copia di sicurezza'**
  String get settingsSecBackupCopy;

  /// No description provided for @settingsSecPlaylists.
  ///
  /// In it, this message translates to:
  /// **'Playlist'**
  String get settingsSecPlaylists;

  /// No description provided for @settingsSecOtherDevice.
  ///
  /// In it, this message translates to:
  /// **'Altro dispositivo'**
  String get settingsSecOtherDevice;

  /// No description provided for @settingsSecVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione'**
  String get settingsSecVersion;

  /// No description provided for @settingsSecHelp.
  ///
  /// In it, this message translates to:
  /// **'Aiuto'**
  String get settingsSecHelp;

  /// No description provided for @settingsSecKeyboard.
  ///
  /// In it, this message translates to:
  /// **'Tastiera'**
  String get settingsSecKeyboard;

  /// No description provided for @audioPermissionTitle.
  ///
  /// In it, this message translates to:
  /// **'Permesso di leggere l’audio'**
  String get audioPermissionTitle;

  /// No description provided for @crossfadeDurationTitle.
  ///
  /// In it, this message translates to:
  /// **'Durata della dissolvenza'**
  String get crossfadeDurationTitle;

  /// No description provided for @offlineListsTitle.
  ///
  /// In it, this message translates to:
  /// **'Liste da tenere offline'**
  String get offlineListsTitle;

  /// No description provided for @offlineSpaceUsedTitle.
  ///
  /// In it, this message translates to:
  /// **'Offline: spazio usato'**
  String get offlineSpaceUsedTitle;

  /// No description provided for @shuffleEveryTitle.
  ///
  /// In it, this message translates to:
  /// **'Casuale+: ogni quanti brani'**
  String get shuffleEveryTitle;

  /// No description provided for @ytDlpTitle.
  ///
  /// In it, this message translates to:
  /// **'Programma di download'**
  String get ytDlpTitle;

  /// No description provided for @daylistSlotsTitle.
  ///
  /// In it, this message translates to:
  /// **'Fasce del giorno'**
  String get daylistSlotsTitle;

  /// No description provided for @settingsMoreRare.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 impostazione che serve di rado.} other{{count} impostazioni che servono di rado.}}'**
  String settingsMoreRare(int count);

  /// No description provided for @downloadChoiceFooter.
  ///
  /// In it, this message translates to:
  /// **'Vale per tutti i download. Prima c’erano due scelte, «Qualità» e «Formato», che si contraddicevano.'**
  String get downloadChoiceFooter;

  /// No description provided for @summaryTextSize.
  ///
  /// In it, this message translates to:
  /// **'Testo {size}'**
  String summaryTextSize(String size);

  /// No description provided for @summaryDownload.
  ///
  /// In it, this message translates to:
  /// **'Download: {choice}'**
  String summaryDownload(String choice);

  /// No description provided for @summaryMobileOn.
  ///
  /// In it, this message translates to:
  /// **'Dati mobili accesi'**
  String get summaryMobileOn;

  /// No description provided for @summaryWifiOnly.
  ///
  /// In it, this message translates to:
  /// **'Solo Wi-Fi'**
  String get summaryWifiOnly;

  /// No description provided for @summaryBackupLast.
  ///
  /// In it, this message translates to:
  /// **'Ultimo backup: {date}'**
  String summaryBackupLast(String date);

  /// No description provided for @summaryShortcuts.
  ///
  /// In it, this message translates to:
  /// **'Tasti rapidi (solo computer)'**
  String get summaryShortcuts;

  /// No description provided for @summaryMemory.
  ///
  /// In it, this message translates to:
  /// **'{size} di musica'**
  String summaryMemory(String size);

  /// No description provided for @summaryMemoryIdle.
  ///
  /// In it, this message translates to:
  /// **'Spazio occupato dalla musica'**
  String get summaryMemoryIdle;

  /// No description provided for @summaryLogIdle.
  ///
  /// In it, this message translates to:
  /// **'Cosa ha fatto l’app'**
  String get summaryLogIdle;

  /// No description provided for @freeSpaceHint.
  ///
  /// In it, this message translates to:
  /// **'Vedi cosa occupa spazio'**
  String get freeSpaceHint;

  /// No description provided for @lcheckHint.
  ///
  /// In it, this message translates to:
  /// **'Duplicati, errori, brani senza copertina'**
  String get lcheckHint;

  /// No description provided for @qualityDownloadHint.
  ///
  /// In it, this message translates to:
  /// **'Un’unica scelta per qualità e formato'**
  String get qualityDownloadHint;

  /// No description provided for @settingsKwA1.
  ///
  /// In it, this message translates to:
  /// **'scuro chiaro notte nero modalità scura'**
  String get settingsKwA1;

  /// No description provided for @settingsKwA2.
  ///
  /// In it, this message translates to:
  /// **'colori personalizza creare tema mio sfondo'**
  String get settingsKwA2;

  /// No description provided for @settingsKwA3.
  ///
  /// In it, this message translates to:
  /// **'copia salva file cancella tema cambia colori'**
  String get settingsKwA3;

  /// No description provided for @settingsKwA4.
  ///
  /// In it, this message translates to:
  /// **'carica tema apri file tema'**
  String get settingsKwA4;

  /// No description provided for @settingsKwA5.
  ///
  /// In it, this message translates to:
  /// **'colore tinta evidenziare'**
  String get settingsKwA5;

  /// No description provided for @settingsKwA6.
  ///
  /// In it, this message translates to:
  /// **'trasparenza vetro sfocatura effetto'**
  String get settingsKwA6;

  /// No description provided for @settingsKwA7.
  ///
  /// In it, this message translates to:
  /// **'icona launcher schermata home'**
  String get settingsKwA7;

  /// No description provided for @settingsKwA8.
  ///
  /// In it, this message translates to:
  /// **'testo grande caratteri ingrandire leggere meglio font carattere'**
  String get settingsKwA8;

  /// No description provided for @settingsKwA9.
  ///
  /// In it, this message translates to:
  /// **'righe spazi più brani insieme densità compatta'**
  String get settingsKwA9;

  /// No description provided for @settingsKwA10.
  ///
  /// In it, this message translates to:
  /// **'movimento effetti fermare animazioni'**
  String get settingsKwA10;

  /// No description provided for @settingsKwA11.
  ///
  /// In it, this message translates to:
  /// **'disco giradischi rotazione'**
  String get settingsKwA11;

  /// No description provided for @settingsKwA12.
  ///
  /// In it, this message translates to:
  /// **'italiano inglese idioma'**
  String get settingsKwA12;

  /// No description provided for @settingsKwA13.
  ///
  /// In it, this message translates to:
  /// **'barre onde player animazione musica spettro copertina'**
  String get settingsKwA13;

  /// No description provided for @settingsKwR1.
  ///
  /// In it, this message translates to:
  /// **'bassi alti suono preset'**
  String get settingsKwR1;

  /// No description provided for @settingsKwR2.
  ///
  /// In it, this message translates to:
  /// **'sfumare crossfade pause gapless'**
  String get settingsKwR2;

  /// No description provided for @settingsKwR3.
  ///
  /// In it, this message translates to:
  /// **'secondi sfumatura'**
  String get settingsKwR3;

  /// No description provided for @settingsKwR4.
  ///
  /// In it, this message translates to:
  /// **'album senza sovrapporre'**
  String get settingsKwR4;

  /// No description provided for @settingsKwR6.
  ///
  /// In it, this message translates to:
  /// **'suggeriti consigli mix shuffle casuale'**
  String get settingsKwR6;

  /// No description provided for @settingsKwR9.
  ///
  /// In it, this message translates to:
  /// **'blocca escludi non voglio più non mi piace'**
  String get settingsKwR9;

  /// No description provided for @settingsKwR10.
  ///
  /// In it, this message translates to:
  /// **'microfono cantare voce'**
  String get settingsKwR10;

  /// No description provided for @settingsKwR11.
  ///
  /// In it, this message translates to:
  /// **'storia ascolti privacy statistiche'**
  String get settingsKwR11;

  /// No description provided for @settingsKwR12.
  ///
  /// In it, this message translates to:
  /// **'undo avviso rimettere a posto'**
  String get settingsKwR12;

  /// No description provided for @settingsKwR13.
  ///
  /// In it, this message translates to:
  /// **'normalizza livellare brani troppo forti replaygain'**
  String get settingsKwR13;

  /// No description provided for @settingsKwR14.
  ///
  /// In it, this message translates to:
  /// **'muto silenzio volume zero'**
  String get settingsKwR14;

  /// No description provided for @settingsKwR15.
  ///
  /// In it, this message translates to:
  /// **'cuffie auto bluetooth riprendere cassa cuffia auricolari'**
  String get settingsKwR15;

  /// No description provided for @settingsKwR16.
  ///
  /// In it, this message translates to:
  /// **'automatico bluetooth conferma cuffie cuffia auricolari'**
  String get settingsKwR16;

  /// No description provided for @settingsKwI1.
  ///
  /// In it, this message translates to:
  /// **'pc computer tray sottofondo chiudere finestra'**
  String get settingsKwI1;

  /// No description provided for @settingsKwI5.
  ///
  /// In it, this message translates to:
  /// **'reset velocità ritardo reimposta'**
  String get settingsKwI5;

  /// No description provided for @settingsKwL1.
  ///
  /// In it, this message translates to:
  /// **'permessi accesso non vedo la musica'**
  String get settingsKwL1;

  /// No description provided for @settingsKwL2.
  ///
  /// In it, this message translates to:
  /// **'cartella musica percorso togliere cartella'**
  String get settingsKwL2;

  /// No description provided for @settingsKwL3.
  ///
  /// In it, this message translates to:
  /// **'nuova cartella scheda sd'**
  String get settingsKwL3;

  /// No description provided for @settingsKwL4.
  ///
  /// In it, this message translates to:
  /// **'aggiorna riscansiona scansione brani mancanti'**
  String get settingsKwL4;

  /// No description provided for @settingsKwL5.
  ///
  /// In it, this message translates to:
  /// **'streaming scaricare occupare spazio'**
  String get settingsKwL5;

  /// No description provided for @settingsKwL6.
  ///
  /// In it, this message translates to:
  /// **'cache memoria liberare'**
  String get settingsKwL6;

  /// No description provided for @settingsKwL12.
  ///
  /// In it, this message translates to:
  /// **'audio qualità risparmiare dati'**
  String get settingsKwL12;

  /// No description provided for @settingsKwL13.
  ///
  /// In it, this message translates to:
  /// **'memoria piena pulizia cancellare'**
  String get settingsKwL13;

  /// No description provided for @settingsKwL14.
  ///
  /// In it, this message translates to:
  /// **'duplicati errori brani senza copertina'**
  String get settingsKwL14;

  /// No description provided for @settingsKwL15.
  ///
  /// In it, this message translates to:
  /// **'nascosti rimossi ripristina brano'**
  String get settingsKwL15;

  /// No description provided for @settingsKwL16.
  ///
  /// In it, this message translates to:
  /// **'tag titolo artista id3 scrivere'**
  String get settingsKwL16;

  /// No description provided for @settingsKwL17.
  ///
  /// In it, this message translates to:
  /// **'tag download metadati'**
  String get settingsKwL17;

  /// No description provided for @settingsKwL18.
  ///
  /// In it, this message translates to:
  /// **'backup tag ripristina originale annulla modifica'**
  String get settingsKwL18;

  /// No description provided for @settingsKwI2.
  ///
  /// In it, this message translates to:
  /// **'import soglia abbinare brani sicuro'**
  String get settingsKwI2;

  /// No description provided for @settingsKwI3.
  ///
  /// In it, this message translates to:
  /// **'import da verificare soglia'**
  String get settingsKwI3;

  /// No description provided for @settingsKwI4.
  ///
  /// In it, this message translates to:
  /// **'reimposta reset'**
  String get settingsKwI4;

  /// No description provided for @settingsKwL7.
  ///
  /// In it, this message translates to:
  /// **'senza rete in aereo viaggio offline'**
  String get settingsKwL7;

  /// No description provided for @settingsKwL8.
  ///
  /// In it, this message translates to:
  /// **'preferiti liste ultimi 50'**
  String get settingsKwL8;

  /// No description provided for @settingsKwL9.
  ///
  /// In it, this message translates to:
  /// **'memoria limite'**
  String get settingsKwL9;

  /// No description provided for @settingsKwL10.
  ///
  /// In it, this message translates to:
  /// **'scarica subito scaricamento'**
  String get settingsKwL10;

  /// No description provided for @settingsKwL11.
  ///
  /// In it, this message translates to:
  /// **'cancella offline libera spazio'**
  String get settingsKwL11;

  /// No description provided for @settingsKwO1.
  ///
  /// In it, this message translates to:
  /// **'copertine testi metadati scarica info arricchisci'**
  String get settingsKwO1;

  /// No description provided for @settingsKwO2.
  ///
  /// In it, this message translates to:
  /// **'top hit nazione regione'**
  String get settingsKwO2;

  /// No description provided for @settingsKwO3.
  ///
  /// In it, this message translates to:
  /// **'copertine info automatico arricchimento'**
  String get settingsKwO3;

  /// No description provided for @settingsKwO4.
  ///
  /// In it, this message translates to:
  /// **'parole lyrics canzone'**
  String get settingsKwO4;

  /// No description provided for @settingsKwO5.
  ///
  /// In it, this message translates to:
  /// **'wikipedia storie sapere'**
  String get settingsKwO5;

  /// No description provided for @settingsKwO6.
  ///
  /// In it, this message translates to:
  /// **'deezer copertine album'**
  String get settingsKwO6;

  /// No description provided for @settingsKwO7.
  ///
  /// In it, this message translates to:
  /// **'acoustid shazam brano sconosciuto impronta'**
  String get settingsKwO7;

  /// No description provided for @settingsKwO8.
  ///
  /// In it, this message translates to:
  /// **'crediti compositore produttore'**
  String get settingsKwO8;

  /// No description provided for @settingsKwO9.
  ///
  /// In it, this message translates to:
  /// **'artisti seguire novità'**
  String get settingsKwO9;

  /// No description provided for @settingsKwO10.
  ///
  /// In it, this message translates to:
  /// **'avvisi album nuovi notifica'**
  String get settingsKwO10;

  /// No description provided for @settingsKwO11.
  ///
  /// In it, this message translates to:
  /// **'doppioni artisti separa profili'**
  String get settingsKwO11;

  /// No description provided for @settingsKwO12.
  ///
  /// In it, this message translates to:
  /// **'episodi nuovi puntate'**
  String get settingsKwO12;

  /// No description provided for @settingsKwO13.
  ///
  /// In it, this message translates to:
  /// **'cartella scheda sd memoria interna'**
  String get settingsKwO13;

  /// No description provided for @settingsKwO14.
  ///
  /// In it, this message translates to:
  /// **'qualità kbps dimensione file mp3 m4a formato scaricamento'**
  String get settingsKwO14;

  /// No description provided for @settingsKwO15.
  ///
  /// In it, this message translates to:
  /// **'yt-dlp aggiornare non scarica'**
  String get settingsKwO15;

  /// No description provided for @settingsKwO16.
  ///
  /// In it, this message translates to:
  /// **'insieme velocità quanti per volta'**
  String get settingsKwO16;

  /// No description provided for @settingsKwO18.
  ///
  /// In it, this message translates to:
  /// **'banda rallentare kb/s'**
  String get settingsKwO18;

  /// No description provided for @settingsKwO19.
  ///
  /// In it, this message translates to:
  /// **'cancella ricerche risultati salvati'**
  String get settingsKwO19;

  /// No description provided for @settingsKwO20.
  ///
  /// In it, this message translates to:
  /// **'playlist del giorno mattina sera'**
  String get settingsKwO20;

  /// No description provided for @settingsKwO22.
  ///
  /// In it, this message translates to:
  /// **'reimposta daylist'**
  String get settingsKwO22;

  /// No description provided for @settingsKwO23.
  ///
  /// In it, this message translates to:
  /// **'traduzione cinese karaoke modelli traduci'**
  String get settingsKwO23;

  /// No description provided for @settingsKwN1.
  ///
  /// In it, this message translates to:
  /// **'4g 5g wifi risparmio dati giga traffico'**
  String get settingsKwN1;

  /// No description provided for @settingsKwN2.
  ///
  /// In it, this message translates to:
  /// **'anticipare brani giga dati mobili'**
  String get settingsKwN2;

  /// No description provided for @settingsKwN3.
  ///
  /// In it, this message translates to:
  /// **'copertine testi giga dati mobili'**
  String get settingsKwN3;

  /// No description provided for @settingsKwN4.
  ///
  /// In it, this message translates to:
  /// **'consigli mix giga dati mobili'**
  String get settingsKwN4;

  /// No description provided for @settingsKwN5.
  ///
  /// In it, this message translates to:
  /// **'novità artisti giga dati mobili'**
  String get settingsKwN5;

  /// No description provided for @settingsKwN6.
  ///
  /// In it, this message translates to:
  /// **'altro telefono inviare brani sincronizzare jam condividi'**
  String get settingsKwN6;

  /// No description provided for @settingsKwN7.
  ///
  /// In it, this message translates to:
  /// **'ip pin codice ricevere'**
  String get settingsKwN7;

  /// No description provided for @settingsKwN8.
  ///
  /// In it, this message translates to:
  /// **'continua sull’altro telefono riprendi'**
  String get settingsKwN8;

  /// No description provided for @settingsKwN9.
  ///
  /// In it, this message translates to:
  /// **'jam amici lontani server broker'**
  String get settingsKwN9;

  /// No description provided for @settingsKwN10.
  ///
  /// In it, this message translates to:
  /// **'jam vicine bluetooth'**
  String get settingsKwN10;

  /// No description provided for @settingsKwN11.
  ///
  /// In it, this message translates to:
  /// **'amici jam ingresso'**
  String get settingsKwN11;

  /// No description provided for @settingsKwN12.
  ///
  /// In it, this message translates to:
  /// **'impronta associazione abbinamento verifica'**
  String get settingsKwN12;

  /// No description provided for @settingsKwN13.
  ///
  /// In it, this message translates to:
  /// **'nome telefono come mi vedono'**
  String get settingsKwN13;

  /// No description provided for @settingsKwN14.
  ///
  /// In it, this message translates to:
  /// **'fidati revoca associati abbinati'**
  String get settingsKwN14;

  /// No description provided for @settingsKwN15.
  ///
  /// In it, this message translates to:
  /// **'bloccati sblocca'**
  String get settingsKwN15;

  /// No description provided for @settingsKwN16.
  ///
  /// In it, this message translates to:
  /// **'cassa bluetooth altoparlante'**
  String get settingsKwN16;

  /// No description provided for @settingsKwB1.
  ///
  /// In it, this message translates to:
  /// **'copia di sicurezza salvataggio cartella'**
  String get settingsKwB1;

  /// No description provided for @settingsKwB2.
  ///
  /// In it, this message translates to:
  /// **'salva libreria esporta tutto esportare'**
  String get settingsKwB2;

  /// No description provided for @settingsKwB3.
  ///
  /// In it, this message translates to:
  /// **'recupera nuovo telefono importa importare ripristino'**
  String get settingsKwB3;

  /// No description provided for @settingsKwB4.
  ///
  /// In it, this message translates to:
  /// **'file playlist m3u esportare condividi'**
  String get settingsKwB4;

  /// No description provided for @settingsKwB5.
  ///
  /// In it, this message translates to:
  /// **'spotify csv carica playlist importare'**
  String get settingsKwB5;

  /// No description provided for @settingsKwB6.
  ///
  /// In it, this message translates to:
  /// **'trasloco cambio telefono trasferire trasferimento'**
  String get settingsKwB6;

  /// No description provided for @settingsKwI6.
  ///
  /// In it, this message translates to:
  /// **'numero versione'**
  String get settingsKwI6;

  /// No description provided for @settingsKwI7.
  ///
  /// In it, this message translates to:
  /// **'licenza open source gpl'**
  String get settingsKwI7;

  /// No description provided for @settingsKwI8.
  ///
  /// In it, this message translates to:
  /// **'dizionario cinese'**
  String get settingsKwI8;

  /// No description provided for @settingsKwI9.
  ///
  /// In it, this message translates to:
  /// **'nuova versione aggiorna app'**
  String get settingsKwI9;

  /// No description provided for @settingsKwI10.
  ///
  /// In it, this message translates to:
  /// **'cosa cambia changelog'**
  String get settingsKwI10;

  /// No description provided for @settingsKwI11.
  ///
  /// In it, this message translates to:
  /// **'aggiornamenti automatici'**
  String get settingsKwI11;

  /// No description provided for @settingsKwI12.
  ///
  /// In it, this message translates to:
  /// **'log errori diagnostica esporta'**
  String get settingsKwI12;

  /// No description provided for @settingsKwI13.
  ///
  /// In it, this message translates to:
  /// **'bug errore contattare'**
  String get settingsKwI13;

  /// No description provided for @settingsKwS1.
  ///
  /// In it, this message translates to:
  /// **'tasti comandi tastiera pc computer'**
  String get settingsKwS1;

  /// No description provided for @settingsKwMemory.
  ///
  /// In it, this message translates to:
  /// **'spazio giga pulizia svuota'**
  String get settingsKwMemory;

  /// No description provided for @settingsKwLog.
  ///
  /// In it, this message translates to:
  /// **'errori attività storico'**
  String get settingsKwLog;

  /// No description provided for @settingsKwRomanization.
  ///
  /// In it, this message translates to:
  /// **'pinyin romaji lettere latine pronuncia'**
  String get settingsKwRomanization;

  /// No description provided for @settingsKwLibrarySort.
  ///
  /// In it, this message translates to:
  /// **'ordine ordinare crescente decrescente verso'**
  String get settingsKwLibrarySort;

  /// No description provided for @settingsKwPlaybackSpeed.
  ///
  /// In it, this message translates to:
  /// **'veloce lento rallentare accelerare'**
  String get settingsKwPlaybackSpeed;

  /// No description provided for @settingsSearchTry1.
  ///
  /// In it, this message translates to:
  /// **'tema'**
  String get settingsSearchTry1;

  /// No description provided for @settingsSearchTry2.
  ///
  /// In it, this message translates to:
  /// **'cuffie'**
  String get settingsSearchTry2;

  /// No description provided for @settingsSearchTry3.
  ///
  /// In it, this message translates to:
  /// **'dati mobili'**
  String get settingsSearchTry3;

  /// No description provided for @settingsSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca nelle impostazioni'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchNone.
  ///
  /// In it, this message translates to:
  /// **'Niente trovato per «{q}»'**
  String settingsSearchNone(String q);

  /// No description provided for @settingsSearchCount.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, =1{1 risultato} other{{n} risultati}}'**
  String settingsSearchCount(int n);

  /// No description provided for @settingsSearchChangedFrom.
  ///
  /// In it, this message translates to:
  /// **'Si cambia da: {where}'**
  String settingsSearchChangedFrom(String where);

  /// No description provided for @settingsSearchNeedsTrack.
  ///
  /// In it, this message translates to:
  /// **'Apri un brano per cambiarla'**
  String get settingsSearchNeedsTrack;

  /// No description provided for @settingsSearchFoundAs.
  ///
  /// In it, this message translates to:
  /// **'Trovato come «{word}»'**
  String settingsSearchFoundAs(String word);

  /// No description provided for @syncSettingListSorts.
  ///
  /// In it, this message translates to:
  /// **'Ordine degli elenchi'**
  String get syncSettingListSorts;

  /// No description provided for @sortName.
  ///
  /// In it, this message translates to:
  /// **'Nome'**
  String get sortName;

  /// No description provided for @sortAddedDate.
  ///
  /// In it, this message translates to:
  /// **'Data di aggiunta'**
  String get sortAddedDate;

  /// No description provided for @sortLastPlayed.
  ///
  /// In it, this message translates to:
  /// **'Ultimo ascolto'**
  String get sortLastPlayed;

  /// No description provided for @sortAlbumCount.
  ///
  /// In it, this message translates to:
  /// **'Numero di album'**
  String get sortAlbumCount;

  /// No description provided for @sortFavorited.
  ///
  /// In it, this message translates to:
  /// **'Aggiunti ai preferiti'**
  String get sortFavorited;

  /// No description provided for @sortFollowed.
  ///
  /// In it, this message translates to:
  /// **'Seguiti da poco'**
  String get sortFollowed;

  /// No description provided for @sortLastEpisode.
  ///
  /// In it, this message translates to:
  /// **'Ultimo episodio'**
  String get sortLastEpisode;

  /// No description provided for @sortAtoZ.
  ///
  /// In it, this message translates to:
  /// **'A-Z'**
  String get sortAtoZ;

  /// No description provided for @sortZtoA.
  ///
  /// In it, this message translates to:
  /// **'Z-A'**
  String get sortZtoA;

  /// No description provided for @sortNewestFirst.
  ///
  /// In it, this message translates to:
  /// **'Prima i più recenti'**
  String get sortNewestFirst;

  /// No description provided for @sortOldestFirst.
  ///
  /// In it, this message translates to:
  /// **'Prima i meno recenti'**
  String get sortOldestFirst;

  /// No description provided for @sortHighestFirst.
  ///
  /// In it, this message translates to:
  /// **'Dal più alto'**
  String get sortHighestFirst;

  /// No description provided for @sortLowestFirst.
  ///
  /// In it, this message translates to:
  /// **'Dal più basso'**
  String get sortLowestFirst;

  /// No description provided for @searchInName.
  ///
  /// In it, this message translates to:
  /// **'Cerca in {name}'**
  String searchInName(String name);

  /// No description provided for @librarySearchEverything.
  ///
  /// In it, this message translates to:
  /// **'Cerca in tutta la libreria'**
  String get librarySearchEverything;

  /// No description provided for @libraryNoPermissionTitle.
  ///
  /// In it, this message translates to:
  /// **'Serve il permesso di leggere la musica'**
  String get libraryNoPermissionTitle;

  /// No description provided for @libraryNoPermissionHelp.
  ///
  /// In it, this message translates to:
  /// **'Senza il permesso FreeKmusic non vede i tuoi brani. Non carica nulla fuori dal telefono.'**
  String get libraryNoPermissionHelp;

  /// No description provided for @libraryAllowAccess.
  ///
  /// In it, this message translates to:
  /// **'Consenti l’accesso'**
  String get libraryAllowAccess;

  /// No description provided for @libraryNoFolderTitle.
  ///
  /// In it, this message translates to:
  /// **'Nessuna cartella di musica'**
  String get libraryNoFolderTitle;

  /// No description provided for @libraryNoFolderHelp.
  ///
  /// In it, this message translates to:
  /// **'Scegli la cartella con i tuoi brani: FreeKmusic la legge e non copia nulla.'**
  String get libraryNoFolderHelp;

  /// No description provided for @libraryReadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere la libreria'**
  String get libraryReadFailed;

  /// No description provided for @libraryScanTitle.
  ///
  /// In it, this message translates to:
  /// **'Scansione della musica'**
  String get libraryScanTitle;

  /// No description provided for @libraryScanProgress.
  ///
  /// In it, this message translates to:
  /// **'{done} di circa {total} brani, {folder}'**
  String libraryScanProgress(int done, int total, String folder);

  /// No description provided for @libraryRadiosCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{0 salvate} one{1 salvata} other{{count} salvate}}'**
  String libraryRadiosCount(int count);

  /// No description provided for @libraryNoAlbums.
  ///
  /// In it, this message translates to:
  /// **'Nessun album'**
  String get libraryNoAlbums;

  /// No description provided for @libraryNoArtists.
  ///
  /// In it, this message translates to:
  /// **'Nessun artista'**
  String get libraryNoArtists;

  /// No description provided for @libraryCreatePlaylist.
  ///
  /// In it, this message translates to:
  /// **'Crea playlist'**
  String get libraryCreatePlaylist;

  /// No description provided for @playlistsFilterLabel.
  ///
  /// In it, this message translates to:
  /// **'Quali playlist mostrare'**
  String get playlistsFilterLabel;

  /// No description provided for @playlistsAll.
  ///
  /// In it, this message translates to:
  /// **'Tutte'**
  String get playlistsAll;

  /// No description provided for @playlistsMine.
  ///
  /// In it, this message translates to:
  /// **'Create da te'**
  String get playlistsMine;

  /// No description provided for @playlistsSmart.
  ///
  /// In it, this message translates to:
  /// **'Intelligenti'**
  String get playlistsSmart;

  /// No description provided for @settingsSearchListSortHint.
  ///
  /// In it, this message translates to:
  /// **'“Ordina per” si cambia dentro ogni pagina della Libreria'**
  String get settingsSearchListSortHint;

  /// No description provided for @showAllOf.
  ///
  /// In it, this message translates to:
  /// **'Tutti: {group}'**
  String showAllOf(String group);

  /// No description provided for @followedNoNews.
  ///
  /// In it, this message translates to:
  /// **'Nessuna novità'**
  String get followedNoNews;

  /// No description provided for @followedNewReleases.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 uscita nuova} other{{count} uscite nuove}}'**
  String followedNewReleases(int count);

  /// No description provided for @settingsKwL19.
  ///
  /// In it, this message translates to:
  /// **'cestino file sostituiti ripristina'**
  String get settingsKwL19;

  /// No description provided for @noResultsFor.
  ///
  /// In it, this message translates to:
  /// **'Nessun risultato per “{query}”'**
  String noResultsFor(String query);

  /// No description provided for @genreEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano di questo genere'**
  String get genreEmpty;

  /// No description provided for @genresEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun genere'**
  String get genresEmpty;

  /// No description provided for @genreSuggestedTitle.
  ///
  /// In it, this message translates to:
  /// **'Suggeriti online'**
  String get genreSuggestedTitle;

  /// No description provided for @genreMixOnTitle.
  ///
  /// In it, this message translates to:
  /// **'Casuale+ attivo'**
  String get genreMixOnTitle;

  /// No description provided for @genreMixOnHelp.
  ///
  /// In it, this message translates to:
  /// **'Dopo i tuoi brani compaiono suggerimenti online, segnati «Suggerito». Non vengono salvati.'**
  String get genreMixOnHelp;

  /// No description provided for @genreMixNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun suggerimento trovato per questo genere'**
  String get genreMixNone;

  /// No description provided for @searchNoMusic.
  ///
  /// In it, this message translates to:
  /// **'Questa versione non cerca musica online'**
  String get searchNoMusic;

  /// No description provided for @searchTopArtistsTitle.
  ///
  /// In it, this message translates to:
  /// **'I tuoi artisti più ascoltati'**
  String get searchTopArtistsTitle;

  /// No description provided for @searchTop100Title.
  ///
  /// In it, this message translates to:
  /// **'Top 100, {country}'**
  String searchTop100Title(String country);

  /// No description provided for @searchTop100Open.
  ///
  /// In it, this message translates to:
  /// **'Apri la Top 100'**
  String get searchTop100Open;

  /// No description provided for @searchChangeCountry.
  ///
  /// In it, this message translates to:
  /// **'Cambia paese'**
  String get searchChangeCountry;

  /// No description provided for @podcastLiked.
  ///
  /// In it, this message translates to:
  /// **'Episodio tra quelli che ti piacciono'**
  String get podcastLiked;

  /// No description provided for @podcastUnliked.
  ///
  /// In it, this message translates to:
  /// **'Rimosso da quelli che ti piacciono'**
  String get podcastUnliked;

  /// No description provided for @podcastLikedTitle.
  ///
  /// In it, this message translates to:
  /// **'Episodi che mi piacciono'**
  String get podcastLikedTitle;

  /// No description provided for @podcastLikedEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun episodio con il cuore'**
  String get podcastLikedEmpty;

  /// No description provided for @podcastLikedEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Tocca il cuore su un episodio: lo ritrovi qui, anche se poi smetti di seguire il podcast.'**
  String get podcastLikedEmptyHelp;

  /// No description provided for @podcastNotFollowed.
  ///
  /// In it, this message translates to:
  /// **'Podcast che non segui più'**
  String get podcastNotFollowed;

  /// No description provided for @podcastEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Cercali per nome o per categoria, oppure aggiungi un programma con l’indirizzo del suo feed.'**
  String get podcastEmptyHelp;

  /// No description provided for @podcastAddByAddress.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi per indirizzo'**
  String get podcastAddByAddress;

  /// No description provided for @podcastAddHint.
  ///
  /// In it, this message translates to:
  /// **'Incolla l’indirizzo del feed (RSS) del podcast.'**
  String get podcastAddHint;

  /// No description provided for @podcastLoadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere i tuoi podcast'**
  String get podcastLoadFailed;

  /// No description provided for @podcastFailingTitle.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 podcast non si aggiorna} other{{count} podcast non si aggiornano}}'**
  String podcastFailingTitle(int count);

  /// No description provided for @podcastFailingHelp.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Il suo indirizzo non risponde. Gli episodi che hai già restano.} other{Il loro indirizzo non risponde. Gli episodi che hai già restano.}}'**
  String podcastFailingHelp(int count);

  /// No description provided for @podcastFeedUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Feed non raggiungibile'**
  String get podcastFeedUnreachable;

  /// No description provided for @podcastRefreshProgress.
  ///
  /// In it, this message translates to:
  /// **'{current} di {total}, {name}'**
  String podcastRefreshProgress(int current, int total, String name);

  /// No description provided for @podcastNoneMatch.
  ///
  /// In it, this message translates to:
  /// **'Nessun podcast seguito con «{query}»'**
  String podcastNoneMatch(String query);

  /// No description provided for @podcastNoneMatchHelp.
  ///
  /// In it, this message translates to:
  /// **'Cerco solo tra i podcast che segui. Per trovarne di nuovi usa Cerca.'**
  String get podcastNoneMatchHelp;

  /// No description provided for @podcastSearchInSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca «{query}» in Podcast'**
  String podcastSearchInSearch(String query);

  /// No description provided for @podcastsCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 podcast} other{{count} podcast}}'**
  String podcastsCount(int count);

  /// No description provided for @sortToListen.
  ///
  /// In it, this message translates to:
  /// **'Da ascoltare'**
  String get sortToListen;

  /// No description provided for @sortEpisodeDate.
  ///
  /// In it, this message translates to:
  /// **'Data dell’episodio'**
  String get sortEpisodeDate;

  /// No description provided for @sortHeartDate.
  ///
  /// In it, this message translates to:
  /// **'Data del cuore'**
  String get sortHeartDate;

  /// No description provided for @podcastWorld.
  ///
  /// In it, this message translates to:
  /// **'Nel mondo'**
  String get podcastWorld;

  /// No description provided for @podcastMoreCountries.
  ///
  /// In it, this message translates to:
  /// **'Altri paesi…'**
  String get podcastMoreCountries;

  /// No description provided for @podcastCategories.
  ///
  /// In it, this message translates to:
  /// **'Categorie'**
  String get podcastCategories;

  /// No description provided for @podcastCollecting.
  ///
  /// In it, this message translates to:
  /// **'Raccolta da {done} di {total} paesi'**
  String podcastCollecting(int done, int total);

  /// No description provided for @podcastCollected.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Raccolta da 1 paese, aggiornata {date}} other{Raccolta da {count} paesi, aggiornata {date}}}'**
  String podcastCollected(int count, String date);

  /// No description provided for @podcastGenreFiction.
  ///
  /// In it, this message translates to:
  /// **'Narrativa'**
  String get podcastGenreFiction;

  /// No description provided for @podcastGenreLeisure.
  ///
  /// In it, this message translates to:
  /// **'Tempo libero'**
  String get podcastGenreLeisure;

  /// No description provided for @radioChange.
  ///
  /// In it, this message translates to:
  /// **'Cambia'**
  String get radioChange;

  /// No description provided for @radioChangeRegion.
  ///
  /// In it, this message translates to:
  /// **'Cambia regione'**
  String get radioChangeRegion;

  /// No description provided for @radioRegionWhy.
  ///
  /// In it, this message translates to:
  /// **'Per vedere le radio della tua zona. La posizione non viene letta.'**
  String get radioRegionWhy;

  /// No description provided for @radioLoadMore.
  ///
  /// In it, this message translates to:
  /// **'Carica altre'**
  String get radioLoadMore;

  /// No description provided for @radioLoadMoreFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a caricarne altre'**
  String get radioLoadMoreFailed;

  /// No description provided for @radiosCount.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 radio} other{{count} radio}}'**
  String radiosCount(int count);

  /// No description provided for @radioSavedSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca radio'**
  String get radioSavedSearch;

  /// No description provided for @radioSavedEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna radio salvata'**
  String get radioSavedEmpty;

  /// No description provided for @radioSavedEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Trova una radio per nome, per genere o nella tua zona e salvala con il cuore: comparirà qui.'**
  String get radioSavedEmptyHelp;

  /// No description provided for @radioSavedLoadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere le radio'**
  String get radioSavedLoadFailed;

  /// No description provided for @radioSavedNoneMatch.
  ///
  /// In it, this message translates to:
  /// **'Nessuna radio salvata con «{query}»'**
  String radioSavedNoneMatch(String query);

  /// No description provided for @radioSavedNoneMatchHelp.
  ///
  /// In it, this message translates to:
  /// **'Cerco solo tra le radio salvate. Per trovarne di nuove usa Cerca.'**
  String get radioSavedNoneMatchHelp;

  /// No description provided for @radioSearchInSearch.
  ///
  /// In it, this message translates to:
  /// **'Cerca «{query}» in Radio'**
  String radioSearchInSearch(String query);

  /// No description provided for @radioOnAirLine.
  ///
  /// In it, this message translates to:
  /// **'In onda: {title}'**
  String radioOnAirLine(String title);

  /// No description provided for @sortMyOrder.
  ///
  /// In it, this message translates to:
  /// **'Il mio ordine'**
  String get sortMyOrder;

  /// No description provided for @radioSearchTooShort.
  ///
  /// In it, this message translates to:
  /// **'Scrivi almeno 2 caratteri per cercare.'**
  String get radioSearchTooShort;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In it, this message translates to:
  /// **'La cronologia è vuota'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'I brani che ascolti compaiono qui, divisi per giorno. Podcast e radio non ci sono.'**
  String get historyEmptyHelp;

  /// No description provided for @historyReadError.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere la cronologia'**
  String get historyReadError;

  /// No description provided for @historySearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca nella cronologia'**
  String get historySearchHint;

  /// No description provided for @historyNoResults.
  ///
  /// In it, this message translates to:
  /// **'Nessun ascolto con «{query}»'**
  String historyNoResults(String query);

  /// No description provided for @historyNoResultsHelp.
  ///
  /// In it, this message translates to:
  /// **'Cerco nel titolo, nell’artista e nell’album dei brani ascoltati.'**
  String get historyNoResultsHelp;

  /// No description provided for @historyFound.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 trovato} other{{count} trovati}}'**
  String historyFound(int count);

  /// No description provided for @historyStatsOf.
  ///
  /// In it, this message translates to:
  /// **'Vedi statistiche di {month}'**
  String historyStatsOf(String month);

  /// No description provided for @historyLoadingMore.
  ///
  /// In it, this message translates to:
  /// **'Carico altri ascolti…'**
  String get historyLoadingMore;

  /// No description provided for @historyMoreFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere altri ascolti.'**
  String get historyMoreFailed;

  /// No description provided for @historyEnd.
  ///
  /// In it, this message translates to:
  /// **'Questi sono tutti gli ascolti'**
  String get historyEnd;

  /// No description provided for @historyNoListens.
  ///
  /// In it, this message translates to:
  /// **'Nessun ascolto'**
  String get historyNoListens;

  /// No description provided for @historyNoListensDay.
  ///
  /// In it, this message translates to:
  /// **'Quel giorno non hai ascoltato niente.'**
  String get historyNoListensDay;

  /// No description provided for @historyRepeat.
  ///
  /// In it, this message translates to:
  /// **'× {count}'**
  String historyRepeat(int count);

  /// No description provided for @historyRepeatLabel.
  ///
  /// In it, this message translates to:
  /// **'{count} volte di fila'**
  String historyRepeatLabel(int count);

  /// No description provided for @historyPrevMonth.
  ///
  /// In it, this message translates to:
  /// **'Mese prima'**
  String get historyPrevMonth;

  /// No description provided for @historyNextMonth.
  ///
  /// In it, this message translates to:
  /// **'Mese dopo'**
  String get historyNextMonth;

  /// No description provided for @historyPrevYear.
  ///
  /// In it, this message translates to:
  /// **'Anno prima'**
  String get historyPrevYear;

  /// No description provided for @historyNextYear.
  ///
  /// In it, this message translates to:
  /// **'Anno dopo'**
  String get historyNextYear;

  /// No description provided for @historyGoToMonth.
  ///
  /// In it, this message translates to:
  /// **'Vai a un mese'**
  String get historyGoToMonth;

  /// No description provided for @historyOpenCalendar.
  ///
  /// In it, this message translates to:
  /// **'Apri il calendario'**
  String get historyOpenCalendar;

  /// No description provided for @historyWeekRange.
  ///
  /// In it, this message translates to:
  /// **'{from} – {to}'**
  String historyWeekRange(String from, String to);

  /// No description provided for @historyLegendLess.
  ///
  /// In it, this message translates to:
  /// **'Meno'**
  String get historyLegendLess;

  /// No description provided for @historyLegendMore.
  ///
  /// In it, this message translates to:
  /// **'Più ascolti (anche i puntini sotto il numero)'**
  String get historyLegendMore;

  /// No description provided for @historyDaySelected.
  ///
  /// In it, this message translates to:
  /// **'scelto'**
  String get historyDaySelected;

  /// No description provided for @historyRemove.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi dalla cronologia'**
  String get historyRemove;

  /// No description provided for @historyRemoveOne.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi un ascolto'**
  String get historyRemoveOne;

  /// No description provided for @historyRemoveAll.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Rimuovi l’ascolto} other{Rimuovi tutti e {count} gli ascolti}}'**
  String historyRemoveAll(int count);

  /// No description provided for @historyRemoveNote.
  ///
  /// In it, this message translates to:
  /// **'Esce anche dalle statistiche'**
  String get historyRemoveNote;

  /// No description provided for @historyRemoveAllNote.
  ///
  /// In it, this message translates to:
  /// **'Escono anche dalle statistiche'**
  String get historyRemoveAllNote;

  /// No description provided for @historyRemoved.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Ascolto rimosso dalla cronologia} other{{count} ascolti rimossi dalla cronologia}}'**
  String historyRemoved(int count);

  /// No description provided for @historyActionFailed.
  ///
  /// In it, this message translates to:
  /// **'Operazione non riuscita. Riprova.'**
  String get historyActionFailed;

  /// No description provided for @historyUndoGone.
  ///
  /// In it, this message translates to:
  /// **'Il brano non c’è più: l’ascolto non è tornato nella cronologia.'**
  String get historyUndoGone;

  /// No description provided for @logAreaAll.
  ///
  /// In it, this message translates to:
  /// **'Tutto'**
  String get logAreaAll;

  /// No description provided for @logAreaSongs.
  ///
  /// In it, this message translates to:
  /// **'Brani'**
  String get logAreaSongs;

  /// No description provided for @logAreaOnline.
  ///
  /// In it, this message translates to:
  /// **'Online'**
  String get logAreaOnline;

  /// No description provided for @logAreaSystem.
  ///
  /// In it, this message translates to:
  /// **'Sistema'**
  String get logAreaSystem;

  /// No description provided for @logAttention.
  ///
  /// In it, this message translates to:
  /// **'Da guardare'**
  String get logAttention;

  /// No description provided for @logLead.
  ///
  /// In it, this message translates to:
  /// **'Cosa ha fatto l’app, negli ultimi 30 giorni.'**
  String get logLead;

  /// No description provided for @logUnknownTitle.
  ///
  /// In it, this message translates to:
  /// **'Attività sconosciuta'**
  String get logUnknownTitle;

  /// No description provided for @logUnknownSub.
  ///
  /// In it, this message translates to:
  /// **'scritta da una versione più nuova dell’app'**
  String get logUnknownSub;

  /// No description provided for @logNoCause.
  ///
  /// In it, this message translates to:
  /// **'Non è stata registrata la causa: la voce è di una versione vecchia dell’app.'**
  String get logNoCause;

  /// No description provided for @logNoCauseShort.
  ///
  /// In it, this message translates to:
  /// **'causa non registrata'**
  String get logNoCauseShort;

  /// No description provided for @logStateDone.
  ///
  /// In it, this message translates to:
  /// **'Fatto'**
  String get logStateDone;

  /// No description provided for @logStateFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riuscito'**
  String get logStateFailed;

  /// No description provided for @logStateStopped.
  ///
  /// In it, this message translates to:
  /// **'Fermato'**
  String get logStateStopped;

  /// No description provided for @logStateWarning.
  ///
  /// In it, this message translates to:
  /// **'Con avviso'**
  String get logStateWarning;

  /// No description provided for @logStateRunning.
  ///
  /// In it, this message translates to:
  /// **'In corso'**
  String get logStateRunning;

  /// No description provided for @logEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Qui compaiono scansioni, download, aggiornamenti, backup e correzioni, per 30 giorni.'**
  String get logEmptyHelp;

  /// No description provided for @logLoadingMore.
  ///
  /// In it, this message translates to:
  /// **'Carico altre voci…'**
  String get logLoadingMore;

  /// No description provided for @logReadFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a leggere il Registro'**
  String get logReadFailed;

  /// No description provided for @logReadFailedHelp.
  ///
  /// In it, this message translates to:
  /// **'Il database non risponde. Il problema è stato annotato nel File di diagnostica.'**
  String get logReadFailedHelp;

  /// No description provided for @logAreaEmpty.
  ///
  /// In it, this message translates to:
  /// **'Niente in «{area}»'**
  String logAreaEmpty(String area);

  /// No description provided for @logAreaEmptyHelp.
  ///
  /// In it, this message translates to:
  /// **'Negli ultimi 30 giorni non c’è nessuna voce di questo tipo.'**
  String get logAreaEmptyHelp;

  /// No description provided for @logShowAll.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutto'**
  String get logShowAll;

  /// No description provided for @logImportsRunning.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 importazione da finire, apri Attività} other{{count} importazioni da finire, apri Attività}}'**
  String logImportsRunning(int count);

  /// No description provided for @logCauseTitle.
  ///
  /// In it, this message translates to:
  /// **'Cosa è successo'**
  String get logCauseTitle;

  /// No description provided for @logRetrying.
  ///
  /// In it, this message translates to:
  /// **'Riprovo…'**
  String get logRetrying;

  /// No description provided for @logRetryFailed.
  ///
  /// In it, this message translates to:
  /// **'Non sono riuscito a rimettere il download in coda. Riprova tra poco.'**
  String get logRetryFailed;

  /// No description provided for @logRetryOld.
  ///
  /// In it, this message translates to:
  /// **'La voce è di una versione vecchia: cerca di nuovo il brano.'**
  String get logRetryOld;

  /// No description provided for @logRetryNoYoutube.
  ///
  /// In it, this message translates to:
  /// **'Questa versione non scarica da YouTube.'**
  String get logRetryNoYoutube;

  /// No description provided for @logRetryDone.
  ///
  /// In it, this message translates to:
  /// **'Hai già riprovato: guarda la voce più recente.'**
  String get logRetryDone;

  /// No description provided for @logRetryBusy.
  ///
  /// In it, this message translates to:
  /// **'Già in corso'**
  String get logRetryBusy;

  /// No description provided for @logRetryAlready.
  ///
  /// In it, this message translates to:
  /// **'Il brano è già sul dispositivo.'**
  String get logRetryAlready;

  /// No description provided for @logSearchSong.
  ///
  /// In it, this message translates to:
  /// **'Cerca il brano'**
  String get logSearchSong;

  /// No description provided for @logResultTitle.
  ///
  /// In it, this message translates to:
  /// **'Esito'**
  String get logResultTitle;

  /// No description provided for @logSoResult.
  ///
  /// In it, this message translates to:
  /// **'{confirmed, plural, one{1 confermato} other{{confirmed} confermati}}, {review} da rivedere'**
  String logSoResult(int confirmed, int review);

  /// No description provided for @logSoToReview.
  ///
  /// In it, this message translates to:
  /// **'Da rivedere'**
  String get logSoToReview;

  /// No description provided for @logSoGone.
  ///
  /// In it, this message translates to:
  /// **'L’elenco non c’è più: il Registro tiene solo il riepilogo.'**
  String get logSoGone;

  /// No description provided for @logGiroAdded.
  ///
  /// In it, this message translates to:
  /// **'Cosa ha aggiunto'**
  String get logGiroAdded;

  /// No description provided for @logSummaryAttention.
  ///
  /// In it, this message translates to:
  /// **'{count} da guardare'**
  String logSummaryAttention(int count);

  /// No description provided for @logSummaryOk.
  ///
  /// In it, this message translates to:
  /// **'Tutto a posto'**
  String get logSummaryOk;

  /// No description provided for @logRetryGone.
  ///
  /// In it, this message translates to:
  /// **'L’episodio non c’è più: segui di nuovo il podcast e riprova.'**
  String get logRetryGone;

  /// No description provided for @activityDownloadRetrySoon.
  ///
  /// In it, this message translates to:
  /// **'Download, {title}, nuovo tentativo a breve ({attempt}/{max})'**
  String activityDownloadRetrySoon(String title, int attempt, int max);

  /// No description provided for @spectrumAnalyzing.
  ///
  /// In it, this message translates to:
  /// **'Analisi in corso'**
  String get spectrumAnalyzing;

  /// No description provided for @markSaving.
  ///
  /// In it, this message translates to:
  /// **'Salvataggio in corso'**
  String get markSaving;

  /// No description provided for @markSaved.
  ///
  /// In it, this message translates to:
  /// **'In Libreria, tocca per rimuovere'**
  String get markSaved;

  /// No description provided for @markOnDevice.
  ///
  /// In it, this message translates to:
  /// **'In Libreria e sul dispositivo, tocca per rimuovere'**
  String get markOnDevice;

  /// No description provided for @markUserFile.
  ///
  /// In it, this message translates to:
  /// **'In Libreria e sul dispositivo'**
  String get markUserFile;

  /// No description provided for @markError.
  ///
  /// In it, this message translates to:
  /// **'Salvataggio non riuscito, tocca per riprovare'**
  String get markError;

  /// No description provided for @markAddRest.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Aggiungi 1 brano mancante alla libreria} other{Aggiungi i {count} brani mancanti alla libreria}}'**
  String markAddRest(int count);

  /// No description provided for @markRemoveFileTitle.
  ///
  /// In it, this message translates to:
  /// **'Rimuovere anche il file?'**
  String get markRemoveFileTitle;

  /// No description provided for @markRemoveFileBody.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Il brano è sul dispositivo. Se lo rimuovi dalla libreria, il file scaricato viene eliminato.} other{{count} brani sono sul dispositivo. Se li rimuovi dalla libreria, i file scaricati vengono eliminati.}}'**
  String markRemoveFileBody(int count);

  /// No description provided for @markFileKept.
  ///
  /// In it, this message translates to:
  /// **'Il file non è stato rimosso: è in riproduzione o è cambiato'**
  String get markFileKept;

  /// No description provided for @markWaitingStop.
  ///
  /// In it, this message translates to:
  /// **'Cerco le canzoni, {percent} %: tocca per fermare'**
  String markWaitingStop(int percent);

  /// No description provided for @markNotFound.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano non trovato} other{{count} brani non trovati}}'**
  String markNotFound(int count);

  /// No description provided for @isFavoriteLabel.
  ///
  /// In it, this message translates to:
  /// **'nei preferiti'**
  String get isFavoriteLabel;

  /// No description provided for @panelEpisode.
  ///
  /// In it, this message translates to:
  /// **'Episodio'**
  String get panelEpisode;

  /// No description provided for @panelChapters.
  ///
  /// In it, this message translates to:
  /// **'Capitoli'**
  String get panelChapters;

  /// No description provided for @panelOtherEpisodes.
  ///
  /// In it, this message translates to:
  /// **'Altri episodi'**
  String get panelOtherEpisodes;

  /// No description provided for @skipBack15.
  ///
  /// In it, this message translates to:
  /// **'Indietro di 15 secondi'**
  String get skipBack15;

  /// No description provided for @skipAhead30.
  ///
  /// In it, this message translates to:
  /// **'Avanti di 30 secondi'**
  String get skipAhead30;

  /// No description provided for @chapterOf.
  ///
  /// In it, this message translates to:
  /// **'{n} di {total}'**
  String chapterOf(int n, int total);

  /// No description provided for @chapterNumber.
  ///
  /// In it, this message translates to:
  /// **'Capitolo {n}'**
  String chapterNumber(int n);

  /// No description provided for @chapterPlaying.
  ///
  /// In it, this message translates to:
  /// **'In ascolto, restano {time}'**
  String chapterPlaying(String time);

  /// No description provided for @episodeNoDescription.
  ///
  /// In it, this message translates to:
  /// **'Nessuna descrizione'**
  String get episodeNoDescription;

  /// No description provided for @episodeNoDescriptionHint.
  ///
  /// In it, this message translates to:
  /// **'Il podcast non ne ha scritta una per questo episodio.'**
  String get episodeNoDescriptionHint;

  /// No description provided for @episodeWebPage.
  ///
  /// In it, this message translates to:
  /// **'Pagina dell’episodio'**
  String get episodeWebPage;

  /// No description provided for @goToPodcast.
  ///
  /// In it, this message translates to:
  /// **'Vai al podcast'**
  String get goToPodcast;

  /// No description provided for @episodeNext.
  ///
  /// In it, this message translates to:
  /// **'Il prossimo'**
  String get episodeNext;

  /// No description provided for @episodeStreaming.
  ///
  /// In it, this message translates to:
  /// **'in streaming'**
  String get episodeStreaming;

  /// No description provided for @episodeJumped.
  ///
  /// In it, this message translates to:
  /// **'Spostato a {time}'**
  String episodeJumped(String time);

  /// No description provided for @shortcutSkipBack.
  ///
  /// In it, this message translates to:
  /// **'Indietro di 15 secondi (episodi)'**
  String get shortcutSkipBack;

  /// No description provided for @shortcutSkipAhead.
  ///
  /// In it, this message translates to:
  /// **'Avanti di 30 secondi (episodi)'**
  String get shortcutSkipAhead;

  /// No description provided for @radioOnAirNow.
  ///
  /// In it, this message translates to:
  /// **'In onda ora'**
  String get radioOnAirNow;

  /// No description provided for @radioSongOnAir.
  ///
  /// In it, this message translates to:
  /// **'Brano in onda'**
  String get radioSongOnAir;

  /// No description provided for @radioNoSong.
  ///
  /// In it, this message translates to:
  /// **'La radio non dice cosa sta suonando.'**
  String get radioNoSong;

  /// No description provided for @radioWait.
  ///
  /// In it, this message translates to:
  /// **'Un momento'**
  String get radioWait;

  /// No description provided for @radioWaitHint.
  ///
  /// In it, this message translates to:
  /// **'Appena arriva il suono vedrai qui il brano.'**
  String get radioWaitHint;

  /// No description provided for @radioConnecting.
  ///
  /// In it, this message translates to:
  /// **'Mi collego…'**
  String get radioConnecting;

  /// No description provided for @radioLost.
  ///
  /// In it, this message translates to:
  /// **'Connessione persa'**
  String get radioLost;

  /// No description provided for @radioRetryIn.
  ///
  /// In it, this message translates to:
  /// **'{seconds, plural, one{La radio si è fermata. Riprovo fra 1 secondo.} other{La radio si è fermata. Riprovo fra {seconds} secondi.}}'**
  String radioRetryIn(int seconds);

  /// No description provided for @radioLiveOn.
  ///
  /// In it, this message translates to:
  /// **'{name}, in diretta'**
  String radioLiveOn(String name);

  /// No description provided for @panelAired.
  ///
  /// In it, this message translates to:
  /// **'Appena passati'**
  String get panelAired;

  /// No description provided for @panelSimilar.
  ///
  /// In it, this message translates to:
  /// **'Simili'**
  String get panelSimilar;

  /// No description provided for @radioSimilarTitle.
  ///
  /// In it, this message translates to:
  /// **'Radio simili'**
  String get radioSimilarTitle;

  /// No description provided for @radioSimilarWhy.
  ///
  /// In it, this message translates to:
  /// **'Stesso genere ({genre}) e stessa zona ({country}).'**
  String radioSimilarWhy(String genre, String country);

  /// No description provided for @radioSimilarNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuna radio simile'**
  String get radioSimilarNone;

  /// No description provided for @radioAiredNone.
  ///
  /// In it, this message translates to:
  /// **'Ancora nessun brano'**
  String get radioAiredNone;

  /// No description provided for @radioAiredNote.
  ///
  /// In it, this message translates to:
  /// **'Solo quello che è andato in onda mentre ascoltavi. Resta 7 giorni, solo su questo dispositivo.'**
  String get radioAiredNote;

  /// No description provided for @radioAiredOff.
  ///
  /// In it, this message translates to:
  /// **'La cronologia degli ascolti è spenta: qui non si salva nulla.'**
  String get radioAiredOff;

  /// No description provided for @radioAiredClear.
  ///
  /// In it, this message translates to:
  /// **'Svuota'**
  String get radioAiredClear;

  /// No description provided for @radioAiredClearAsk.
  ///
  /// In it, this message translates to:
  /// **'Svuotare «Appena passati»?'**
  String get radioAiredClearAsk;

  /// No description provided for @radioNow.
  ///
  /// In it, this message translates to:
  /// **'Ora'**
  String get radioNow;

  /// No description provided for @radioListening.
  ///
  /// In it, this message translates to:
  /// **'In ascolto'**
  String get radioListening;

  /// No description provided for @radioPickTitle.
  ///
  /// In it, this message translates to:
  /// **'Quale brano?'**
  String get radioPickTitle;

  /// No description provided for @radioSongAlready.
  ///
  /// In it, this message translates to:
  /// **'È già nella tua libreria'**
  String get radioSongAlready;

  /// No description provided for @radioSearchFailed.
  ///
  /// In it, this message translates to:
  /// **'La ricerca non è riuscita: controlla la connessione.'**
  String get radioSearchFailed;

  /// No description provided for @radioInfo.
  ///
  /// In it, this message translates to:
  /// **'Informazioni sulla radio'**
  String get radioInfo;

  /// No description provided for @genreBigPop.
  ///
  /// In it, this message translates to:
  /// **'Pop'**
  String get genreBigPop;

  /// No description provided for @genreBigHipHop.
  ///
  /// In it, this message translates to:
  /// **'Hip hop'**
  String get genreBigHipHop;

  /// No description provided for @genreBigRock.
  ///
  /// In it, this message translates to:
  /// **'Rock'**
  String get genreBigRock;

  /// No description provided for @genreBigMetal.
  ///
  /// In it, this message translates to:
  /// **'Metal'**
  String get genreBigMetal;

  /// No description provided for @genreBigElectronic.
  ///
  /// In it, this message translates to:
  /// **'Elettronica'**
  String get genreBigElectronic;

  /// No description provided for @genreBigRnb.
  ///
  /// In it, this message translates to:
  /// **'R&B e soul'**
  String get genreBigRnb;

  /// No description provided for @genreBigSongwriters.
  ///
  /// In it, this message translates to:
  /// **'Cantautori'**
  String get genreBigSongwriters;

  /// No description provided for @genreBigItalian.
  ///
  /// In it, this message translates to:
  /// **'Musica italiana'**
  String get genreBigItalian;

  /// No description provided for @genreBigLatin.
  ///
  /// In it, this message translates to:
  /// **'Latina'**
  String get genreBigLatin;

  /// No description provided for @genreBigReggae.
  ///
  /// In it, this message translates to:
  /// **'Reggae'**
  String get genreBigReggae;

  /// No description provided for @genreBigJazz.
  ///
  /// In it, this message translates to:
  /// **'Jazz'**
  String get genreBigJazz;

  /// No description provided for @genreBigBlues.
  ///
  /// In it, this message translates to:
  /// **'Blues'**
  String get genreBigBlues;

  /// No description provided for @genreBigClassical.
  ///
  /// In it, this message translates to:
  /// **'Classica'**
  String get genreBigClassical;

  /// No description provided for @genreBigSoundtrack.
  ///
  /// In it, this message translates to:
  /// **'Colonne sonore'**
  String get genreBigSoundtrack;

  /// No description provided for @genreBigFolk.
  ///
  /// In it, this message translates to:
  /// **'Folk e country'**
  String get genreBigFolk;

  /// No description provided for @genreBigReligious.
  ///
  /// In it, this message translates to:
  /// **'Musica religiosa'**
  String get genreBigReligious;

  /// No description provided for @genreBigKids.
  ///
  /// In it, this message translates to:
  /// **'Bambini'**
  String get genreBigKids;

  /// No description provided for @genreBigOther.
  ///
  /// In it, this message translates to:
  /// **'Altri'**
  String get genreBigOther;

  /// No description provided for @genreStyleItalianRap.
  ///
  /// In it, this message translates to:
  /// **'Rap italiano'**
  String get genreStyleItalianRap;

  /// No description provided for @genreStyleChristmas.
  ///
  /// In it, this message translates to:
  /// **'Natale'**
  String get genreStyleChristmas;

  /// No description provided for @genreRecheck.
  ///
  /// In it, this message translates to:
  /// **'Ricontrolla i generi'**
  String get genreRecheck;

  /// No description provided for @genreRecheckHelp.
  ///
  /// In it, this message translates to:
  /// **'Chiede di nuovo a MusicBrainz e Discogs per tutti i brani; le tue scelte restano.'**
  String get genreRecheckHelp;

  /// No description provided for @genreWaitOff.
  ///
  /// In it, this message translates to:
  /// **'Il completamento automatico è spento'**
  String get genreWaitOff;

  /// No description provided for @genreWaitOffline.
  ///
  /// In it, this message translates to:
  /// **'Nessuna rete'**
  String get genreWaitOffline;

  /// No description provided for @genreWaitIdle.
  ///
  /// In it, this message translates to:
  /// **'Aspetto che tu lasci stare l’app per un momento'**
  String get genreWaitIdle;

  /// No description provided for @genreWaitOtherFirst.
  ///
  /// In it, this message translates to:
  /// **'Prima completo gli altri dati'**
  String get genreWaitOtherFirst;

  /// No description provided for @genreWaitResting.
  ///
  /// In it, this message translates to:
  /// **'Una fonte si sta riposando, riprovo tra qualche minuto'**
  String get genreWaitResting;

  /// No description provided for @genreSourcesTitle.
  ///
  /// In it, this message translates to:
  /// **'Fonti dei generi'**
  String get genreSourcesTitle;

  /// No description provided for @discogsKeyTitle.
  ///
  /// In it, this message translates to:
  /// **'Chiave Discogs, facoltativa'**
  String get discogsKeyTitle;

  /// No description provided for @discogsKeyWhat.
  ///
  /// In it, this message translates to:
  /// **'Con la chiave gli stili sono più precisi, album per album, e tornano le curiosità sugli album. Senza, l’app usa MusicBrainz e Apple.'**
  String get discogsKeyWhat;

  /// No description provided for @discogsKeyWhere.
  ///
  /// In it, this message translates to:
  /// **'La chiave è gratuita: crea un account su discogs.com, apri Impostazioni, Sviluppatori e genera un token.'**
  String get discogsKeyWhere;

  /// No description provided for @discogsOpenPage.
  ///
  /// In it, this message translates to:
  /// **'Apri la pagina di Discogs'**
  String get discogsOpenPage;

  /// No description provided for @discogsKeyHint.
  ///
  /// In it, this message translates to:
  /// **'Incolla qui la chiave'**
  String get discogsKeyHint;

  /// No description provided for @discogsKeyTest.
  ///
  /// In it, this message translates to:
  /// **'Prova la chiave'**
  String get discogsKeyTest;

  /// No description provided for @discogsKeyWorks.
  ///
  /// In it, this message translates to:
  /// **'La chiave funziona.'**
  String get discogsKeyWorks;

  /// No description provided for @discogsKeyRefused.
  ///
  /// In it, this message translates to:
  /// **'Discogs ha rifiutato la chiave. Controlla di averla copiata tutta.'**
  String get discogsKeyRefused;

  /// No description provided for @discogsKeyUnreachable.
  ///
  /// In it, this message translates to:
  /// **'Ora non si riesce a controllare la chiave. Riprova più tardi.'**
  String get discogsKeyUnreachable;

  /// No description provided for @discogsRowOff.
  ///
  /// In it, this message translates to:
  /// **'MusicBrainz e Apple'**
  String get discogsRowOff;

  /// No description provided for @discogsRowOn.
  ///
  /// In it, this message translates to:
  /// **'Con la chiave Discogs'**
  String get discogsRowOn;

  /// No description provided for @discogsOpenFailed.
  ///
  /// In it, this message translates to:
  /// **'Non si riesce ad aprire il browser. Vai su discogs.com.'**
  String get discogsOpenFailed;

  /// No description provided for @settingsKwO24.
  ///
  /// In it, this message translates to:
  /// **'discogs chiave token generi stili musicbrainz'**
  String get settingsKwO24;

  /// No description provided for @enrichPartGenres.
  ///
  /// In it, this message translates to:
  /// **'Generi'**
  String get enrichPartGenres;

  /// No description provided for @genresSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca nei generi'**
  String get genresSearchHint;

  /// No description provided for @genreShareOfLibrary.
  ///
  /// In it, this message translates to:
  /// **'{tracks}, {percent}% della Libreria'**
  String genreShareOfLibrary(String tracks, int percent);

  /// No description provided for @genreStylesTitle.
  ///
  /// In it, this message translates to:
  /// **'Stili'**
  String get genreStylesTitle;

  /// No description provided for @genreStylesCount.
  ///
  /// In it, this message translates to:
  /// **'Stili, {count}'**
  String genreStylesCount(int count);

  /// No description provided for @genreStyleClear.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi il filtro {style}'**
  String genreStyleClear(String style);

  /// No description provided for @genreStylesShowAll.
  ///
  /// In it, this message translates to:
  /// **'Mostra tutti gli stili'**
  String get genreStylesShowAll;

  /// No description provided for @genreStyleRest.
  ///
  /// In it, this message translates to:
  /// **'Altro'**
  String get genreStyleRest;

  /// No description provided for @genreStyleBar.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{{name}, 1 brano su {total}} other{{name}, {count} brani su {total}}}'**
  String genreStyleBar(String name, int count, int total);

  /// No description provided for @genreNone.
  ///
  /// In it, this message translates to:
  /// **'Senza genere'**
  String get genreNone;

  /// No description provided for @genreNoneHelp.
  ///
  /// In it, this message translates to:
  /// **'Nessuna fonte li ha riconosciuti: tocca i tre puntini di un brano per dargli un genere.'**
  String get genreNoneHelp;

  /// No description provided for @genreProgress.
  ///
  /// In it, this message translates to:
  /// **'Sto cercando generi più precisi, {done} di {total}'**
  String genreProgress(int done, int total);

  /// No description provided for @genreProgressHelp.
  ///
  /// In it, this message translates to:
  /// **'Puoi continuare ad ascoltare, l’elenco si aggiorna da solo.'**
  String get genreProgressHelp;

  /// No description provided for @genreMergeGenre.
  ///
  /// In it, this message translates to:
  /// **'Unisci a un altro genere'**
  String get genreMergeGenre;

  /// No description provided for @genreMergeStyle.
  ///
  /// In it, this message translates to:
  /// **'Unisci a un altro stile'**
  String get genreMergeStyle;

  /// No description provided for @genreMergeTitle.
  ///
  /// In it, this message translates to:
  /// **'Unisci {name} a'**
  String genreMergeTitle(String name);

  /// No description provided for @genreMergeNote.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Il brano passa in {to}, anche quelli che arriveranno. I file non cambiano.} other{I {count} brani passano in {to}, anche quelli che arriveranno. I file non cambiano.}}'**
  String genreMergeNote(int count, String to);

  /// No description provided for @genreMergeAction.
  ///
  /// In it, this message translates to:
  /// **'Unisci'**
  String get genreMergeAction;

  /// No description provided for @genreMerged.
  ///
  /// In it, this message translates to:
  /// **'{from} unito a {to}'**
  String genreMerged(String from, String to);

  /// No description provided for @genreSeparate.
  ///
  /// In it, this message translates to:
  /// **'Separa {name}'**
  String genreSeparate(String name);

  /// No description provided for @genreRenamed.
  ///
  /// In it, this message translates to:
  /// **'Nome cambiato'**
  String get genreRenamed;

  /// No description provided for @genreOriginalName.
  ///
  /// In it, this message translates to:
  /// **'Torna al nome originale'**
  String get genreOriginalName;

  /// No description provided for @genreStyleGroup.
  ///
  /// In it, this message translates to:
  /// **'Stile {name}'**
  String genreStyleGroup(String name);

  /// No description provided for @genreSheetTitle.
  ///
  /// In it, this message translates to:
  /// **'Genere di «{title}»'**
  String genreSheetTitle(String title);

  /// No description provided for @genreSheetMany.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{Genere di 1 brano} other{Genere di {count} brani}}'**
  String genreSheetMany(int count);

  /// No description provided for @genreSheetNote.
  ///
  /// In it, this message translates to:
  /// **'Il file non cambia, la scelta vale nell’app e resta anche dopo le ricerche.'**
  String get genreSheetNote;

  /// No description provided for @genreSheetStyle.
  ///
  /// In it, this message translates to:
  /// **'Stile in {genre}'**
  String genreSheetStyle(String genre);

  /// No description provided for @genreStyleNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuno'**
  String get genreStyleNone;

  /// No description provided for @genreStyleNew.
  ///
  /// In it, this message translates to:
  /// **'Nuovo stile'**
  String get genreStyleNew;

  /// No description provided for @genreAuto.
  ///
  /// In it, this message translates to:
  /// **'Torna alla scelta automatica'**
  String get genreAuto;

  /// No description provided for @discogsKeyKept.
  ///
  /// In it, this message translates to:
  /// **'La chiave salvata resta e funziona.'**
  String get discogsKeyKept;

  /// No description provided for @genreStylePopItalian.
  ///
  /// In it, this message translates to:
  /// **'Pop italiano'**
  String get genreStylePopItalian;

  /// No description provided for @genreStyleFrenchRap.
  ///
  /// In it, this message translates to:
  /// **'Rap francese'**
  String get genreStyleFrenchRap;

  /// No description provided for @genreStyleItalianRock.
  ///
  /// In it, this message translates to:
  /// **'Rock italiano'**
  String get genreStyleItalianRock;

  /// No description provided for @genreStyleBaroque.
  ///
  /// In it, this message translates to:
  /// **'Barocca'**
  String get genreStyleBaroque;

  /// No description provided for @genreStyleRomantic.
  ///
  /// In it, this message translates to:
  /// **'Romantica'**
  String get genreStyleRomantic;

  /// No description provided for @genreStyleOpera.
  ///
  /// In it, this message translates to:
  /// **'Opera'**
  String get genreStyleOpera;

  /// No description provided for @genreStyleContemporaryClassical.
  ///
  /// In it, this message translates to:
  /// **'Classica contemporanea'**
  String get genreStyleContemporaryClassical;

  /// No description provided for @genreStyleClassicalPiano.
  ///
  /// In it, this message translates to:
  /// **'Piano classico'**
  String get genreStyleClassicalPiano;

  /// No description provided for @genreStyleChoral.
  ///
  /// In it, this message translates to:
  /// **'Corale'**
  String get genreStyleChoral;

  /// No description provided for @genreStyleGames.
  ///
  /// In it, this message translates to:
  /// **'Musica per videogiochi'**
  String get genreStyleGames;

  /// No description provided for @genreStyleCeltic.
  ///
  /// In it, this message translates to:
  /// **'Celtica'**
  String get genreStyleCeltic;

  /// No description provided for @genreStyleLiturgical.
  ///
  /// In it, this message translates to:
  /// **'Liturgica'**
  String get genreStyleLiturgical;

  /// No description provided for @genreStyleLullabies.
  ///
  /// In it, this message translates to:
  /// **'Ninne nanne'**
  String get genreStyleLullabies;

  /// No description provided for @genreStyleNeapolitan.
  ///
  /// In it, this message translates to:
  /// **'Canzone napoletana'**
  String get genreStyleNeapolitan;

  /// No description provided for @genreStyleItalianFolk.
  ///
  /// In it, this message translates to:
  /// **'Musica popolare italiana'**
  String get genreStyleItalianFolk;

  /// No description provided for @genreStyleItalianLight.
  ///
  /// In it, this message translates to:
  /// **'Musica leggera'**
  String get genreStyleItalianLight;

  /// No description provided for @genreRenameTaken.
  ///
  /// In it, this message translates to:
  /// **'«{name}» esiste già. Per metterli insieme usa «Unisci».'**
  String genreRenameTaken(String name);

  /// No description provided for @importHaveFile.
  ///
  /// In it, this message translates to:
  /// **'Hai già il file?'**
  String get importHaveFile;

  /// No description provided for @importFormats.
  ///
  /// In it, this message translates to:
  /// **'CSV di Exportify, TuneMyMusic, Soundiiz o Last.fm, playlist M3U, M3U8 o XSPF, oppure lo ZIP con tutte le playlist.'**
  String get importFormats;

  /// No description provided for @importReading.
  ///
  /// In it, this message translates to:
  /// **'Leggo il file…'**
  String get importReading;

  /// No description provided for @importFromSpotify.
  ///
  /// In it, this message translates to:
  /// **'Da Spotify, con Exportify'**
  String get importFromSpotify;

  /// No description provided for @csvImportStep1.
  ///
  /// In it, this message translates to:
  /// **'Apri exportify.net: è gratis e non serve nessuna app.'**
  String get csvImportStep1;

  /// No description provided for @csvImportStepExport.
  ///
  /// In it, this message translates to:
  /// **'Tocca «Export» accanto alla playlist, oppure «Export All» per averle tutte in uno ZIP.'**
  String get csvImportStepExport;

  /// No description provided for @exportM3u8Hint.
  ///
  /// In it, this message translates to:
  /// **'Per aprirla in altri lettori musicali'**
  String get exportM3u8Hint;

  /// No description provided for @exportCsvHint.
  ///
  /// In it, this message translates to:
  /// **'Come Exportify, per portarla su altri servizi'**
  String get exportCsvHint;

  /// No description provided for @exportJsonHint.
  ///
  /// In it, this message translates to:
  /// **'Formato FreeKmusic: titolo, artista, durata e posizione di ogni brano'**
  String get exportJsonHint;

  /// No description provided for @exportAllHint.
  ///
  /// In it, this message translates to:
  /// **'Un file per playlist, preferiti compresi, tutti in uno ZIP'**
  String get exportAllHint;

  /// No description provided for @releasesToListen.
  ///
  /// In it, this message translates to:
  /// **'Da ascoltare'**
  String get releasesToListen;

  /// No description provided for @releasesSeen.
  ///
  /// In it, this message translates to:
  /// **'Già viste'**
  String get releasesSeen;

  /// No description provided for @releaseFoundToday.
  ///
  /// In it, this message translates to:
  /// **'trovata oggi'**
  String get releaseFoundToday;

  /// No description provided for @releaseFoundYesterday.
  ///
  /// In it, this message translates to:
  /// **'trovata ieri'**
  String get releaseFoundYesterday;

  /// No description provided for @releaseFoundDaysAgo.
  ///
  /// In it, this message translates to:
  /// **'trovata {count} giorni fa'**
  String releaseFoundDaysAgo(int count);

  /// No description provided for @releaseFoundOn.
  ///
  /// In it, this message translates to:
  /// **'trovata: {date}'**
  String releaseFoundOn(String date);

  /// No description provided for @homeResumeQueueLower.
  ///
  /// In it, this message translates to:
  /// **'brano {n} di {m}'**
  String homeResumeQueueLower(int n, int m);

  /// No description provided for @syncSortArtistTracks.
  ///
  /// In it, this message translates to:
  /// **'Brani di un artista'**
  String get syncSortArtistTracks;

  /// No description provided for @daylistChangesAt.
  ///
  /// In it, this message translates to:
  /// **'cambia alle {time}'**
  String daylistChangesAt(String time);

  /// No description provided for @daylistSlotOffTitle.
  ///
  /// In it, this message translates to:
  /// **'La fascia «{slot}» è spenta'**
  String daylistSlotOffTitle(String slot);

  /// No description provided for @daylistSlotOffHelp.
  ///
  /// In it, this message translates to:
  /// **'Accendila nelle impostazioni della daylist.'**
  String get daylistSlotOffHelp;

  /// No description provided for @daylistFewTitle.
  ///
  /// In it, this message translates to:
  /// **'Pochi brani per «{slot}»'**
  String daylistFewTitle(String slot);

  /// No description provided for @daylistFewHelp.
  ///
  /// In it, this message translates to:
  /// **'Nella libreria ce ne sono meno di {count} adatti. Cambia i generi o i filtri di questa fascia.'**
  String daylistFewHelp(int count);

  /// No description provided for @devicesReady.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 dispositivo pronto} other{{count} dispositivi pronti}}'**
  String devicesReady(int count);

  /// No description provided for @devicesOffline.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 non raggiungibile} other{{count} non raggiungibili}}'**
  String devicesOffline(int count);

  /// No description provided for @devicesStatusBoth.
  ///
  /// In it, this message translates to:
  /// **'{ready}, {offline}'**
  String devicesStatusBoth(String ready, String offline);

  /// No description provided for @deviceOn.
  ///
  /// In it, this message translates to:
  /// **'Acceso'**
  String get deviceOn;

  /// No description provided for @deviceOnPaused.
  ///
  /// In it, this message translates to:
  /// **'Acceso, in pausa'**
  String get deviceOnPaused;

  /// No description provided for @devicePlayingNow.
  ///
  /// In it, this message translates to:
  /// **'Sta suonando «{title}»'**
  String devicePlayingNow(String title);

  /// No description provided for @deviceNoAnswer.
  ///
  /// In it, this message translates to:
  /// **'Acceso, non risponde'**
  String get deviceNoAnswer;

  /// No description provided for @deviceOfflineHint.
  ///
  /// In it, this message translates to:
  /// **'Accendilo o portalo sulla stessa rete Wi-Fi.'**
  String get deviceOfflineHint;

  /// No description provided for @devicesNotPaired.
  ///
  /// In it, this message translates to:
  /// **'Vicini, non associati'**
  String get devicesNotPaired;

  /// No description provided for @devicesContinueThere.
  ///
  /// In it, this message translates to:
  /// **'Continua là'**
  String get devicesContinueThere;

  /// No description provided for @devicesNameAt.
  ///
  /// In it, this message translates to:
  /// **'{name}, {address}'**
  String devicesNameAt(String name, String address);

  /// No description provided for @devicesSendTo.
  ///
  /// In it, this message translates to:
  /// **'Invia a {name}'**
  String devicesSendTo(String name);

  /// No description provided for @devicesSyncWith.
  ///
  /// In it, this message translates to:
  /// **'Sincronizza con {name}'**
  String devicesSyncWith(String name);

  /// No description provided for @devicesJamWith.
  ///
  /// In it, this message translates to:
  /// **'Avvia una Jam con {name}'**
  String devicesJamWith(String name);

  /// No description provided for @devicesPairWith.
  ///
  /// In it, this message translates to:
  /// **'Associa {name}'**
  String devicesPairWith(String name);

  /// No description provided for @devicesInviteJam.
  ///
  /// In it, this message translates to:
  /// **'Invita chi è vicino nella Jam'**
  String get devicesInviteJam;

  /// No description provided for @devicesEnterJam.
  ///
  /// In it, this message translates to:
  /// **'Entra in una Jam con un codice'**
  String get devicesEnterJam;

  /// No description provided for @shareConnecting.
  ///
  /// In it, this message translates to:
  /// **'Mi collego…'**
  String get shareConnecting;

  /// No description provided for @shareConnectingTo.
  ///
  /// In it, this message translates to:
  /// **'Collegamento a {host} in corso.'**
  String shareConnectingTo(String host);

  /// No description provided for @shareSaving.
  ///
  /// In it, this message translates to:
  /// **'Salvo i brani…'**
  String get shareSaving;

  /// No description provided for @syncHeadFrom.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano uscirà da «{name}» su questo dispositivo} other{{count} brani usciranno da «{name}» su questo dispositivo}}'**
  String syncHeadFrom(int count, String name);

  /// No description provided for @syncHeadMany.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano uscirà dalle playlist di questo dispositivo} other{{count} brani usciranno dalle playlist di questo dispositivo}}'**
  String syncHeadMany(int count);

  /// No description provided for @syncRemovedList.
  ///
  /// In it, this message translates to:
  /// **'{removed}: {names}'**
  String syncRemovedList(String removed, String names);

  /// No description provided for @syncNamedTrack.
  ///
  /// In it, this message translates to:
  /// **'{title}, {artist}'**
  String syncNamedTrack(String title, String artist);

  /// No description provided for @jamPlayingOn.
  ///
  /// In it, this message translates to:
  /// **'La Jam suona su {name}'**
  String jamPlayingOn(String name);

  /// No description provided for @jamVolume.
  ///
  /// In it, this message translates to:
  /// **'Volume'**
  String get jamVolume;

  /// No description provided for @jamVolumeOf.
  ///
  /// In it, this message translates to:
  /// **'Volume di {name}'**
  String jamVolumeOf(String name);

  /// No description provided for @jamDelayTitle.
  ///
  /// In it, this message translates to:
  /// **'Ritardo audio'**
  String get jamDelayTitle;

  /// No description provided for @jamDelayMs.
  ///
  /// In it, this message translates to:
  /// **'{ms} ms'**
  String jamDelayMs(int ms);

  /// No description provided for @jamDelayLess.
  ///
  /// In it, this message translates to:
  /// **'Riduci il ritardo audio'**
  String get jamDelayLess;

  /// No description provided for @jamDelayMore.
  ///
  /// In it, this message translates to:
  /// **'Aumenta il ritardo audio'**
  String get jamDelayMore;

  /// No description provided for @jamDelayHelp.
  ///
  /// In it, this message translates to:
  /// **'Se senti un’eco fra i dispositivi, cambia il ritardo di questa uscita.'**
  String get jamDelayHelp;

  /// No description provided for @devicesSilent.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 non risponde} other{{count} non rispondono}}'**
  String devicesSilent(int count);

  /// No description provided for @syncAskRemoving.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi {count} e chiedi i mancanti'**
  String syncAskRemoving(int count);

  /// No description provided for @syncHeadPlaylists.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 playlist sarà rimossa da questo dispositivo: {names}} other{{count} playlist saranno rimosse da questo dispositivo: {names}}}'**
  String syncHeadPlaylists(int count, String names);

  /// No description provided for @syncAskFailed.
  ///
  /// In it, this message translates to:
  /// **'Sincronizzazione applicata, ma non sono riuscito a chiedere i brani mancanti.'**
  String get syncAskFailed;

  /// No description provided for @syncNotPaired.
  ///
  /// In it, this message translates to:
  /// **'Il dispositivo non è più associato: non è cambiato niente.'**
  String get syncNotPaired;

  /// No description provided for @importDiffSameLength.
  ///
  /// In it, this message translates to:
  /// **'Stessa durata'**
  String get importDiffSameLength;

  /// No description provided for @importDiffMatches.
  ///
  /// In it, this message translates to:
  /// **'Coincide'**
  String get importDiffMatches;

  /// No description provided for @importDiffVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione {name}'**
  String importDiffVersion(String name);

  /// No description provided for @importDiffOtherVersion.
  ///
  /// In it, this message translates to:
  /// **'Versione diversa'**
  String get importDiffOtherVersion;

  /// No description provided for @importDiffLonger.
  ///
  /// In it, this message translates to:
  /// **'{n} s più lungo'**
  String importDiffLonger(int n);

  /// No description provided for @importDiffShorter.
  ///
  /// In it, this message translates to:
  /// **'{n} s più corto'**
  String importDiffShorter(int n);

  /// No description provided for @importWantedLabel.
  ///
  /// In it, this message translates to:
  /// **'Cercavi'**
  String get importWantedLabel;

  /// No description provided for @importDownloadNamed.
  ///
  /// In it, this message translates to:
  /// **'Scarica {title}, {duration}'**
  String importDownloadNamed(String title, String duration);

  /// No description provided for @importManualNamed.
  ///
  /// In it, this message translates to:
  /// **'Cerca a mano {title}'**
  String importManualNamed(String title);

  /// No description provided for @importSkipNamed.
  ///
  /// In it, this message translates to:
  /// **'Salta {title}'**
  String importSkipNamed(String title);

  /// No description provided for @importMoreResults.
  ///
  /// In it, this message translates to:
  /// **'Altri risultati per {title}'**
  String importMoreResults(String title);

  /// No description provided for @importReviewStatus.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano da sistemare} other{{n} brani da sistemare}}'**
  String importReviewStatus(int n);

  /// No description provided for @importReviewChoose.
  ///
  /// In it, this message translates to:
  /// **'{n} da scegliere'**
  String importReviewChoose(int n);

  /// No description provided for @importReviewMissing.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 non trovato} other{{n} non trovati}}'**
  String importReviewMissing(int n);

  /// No description provided for @importReviewErrors.
  ///
  /// In it, this message translates to:
  /// **'{n} con errori'**
  String importReviewErrors(int n);

  /// No description provided for @importPlanStatus.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano scelto} other{{n} brani scelti}}'**
  String importPlanStatus(int n);

  /// No description provided for @importPlanToCheck.
  ///
  /// In it, this message translates to:
  /// **'{n} da controllare'**
  String importPlanToCheck(int n);

  /// No description provided for @importStatusPaused.
  ///
  /// In it, this message translates to:
  /// **'In pausa'**
  String get importStatusPaused;

  /// No description provided for @importStatusReady.
  ///
  /// In it, this message translates to:
  /// **'{ready, plural, one{1 brano su {total} pronto} other{{ready} brani su {total} pronti}}'**
  String importStatusReady(int ready, int total);

  /// No description provided for @importStatusActive.
  ///
  /// In it, this message translates to:
  /// **'{n} in corso'**
  String importStatusActive(int n);

  /// No description provided for @importStatusToFix.
  ///
  /// In it, this message translates to:
  /// **'{n} da sistemare'**
  String importStatusToFix(int n);

  /// No description provided for @importFixSongs.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Sistema 1 brano} other{Sistema {n} brani}}'**
  String importFixSongs(int n);

  /// No description provided for @importCheckedBar.
  ///
  /// In it, this message translates to:
  /// **'Brani controllati'**
  String get importCheckedBar;

  /// No description provided for @csvImportStartFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco ad avviare il download: riprova.'**
  String get csvImportStartFailed;

  /// No description provided for @csvImportSyncFailed.
  ///
  /// In it, this message translates to:
  /// **'Non riesco a controllare le differenze'**
  String get csvImportSyncFailed;

  /// No description provided for @importManualFailed.
  ///
  /// In it, this message translates to:
  /// **'Ricerca non riuscita: riprova.'**
  String get importManualFailed;

  /// No description provided for @exportifySyncSelectAll.
  ///
  /// In it, this message translates to:
  /// **'Seleziona tutte'**
  String get exportifySyncSelectAll;

  /// No description provided for @exportifySyncPickFirst.
  ///
  /// In it, this message translates to:
  /// **'Scegli le playlist'**
  String get exportifySyncPickFirst;

  /// No description provided for @exportifySyncToPickNew.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 playlist nuova da scegliere} other{{n} playlist nuove da scegliere}}'**
  String exportifySyncToPickNew(int n);

  /// No description provided for @exportifySyncToPick.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 playlist da scegliere} other{{n} playlist da scegliere}}'**
  String exportifySyncToPick(int n);

  /// No description provided for @exportifySyncPickedNew.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 playlist scelta su {total} nuove} other{{n} playlist scelte su {total} nuove}}'**
  String exportifySyncPickedNew(int n, int total);

  /// No description provided for @exportifySyncPicked.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 playlist scelta su {total}} other{{n} playlist scelte su {total}}}'**
  String exportifySyncPicked(int n, int total);

  /// No description provided for @exportifySyncUpToDate.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 già aggiornata} other{{n} già aggiornate}}'**
  String exportifySyncUpToDate(int n);

  /// No description provided for @hiddenBack.
  ///
  /// In it, this message translates to:
  /// **'«{title}» è di nuovo in libreria'**
  String hiddenBack(String title);

  /// No description provided for @hiddenStatus.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano nascosto dalla libreria} other{{count} brani nascosti dalla libreria}}'**
  String hiddenStatus(int count);

  /// No description provided for @hiddenRestoreName.
  ///
  /// In it, this message translates to:
  /// **'Ripristina {title}'**
  String hiddenRestoreName(String title);

  /// No description provided for @dupKeeps.
  ///
  /// In it, this message translates to:
  /// **'Si tiene'**
  String get dupKeeps;

  /// No description provided for @dupHides.
  ///
  /// In it, this message translates to:
  /// **'Si nasconde'**
  String get dupHides;

  /// No description provided for @dupKeepThis.
  ///
  /// In it, this message translates to:
  /// **'Tieni questo'**
  String get dupKeepThis;

  /// No description provided for @dupKeepThisName.
  ///
  /// In it, this message translates to:
  /// **'Tieni {name}'**
  String dupKeepThisName(String name);

  /// No description provided for @detailsOf.
  ///
  /// In it, this message translates to:
  /// **'Dettagli di {name}'**
  String detailsOf(String name);

  /// No description provided for @moreActionsFor.
  ///
  /// In it, this message translates to:
  /// **'Altre azioni per {name}'**
  String moreActionsFor(String name);

  /// No description provided for @tagBackupsShortTitle.
  ///
  /// In it, this message translates to:
  /// **'Copie dei file'**
  String get tagBackupsShortTitle;

  /// No description provided for @tagBackupsSummary.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 copia, {size}} other{{count} copie, {size}}}'**
  String tagBackupsSummary(int count, String size);

  /// No description provided for @tagBackupsKept.
  ///
  /// In it, this message translates to:
  /// **'L’originale di ogni file riscritto. Si tengono le ultime {count}, fino a {size}.'**
  String tagBackupsKept(int count, String size);

  /// No description provided for @exportifySyncNewWord.
  ///
  /// In it, this message translates to:
  /// **'Nuova'**
  String get exportifySyncNewWord;

  /// No description provided for @dupNameIn.
  ///
  /// In it, this message translates to:
  /// **'{name} nella cartella {folder}'**
  String dupNameIn(String name, String folder);

  /// No description provided for @duplicatesDeleteKept.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file non toccato: il brano non è più nascosto o la copia tenuta non c’è più.} other{{count} file non toccati: i brani non sono più nascosti o le copie tenute non ci sono più.}}'**
  String duplicatesDeleteKept(int count);

  /// No description provided for @importCardProblem.
  ///
  /// In it, this message translates to:
  /// **'Non riuscito: riprova o cerca a mano'**
  String get importCardProblem;

  /// No description provided for @importDiffOtherTitle.
  ///
  /// In it, this message translates to:
  /// **'Titolo diverso'**
  String get importDiffOtherTitle;

  /// No description provided for @exportifySyncNothing.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{Niente da sincronizzare: 1 già aggiornata} other{Niente da sincronizzare: {n} già aggiornate}}'**
  String exportifySyncNothing(int n);

  /// No description provided for @importStatusToChoose.
  ///
  /// In it, this message translates to:
  /// **'{n} in attesa della tua scelta'**
  String importStatusToChoose(int n);

  /// No description provided for @duplicatesDeleteNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun file da eliminare: la copia tenuta non c’è più o è lo stesso file.'**
  String get duplicatesDeleteNone;

  /// No description provided for @sidebarCollapse.
  ///
  /// In it, this message translates to:
  /// **'Riduci la barra laterale'**
  String get sidebarCollapse;

  /// No description provided for @sidebarExpand.
  ///
  /// In it, this message translates to:
  /// **'Allarga la barra laterale'**
  String get sidebarExpand;

  /// No description provided for @shortcutSidebar.
  ///
  /// In it, this message translates to:
  /// **'Riduci o allarga la barra laterale'**
  String get shortcutSidebar;

  /// No description provided for @shortcutQueue.
  ///
  /// In it, this message translates to:
  /// **'Mostra o nascondi la coda'**
  String get shortcutQueue;

  /// No description provided for @shortcutFullScreen.
  ///
  /// In it, this message translates to:
  /// **'Schermo intero'**
  String get shortcutFullScreen;

  /// No description provided for @activityMeasure.
  ///
  /// In it, this message translates to:
  /// **'Misura {done} di {total}'**
  String activityMeasure(int done, int total);

  /// No description provided for @measureNotificationText.
  ///
  /// In it, this message translates to:
  /// **'Ritmo e intensità'**
  String get measureNotificationText;

  /// No description provided for @measureCardTitle.
  ///
  /// In it, this message translates to:
  /// **'Misura di ritmo e intensità'**
  String get measureCardTitle;

  /// No description provided for @measureCount.
  ///
  /// In it, this message translates to:
  /// **'{done} di {total}'**
  String measureCount(int done, int total);

  /// No description provided for @measureProgressLabel.
  ///
  /// In it, this message translates to:
  /// **'Brani misurati'**
  String get measureProgressLabel;

  /// No description provided for @measureNow.
  ///
  /// In it, this message translates to:
  /// **'Misura ora'**
  String get measureNow;

  /// No description provided for @measureRunning.
  ///
  /// In it, this message translates to:
  /// **'Misura in corso.'**
  String get measureRunning;

  /// No description provided for @measurePaused.
  ///
  /// In it, this message translates to:
  /// **'In pausa. Il conto resta.'**
  String get measurePaused;

  /// No description provided for @measureWaiting.
  ///
  /// In it, this message translates to:
  /// **'Parte da sola quando il dispositivo è in carica. Puoi avviarla subito.'**
  String get measureWaiting;

  /// No description provided for @measureDone.
  ///
  /// In it, this message translates to:
  /// **'Tutti i brani misurabili sono misurati.'**
  String get measureDone;

  /// No description provided for @measureEmpty.
  ///
  /// In it, this message translates to:
  /// **'Non ci sono brani da misurare.'**
  String get measureEmpty;

  /// No description provided for @measureImpossible.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 brano non si può misurare} other{{count} brani non si possono misurare}}'**
  String measureImpossible(int count);

  /// No description provided for @measureBadFormat.
  ///
  /// In it, this message translates to:
  /// **'Formato non supportato (Opus, WebM)'**
  String get measureBadFormat;

  /// No description provided for @measureBadFile.
  ///
  /// In it, this message translates to:
  /// **'File non leggibile'**
  String get measureBadFile;

  /// No description provided for @traitIntensity.
  ///
  /// In it, this message translates to:
  /// **'Intensità'**
  String get traitIntensity;

  /// No description provided for @traitVoice.
  ///
  /// In it, this message translates to:
  /// **'Voce'**
  String get traitVoice;

  /// No description provided for @traitLanguage.
  ///
  /// In it, this message translates to:
  /// **'Lingua'**
  String get traitLanguage;

  /// No description provided for @traitLevel.
  ///
  /// In it, this message translates to:
  /// **'{level, select, low{Bassa} medium{Media} other{Alta}}'**
  String traitLevel(String level);

  /// No description provided for @traitSung.
  ///
  /// In it, this message translates to:
  /// **'Cantato'**
  String get traitSung;

  /// No description provided for @traitInstrumental.
  ///
  /// In it, this message translates to:
  /// **'Strumentale'**
  String get traitInstrumental;

  /// No description provided for @traitSource.
  ///
  /// In it, this message translates to:
  /// **'{source, select, manual{a mano} measured{misurato} deezer{Deezer} lyrics{dal testo} other{segnalato}}'**
  String traitSource(String source);

  /// No description provided for @traitValue.
  ///
  /// In it, this message translates to:
  /// **'{value}, {source}'**
  String traitValue(String value, String source);

  /// No description provided for @traitBpm.
  ///
  /// In it, this message translates to:
  /// **'{bpm} BPM'**
  String traitBpm(int bpm);

  /// No description provided for @traitLanguageName.
  ///
  /// In it, this message translates to:
  /// **'{code, select, en{Inglese} it{Italiano} es{Spagnolo} fr{Francese} de{Tedesco} pt{Portoghese} ja{Giapponese} ko{Coreano} zh{Cinese} ru{Russo} ar{Arabo} hi{Hindi} other{{code}}}'**
  String traitLanguageName(String code);

  /// No description provided for @measureIdleWait.
  ///
  /// In it, this message translates to:
  /// **'Parte quando lasci stare il telefono. Puoi avviarla subito.'**
  String get measureIdleWait;

  /// No description provided for @measureIdleWaitDesktop.
  ///
  /// In it, this message translates to:
  /// **'Parte quando non usi il computer. Puoi avviarla subito.'**
  String get measureIdleWaitDesktop;

  /// No description provided for @measureUnreachable.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{1 file non è raggiungibile ora.} other{{count} file non sono raggiungibili ora.}}'**
  String measureUnreachable(int count);

  /// No description provided for @settingsKwO25.
  ///
  /// In it, this message translates to:
  /// **'bpm ritmo intensità misurare'**
  String get settingsKwO25;

  /// No description provided for @daylistPreferHint.
  ///
  /// In it, this message translates to:
  /// **'uno basta'**
  String get daylistPreferHint;

  /// No description provided for @daylistAvoidChip.
  ///
  /// In it, this message translates to:
  /// **'Evita'**
  String get daylistAvoidChip;

  /// No description provided for @daylistTempo.
  ///
  /// In it, this message translates to:
  /// **'Ritmo'**
  String get daylistTempo;

  /// No description provided for @daylistTempoHint.
  ///
  /// In it, this message translates to:
  /// **'battiti al minuto'**
  String get daylistTempoHint;

  /// No description provided for @daylistBpmSlow.
  ///
  /// In it, this message translates to:
  /// **'Lento'**
  String get daylistBpmSlow;

  /// No description provided for @daylistBpmMedium.
  ///
  /// In it, this message translates to:
  /// **'Medio'**
  String get daylistBpmMedium;

  /// No description provided for @daylistBpmFast.
  ///
  /// In it, this message translates to:
  /// **'Veloce'**
  String get daylistBpmFast;

  /// No description provided for @daylistBpmAll.
  ///
  /// In it, this message translates to:
  /// **'Tutti'**
  String get daylistBpmAll;

  /// No description provided for @daylistBpmUpTo.
  ///
  /// In it, this message translates to:
  /// **'fino a {max} BPM'**
  String daylistBpmUpTo(int max);

  /// No description provided for @daylistBpmFrom.
  ///
  /// In it, this message translates to:
  /// **'da {min} BPM'**
  String daylistBpmFrom(int min);

  /// No description provided for @daylistBpmLowEnd.
  ///
  /// In it, this message translates to:
  /// **'{value} o meno'**
  String daylistBpmLowEnd(int value);

  /// No description provided for @daylistBpmHighEnd.
  ///
  /// In it, this message translates to:
  /// **'{value} o più'**
  String daylistBpmHighEnd(int value);

  /// No description provided for @daylistBpmMinHandle.
  ///
  /// In it, this message translates to:
  /// **'Ritmo minimo'**
  String get daylistBpmMinHandle;

  /// No description provided for @daylistBpmMaxHandle.
  ///
  /// In it, this message translates to:
  /// **'Ritmo massimo'**
  String get daylistBpmMaxHandle;

  /// No description provided for @daylistBpmNoLimit.
  ///
  /// In it, this message translates to:
  /// **'nessun limite'**
  String get daylistBpmNoLimit;

  /// No description provided for @daylistIntensityHint.
  ///
  /// In it, this message translates to:
  /// **'anche più di una'**
  String get daylistIntensityHint;

  /// No description provided for @daylistEra.
  ///
  /// In it, this message translates to:
  /// **'Epoca'**
  String get daylistEra;

  /// No description provided for @daylistLyricsLanguage.
  ///
  /// In it, this message translates to:
  /// **'Lingua del testo'**
  String get daylistLyricsLanguage;

  /// No description provided for @daylistIncludeBpm.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Includi i brani senza BPM} one{Includi il brano senza BPM} other{Includi i {count} brani senza BPM}}'**
  String daylistIncludeBpm(int count);

  /// No description provided for @daylistIncludeLevel.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Includi i brani senza intensità} one{Includi il brano senza intensità} other{Includi i {count} brani senza intensità}}'**
  String daylistIncludeLevel(int count);

  /// No description provided for @daylistIncludeYear.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Includi i brani senza anno} one{Includi il brano senza anno} other{Includi i {count} brani senza anno}}'**
  String daylistIncludeYear(int count);

  /// No description provided for @daylistIncludeVoice.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Includi i brani senza dato sulla voce} one{Includi il brano senza dato sulla voce} other{Includi i {count} brani senza dato sulla voce}}'**
  String daylistIncludeVoice(int count);

  /// No description provided for @daylistIncludeLang.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =0{Includi i brani senza lingua} one{Includi il brano senza lingua} other{Includi i {count} brani senza lingua}}'**
  String daylistIncludeLang(int count);

  /// No description provided for @daylistDatum.
  ///
  /// In it, this message translates to:
  /// **'{filter, select, tempo{BPM} intensity{intensità} era{anno} voice{dato sulla voce} other{lingua}}'**
  String daylistDatum(String filter);

  /// No description provided for @daylistMissing.
  ///
  /// In it, this message translates to:
  /// **'+ {count} senza {what}'**
  String daylistMissing(int count, String what);

  /// No description provided for @daylistIncluded.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{compreso 1 senza {what}} other{compresi {count} senza {what}}}'**
  String daylistIncluded(int count, String what);

  /// No description provided for @daylistNoneMissing.
  ///
  /// In it, this message translates to:
  /// **'nessuno escluso per dati mancanti'**
  String get daylistNoneMissing;

  /// No description provided for @daylistSuitable.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, one{brano adatto} other{brani adatti}}'**
  String daylistSuitable(int count);

  /// No description provided for @daylistSuitableOpen.
  ///
  /// In it, this message translates to:
  /// **'apri l’elenco'**
  String get daylistSuitableOpen;

  /// No description provided for @daylistTooFewNow.
  ///
  /// In it, this message translates to:
  /// **'Troppo pochi: ne servono {min}, la daylist non si crea.'**
  String daylistTooFewNow(int min);

  /// No description provided for @daylistOneNotEnough.
  ///
  /// In it, this message translates to:
  /// **'Togliere un solo filtro non basta.'**
  String get daylistOneNotEnough;

  /// No description provided for @daylistFilterName.
  ///
  /// In it, this message translates to:
  /// **'{filter, select, tempo{Ritmo} intensity{Intensità} era{Epoca} voice{Voce} other{Lingua}}'**
  String daylistFilterName(String filter);

  /// No description provided for @daylistWithout.
  ///
  /// In it, this message translates to:
  /// **'Senza {name}: {count}'**
  String daylistWithout(String name, int count);

  /// No description provided for @daylistDrop.
  ///
  /// In it, this message translates to:
  /// **'Togli'**
  String get daylistDrop;

  /// No description provided for @daylistMeasured.
  ///
  /// In it, this message translates to:
  /// **'Misurati {done} di {total}'**
  String daylistMeasured(int done, int total);

  /// No description provided for @daylistCopy.
  ///
  /// In it, this message translates to:
  /// **'Copia da un’altra fascia'**
  String get daylistCopy;

  /// No description provided for @daylistCopyNote.
  ///
  /// In it, this message translates to:
  /// **'Sostituisce generi, evitati e filtri di {slot}. Orario, quota e acceso restano.'**
  String daylistCopyNote(String slot);

  /// No description provided for @daylistCopyOff.
  ///
  /// In it, this message translates to:
  /// **'fascia spenta'**
  String get daylistCopyOff;

  /// No description provided for @daylistAllGenres.
  ///
  /// In it, this message translates to:
  /// **'Tutti i generi'**
  String get daylistAllGenres;

  /// No description provided for @daylistFilterIntensity.
  ///
  /// In it, this message translates to:
  /// **'intensità {list}'**
  String daylistFilterIntensity(String list);

  /// No description provided for @daylistFilterEra.
  ///
  /// In it, this message translates to:
  /// **'anni {list}'**
  String daylistFilterEra(String list);

  /// No description provided for @daylistAnd.
  ///
  /// In it, this message translates to:
  /// **'{head} e {last}'**
  String daylistAnd(String head, String last);

  /// No description provided for @daylistNoSuitable.
  ///
  /// In it, this message translates to:
  /// **'Nessun brano adatto'**
  String get daylistNoSuitable;

  /// No description provided for @daylistNoSuitableHelp.
  ///
  /// In it, this message translates to:
  /// **'Allarga i filtri o i generi della fascia.'**
  String get daylistNoSuitableHelp;

  /// No description provided for @traitsEditTitle.
  ///
  /// In it, this message translates to:
  /// **'Correggi ritmo, voce e lingua'**
  String get traitsEditTitle;

  /// No description provided for @traitsSongs.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 brano scelto} other{{n} brani scelti}}'**
  String traitsSongs(int n);

  /// No description provided for @traitsBpmField.
  ///
  /// In it, this message translates to:
  /// **'Ritmo (BPM)'**
  String get traitsBpmField;

  /// No description provided for @traitsDouble.
  ///
  /// In it, this message translates to:
  /// **'Raddoppia'**
  String get traitsDouble;

  /// No description provided for @traitsHalve.
  ///
  /// In it, this message translates to:
  /// **'Dimezza'**
  String get traitsHalve;

  /// No description provided for @traitsLangTwo.
  ///
  /// In it, this message translates to:
  /// **'Lingua, al massimo due'**
  String get traitsLangTwo;

  /// No description provided for @traitsBackToAuto.
  ///
  /// In it, this message translates to:
  /// **'Torna automatico'**
  String get traitsBackToAuto;

  /// No description provided for @traitsAutomatic.
  ///
  /// In it, this message translates to:
  /// **'Automatico'**
  String get traitsAutomatic;

  /// No description provided for @traitsKeep.
  ///
  /// In it, this message translates to:
  /// **'Non cambiare'**
  String get traitsKeep;

  /// No description provided for @traitsDiffer.
  ///
  /// In it, this message translates to:
  /// **'Valori diversi'**
  String get traitsDiffer;

  /// No description provided for @traitsUnknown.
  ///
  /// In it, this message translates to:
  /// **'Non noto'**
  String get traitsUnknown;

  /// No description provided for @traitsBpmError.
  ///
  /// In it, this message translates to:
  /// **'Scrivi un numero fra 30 e 300'**
  String get traitsBpmError;

  /// No description provided for @traitsSaveFailed.
  ///
  /// In it, this message translates to:
  /// **'Correzione non salvata, riprova'**
  String get traitsSaveFailed;

  /// No description provided for @traitsSaveMany.
  ///
  /// In it, this message translates to:
  /// **'Salva su {n}'**
  String traitsSaveMany(int n);

  /// No description provided for @syncTraits.
  ///
  /// In it, this message translates to:
  /// **'{n, plural, one{1 correzione di ritmo, voce e lingua} other{{n} correzioni di ritmo, voce e lingua}}'**
  String syncTraits(int n);

  /// No description provided for @backgroundEnrich.
  ///
  /// In it, this message translates to:
  /// **'Continua in background'**
  String get backgroundEnrich;

  /// No description provided for @backgroundEnrichHint.
  ///
  /// In it, this message translates to:
  /// **'In carica senza limiti, a batteria fino al 50 %.'**
  String get backgroundEnrichHint;

  /// No description provided for @backgroundEnrichNever.
  ///
  /// In it, this message translates to:
  /// **'Ultima volta in background: mai'**
  String get backgroundEnrichNever;

  /// No description provided for @backgroundEnrichLast.
  ///
  /// In it, this message translates to:
  /// **'Ultima volta in background: {when}, {count, plural, one{1 brano completato} other{{count} brani completati}}'**
  String backgroundEnrichLast(String when, int count);

  /// No description provided for @logChipBackground.
  ///
  /// In it, this message translates to:
  /// **'App in background'**
  String get logChipBackground;

  /// No description provided for @settingsKwO26.
  ///
  /// In it, this message translates to:
  /// **'sottofondo schermo spento carica batteria notifica'**
  String get settingsKwO26;

  /// No description provided for @themeWallpaper.
  ///
  /// In it, this message translates to:
  /// **'Sfondo del PC'**
  String get themeWallpaper;

  /// No description provided for @themeWallpaperHint.
  ///
  /// In it, this message translates to:
  /// **'Segue i colori dello sfondo del computer'**
  String get themeWallpaperHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
