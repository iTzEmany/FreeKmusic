// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'Los cambios se quedan solo en la biblioteca; los archivos no se tocan. Puede cambiarlo en Ajustes, «Guardar los cambios dentro de los archivos de música».';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Escanear';

  @override
  String get noTracks => 'Sin canciones. Elige una carpeta y escanea.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get permissionDenied => 'Permiso de lectura de audio denegado';

  @override
  String get permissionExplain =>
      'FreeKmusic necesita permiso para leer archivos de audio y mostrar tu música.';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navFavorites => 'Favoritos';

  @override
  String get navPlaylists => 'Listas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get tracks => 'Canciones';

  @override
  String get albums => 'Álbumes';

  @override
  String get artists => 'Artistas';

  @override
  String get searchHint => 'Buscar';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get addMusicFolder => 'Añade tu carpeta de música';

  @override
  String get addFolder => 'Añadir carpeta';

  @override
  String get folders => 'Carpetas de música';

  @override
  String get refreshLibrary => 'Actualizar biblioteca';

  @override
  String get removeFolder => 'Quitar carpeta';

  @override
  String get unknownArtist => 'Artista desconocido';

  @override
  String get unknownAlbum => 'Álbum desconocido';

  @override
  String get variousArtists => 'Varios artistas';

  @override
  String get play => 'Reproducir';

  @override
  String get shuffle => 'Aleatorio';

  @override
  String get queue => 'Cola';

  @override
  String get nowPlaying => 'Reproduciendo';

  @override
  String get nothingPlaying => 'Nada en reproducción';

  @override
  String get mute => 'Silenciar';

  @override
  String get scanning => 'Escaneando…';

  @override
  String get emptyQueue => 'La cola está vacía';

  @override
  String get noResults => 'Sin resultados';

  @override
  String get sortDefault => 'Predeterminado';

  @override
  String get sortPersonal => 'Orden personal';

  @override
  String get sortTitle => 'Título';

  @override
  String get sortArtist => 'Artista';

  @override
  String get sortAlbum => 'Álbum';

  @override
  String get sortYear => 'Año';

  @override
  String get sortAdded => 'Añadidos recientemente';

  @override
  String get sortDuration => 'Duración';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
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
      other: '$countString álbumes',
      one: '1 álbum',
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
      other: '$countString listas',
      one: '1 lista',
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
      other: '$countString artistas',
      one: '1 artista',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'Ninguna canción';

  @override
  String get addedToFavorites => 'Añadido a favoritos';

  @override
  String get removedFromFavorites => 'Quitado de favoritos';

  @override
  String get undo => 'Deshacer';

  @override
  String get favoritesEmptyTitle => 'Aún no hay favoritos';

  @override
  String get favoritesEmptyHelp =>
      'Toca el corazón en una canción y aparecerá aquí.';

  @override
  String get openAllTracks => 'Abrir todas las canciones';

  @override
  String get newPlaylist => 'Nueva lista';

  @override
  String get playlistName => 'Nombre de la lista';

  @override
  String get create => 'Crear';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get rename => 'Renombrar';

  @override
  String get noPlaylists => 'Sin listas. Crea una.';

  @override
  String get addToPlaylist => 'Añadir a lista…';

  @override
  String addedToPlaylist(String name) {
    return 'Añadido a «$name»';
  }

  @override
  String get addToQueue => 'Añadir a la cola';

  @override
  String get addedToQueue => 'Añadido a la cola';

  @override
  String get favorite => 'Favorito';

  @override
  String get removeFromFavorites => 'Quitar de favoritos';

  @override
  String get removeFromList => 'Quitar';

  @override
  String get editInfo => 'Editar datos';

  @override
  String get details => 'Detalles';

  @override
  String get showInFolder => 'Mostrar en carpeta';

  @override
  String get detailPath => 'Ruta';

  @override
  String get detailFormat => 'Formato';

  @override
  String get detailSize => 'Tamaño';

  @override
  String get detailDuration => 'Duración';

  @override
  String get detailAdded => 'Añadido el';

  @override
  String get detailPlays => 'Reproducciones';

  @override
  String get close => 'Cerrar';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldArtist => 'Artista';

  @override
  String get fieldAlbum => 'Álbum';

  @override
  String get fieldAlbumArtist => 'Artista del álbum';

  @override
  String get fieldYear => 'Año';

  @override
  String get fieldTrackNumber => 'Número de pista';

  @override
  String get fieldGenre => 'Género';

  @override
  String get restoreFromFile => 'Restaurar desde etiquetas del archivo';

  @override
  String get titleRequired => 'El título no puede estar vacío';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeNotte => 'Noche violeta';

  @override
  String get themeOled => 'Negro puro';

  @override
  String get settingsTextSize => 'Tamaño del texto';

  @override
  String get textSmall => 'Pequeño';

  @override
  String get textNormal => 'Normal';

  @override
  String get textLarge => 'Grande';

  @override
  String get settingsCompact => 'Listas más compactas';

  @override
  String get settingsReducedMotion => 'Reducir animaciones';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get rescanNow => 'Buscar canciones nuevas';

  @override
  String get coverCacheCleared => 'Caché de carátulas vaciada';

  @override
  String get settingsOnline => 'En línea';

  @override
  String get settingsPageAppearance => 'Apariencia';

  @override
  String get settingsPagePlayback => 'Reproducción';

  @override
  String get settingsPageLibrary => 'Biblioteca';

  @override
  String get settingsPageOnline => 'En línea y descargas';

  @override
  String get settingsPageNetwork => 'Red y dispositivos';

  @override
  String get settingsPageBackup => 'Copia de seguridad';

  @override
  String get settingsPageAdvanced => 'Información y ayuda';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders carpetas',
      one: '1 carpeta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks canciones',
      one: '1 canción',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String summaryTrusted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos',
      one: '1 dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'mismo volumen';

  @override
  String get summaryBackup => 'Exporta y restaura la biblioteca';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Abrir Reproducción';

  @override
  String get autoEnrich => 'Completar solas las canciones nuevas';

  @override
  String get autoEnrichHint =>
      'Busca metadatos y carátulas en línea para canciones nuevas';

  @override
  String get autoLyrics => 'Letras automáticas';

  @override
  String get autoLyricsHint =>
      'Descarga letras de LRCLIB para canciones nuevas';

  @override
  String appVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get licenses => 'Licencias';

  @override
  String get aboutLicenseGpl => 'Licencia: GNU GPLv3';

  @override
  String get removeFromLibrary => 'Quitar de la biblioteca';

  @override
  String get ignore => 'Ignorar';

  @override
  String get retry => 'Reintentar';

  @override
  String scanFailed(String error) {
    return 'Error al escanear: $error';
  }

  @override
  String playbackError(String reason, String title) {
    return 'No se puede reproducir «$title»: $reason';
  }

  @override
  String get reasonFileMissing => 'archivo no encontrado';

  @override
  String get reasonUnplayable => 'archivo no reproducible';

  @override
  String get reasonNotInLibrary => 'canción no está en la biblioteca';

  @override
  String get reasonOnlineUnavailable => 'canción en línea no disponible';

  @override
  String get reasonEpisodeUnavailable =>
      'episodio no disponible, comprueba la conexión';

  @override
  String get reasonAgeRestricted =>
      'restringido por edad, no se encontró pista de audio';

  @override
  String get searchWeb => 'Buscar info en la web';

  @override
  String get enrichPreviewTitle => 'Vista previa de información';

  @override
  String get apply => 'Aplicar';

  @override
  String get nothingFound => 'No se encontró nada';

  @override
  String get userEditedLocked => 'Editado por ti: no se sobrescribirá';

  @override
  String get fieldCover => 'Carátula';

  @override
  String get fieldLyrics => 'Letra';

  @override
  String get fieldCuriosity => 'Curiosidades';

  @override
  String get enrichAlbum => 'Enriquecer álbum';

  @override
  String get enrichLibrary => 'Completar los datos de todas las canciones';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated actualizados, $notFound no encontrados';
  }

  @override
  String get enrichBusy => 'Ya hay un enriquecimiento en curso';

  @override
  String get enrichNothingToDo =>
      'Nada que completar: a ninguna canción le falta nada';

  @override
  String get serviceUnavailable =>
      'Servicio no disponible, inténtalo más tarde';

  @override
  String get lyrics => 'Letra';

  @override
  String get searchLyrics => 'Buscar letra';

  @override
  String get noLyrics => 'Sin letra disponible';

  @override
  String get lyricsNotFound => 'Letra no encontrada';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get sourceWikipedia => 'Fuente: Wikipedia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Busca o pega un enlace';

  @override
  String get ytDownload => 'Descargar';

  @override
  String get listenAction => 'Escuchar';

  @override
  String get ytAlreadyInLibrary => 'Ya en la biblioteca';

  @override
  String get ytNoResults => 'Sin resultados';

  @override
  String get ytDownloading => 'Descargando';

  @override
  String get ytErrUnavailable => 'Vídeo no disponible (edad/región/privado)';

  @override
  String get ytErrNetwork => 'Red no disponible';

  @override
  String get ytErrChanged =>
      'YouTube cambió algo: actualiza la app o el paquete';

  @override
  String get ytNoFolder => 'Añade primero una carpeta de música';

  @override
  String get ytLegal =>
      'Solo para uso personal. Respeta los derechos de autor y los términos de YouTube.';

  @override
  String get useDefaultFolder => 'Usar la carpeta Música del dispositivo';

  @override
  String get ytErrToolMissing =>
      'yt-dlp no encontrado: instálalo (pip install -U yt-dlp) y reintenta';

  @override
  String get ytErrRateLimited =>
      'YouTube pide ir más despacio: inténtalo de nuevo en unos minutos';

  @override
  String get playlistChangeCover => 'Cambiar carátula';

  @override
  String get playlistRemoveCover => 'Quitar carátula';

  @override
  String get coverTooLarge => 'Imagen demasiado grande (máx. 4 MB)';

  @override
  String get addSongs => 'Añadir canciones';

  @override
  String addNSongs(int count) {
    return 'Añadir ($count)';
  }

  @override
  String get allSongsInPlaylist => 'Todas las canciones ya están en la lista';

  @override
  String get shareTitle => 'Conectar a mano';

  @override
  String get shareAll => 'Toda la biblioteca';

  @override
  String get sharePick => 'Elegir canciones';

  @override
  String get shareStart => 'Iniciar compartición';

  @override
  String get shareStop => 'Detener';

  @override
  String get shareActive => 'Compartición activa';

  @override
  String get shareAddress => 'Dirección';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Conectar';

  @override
  String shareDownloadSelected(int count) {
    return 'Descargar seleccionadas ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Canción $done de $total';
  }

  @override
  String shareDone(int count) {
    return '$count canciones recibidas';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Conectado a $name';
  }

  @override
  String get shareErrUnreachable =>
      'Dispositivo inaccesible: revisa la dirección y el Wi-Fi';

  @override
  String get shareErrPin => 'PIN incorrecto';

  @override
  String get shareErrBlocked => 'Demasiados intentos: reintenta en un minuto';

  @override
  String get shareErrNotCodecore => 'No es un dispositivo FreeKmusic';

  @override
  String get shareErrFailed =>
      'La transferencia ha fallado. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get shareNoNetwork => 'No se encontró red local';

  @override
  String get shareFirewall =>
      'Windows puede pedir permiso del firewall la primera vez.';

  @override
  String get shareHint =>
      'Inícialo aquí y escribe dirección y PIN en el otro dispositivo. Mismo Wi-Fi.';

  @override
  String get shareAction => 'Compartir';

  @override
  String get shareCopied => 'Texto copiado al portapapeles';

  @override
  String get sendToDeviceMenu => 'Enviar a un dispositivo';

  @override
  String get shareDeviceName => 'Nombre del dispositivo';

  @override
  String get sleepTimer => 'Temporizador de apagado';

  @override
  String sleepMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get sleepEndOfTrack => 'Al final de la canción';

  @override
  String get sleepCancel => 'Cancelar temporizador';

  @override
  String get pause => 'Pausa';

  @override
  String get nextTrack => 'Siguiente canción';

  @override
  String get previousTrack => 'Canción anterior';

  @override
  String get repeat => 'Repetir';

  @override
  String get repeatModeOff => 'Repetir: desactivado';

  @override
  String get repeatModeAll => 'Repetir: todo';

  @override
  String get repeatModeOne => 'Repetir: canción';

  @override
  String get back => 'Atrás';

  @override
  String get seekPosition => 'Posición en la canción';

  @override
  String get normalizeVolume => 'Mismo volumen para todas las canciones';

  @override
  String get normalizeVolumeHint => 'Nivela las canciones grabadas más fuertes';

  @override
  String get searchingDevices => 'Buscando dispositivos en la red…';

  @override
  String get noDevicesHint =>
      'No se encontró ningún dispositivo. En el otro dispositivo, abre la app en la misma red y activa allí «Recibir de la red local».';

  @override
  String sendToDevice(String name) {
    return 'Enviar a $name';
  }

  @override
  String offerSent(String name) {
    return 'Solicitud enviada a $name';
  }

  @override
  String get offerChooseFirst => 'Elige primero las canciones a enviar';

  @override
  String get sentRequests => 'Solicitudes enviadas';

  @override
  String get receivedRequests => 'Solicitudes recibidas';

  @override
  String get offerPending => 'Esperando respuesta';

  @override
  String get offerAccepted => 'Aceptada';

  @override
  String get offerDeclined => 'Rechazada';

  @override
  String get offerCancelled => 'Cancelada';

  @override
  String get offerExpired => 'Caducada';

  @override
  String get offerDone => 'Completada';

  @override
  String get offerFailed => 'Fallida';

  @override
  String incomingTitle(String name) {
    return '$name quiere enviarte canciones';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count canciones, $size MB';
  }

  @override
  String get accept => 'Aceptar';

  @override
  String get decline => 'Rechazar';

  @override
  String receivingProgress(int done, int total) {
    return 'Recibiendo $done/$total';
  }

  @override
  String get receiveFromLan => 'Recibir de la red local';

  @override
  String get receiveFromLanHint =>
      'Hace visible el dispositivo y recibe solicitudes también en segundo plano. En Android muestra una notificación fija para desactivarlo';

  @override
  String get receiveServiceTitle => 'FreeKmusic es visible en la red';

  @override
  String get receiveServiceText =>
      'Listo para recibir canciones de dispositivos cercanos';

  @override
  String get receiveServiceDisable => 'Desactivar';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'Esperando a que $name acepte…';
  }

  @override
  String jamDeclined(String name) {
    return '$name rechazó la Jam';
  }

  @override
  String jamBusy(String name) {
    return '$name ya tiene una Jam en curso';
  }

  @override
  String get jamUnreachable => 'Dispositivo no accesible';

  @override
  String jamIncomingTitle(String name) {
    return '$name quiere iniciar una Jam';
  }

  @override
  String get jamIncomingBody => 'Escuchad juntos desde una cola compartida.';

  @override
  String get jamQueue => 'Cola compartida';

  @override
  String get jamModeHost => 'Cola del anfitrión';

  @override
  String get jamModeTogether => 'Cola conjunta';

  @override
  String get jamModeGuestHint => 'El anfitrión elige el modo de la cola';

  @override
  String get jamSuggested => 'Sugerido';

  @override
  String get jamEmpty =>
      'Pon canciones en cola desde la biblioteca o la búsqueda';

  @override
  String jamOnlineFailed(String title) {
    return 'No se pudo añadir «$title» a la Jam';
  }

  @override
  String jamAddedBy(String name) {
    return 'añadido por $name';
  }

  @override
  String get jamJumpHere => 'Saltar aquí';

  @override
  String get jamYou => 'ti';

  @override
  String get jamGuest => 'Invitado';

  @override
  String get jamAddToJam => 'Añadir a la Jam';

  @override
  String jamAdded(int count) {
    return 'Añadidas a la Jam: $count';
  }

  @override
  String get jamOutput => 'Salida de audio';

  @override
  String get jamOutputHere => 'Este dispositivo';

  @override
  String get jamEnd => 'Terminar Jam';

  @override
  String get jamLeave => 'Salir de la Jam';

  @override
  String get jamEnded => 'La Jam ha terminado';

  @override
  String get jamLost => 'Conexión perdida';

  @override
  String get jamNothingPlaying => 'Nada en reproducción';

  @override
  String get jamUnavailable => 'No disponible';

  @override
  String get jamPlaying => 'La Jam está activa';

  @override
  String get jamOpen => 'Abrir Jam';

  @override
  String jamSynced(int ms) {
    return 'Sincronizado, desvío $ms ms';
  }

  @override
  String get jamSyncing => 'Alineando el sonido…';

  @override
  String get renamePlaylist => 'Renombrar lista';

  @override
  String get confirmRemoveFolderTitle => '¿Quitar la carpeta?';

  @override
  String get confirmClearCoversTitle => '¿Vaciar la caché de carátulas?';

  @override
  String get confirmClearCoversBody =>
      'Las carátulas se recrean en el próximo escaneo.';

  @override
  String get confirmRestoreTitle =>
      '¿Restaurar desde las etiquetas del archivo?';

  @override
  String get confirmRestoreBody =>
      'Tus cambios en esta canción se sustituyen por los datos del archivo.';

  @override
  String get removedFromPlaylist => 'Quitada de la lista';

  @override
  String get removedFromQueue => 'Quitada de la cola';

  @override
  String get ytSearchPrompt => 'Busca una canción o pega un enlace';

  @override
  String get loadFailed =>
      'No se pudieron cargar los datos. Inténtalo de nuevo.';

  @override
  String get artistLoadingSongs => 'Cargando canciones…';

  @override
  String get artistTopMissing => 'Top no disponible';

  @override
  String get navHome => 'Inicio';

  @override
  String get navSearch => 'Buscar';

  @override
  String get devicesTitle => 'Dispositivos';

  @override
  String get devicesJamActive => 'Jam activa';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n personas',
      one: 'Jam, 1 persona',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Recibir de la red local';

  @override
  String get devicesVisibleHint =>
      'Para recibir canciones o iniciar una Jam, los demás dispositivos deben verte en la red.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Enviar';

  @override
  String get devicesMore => 'IP, PIN y recepción';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'Reproduciendo desde';

  @override
  String get playContextSearch => 'Búsqueda';

  @override
  String get allTracks => 'Todas las canciones';

  @override
  String get trackInfo => 'Detalles';

  @override
  String get searchCuriosity => 'Buscar curiosidades';

  @override
  String get copyLink => 'Copiar enlace';

  @override
  String get moreActions => 'Más acciones';

  @override
  String get sleepChipEnd => 'fin de la canción';

  @override
  String get yourLibrary => 'Tu biblioteca';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Lista de $n canciones',
      one: 'Lista de 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Escuchados recientemente';

  @override
  String get sortAddedRecently => 'Añadidos recientemente';

  @override
  String get sortTitleAToZ => 'Título A–Z';

  @override
  String get sortMostPlayed => 'Más escuchadas';

  @override
  String get sortTrackCount => 'Número de canciones';

  @override
  String get sortAscending => 'Ascendente';

  @override
  String get sortDescending => 'Descendente';

  @override
  String get viewAsGrid => 'Ver como cuadrícula';

  @override
  String get viewAsList => 'Ver como lista';

  @override
  String get kindAlbum => 'Álbum';

  @override
  String get kindArtist => 'Artista';

  @override
  String get kindPlaylist => 'Lista';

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
  String get mostPlayed => 'Más escuchadas';

  @override
  String get albumsSection => 'Álbumes';

  @override
  String get editOrder => 'Editar orden';

  @override
  String get finishEditing => 'Listo';

  @override
  String get removeFromPlaylistAction => 'Quitar de la lista';

  @override
  String get noTracksInPlaylist => 'Esta lista está vacía';

  @override
  String get greetingMorning => 'Buenos días';

  @override
  String get greetingAfternoon => 'Buenas tardes';

  @override
  String get greetingEvening => 'Buenas noches';

  @override
  String get resumeAreaTrack => 'Canción';

  @override
  String get homeResume => 'Continuar';

  @override
  String get homeTopTracks => 'Más escuchadas';

  @override
  String get homeRediscover => 'Para redescubrir';

  @override
  String get homeShuffleAll => 'Aleatorio con todo';

  @override
  String homeShuffleAllSub(String tracks, String hours) {
    return '$tracks, $hours';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
      zero: 'menos de una hora',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Añadidos hace poco';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Canción $n de $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source: canción $n de $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltan $count min',
      one: 'falta 1 min',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Mostrar las canciones añadidas recientemente';

  @override
  String get showAll => 'Todos';

  @override
  String get recentSearches => 'Búsquedas recientes';

  @override
  String get genresTitle => 'Géneros';

  @override
  String get gotIt => 'Entendido';

  @override
  String get searchEmptyLibrary => 'Sin resultados en la biblioteca';

  @override
  String get ytInfoTooltip => 'Información de uso';

  @override
  String removeRecentSearch(String query) {
    return 'Quitar «$query» de búsquedas recientes';
  }

  @override
  String get groupGoTo => 'Ir a';

  @override
  String get goToAlbum => 'Ir al álbum';

  @override
  String get goToArtist => 'Ir al artista';

  @override
  String get groupQueue => 'Cola';

  @override
  String get groupCollection => 'Colección';

  @override
  String get groupEdit => 'Editar';

  @override
  String get groupOther => 'Más';

  @override
  String get queueNowPlaying => 'Reproduciendo';

  @override
  String get queueNext => 'A continuación';

  @override
  String get queueClear => 'Vaciar';

  @override
  String get queueCleared => 'Cola vaciada';

  @override
  String get jamHostTag => 'anfitrión';

  @override
  String get jamSeekInvalid => 'Posición no válida para esta pista';

  @override
  String get jamEndConfirmTitle => '¿Terminar la Jam para todos?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Los $n invitados serán desconectados y la cola compartida se cerrará.',
      one: 'El invitado será desconectado y la cola compartida se cerrará.',
      zero: 'La cola compartida se cerrará.',
    );
    return '$_temp0';
  }

  @override
  String get jamEndConfirmAction => 'Terminar';

  @override
  String jamParticipantsLabel(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n participantes: $names',
      one: '1 participante: $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'No hay ninguna Jam en curso';

  @override
  String get activityTitle => 'Actividad';

  @override
  String activityScan(int done, int total) {
    return 'Escaneo: $done de $total';
  }

  @override
  String get activityScanIdle => 'Escaneando';

  @override
  String activityEnrich(int done, int total) {
    return 'Enriquecimiento: $done de $total';
  }

  @override
  String activityDownload(String title) {
    return 'Descarga, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Envío a $name, $n canciones';
  }

  @override
  String get activityNone => 'Sin actividad';

  @override
  String get importPhaseSearching => 'Buscando…';

  @override
  String importPhaseDownloading(int percent) {
    return 'Descargando $percent %';
  }

  @override
  String get importPhaseRetry => 'Nuevo intento en breve';

  @override
  String get importPhaseEnriching => 'Enriqueciendo…';

  @override
  String get importPhaseDownloadStart => 'Descargando…';

  @override
  String get importFilterAll => 'Todos';

  @override
  String get importFilterActive => 'En curso';

  @override
  String get importFilterProblems => 'Por revisar';

  @override
  String get importFilterDone => 'Hechos';

  @override
  String get importRowsNone => 'Ninguna canción aquí';

  @override
  String get activityLog => 'Registro';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
      zero: 'Vacío',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Todavía no hay nada que mostrar';

  @override
  String logImport(String name) {
    return 'Importación «$name»';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done de $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'YouTube pide una pausa: sigo a las $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'Sin red: reintento a las $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Importación «$name» en pausa';
  }

  @override
  String get downloadsNotificationTitle => 'Descargas en curso';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n actividades en curso';
  }

  @override
  String get removeAll => 'Quitar todas';

  @override
  String get csvImportMenu => 'Importar desde Exportify (CSV)';

  @override
  String get csvImportIntroTitle => 'Importar una lista';

  @override
  String get csvImportStep2 =>
      'Toca «Get Started» e inicia sesión con tu cuenta de Spotify.';

  @override
  String get csvImportNote =>
      'FreeKmusic busca las canciones en tu biblioteca y descarga las demás de YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Solo se enlazarán las canciones que ya están en tu biblioteca.';

  @override
  String get csvImportCopy => 'Copiar dirección';

  @override
  String get csvImportCopied => 'Dirección copiada';

  @override
  String get csvImportPick => 'Elegir archivo';

  @override
  String get csvImportNotExportify =>
      'Formato no reconocido. Elige un CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) o una lista M3U/M3U8/XSPF.';

  @override
  String get csvImportReadFailed => 'No se pudo leer el archivo.';

  @override
  String get csvImportPreviewTitle => 'Importar lista';

  @override
  String get csvImportName => 'Nombre de la lista';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total canciones, $known ya en la biblioteca, $todo por descargar';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n filas ignoradas (podcasts o archivos locales)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Tiempo estimado: unos $minutes min';
  }

  @override
  String get csvImportExists => 'Ya existe una lista con este nombre';

  @override
  String get csvImportUpdate =>
      'Actualizar la existente (solo añade las nuevas)';

  @override
  String get csvImportNew => 'Crear una lista nueva';

  @override
  String get csvImportGo => 'Importar';

  @override
  String get csvImportStarted => 'Importación iniciada: síguela en Actividad';

  @override
  String activityImport(String name, int done, int total) {
    return 'Importación «$name»: $done de $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Importación «$name»: en pausa, $done de $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing no encontradas',
      one: '1 no encontrada',
    );
    return 'Importación: $done de $total, $review por revisar, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing no encontradas',
      one: '1 no encontrada',
    );
    return 'Importación en pausa: $done de $total, $review por revisar, $_temp0';
  }

  @override
  String get csvImportReview => 'Revisar';

  @override
  String get csvImportResume => 'Reanudar';

  @override
  String get csvImportPause => 'Pausar';

  @override
  String get csvImportCancelTitle => '¿Cancelar la importación?';

  @override
  String get csvImportCancelBody =>
      'Las canciones ya descargadas se quedan en la lista.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added añadidas',
      one: '1 añadida',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing no encontradas',
      one: '1 no encontrada',
    );
    return 'Importación terminada: $_temp0, $review por revisar, $_temp1';
  }

  @override
  String get csvImportFailing =>
      'Demasiados errores seguidos: importación en pausa';

  @override
  String get csvImportReviewTitle => 'Por arreglar';

  @override
  String get csvImportRetryAll => 'Reintentar todas';

  @override
  String get csvImportSkip => 'Omitir';

  @override
  String get csvImportManual => 'Buscar a mano';

  @override
  String get csvImportNothing => 'Nada que revisar.';

  @override
  String get csvImportDownload => 'Descargar';

  @override
  String get csvImportCancelGo => 'Cancelar importación';

  @override
  String get exportLog => 'Exportar diagnóstico';

  @override
  String get exportLogHint =>
      'Archivo de texto sin rutas personales, direcciones de red ni PIN';

  @override
  String get exportLogDebugOnly =>
      'Solo en la versión instalada (en depuración el Archivo de diagnóstico no se escribe)';

  @override
  String get exportLogNone => 'Todavía no hay diagnóstico para exportar';

  @override
  String get exportLogSaved => 'Diagnóstico guardado';

  @override
  String get exportLogFailed => 'No se pudo guardar el diagnóstico';

  @override
  String get exportPlaylist => 'Exportar…';

  @override
  String get exportPlaylistTitle => 'Exportar lista';

  @override
  String get exportRelativePaths => 'Rutas relativas';

  @override
  String get exportRelativeHint =>
      'Relativas a la carpeta común de las canciones: guarda el archivo allí';

  @override
  String get exportAction => 'Exportar';

  @override
  String get exportSaved => 'Lista exportada';

  @override
  String get exportEmpty => 'La lista está vacía';

  @override
  String get exportFailed =>
      'No se pudo exportar la lista. Inténtalo de nuevo.';

  @override
  String get ytErrToolOutdated =>
      'yt-dlp es demasiado antiguo: actualízalo (Ajustes, En línea y descargas, Descargas de YouTube, Actualizar) e inténtalo de nuevo';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'yt-dlp $version es demasiado antiguo: puede que las descargas no funcionen';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp no encontrado';

  @override
  String get ytDlpUpdate => 'Actualizar';

  @override
  String ytDlpUpdating(int percent) {
    return 'Actualizando… $percent%';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Actualizado a la versión $version';
  }

  @override
  String get ytDlpTooOld => 'Demasiado antiguo: toca Actualizar';

  @override
  String get ytDlpUpdateErrNetwork => 'Error al actualizar: red inaccesible';

  @override
  String get ytDlpUpdateErrHash =>
      'Actualización cancelada: el archivo descargado no pasó la comprobación de integridad';

  @override
  String get ytDlpUpdateErrOther =>
      'Error al actualizar (consulta el Archivo de diagnóstico)';

  @override
  String get downloadParallel => 'Descargas simultáneas';

  @override
  String get downloadParallelHint =>
      'Más a la vez es más rápido, pero YouTube puede pedir que vayas más despacio';

  @override
  String get downloadRateLimit => 'Límite de velocidad';

  @override
  String get downloadRateNone => 'Sin límite';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Vaciar caché de búsquedas';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count búsquedas guardadas',
      one: '1 búsqueda guardada',
      zero: 'Vacía',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Caché vaciada';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Duración distinta: $found en lugar de $wanted';
  }

  @override
  String get csvImportKeep => 'Quedarme con este';

  @override
  String get csvImportTooBig =>
      'El archivo es demasiado grande para una lista (máximo 5 MB y 10.000 canciones)';

  @override
  String get csvImportPlanned => 'Coincidencias listas: revísalas y descarga';

  @override
  String get csvImportLinkOnly => 'Solo enlazar (sin descargas)';

  @override
  String get csvImportLinkOnlyHint =>
      'Crea la lista con lo que ya tienes y nada más';

  @override
  String get csvImportPlanFirst => 'Revisar antes de descargar';

  @override
  String get csvImportPlanFirstHint =>
      'Busca todo y luego eliges qué descargar';

  @override
  String get csvImportPlanTitle => 'Coincidencias';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Descargar $n canciones',
      one: 'Descargar 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'ya descargada';

  @override
  String get csvImportPlanEmpty => 'Nada que descargar';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones por descargar',
      one: '1 canción por descargar',
    );
    return 'Coincidencias listas: $_temp0';
  }

  @override
  String get settingsAdvanced => 'Avanzado';

  @override
  String get importSureThreshold => 'Importación: cuándo fiarse sin preguntar';

  @override
  String get importSureThresholdHint =>
      'Por encima de esta puntuación una canción importada se descarga sin preguntar';

  @override
  String get importReviewThreshold => 'Importación: cuándo pedir confirmación';

  @override
  String get importReviewThresholdHint =>
      'Entre esta puntuación y la segura la canción va a «Por revisar»; por debajo, a «No encontradas»';

  @override
  String get importThresholdsReset => 'Valores predeterminados de importación';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Tiempo estimado: unas $hours h $minutes min';
  }

  @override
  String csvImportBlocks(int size) {
    return 'Importar en bloques de $size';
  }

  @override
  String csvImportBigWarning(int n) {
    return '$n canciones por descargar: tardará horas. En bloques, uno tras otro, el orden de la lista se mantiene y puedes parar entre bloques.';
  }

  @override
  String get etaLessThanMinute => 'menos de 1 min';

  @override
  String etaMinutes(int minutes) {
    return 'unos $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'unas $hours h $minutes min';
  }

  @override
  String get csvImportOwnFolder => 'Carpeta para esta lista';

  @override
  String get csvImportOwnFolderHint =>
      'Guarda las descargas en una subcarpeta con el nombre de la lista';

  @override
  String get csvImportNumberFiles => 'Numerar los archivos';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Artista - Título: la carpeta suena en el orden correcto incluso fuera de FreeKmusic';

  @override
  String get csvImportFetchCovers => 'Buscar carátulas';

  @override
  String get csvImportFetchCoversHint =>
      'Tras cada descarga busca la carátula del álbum en iTunes (álbum y artista del archivo)';

  @override
  String get csvImportExport => 'Exportar resultado';

  @override
  String get csvImportExported => 'Resultado guardado';

  @override
  String get csvOutHeaderRow => 'Fila';

  @override
  String get csvOutHeaderTitle => 'Título';

  @override
  String get csvOutHeaderArtists => 'Artistas';

  @override
  String get csvOutHeaderAlbum => 'Álbum';

  @override
  String get csvOutHeaderDuration => 'Duración (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Resultado';

  @override
  String get csvOutHeaderNote => 'Motivo';

  @override
  String get csvOutHeaderVideo => 'Vídeo elegido';

  @override
  String get csvOutHeaderScore => 'Puntuación';

  @override
  String get importStatusPending => 'Por buscar';

  @override
  String get importStatusQueued => 'En cola';

  @override
  String get importStatusDownloaded => 'Descargada';

  @override
  String get importStatusLinked => 'Ya en la biblioteca';

  @override
  String get importStatusReview => 'Por revisar';

  @override
  String get importStatusNotFound => 'No encontrada';

  @override
  String get importStatusFailed => 'Error';

  @override
  String get importStatusSkipped => 'Omitida';

  @override
  String get importStatusPlanned => 'Planificada';

  @override
  String get importStatusRemoved => 'Quitada de la fuente';

  @override
  String get importNoteNoResults => 'Sin resultados';

  @override
  String get importNoteLowScore => 'Coincidencia poco segura';

  @override
  String get importNoteLinkOnly => 'Solo enlazar: no se buscó';

  @override
  String get importNoteYoutubeOff => 'Descargas desactivadas';

  @override
  String get importNoteDownloadFailed => 'Error al descargar';

  @override
  String get importNoteLengthOff => 'Duración distinta de la del archivo';

  @override
  String get importNoteUnchanged => 'Ya está en la lista';

  @override
  String get csvImportSync => 'Sincronizar';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added nuevas, $removed quitadas de la lista (los archivos se quedan)';
  }

  @override
  String get csvImportSyncChecking => 'Comprobando las diferencias…';

  @override
  String get playbackSpeed => 'Velocidad de reproducción';

  @override
  String get playbackSpeedHint =>
      'El tono se mantiene. El temporizador de apagado cuenta tiempo real, no el de la canción.';

  @override
  String resumeFrom(String time) {
    return 'continuar en $time';
  }

  @override
  String get restartFromBeginning => 'Empezar desde el principio';

  @override
  String get previewTrack => 'Vista previa de 20 s';

  @override
  String get equalizer => 'Ecualizador';

  @override
  String get eqOutputSpeaker => 'Altavoz';

  @override
  String get eqOutputHeadphones => 'Auriculares';

  @override
  String get eqHint =>
      'Cada salida recuerda su curva: cambia sola al conectar auriculares.';

  @override
  String get eqPresetFlat => 'Plano';

  @override
  String get eqPresetBass => 'Graves';

  @override
  String get eqPresetVoice => 'Voz';

  @override
  String get eqPresetTreble => 'Agudos';

  @override
  String get eqPresetCustom => 'Personalizado';

  @override
  String get eqReset => 'Restablecer';

  @override
  String get eqWaiting =>
      'Las bandas aparecen cuando empieza la primera canción.';

  @override
  String get eqUnavailable =>
      'El ecualizador no está disponible en este dispositivo.';

  @override
  String get transitionMode => 'Entre una canción y otra';

  @override
  String get transitionNormal => 'Normal';

  @override
  String get transitionGapless => 'Sin pausas';

  @override
  String get transitionCrossfade => 'Fundido cruzado';

  @override
  String get transitionHint =>
      'Sin pausas funciona mejor con canciones del mismo formato (por ejemplo, todas en FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Duración del fundido: $seconds s';
  }

  @override
  String get crossfadePlainInAlbum => 'No fundir dentro de un álbum';

  @override
  String get crossfadePlainInAlbumHint =>
      'Dentro de un álbum las canciones se suceden sin pausas y sin solaparse.';

  @override
  String get selectedRow => 'Seleccionado';

  @override
  String selectedRowAt(int position) {
    return 'Seleccionado, número $position';
  }

  @override
  String get curiositySong => 'Sobre la canción';

  @override
  String get curiosityArtist => 'Sobre el artista';

  @override
  String get showMore => 'Mostrar más';

  @override
  String get showLess => 'Mostrar menos';

  @override
  String get curiosityNoSong => 'No hay página sobre esta canción';

  @override
  String get curiosityNoArtist => 'No hay página sobre el artista';

  @override
  String get themeNew => 'Crea tu propio tema';

  @override
  String get themeEdit => 'Editar';

  @override
  String get themeDuplicate => 'Duplicar';

  @override
  String get themeDelete => 'Eliminar';

  @override
  String get themeExport => 'Exportar';

  @override
  String get themeImport => 'Importar tema';

  @override
  String get themeName => 'Nombre del tema';

  @override
  String get themeBase => 'Partir de';

  @override
  String get themeModeSimple => 'Sencillo';

  @override
  String get themeModeAdvanced => 'Avanzado';

  @override
  String get themeSave => 'Guardar';

  @override
  String get themeEditorTitle => 'Tema personalizado';

  @override
  String get themeDiscardTitle => '¿Descartar los cambios?';

  @override
  String get themeDiscardBody => 'Los cambios de este tema no se han guardado.';

  @override
  String get themeDiscard => 'Descartar';

  @override
  String get smartDiscardBody =>
      'Los cambios de esta lista no se han guardado.';

  @override
  String get themePreview => 'Vista previa';

  @override
  String get themeResetColor => 'Restablecer el color';

  @override
  String get themeContrastTitle => 'Legibilidad';

  @override
  String get themeContrastLow => 'Difícil de leer';

  @override
  String get themeContrastOk => 'Legible';

  @override
  String get themeFix => 'Corregir';

  @override
  String get themeSaved => 'Tema guardado';

  @override
  String get themeLimit => 'Ya tienes 20 temas: elimina uno';

  @override
  String get themeImported => 'Tema importado';

  @override
  String get themeImportFailed => 'El archivo no es un tema válido';

  @override
  String get themeDeleted => 'Tema eliminado';

  @override
  String get tokenBg => 'Fondo';

  @override
  String get tokenSurface1 => 'Superficie 1';

  @override
  String get tokenSurface2 => 'Superficie 2';

  @override
  String get tokenSurface3 => 'Superficie 3';

  @override
  String get tokenAccent => 'Acento';

  @override
  String get tokenAccentSoft => 'Acento suave';

  @override
  String get tokenOnAccent => 'Texto sobre el acento';

  @override
  String get tokenText => 'Texto';

  @override
  String get tokenTextMuted => 'Texto secundario';

  @override
  String get tokenTextFaint => 'Texto tenue';

  @override
  String get tokenHero => 'Fondo del reproductor';

  @override
  String get tokenError => 'Error';

  @override
  String get pickerHue => 'Tono';

  @override
  String get pickerSv => 'Saturación y brillo';

  @override
  String get pickerAlpha => 'Transparencia';

  @override
  String get pickerHex => 'Código de color';

  @override
  String get pickerInvalid => 'Código no válido';

  @override
  String get pickerRecent => 'Usados recientemente';

  @override
  String get contrastTextBg => 'Texto sobre fondo';

  @override
  String get contrastMutedSurface => 'Texto secundario sobre superficie';

  @override
  String get contrastOnAccent => 'Texto sobre el acento';

  @override
  String get contrastAccentBg => 'Acento sobre fondo';

  @override
  String get contrastDangerSurface => 'Peligro sobre superficie';

  @override
  String get themeBackground => 'Fondo de las páginas';

  @override
  String get bgSolid => 'Color liso';

  @override
  String get bgGradient => 'Degradado';

  @override
  String get bgImage => 'Imagen';

  @override
  String get bgGradientEnd => 'Color final';

  @override
  String get bgAngle => 'Dirección';

  @override
  String get bgPickImage => 'Elegir imagen…';

  @override
  String get bgRemoveImage => 'Quitar la imagen';

  @override
  String get bgDim => 'Oscurecimiento';

  @override
  String get bgBlur => 'Desenfoque';

  @override
  String get bgCoverBackdrop => 'Reproduciendo: tono de la carátula';

  @override
  String get blurredChrome => 'Barras difuminadas';

  @override
  String get blurredChromeHint => 'Dock y cabeceras con efecto cristal';

  @override
  String get bgImageFailed => 'No se pudo usar la imagen. Elige otra.';

  @override
  String themeCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '1 seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get exitSelection => 'Salir de la selección';

  @override
  String get bulkActions => 'Acciones';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas a la cola',
      one: '1 canción añadida a la cola',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas a «$name»',
      one: '1 canción añadida a «$name»',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added añadidas a «$name», $skipped ya estaban';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'Ya estaban todas en «$name»';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas a favoritos',
      one: '1 canción añadida a favoritos',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas de favoritos',
      one: '1 canción quitada de favoritos',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Añadir a favoritos';

  @override
  String get bulkRemoveFromFavorites => 'Quitar de favoritos';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Quitar $count canciones de la lista?',
      one: '¿Quitar 1 canción de la lista?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'Los archivos y la biblioteca no se tocan.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas',
      one: '1 canción quitada',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Quitar $count canciones de la biblioteca?',
      one: '¿Quitar 1 canción de la biblioteca?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'Los archivos ya no existen: solo desaparecen de la biblioteca (pierdes los favoritos y las listas de estas canciones).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas de la biblioteca',
      one: '1 canción quitada de la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count descargas iniciadas',
      one: '1 descarga iniciada',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started descargas iniciadas, $skipped ya en la biblioteca o en curso';
  }

  @override
  String get ytNothingToDownload =>
      'Ya están todos en la biblioteca o en curso';

  @override
  String get themeChiaro => 'Claro';

  @override
  String get settingsAccent => 'Color de acento';

  @override
  String get accentViola => 'Violeta';

  @override
  String get accentBlu => 'Azul';

  @override
  String get accentAcqua => 'Turquesa';

  @override
  String get accentVerde => 'Verde';

  @override
  String get accentAmbra => 'Ámbar';

  @override
  String get accentArancio => 'Naranja';

  @override
  String get accentRosa => 'Rosa';

  @override
  String get accentRosso => 'Rojo';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get onboardingStart => 'Empezar';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Página $page de $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page de $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Te damos la bienvenida a FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'Tu reproductor de música personal: sin cuenta y sin servidor. Tu música se queda en tu dispositivo.';

  @override
  String get onboardingFoldersTitle => 'Tu música';

  @override
  String get onboardingFoldersBody =>
      'Elige las carpetas donde guardas tus canciones. FreeKmusic solo las lee: no las modifica ni las mueve.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas añadidas',
      one: '1 carpeta añadida',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess =>
      'Permitir el acceso a los archivos de audio';

  @override
  String get onboardingAccessGranted => 'Acceso permitido';

  @override
  String get onboardingOnlineTitle => 'Funciones en línea';

  @override
  String get onboardingOnlineBody =>
      'Están activadas: enriquecen tus canciones con datos en línea. Puedes desactivarlas aquí o más tarde en Ajustes.';

  @override
  String get onboardingShareTitle => 'Descargas, Jam y compartir';

  @override
  String get onboardingYoutubeBody =>
      'Puedes descargar canciones de YouTube en tu dispositivo y escucharlas como el resto de tu música.';

  @override
  String get onboardingJamBody =>
      'Con una Jam escuchas la misma música junto con otro dispositivo de la misma red.';

  @override
  String get onboardingSendBody =>
      'Puedes enviar canciones a otros dispositivos cercanos con un PIN, sin pasar por Internet.';

  @override
  String get historyTitle => 'Historial';

  @override
  String get historyToday => 'Hoy';

  @override
  String get historyYesterday => 'Ayer';

  @override
  String get historyOff =>
      'El historial está desactivado: actívalo en Ajustes, Reproducción, Más opciones.';

  @override
  String get historyClear => 'Vaciar historial';

  @override
  String get historyClearTitle => '¿Vaciar el historial de este dispositivo?';

  @override
  String get historyClearBody =>
      'Se quitan todas las reproducciones, también de las estadísticas. Los favoritos, las listas y los contadores de las canciones se quedan. Tus otros dispositivos conservan su historial.';

  @override
  String get historyCleared => 'Historial vaciado';

  @override
  String get settingsRecordHistory => 'Recordar lo que escucho';

  @override
  String get settingsRecordHistoryHint =>
      'Se queda en el dispositivo. Si se apaga, no se añade nada más a la lista.';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsMonth => 'Mes';

  @override
  String get statsYear => 'Año';

  @override
  String get statsPrevious => 'Periodo anterior';

  @override
  String get statsNext => 'Periodo siguiente';

  @override
  String get statsEmpty => 'No hay reproducciones en este periodo.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones distintas',
      one: '1 canción distinta',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get statsTopTracks => 'Canciones más escuchadas';

  @override
  String get statsTopArtists => 'Artistas más escuchados';

  @override
  String get statsTopAlbums => 'Álbumes más escuchados';

  @override
  String get statsFavouriteHour => 'Hora favorita';

  @override
  String get statsFirstListen => 'Primera reproducción';

  @override
  String get statsYourMonth => 'Tu mes';

  @override
  String ruleWarning(String term) {
    return 'No entiendo «$term»: lo busco como texto.';
  }

  @override
  String get smartPlaylistNew => 'Nueva lista inteligente';

  @override
  String get smartPlaylistEdit => 'Editar lista inteligente';

  @override
  String get smartPlaylistLabel => 'Lista inteligente';

  @override
  String get smartName => 'Nombre';

  @override
  String get smartNameRequired => 'Escribe un nombre';

  @override
  String get smartNoRules =>
      'Sin reglas, la lista contiene toda la biblioteca.';

  @override
  String get smartSortBy => 'Ordenar por';

  @override
  String get smartSortMostPlayed => 'Más escuchadas';

  @override
  String get smartSortRandom => 'Al azar';

  @override
  String get smartTemplates => 'Plantillas';

  @override
  String get smartTplNever => 'Nunca escuchadas';

  @override
  String get smartTplRecent => 'Añadidas recientemente';

  @override
  String get smartTplTop => 'Las más escuchadas';

  @override
  String get smartTpl90s => 'Los años 90';

  @override
  String get smartConvert => 'Convertir en lista normal';

  @override
  String smartConverted(String name) {
    return 'Creada la lista «$name» con la lista actual';
  }

  @override
  String get smartAutoNote => 'La lista se actualiza sola.';

  @override
  String get duplicatesTitle => 'Duplicados';

  @override
  String get duplicatesExactBadge => 'Idénticos';

  @override
  String get duplicatesProbableBadge => 'Probables';

  @override
  String get duplicatesMerge => 'Unir';

  @override
  String get duplicatesNotDuplicates => 'No son duplicados';

  @override
  String get duplicatesDeleteListTitle => '¿Eliminar estos archivos?';

  @override
  String get duplicatesDeleteListBody =>
      'Se eliminarán del dispositivo y no se pueden recuperar. Las canciones que conservas se quedan donde están.';

  @override
  String get duplicatesDeleteContinue => 'Continuar';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar definitivamente $count archivos?',
      one: '¿Eliminar definitivamente 1 archivo?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Espacio liberado: $size. Esta acción no se puede deshacer.';
  }

  @override
  String get duplicatesDeleteGo => 'Eliminar definitivamente';

  @override
  String get duplicatesDeleteDoneTitle => 'Hecho';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos eliminados',
      one: '1 archivo eliminado',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos no eliminados:',
      one: '1 archivo no eliminado:',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count archivos sin tocar: son el mismo archivo que la canción conservada.',
      one:
          '1 archivo sin tocar: es el mismo archivo que la canción conservada.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'En Android solo se pueden eliminar archivos de las carpetas a las que la app tiene acceso.';

  @override
  String activityCleanup(int done, int total) {
    return 'Buscando duplicados: $done de $total';
  }

  @override
  String get unnamedPlaylist => 'Sin nombre';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ocultas excluidas',
      one: '1 oculta excluida',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Canciones ocultas';

  @override
  String hiddenTracksCount(int count) {
    return 'Canciones ocultas ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'No hay canciones ocultas';

  @override
  String get hiddenTracksHint =>
      'Los duplicados unidos no aparecen en la biblioteca. «Restaurar» los devuelve a su sitio.';

  @override
  String get hiddenRestore => 'Restaurar';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones restauradas',
      one: '1 canción restaurada',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Unir con…';

  @override
  String get albumMergeTitle => 'Unir álbumes';

  @override
  String albumMergeIntro(String name) {
    return 'Elige los álbumes que se unirán a «$name». Las canciones pasan a un solo álbum con el título y el artista que indiques; la portada sigue siendo la de «$name».';
  }

  @override
  String get albumMergeSearch => 'Buscar un álbum';

  @override
  String get albumMergeNone => 'No hay otros álbumes';

  @override
  String get albumFieldTitle => 'Título del álbum';

  @override
  String get albumFieldArtist => 'Artista del álbum';

  @override
  String get albumMergeAction => 'Unir álbumes';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count álbumes unidos en «$name»',
      one: '1 álbum unido en «$name»',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'Mover a un álbum nuevo…';

  @override
  String get moveToAlbumTitle => 'Mover a un álbum';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones irán',
      one: '1 canción irá',
    );
    return '$_temp0 al álbum indicado. Si ya existe, se unirán a él.';
  }

  @override
  String get moveToAlbumGo => 'Mover';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones movidas a «$name»',
      one: '1 canción movida a «$name»',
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
  String get playlistSourceTitle => 'Lista o canal de YouTube';

  @override
  String get playlistSourceLoading => 'Leyendo la lista de vídeos…';

  @override
  String get playlistSourceName => 'Nombre de la lista';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos',
      one: '1 vídeo',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos no disponibles (privados o eliminados)',
      one: '1 vídeo no disponible (privado o eliminado)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'Se muestran los primeros $count vídeos.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'Son $count vídeos: tardará $time.';
  }

  @override
  String get playlistSourceEmpty => 'Aquí no hay vídeos para descargar.';

  @override
  String playlistSourceGo(int count) {
    return 'Descargar en una lista ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Descargas iniciadas en la lista «$name»';
  }

  @override
  String get podcastsTitle => 'Podcasts';

  @override
  String podcastsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seguidos',
      one: '1 seguido',
      zero: '0 seguidos',
    );
    return '$_temp0';
  }

  @override
  String get podcastsEmpty => 'Todavía no sigues ningún podcast.';

  @override
  String get podcastRefreshAll => 'Actualizar todos';

  @override
  String get podcastRefresh => 'Actualizar';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios nuevos',
      one: '1 episodio nuevo',
      zero: 'Ningún episodio nuevo',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts sin actualizar',
      one: '1 podcast sin actualizar',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'Dirección del feed';

  @override
  String get podcastSubscribe => 'Seguir';

  @override
  String get podcastSearchHint => 'Busca un podcast por nombre';

  @override
  String get podcastSearchNone => 'No se ha encontrado ningún podcast';

  @override
  String podcastSubscribed(String name) {
    return 'Ahora sigues «$name»';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      one: '1 episodio',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count por escuchar';
  }

  @override
  String get podcastNoEpisodes => 'Ningún episodio.';

  @override
  String get podcastStateDownloaded => 'Descargado';

  @override
  String podcastStateDownloading(int percent) {
    return 'Descargando… $percent %';
  }

  @override
  String get podcastStateHeard => 'Escuchado';

  @override
  String podcastStateRemaining(String time) {
    return 'Faltan $time';
  }

  @override
  String get podcastMarkHeard => 'Marcar como escuchado';

  @override
  String get podcastMarkNotHeard => 'Marcar como no escuchado';

  @override
  String get podcastDeleteFile => 'Eliminar el archivo';

  @override
  String get podcastAutoDelete => 'Eliminar los episodios escuchados';

  @override
  String get podcastAutoDeleteNever => 'Nunca';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Eliminar podcast';

  @override
  String get podcastUnsubscribeTitle => '¿Eliminar el podcast?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El podcast y $count episodios descargados se eliminarán del dispositivo.',
      one: 'El podcast y 1 episodio descargado se eliminarán del dispositivo.',
      zero: 'El podcast se eliminará del dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Actualizado $when';
  }

  @override
  String get podcastNeverChecked => 'Nunca actualizado';

  @override
  String get podcastErrInvalidUrl => 'Eso no parece una dirección web válida.';

  @override
  String get podcastErrTooLarge => 'El feed es demasiado grande.';

  @override
  String get podcastErrNetwork =>
      'No se puede llegar al servidor. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get podcastErrNotFeed => 'Esa dirección no es un feed de podcast.';

  @override
  String get podcastErrUnsupportedFormat => 'Formato de audio no compatible.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'El episodio es demasiado grande o no hay espacio libre suficiente.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists nuevas',
      one: '1 playlist nueva',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actualizadas',
      one: '1 actualizada',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones que faltan',
      one: '1 canción que falta',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Las listas ya están sincronizadas';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas son más recientes aquí y se quedan como están',
      one: '1 lista es más reciente aquí y se queda como está',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'Las listas actualizadas sustituyen a las de este dispositivo.';

  @override
  String get syncTagNew => 'Nueva';

  @override
  String get syncTagUpdated => 'Actualizada';

  @override
  String get syncDetailRenamed => 'renombrada';

  @override
  String get syncDetailReordered => 'reordenada';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas',
      one: '1 canción quitada',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Pedir las canciones que faltan';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas sincronizadas',
      one: '1 lista sincronizada',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Dispositivos emparejados';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Huella $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Emparejado el $date';
  }

  @override
  String get trustedAutoAccept => 'Aceptar automáticamente';

  @override
  String get trustedAutoAcceptHint =>
      'Recibe canciones de este dispositivo sin preguntar.';

  @override
  String get trustedMine => 'Mi dispositivo';

  @override
  String get trustedMineHint =>
      'Las eliminaciones de listas, favoritos y canciones guardadas viajan solo entre mis dispositivos. Los archivos del disco nunca se eliminan.';

  @override
  String get trustedRevoke => 'Revocar';

  @override
  String trustedRevokeTitle(String name) {
    return '¿Revocar «$name»?';
  }

  @override
  String get trustedRevokeBody =>
      'Para enviar de nuevo sin PIN tendréis que emparejaros otra vez.';

  @override
  String get carMode => 'Modo coche';

  @override
  String get carExit => 'Salir';

  @override
  String get carKeepAwake => 'Pantalla siempre encendida';

  @override
  String get carPlaylists => 'Listas';

  @override
  String get carNothing => 'Nada en reproducción';

  @override
  String get updateCheck => 'Buscar actualizaciones';

  @override
  String get updateCheckHint =>
      'Pregunta a GitHub por la última versión, solo cuando lo pides.';

  @override
  String get updateOnStart => 'Comprobar al iniciar';

  @override
  String get updateOnStartHint =>
      'Como máximo una vez al día. Si hay una versión nueva, puedes actualizar desde el aviso.';

  @override
  String get updateChecking => 'Comprobando…';

  @override
  String updateAvailable(String version) {
    return 'Hay una versión $version disponible';
  }

  @override
  String updateUpToDate(String version) {
    return 'Tienes la última versión ($version)';
  }

  @override
  String get updateRateLimited => 'GitHub pide esperar: inténtalo más tarde.';

  @override
  String get updateFailed =>
      'No puedo leer la última versión. Revisa la conexión.';

  @override
  String get updateDo => 'Actualizar';

  @override
  String get updateFromBrowser => 'Descargar desde el navegador';

  @override
  String updateProgress(int done, int total) {
    return '$done de $total MB';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'Estás usando datos móviles. El archivo pesa $size MB: ¿descargarlo?';
  }

  @override
  String get updateDownload => 'Descargar';

  @override
  String get updateInterruptedTitle => 'Descarga interrumpida';

  @override
  String get updateInterruptedBody =>
      'Falta la conexión. La app se queda como está.';

  @override
  String get updateCorruptTitle => 'Archivo dañado';

  @override
  String get updateCorruptBody =>
      'El archivo descargado no coincide con el de la Release y se ha eliminado.';

  @override
  String get updateSignatureTitle => 'Firma no válida';

  @override
  String get updateSignatureBody =>
      'El archivo descargado no tiene una firma válida de FreeKmusic: no se ha instalado y se ha eliminado.';

  @override
  String get updateDifferentSignerTitle => 'Firma distinta';

  @override
  String get updateDifferentSignerBody =>
      'Esta copia de la app no viene de la Release de GitHub (compilación de prueba o de depuración): Android no puede actualizarla. Desinstálala e instala la versión de la Release.';

  @override
  String get updateInstallFailed => 'No se pudo iniciar la instalación.';

  @override
  String get updatePermissionBody =>
      'Permite que FreeKmusic instale apps: se abre el ajuste de Android y luego vuelves aquí.';

  @override
  String get updateInstalling => 'Instalando…';

  @override
  String get backupCreate => 'Crear copia';

  @override
  String get backupCreateHint =>
      'Listas, favoritos, letras y ediciones en un zip. Sin música.';

  @override
  String get backupRestore => 'Restaurar desde copia';

  @override
  String get backupRestoreHint =>
      'Sustituye esta biblioteca o une los datos de otro dispositivo.';

  @override
  String get backupCreating => 'Creando la copia…';

  @override
  String get backupSaved => 'Copia guardada';

  @override
  String get backupFailed =>
      'La copia ha fallado. Inténtalo de nuevo o revisa el espacio libre.';

  @override
  String get restoreTitle => 'Restaurar desde copia';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'Del $date, app $version, $tracks canciones, $playlists listas';
  }

  @override
  String get restoreReplace => 'Sustituir todo (mismo dispositivo)';

  @override
  String get restoreMerge => 'Unir a esta biblioteca';

  @override
  String get restoreMergeHint =>
      'Añade favoritos, listas, letras y ediciones a las canciones que encuentra. No elimina nada.';

  @override
  String get restoreReplaceConfirmTitle => '¿Sustituir toda la biblioteca?';

  @override
  String get restoreReplaceConfirmBody =>
      'En el próximo inicio los datos de esta app serán los de la copia. Los actuales quedan en una copia de seguridad junto a la base de datos.';

  @override
  String get restoreReplaceGo => 'Sustituir';

  @override
  String get restoreNotBackup =>
      'Este archivo no es una copia de FreeKmusic que pueda leer.';

  @override
  String get restoreRestartNeeded =>
      'Listo: cierra la app y ábrela de nuevo para terminar la restauración.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Unión hecha: $recognized canciones reconocidas, $missing no encontradas, $playlists listas creadas, $favorites favoritos añadidos.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones añadidas al historial',
      one: '1 reproducción añadida al historial',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas inteligentes añadidas',
      one: '1 lista inteligente añadida',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pódcasts añadidos',
      one: '1 pódcast añadido',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones sin enlazar',
      one: '1 reproducción sin enlazar',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temas personalizados no añadidos: límite alcanzado',
      one: '1 tema personalizado no añadido: límite alcanzado',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'No se puede leer la base de datos de la copia: historial, listas inteligentes y pódcasts no se unieron.';

  @override
  String get restoreNotFound => 'Canciones no encontradas';

  @override
  String get restoreCopyList => 'Copiar lista';

  @override
  String get restoreFailed =>
      'La restauración ha fallado. Prueba con otra copia.';

  @override
  String get exportAllPlaylists => 'Exportar todas las listas';

  @override
  String get shareErrIdentity =>
      'La identidad de este dispositivo ha cambiado: quítalo de los de confianza y empareja de nuevo.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (de confianza)';
  }

  @override
  String get pairAction => 'Emparejar';

  @override
  String pairPinTitle(String name) {
    return 'Emparejar con $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Escribe el PIN de 6 cifras que aparece en $name.';
  }

  @override
  String pairPinWrong(int count) {
    return 'PIN incorrecto. Intentos restantes: $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Huella: $fingerprint';
  }

  @override
  String get pairCompare =>
      'Comprueba que la huella sea la misma en la otra pantalla.';

  @override
  String pairRequestTitle(String name) {
    return '$name quiere emparejarse';
  }

  @override
  String get pairRequestBody =>
      'Escribe este PIN en el otro dispositivo y toca Confirmar.';

  @override
  String get pairConfirm => 'Confirmar';

  @override
  String pairDone(String name) {
    return 'Emparejado con $name';
  }

  @override
  String get pairBlocked =>
      'Demasiados intentos fallidos: inténtalo más tarde.';

  @override
  String get pairRejected => 'Emparejamiento rechazado.';

  @override
  String get pairExpired => 'La solicitud caducó: inténtalo de nuevo.';

  @override
  String get pairFailed =>
      'El emparejamiento ha fallado. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get syncDevice => 'Sincronizar listas';

  @override
  String get syncUnreachable =>
      'El dispositivo no está visible en la red local.';

  @override
  String get syncFailed => 'La sincronización ha fallado. Inténtalo de nuevo.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Solicitud enviada: $count canciones en camino',
      one: 'Solicitud enviada: 1 canción en camino',
      zero: 'Ninguna de las canciones está en el otro dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Traducir';

  @override
  String get translateLyricsFrom => 'Idioma de la letra';

  @override
  String get translateLyricsHint =>
      'Se traduce en el teléfono, no se envía ningún texto por la red.';

  @override
  String get translateRemove => 'Mostrar solo el original';

  @override
  String translateDownloadTitle(String language) {
    return '¿Descargar el modelo $language?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'Unos $mb MB por idioma, mejor con Wi-Fi. Se descarga una sola vez y luego funciona también sin conexión.';
  }

  @override
  String get translateDownload => 'Descargar';

  @override
  String translateDownloading(String language) {
    return 'Descargando el modelo $language…';
  }

  @override
  String get translateDownloadFailed =>
      'Modelo no descargado. Revisa la conexión y el espacio.';

  @override
  String get translateFailed =>
      'No se pudo traducir. Revisa la conexión e inténtalo de nuevo.';

  @override
  String get translateSameLanguage => 'La letra ya está en este idioma.';

  @override
  String get translationModels => 'Modelos de traducción';

  @override
  String get scanCode => 'Escanear código';

  @override
  String get scanTitle => 'Apunta al código QR';

  @override
  String get scanNotCodecore => 'Este código no es de FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'Hace falta el permiso de la cámara para leer el código.';

  @override
  String get scanOpenSettings => 'Abrir ajustes';

  @override
  String get ownFingerprint => 'Código de control de este dispositivo';

  @override
  String get ownFingerprintHint =>
      'Compárala con la que aparece en la otra pantalla al emparejar.';

  @override
  String get writeTagsToFiles =>
      'Guardar los cambios dentro de los archivos de música';

  @override
  String get writeTagsToFilesHint =>
      'El título, artista, álbum, año, género y pista editados aquí se escriben también en archivos MP3, FLAC, M4A y OGG. Se conserva el original de cada archivo. Desactivado de serie.';

  @override
  String get writeTagsAfterDownload =>
      'Escribir las etiquetas en los archivos descargados';

  @override
  String get writeTagsAfterDownloadHint =>
      'Solo en los archivos que FreeKmusic ha descargado o recibido. El ISRC se queda en la app.';

  @override
  String get writeTagsWarnTitle => '¿Escribir los cambios en los archivos?';

  @override
  String get writeTagsWarnBody =>
      'Al guardar un cambio, las etiquetas se reescriben también en el archivo de música (MP3, FLAC, M4A, OGG). Se trabaja sobre una copia, se comprueba el resultado y el archivo se sustituye solo si todo coincide; antes el original se guarda en «Copias de los archivos antes del cambio» (las últimas 200 o 2 GB). La carátula, las letras y el ReplayGain no se tocan. Antes de activarlo conviene hacer una copia de seguridad de la biblioteca (Ajustes, Copia de seguridad).';

  @override
  String get writeTagsEnable => 'Activar';

  @override
  String get tagsAlsoInFile => 'Escribir también en el archivo';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'Formato no modificable ($format): solo cambia la biblioteca';
  }

  @override
  String get tagsNoWriteReadOnly =>
      'Archivo de solo lectura: solo cambia la biblioteca';

  @override
  String get tagsNoWriteMissing =>
      'Archivo no encontrado: solo cambia la biblioteca';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos no se modificaron',
      one: '1 archivo no se modificó',
    );
    return 'Guardado en la biblioteca, pero $_temp0: $reason';
  }

  @override
  String get tagReasonUnsupported => 'formato no admitido';

  @override
  String get tagReasonNotFound => 'archivo no encontrado';

  @override
  String get tagReasonReadOnly => 'archivo de solo lectura';

  @override
  String get tagReasonVerifyFailed =>
      'falló la comprobación tras escribir, el archivo quedó como estaba';

  @override
  String get tagReasonWriteFailed =>
      'falló la escritura, el archivo quedó como estaba';

  @override
  String get tagReasonBackupFailed =>
      'no se pudo copiar el original, el archivo quedó como estaba';

  @override
  String get tagReasonIoError => 'error de disco o de permisos';

  @override
  String get tagBackupsTitle => 'Copias de los archivos antes del cambio';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copias de los archivos antes del cambio ($count)',
      one: 'Copias de los archivos antes del cambio (1)',
      zero: 'Copias de los archivos antes del cambio',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty =>
      'Sin copias: aún no se ha reescrito ningún archivo.';

  @override
  String get tagBackupRestore => 'Restaurar original';

  @override
  String tagBackupRestoreBody(String name) {
    return 'El archivo «$name» vuelve a como estaba antes del cambio. La biblioteca conserva los cambios hechos en la app.';
  }

  @override
  String get tagBackupRestored => 'Original restaurado';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'No se pudo restaurar: $reason';
  }

  @override
  String get tagBackupDelete => 'Eliminar copia';

  @override
  String get tagBackupDeleteBody =>
      'Ya no podrás devolver el archivo a como estaba antes del cambio.';

  @override
  String get tagBackupDeleted => 'Copia eliminada';

  @override
  String get deleteFromDevice => 'Eliminar del dispositivo';

  @override
  String deleteTrackTitle(String title) {
    return '¿Eliminar «$title»?';
  }

  @override
  String get deleteTrackBody =>
      'El archivo se elimina del dispositivo y la canción desaparece de la biblioteca, las listas, los favoritos y el historial. No se puede deshacer.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count canciones?',
      one: '¿Eliminar 1 canción?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'Los archivos se eliminan del dispositivo y las canciones desaparecen de la biblioteca, las listas, los favoritos y el historial. No se puede deshacer.';

  @override
  String get deleteConfirm => 'Eliminar';

  @override
  String get trackDeleted => 'Canción eliminada';

  @override
  String trackDeleteFailed(String reason) {
    return 'No se pudo eliminar el archivo: $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones eliminadas',
      one: '1 canción eliminada',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones eliminadas',
      one: '1 canción eliminada',
    );
    return '$_temp0, $failed sin eliminar';
  }

  @override
  String get trackDeleteRefused => 'Android no permitió eliminar el archivo';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Búsqueda iniciada para $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas de la lista',
      one: '1 canción quitada de la lista',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Segunda opinión: $done de $total';
  }

  @override
  String get secondOpinionLogTitle => 'Segunda opinión';

  @override
  String get secondOpinionLogEmpty => 'Ninguna canción comprobada';

  @override
  String get secondOpinionConfirmed => 'Confirmado, nada que añadir';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Confirmado, añadido: $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'No confirmado';

  @override
  String get secondOpinionNetwork => 'Red no disponible, para reintentar';

  @override
  String get secondOpinionThrottled => 'YouTube Music pidió ir más despacio';

  @override
  String get sourceYoutubeMusic => 'Fuente: YouTube Music';

  @override
  String get curiositySourceDiscogs => 'Del álbum, de Discogs';

  @override
  String get navMemory => 'Almacenamiento';

  @override
  String get memoryMusicLabel => 'Música';

  @override
  String get memoryOtherLabel => 'Otros';

  @override
  String get memoryFreeLabel => 'Libre';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free libres de $total';
  }

  @override
  String get memoryPlaylists => 'Listas';

  @override
  String get memoryPlaylistsNote =>
      'Una canción en varias listas cuenta en cada una, así que la suma puede superar el total.';

  @override
  String get memoryByFormat => 'Formatos';

  @override
  String get memoryByFolder => 'Carpetas';

  @override
  String get memoryNoFolder => 'Fuera de las carpetas';

  @override
  String get memoryHeaviest => 'Los más pesados';

  @override
  String get memoryHeaviestTracks => 'Canciones';

  @override
  String get memoryHeaviestAlbums => 'Álbumes';

  @override
  String get memoryNeverPlayed => 'Nunca escuchadas';

  @override
  String get memoryNeverPlayedHint =>
      'Canciones sin una sola reproducción. Selecciona algunas para eliminarlas del dispositivo.';

  @override
  String get memoryNeverPlayedNone => 'Has escuchado toda tu música';

  @override
  String get memoryAppData => 'Datos de la app';

  @override
  String get memoryCovers => 'Carátulas';

  @override
  String get memoryDatabase => 'Biblioteca';

  @override
  String get memoryImageMemory => 'Imágenes en memoria';

  @override
  String get memoryJamCache => 'Caché de Jam';

  @override
  String get memorySearchCache => 'Caché de búsquedas';

  @override
  String get memoryCatalogCache => 'Catálogo en línea';

  @override
  String get memoryBlurCopies => 'Fondos desenfocados';

  @override
  String get memoryTagBackups => 'Copias de los archivos antes del cambio';

  @override
  String get memoryLog => 'Archivo de diagnóstico';

  @override
  String get memoryPodcasts => 'Episodios de podcast';

  @override
  String memoryCleared(String size) {
    return '$size liberados';
  }

  @override
  String memoryClearedJamKept(String size) {
    return '$size liberados. La caché de Jam está en uso y no se ha tocado';
  }

  @override
  String get memoryClearFailed =>
      'No se pudo vaciar la caché. Inténtalo de nuevo.';

  @override
  String get memoryOfMusic => 'de música';

  @override
  String get memoryShowAll => 'Mostrar todos';

  @override
  String get memoryCache => 'Caché';

  @override
  String get memoryCacheHint => 'Imágenes, búsquedas, Jam';

  @override
  String get memoryDatabaseHint =>
      'La base de datos con canciones y reproducciones';

  @override
  String get memoryTagBackupsHint => 'Antes de cada cambio en los archivos';

  @override
  String get memoryTinyNote => 'Los datos de menos de 1 MB no se muestran.';

  @override
  String get memoryTools => 'Herramientas';

  @override
  String get memoryUnavailable => 'No disponible';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Artista, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Sin conexión, datos del $date';
  }

  @override
  String get ytmArtistNotFound => 'Artista no encontrado';

  @override
  String get ytmPageUnreadable =>
      'No se puede leer la página (YouTube cambió algo)';

  @override
  String get ytmArtistUnreadable =>
      'No se puede leer la página del artista (YouTube cambió algo)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Buscar canciones de $name';
  }

  @override
  String get ytmInYourLibrary => 'En tu biblioteca';

  @override
  String get ytmAbout => 'Información';

  @override
  String get ytmMore => 'Más';

  @override
  String get ytmLess => 'Menos';

  @override
  String get ytmDownloadAlbum => 'Descargar álbum';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return '¿Descargar «$album»?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks canciones',
      one: '1 canción',
    );
    return '$_temp0, $duration, unos $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ya están en la biblioteca y se enlazarán',
      one: '1 canción ya está en la biblioteca y se enlazará',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Importación «$name» iniciada';
  }

  @override
  String get ytmShowImport => 'Mostrar';

  @override
  String get ytmOnYoutubeMusic => 'En YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Artista en YouTube Music';

  @override
  String get ytmSearchingArtist => 'Buscando en YouTube Music…';

  @override
  String get ytmPickArtist => '¿Qué artista?';

  @override
  String get ytmArtistNone => 'No se encontró ningún artista en YouTube Music';

  @override
  String get suggestedBadge => 'Sugerido';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Sugerido: parecido a «$seed»';
  }

  @override
  String get suggestionDownloadStarted => 'Descarga iniciada';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'Lo descargo y lo añado a «$name»';
  }

  @override
  String get dislikesTitle => 'Canciones y artistas excluidos';

  @override
  String get dislikesHint =>
      'Lo que no quieres entre las sugerencias. Las canciones solo vuelven si se parecen mucho a lo que escuchas; los artistas, nunca.';

  @override
  String dislikesTracksTab(int count) {
    return 'Canciones $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Artistas $count';
  }

  @override
  String get dislikesEmptyTracks => 'Ninguna canción excluida';

  @override
  String get dislikesEmptyArtists => 'Ningún artista excluido';

  @override
  String get dislikesEmptyHint =>
      'Cuando tocas «No me gusta» en una sugerencia, aparece aquí y puedes quitarla.';

  @override
  String get dislikesRemove => 'Quitar';

  @override
  String dislikesRemoveLabel(String name) {
    return 'Quitar «$name» de No me gusta';
  }

  @override
  String dislikesRemoved(String name) {
    return '«$name» quitado de No me gusta';
  }

  @override
  String get dislikesTileHint => 'Los que marcaste con «No me gusta»';

  @override
  String get suggestionDislike => 'No me gusta';

  @override
  String get suggestionDisliked => 'No te lo sugeriré más';

  @override
  String get removeFromQueueAction => 'Quitar de la cola';

  @override
  String get shuffleModeOff => 'Aleatorio: desactivado';

  @override
  String get shuffleModeOn => 'Aleatorio: activado';

  @override
  String get shuffleModePlus =>
      'Casuale+: activado (mantén pulsado para ajustes)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'Se activa desde el botón aleatorio (tercer toque). No disponible para álbumes en streaming, Jam y radio';

  @override
  String shufflePlusEvery(int n) {
    return 'Una sugerencia cada $n canciones';
  }

  @override
  String get shufflePlusData =>
      'Consumo estimado: unos 15 MB por hora con una sugerencia cada 4 canciones.';

  @override
  String get shufflePlusActive =>
      'Activo: las sugerencias llegan mientras escuchas.';

  @override
  String get shufflePlusOff => 'Desactivado: el aleatorio sigue normal.';

  @override
  String get shufflePlusBlockJam => 'No activo durante una Jam';

  @override
  String get shufflePlusBlockShort =>
      'Necesita una lista de al menos 5 canciones';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp no disponible';

  @override
  String get shufflePlusBlockMetered => 'En pausa: datos móviles';

  @override
  String get shufflePlusBlockStopped =>
      'Apagado hasta reiniciar: demasiados errores de reproducción';

  @override
  String get shufflePlusBlockOnline =>
      'No disponible para un álbum en streaming';

  @override
  String get shufflePlusBlockRadio => 'No disponible con la radio';

  @override
  String get shufflePlusNoticeRateLimited =>
      'YouTube pide ir más despacio: sugerencias en pausa durante 15 minutos';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Demasiados errores de reproducción: sugerencias apagadas hasta reiniciar';

  @override
  String get suggestionsRecentTitle => 'Sugeridos recientes';

  @override
  String get suggestionsRecentEmpty =>
      'Aún no hay sugerencias. Aparecen aquí cuando usas Casuale+.';

  @override
  String get suggestionsClear => 'Vaciar sugerencias';

  @override
  String get suggestionsClearBody =>
      'Olvida las sugerencias y los «No me gusta»: podrán volver.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'parecido a «$seed», $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'En la cola';

  @override
  String get suggestionOutcomeSkipped => 'Saltado';

  @override
  String get suggestionOutcomeHeard => 'Escuchado';

  @override
  String get suggestionOutcomeDownloaded => 'Descargado';

  @override
  String get suggestionOutcomeDisliked => 'No me gusta';

  @override
  String get memorySuggestions => 'Sugeridos de Casuale+';

  @override
  String searchOnline(String query) {
    return 'Buscar «$query» en línea';
  }

  @override
  String get onlineBestResults => 'Mejores resultados';

  @override
  String onlineOthersChip(int count) {
    return 'Otros resultados ($count)';
  }

  @override
  String get onlineNoneSure => 'Ningún resultado seguro';

  @override
  String get onlineInLibrary => 'En tu biblioteca';

  @override
  String onlineShowAllCount(int count) {
    return 'Mostrar todo ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Canciones de $artist';
  }

  @override
  String get onlineFilterAll => 'Todas';

  @override
  String onlineFromSource(String source) {
    return 'De $source';
  }

  @override
  String get onlineAlsoVideo => 'también como vídeo';

  @override
  String get onlineListenVideo => 'Escuchar el vídeo';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source pide una pausa: resultados solo de $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source no respondió: resultados solo de $other';
  }

  @override
  String get radioTitle => 'Radio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras guardadas',
      one: '1 emisora guardada',
      zero: 'Ninguna emisora guardada',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Buscar una emisora';

  @override
  String radioOnlyCountry(String country) {
    return 'Solo $country';
  }

  @override
  String get radioMine => 'Emisoras guardadas';

  @override
  String get radioNearYou => 'Cerca de mí';

  @override
  String get radioGenres => 'Géneros';

  @override
  String get radioTopListened => 'Las más escuchadas';

  @override
  String get radioChooseRegion => 'Elige la región';

  @override
  String get radioRegionHint =>
      'Las emisoras cercanas salen del país y la región que elijas: la app no usa tu ubicación.';

  @override
  String radioCountryChip(String country) {
    return 'País: $country';
  }

  @override
  String get radioChooseCountry => 'Elige el país';

  @override
  String radioOfflineList(String date) {
    return 'Sin conexión, lista del $date';
  }

  @override
  String get radioLoadFailed => 'No se pudieron cargar las emisoras';

  @override
  String get radioNoResults => 'No se encontró ninguna emisora';

  @override
  String get radioResults => 'Resultados';

  @override
  String get radioSave => 'Guardar emisora';

  @override
  String get radioUnsave => 'Quitar de emisoras guardadas';

  @override
  String get radioSavedDone => 'Emisora guardada';

  @override
  String get radioRemovedDone => 'Emisora quitada';

  @override
  String get radioNotResponding => 'no responde';

  @override
  String get radioLive => 'En directo';

  @override
  String get reasonRadioUnavailable => 'la emisora no responde';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb MB por hora';
  }

  @override
  String get radioSite => 'Sitio de la emisora';

  @override
  String get radioSiteCopied => 'Dirección del sitio copiada';

  @override
  String get radioSearchSong => 'Buscar esta canción';

  @override
  String get radioRenameTitle => 'Nombre de la emisora';

  @override
  String get radioMobileNotice => 'La radio usa unos 1 MB de datos por minuto.';

  @override
  String get radioAddAddress => 'Añadir por dirección';

  @override
  String get radioAddName => 'Nombre';

  @override
  String get radioAddUrl => 'Dirección del stream';

  @override
  String get radioAddTest => 'Probar 10 segundos';

  @override
  String get radioAddTesting => 'Probando… si la oyes, puedes guardarla.';

  @override
  String get radioLinkEmpty => 'Escribe la dirección del stream';

  @override
  String get radioLinkNotAnAddress =>
      'No parece una dirección: escríbela completa, por ejemplo https://…';

  @override
  String get radioLinkBadScheme =>
      'La dirección debe empezar por http:// o https://';

  @override
  String get radioLinkNoEntries =>
      'El archivo no contiene ninguna dirección que reproducir';

  @override
  String get radioLinkTooBig =>
      'El archivo es demasiado grande para ser una lista de emisoras';

  @override
  String get radioLinkFetchFailed =>
      'No se pudo descargar el archivo. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get radioReorder => 'Arrastra para reordenar';

  @override
  String get radioReorderFailed =>
      'No se pudo guardar el nuevo orden. Inténtalo de nuevo.';

  @override
  String get memoryRadio => 'Radio (listas de emisoras)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Rock clásico';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Clásica';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Electrónica';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip hop';

  @override
  String get radioGenreLoFi => 'Lo-fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => 'Años 60';

  @override
  String get radioGenreSeventies => 'Años 70';

  @override
  String get radioGenreEighties => 'Años 80';

  @override
  String get radioGenreNineties => 'Años 90';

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
  String get radioGenreNews => 'Noticias';

  @override
  String get radioGenreTalk => 'Tertulia';

  @override
  String get radioGenreSports => 'Deportes';

  @override
  String get newReleasesTitle => 'Novedades';

  @override
  String get releasesTopArtists =>
      'Seguir automáticamente a los más escuchados';

  @override
  String get releasesTopArtistsHint =>
      'Los 15 artistas más escuchados de los últimos 90 días, buscados en YouTube Music.';

  @override
  String get releasesNotify => 'Avisos de novedades';

  @override
  String get releasesNotifyHint =>
      'Como máximo una al día, en Android y en el ordenador.';

  @override
  String get releasesTopCardTitle =>
      '¿Quieres saber cuándo publican música nueva tus artistas más escuchados?';

  @override
  String get releasesTopCardYes => 'Activar';

  @override
  String get releasesTopCardNo => 'No, gracias';

  @override
  String get releasesCheckNow => 'Comprobar ahora';

  @override
  String releasesLastCheck(String when) {
    return 'Última comprobación: $when';
  }

  @override
  String get releasesNeverChecked => 'Nunca comprobado';

  @override
  String releasesPaused(String time) {
    return 'YouTube pide una pausa: reintento a las $time';
  }

  @override
  String get releasesChecking => 'Comprobando…';

  @override
  String get releasesCheckNone => 'Sin novedades';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novedades',
      one: '1 novedad',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'No se puede comprobar ahora: sin red o sin artistas seguidos.';

  @override
  String get releasesChanged =>
      'YouTube Music cambió de formato: reintento en la próxima ronda.';

  @override
  String get releasesEmpty =>
      'Sin novedades en los últimos 90 días. Abre la página de un artista y toca «Seguir».';

  @override
  String get releasesAllArtists => 'Todos';

  @override
  String get releasesFollowedLibrary => 'Artistas seguidos';

  @override
  String get followedEmpty =>
      'Aún no sigues a ningún artista. Abre la página de un artista y toca «Seguir».';

  @override
  String get followAction => 'Seguir';

  @override
  String get followingAction => 'Siguiendo';

  @override
  String followStopTitle(String name) {
    return '¿Dejar de seguir a $name?';
  }

  @override
  String get followStopBody => 'Ya no recibirás sus novedades.';

  @override
  String get followStop => 'Dejar de seguir';

  @override
  String followedNow(String name) {
    return 'Ahora sigues a $name';
  }

  @override
  String get followMute => 'Silenciar avisos';

  @override
  String get followUnmute => 'Reactivar avisos';

  @override
  String get followedTopListened => 'Más escuchado';

  @override
  String get followedToConfirm => 'Por confirmar';

  @override
  String get followedNotFound => 'No encontrado';

  @override
  String get followedRetry => 'Reintentar';

  @override
  String get releaseAlbumPlain => 'Álbum';

  @override
  String get releaseSinglePlain => 'Sencillo';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count versiones más',
      one: 'y 1 versión más',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Comprobando novedades';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'Novedad: $title de $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count novedades: $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count novedades: $a y $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count novedades: $a, $b y $others más';
  }

  @override
  String get releaseNotifyShow => 'Mostrar';

  @override
  String get reportIssue => 'Informar de un problema';

  @override
  String get reportIssueHint => 'Abre GitHub con el texto ya preparado';

  @override
  String get reportKindBug => 'Fallo';

  @override
  String get reportKindIdea => 'Idea';

  @override
  String get reportTitleLabel => 'Título';

  @override
  String get reportDescLabel => 'Descripción';

  @override
  String reportDescHelper(int n) {
    return 'Qué pasó y cómo reproducirlo (al menos $n caracteres)';
  }

  @override
  String get reportAttach => 'Adjuntar información técnica';

  @override
  String get reportAttachPreview => 'Se enviará exactamente esto:';

  @override
  String get reportOpen => 'Abrir en GitHub';

  @override
  String get reportCopy => 'Copiar texto';

  @override
  String get reportCopied => 'Texto copiado';

  @override
  String get reportGithubNote =>
      'Hace falta una cuenta de GitHub; sin ella, copia el texto y envíalo como prefieras.';

  @override
  String get reportOpenFailed =>
      'No se pudo abrir el navegador: el texto se copió';

  @override
  String get reportSend => 'Enviar';

  @override
  String get reportSending => 'Enviando';

  @override
  String get reportSent => 'Informe enviado, gracias. Lo encuentras aquí:';

  @override
  String get reportOpenSent => 'Abrir el informe';

  @override
  String get reportSendFailed =>
      'No se pudo enviar. Copia el texto o ábrelo en GitHub.';

  @override
  String get reportLogShortened =>
      'El diagnóstico se acortó para ajustarse a los límites de envío.';

  @override
  String get reportSendRateLimited =>
      'Demasiados envíos recientes: vuelve a intentarlo en una hora o copia el texto.';

  @override
  String get reportSendUnsure =>
      'Sin respuesta: puede que el informe ya haya llegado. Compruébalo en GitHub antes de volver a intentarlo, o copia el texto.';

  @override
  String get reportAnonNote =>
      'Envío anónimo: crea al instante una incidencia pública en GitHub; el servicio intermediario ve tu dirección IP (GitHub no), sin necesidad de cuenta.';

  @override
  String reportWhyDisabled(int n) {
    return 'Para enviar, escribe un título y una descripción de al menos $n caracteres.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'Para copiar, escribe un título y una descripción de al menos $n caracteres.';
  }

  @override
  String get reportNoLog =>
      'Sin avisos ni errores recientes en el Archivo de diagnóstico';

  @override
  String get iconAskTitle => '¿Cambiar también el icono de la app?';

  @override
  String get iconProblems =>
      'El icono cambia cuando sales de la app. Posibles problemas:\n• el launcher puede tardar unos segundos en actualizarlo, o mostrar un momento dos iconos o ninguno;\n• en algunos launchers el icono de la pantalla de inicio se quita o se mueve y hay que volver a ponerlo a mano (los widgets se quedan);\n• los accesos directos de inicio creados con el icono anterior pueden dejar de funcionar;\n• la app puede desaparecer un momento de las apps recientes;\n• rara vez Android cierra la app y la música se para.\nEn el ordenador el icono no cambia.';

  @override
  String get iconChange => 'Cambiar el icono';

  @override
  String get iconKeep => 'Dejarlo como está';

  @override
  String get iconDontAsk => 'No volver a preguntar';

  @override
  String get iconFollowTitle => 'El icono de la app cambia de color';

  @override
  String get iconFollowSubtitle =>
      'El icono sigue el tema y el color cuando sales de la app';

  @override
  String get exportifySyncTitle => 'Sincronizar desde Spotify';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added nuevas, −$removed quitadas';
  }

  @override
  String get exportifySyncNew => 'Lista nueva';

  @override
  String get exportifySyncChoose => 'Por elegir';

  @override
  String get exportifySyncNoChanges => 'Sin cambios';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos omitidos: no son listas legibles',
      one: '1 archivo omitido: no es una lista legible',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sincronizar $n listas',
      one: 'Sincronizar 1 lista',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n listas sincronizándose: sigue el avance en Actividad';
  }

  @override
  String get exportifySyncEmpty => 'No hay listas en el ZIP';

  @override
  String get exportifySyncPickTitle => 'Elige la lista';

  @override
  String get csvImportOpenExportify => 'Abrir exportify.net';

  @override
  String get csvImportOpenFailed => 'No se puede abrir el navegador';

  @override
  String get exportifySyncFailed =>
      'La sincronización ha fallado. Revisa el ZIP e inténtalo de nuevo.';

  @override
  String get exportifySyncEntryFailed => 'No se puede leer esta lista';

  @override
  String get exportifySyncLoadFailed => 'No se pueden leer las listas del ZIP';

  @override
  String get deezerMeta => 'Carátulas y números de pista de Deezer';

  @override
  String get deezerMetaHint =>
      'Solo datos (carátulas, números de pista), nunca música';

  @override
  String get deezerMetaNote =>
      'Uso privado y no comercial. Las condiciones de Deezer prohíben promover la descarga no autorizada, y FreeKmusic descarga de YouTube: el riesgo es tuyo.';

  @override
  String get acoustId => 'Reconocer las canciones por el sonido';

  @override
  String get acoustIdHint => 'Solo se envía la huella del tema, nunca el audio';

  @override
  String get settingsSpinCover => 'Carátula giratoria';

  @override
  String get settingsSpinCoverHint => 'En el reproductor, como un disco';

  @override
  String get themeLowContrastWarning =>
      'Algunos colores de texto se leen mal sobre el fondo (menos de 4,5:1). El tema se queda como está.';

  @override
  String get streamCacheTitle => 'Espacio para el streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used de $limit';
  }

  @override
  String get streamCacheClear => 'Vaciar';

  @override
  String get streamCacheCleared => 'Caché de streaming vaciada';

  @override
  String get playerLoading => 'Cargando…';

  @override
  String get karaokeVideoLabel => 'Vídeo de karaoke';

  @override
  String get karaokeVideoLoading => 'Cargando el vídeo…';

  @override
  String get karaokeVideoFailed => 'Vídeo no disponible: solo suena la base.';

  @override
  String get addedToLibrary => 'Añadida a la biblioteca';

  @override
  String get promoteNoSpace =>
      'No hay espacio suficiente para descargar la canción';

  @override
  String get promoteFailed =>
      'No se pudo mover la canción. Inténtalo de nuevo.';

  @override
  String get creditsDetails => 'Autores y productores de las canciones';

  @override
  String get creditsDetailsHint =>
      'Autores, productores y detalles de las canciones';

  @override
  String get creditsDetailsNote => 'Usa también una API no oficial de Deezer';

  @override
  String get creditRoleVocals => 'Voz';

  @override
  String get creditRoleBackingVocals => 'Coros';

  @override
  String get creditRoleGuitar => 'Guitarra';

  @override
  String get creditRoleBassGuitar => 'Bajo';

  @override
  String get creditRoleDrums => 'Batería';

  @override
  String get creditRoleKeyboard => 'Teclados';

  @override
  String get creditRolePiano => 'Piano';

  @override
  String get creditRoleSynthesizer => 'Sintetizador';

  @override
  String get creditRoleComposer => 'Compositor';

  @override
  String get creditRoleAuthor => 'Autor';

  @override
  String get creditRoleLyricist => 'Letrista';

  @override
  String get creditRoleArranger => 'Arreglista';

  @override
  String get creditRoleProducer => 'Productor';

  @override
  String get creditRoleAdditionalProducer => 'Productor adicional';

  @override
  String get creditRoleMix => 'Mezcla';

  @override
  String get creditRoleMastering => 'Masterización';

  @override
  String get creditRoleRecording => 'Grabación';

  @override
  String get creditRoleEngineer => 'Ingeniero de sonido';

  @override
  String get creditRoleProgramming => 'Programación';

  @override
  String get creditRoleDrumProgrammer => 'Programación de batería';

  @override
  String get creditRoleMusicPublisher => 'Editorial musical';

  @override
  String get creditsGroupPerformers => 'Intérpretes e instrumentos';

  @override
  String get creditsGroupWriters => 'Autores';

  @override
  String get creditsGroupProduction => 'Producción y técnicos';

  @override
  String get creditsGroupOther => 'Otros';

  @override
  String get creditsTitle => 'Créditos y detalles';

  @override
  String get creditsShowAll => 'Mostrar todo';

  @override
  String get creditsRefresh => 'Actualizar';

  @override
  String get creditsAppearsAs => 'Aparece como';

  @override
  String get creditsInCredits => 'En los créditos';

  @override
  String get creditsRefreshFailed => 'Error al actualizar';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Sello';

  @override
  String get creditsDigitalRelease => 'Lanzamiento digital';

  @override
  String get creditsPhysicalRelease => 'Lanzamiento físico';

  @override
  String get creditsKindSingle => 'Sencillo';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Posición en listas';

  @override
  String get creditsAlbumFans => 'Fans del álbum';

  @override
  String get creditsExplicit => 'Explícito';

  @override
  String creditsOpenArtist(String name) {
    return 'Abrir $name';
  }

  @override
  String get autoCuriosities => 'Curiosidades automáticas';

  @override
  String get autoCuriositiesHint =>
      'Busca curiosidades en Wikipedia para las canciones nuevas';

  @override
  String memoryEnrichment(String size) {
    return 'Enriquecimiento: $size';
  }

  @override
  String memoryEnrichmentDetail(
    String lyrics,
    String curiosities,
    String credits,
  ) {
    return 'Letras $lyrics, curiosidades $curiosities, créditos $credits';
  }

  @override
  String get activityPodcastRefresh => 'Actualizando los podcasts';

  @override
  String get activityRadio => 'Comprobando las emisoras guardadas';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'Completando el enriquecimiento: $done de $total';
  }

  @override
  String get enrichRoundTitle => 'Ronda de enriquecimiento';

  @override
  String get enrichRoundUpdated => 'Actualizados';

  @override
  String get enrichRoundNone => 'Sin resultado';

  @override
  String get enrichRoundGone => 'Ninguna canción que mostrar';

  @override
  String get enrichPartMeta => 'Datos de la canción';

  @override
  String get enrichPartLyrics => 'Letra';

  @override
  String get enrichPartSynced => 'Letra sincronizada';

  @override
  String get enrichPartCurio => 'Curiosidades';

  @override
  String get enrichPartCredits => 'Créditos';

  @override
  String get coverChange => 'Cambiar carátula';

  @override
  String get coverRestoreOriginal => 'Restaurar carátula original';

  @override
  String get artistImageRestore => 'Restaurar imagen automática';

  @override
  String get coverSourceDevice => 'Del dispositivo';

  @override
  String get coverSourceLibrary => 'De la biblioteca';

  @override
  String get coverSourceOnline => 'En línea';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Permiso de Bluetooth';

  @override
  String get speakerPermBody =>
      'Para reconocer tu altavoz, FreeKmusic necesita ver qué dispositivos Bluetooth están conectados. No lee nada más.';

  @override
  String get speakerPermAllow => 'Permitir';

  @override
  String get speakerNotNow => 'Ahora no';

  @override
  String speakerAskTitle(String name) {
    return '¿$name es un altavoz?';
  }

  @override
  String get speakerAskBody =>
      'Si lo es, al conectarse FreeKmusic abre solo una Jam a la que otros pueden unirse.';

  @override
  String get speakerYes => 'Sí';

  @override
  String get speakerNo => 'No';

  @override
  String get speakerJamSection => 'Jam en el altavoz';

  @override
  String get speakerJamHint =>
      'Cuando se conecta un altavoz Bluetooth, FreeKmusic abre solo una Jam a la que otros pueden unirse.';

  @override
  String get speakerNoDevices => 'Aún no hay dispositivos marcados';

  @override
  String get speakerIsSpeaker => 'Altavoz';

  @override
  String get speakerNotSpeaker => 'No es un altavoz';

  @override
  String get speakerPermDenied => 'Permiso de Bluetooth denegado';

  @override
  String get speakerPermRetry => 'Toca para pedirlo de nuevo';

  @override
  String speakerChange(String name) {
    return 'Cambiar $name';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Unirte a la Jam de $name';
  }

  @override
  String get jamInviteDismiss => 'Ocultar';

  @override
  String get speakerAwayNotice => 'Conecta un altavoz';

  @override
  String get jamFull => 'La Jam está llena';

  @override
  String get jamAddFailed => 'No añadido a la Jam';

  @override
  String get jamNotFoundOnline => 'No encontrado en línea, no se puede añadir';

  @override
  String get jamLeft => 'Has salido de la Jam';

  @override
  String get speakerContinueOnPhone => 'Seguir en el teléfono';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Continuar en el teléfono: la Jam suena por el altavoz de este teléfono, sin la caja';

  @override
  String get speakerOfferTitle => '¿Reproducir la Jam en tu altavoz?';

  @override
  String get speakerOfferBody =>
      'Tu altavoz está conectado y la Jam está en pausa. Si quieres, la música sigue desde aquí.';

  @override
  String get jamRemoteTitle => 'Jam por internet';

  @override
  String get jamRemoteHint =>
      'Los servidores de la Jam por internet, por orden de preferencia.';

  @override
  String get jamBrokerAdd => 'Añadir servidor';

  @override
  String get jamBrokerHost => 'Dirección';

  @override
  String get jamBrokerPort => 'Puerto';

  @override
  String get jamBrokerTls => 'Conexión protegida';

  @override
  String get jamBrokerNoTls =>
      'Sin conexión protegida cualquiera en la red puede leer lo que pasa por el servidor. Úsalo solo si sabes lo que haces.';

  @override
  String get jamBrokerInvalid => 'Dirección o puerto no válidos';

  @override
  String get jamBrokerTest => 'Probar conexión';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker: conexión correcta';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker: no se puede conectar (red, certificado o servidor inaccesible)';
  }

  @override
  String get jamBrokerRestore => 'Restaurar';

  @override
  String get jamBrokerMoveUp => 'Subir';

  @override
  String get jamBrokerRemove => 'Quitar';

  @override
  String get jamBlock => 'Bloquear';

  @override
  String get jamSuspendTitle => '¿Suspender por cuánto tiempo?';

  @override
  String get jamUntilJamEnds => 'Hasta que termine la Jam';

  @override
  String get jamBlockedTitle => 'Dispositivos bloqueados';

  @override
  String get jamSuspendedTitle => 'Suspendidos';

  @override
  String get jamUnblock => 'Desbloquear';

  @override
  String jamSuspendedUntil(String time) {
    return 'Hasta: $time';
  }

  @override
  String get jamTooSoon => 'Espera un momento antes de volver a intentarlo';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Enriquecimiento interrumpido por un error: $updated actualizadas, $notFound no encontradas';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count canciones por completar, unos $minutes minutos';
  }

  @override
  String get enrichLibraryComplete => 'Biblioteca completa';

  @override
  String get enrichLibraryStop => 'Detener';

  @override
  String get activityEnrichWaiting => 'Completando: en espera';

  @override
  String logRecogSources(String list) {
    return 'Reconocidas: $list';
  }

  @override
  String get recogSrcTags => 'etiquetas';

  @override
  String get recogSrcVideo => 'vídeo';

  @override
  String get recogSrcText => 'texto';

  @override
  String recogIdent(String title, String artist) {
    return '$title – $artist';
  }

  @override
  String recogProposal(String identity) {
    return 'Propuesta: $identity';
  }

  @override
  String get recogAccept => 'Aceptar';

  @override
  String get recogDiscard => 'Descartar';

  @override
  String recogAcceptSem(String identity) {
    return 'Aceptar la propuesta $identity';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Descartar la propuesta $identity';
  }

  @override
  String get recogCover => 'Versión';

  @override
  String recogCoverOf(String identity) {
    return 'Versión de $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'Por confirmar ($count)';
  }

  @override
  String get recogNoProposals => 'Todo confirmado';

  @override
  String recogFromTo(String from, String to) {
    return 'De $from a $to';
  }

  @override
  String get logRevert => 'Restaurar';

  @override
  String get recogActionFailed => 'La acción falló. Inténtalo de nuevo.';

  @override
  String get logRevertFailed =>
      'No se pudo restaurar esta corrección. Inténtalo de nuevo.';

  @override
  String get jamInviteNearby => 'Invitar a quien está cerca';

  @override
  String get jamInviteHint =>
      'Quien escanee el QR o escriba el código entra en la Jam.';

  @override
  String get jamBridgeConnecting => 'Conectando…';

  @override
  String get jamBridgeRetrying => 'Conexión interrumpida, reintentando…';

  @override
  String get jamBridgeUnreachable => 'Servidor inaccesible';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Caduca en $seconds s';
  }

  @override
  String get jamEnterCode => 'Entrar con un código';

  @override
  String get jamCodeLabel => 'Código';

  @override
  String get jamScanQr => 'Escanear el QR';

  @override
  String get jamJoinAction => 'Entrar';

  @override
  String get jamCodeInvalid => 'Código no válido';

  @override
  String get jamCodeExpired => 'Código caducado, pide uno nuevo';

  @override
  String get jamHostNoAnswer => 'El anfitrión no respondió';

  @override
  String get jamCustomBroker =>
      'Esta Jam usa un servidor personalizado: escanea el QR';

  @override
  String get jamLinkReconnecting => 'Conexión perdida, reintentando…';

  @override
  String get jamLinkUnreachable =>
      'Servidor inalcanzable: revisa la red o sal de la Jam';

  @override
  String get jamHostSilent => 'Anfitrión inaccesible, reintentando…';

  @override
  String get jamMemberUnreachable => 'inaccesible';

  @override
  String get jamRemoteActive => 'Jam a distancia activa';

  @override
  String get jamRemoteEnd => 'Terminar';

  @override
  String get jamDeclinedHost => 'El anfitrión rechazó la solicitud';

  @override
  String get jamBusyHost => 'El anfitrión ya tiene una Jam en curso';

  @override
  String get jamWaitingHost => 'Esperando a que el anfitrión acepte…';

  @override
  String get jamFriendsTitle => 'Amigos de la Jam';

  @override
  String get jamFriendsEmpty =>
      'Aún no hay amigos. Tras la primera entrada aceptada, los dos dispositivos se guardan mutuamente.';

  @override
  String get jamFriendRemove => 'Quitar';

  @override
  String jamFriendRemoveTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String get jamFriendRemoveBody =>
      'Ya no os reconoceréis sin preguntar. Este dispositivo cambia su clave de anuncio.';

  @override
  String get jamAutoAcceptFriends => 'Aceptar amigos sin preguntar';

  @override
  String get jamAutoAcceptFriendsHint =>
      'Si roban el móvil de un amigo, quien lo tenga puede entrar en tu Jam estando cerca.';

  @override
  String get jamFriendBadge => 'Amigo';

  @override
  String get jamNearbyJoin => 'Unirse a una Jam cercana';

  @override
  String get jamBleTitle => 'Buscar Jams cercanas';

  @override
  String get jamBleBody12 =>
      'Android pide el permiso «Dispositivos cercanos» para buscar y anunciar Jams por Bluetooth. La app no lee dónde estás.';

  @override
  String get jamBleBody11 =>
      'Hace falta el permiso de ubicación: Android lo exige para buscar por Bluetooth; la app no lee dónde estás.';

  @override
  String get jamBleAllow => 'Permitir';

  @override
  String get jamBleNotNow => 'Ahora no';

  @override
  String get jamBleLocationOff =>
      'Activa la ubicación de Android: hace falta para buscar Jams por Bluetooth. Mientras tanto puedes usar el código o el QR.';

  @override
  String get jamNearbyScanTitle => 'Buscar Jams cercanas';

  @override
  String get jamNearbyScanHint => 'Por Bluetooth, solo con la app abierta';

  @override
  String get streamCardsUnavailable => 'No disponible';

  @override
  String get streamCardsUnavailableBody =>
      'La letra, las curiosidades y los créditos de esta canción no llegaron. Puede deberse a la red o a la fuente.';

  @override
  String get closeKeyboard => 'Cerrar teclado';

  @override
  String get loadingContent => 'Cargando…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ está eligiendo $count canciones…',
      one: 'Casuale+ está eligiendo 1 canción…',
    );
    return '$_temp0';
  }

  @override
  String statsBarValue(String when, String time) {
    return '$when, $time';
  }

  @override
  String get homeRadioLive => 'En directo';

  @override
  String get closeSearch => 'Cerrar la búsqueda';

  @override
  String get librarySearchHint => 'Buscar en la biblioteca';

  @override
  String get genreMixTag => 'Sugerida';

  @override
  String get genreMixOffJam => 'Sugerencias desactivadas: Jam en curso';

  @override
  String get genreMixOffMetered => 'Sugerencias desactivadas: datos móviles';

  @override
  String get genreMixOffOffline => 'Sugerencias desactivadas: sin red';

  @override
  String get genreMixOffNoTool =>
      'Sugerencias desactivadas: falta la herramienta en línea';

  @override
  String get genreMixOffRateLimited =>
      'Sugerencias en pausa: demasiadas solicitudes';

  @override
  String get playerEmptyTitle => 'Nada en reproducción';

  @override
  String get playerEmptyHint => 'Elige por dónde seguir.';

  @override
  String get playerEmptyNoQueue => 'Elige una canción para empezar';

  @override
  String playerLastQueue(String name) {
    return 'Última cola: $name';
  }

  @override
  String get playerResumeLastQueue => 'Reanudar la última cola';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ de la biblioteca';

  @override
  String get playerShufflePlusLibrarySub =>
      'Tu biblioteca al azar, con canciones sugeridas';

  @override
  String get playerRecentlyAdded => 'Añadidas hace poco';

  @override
  String get recogTitle => 'Por confirmar';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count correcciones sugeridas. Revísalas una a una o acéptalas todas.',
      one: '1 corrección sugerida',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Aceptar todas ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correcciones aceptadas',
      one: '1 corrección aceptada',
    );
    return '$_temp0. Los archivos se actualizan en segundo plano.';
  }

  @override
  String get recogNoProposalsHint => 'Ya no queda nada por revisar.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'El registro guarda los últimos 30 días. Las escuchas no están aquí: están en Historial.';

  @override
  String get logPickEntry => 'Elige una entrada para ver los detalles.';

  @override
  String get logClearMenu => 'Vaciar el Registro';

  @override
  String get logPauseAll => 'Pausar todo';

  @override
  String get logCancelAll => 'Cancelar todo';

  @override
  String get logImportsActionFailed =>
      'La operación falló en algunas importaciones (detalles en el Archivo de diagnóstico)';

  @override
  String get logCancelAllTitle => '¿Cancelar todas las importaciones?';

  @override
  String get logCancelAllBody =>
      'Las importaciones en curso se detienen para siempre. Las canciones ya descargadas se quedan.';

  @override
  String get logCancelAllConfirm => 'Cancelar todo';

  @override
  String get logClearTitle => '¿Vaciar el Registro?';

  @override
  String get logClearConfirm => 'Vaciar';

  @override
  String get logPendingSub =>
      'Propuestas de la app: por revisar, no están en el Registro';

  @override
  String get logHowTitle => 'Cómo resolverlo';

  @override
  String get logTechTitle => 'Detalle técnico';

  @override
  String get logOpenSongs => 'Ver las canciones';

  @override
  String logHowSettings(String settings, String page) {
    return 'Abre $settings y luego «$page».';
  }

  @override
  String logHowUpdate(String button) {
    return 'Toca «$button» junto a yt-dlp.';
  }

  @override
  String get logHowWait => 'Espera unos minutos.';

  @override
  String get logHowOnline => 'Comprueba que tienes conexión.';

  @override
  String get logDlDone => 'Canción descargada';

  @override
  String get logDlFailed => 'Descarga fallida';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones descargadas',
      one: '1 canción descargada',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Mostrar las canciones';

  @override
  String get logDlGroupHide => 'Ocultar las canciones';

  @override
  String get logTransferDone => 'Canciones enviadas';

  @override
  String get logTransferFailed => 'Envío fallido';

  @override
  String get logScanDone => 'Biblioteca actualizada';

  @override
  String get logScanDoneSub => 'Se revisaron todas las carpetas.';

  @override
  String get logScanStopped => 'Escaneo detenido';

  @override
  String get logScanFailed => 'Escaneo fallido';

  @override
  String get logStoppedSub => 'Se detuvo antes de terminar.';

  @override
  String get logFailedSub => 'Se detuvo por un error.';

  @override
  String get logEnrichDone => 'Enriquecimiento terminado';

  @override
  String get logEnrichInterrupted => 'Enriquecimiento interrumpido';

  @override
  String get logEnrichInterruptedSub =>
      'Se detuvo por un error; lo hecho está guardado.';

  @override
  String get logBgDone => 'Letras y portadas añadidas';

  @override
  String get logBgDoneSub => 'Completado en segundo plano.';

  @override
  String get logBgStopped => 'Completado detenido';

  @override
  String get logBgStoppedSub => 'Ninguna fuente responde en este momento.';

  @override
  String get logBgFailed => 'Completado fallido';

  @override
  String get logBgFailedSub => 'Un error lo detuvo.';

  @override
  String get logSecondOpinion => 'Segunda opinión de YouTube Music';

  @override
  String get logSecondOpinionSub => 'Se revisaron las canciones dudosas.';

  @override
  String get logSecondOpinionFailed => 'Segunda opinión interrumpida';

  @override
  String get logCleanup => 'Duplicados buscados';

  @override
  String get logCleanupSub => 'Se compararon las canciones de la biblioteca.';

  @override
  String get logGenres => 'Géneros de las canciones releídos';

  @override
  String get logGenresSub =>
      'Se leyeron las etiquetas de las canciones para hallar todos los géneros.';

  @override
  String get logCountries => 'Países de los artistas buscados';

  @override
  String get logCountriesSub =>
      'Se buscó el país de origen de los artistas de la biblioteca.';

  @override
  String get logReleases => 'Novedades revisadas';

  @override
  String get logReleasesSub =>
      'Se buscaron nuevos lanzamientos de los artistas que sigues.';

  @override
  String get logPodcasts => 'Pódcast actualizados';

  @override
  String get logRadio => 'Emisoras revisadas';

  @override
  String get logTaskFailed => 'Tarea fallida';

  @override
  String logImportDone(String name) {
    return 'Lista «$name» importada';
  }

  @override
  String logImportReady(String name) {
    return 'Lista «$name» lista';
  }

  @override
  String get logImportFailed => 'Importación fallida';

  @override
  String get logImportRate => 'Importación frenada por YouTube';

  @override
  String get logImportPaused => 'Importación en pausa';

  @override
  String get logWhyToolMissing =>
      'Falta el componente para descargar de YouTube.';

  @override
  String get logWhyToolOld =>
      'El componente para descargar de YouTube es demasiado antiguo.';

  @override
  String get logWhyNetwork => 'Red no disponible.';

  @override
  String get logWhyRate => 'YouTube pidió ir más despacio.';

  @override
  String get logWhyFailing =>
      'Demasiados errores seguidos: se ha puesto en pausa.';

  @override
  String get logCorrectionTitle => 'Título y artista corregidos';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String logChipArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artistas',
      one: '1 artista',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done de $total canciones';
  }

  @override
  String logChipUpdated(int count) {
    return '$count actualizadas';
  }

  @override
  String logChipNotFound(int count) {
    return '$count no encontradas';
  }

  @override
  String logChipNoResult(int count) {
    return '$count sin resultado';
  }

  @override
  String get logFileTitle => 'Corrección guardada, archivo sin actualizar';

  @override
  String get logHowFileMissing =>
      'Comprueba que la canción sigue en su carpeta.';

  @override
  String get logHowFileReadOnly =>
      'Quita el modo de solo lectura del archivo o de su carpeta y corrige la canción otra vez.';

  @override
  String get logHowFileRetry =>
      'Comprueba que hay espacio en el disco y que el archivo no está en uso, y corrige la canción otra vez.';

  @override
  String get logClearBody =>
      'Se eliminan todas las entradas y se quitan de la lista las descargas terminadas. Después ya no podrás restaurar las correcciones. Tus canciones se quedan donde están.';

  @override
  String logHowResume(String button) {
    return 'Toca «$button» en la importación en pausa, en la lista de actividades.';
  }

  @override
  String get logEnrichStopped => 'Enriquecimiento detenido';

  @override
  String logCorrectionSem(String from, String to) {
    return 'De $from a $to';
  }

  @override
  String get smartAll => 'Todas las condiciones';

  @override
  String get smartAny => 'Al menos una';

  @override
  String get smartAllNote => 'Las canciones deben cumplir todos los filtros.';

  @override
  String get smartAnyNote => 'Basta con que se cumpla un filtro.';

  @override
  String get smartAddFilter => 'Añadir filtro';

  @override
  String get smartGroupMusic => 'Música';

  @override
  String get smartGroupListening => 'Escucha';

  @override
  String get smartGroupFile => 'Archivo';

  @override
  String get smartFieldAlbumArtist => 'Artista del álbum';

  @override
  String get smartFieldCountry => 'Nacionalidad';

  @override
  String get smartFieldPlays => 'Reproducciones';

  @override
  String get smartFieldLastPlayed => 'Última reproducción';

  @override
  String get smartFieldAdded => 'Añadido';

  @override
  String get smartFieldBitrate => 'Tasa de bits';

  @override
  String get smartFieldFolder => 'Carpeta';

  @override
  String get smartFlagLyrics => 'Con letra';

  @override
  String get smartEnrichedOnly => 'Solo para canciones enriquecidas';

  @override
  String get smartInclude => 'Incluir';

  @override
  String get smartExclude => 'Excluir';

  @override
  String get smartPickValues => 'Elegir valores';

  @override
  String get smartAddValue => 'Añadir';

  @override
  String get smartValueHint => 'Escribe un valor';

  @override
  String get smartDone => 'Hecho';

  @override
  String get smartIncomplete =>
      'Incompleto: complétalo o quítalo para guardar.';

  @override
  String get smartRemoveFilter => 'Quitar filtro';

  @override
  String smartRemoveValue(String value) {
    return 'Quitar $value';
  }

  @override
  String get smartFrom => 'Desde';

  @override
  String get smartTo => 'Hasta';

  @override
  String get smartMoreThan => 'Más de';

  @override
  String get smartLessThan => 'Menos de';

  @override
  String get smartEqualTo => 'Igual a';

  @override
  String get smartAgeRecent => 'En los últimos';

  @override
  String get smartAgeOlder => 'Hace más de';

  @override
  String get smartDays => 'días';

  @override
  String get smartMinutes => 'minutos';

  @override
  String get smartContains => 'Que contenga';

  @override
  String get smartAdvancedNote => 'El texto de la regla, solo lectura.';

  @override
  String get smartNotVisual =>
      'Esta regla es demasiado compleja para el editor de filtros. Se queda como está: la ves en Avanzado y, si la guardas sin tocarla, no cambia.';

  @override
  String get smartNoFilters => 'Añade un filtro para empezar.';

  @override
  String get smartLimitShort => 'Límite';

  @override
  String get smartIs => 'Es';

  @override
  String get smartRestart => 'Empezar de nuevo con filtros';

  @override
  String get smartRestarted => 'Regla eliminada';

  @override
  String get smartCountError => 'Recuento no disponible. Revisa las reglas.';

  @override
  String artistMergedNote(int count) {
    return '$count perfiles unidos';
  }

  @override
  String get artistSplit => 'Separar perfiles';

  @override
  String get artistMergeWith => 'Unir con…';

  @override
  String artistSameWarn(String name) {
    return 'Parece el mismo artista que otro perfil ($name).';
  }

  @override
  String get artistMergeYes => 'Unir';

  @override
  String get artistNotSame => 'Son distintos';

  @override
  String get artistMerged => 'Perfiles unidos.';

  @override
  String get artistSplitDone => 'Perfiles separados.';

  @override
  String get artistNotSameDone =>
      'De acuerdo, no volveré a preguntar por estos dos perfiles.';

  @override
  String get artistMergePick => '¿Con qué perfil?';

  @override
  String get mergedSheetTitle => 'Perfiles unidos';

  @override
  String get artistMainProfile => 'Principal';

  @override
  String artistOtherProfileOf(String name) {
    return 'Otro perfil de $name';
  }

  @override
  String get artistSeparate => 'Separar';

  @override
  String get artistSeparated => 'Perfil separado.';

  @override
  String get settingsMergedArtists => 'Artistas unidos';

  @override
  String get settingsMergedArtistsHint =>
      'Ve los perfiles unidos y sepáralos, o quita las marcas de «distintos».';

  @override
  String get mergedArtistsEmpty => 'Ningún artista unido.';

  @override
  String get mergedArtistsEmptyHelp =>
      'Cuando unes dos perfiles del mismo artista, aparecen aquí.';

  @override
  String get mergedArtistsSplitAll => 'Separar todo';

  @override
  String get notSameTitle => 'Marcados como distintos';

  @override
  String get notSameRemove => 'Quitar';

  @override
  String get podcastSearchLens => 'Buscar podcasts';

  @override
  String get podcastSubscribedLabel => 'Siguiendo';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'La lista no responde. Pasa, no es culpa tuya.';

  @override
  String get podcastNoFeed => 'Apple no tiene un feed para este podcast.';

  @override
  String get podcastGenreArts => 'Arte';

  @override
  String get podcastGenreBusiness => 'Negocios';

  @override
  String get podcastGenreComedy => 'Comedia';

  @override
  String get podcastGenreEducation => 'Educación';

  @override
  String get podcastGenreKids => 'Niños y familia';

  @override
  String get podcastGenreHealth => 'Salud y bienestar';

  @override
  String get podcastGenreTvFilm => 'TV y cine';

  @override
  String get podcastGenreMusic => 'Música';

  @override
  String get podcastGenreNews => 'Noticias';

  @override
  String get podcastGenreReligion => 'Religión y espiritualidad';

  @override
  String get podcastGenreScience => 'Ciencia';

  @override
  String get podcastGenreSports => 'Deportes';

  @override
  String get podcastGenreTechnology => 'Tecnología';

  @override
  String get podcastGenreSociety => 'Sociedad y cultura';

  @override
  String get podcastGenreGovernment => 'Gobierno';

  @override
  String get podcastGenreHistory => 'Historia';

  @override
  String get podcastGenreTrueCrime => 'True crime';

  @override
  String podcastSubscribeTo(String name) {
    return 'Seguir $name';
  }

  @override
  String get searchSimilarLooking => 'Buscando canciones similares…';

  @override
  String searchSimilarQueued(String title) {
    return 'Cola: «$title» y canciones similares';
  }

  @override
  String searchSimilarNone(String title) {
    return 'Sin canciones similares: suena solo «$title»';
  }

  @override
  String get searchSeeQueue => 'Ver cola';

  @override
  String queueSimilarTo(String title) {
    return 'Similares a «$title»';
  }

  @override
  String get queueSimilarTag => 'radio de YouTube Music';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones',
      one: '1 canción',
    );
    return '$_temp0, $owned ya en la biblioteca';
  }

  @override
  String get queueSimilarSearching => 'Buscando canciones similares…';

  @override
  String get dislikeSheetTitle => '¿No te gusta la canción o el artista?';

  @override
  String get dislikeSheetTrack => 'Solo esta canción';

  @override
  String dislikeSheetTrackHint(String title) {
    return '«$title» no vuelve, salvo que se parezca mucho a lo que escuchas.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'Todo $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'Ninguna canción de $artist se te sugerirá más.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist no se te sugerirá más';
  }

  @override
  String get artistBlockedLabel => 'Artista bloqueado';

  @override
  String dislikesBlockedOn(String date) {
    return 'Excluido el $date';
  }

  @override
  String get podcastFollow => 'Seguir';

  @override
  String get podcastFollowing => 'Siguiendo';

  @override
  String podcastFollowLabel(String name) {
    return 'Seguir $name';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return 'Dejar de seguir $name';
  }

  @override
  String get podcastPreviewNote =>
      'Vista previa: aún no lo sigues. Los episodios se escuchan en streaming.';

  @override
  String get podcastPreviewFollowed =>
      'Ahora está en tus podcasts. El punto de reanudación sigue guardado.';

  @override
  String get podcastFollowedMsg => 'Añadido a tus podcasts';

  @override
  String get podcastUnfollowedMsg =>
      'Ya no lo sigues. Los episodios se siguen pudiendo escuchar';

  @override
  String podcastPlayStream(String title) {
    return 'Reproducir en streaming: $title';
  }

  @override
  String get podcastStreamUnavailable =>
      'Este podcast aún no se puede escuchar en streaming.';

  @override
  String get podcastUnfollowTitle => '¿Dejar de seguir?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tienes $count episodios descargados. ¿Quieres conservarlos o eliminarlos?',
      one: 'Tienes 1 episodio descargado. ¿Quieres conservarlo o eliminarlo?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Conservar';

  @override
  String get podcastDeleteDownloads => 'Eliminar';

  @override
  String get lyricsWrite => 'Escribir';

  @override
  String get lyricsEdit => 'Editar letra';

  @override
  String get lyricsDelete => 'Eliminar letra';

  @override
  String get lyricsSyncSwitch => 'Letra sincronizada';

  @override
  String get lyricsEditorTitle => 'Letra de la canción';

  @override
  String get lyricsEditorLabel => 'Pega o escribe aquí';

  @override
  String get lyricsEditorHint =>
      'Escribe o pega la letra, una línea por verso.';

  @override
  String get lyricsEditorInfo =>
      'Si las líneas empiezan con un tiempo, como [01:23.45], la letra se reconoce como sincronizada y avanza con la canción. Si no, queda como texto simple. Al guardarla aquí, la búsqueda automática no la reemplaza.';

  @override
  String get lyricsEditorSaveA11y => 'Guardar la letra';

  @override
  String get lyricsDetectNone => 'Aún no hay nada que guardar';

  @override
  String lyricsDetectSynced(int count) {
    return 'Reconocida como sincronizada: $count líneas con tiempo';
  }

  @override
  String get lyricsDetectPlain => 'Texto simple, sin tiempos';

  @override
  String get lyricsEmptyWarn => 'Escribe algo antes de guardar';

  @override
  String get lyricsSavedSynced => 'Letra guardada, sincronizada';

  @override
  String get lyricsSavedPlain => 'Letra guardada, texto simple';

  @override
  String get lyricsDeleted => 'Letra eliminada';

  @override
  String get lyricsSyncedKept =>
      'Se conserva la versión sincronizada: vuelve a activarla desde el menú.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Abrir la carpeta $name en el gestor de archivos. $path';
  }

  @override
  String get memoryOpenFolderFailed =>
      'No puedo abrir la carpeta: ruta copiada';

  @override
  String get lyricsSyncStateOn => 'activado';

  @override
  String get lyricsSyncStateOff => 'desactivado';

  @override
  String get lyricsDeleteFailed => 'No se pudo eliminar la letra';

  @override
  String get lyricsSaveFailed => 'No se pudo guardar la letra';

  @override
  String get daylistSlot0 => 'Madrugada temprana';

  @override
  String get daylistSlot1 => 'Media mañana';

  @override
  String get daylistSlot2 => 'Primera tarde';

  @override
  String get daylistSlot3 => 'Última tarde';

  @override
  String get daylistSlot4 => 'Noche temprana';

  @override
  String get daylistSlot5 => 'Noche cerrada';

  @override
  String get daylistSlot6 => 'Medianoche';

  @override
  String get daylistSlot7 => 'Pasada la medianoche';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, ahora';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Daylist: $name. $_temp0. Se actualiza a las $time';
  }

  @override
  String get daylistPlay => 'Reproducir la daylist';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Se actualiza a las $time con «$slot»';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Solo $count canciones: la biblioteca tiene pocas para esta franja.',
      one: 'Solo 1 canción: la biblioteca tiene pocas para esta franja.',
    );
    return '$_temp0';
  }

  @override
  String daylistSuggestedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sugerencias',
      one: '1 sugerencia',
    );
    return '$_temp0 de YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Ajustes de la daylist';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'Una lista de 50 canciones que cambia en cada franja del día. Toca una franja para elegir sus géneros.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count franjas activas',
      one: '1 franja activa',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, cuota $percent%';
  }

  @override
  String get daylistSlotOff => 'Apagada';

  @override
  String get daylistTooFewWarn =>
      'Menos de 15 canciones: no se crea la daylist';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, activa';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, apagada';
  }

  @override
  String get daylistResetAll => 'Restaurar los valores de fábrica';

  @override
  String get daylistResetTitle => '¿Restaurar todo?';

  @override
  String get daylistResetBody =>
      'Horarios, géneros, filtros y cuotas de todas las franjas vuelven a los valores de fábrica. Las daylists ya creadas siguen hasta el próximo cambio.';

  @override
  String get daylistResetGo => 'Restaurar';

  @override
  String get daylistSlotSwitch => 'Daylist en esta franja';

  @override
  String daylistRegenAt(Object time) {
    return 'Se regenera a las $time';
  }

  @override
  String get daylistNoCard => 'Sin tarjeta en Inicio';

  @override
  String get daylistStartsAt => 'Empieza a las';

  @override
  String daylistEndsAt(Object time) {
    return 'Termina a las $time';
  }

  @override
  String get daylistEarlier => 'Una hora antes';

  @override
  String get daylistLater => 'Una hora después';

  @override
  String get daylistPrefer => 'Géneros';

  @override
  String get daylistAvoid => 'Géneros a evitar';

  @override
  String get daylistAdd => 'Añadir';

  @override
  String get daylistAddPrefer => 'Añadir un género preferido';

  @override
  String get daylistAddAvoid => 'Añadir un género a evitar';

  @override
  String daylistAddNamed(Object genre) {
    return 'Añadir $genre';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, preferido, toca para quitar';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, evitado, toca para quitar';
  }

  @override
  String get daylistShare => 'Cuota de sugerencias en línea';

  @override
  String get daylistShareFrom => 'Sugeridas por YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own mías + $suggested sugeridas';
  }

  @override
  String get daylistResetSlot =>
      'Restaurar esta franja a los valores de fábrica';

  @override
  String get romanization => 'Transliteración';

  @override
  String get romanizationEdit => 'Editar transliteración';

  @override
  String get romanizationDelete => 'Eliminar transliteración';

  @override
  String get romanizationDeleted => 'Transliteración eliminada';

  @override
  String get romanizationDeleteFailed =>
      'No se pudo eliminar la transliteración';

  @override
  String get romanizationSaveFailed => 'No se pudo guardar la transliteración';

  @override
  String get romanizationEditorTitle => 'Transliteración de la letra';

  @override
  String get romanizationEditorLabel => 'Una línea por cada línea de la letra';

  @override
  String get romanizationEditorHint =>
      'Escribe la transliteración, una línea por cada línea de la letra.';

  @override
  String get romanizationEditorInfo =>
      'Las líneas siguen el orden de la letra; deja vacía una línea sin transliteración. Lo que escribas aquí tiene prioridad sobre la encontrada.';

  @override
  String get romanizationEmptyWarn => 'Nada que guardar';

  @override
  String get romanizationSaveA11y => 'Guardar la transliteración';

  @override
  String get romanizationSaved => 'Transliteración guardada';

  @override
  String get romanizationUnavailable =>
      'Transliteración no disponible para esta letra';

  @override
  String get romanizationDownloading => 'Descargando el diccionario chino…';

  @override
  String get chineseDictionary => 'Diccionario chino';

  @override
  String get chineseDictionaryDownload => 'Descargar';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, el diccionario chino de MDBG usado para la transliteración. Licencia CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Fuente: https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody => 'Los cambios no se han guardado.';

  @override
  String get queueUpNext => 'A continuación en la cola';

  @override
  String get downloadedNoPlaylist => 'Descargadas sin lista';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Todas las canciones descargadas ya están en una lista';

  @override
  String get pauseOnZeroVolume => 'Pausar cuando el volumen está a cero';

  @override
  String get extMatching => 'buscando coincidencia';

  @override
  String get extFindByHand => 'Buscar a mano';

  @override
  String get extNotFoundLabel => 'no encontrado, buscar a mano';

  @override
  String get extDownloadAll => 'Descargar todo';

  @override
  String get extNotPublic => 'Esta lista no es pública o no existe';

  @override
  String get extUnreadable =>
      'No puedo leer esta lista (la página ha cambiado)';

  @override
  String get extExportifyFull => 'Importar la lista completa con Exportify';

  @override
  String extTruncated(int count) {
    return 'Muestro las primeras $count canciones.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'Al subir de nuevo el volumen la música continúa, solo si la pausó esta función.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Posición $n de $total';
  }

  @override
  String get queueReorderHandle => 'Arrastra para reordenar';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Guardada como «$name»';
  }

  @override
  String get extSaveNothing => 'Ninguna canción lista para guardar';

  @override
  String get shareLinkInvalid => 'Este enlace para compartir no es válido';

  @override
  String get shareImportBusy => 'Ya hay una importación en curso';

  @override
  String get shareImportNeedsYoutube =>
      'Para escuchar hace falta la versión completa de FreeKmusic.';

  @override
  String get shareImportOffline =>
      'Se necesita conexión para importar las canciones';

  @override
  String get shareImportNetwork => 'Comprueba la conexión e inténtalo de nuevo';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Busco $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Guardada como «$name»: $found de $total';
  }

  @override
  String get extRefresh => 'Actualizar';

  @override
  String shazamAdded(String title) {
    return 'Añadida a Da Shazam: $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Ya está en Da Shazam: $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'No encontrada en YouTube Music: $title';
  }

  @override
  String get shazamOffline =>
      'Sin conexión: la canción de Shazam no se añadió.';

  @override
  String get ytErrInternal =>
      'Error interno de la app (no de YouTube): reinicia la app e inténtalo de nuevo';

  @override
  String get activityYtDlp => 'Descargando yt-dlp';

  @override
  String get ytDlpMissingBanner =>
      'Falta yt-dlp: hace falta para buscar y descargar en línea';

  @override
  String get csvImportNoPortal =>
      'El selector de archivos no responde: instala xdg-desktop-portal-gtk (o xdg-desktop-portal-kde) y reinicia la sesión';

  @override
  String get logPlayFailed => 'Reproducción fallida';

  @override
  String logPlayFailedSub(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get chartGenrePop => 'Pop';

  @override
  String get chartGenreRap => 'Rap y Hip-hop';

  @override
  String get chartGenreRock => 'Rock';

  @override
  String get chartGenreDance => 'Dance y Electrónica';

  @override
  String get chartGenreRnb => 'R&B y Soul';

  @override
  String get chartGenreLatin => 'Latina y Reguetón';

  @override
  String get chartGenreItalian => 'Italiana';

  @override
  String get chartGenreIndie => 'Indie y Alternativo';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Clásica';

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
    return 'Lista de Deezer, actualizada $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Lista de Apple Music, $country, actualizada $when';
  }

  @override
  String get chartGridTitle => 'Top 20 por género';

  @override
  String get chartCountryTitle => 'País de las listas';

  @override
  String get chartCountryAuto => 'Automático (región del dispositivo)';

  @override
  String get storageWhere => 'Dónde guardas la música';

  @override
  String get storageModeDevice => 'En el dispositivo';

  @override
  String get storageModeStream => 'En streaming';

  @override
  String get downloadFolder => 'Dónde guardar las descargas';

  @override
  String get downloadFolderDefault => 'La carpeta Música (predeterminada)';

  @override
  String get downloadFolderReset => 'Volver a la carpeta predeterminada';

  @override
  String get downloadMemory => 'Memoria de las descargas';

  @override
  String get downloadMemoryInternal => 'Almacenamiento interno';

  @override
  String downloadMemorySd(String name) {
    return 'Tarjeta SD ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'Tarjeta SD no insertada ($name)';
  }

  @override
  String get downloadMemoryRestart =>
      'El cambio se aplica en el próximo inicio.';

  @override
  String get downloadMemorySdLegacy =>
      'En esta versión de Android los archivos de la tarjeta SD están en la carpeta de la app y desaparecen al desinstalarla.';

  @override
  String get onboardingStorageSdHint =>
      'Guardar descargas y caché en la tarjeta SD.';

  @override
  String get onboardingStorageTitle => '¿Dónde guardas la música?';

  @override
  String get onboardingStorageBody =>
      'Puedes tener las canciones como archivos en el dispositivo o guardarlas y escucharlas en streaming. Se cambia cuando quieras en los ajustes.';

  @override
  String onboardingStorageFree(String size) {
    return 'Espacio libre: $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '«Añadir» descarga el archivo: se queda en el dispositivo y suena sin red.';

  @override
  String get onboardingStorageStreamHint =>
      '«Añadir» guarda la canción en la biblioteca sin archivo: se escucha en streaming y ocupa poco espacio.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones de $total disponibles',
      one: '1 canción de $total disponible',
    );
    return 'Sin red: $_temp0';
  }

  @override
  String get addToLibrary => 'Añadir a la biblioteca';

  @override
  String get ytDownloadOnDevice => 'Descargar en el dispositivo';

  @override
  String get libraryFilterLabel => 'Filtro de la biblioteca';

  @override
  String get libraryAddFailed => 'No se pudo añadir la canción a la biblioteca';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added añadidas a la biblioteca, $failed con error';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas a la biblioteca',
      one: '1 canción añadida a la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added añadidas a la biblioteca, $skipped ya estaban o están en curso';
  }

  @override
  String get noStreamedTracks =>
      'No hay canciones en streaming. Usa «Añadir a la biblioteca» en una canción en línea.';

  @override
  String get autoBackup => 'Copia de seguridad automática';

  @override
  String get autoBackupHint =>
      'Una vez por semana guarda una copia en la carpeta que elijas, conservando las últimas 3.';

  @override
  String get autoBackupFolder => 'Carpeta de la copia';

  @override
  String get autoBackupNever => 'nunca';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, última: $last';
  }

  @override
  String get logBackup => 'Copia de seguridad automática';

  @override
  String get logBackupSub => 'Guardada en la carpeta elegida.';

  @override
  String get autoBackupHintAndroid =>
      'Las copias van a Documentos/FreeKmusic: cópialas a otro sitio para tenerlas a salvo.';

  @override
  String get logBackupFailed => 'Copia de seguridad automática fallida';

  @override
  String get qualityDownload => 'Calidad de las descargas';

  @override
  String get qualityStream => 'Calidad del streaming';

  @override
  String get qualityHigh => 'Alta';

  @override
  String get qualityMedium => 'Media (~128 kbps)';

  @override
  String get qualityLow => 'Baja (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Liberar espacio';

  @override
  String get freeSpaceIntro =>
      'Estas canciones pasan a streaming: se elimina el archivo, quedan favoritos, listas y reproducciones.';

  @override
  String get freeSpaceStale => 'Sin escuchar desde hace 90 días';

  @override
  String get freeSpaceOthers => 'Otras descargas';

  @override
  String freeSpaceAll(int n, String size) {
    return 'Todas las descargas ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return 'Liberar $size';
  }

  @override
  String get freeSpaceEmpty => 'No hay descargas que liberar.';

  @override
  String get freeSpaceBusy =>
      'Hay un escaneo en curso: vuelve a intentarlo cuando termine.';

  @override
  String get freeSpaceConfirmTitle => '¿Liberar el espacio?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones pasan a streaming y se eliminan sus archivos.',
      one: '1 canción pasa a streaming y se elimina su archivo.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones liberadas',
      one: '1 canción liberada',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones no se liberaron: sus archivos siguen ahí.',
      one: '1 canción no se liberó: su archivo sigue ahí.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones en descarga',
      one: '1 canción en descarga',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Ya todo sin conexión';

  @override
  String logVanishedReplaced(String name) {
    return 'Canción sustituida: $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Canción ya no disponible: $name';
  }

  @override
  String get karaoke => 'Karaoke';

  @override
  String get karaokeVoice => 'Voz';

  @override
  String karaokePercent(int percent) {
    return '$percent %';
  }

  @override
  String karaokePill(int percent) {
    return 'Voz $percent %';
  }

  @override
  String get karaokeBypassed => 'Apagado en episodios y radio';

  @override
  String get karaokeHighQualityNote =>
      'Separando en el teléfono, unos 1–2 minutos.';

  @override
  String get karaokeHighQualityModel => 'Descargando el modelo';

  @override
  String get karaokeHighQualitySeparating => 'Separando en el teléfono';

  @override
  String get karaokeHighQualityWaiting =>
      'Esperando a que se descargue la pista';

  @override
  String get karaokeHighQualityFailed =>
      'Separación fallida: sigue el original.';

  @override
  String get showKaraoke => 'Mostrar el karaoke';

  @override
  String get showKaraokeHint => 'El botón del micrófono en el reproductor';

  @override
  String karaokeCostModel(int mb) {
    return 'Descarga $mb MB la primera vez';
  }

  @override
  String get karaokeCostTrack => 'La canción debe descargarse completa';

  @override
  String get karaokeStart => 'Iniciar';

  @override
  String get karaokeRetry => 'Reintentar';

  @override
  String get grantPermission => 'Conceder';

  @override
  String get audioPermissionBanner =>
      'Sin el permiso para leer audio, FreeKmusic no ve tu música.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no se pueden reproducir',
      one: '1 canción no se puede reproducir',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder =>
      'Karaoke activado desde hace 20 minutos sin usarlo';

  @override
  String get karaokeTurnOff => 'Apagar';

  @override
  String get instrumentalTrack => 'Pista instrumental';

  @override
  String get backupContents =>
      'La copia incluye: biblioteca, carátulas, listas (también inteligentes) y favoritos, reproducciones, letras, radios, podcasts, artistas seguidos, ajustes y temas. La música no está incluida.';

  @override
  String get backupExportPlaylists => 'Exportar listas';

  @override
  String get backupExportPlaylistsHint =>
      'Un archivo por lista, para usarlas en otro sitio.';

  @override
  String get backupImportPlaylists => 'Importar listas';

  @override
  String get backupImportPlaylistsHint => 'Desde un archivo de lista (CSV).';

  @override
  String get restoreRestarting =>
      'Listo: la app se reinicia para completar la restauración.';

  @override
  String get restoreSearchOnline => 'Buscar en línea';

  @override
  String get restoreListCopied => 'Lista copiada al portapapeles';

  @override
  String get deselectAll => 'Deseleccionar todo';

  @override
  String get downloadBarDone => 'Descargado';

  @override
  String downloadBarProgress(int percent) {
    return 'Descargando… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Descargar también los archivos';

  @override
  String get csvImportDownloadTooHint =>
      'Normalmente las canciones se guardan para streaming, sin archivo. Activado, también se descargan al dispositivo.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'Las canciones que descargues van a la carpeta FreeKmusic, dentro de la carpeta que elijas aquí.';

  @override
  String get albumMissingTitle => 'Más canciones del álbum';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones en streaming',
      one: '1 canción en streaming',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones',
      one: '1 canción',
    );
    return 'Estás usando datos móviles. $_temp0, unos $mb MB: ¿descargar?';
  }

  @override
  String get modelsTitle => 'Traducciones y diccionarios descargados';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instalados, $size',
      one: '1 instalado, $size',
      zero: 'Ninguno instalado',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Espacio ocupado: $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Instalado, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'No instalado, unos $size';
  }

  @override
  String get modelsDownloading => 'Descargando…';

  @override
  String get modelsQueued => 'En cola';

  @override
  String get modelsOffline =>
      'Se necesita conexión para descargar los modelos.';

  @override
  String get modelsLoadFailed => 'No se pudieron leer los modelos.';

  @override
  String get modelsCancelled =>
      'Cancelado. La descarga de un idioma ya iniciada no se puede detener.';

  @override
  String modelsDeleteOne(String name) {
    return 'Eliminar $name';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Descargar seleccionados ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Eliminar seleccionados ($count)';
  }

  @override
  String get modelsDownloadTitle => '¿Descargar los modelos seleccionados?';

  @override
  String modelsDownloadBody(String size) {
    return 'Se descargarán unos $size.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'Estás usando datos móviles. Se descargarán unos $size: ¿continuar?';
  }

  @override
  String get modelsDeleteTitle => '¿Eliminar los modelos seleccionados?';

  @override
  String modelsDeleteBody(String size) {
    return 'Se liberarán unos $size. Puedes descargarlos de nuevo desde aquí.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Descarga fallida: $name. Revisa la conexión e inténtalo de nuevo.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'No se pudo eliminar: $name. Inténtalo de nuevo.';
  }

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists eliminadas',
      one: '1 playlist eliminada',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos añadidos',
      one: '1 favorito añadido',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos quitados',
      one: '1 favorito quitado',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones guardadas',
      one: '1 canción guardada',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas de las guardadas',
      one: '1 canción quitada de las guardadas',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corazones añadidos',
      one: '1 corazón añadido',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corazones quitados',
      one: '1 corazón quitado',
    );
    return '$_temp0';
  }

  @override
  String syncTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letras',
      one: '1 letra',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproducciones',
      one: '1 reproducción',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'Por recibir: $items';
  }

  @override
  String get syncSettingsTitle => 'Ajustes distintos (elige cuáles aplicar)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'aquí: $local, allí: $remote';
  }

  @override
  String get syncOn => 'activado';

  @override
  String get syncOff => 'desactivado';

  @override
  String get syncSettingUndo => 'Mostrar «Deshacer» tras una acción';

  @override
  String get syncSettingSortDirection => 'Dirección del orden';

  @override
  String get syncSettingShuffleEvery =>
      'Casuale+: cada cuántas canciones un sugerido';

  @override
  String get syncSettingCrossfade => 'Duración del fundido';

  @override
  String get syncRemovalNote =>
      'Algunos elementos se quitarán de la biblioteca de este dispositivo. Los archivos nunca se eliminan.';

  @override
  String syncApplyRemoving(int count) {
    return 'Aplicar y quitar $count';
  }

  @override
  String get syncNotMineNote =>
      'Solo llegan las playlists. Si esperabas más, marca este dispositivo como tuyo también en el otro.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sincronizados: $count elementos',
      one: 'Sincronizado: 1 elemento',
      zero: 'Nada que sincronizar',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return 'Ha llegado la $version';
  }

  @override
  String updateFrom(String version) {
    return 'desde la $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Actualizar ($size MB)';
  }

  @override
  String get updateSelfHint =>
      'La app se cierra, se actualiza y se reabre. Tus datos se quedan.';

  @override
  String get updateBrowserHint =>
      'Se abre el navegador para descargar el archivo. Tus datos se quedan.';

  @override
  String get updateKeepListening => 'Puedes seguir escuchando.';

  @override
  String get updateHighlight => 'Destacado';

  @override
  String get updateAlsoHere => 'También en esta versión';

  @override
  String updateFixes(int count) {
    return 'Correcciones ($count)';
  }

  @override
  String get updateFixesGeneric => 'Correcciones y mejoras';

  @override
  String get updateAllChanges => 'Todos los cambios en GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Actualizada a la $version';
  }

  @override
  String get whatsNewSafe =>
      'La biblioteca, las listas y los ajustes están donde los dejaste.';

  @override
  String get whatsNewStart => 'Listo';

  @override
  String get whatsNewTile => 'Novedades de la versión';

  @override
  String get updateNews => 'Novedades';

  @override
  String get updateNew => 'nueva';

  @override
  String get shareKindTrack => 'Canción';

  @override
  String get shareUntitled => 'Sin título';

  @override
  String get libraryHistorySub => 'Escuchado hace poco';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count géneros',
      one: '1 género',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos están fuera de las carpetas de la biblioteca',
      one: 'El archivo está fuera de las carpetas de la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Añadir a la biblioteca';

  @override
  String get openPortalFile =>
      'El archivo está fuera de las carpetas que la app puede leer: añade su carpeta desde la Biblioteca';

  @override
  String get flatpakDataTitle => '¿Datos de otra versión?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'Esta app Flatpak usa su propia carpeta de datos, vacía. Si antes usabas AppImage o deb, tu biblioteca está en $oldDir. Para traerla, cierra la app, pega este comando en un terminal (fuera de Flatpak) y vuelve a abrir la app: los datos y ajustes irán a $newDir. La app no copia nada por sí sola.';
  }

  @override
  String get flatpakDataCopy => 'Copiar comando';

  @override
  String get updateFlatpakHint =>
      'Descargo el archivo; luego cierra la app y pega el comando en un terminal.';

  @override
  String tableSortBy(String column) {
    return 'Ordenar por $column';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, ascendente';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, descendente';
  }

  @override
  String get tableNumberColumn => 'Número';

  @override
  String get viewDensity => 'Densidad de la cuadrícula';

  @override
  String get densitySmall => 'pequeña';

  @override
  String get densityMedium => 'mediana';

  @override
  String get densityLarge => 'grande';

  @override
  String get settingsPageShortcuts => 'Atajos';

  @override
  String get shortcutGroupPlayback => 'Reproducción';

  @override
  String get shortcutGroupNavigation => 'Navegación';

  @override
  String get shortcutGroupSearch => 'Buscar';

  @override
  String get shortcutGroupApp => 'App';

  @override
  String get shortcutPlayPause => 'Reproducir o pausar';

  @override
  String get shortcutPrevious => 'Canción anterior';

  @override
  String get shortcutNext => 'Canción siguiente';

  @override
  String get shortcutVolumeDown => 'Bajar el volumen';

  @override
  String get shortcutVolumeUp => 'Subir el volumen';

  @override
  String get shortcutBack => 'Atrás';

  @override
  String get shortcutForward => 'Adelante';

  @override
  String get shortcutReload => 'Recargar la página';

  @override
  String get shortcutSettings => 'Abrir los ajustes';

  @override
  String get shortcutSearch => 'Ir a Buscar';

  @override
  String get shortcutPasteLink => 'Buscar y pegar un enlace';

  @override
  String get shortcutShowList => 'Mostrar la lista de atajos';

  @override
  String get shortcutQuit => 'Salir de FreeKmusic';

  @override
  String get shortcutKeySpace => 'Espacio';

  @override
  String get trayPlayPause => 'Reproducir/Pausa';

  @override
  String get trayNext => 'Siguiente';

  @override
  String get trayShowHide => 'Mostrar/Ocultar';

  @override
  String get trayQuit => 'Salir';

  @override
  String get closeToTray => 'Al cerrar la ventana la música sigue';

  @override
  String get closeToTrayHint =>
      'Cerrar la ventana deja la música sonando de fondo, con el menú en la bandeja del sistema. Desactivado en Linux: GNOME muestra la bandeja solo con la extensión AppIndicator.';

  @override
  String get closeToTrayUnavailable =>
      'Este escritorio no tiene bandeja del sistema: la ventana siempre se cierra.';

  @override
  String get dropHint => 'Suelta para escuchar';

  @override
  String get dropRejected => 'Suelta solo archivos de audio, no carpetas';

  @override
  String get playlistSearchOrCreate => 'Busca o crea una lista';

  @override
  String playlistCreateNamed(String name) {
    return 'Crear «$name»';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Añadir a $n listas',
      one: 'Añadir a 1 lista',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Ya está';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Añadido a $n listas',
      one: 'Añadido a 1 lista',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'Ninguna lista llamada «$name»';
  }

  @override
  String get playlistAddFailed =>
      'No se pudieron añadir las canciones a una lista';

  @override
  String get smartMixSwitch => 'Añadir canciones parecidas que no tienes';

  @override
  String get offerNothingToSend => 'Ninguna de estas canciones se puede enviar';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent canciones',
      one: 'Enviada 1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n archivos no encontrados',
      one: '1 archivo no encontrado',
    );
    return '$_temp0 de $total a $name: $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent canciones',
      one: 'Enviada 1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n streams que no son de YouTube no se pueden enviar',
      one: '1 stream que no es de YouTube no se puede enviar',
    );
    return '$_temp0 de $total a $name: $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent canciones',
      one: 'Enviada 1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n no disponibles en este dispositivo',
      one: '1 no disponible en este dispositivo',
    );
    return '$_temp0 de $total a $name: $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent canciones',
      one: 'Enviada 1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n no se pueden enviar',
      one: '1 no se puede enviar',
    );
    return '$_temp0 de $total a $name: $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'Lista «$name»';
  }

  @override
  String continueOn(String name) {
    return 'Continuar en $name';
  }

  @override
  String continueFrom(String name) {
    return 'Continuar aquí desde $name';
  }

  @override
  String get continueUnreachable => 'No disponible';

  @override
  String get continueOutdated => 'Actualiza la app para continuar aquí';

  @override
  String get continueJamNote => 'Sal de la Jam para continuar en otro sitio';

  @override
  String continueListeningOn(String name) {
    return 'Escuchando en $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'Escuchando en $name: Continuar aquí';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Continuar aquí: $track';
  }

  @override
  String continueArrived(String name) {
    return 'Continuando desde $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones omitidas',
      one: '1 canción omitida',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'Continuando desde $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Continuar en $name: hecho';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name no es accesible';
  }

  @override
  String continueFailRefused(String name) {
    return '$name no ha aceptado';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name no ha respondido a tiempo';
  }

  @override
  String get continueFailBusy => 'Ya hay un traspaso en curso';

  @override
  String continueFailOutdated(String name) {
    return 'Actualiza la app en $name para continuar';
  }

  @override
  String get continueFailNothing => 'No hay nada sonando';

  @override
  String continueSharingWith(String name) {
    return 'Compartiendo canciones con $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return 'En $name suena $track';
  }

  @override
  String get continueSuggestionAction => 'Continuar aquí';

  @override
  String get continueSuggestionDismiss => 'Ahora no';

  @override
  String get continueSuggestSetting => 'Sugerir continuar aquí';

  @override
  String get continueSuggestSettingHint =>
      'Muestra un aviso cuando otro de tus dispositivos está reproduciendo';

  @override
  String get playlistDeleted => 'Lista eliminada';

  @override
  String get podcastDeleteFileTitle => '¿Eliminar el archivo?';

  @override
  String get podcastDeleteFileBody => 'Podrás volver a descargarlo.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count archivos?',
      one: '¿Eliminar 1 archivo?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody => 'Podrás volver a descargarlos.';

  @override
  String get podcastDeleteFiles => 'Eliminar los archivos';

  @override
  String get podcastMarkHeardMany => 'Marcar como escuchados';

  @override
  String get podcastMarkNotHeardMany => 'Marcar como no escuchados';

  @override
  String get podcastStateStarted => 'Empezado';

  @override
  String get podcastStateNotDownloaded => 'No descargado';

  @override
  String get podcastNoDescription => 'Sin descripción.';

  @override
  String get podcastFilterUnplayed => 'No escuchados';

  @override
  String get podcastFilterDownloaded => 'Descargados';

  @override
  String get podcastFilterStarted => 'Empezados';

  @override
  String get podcastEpisodeSearchHint => 'Buscar en los episodios';

  @override
  String get podcastOrderNewest => 'Mostrar primero los más recientes';

  @override
  String get podcastOrderOldest => 'Mostrar primero los más antiguos';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos no eliminados',
      one: '1 archivo no eliminado',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'La acción falló en algunos episodios';

  @override
  String get offlineAutoTitle => 'Descargar solas las canciones de las listas';

  @override
  String get offlineAutoSub =>
      'Descarga solo las canciones de las listas elegidas, sin datos móviles';

  @override
  String get offlineBatteryNotice =>
      'Descargar automáticamente consume batería';

  @override
  String get offlineListFavorites => 'Favoritos';

  @override
  String get offlineListDaylist => 'Daylist actual';

  @override
  String get offlineListRecent => 'Últimas 50 escuchadas';

  @override
  String get offlineCapTitle => 'Espacio para Offline';

  @override
  String offlineRowTitle(String size) {
    return 'Offline: $size';
  }

  @override
  String get offlineCleared => 'Área Offline vaciada';

  @override
  String get offlineDownloadNow => 'Descargar ahora';

  @override
  String get offlineMeteredAsk =>
      'Estás usando datos móviles. ¿Descargar de todos modos?';

  @override
  String get offlineSection => 'Offline';

  @override
  String offlineProgress(int done, int total) {
    return '$done de $total canciones';
  }

  @override
  String get offlineClearFailed => 'No se pudo vaciar el área Offline';

  @override
  String get offlineClearAsk =>
      '¿Vaciar el área Offline? Las canciones volverán al streaming.';

  @override
  String get offlineNoNetwork => 'Sin conexión: no se puede descargar ahora';

  @override
  String get resumeSection => 'Reanudar cuando conecto los auriculares';

  @override
  String get resumeHint =>
      'La cola sigue donde estaba cuando se conecta el dispositivo elegido';

  @override
  String get resumeNoDevices =>
      'Ningún dispositivo Bluetooth emparejado: empareja uno en los ajustes de Android';

  @override
  String get resumePermission =>
      'Hace falta el permiso de Bluetooth para ver los dispositivos';

  @override
  String get resumePermissionDenied =>
      'Permiso denegado: actívalo en los ajustes de la app';

  @override
  String get resumeReadFailed =>
      'No se pudieron leer los dispositivos Bluetooth';

  @override
  String get resumeAuto => 'Reanudar solo';

  @override
  String get resumeAutoHint =>
      'Android pide confirmar cada dispositivo, una sola vez';

  @override
  String resumeDevice(String name) {
    return 'Reanudar con $name';
  }

  @override
  String get betterMenu => 'Buscar una versión mejor';

  @override
  String get betterTitle => 'Versión mejor';

  @override
  String get betterSearching => 'Buscando en línea…';

  @override
  String get betterDownloading => 'Descargando la versión encontrada…';

  @override
  String get betterNotFound => 'En línea no hay una versión mejor de esta.';

  @override
  String get betterNow => 'Ahora';

  @override
  String get betterFound => 'Encontrada en línea';

  @override
  String get betterQuality => 'Calidad';

  @override
  String get betterDuration => 'Duración';

  @override
  String get betterFormat => 'Tipo de archivo';

  @override
  String get betterListenNow => 'Escuchar el archivo actual';

  @override
  String get betterListenFound => 'Escuchar la versión encontrada';

  @override
  String betterTruncated(int seconds) {
    return 'Tu archivo termina $seconds s antes que la versión encontrada: está cortado.';
  }

  @override
  String get betterTrashNote =>
      'El archivo antiguo va a la Papelera de la app durante 30 días: puedes restaurarlo desde ahí. Listas, reproducciones, favorito y letras se quedan con la canción. Las etiquetas se escriben en el archivo nuevo solo si la escritura de etiquetas está activada.';

  @override
  String get betterListenFirst =>
      'Escucha la versión encontrada antes de reemplazar.';

  @override
  String get betterReplace => 'Reemplazar';

  @override
  String get betterDiscard => 'Descartar';

  @override
  String get betterReplaced =>
      'Archivo reemplazado. El antiguo está en la Papelera de la app.';

  @override
  String get betterErrNetwork =>
      'Falló la red o la descarga: la canción no ha cambiado.';

  @override
  String get betterErrDeleteRefused =>
      'El sistema rechazó eliminar el archivo antiguo: la canción no ha cambiado.';

  @override
  String get betterErrIo => 'Error de archivo: la canción no ha cambiado.';

  @override
  String get trashTitle => 'Papelera de la app';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos, se guardan 30 días',
      one: '1 archivo, se guarda 30 días',
      zero: 'Vacía',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'La Papelera está vacía.';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String trashRestoreLabel(String title) {
    return 'Restaurar $title';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Caduca en $days días',
      one: 'Caduca en 1 día',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'Archivo restaurado.';

  @override
  String get trashRestoreFailed =>
      'La restauración ha fallado. Inténtalo de nuevo.';

  @override
  String get healthBetterVersion => 'Mejor versión';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count años',
      one: 'Hace 1 año',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Descargado aquí';

  @override
  String get smartFlagStreamOnly => 'Solo en streaming';

  @override
  String get smartFlagOffline => 'Disponible sin conexión';

  @override
  String get smartFieldDevice => 'En el dispositivo';

  @override
  String smartDeviceUpdated(String date) {
    return 'actualizado el $date';
  }

  @override
  String get smartDeviceNeverSynced => 'aún no sincronizado';

  @override
  String get smartDeviceUnknown => 'dispositivo desconocido';

  @override
  String get smartDeviceNone =>
      'Ningún dispositivo tuyo: marca un dispositivo emparejado como tuyo en Ajustes.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reproducir las canciones de hace $count años',
      one: 'Reproducir las canciones de hace 1 año',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Pasar todo a otro dispositivo';

  @override
  String get moveSectionHint =>
      'Pasa todo a otro dispositivo de la misma red. Este se queda como está.';

  @override
  String get moveSend => 'Enviar desde aquí';

  @override
  String get moveSendHint =>
      'Este es el antiguo: los datos y archivos salen de aquí.';

  @override
  String get moveReceive => 'Recibir aquí';

  @override
  String get moveReceiveHint => 'Este es el nuevo: espera a otro dispositivo.';

  @override
  String get moveOfferTitle => '¿Vienes de otro dispositivo?';

  @override
  String get moveOfferBody =>
      'Trae aquí tu biblioteca, listas, pódcasts y archivos de audio del móvil u ordenador antiguo. Basta la misma red Wi-Fi.';

  @override
  String get moveOfferNote =>
      'El dispositivo antiguo no pierde nada. Lo encuentras luego en Ajustes, en Pasar todo a otro dispositivo.';

  @override
  String get moveSkip => 'Omitir';

  @override
  String get movePhasePair => 'Emparejar';

  @override
  String get movePhaseCheck => 'Comprobar';

  @override
  String get movePhaseCopy => 'Transferir';

  @override
  String get movePhaseDone => 'Hecho';

  @override
  String get movePinTitle => 'Escribe este PIN en el antiguo';

  @override
  String get movePinBody =>
      'En el antiguo abre Ajustes, Copia de seguridad, Pasar todo a otro dispositivo, Enviar desde aquí y elige este dispositivo.';

  @override
  String get moveWaitingPin => 'Esperando al dispositivo antiguo';

  @override
  String get movePickTitle => 'Elige el dispositivo nuevo';

  @override
  String get movePickBody => 'El PIN está en el dispositivo que recibe.';

  @override
  String get moveNoPeers =>
      'No se encontró ningún dispositivo en la misma red.';

  @override
  String get moveChecking => 'Comprobando los dos dispositivos';

  @override
  String get moveAskingOld => 'Responde en el dispositivo antiguo';

  @override
  String get moveAskingOldBody =>
      'En el antiguo aparece la pregunta «¿Enviar todo aquí?».';

  @override
  String moveConfirmTitle(String name) {
    return '¿Enviar todo a $name?';
  }

  @override
  String get moveConfirmBody =>
      'Biblioteca, listas, pódcasts y archivos de audio se copian allí. Este dispositivo se queda como está.';

  @override
  String get moveConfirmSend => 'Enviar';

  @override
  String get moveSpaceTitle => 'Espacio insuficiente';

  @override
  String moveSpaceBody(String needed, String free) {
    return 'Hacen falta $needed, hay $free libres. Libera espacio en el nuevo y reintenta: no se copió nada.';
  }

  @override
  String get moveExistsTitle => 'Aquí ya hay canciones';

  @override
  String get moveExistsBody => '¿Qué hago con ellas?';

  @override
  String get moveReplace => 'Reemplazar';

  @override
  String get moveReplaceHint =>
      'El nuevo queda igual que el antiguo. Lo que hay ahora se elimina y la app se reinicia.';

  @override
  String get moveMerge => 'Combinar';

  @override
  String get moveMergeHint => 'Se añade lo que falta, sin eliminar nada.';

  @override
  String get moveCopying => 'Copiando los archivos de audio';

  @override
  String moveProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String moveCurrent(String name) {
    return 'Ahora: $name';
  }

  @override
  String get moveApplying => 'Colocando biblioteca y datos';

  @override
  String get moveDoneTitle => 'Traslado terminado';

  @override
  String get moveNeedsUpdate => 'Actualiza la app para el traslado';

  @override
  String get moveNeedsUpdateBody =>
      'El otro dispositivo tiene una versión de la app sin el traslado. Actualízala y reintenta.';

  @override
  String get moveUpdateThis => 'Actualiza la app en este dispositivo';

  @override
  String get moveUpdateThisBody =>
      'Los datos del otro dispositivo son más nuevos que esta app. Actualiza y reintenta.';

  @override
  String get moveDeclined => 'El dispositivo antiguo dijo que no.';

  @override
  String get moveRefused => 'Estos dos dispositivos no están emparejados.';

  @override
  String get moveBusy => 'Ya hay otro traslado en curso.';

  @override
  String get moveFailed => 'Algo salió mal: reintenta.';

  @override
  String get moveUnreachable =>
      'El otro dispositivo no responde. Revisa la red.';

  @override
  String get moveSendWait => 'Esperando al nuevo';

  @override
  String get moveSendWaitBody =>
      'Inicia el traslado en el nuevo: aquí aparecerá la pregunta.';

  @override
  String get moveSending => 'Enviando la biblioteca';

  @override
  String get moveSendingBody =>
      'Ningún archivo ni dato de este dispositivo se toca.';

  @override
  String get moveProgressLabel => 'Progreso del traslado';

  @override
  String movePinFrom(String name) {
    return 'Solicitud de $name';
  }

  @override
  String get moveIssuesTitle => 'No copiados o renombrados';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get moveReasonRenamedExists => 'renombrado: el nombre ya existía';

  @override
  String get moveReasonRenamedRefused =>
      'renombrado: el sistema de archivos rechazó el nombre';

  @override
  String get moveReasonUnreadable => 'no leído del dispositivo antiguo';

  @override
  String get moveReasonHashMismatch =>
      'el contenido difiere tras la transferencia';

  @override
  String get moveReasonNoSpace => 'sin espacio';

  @override
  String get moveReasonWriteFailed => 'no se pudo escribir';

  @override
  String get moveReasonCancelled => 'cancelado';

  @override
  String get moveSendEnded => 'La mudanza ha terminado';

  @override
  String get moveSendEndedBody =>
      'El dispositivo nuevo cerró la mudanza (terminada o cancelada). Puedes cerrar esta página.';

  @override
  String get moveKeepTitle => 'Traslado en curso';

  @override
  String get moveKeepText => 'FreeKmusic está moviendo la biblioteca.';

  @override
  String get moveKeepStop => 'Detener';

  @override
  String get moveStageData => 'Datos';

  @override
  String get moveStageFiles => 'Archivos';

  @override
  String moveFilesCount(String done, String total) {
    return '$done de $total archivos';
  }

  @override
  String get moveEtaLabel => 'Tiempo estimado';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'cerca de $minutes minutos',
      one: 'cerca de 1 minuto',
      zero: 'menos de un minuto',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'Puedes apagar la pantalla: si la red se cae, continúa donde se quedó.';

  @override
  String moveAnnounce(int percent) {
    return 'Traslado: $percent %';
  }

  @override
  String get moveLiteTitle => 'Versión lite';

  @override
  String get moveLiteBody =>
      'Las canciones en streaming no sonarán en esta versión.';

  @override
  String get moveLiteContinue => 'Continuar';

  @override
  String get moveResumeTitle => '¿Reanudar el traslado?';

  @override
  String moveResumeBody(String name) {
    return 'El traslado desde $name se interrumpió. Los archivos ya copiados y comprobados no se copian de nuevo.';
  }

  @override
  String get moveResume => 'Reanudar';

  @override
  String get moveRestart => 'Empezar de nuevo';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String moveSumPlaylists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listas',
      one: '1 lista',
    );
    return '$_temp0';
  }

  @override
  String moveSumCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos copiados',
      one: '1 archivo copiado',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos omitidos',
      one: '1 archivo omitido',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'En el otro dispositivo abre «Enviar desde aquí»: espero a que esté listo.';

  @override
  String get moveStoppedByOld =>
      'El otro dispositivo detuvo la mudanza. Lo que ya llegó se queda: puedes reanudar más tarde.';

  @override
  String get lcheckTitle => 'Control de la biblioteca';

  @override
  String get lcheckInOrder => 'Canciones en orden';

  @override
  String lcheckOutOf(String total) {
    return 'de $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones tienen',
      one: '1 canción tiene',
    );
    return '$_temp0 al menos un problema. Una canción puede estar en varias secciones.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder canciones en orden de $total';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count controles, una regla cada uno',
      one: '1 control, una regla',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Nada en línea';

  @override
  String get lcheckNothingFoundSub => 'La búsqueda en línea no dio datos';

  @override
  String get lcheckNothingFoundRule =>
      'Regla: la búsqueda en línea no encontró nada y no elegiste “Está bien así”.';

  @override
  String get lcheckNothingFoundEmpty =>
      'Ninguna canción sin resultados en línea.';

  @override
  String get lcheckMissingTagsTitle => 'Sin datos';

  @override
  String get lcheckMissingTagsSub =>
      'Falta artista, álbum, año o género en las etiquetas';

  @override
  String get lcheckMissingTagsRule =>
      'Regla: en las etiquetas falta el artista, el álbum, el año o el género.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Todas las canciones tienen artista, álbum, año y género.';

  @override
  String get lcheckNoCoverTitle => 'Sin carátula';

  @override
  String get lcheckNoCoverSub =>
      'Ninguna imagen en el archivo ni en la carpeta';

  @override
  String get lcheckNoCoverRule => 'Regla: la canción no tiene carátula.';

  @override
  String get lcheckNoCoverEmpty => 'Todas las canciones tienen carátula.';

  @override
  String get lcheckNoLyricsTitle => 'Sin letra';

  @override
  String get lcheckNoLyricsSub => 'Ni sincronizada ni simple';

  @override
  String get lcheckNoLyricsRule =>
      'Regla: la canción no tiene ni letra sincronizada ni letra simple.';

  @override
  String get lcheckNoLyricsEmpty => 'Todas las canciones tienen letra.';

  @override
  String get lcheckMissingTitle => 'No encontrados';

  @override
  String get lcheckMissingSub => 'Archivo ya no está en el dispositivo';

  @override
  String get lcheckMissingRule =>
      'Regla: el archivo ya no está en la ruta guardada. La canción sigue en las listas hasta que la quites.';

  @override
  String get lcheckMissingEmpty => 'Todos los archivos están en su sitio.';

  @override
  String get lcheckDuplicatesTitle => 'Duplicados';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos',
      one: '1 grupo',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Regla: misma grabación, duración dentro de 3 s. Los grupos marcados “No son duplicados” no cuentan.';

  @override
  String get lcheckDuplicatesEmpty => 'Ningún duplicado que unir.';

  @override
  String get lcheckBrokenTitle => 'Archivos dañados';

  @override
  String get lcheckBrokenSub => 'No se abren o están dañados';

  @override
  String get lcheckBrokenRule =>
      'Regla: el archivo está pero no tiene duración legible o está vacío.';

  @override
  String get lcheckBrokenEmpty => 'Ningún archivo dañado.';

  @override
  String get lcheckLowQualityTitle => 'Baja calidad';

  @override
  String get lcheckLowQualitySub => 'Menos de 128 kbps';

  @override
  String get lcheckLowQualityRule =>
      'Regla: formato con pérdida por debajo de 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'Ninguna canción por debajo de 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'Ya no disponibles en línea';

  @override
  String get lcheckUnavailableSub => 'Canción retirada del catálogo en línea';

  @override
  String get lcheckUnavailableRule =>
      'Regla: la canción guardada desde YouTube ya no se abre en línea.';

  @override
  String get lcheckUnavailableEmpty =>
      'Todas las canciones guardadas siguen en línea.';

  @override
  String get lcheckSearch => 'Buscar';

  @override
  String lcheckSearchAll(int count) {
    return 'Buscar todos ($count)';
  }

  @override
  String get lcheckRetry => 'Reintentar';

  @override
  String get lcheckRelocate => 'Localizar';

  @override
  String get lcheckHide => 'Ocultar';

  @override
  String get lcheckDismiss => 'Está bien así';

  @override
  String get lcheckIgnoreAll => 'Ignorar…';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Ignorar $count canciones?',
      one: '¿Ignorar 1 canción?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'Las canciones salen de esta sección. Las ocultas vuelven desde “Canciones ocultas”.';

  @override
  String lcheckShowMore(int count) {
    return 'Mostrar $count más';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Quitar de la biblioteca ($count)';
  }

  @override
  String get lcheckRemoveNote => 'Se pide confirmación: el archivo no se toca.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Quitar $count canciones de la biblioteca?',
      one: '¿Quitar 1 canción de la biblioteca?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'Los archivos ya no están. Pierdes favoritos y listas de estas canciones.';

  @override
  String get lcheckRemoveBodyStreams =>
      'Siguen en las listas y el historial; solo salen de la biblioteca.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas de la biblioteca',
      one: '1 canción quitada de la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ocultas',
      one: '1 canción oculta',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ignoradas',
      one: '1 canción ignorada',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Eliminar también los archivos ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias ocultas',
      one: '1 copia oculta',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Escaneo iniciado: los archivos movidos dentro de las carpetas de la biblioteca vuelven solos.';

  @override
  String get lcheckCheckNow => 'Comprobar ahora';

  @override
  String get lcheckNotChecked => 'Sin comprobar.';

  @override
  String get lcheckNotCheckedBody =>
      'La comprobación usa la red y no empieza sola: sin cifra hasta que la inicies.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done de $total';
  }

  @override
  String get lcheckPartial =>
      'Comprobación detenida: YouTube pidió ir más despacio. El resultado es parcial.';

  @override
  String get lcheckRecheck => 'Comprobar de nuevo';

  @override
  String lcheckCheckedOn(int count) {
    return 'Comprobadas $count canciones.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Huella $fingerprint, emparejado el $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Quitar los antiguos «$name» ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos antiguos',
      one: '1 dispositivo antiguo',
    );
    return '¿Quitar $_temp0 «$name»?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Solo queda el más reciente (emparejado el $date). Para enviar de nuevo a los demás sin PIN tendréis que emparejaros otra vez.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos marcados como «míos» se quedan',
      one: '1 dispositivo marcado como «mío» se queda',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return '¿Quitar el servidor $broker?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'Sale de la lista; puedes añadirlo de nuevo o restaurar los predeterminados.';

  @override
  String get devicesSyncShort => 'Sincronizar';

  @override
  String get devicesOtherSection => 'Otros';

  @override
  String get devicesSettingsHint =>
      'Enviar, Continuar aquí, Jam, Sincronizar: todo desde ahí';

  @override
  String get manualConnectionOn => 'Recibir de la red local: activado';

  @override
  String get shareManualIntro =>
      'Solo hace falta si los dispositivos no se encuentran solos';

  @override
  String get shareOpenDevices => 'Abrir Dispositivos';

  @override
  String get shareConnectTitle => 'Coger de otro dispositivo';

  @override
  String get shareAddressHelp =>
      'Escribe lo que ves en el otro, en «Conectar a mano».';

  @override
  String get sharePinHelp => '6 cifras, cambia en cada solicitud.';

  @override
  String get shareMineTitle => 'Deja que cojan';

  @override
  String get offlineChoiceHint => 'Elige cómo guardar estas canciones sin red';

  @override
  String get offlineForever => 'Para siempre';

  @override
  String get offlineManaged => 'Gestionadas por la app';

  @override
  String get offlineNone => 'No guardar sin conexión';

  @override
  String get offlineAutoAsk =>
      '¿Activar «Descargar solas las canciones de las listas»?';

  @override
  String get offlineAutoAskBody =>
      'Está desactivado: las canciones gestionadas no se descargarán hasta que lo actives. Vale para todas las listas gestionadas.';

  @override
  String get offlineAutoAskYes => 'Activar';

  @override
  String get mobileDataTitle => 'Usar datos móviles';

  @override
  String get mobileDataOnHint => 'Activado: todo puede usar datos móviles.';

  @override
  String get mobileDataOffHint =>
      'Desactivado: todo espera al Wi-Fi, salvo las excepciones elegidas en «Más opciones».';

  @override
  String get mobileDataExceptions => 'También con datos móviles';

  @override
  String get mobileDataPrefetch => 'Precargar las canciones de la cola';

  @override
  String get mobileDataPrefetchHint => 'Hasta 3 canciones por adelantado';

  @override
  String get mobileDataEnrich =>
      'Completar los datos también con datos móviles';

  @override
  String get mobileDataEnrichHint => 'Carátulas, letras y etiquetas de la red';

  @override
  String get mobileDataSuggestions => 'Sugerencias, Casuale+ y Daylist';

  @override
  String get mobileDataSuggestionsHint =>
      'Propuestas que se descargan de la red';

  @override
  String get mobileDataReleases => 'Novedades';

  @override
  String get mobileDataReleasesHint =>
      'Comprobación de novedades de los artistas';

  @override
  String get mobileDataNoteFree =>
      'Solo con «Usar datos móviles» desactivado: cada función elegida usa datos también fuera del Wi-Fi.';

  @override
  String get mobileDataWhyWaiting =>
      'Precarga, enriquecimiento, sugeridos y novedades no empiezan con datos móviles: esperan al Wi-Fi.';

  @override
  String get shufflePlusMobileDataHint =>
      'Se ajusta en Red y dispositivos, Más opciones, Datos móviles: excepciones';

  @override
  String get offlineManagedOn => 'Gestionadas por la app, activo';

  @override
  String get offlineMenuOn => 'Offline, activo';

  @override
  String get offlineMenuOff => 'Offline, desactivado';

  @override
  String get memoryCacheGeneral => 'Caché general';

  @override
  String get memoryStreamCache => 'Streaming';

  @override
  String get memoryStreamCacheHint => 'Canciones escuchadas en línea';

  @override
  String get memoryCoversHint => 'Se recrean en el próximo escaneo';

  @override
  String get memoryClearGeneralTitle => '¿Vaciar la caché general?';

  @override
  String get memoryClearGeneralBody =>
      'Las imágenes, búsquedas, el catálogo en línea y la caché Jam se descargarán de nuevo cuando hagan falta. Canciones, carátulas y reproducciones se conservan.';

  @override
  String get memoryClearStreamTitle => '¿Vaciar la caché de streaming?';

  @override
  String get memoryClearStreamBody =>
      'Las canciones escuchadas en línea se descargarán de nuevo al reproducirlas. La canción actual y la cola se conservan.';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get autoBackupChooseFolder => 'Elige dónde guardarla';

  @override
  String get rememberedValuesReset =>
      'Restablecer velocidad, retardo y karaoke';

  @override
  String get rememberedValuesHint =>
      'La velocidad de reproducción, la latencia de la Jam y el nivel del karaoke vuelven a su valor inicial.';

  @override
  String get rememberedValuesDone => 'Valores restablecidos';

  @override
  String searchOnlineRow(String query) {
    return 'Buscar en línea: $query';
  }

  @override
  String get podcastsBackground => 'Actualizar los pódcast en segundo plano';

  @override
  String get podcastsBackgroundHint =>
      'Una vez al día, solo con Wi-Fi (o con los datos móviles activados). En el ordenador avisa de los episodios nuevos.';

  @override
  String get podcastsNewEpisodesTitle => 'Episodios nuevos';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios nuevos',
      one: '1 episodio nuevo',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Repetido: la misma pista de arriba';

  @override
  String get newerDatabaseTitle => 'Biblioteca de una versión más reciente';

  @override
  String get newerDatabaseBody =>
      'Los datos de esta app los guardó una versión más reciente. Para no dañarlos, esta versión no los abre ni los modifica. Reinstala la versión nueva o restaura una copia de seguridad.';

  @override
  String get confirmRemoveFolderHides =>
      'Las canciones de la carpeta se ocultan de la biblioteca; el historial y las listas se conservan; vuelven si añades la carpeta de nuevo. Los archivos no se tocan.';

  @override
  String get databaseErrorTitle => 'No se pudo abrir la biblioteca';

  @override
  String get databaseErrorBody =>
      'Se produjo un error al abrir los datos de la app. Reinicia la app; si el error continúa, reinstala la versión más reciente o restaura una copia de seguridad.';

  @override
  String get settingsNoticeBackup =>
      'Ajustes restaurados desde la copia de seguridad';

  @override
  String get settingsNoticePlugin =>
      'Ajustes restaurados desde el archivo anterior';

  @override
  String get settingsNoticeReset =>
      'Ajustes restablecidos: el archivo no se podía leer';

  @override
  String get memoryTagCopies => 'Copias de etiquetas';

  @override
  String get memoryClearTagCopiesTitle => '¿Eliminar las copias de etiquetas?';

  @override
  String get memoryClearTagCopiesBody =>
      'Se eliminarán las copias de los archivos originales guardadas antes de cada cambio de etiquetas: ya no podrás restaurar las etiquetas anteriores. Las canciones no cambian.';

  @override
  String get memoryTagCopiesCleared => 'Copias de etiquetas eliminadas';

  @override
  String get moveReasonAlreadyThere =>
      'ya estaba con el mismo contenido: no se copió de nuevo';

  @override
  String get restoreNewerApp =>
      'Esta copia viene de una versión más reciente de FreeKmusic: actualiza la app e inténtalo de nuevo.';

  @override
  String get memoryBeforeRestore => 'Copia antes de la restauración';

  @override
  String get memoryBeforeRestoreHint =>
      'La base de datos anterior, guardada unos arranques';

  @override
  String get memoryClearBeforeRestoreTitle =>
      '¿Eliminar la copia anterior a la restauración?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'La base de datos como estaba antes de la restauración se eliminará: no podrás volver atrás. La música no cambia.';

  @override
  String get memoryBeforeRestoreCleared => 'Copia eliminada';

  @override
  String get jamCommandUnreachable =>
      'Anfitrión inaccesible: comando no enviado';

  @override
  String get jamCommandRefused => 'La Jam rechazó el comando';

  @override
  String get continueNotRestored => 'No se pudo restaurar la cola anterior';

  @override
  String get settingsNotSaved =>
      'No se pueden guardar los ajustes: los últimos cambios pueden perderse al reiniciar';

  @override
  String get podcastErrOffline =>
      'No se puede conectar: revisa la conexión a internet.';

  @override
  String get logMixDiffers =>
      'Mezcla o versión distinta: revisa antes de aceptar.';

  @override
  String get smartNoFilterShort => 'Sin filtros';

  @override
  String get daylistSaveAsPlaylist => 'Guardar como lista';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las $count canciones actuales, una copia que ya no cambia.',
      one: 'La canción actual, una copia que ya no cambia.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Lista «$name» creada';
  }

  @override
  String get daylistSavedOpen => 'Abrir';

  @override
  String get daylistSaveFailed =>
      'No se pudo guardar la lista. Inténtalo de nuevo.';

  @override
  String get daylistRegenerate => 'Regenerar';

  @override
  String highlightsMonthSemantics(String time) {
    return 'Este mes has escuchado $time';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'Este mes has escuchado $time, $delta';
  }

  @override
  String get excludeFromStats => 'Excluir de las estadísticas';

  @override
  String get includeInStats => 'Volver a incluir en las estadísticas';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones excluidas de las estadísticas',
      one: '1 canción excluida de las estadísticas',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones incluidas de nuevo en las estadísticas',
      one: '1 canción incluida de nuevo en las estadísticas',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Excluidas de las estadísticas ($count)';
  }

  @override
  String get statsReadmit => 'Volver a incluir';

  @override
  String statsReadmitLabel(String title) {
    return 'Volver a incluir $title en las estadísticas';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones excluidas o readmitidas en las estadísticas',
      one: '1 canción excluida o readmitida en las estadísticas',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Excluidas de las estadísticas';

  @override
  String get statsExcludedHelp =>
      'Estas canciones no cuentan en reproducciones, más escuchadas ni tiempo total. Siguen en la biblioteca y se reproducen como siempre.';

  @override
  String get statsExcludedEmpty =>
      'Ninguna canción excluida. Desde el menú ⋮ de una canción puedes excluirla de las estadísticas.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Clásica';

  @override
  String get eqPresetElectronic => 'Electrónica';

  @override
  String get eqPresetHiphop => 'Hip-hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Acústica';

  @override
  String get eqPresetPodcast => 'Voz/Podcast';

  @override
  String get eqPresetBassBoost => 'Graves potenciados';

  @override
  String get eqUnavailableDesktop =>
      'El ecualizador no está disponible en el ordenador.';

  @override
  String get shazamNote =>
      'Aquí encuentras las canciones que compartes desde Shazam. No hay un enlace automático: en Shazam toca Compartir y elige FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones por revisar',
      one: '1 canción por revisar',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perfiles',
      one: '1 perfil',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Unidos el $date';
  }

  @override
  String get artistUnknownProfile => 'Perfil desconocido';

  @override
  String get smartPreviewTitle => 'Vista previa';

  @override
  String smartPreviewMatches(String cards) {
    return 'Coincide con: $cards';
  }

  @override
  String get smartPreviewEmpty => 'Ninguna canción cumple las reglas.';

  @override
  String get smartPreviewError =>
      'Vista previa no disponible. Revisa las reglas.';

  @override
  String get smartPreviewLoading => 'Cargando la vista previa';

  @override
  String get trimSection => 'Recorte';

  @override
  String get trimStart => 'Inicio';

  @override
  String get trimEnd => 'Fin';

  @override
  String trimHelp(String duration) {
    return 'Formato m:ss. Vacío = sin punto. Parte reproducida: $duration.';
  }

  @override
  String get trimRestoreWhole => 'Restaurar completo';

  @override
  String get trimErrFormat => 'Escribe el tiempo como m:ss, por ejemplo 3:50';

  @override
  String get trimErrNegative => 'El tiempo no puede ser negativo';

  @override
  String trimErrPastEnd(String duration) {
    return 'Más allá del final del archivo ($duration)';
  }

  @override
  String get trimErrTooShort => 'Quedarían menos de 5 segundos';

  @override
  String get trimErrEpisode => 'Los episodios no se recortan';

  @override
  String get trimmedLabel => 'recortado';

  @override
  String get listenWhole => 'Escuchar completo';

  @override
  String get trimDroppedNotice => 'El archivo cambió: se quitó el recorte.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Formato desconocido';

  @override
  String get memoryFormatEmpty => 'Ninguna canción en este formato';

  @override
  String get trimErrNotFound => 'La pista cambió o ya no existe: no se guardó';

  @override
  String get trimMenuEntry => 'Recortar inicio/fin';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, archivo completo $duration';
  }

  @override
  String get trimPlayedLabel => 'Duración';

  @override
  String trimStepBack(String field) {
    return '$field: 1 segundo atrás';
  }

  @override
  String trimStepForward(String field) {
    return '$field: 1 segundo adelante';
  }

  @override
  String get trimPreviewStart => 'Escuchar desde el inicio';

  @override
  String get trimPreviewEnd => 'Escuchar el final';

  @override
  String get trimOpenEditor => 'Abrir editor';

  @override
  String get bulkTrimEntry => 'Saltar inicio/final…';

  @override
  String get bulkTrimClear => 'Quitar recorte';

  @override
  String get bulkTrimTitle => 'Saltar inicio/final';

  @override
  String get bulkTrimSkipStart => 'Saltar los primeros (segundos)';

  @override
  String get bulkTrimCutEnd => 'Quitar los últimos (segundos)';

  @override
  String get bulkTrimNote =>
      'Igual para todos. Las canciones que quedarían por debajo de 5 segundos y los episodios no se tocan.';

  @override
  String get bulkTrimApply => 'Aplicar';

  @override
  String get bulkTrimCleared => 'Recortes quitados';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed recortadas',
      one: '1 recortada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped omitidas',
      one: '1 omitida',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n recortes de canciones',
      one: '1 recorte de canción',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'escuchado hasta ahora';

  @override
  String get highlightsLongestDay => 'Día más largo:';

  @override
  String get shareNoQrNote =>
      'Sin código QR: la lista es demasiado larga para un QR legible. Usa el enlace.';

  @override
  String get sharedPlaylistBar => 'Playlist compartida';

  @override
  String get sharedTrackBar => 'Canción compartida';

  @override
  String get sharedViaLink => 'Compartida con un enlace';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0, $minutes min';
  }

  @override
  String get sharedLinkingTitle => 'Enlazando las canciones con YouTube Music…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done de $total. Ya puedes pulsar Reproducir.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no encontradas',
      one: '1 canción no encontrada',
    );
    return '$_temp0 en YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'Siguen en la lista: prueba a buscarlas una por una.';

  @override
  String get sharedOfflineTitle => 'Estás sin conexión.';

  @override
  String get sharedOfflineListBody =>
      'La lista está aquí, pero para escuchar y guardar hace falta red.';

  @override
  String get sharedOfflineTrackBody =>
      'El título y el artista están, para escuchar hace falta red.';

  @override
  String get sharedLiteTitle => 'Esta versión no reproduce desde YouTube.';

  @override
  String get sharedLiteListBody =>
      'Puedes ver la lista y copiar el enlace; para escuchar hace falta la versión completa de FreeKmusic.';

  @override
  String get sharedFullVersion => 'Versión completa';

  @override
  String get sharedNotFoundRow => 'no encontrada';

  @override
  String get sharedFind => 'Buscar';

  @override
  String sharedFindLabel(String title) {
    return 'Buscar $title';
  }

  @override
  String get sharedUntitledRow => 'Canción de YouTube Music';

  @override
  String get sharedSavedBtn => 'Guardada';

  @override
  String get sharedSavedNoteTitle => 'En la biblioteca.';

  @override
  String get sharedSavedNoteBody =>
      'La encuentras también sin conexión: quedan título, artista y carátula.';

  @override
  String get sharedTrackGoneTitle =>
      'Esta canción ya no está disponible en YouTube Music.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'Puedes buscar «$query» en el catálogo.';
  }

  @override
  String get sharedFindCatalog => 'Buscar en el catálogo';

  @override
  String sharedMoreOf(String artist) {
    return 'Más canciones de $artist';
  }

  @override
  String get sharedOpenYtm => 'Abrir en YouTube Music';

  @override
  String get sharedOpenWebPage => 'Abrir la página';

  @override
  String get sharedInLibrary => 'En la biblioteca';

  @override
  String get sharedCheckTitle => 'No se pudieron comprobar algunas canciones.';

  @override
  String get sharedCheckBody =>
      'YouTube Music no ha respondido. Inténtalo de nuevo en un momento.';

  @override
  String get sharedCheckRow => 'por comprobar';

  @override
  String sharedRetryLabel(String title) {
    return 'Reintentar $title';
  }

  @override
  String get sharedFileBar => 'Archivo recibido';

  @override
  String sharedFileFrom(String folder) {
    return 'Archivo recibido de «$folder»';
  }

  @override
  String get sharedImport => 'Importar';

  @override
  String get sharedImportedBtn => 'Importada';

  @override
  String sharedFileNoteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones.',
      one: '1 canción.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ya están en tu biblioteca.',
      one: '1 ya está en tu biblioteca.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'El archivo trae también la letra de $_temp0: se quedan con la lista.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found de $total canciones listas.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No encontré $count: puedes buscarlas abajo.',
      one: 'No encontré una: puedes buscarla abajo.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Lista importada: $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Lista importada: $found de $total canciones';
  }

  @override
  String get sharedFileOpen => 'Abrir';

  @override
  String get sharedFileUnreadable => 'No se puede leer este archivo';

  @override
  String get sharedFileEmpty => 'El archivo no tiene canciones';

  @override
  String get translateSaved => 'Traducción guardada';

  @override
  String get translateAgain => 'Traducir de nuevo';

  @override
  String get panelsLabel => 'Paneles';

  @override
  String get lyricsEdgeHint => 'Toca o arrastra hacia arriba para abrir';

  @override
  String get lyricsSynced => 'Sincronizada';

  @override
  String get lyricsNotSynced => 'Sin sincronizar';

  @override
  String get lyricsNotSyncedNote =>
      'Esta letra no está sincronizada: desplázala tú mientras escuchas.';

  @override
  String get lyricsEmptyTitle => 'No hay letra para esta canción';

  @override
  String get lyricsEmptyHelp => 'Puedes buscarla en internet o escribirla tú.';

  @override
  String get lyricsSearching => 'Buscando la letra…';

  @override
  String get lyricsSearchingHelp => 'Suele tardar unos segundos.';

  @override
  String get panelServiceDown => 'Servicio no disponible';

  @override
  String get lyricsSearchFailedHelp =>
      'No se puede buscar la letra ahora. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get instrumentalHelp => 'Aquí no hay nada que cantar.';

  @override
  String get lyricsWriteAnyway => 'Escribir una letra igualmente';

  @override
  String get curiosityNever => 'Curiosidades aún sin buscar';

  @override
  String get curiosityNeverHelp =>
      'Busca una historia sobre la canción y quién la escribió.';

  @override
  String get curiositySearching => 'Buscando curiosidades…';

  @override
  String get curiosityNone => 'No se encontraron curiosidades';

  @override
  String get curiosityNoneHelp =>
      'No se encontró nada sobre la canción ni sobre el artista.';

  @override
  String get curiosityFailedHelp =>
      'No se puede acceder a las fuentes. Inténtalo dentro de un momento.';

  @override
  String get searchAgain => 'Buscar de nuevo';

  @override
  String get creditsLoading => 'Actualizando los créditos…';

  @override
  String get creditsEmpty => 'No hay créditos para esta canción';

  @override
  String get creditsKeptHelp =>
      'Los créditos guardados siguen aquí. Inténtalo cuando haya red.';

  @override
  String get creditsPeople => 'Personas';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'A continuación';

  @override
  String get queueEmptyHelp =>
      'Añade canciones desde la biblioteca o desde un álbum.';

  @override
  String get panelRadioEmpty =>
      'La radio en directo no tiene letra, curiosidades ni créditos.';

  @override
  String get lyricsMoreActions => 'Más sobre la letra';

  @override
  String get lyricsMore => 'Más';

  @override
  String get creditRoleArtist => 'Artista';

  @override
  String get creditsType => 'Tipo';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Contenido';

  @override
  String get settingsPlayerBars => 'Barras de frecuencia';

  @override
  String get settingsPlayerBarsHint =>
      'En el reproductor, barras alrededor de la carátula que siguen la música';

  @override
  String get memorySpectra => 'Análisis para las barras';

  @override
  String jamOfHost(String name) {
    return 'Jam de $name';
  }

  @override
  String get jamInviteShort => 'Invitar';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Añadido por $name';
  }

  @override
  String get jamStatHere => 'Suena aquí';

  @override
  String jamStatHereAnd(String names) {
    return 'y $names';
  }

  @override
  String get jamStatNotHere => 'No suena aquí:';

  @override
  String jamStatFrom(String names) {
    return 'el sonido sale de $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'retardo $ms ms';
  }

  @override
  String get jamOutputsShort => 'Salidas';

  @override
  String get jamTrackDetails => 'Detalles de la canción';

  @override
  String get jamShareLink => 'Compartir el enlace';

  @override
  String get jamEndForAll => 'Terminar la Jam para todos';

  @override
  String get jamWaitingSomeone => '¿Esperas a alguien?';

  @override
  String get jamAddSongs => 'Añadir canciones';

  @override
  String get jamMetaLoading => 'Cargando la información…';

  @override
  String jamTurnsOrder(String names) {
    return 'Por turnos: $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'Turno para $name';
  }

  @override
  String get jamShuffleTogether => 'Aleatorio: apagado en «Cola conjunta»';

  @override
  String get jamTogetherModesNote =>
      '«Cola conjunta»: los turnos siguen el orden, así que el aleatorio está apagado y «Repetir» vale solo para una canción.';

  @override
  String get jamHostTooOld =>
      'El anfitrión tiene una app antigua: botón quitado';

  @override
  String get jamSleepNote => 'Solo se detiene tu teléfono.';

  @override
  String jamHeartFileOf(String name) {
    return 'archivo de $name';
  }

  @override
  String get bgMesh => '3-4 colores';

  @override
  String get bgBlobs => 'Manchas suaves';

  @override
  String get bgWaves => 'Olas';

  @override
  String get bgCover => 'De la carátula';

  @override
  String get bgStyle => 'Estilo';

  @override
  String get bgMeshA => 'Suave';

  @override
  String get bgMeshB => 'En franjas';

  @override
  String get bgBlobsA => 'Nubes';

  @override
  String get bgBlobsB => 'Gotas';

  @override
  String get bgWavesA => 'Capas';

  @override
  String get bgWavesB => 'Curvas de nivel';

  @override
  String get bgCoverA => 'Colores difuminados';

  @override
  String get bgCoverB => 'Carátula desenfocada';

  @override
  String bgColors(int count) {
    return 'Colores ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Color $n';
  }

  @override
  String get bgAddColor => 'Añadir un color';

  @override
  String get bgRemoveColor => 'Quitar un color';

  @override
  String get bgPresetSunset => 'Atardecer';

  @override
  String get bgPresetLagoon => 'Laguna';

  @override
  String get bgPresetForest => 'Bosque';

  @override
  String get bgPresetRaspberry => 'Frambuesa';

  @override
  String get bgPresetPaper => 'Papel';

  @override
  String get bgPresetEmber => 'Brasa';

  @override
  String get bgCoverColors =>
      'Tomados de la carátula de la canción en reproducción: cambian con la canción.';

  @override
  String get bgIntensity => 'Intensidad';

  @override
  String get bgAnimated => 'Fondo animado';

  @override
  String get bgAnimatedHint => 'Se detiene con las animaciones reducidas';

  @override
  String get themeColorAdapted => 'adaptado para que se lea';

  @override
  String get themeFaintAsMuted =>
      'sobre fondos de color es igual al texto secundario';

  @override
  String get bgIntensityHint =>
      'Más baja: colores más cercanos al tema. El texto sigue siendo legible con cualquier valor.';

  @override
  String get bgAdapted => 'Adaptados para leer bien';

  @override
  String get bgNoneAdapted => 'Ningún color que adaptar';

  @override
  String bgRatio(String ratio) {
    return 'Texto secundario $ratio:1, legible';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Texto secundario $ratio:1, legible, colores oscurecidos';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Texto secundario $ratio:1, legible, colores aclarados';
  }

  @override
  String get statsArtistOfMonth => 'Artista del mes';

  @override
  String get statsArtistOfYear => 'Artista del año';

  @override
  String get statsShowAll => 'Ver todo';

  @override
  String get statsShowAllArtists => 'Ver todos los artistas';

  @override
  String get statsShowAllTracks => 'Ver todas las canciones';

  @override
  String get statsShowAllAlbums => 'Ver todos los álbumes';

  @override
  String get statsPlayedTracks => 'Canciones escuchadas';

  @override
  String get statsFewNote =>
      'Con menos de 10 reproducciones solo se ven el tiempo y las canciones. Artistas, álbumes y horas aparecen a partir de 10 reproducciones.';

  @override
  String get statsEmptyHelp => 'Escucha una canción y vuelve aquí.';

  @override
  String get statsTableToggle => 'Ver los datos como tabla';

  @override
  String get statsBarPrevious => 'Valor anterior';

  @override
  String get statsBarNext => 'Valor siguiente';

  @override
  String get statsLongestDay => 'Día más largo';

  @override
  String get statsLongestMonth => 'Mes más largo';

  @override
  String get statsHoursTitle => 'A qué hora escuchas';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, más que en cualquier otra hora';
  }

  @override
  String statsRangeDays(String from, String to, String month) {
    return '$from–$to de $month';
  }

  @override
  String statsRangeMonths(String from, String to, String year) {
    return '$from–$to de $year';
  }

  @override
  String statsComparedTo(String range, String time) {
    return 'respecto a $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'El mismo tiempo que $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time más';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time menos';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours h';
  }

  @override
  String statsToday(String day) {
    return '$day (hoy)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'respecto a $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name quiere entrar en tu Jam';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count solicitudes para tu Jam',
      one: '1 solicitud para tu Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count solicitudes para entrar',
      one: '1 solicitud para entrar',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Abrir las solicitudes';

  @override
  String get jamRequestsTitle => 'Solicitudes para entrar';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Solicitudes para entrar ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count solicitudes para entrar',
      one: '1 solicitud para entrar',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quieren entrar en tu Jam.',
      one: 'Quiere entrar en tu Jam.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quieren empezar una Jam: la música sale de este dispositivo.',
      one: 'Quiere empezar una Jam: la música sale de este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count solicitudes para empezar una Jam',
      one: '1 solicitud para empezar una Jam',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'Ver';

  @override
  String get jamRequestsEmpty => 'No hay solicitudes';

  @override
  String get jamRequestLan => 'Red local';

  @override
  String get jamRequestRemote => 'A distancia';

  @override
  String get jamRequestLeft => 'restantes';

  @override
  String get jamRequestEnding => 'caduca pronto';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Caducó a las $time';
  }

  @override
  String get jamRequestRemove => 'Quitar de la lista';

  @override
  String jamRequestMore(String name) {
    return 'Más sobre $name';
  }

  @override
  String jamRequestAccept(String name) {
    return 'Aceptar a $name';
  }

  @override
  String jamRequestDecline(String name) {
    return 'Rechazar a $name';
  }

  @override
  String get jamAcceptAlways => 'Aceptar siempre';

  @override
  String get jamDoNotDisturb => 'No molestar por un rato';

  @override
  String get jamAlwaysTitle => 'Entran sin preguntar';

  @override
  String get jamAlwaysRemove => 'Quitar';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Si acepta, entras automáticamente. Tiene $count minutos para responder.',
      one: 'Si acepta, entras automáticamente. Tiene 1 minuto para responder.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Caduca en $time';
  }

  @override
  String get jamRequestCancelled => 'Solicitud cancelada';

  @override
  String get jamLooking => 'Buscando la Jam…';

  @override
  String get settingsMoreOptions => 'Más opciones';

  @override
  String settingsMoreTitle(String page) {
    return '$page: más opciones';
  }

  @override
  String get settingsAvFiles => 'Gestión de archivos e importación';

  @override
  String get settingsAvExceptions => 'Datos móviles: excepciones';

  @override
  String get settingsAvSongData => 'Datos de canciones en línea';

  @override
  String get settingsAvReleases => 'Novedades y pódcast';

  @override
  String get settingsAvDownloader => 'Descargas de YouTube';

  @override
  String get settingsAvConnections => 'Conexiones avanzadas';

  @override
  String get mobileDataNotNeeded =>
      'Las excepciones no hacen falta ahora: ya usas los datos móviles para todo';

  @override
  String get mobileDataTurnOff => 'Desactivar los datos móviles';

  @override
  String get settingsCompactHint => 'Filas sin subtítulo';

  @override
  String get settingsReducedMotionHint => 'Detiene efectos y animaciones';

  @override
  String get settingsSpinCoverReduced =>
      'Desactivada por Animaciones reducidas';

  @override
  String get showUndoHint => 'Para recuperar lo que acabas de cambiar';

  @override
  String get karaokeUnavailable =>
      'El karaoke no está disponible en este dispositivo';

  @override
  String get iconFollowUnavailable =>
      'La pantalla de inicio de este teléfono no lo permite';

  @override
  String get downloadChoiceOriginal => 'Original';

  @override
  String get downloadChoiceOriginalHint =>
      'Guarda el archivo tal como está en YouTube Music, sin convertirlo. Mejor calidad, archivos más grandes.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Convierte a M4A. Buena calidad, archivos medianos, se abre casi en cualquier sitio.';

  @override
  String get downloadChoiceMp3High => 'MP3 alta';

  @override
  String get downloadChoiceMp3HighHint =>
      'Convierte a MP3 de alta calidad. Se abre en cualquier reproductor, archivos algo más grandes que M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 ligera';

  @override
  String get downloadChoiceMp3LightHint =>
      'Convierte a MP3 de menor calidad. Archivos pequeños, con buenos auriculares se nota la diferencia.';

  @override
  String get downloadChoiceSaveSpace => 'Ahorrar espacio';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'El archivo más pequeño posible. Sirve para escuchar, no para conservar la música.';

  @override
  String get settingsSecThemeColors => 'Tema y colores';

  @override
  String get settingsSecTextLanguage => 'Texto e idioma';

  @override
  String get settingsSecMotion => 'Movimiento';

  @override
  String get settingsSecBarsIcon => 'Barras e icono';

  @override
  String get settingsSecLists => 'Listas';

  @override
  String get settingsSecMyThemes => 'Tus temas';

  @override
  String get settingsSecSound => 'Sonido';

  @override
  String get settingsSecHeadphones => 'Auriculares y Bluetooth';

  @override
  String get settingsSecPlayer => 'Reproductor';

  @override
  String get settingsSecComputer => 'En el ordenador';

  @override
  String get settingsSecExcluded => 'Canciones excluidas';

  @override
  String get settingsSecHistory => 'Historial';

  @override
  String get settingsSecVolume => 'Volumen';

  @override
  String get settingsSecFolders => 'Carpetas';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Espacio y controles';

  @override
  String get settingsSecImporting => 'Importación';

  @override
  String get settingsSecSongData => 'Datos de las canciones';

  @override
  String get settingsSecCharts => 'Listas de éxitos';

  @override
  String get settingsSecDownload => 'Descargas';

  @override
  String get settingsSecOnlineData => 'Datos en línea';

  @override
  String get settingsSecPodcast => 'Pódcast';

  @override
  String get settingsSecMobileData => 'Datos móviles';

  @override
  String get settingsSecOtherDevices => 'Otros dispositivos';

  @override
  String get settingsSecConnection => 'Conexión';

  @override
  String get settingsSecThisDevice => 'Este dispositivo';

  @override
  String get settingsSecBackupCopy => 'Copia de seguridad';

  @override
  String get settingsSecPlaylists => 'Listas';

  @override
  String get settingsSecOtherDevice => 'Otro dispositivo';

  @override
  String get settingsSecVersion => 'Versión';

  @override
  String get settingsSecHelp => 'Ayuda';

  @override
  String get settingsSecKeyboard => 'Teclado';

  @override
  String get audioPermissionTitle => 'Permiso para leer el audio';

  @override
  String get crossfadeDurationTitle => 'Duración del fundido';

  @override
  String get offlineListsTitle => 'Listas que tener sin conexión';

  @override
  String get offlineSpaceUsedTitle => 'Sin conexión: espacio usado';

  @override
  String get shuffleEveryTitle => 'Casuale+: cada cuántas canciones';

  @override
  String get ytDlpTitle => 'Programa de descarga';

  @override
  String get daylistSlotsTitle => 'Franjas del día';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ajustes que se usan poco.',
      one: '1 ajuste que se usa poco.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Vale para todas las descargas. Antes había dos opciones, «Calidad» y «Formato», que se contradecían.';

  @override
  String summaryTextSize(String size) {
    return 'Texto $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Descarga: $choice';
  }

  @override
  String get summaryMobileOn => 'Datos móviles activados';

  @override
  String get summaryWifiOnly => 'Solo Wi-Fi';

  @override
  String summaryBackupLast(String date) {
    return 'Última copia: $date';
  }

  @override
  String get summaryShortcuts => 'Atajos de teclado (solo ordenador)';

  @override
  String summaryMemory(String size) {
    return '$size de música';
  }

  @override
  String get summaryMemoryIdle => 'Espacio que ocupa la música';

  @override
  String get summaryLogIdle => 'Lo que ha hecho la app';

  @override
  String get freeSpaceHint => 'Mira qué ocupa espacio';

  @override
  String get lcheckHint => 'Duplicados, errores, canciones sin carátula';

  @override
  String get qualityDownloadHint => 'Una sola elección para calidad y formato';

  @override
  String get settingsKwA1 => 'oscuro claro noche negro modo';

  @override
  String get settingsKwA2 => 'colores personalizar crear tema propio fondo';

  @override
  String get settingsKwA3 =>
      'copiar guardar archivo borrar tema cambiar colores';

  @override
  String get settingsKwA4 => 'cargar abrir archivo de tema';

  @override
  String get settingsKwA5 => 'color acento tono resaltar';

  @override
  String get settingsKwA6 => 'transparencia cristal desenfoque efecto';

  @override
  String get settingsKwA7 => 'icono lanzador pantalla de inicio';

  @override
  String get settingsKwA8 =>
      'texto grande letra tamaño ampliar leer mejor fuente';

  @override
  String get settingsKwA9 =>
      'filas espacio más canciones a la vez densidad compacta';

  @override
  String get settingsKwA10 => 'movimiento efectos detener animaciones';

  @override
  String get settingsKwA11 => 'disco vinilo tocadiscos giro rotación';

  @override
  String get settingsKwA12 => 'idioma español inglés lengua';

  @override
  String get settingsKwA13 =>
      'barras ondas reproductor animación música espectro carátula';

  @override
  String get settingsKwR1 => 'graves agudos sonido ajuste EQ';

  @override
  String get settingsKwR2 => 'fundido crossfade pausas sin cortes';

  @override
  String get settingsKwR3 => 'segundos fundido duración';

  @override
  String get settingsKwR4 => 'álbum sin superponer';

  @override
  String get settingsKwR6 => 'sugerencias recomendaciones mezcla aleatorio';

  @override
  String get settingsKwR9 => 'bloquear excluir no quiero más no me gusta';

  @override
  String get settingsKwR10 => 'micrófono cantar voz';

  @override
  String get settingsKwR11 => 'historial escuchas privacidad estadísticas';

  @override
  String get settingsKwR12 => 'deshacer aviso restaurar';

  @override
  String get settingsKwR13 =>
      'normalizar nivelar canciones demasiado fuertes replaygain';

  @override
  String get settingsKwR14 => 'silenciar silencio volumen cero';

  @override
  String get settingsKwR15 =>
      'auriculares coche bluetooth reanudar altavoz cascos';

  @override
  String get settingsKwR16 =>
      'automático bluetooth confirmación auriculares cascos';

  @override
  String get settingsKwI1 =>
      'pc ordenador bandeja segundo plano cerrar ventana';

  @override
  String get settingsKwI5 => 'restablecer velocidad retraso reiniciar';

  @override
  String get settingsKwL1 => 'permisos acceso no veo la música';

  @override
  String get settingsKwL2 => 'carpeta de música ruta quitar carpeta';

  @override
  String get settingsKwL3 => 'nueva carpeta tarjeta sd';

  @override
  String get settingsKwL4 =>
      'actualizar volver a buscar escanear canciones que faltan';

  @override
  String get settingsKwL5 => 'streaming descargar ocupar espacio';

  @override
  String get settingsKwL6 => 'caché memoria liberar';

  @override
  String get settingsKwL12 => 'audio calidad ahorrar datos';

  @override
  String get settingsKwL13 => 'memoria llena limpieza borrar';

  @override
  String get settingsKwL14 => 'duplicados errores canciones sin portada';

  @override
  String get settingsKwL15 => 'ocultas eliminadas restaurar canción';

  @override
  String get settingsKwL16 => 'etiquetas título artista id3 escribir';

  @override
  String get settingsKwL17 => 'etiquetas descargas metadatos';

  @override
  String get settingsKwL18 =>
      'copia de seguridad etiquetas restaurar original deshacer cambio';

  @override
  String get settingsKwI2 => 'importar umbral emparejar canciones seguro';

  @override
  String get settingsKwI3 => 'importar por revisar umbral';

  @override
  String get settingsKwI4 => 'restablecer valores por defecto';

  @override
  String get settingsKwL7 => 'sin conexión avión viaje offline';

  @override
  String get settingsKwL8 => 'favoritos listas últimas 50';

  @override
  String get settingsKwL9 => 'memoria límite';

  @override
  String get settingsKwL10 => 'descargar ahora';

  @override
  String get settingsKwL11 => 'borrar offline liberar espacio';

  @override
  String get settingsKwO1 =>
      'portadas letras metadatos descargar información completar';

  @override
  String get settingsKwO2 => 'éxitos país región lista';

  @override
  String get settingsKwO3 => 'portadas información automático completar';

  @override
  String get settingsKwO4 => 'letra canción';

  @override
  String get settingsKwO5 => 'wikipedia historias curiosidades saber';

  @override
  String get settingsKwO6 => 'deezer portadas álbum';

  @override
  String get settingsKwO7 => 'acoustid shazam canción desconocida huella';

  @override
  String get settingsKwO8 => 'créditos compositor productor';

  @override
  String get settingsKwO9 => 'artistas seguir novedades';

  @override
  String get settingsKwO10 => 'avisos álbumes nuevos notificación';

  @override
  String get settingsKwO11 => 'artistas duplicados separar perfiles';

  @override
  String get settingsKwO12 => 'episodios nuevos capítulos';

  @override
  String get settingsKwO13 => 'carpeta tarjeta sd memoria interna';

  @override
  String get settingsKwO14 => 'calidad kbps tamaño de archivo mp3 m4a formato';

  @override
  String get settingsKwO15 => 'yt-dlp actualizar no descarga';

  @override
  String get settingsKwO16 => 'a la vez velocidad cuántas simultáneas';

  @override
  String get settingsKwO18 => 'ancho de banda ralentizar kb/s';

  @override
  String get settingsKwO19 => 'borrar búsquedas resultados guardados';

  @override
  String get settingsKwO20 => 'lista del día mañana noche';

  @override
  String get settingsKwO22 => 'restablecer daylist';

  @override
  String get settingsKwO23 => 'traducción chino karaoke modelos traducir';

  @override
  String get settingsKwN1 => '4g 5g wifi ahorro de datos gigas tráfico';

  @override
  String get settingsKwN2 => 'precargar canciones gigas datos móviles';

  @override
  String get settingsKwN3 => 'portadas letras gigas datos móviles';

  @override
  String get settingsKwN4 => 'recomendaciones mezcla gigas datos móviles';

  @override
  String get settingsKwN5 => 'novedades artistas gigas datos móviles';

  @override
  String get settingsKwN6 =>
      'otro teléfono enviar canciones sincronizar jam compartir';

  @override
  String get settingsKwN7 => 'ip pin código recibir';

  @override
  String get settingsKwN8 => 'continuar en el otro teléfono reanudar';

  @override
  String get settingsKwN9 => 'jam amigos lejos servidor broker';

  @override
  String get settingsKwN10 => 'jam cercanas bluetooth';

  @override
  String get settingsKwN11 => 'amigos jam entrada';

  @override
  String get settingsKwN12 => 'huella emparejamiento verificar';

  @override
  String get settingsKwN13 => 'nombre del teléfono cómo me ven';

  @override
  String get settingsKwN14 => 'de confianza revocar emparejados';

  @override
  String get settingsKwN15 => 'bloqueados desbloquear';

  @override
  String get settingsKwN16 => 'altavoz bluetooth';

  @override
  String get settingsKwB1 => 'copia de seguridad guardado carpeta';

  @override
  String get settingsKwB2 => 'guardar biblioteca exportar todo';

  @override
  String get settingsKwB3 => 'recuperar teléfono nuevo importar restauración';

  @override
  String get settingsKwB4 => 'archivo de lista m3u compartir';

  @override
  String get settingsKwB5 => 'spotify csv cargar lista';

  @override
  String get settingsKwB6 =>
      'mudanza cambio de teléfono transferir transferencia';

  @override
  String get settingsKwI6 => 'número de versión';

  @override
  String get settingsKwI7 => 'licencia código abierto gpl';

  @override
  String get settingsKwI8 => 'diccionario chino';

  @override
  String get settingsKwI9 => 'nueva versión actualizar app';

  @override
  String get settingsKwI10 => 'qué cambia novedades changelog';

  @override
  String get settingsKwI11 => 'actualizaciones automáticas';

  @override
  String get settingsKwI12 => 'registro errores diagnóstico exportar';

  @override
  String get settingsKwI13 => 'fallo error contactar';

  @override
  String get settingsKwS1 => 'teclas atajos teclado pc ordenador';

  @override
  String get settingsKwMemory => 'espacio gigas limpieza vaciar';

  @override
  String get settingsKwLog => 'errores actividad historial';

  @override
  String get settingsKwRomanization =>
      'pinyin romaji letras latinas pronunciación';

  @override
  String get settingsKwLibrarySort =>
      'orden ordenar ascendente descendente sentido';

  @override
  String get settingsKwPlaybackSpeed => 'rápido lento ralentizar acelerar';

  @override
  String get settingsSearchTry1 => 'tema';

  @override
  String get settingsSearchTry2 => 'auriculares';

  @override
  String get settingsSearchTry3 => 'datos móviles';

  @override
  String get settingsSearchHint => 'Buscar en los ajustes';

  @override
  String settingsSearchNone(String q) {
    return 'No hay resultados para «$q»';
  }

  @override
  String settingsSearchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n resultados',
      one: '1 resultado',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchChangedFrom(String where) {
    return 'Se cambia desde: $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Abre una canción para cambiarlo';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Encontrado como «$word»';
  }

  @override
  String get syncSettingListSorts => 'Orden de las listas';

  @override
  String get sortName => 'Nombre';

  @override
  String get sortAddedDate => 'Fecha de incorporación';

  @override
  String get sortLastPlayed => 'Última escucha';

  @override
  String get sortAlbumCount => 'Número de álbumes';

  @override
  String get sortFavorited => 'Añadidos a favoritos';

  @override
  String get sortFollowed => 'Seguidos recientemente';

  @override
  String get sortLastEpisode => 'Último episodio';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Primero los más recientes';

  @override
  String get sortOldestFirst => 'Primero los más antiguos';

  @override
  String get sortHighestFirst => 'De mayor a menor';

  @override
  String get sortLowestFirst => 'De menor a mayor';

  @override
  String searchInName(String name) {
    return 'Buscar en $name';
  }

  @override
  String get librarySearchEverything => 'Buscar en toda la biblioteca';

  @override
  String get libraryNoPermissionTitle =>
      'Hace falta permiso para leer la música';

  @override
  String get libraryNoPermissionHelp =>
      'Sin él FreeKmusic no ve tus canciones. No sube nada fuera del teléfono.';

  @override
  String get libraryAllowAccess => 'Permitir el acceso';

  @override
  String get libraryNoFolderTitle => 'Ninguna carpeta de música';

  @override
  String get libraryNoFolderHelp =>
      'Elige la carpeta con tus canciones: FreeKmusic la lee y no copia nada.';

  @override
  String get libraryReadFailed => 'No puedo leer la biblioteca';

  @override
  String get libraryScanTitle => 'Analizando la música';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done de unas $total canciones, $folder';
  }

  @override
  String libraryRadiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guardadas',
      one: '1 guardada',
      zero: '0 guardadas',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoAlbums => 'Ningún álbum';

  @override
  String get libraryNoArtists => 'Ningún artista';

  @override
  String get libraryCreatePlaylist => 'Crear playlist';

  @override
  String get playlistsFilterLabel => 'Qué playlists mostrar';

  @override
  String get playlistsAll => 'Todas';

  @override
  String get playlistsMine => 'Tuyas';

  @override
  String get playlistsSmart => 'Inteligentes';

  @override
  String get settingsSearchListSortHint =>
      '“Ordenar por” se cambia dentro de cada página de la Biblioteca';

  @override
  String showAllOf(String group) {
    return 'Todos: $group';
  }

  @override
  String get followedNoNews => 'Sin novedades';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novedades',
      one: '1 novedad',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'papelera archivos sustituidos restaurar';

  @override
  String noResultsFor(String query) {
    return 'Sin resultados para «$query»';
  }

  @override
  String get genreEmpty => 'No hay canciones de este género';

  @override
  String get genresEmpty => 'No hay géneros';

  @override
  String get genreSuggestedTitle => 'Sugerencias en línea';

  @override
  String get genreMixOnTitle => 'Casuale+ activado';

  @override
  String get genreMixOnHelp =>
      'Después de tus canciones aparecen sugerencias en línea, marcadas «Sugerida». No se guardan.';

  @override
  String get genreMixNone =>
      'No se han encontrado sugerencias para este género';

  @override
  String get searchNoMusic => 'Esta versión no busca música en línea';

  @override
  String get searchTopArtistsTitle => 'Tus artistas más escuchados';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Abrir el Top 100';

  @override
  String get searchChangeCountry => 'Cambiar país';

  @override
  String get podcastLiked => 'Episodio entre los que te gustan';

  @override
  String get podcastUnliked => 'Quitado de los que te gustan';

  @override
  String get podcastLikedTitle => 'Episodios que me gustan';

  @override
  String get podcastLikedEmpty => 'Ningún episodio con corazón';

  @override
  String get podcastLikedEmptyHelp =>
      'Toca el corazón de un episodio: lo encuentras aquí, aunque luego dejes de seguir el podcast.';

  @override
  String get podcastNotFollowed => 'Podcast que ya no sigues';

  @override
  String get podcastEmptyHelp =>
      'Búscalos por nombre o categoría, o añade un programa con la dirección de su feed.';

  @override
  String get podcastAddByAddress => 'Añadir por dirección';

  @override
  String get podcastAddHint => 'Pega la dirección del feed (RSS) del podcast.';

  @override
  String get podcastLoadFailed => 'No puedo leer tus podcasts';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts no se actualizan',
      one: '1 podcast no se actualiza',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sus direcciones no responden. Los episodios que ya tienes se quedan.',
      one: 'Su dirección no responde. Los episodios que ya tienes se quedan.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Feed no disponible';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current de $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'Ningún podcast seguido con «$query»';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Solo busco entre los podcasts que sigues. Para encontrar otros usa Buscar.';

  @override
  String podcastSearchInSearch(String query) {
    return 'Buscar «$query» en Podcasts';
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
  String get sortToListen => 'Por escuchar';

  @override
  String get sortEpisodeDate => 'Fecha del episodio';

  @override
  String get sortHeartDate => 'Fecha del corazón';

  @override
  String get podcastWorld => 'En el mundo';

  @override
  String get podcastMoreCountries => 'Más países…';

  @override
  String get podcastCategories => 'Categorías';

  @override
  String podcastCollecting(int done, int total) {
    return 'Recopilada de $done de $total países';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recopilada de $count países, actualizada $date',
      one: 'Recopilada de 1 país, actualizada $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Ficción';

  @override
  String get podcastGenreLeisure => 'Ocio';

  @override
  String get radioChange => 'Cambiar';

  @override
  String get radioChangeRegion => 'Cambiar de región';

  @override
  String get radioRegionWhy =>
      'Para ver las radios de tu zona. No se lee tu ubicación.';

  @override
  String get radioLoadMore => 'Cargar más';

  @override
  String get radioLoadMoreFailed => 'No puedo cargar más';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count emisoras',
      one: '1 emisora',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Buscar emisoras';

  @override
  String get radioSavedEmpty => 'No hay emisoras guardadas';

  @override
  String get radioSavedEmptyHelp =>
      'Busca una emisora por nombre, por género o en tu zona y guárdala con el corazón: aparecerá aquí.';

  @override
  String get radioSavedLoadFailed => 'No se pueden leer las emisoras';

  @override
  String radioSavedNoneMatch(String query) {
    return 'Ninguna emisora guardada con «$query»';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Solo busco entre las emisoras guardadas. Para encontrar otras usa Buscar.';

  @override
  String radioSearchInSearch(String query) {
    return 'Buscar «$query» en Radio';
  }

  @override
  String radioOnAirLine(String title) {
    return 'En antena: $title';
  }

  @override
  String get sortMyOrder => 'Mi orden';

  @override
  String get radioSearchTooShort =>
      'Escribe al menos 2 caracteres para buscar.';

  @override
  String get historyEmptyTitle => 'El historial está vacío';

  @override
  String get historyEmptyHelp =>
      'Las canciones que escuchas aparecen aquí, por días. Los pódcast y la radio no se incluyen.';

  @override
  String get historyReadError => 'No se puede leer el historial';

  @override
  String get historySearchHint => 'Buscar en el historial';

  @override
  String historyNoResults(String query) {
    return 'Nada escuchado coincide con «$query»';
  }

  @override
  String get historyNoResultsHelp =>
      'Se busca en el título, el artista y el álbum de las canciones escuchadas.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count encontrados',
      one: '1 encontrado',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'Ver estadísticas de $month';
  }

  @override
  String get historyLoadingMore => 'Cargando más…';

  @override
  String get historyMoreFailed => 'No se pueden leer más escuchas.';

  @override
  String get historyEnd => 'Estas son todas las escuchas';

  @override
  String get historyNoListens => 'Sin escuchas';

  @override
  String get historyNoListensDay => 'Ese día no escuchaste nada.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count veces seguidas';
  }

  @override
  String get historyPrevMonth => 'Mes anterior';

  @override
  String get historyNextMonth => 'Mes siguiente';

  @override
  String get historyPrevYear => 'Año anterior';

  @override
  String get historyNextYear => 'Año siguiente';

  @override
  String get historyGoToMonth => 'Ir a un mes';

  @override
  String get historyOpenCalendar => 'Abrir el calendario';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Menos';

  @override
  String get historyLegendMore =>
      'Más escuchas (también los puntos bajo el número)';

  @override
  String get historyDaySelected => 'elegido';

  @override
  String get historyRemove => 'Quitar del historial';

  @override
  String get historyRemoveOne => 'Quitar una escucha';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quitar las $count escuchas',
      one: 'Quitar la escucha',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'También sale de las estadísticas';

  @override
  String get historyRemoveAllNote => 'También salen de las estadísticas';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count escuchas quitadas del historial',
      one: 'Escucha quitada del historial',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed => 'No ha funcionado. Inténtalo de nuevo.';

  @override
  String get historyUndoGone =>
      'La canción ya no está: la escucha no ha vuelto al historial.';

  @override
  String get logAreaAll => 'Todo';

  @override
  String get logAreaSongs => 'Canciones';

  @override
  String get logAreaOnline => 'En línea';

  @override
  String get logAreaSystem => 'Sistema';

  @override
  String get logAttention => 'Por revisar';

  @override
  String get logLead => 'Lo que ha hecho la app en los últimos 30 días.';

  @override
  String get logUnknownTitle => 'Actividad desconocida';

  @override
  String get logUnknownSub => 'escrita por una versión más reciente de la app';

  @override
  String get logNoCause =>
      'No se registró la causa: la entrada es de una versión antigua de la app.';

  @override
  String get logNoCauseShort => 'causa no registrada';

  @override
  String get logStateDone => 'Hecho';

  @override
  String get logStateFailed => 'Error';

  @override
  String get logStateStopped => 'Detenido';

  @override
  String get logStateWarning => 'Con aviso';

  @override
  String get logStateRunning => 'En curso';

  @override
  String get logEmptyHelp =>
      'Aquí aparecen los análisis, las descargas, las actualizaciones, las copias de seguridad y las correcciones, durante 30 días.';

  @override
  String get logLoadingMore => 'Cargando más entradas…';

  @override
  String get logReadFailed => 'No se puede leer el Registro';

  @override
  String get logReadFailedHelp =>
      'La base de datos no responde. El problema se ha anotado en el Archivo de diagnóstico.';

  @override
  String logAreaEmpty(String area) {
    return 'Nada en «$area»';
  }

  @override
  String get logAreaEmptyHelp =>
      'No hay ninguna entrada de este tipo en los últimos 30 días.';

  @override
  String get logShowAll => 'Mostrar todo';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count importaciones sin terminar, abrir Actividad',
      one: '1 importación sin terminar, abrir Actividad',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'Qué ha pasado';

  @override
  String get logRetrying => 'Reintentando…';

  @override
  String get logRetryFailed =>
      'No se pudo volver a poner la descarga en cola. Inténtalo de nuevo en un momento.';

  @override
  String get logRetryOld =>
      'La entrada es de una versión antigua: busca la canción de nuevo.';

  @override
  String get logRetryNoYoutube => 'Esta versión no descarga de YouTube.';

  @override
  String get logRetryDone =>
      'Ya se ha reintentado: mira la entrada más reciente.';

  @override
  String get logRetryBusy => 'Ya en curso';

  @override
  String get logRetryAlready => 'La canción ya está en el dispositivo.';

  @override
  String get logSearchSong => 'Buscar la canción';

  @override
  String get logResultTitle => 'Resultado';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed confirmadas',
      one: '1 confirmada',
    );
    return '$_temp0, $review por revisar';
  }

  @override
  String get logSoToReview => 'Por revisar';

  @override
  String get logSoGone =>
      'La lista ya no está: el Registro solo conserva el resumen.';

  @override
  String get logGiroAdded => 'Qué ha añadido';

  @override
  String logSummaryAttention(int count) {
    return '$count por revisar';
  }

  @override
  String get logSummaryOk => 'Todo en orden';

  @override
  String get logRetryGone =>
      'El episodio ya no está: vuelve a seguir el pódcast e inténtalo de nuevo.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Descarga, $title, nuevo intento en breve ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'Analizando';

  @override
  String get markSaving => 'Guardando';

  @override
  String get markSaved => 'En la biblioteca, toca para quitar';

  @override
  String get markOnDevice =>
      'En la biblioteca y en el dispositivo, toca para quitar';

  @override
  String get markUserFile => 'En la biblioteca y en el dispositivo';

  @override
  String get markError => 'No se pudo guardar, toca para reintentar';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Añadir las $count canciones que faltan a la biblioteca',
      one: 'Añadir la 1 canción que falta a la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => '¿Quitar también el archivo?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones están en el dispositivo. Si las quitas de la biblioteca, los archivos descargados se borran.',
      one: 'La canción está en el dispositivo. Si la quitas de la biblioteca, el archivo descargado se borra.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'El archivo no se ha quitado: está sonando o ha cambiado';

  @override
  String markWaitingStop(int percent) {
    return 'Buscando las canciones, $percent %: toca para parar';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no encontradas',
      one: '1 canción no encontrada',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'en favoritos';

  @override
  String get panelEpisode => 'Episodio';

  @override
  String get panelChapters => 'Capítulos';

  @override
  String get panelOtherEpisodes => 'Más episodios';

  @override
  String get skipBack15 => 'Retroceder 15 segundos';

  @override
  String get skipAhead30 => 'Avanzar 30 segundos';

  @override
  String chapterOf(int n, int total) {
    return '$n de $total';
  }

  @override
  String chapterNumber(int n) {
    return 'Capítulo $n';
  }

  @override
  String chapterPlaying(String time) {
    return 'Sonando, quedan $time';
  }

  @override
  String get episodeNoDescription => 'Sin descripción';

  @override
  String get episodeNoDescriptionHint =>
      'El podcast no ha escrito ninguna para este episodio.';

  @override
  String get episodeWebPage => 'Página del episodio';

  @override
  String get goToPodcast => 'Ir al podcast';

  @override
  String get episodeNext => 'El siguiente';

  @override
  String get episodeStreaming => 'en streaming';

  @override
  String episodeJumped(String time) {
    return 'Movido a $time';
  }

  @override
  String get shortcutSkipBack => 'Retroceder 15 segundos (episodios)';

  @override
  String get shortcutSkipAhead => 'Avanzar 30 segundos (episodios)';

  @override
  String get radioOnAirNow => 'En antena ahora';

  @override
  String get radioSongOnAir => 'Canción en antena';

  @override
  String get radioNoSong => 'La emisora no dice qué está sonando.';

  @override
  String get radioWait => 'Un instante';

  @override
  String get radioWaitHint =>
      'En cuanto llegue el sonido verás aquí la canción.';

  @override
  String get radioConnecting => 'Conectando…';

  @override
  String get radioLost => 'Conexión perdida';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'La radio se ha parado. Reintento en $seconds segundos.',
      one: 'La radio se ha parado. Reintento en 1 segundo.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, en directo';
  }

  @override
  String get panelAired => 'Recién emitidas';

  @override
  String get panelSimilar => 'Similares';

  @override
  String get radioSimilarTitle => 'Radios similares';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Mismo género ($genre) y misma zona ($country).';
  }

  @override
  String get radioSimilarNone => 'Ninguna radio similar';

  @override
  String get radioAiredNone => 'Todavía ninguna canción';

  @override
  String get radioAiredNote =>
      'Solo lo que sonó mientras escuchabas. Se guarda 7 días, solo en este dispositivo.';

  @override
  String get radioAiredOff =>
      'El historial de escuchas está desactivado: aquí no se guarda nada.';

  @override
  String get radioAiredClear => 'Vaciar';

  @override
  String get radioAiredClearAsk => '¿Vaciar «Recién emitidas»?';

  @override
  String get radioNow => 'Ahora';

  @override
  String get radioListening => 'Sonando';

  @override
  String get radioPickTitle => '¿Qué canción?';

  @override
  String get radioSongAlready => 'Ya está en tu biblioteca';

  @override
  String get radioSearchFailed =>
      'La búsqueda ha fallado: comprueba la conexión.';

  @override
  String get radioInfo => 'Información de la emisora';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Electrónica';

  @override
  String get genreBigRnb => 'R&B y soul';

  @override
  String get genreBigSongwriters => 'Cantautores';

  @override
  String get genreBigItalian => 'Música italiana';

  @override
  String get genreBigLatin => 'Latina';

  @override
  String get genreBigReggae => 'Reggae';

  @override
  String get genreBigJazz => 'Jazz';

  @override
  String get genreBigBlues => 'Blues';

  @override
  String get genreBigClassical => 'Clásica';

  @override
  String get genreBigSoundtrack => 'Bandas sonoras';

  @override
  String get genreBigFolk => 'Folk y country';

  @override
  String get genreBigReligious => 'Música religiosa';

  @override
  String get genreBigKids => 'Infantil';

  @override
  String get genreBigOther => 'Otros';

  @override
  String get genreStyleItalianRap => 'Rap italiano';

  @override
  String get genreStyleChristmas => 'Navidad';

  @override
  String get genreRecheck => 'Volver a comprobar los géneros';

  @override
  String get genreRecheckHelp =>
      'Vuelve a preguntar a MusicBrainz y Discogs por todas las canciones; tus elecciones se mantienen.';

  @override
  String get genreWaitOff => 'El completado automático está desactivado';

  @override
  String get genreWaitOffline => 'Sin red';

  @override
  String get genreWaitIdle => 'Espero a que dejes la app tranquila un momento';

  @override
  String get genreWaitOtherFirst => 'Primero completo los demás datos';

  @override
  String get genreWaitResting =>
      'Una fuente está descansando, lo intento de nuevo en unos minutos';

  @override
  String get genreSourcesTitle => 'Fuentes de géneros';

  @override
  String get discogsKeyTitle => 'Clave de Discogs, opcional';

  @override
  String get discogsKeyWhat =>
      'Con la clave los estilos son más precisos, álbum por álbum, y vuelven las curiosidades de los álbumes. Sin ella, la app usa MusicBrainz y Apple.';

  @override
  String get discogsKeyWhere =>
      'La clave es gratuita: crea una cuenta en discogs.com, abre Ajustes, Desarrolladores y genera un token.';

  @override
  String get discogsOpenPage => 'Abrir la página de Discogs';

  @override
  String get discogsKeyHint => 'Pega aquí la clave';

  @override
  String get discogsKeyTest => 'Probar la clave';

  @override
  String get discogsKeyWorks => 'La clave funciona.';

  @override
  String get discogsKeyRefused =>
      'Discogs ha rechazado la clave. Comprueba que la has copiado entera.';

  @override
  String get discogsKeyUnreachable =>
      'Ahora no se puede comprobar la clave. Inténtalo más tarde.';

  @override
  String get discogsRowOff => 'MusicBrainz y Apple';

  @override
  String get discogsRowOn => 'Con la clave de Discogs';

  @override
  String get discogsOpenFailed =>
      'No se puede abrir el navegador. Ve a discogs.com.';

  @override
  String get settingsKwO24 => 'discogs clave token géneros estilos musicbrainz';

  @override
  String get enrichPartGenres => 'Géneros';

  @override
  String get genresSearchHint => 'Buscar en géneros';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, el $percent% de tu Biblioteca';
  }

  @override
  String get genreStylesTitle => 'Estilos';

  @override
  String genreStylesCount(int count) {
    return 'Estilos, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Quitar el filtro $style';
  }

  @override
  String get genreStylesShowAll => 'Mostrar todos los estilos';

  @override
  String get genreStyleRest => 'Otros';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count de $total canciones',
      one: '$name, 1 de $total canciones',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'Sin género';

  @override
  String get genreNoneHelp =>
      'Ninguna fuente las ha reconocido: toca los tres puntos de una canción para darle un género.';

  @override
  String genreProgress(int done, int total) {
    return 'Buscando géneros más precisos, $done de $total';
  }

  @override
  String get genreProgressHelp =>
      'Puedes seguir escuchando, la lista se actualiza sola.';

  @override
  String get genreMergeGenre => 'Unir a otro género';

  @override
  String get genreMergeStyle => 'Unir a otro estilo';

  @override
  String genreMergeTitle(String name) {
    return 'Unir $name a';
  }

  @override
  String genreMergeNote(int count, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Las $count canciones pasan a $to, y también las que lleguen. Los archivos no cambian.',
      one:
          'La canción pasa a $to, y también las que lleguen. Los archivos no cambian.',
    );
    return '$_temp0';
  }

  @override
  String get genreMergeAction => 'Unir';

  @override
  String genreMerged(String from, String to) {
    return '$from unido a $to';
  }

  @override
  String genreSeparate(String name) {
    return 'Separar $name';
  }

  @override
  String get genreRenamed => 'Nombre cambiado';

  @override
  String get genreOriginalName => 'Volver al nombre original';

  @override
  String genreStyleGroup(String name) {
    return 'Estilo $name';
  }

  @override
  String genreSheetTitle(String title) {
    return 'Género de «$title»';
  }

  @override
  String genreSheetMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Género de $count canciones',
      one: 'Género de 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'El archivo no cambia; la elección vale en la app y se mantiene tras las búsquedas.';

  @override
  String genreSheetStyle(String genre) {
    return 'Estilo en $genre';
  }

  @override
  String get genreStyleNone => 'Ninguno';

  @override
  String get genreStyleNew => 'Nuevo estilo';

  @override
  String get genreAuto => 'Volver a la elección automática';

  @override
  String get discogsKeyKept =>
      'La clave guardada se conserva y sigue funcionando.';

  @override
  String get genreStylePopItalian => 'Pop italiano';

  @override
  String get genreStyleFrenchRap => 'Rap francés';

  @override
  String get genreStyleItalianRock => 'Rock italiano';

  @override
  String get genreStyleBaroque => 'Barroca';

  @override
  String get genreStyleRomantic => 'Romántica';

  @override
  String get genreStyleOpera => 'Ópera';

  @override
  String get genreStyleContemporaryClassical => 'Clásica contemporánea';

  @override
  String get genreStyleClassicalPiano => 'Piano clásico';

  @override
  String get genreStyleChoral => 'Coral';

  @override
  String get genreStyleGames => 'Música de videojuegos';

  @override
  String get genreStyleCeltic => 'Celta';

  @override
  String get genreStyleLiturgical => 'Litúrgica';

  @override
  String get genreStyleLullabies => 'Nanas';

  @override
  String get genreStyleNeapolitan => 'Canción napolitana';

  @override
  String get genreStyleItalianFolk => 'Folk italiano';

  @override
  String get genreStyleItalianLight => 'Música ligera italiana';

  @override
  String genreRenameTaken(String name) {
    return '«$name» ya existe. Para juntarlos usa «Fusionar».';
  }

  @override
  String get importHaveFile => '¿Ya tienes el archivo?';

  @override
  String get importFormats =>
      'CSV de Exportify, TuneMyMusic, Soundiiz o Last.fm, listas M3U, M3U8 o XSPF, o el ZIP con todas las listas.';

  @override
  String get importReading => 'Leyendo el archivo…';

  @override
  String get importFromSpotify => 'Desde Spotify, con Exportify';

  @override
  String get csvImportStep1 =>
      'Abre exportify.net: es gratis y no hace falta ninguna app.';

  @override
  String get csvImportStepExport =>
      'Toca «Export» junto a la lista, o «Export All» para tenerlas todas en un ZIP.';

  @override
  String get exportM3u8Hint => 'Para abrirla en otros reproductores de música';

  @override
  String get exportCsvHint => 'Como Exportify, para llevarla a otros servicios';

  @override
  String get exportJsonHint =>
      'Formato FreeKmusic: título, artista, duración y ubicación de cada canción';

  @override
  String get exportAllHint =>
      'Un archivo por lista, favoritos incluidos, todos en un ZIP';

  @override
  String get releasesToListen => 'Por escuchar';

  @override
  String get releasesSeen => 'Ya vistas';

  @override
  String get releaseFoundToday => 'encontrada hoy';

  @override
  String get releaseFoundYesterday => 'encontrada ayer';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'encontrada hace $count días';
  }

  @override
  String releaseFoundOn(String date) {
    return 'encontrada: $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'canción $n de $m';
  }

  @override
  String get syncSortArtistTracks => 'Canciones de un artista';

  @override
  String daylistChangesAt(String time) {
    return 'cambia a las $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'La franja «$slot» está desactivada';
  }

  @override
  String get daylistSlotOffHelp => 'Actívala en los ajustes de la daylist.';

  @override
  String daylistFewTitle(String slot) {
    return 'Pocas canciones para «$slot»';
  }

  @override
  String daylistFewHelp(int count) {
    return 'En la biblioteca hay menos de $count adecuadas. Cambia los géneros o los filtros de esta franja.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos listos',
      one: '1 dispositivo listo',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no disponibles',
      one: '1 no disponible',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'Encendido';

  @override
  String get deviceOnPaused => 'Encendido, en pausa';

  @override
  String devicePlayingNow(String title) {
    return 'Está sonando «$title»';
  }

  @override
  String get deviceNoAnswer => 'Encendido, no responde';

  @override
  String get deviceOfflineHint =>
      'Enciéndelo o conéctalo a la misma red Wi-Fi.';

  @override
  String get devicesNotPaired => 'Cercanos, sin emparejar';

  @override
  String get devicesContinueThere => 'Seguir allí';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'Enviar a $name';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Sincronizar con $name';
  }

  @override
  String devicesJamWith(String name) {
    return 'Iniciar una Jam con $name';
  }

  @override
  String devicesPairWith(String name) {
    return 'Emparejar $name';
  }

  @override
  String get devicesInviteJam => 'Invitar a quien está cerca a la Jam';

  @override
  String get devicesEnterJam => 'Entrar en una Jam con un código';

  @override
  String get shareConnecting => 'Conectando…';

  @override
  String shareConnectingTo(String host) {
    return 'Conectando con $host.';
  }

  @override
  String get shareSaving => 'Guardando las canciones…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones saldrán de «$name» en este dispositivo',
      one: '1 canción saldrá de «$name» en este dispositivo',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones saldrán de las playlists de este dispositivo',
      one: '1 canción saldrá de las playlists de este dispositivo',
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
    return 'La Jam suena en $name';
  }

  @override
  String get jamVolume => 'Volumen';

  @override
  String jamVolumeOf(String name) {
    return 'Volumen de $name';
  }

  @override
  String get jamDelayTitle => 'Retardo de audio';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Reducir el retardo de audio';

  @override
  String get jamDelayMore => 'Aumentar el retardo de audio';

  @override
  String get jamDelayHelp =>
      'Si oyes un eco entre los dispositivos, cambia el retardo de esta salida.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no responden',
      one: '1 no responde',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return 'Quitar $count y pedir los que faltan';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists se quitarán de este dispositivo: $names',
      one: '1 playlist se quitará de este dispositivo: $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Sincronización aplicada, pero no he podido pedir las canciones que faltan.';

  @override
  String get syncNotPaired =>
      'El dispositivo ya no está emparejado: no ha cambiado nada.';

  @override
  String get importDiffSameLength => 'Misma duración';

  @override
  String get importDiffMatches => 'Concuerda';

  @override
  String importDiffVersion(String name) {
    return 'Versión $name';
  }

  @override
  String get importDiffOtherVersion => 'Otra versión';

  @override
  String importDiffLonger(int n) {
    return '$n s más larga';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s más corta';
  }

  @override
  String get importWantedLabel => 'Buscabas';

  @override
  String importDownloadNamed(String title, String duration) {
    return 'Descargar $title, $duration';
  }

  @override
  String importManualNamed(String title) {
    return 'Buscar a mano $title';
  }

  @override
  String importSkipNamed(String title) {
    return 'Omitir $title';
  }

  @override
  String importMoreResults(String title) {
    return 'Más resultados para $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones por arreglar',
      one: '1 canción por arreglar',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n por elegir';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n no encontradas',
      one: '1 no encontrada',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n con errores';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones elegidas',
      one: '1 canción elegida',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n por comprobar';
  }

  @override
  String get importStatusPaused => 'En pausa';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready de $total canciones listas',
      one: '1 de $total canción lista',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n en curso';
  }

  @override
  String importStatusToFix(int n) {
    return '$n por arreglar';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Arreglar $n canciones',
      one: 'Arreglar 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Canciones comprobadas';

  @override
  String get csvImportStartFailed =>
      'No se pudo iniciar la descarga: inténtalo de nuevo.';

  @override
  String get csvImportSyncFailed => 'No se pudieron comprobar las diferencias';

  @override
  String get importManualFailed => 'La búsqueda falló: inténtalo de nuevo.';

  @override
  String get exportifySyncSelectAll => 'Seleccionar todas';

  @override
  String get exportifySyncPickFirst => 'Elige las listas';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n listas nuevas por elegir',
      one: '1 lista nueva por elegir',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n listas por elegir',
      one: '1 lista por elegir',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total listas nuevas elegidas',
      one: '1 de $total listas nuevas elegida',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total listas elegidas',
      one: '1 de $total listas elegida',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ya actualizadas',
      one: '1 ya actualizada',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '«$title» vuelve a estar en la biblioteca';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ocultas de la biblioteca',
      one: '1 canción oculta de la biblioteca',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return 'Restaurar $title';
  }

  @override
  String get dupKeeps => 'Se queda';

  @override
  String get dupHides => 'Se oculta';

  @override
  String get dupKeepThis => 'Quedarme con esta';

  @override
  String dupKeepThisName(String name) {
    return 'Quedarme con $name';
  }

  @override
  String detailsOf(String name) {
    return 'Detalles de $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'Más acciones para $name';
  }

  @override
  String get tagBackupsShortTitle => 'Copias de archivos';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias, $size',
      one: '1 copia, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'El original de cada archivo reescrito. Se guardan las últimas $count, hasta $size.';
  }

  @override
  String get exportifySyncNewWord => 'Nueva';

  @override
  String dupNameIn(String name, String folder) {
    return '$name en la carpeta $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count archivos sin tocar: las canciones ya no están ocultas o las copias conservadas ya no existen.',
      one: '1 archivo sin tocar: la canción ya no está oculta o la copia conservada ya no existe.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem => 'No ha funcionado: reintenta o busca a mano';

  @override
  String get importDiffOtherTitle => 'Otro título';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nada que sincronizar: $n ya actualizadas',
      one: 'Nada que sincronizar: 1 ya actualizada',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    return '$n a la espera de tu elección';
  }

  @override
  String get duplicatesDeleteNone =>
      'No hay archivos que eliminar: la copia conservada ya no está o es el mismo archivo.';

  @override
  String get sidebarCollapse => 'Contraer la barra lateral';

  @override
  String get sidebarExpand => 'Expandir la barra lateral';

  @override
  String get shortcutSidebar => 'Contraer o expandir la barra lateral';

  @override
  String get shortcutQueue => 'Mostrar u ocultar la cola';

  @override
  String get shortcutFullScreen => 'Pantalla completa';

  @override
  String activityMeasure(int done, int total) {
    return 'Midiendo $done de $total';
  }

  @override
  String get measureNotificationText => 'Ritmo e intensidad';

  @override
  String get measureCardTitle => 'Medición de ritmo e intensidad';

  @override
  String measureCount(int done, int total) {
    return '$done de $total';
  }

  @override
  String get measureProgressLabel => 'Canciones medidas';

  @override
  String get measureNow => 'Medir ahora';

  @override
  String get measureRunning => 'Midiendo.';

  @override
  String get measurePaused => 'En pausa. El recuento se conserva.';

  @override
  String get measureWaiting =>
      'Empieza sola cuando el dispositivo se está cargando. También puedes iniciarla ya.';

  @override
  String get measureDone =>
      'Todas las canciones que se pueden medir están medidas.';

  @override
  String get measureEmpty => 'No hay canciones que medir.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no se pueden medir',
      one: '1 canción no se puede medir',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Formato no compatible (Opus, WebM)';

  @override
  String get measureBadFile => 'Archivo ilegible';

  @override
  String get traitIntensity => 'Intensidad';

  @override
  String get traitVoice => 'Voz';

  @override
  String get traitLanguage => 'Idioma';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Baja',
      'medium': 'Media',
      'other': 'Alta',
    });
    return '$_temp0';
  }

  @override
  String get traitSung => 'Cantada';

  @override
  String get traitInstrumental => 'Instrumental';

  @override
  String traitSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'manual': 'a mano',
      'measured': 'medido',
      'deezer': 'Deezer',
      'lyrics': 'de la letra',
      'other': 'marcada',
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
      'en': 'Inglés',
      'it': 'Italiano',
      'es': 'Español',
      'fr': 'Francés',
      'de': 'Alemán',
      'pt': 'Portugués',
      'ja': 'Japonés',
      'ko': 'Coreano',
      'zh': 'Chino',
      'ru': 'Ruso',
      'ar': 'Árabe',
      'hi': 'Hindi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Empieza cuando dejas el teléfono. Puedes iniciarla ahora.';

  @override
  String get measureIdleWaitDesktop =>
      'Empieza cuando no usas el ordenador. Puedes iniciarla ahora.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos no están accesibles ahora.',
      one: '1 archivo no está accesible ahora.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm ritmo intensidad medir';

  @override
  String get daylistPreferHint => 'basta con uno';

  @override
  String get daylistAvoidChip => 'Evitar';

  @override
  String get daylistTempo => 'Ritmo';

  @override
  String get daylistTempoHint => 'pulsaciones por minuto';

  @override
  String get daylistBpmSlow => 'Lento';

  @override
  String get daylistBpmMedium => 'Medio';

  @override
  String get daylistBpmFast => 'Rápido';

  @override
  String get daylistBpmAll => 'Todos';

  @override
  String daylistBpmUpTo(int max) {
    return 'hasta $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'desde $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value o menos';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value o más';
  }

  @override
  String get daylistBpmMinHandle => 'Ritmo mínimo';

  @override
  String get daylistBpmMaxHandle => 'Ritmo máximo';

  @override
  String get daylistBpmNoLimit => 'sin límite';

  @override
  String get daylistIntensityHint => 'una o varias';

  @override
  String get daylistEra => 'Época';

  @override
  String get daylistLyricsLanguage => 'Idioma de la letra';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir las $count canciones sin BPM',
      one: 'Incluir la canción sin BPM',
      zero: 'Incluir las canciones sin BPM',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir las $count canciones sin intensidad',
      one: 'Incluir la canción sin intensidad',
      zero: 'Incluir las canciones sin intensidad',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir las $count canciones sin año',
      one: 'Incluir la canción sin año',
      zero: 'Incluir las canciones sin año',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir las $count canciones sin datos de voz',
      one: 'Incluir la canción sin datos de voz',
      zero: 'Incluir las canciones sin datos de voz',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir las $count canciones sin idioma',
      one: 'Incluir la canción sin idioma',
      zero: 'Incluir las canciones sin idioma',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'intensidad',
      'era': 'año',
      'voice': 'datos de voz',
      'other': 'idioma',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count sin $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'incluidas $count sin $what',
      one: 'incluida 1 sin $what',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'ninguna excluida por datos que faltan';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'canciones adecuadas',
      one: 'canción adecuada',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'abrir la lista';

  @override
  String daylistTooFewNow(int min) {
    return 'Demasiado pocas: hacen falta $min, la daylist no se crea.';
  }

  @override
  String get daylistOneNotEnough => 'Quitar un solo filtro no basta.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Ritmo',
      'intensity': 'Intensidad',
      'era': 'Época',
      'voice': 'Voz',
      'other': 'Idioma',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Sin $name: $count';
  }

  @override
  String get daylistDrop => 'Quitar';

  @override
  String daylistMeasured(int done, int total) {
    return 'Medidas $done de $total';
  }

  @override
  String get daylistCopy => 'Copiar de otra franja';

  @override
  String daylistCopyNote(String slot) {
    return 'Sustituye géneros, evitados y filtros de $slot. La hora, la cuota y el interruptor se quedan.';
  }

  @override
  String get daylistCopyOff => 'apagada';

  @override
  String get daylistAllGenres => 'Todos los géneros';

  @override
  String daylistFilterIntensity(String list) {
    return 'intensidad $list';
  }

  @override
  String daylistFilterEra(String list) {
    return 'años $list';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head y $last';
  }

  @override
  String get daylistNoSuitable => 'Ninguna canción adecuada';

  @override
  String get daylistNoSuitableHelp =>
      'Amplía los filtros o los géneros de la franja.';

  @override
  String get traitsEditTitle => 'Corregir ritmo, voz e idioma';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones elegidas',
      one: '1 canción elegida',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Ritmo (BPM)';

  @override
  String get traitsDouble => 'Duplicar';

  @override
  String get traitsHalve => 'Reducir a la mitad';

  @override
  String get traitsLangTwo => 'Idioma, dos como máximo';

  @override
  String get traitsBackToAuto => 'Volver a automático';

  @override
  String get traitsAutomatic => 'Automático';

  @override
  String get traitsKeep => 'No cambiar';

  @override
  String get traitsDiffer => 'Valores distintos';

  @override
  String get traitsUnknown => 'Desconocido';

  @override
  String get traitsBpmError => 'Escribe un número entre 30 y 300';

  @override
  String get traitsSaveFailed => 'Corrección no guardada, inténtalo de nuevo';

  @override
  String traitsSaveMany(int n) {
    return 'Guardar en $n';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n correcciones de ritmo, voz e idioma',
      one: '1 corrección de ritmo, voz e idioma',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Continuar en segundo plano';

  @override
  String get backgroundEnrichHint =>
      'Sin límites mientras carga, con batería hasta el 50 %.';

  @override
  String get backgroundEnrichNever => 'Última vez en segundo plano: nunca';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones completadas',
      one: '1 canción completada',
    );
    return 'Última vez en segundo plano: $when, $_temp0';
  }

  @override
  String get logChipBackground => 'App en segundo plano';

  @override
  String get settingsKwO26 =>
      'segundo plano pantalla apagada carga batería notificación';

  @override
  String get themeWallpaper => 'Fondo del PC';

  @override
  String get themeWallpaperHint =>
      'Sigue los colores del fondo de pantalla del ordenador';
}
