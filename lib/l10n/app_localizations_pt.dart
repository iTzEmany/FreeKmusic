// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get tagsLibraryOnly =>
      'As alterações ficam apenas na biblioteca; os ficheiros não são tocados. Pode alterá-lo em Definições, «Guardar as alterações nos ficheiros de música».';

  @override
  String get appName => 'FreeKmusic';

  @override
  String get scan => 'Analisar';

  @override
  String get noTracks => 'Nenhuma faixa. Escolha uma pasta e analise.';

  @override
  String get openSettings => 'Abrir definições';

  @override
  String get permissionDenied => 'Permissão de leitura de áudio recusada';

  @override
  String get permissionExplain =>
      'O FreeKmusic precisa de permissão para ler os ficheiros de áudio e mostrar a sua música.';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navFavorites => 'Favoritos';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSettings => 'Definições';

  @override
  String get tracks => 'Faixas';

  @override
  String get albums => 'Álbuns';

  @override
  String get artists => 'Artistas';

  @override
  String get searchHint => 'Pesquisar';

  @override
  String get clearSearch => 'Limpar pesquisa';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get addMusicFolder => 'Adicione a sua pasta de música';

  @override
  String get addFolder => 'Adicionar pasta';

  @override
  String get folders => 'Pastas de música';

  @override
  String get refreshLibrary => 'Atualizar biblioteca';

  @override
  String get removeFolder => 'Remover pasta';

  @override
  String get unknownArtist => 'Artista desconhecido';

  @override
  String get unknownAlbum => 'Álbum desconhecido';

  @override
  String get variousArtists => 'Vários artistas';

  @override
  String get play => 'Reproduzir';

  @override
  String get shuffle => 'Aleatório';

  @override
  String get queue => 'Fila';

  @override
  String get nowPlaying => 'A reproduzir';

  @override
  String get nothingPlaying => 'Nenhuma faixa a reproduzir';

  @override
  String get mute => 'Silenciar';

  @override
  String get scanning => 'A analisar…';

  @override
  String get emptyQueue => 'A fila está vazia';

  @override
  String get noResults => 'Sem resultados';

  @override
  String get sortDefault => 'Predefinido';

  @override
  String get sortPersonal => 'Ordem pessoal';

  @override
  String get sortTitle => 'Título';

  @override
  String get sortArtist => 'Artista';

  @override
  String get sortAlbum => 'Álbum';

  @override
  String get sortYear => 'Ano';

  @override
  String get sortAdded => 'Adicionados recentemente';

  @override
  String get sortDuration => 'Duração';

  @override
  String tracksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
      zero: '0 faixas',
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
      other: '$countString álbuns',
      one: '1 álbum',
      zero: '0 álbuns',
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
      other: '$countString artistas',
      one: '1 artista',
      zero: '0 artistas',
    );
    return '$_temp0';
  }

  @override
  String get collectionNoTracks => 'Nenhuma faixa';

  @override
  String get addedToFavorites => 'Adicionada aos favoritos';

  @override
  String get removedFromFavorites => 'Removida dos favoritos';

  @override
  String get undo => 'Anular';

  @override
  String get favoritesEmptyTitle => 'Ainda não há favoritos';

  @override
  String get favoritesEmptyHelp =>
      'Toque no coração de uma música e ela aparece aqui.';

  @override
  String get openAllTracks => 'Abrir todas as músicas';

  @override
  String get newPlaylist => 'Nova playlist';

  @override
  String get playlistName => 'Nome da playlist';

  @override
  String get create => 'Criar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get rename => 'Mudar o nome';

  @override
  String get noPlaylists => 'Sem playlists. Crie uma.';

  @override
  String get addToPlaylist => 'Adicionar à playlist…';

  @override
  String addedToPlaylist(String name) {
    return 'Adicionada a «$name»';
  }

  @override
  String get addToQueue => 'Adicionar à fila';

  @override
  String get addedToQueue => 'Adicionada à fila';

  @override
  String get favorite => 'Favorito';

  @override
  String get removeFromFavorites => 'Remover dos favoritos';

  @override
  String get removeFromList => 'Remover';

  @override
  String get editInfo => 'Editar dados';

  @override
  String get details => 'Detalhes';

  @override
  String get showInFolder => 'Mostrar na pasta';

  @override
  String get detailPath => 'Caminho';

  @override
  String get detailFormat => 'Formato';

  @override
  String get detailSize => 'Tamanho';

  @override
  String get detailDuration => 'Duração';

  @override
  String get detailAdded => 'Adicionada em';

  @override
  String get detailPlays => 'Reproduções';

  @override
  String get close => 'Fechar';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldArtist => 'Artista';

  @override
  String get fieldAlbum => 'Álbum';

  @override
  String get fieldAlbumArtist => 'Artista do álbum';

  @override
  String get fieldYear => 'Ano';

  @override
  String get fieldTrackNumber => 'Número da faixa';

  @override
  String get fieldGenre => 'Género';

  @override
  String get restoreFromFile => 'Restaurar a partir das tags do ficheiro';

  @override
  String get titleRequired => 'O título não pode estar vazio';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeNotte => 'Noite violeta';

  @override
  String get themeOled => 'Preto puro';

  @override
  String get settingsTextSize => 'Tamanho do texto';

  @override
  String get textSmall => 'Pequeno';

  @override
  String get textNormal => 'Normal';

  @override
  String get textLarge => 'Grande';

  @override
  String get settingsCompact => 'Listas mais compactas';

  @override
  String get settingsReducedMotion => 'Animações reduzidas';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get rescanNow => 'Procurar faixas novas';

  @override
  String get coverCacheCleared => 'Cache das capas limpa';

  @override
  String get settingsOnline => 'Online';

  @override
  String get settingsPageAppearance => 'Aspeto';

  @override
  String get settingsPagePlayback => 'Reprodução';

  @override
  String get settingsPageLibrary => 'Biblioteca';

  @override
  String get settingsPageOnline => 'Online e transferências';

  @override
  String get settingsPageNetwork => 'Rede e dispositivos';

  @override
  String get settingsPageBackup => 'Cópia de segurança';

  @override
  String get settingsPageAdvanced => 'Informações e ajuda';

  @override
  String summaryLibrary(int folders, int tracks) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders pastas',
      one: '1 pasta',
      zero: '0 pasta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks faixas',
      one: '1 faixa',
      zero: '0 faixa',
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
      zero: '0 dispositivos',
    );
    return '$_temp0';
  }

  @override
  String get summaryNormalizeOn => 'mesmo volume';

  @override
  String get summaryBackup => 'Exportar e restaurar a biblioteca';

  @override
  String summaryCrossfade(int seconds) {
    return '$seconds s';
  }

  @override
  String get openPlaybackSettings => 'Abrir Reprodução';

  @override
  String get autoEnrich => 'Completar sozinho as faixas novas';

  @override
  String get autoEnrichHint =>
      'Pesquisa metadados e capas online para as faixas novas';

  @override
  String get autoLyrics => 'Letras automáticas';

  @override
  String get autoLyricsHint =>
      'Descarrega as letras do LRCLIB para as faixas novas';

  @override
  String appVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get licenses => 'Licenças';

  @override
  String get aboutLicenseGpl => 'Licença: GNU GPLv3';

  @override
  String get removeFromLibrary => 'Remover da biblioteca';

  @override
  String get ignore => 'Ignorar';

  @override
  String get retry => 'Tentar novamente';

  @override
  String scanFailed(String error) {
    return 'Falha na análise: $error';
  }

  @override
  String playbackError(String reason, String title) {
    return 'Não é possível reproduzir «$title»: $reason';
  }

  @override
  String get reasonFileMissing => 'ficheiro não encontrado';

  @override
  String get reasonUnplayable => 'ficheiro não reproduzível';

  @override
  String get reasonNotInLibrary => 'faixa não presente na biblioteca';

  @override
  String get reasonOnlineUnavailable => 'faixa online não disponível';

  @override
  String get reasonEpisodeUnavailable =>
      'episódio não disponível, verifica a ligação';

  @override
  String get reasonAgeRestricted =>
      'restrito por idade, nenhuma faixa de áudio encontrada';

  @override
  String get searchWeb => 'Pesquisar info na web';

  @override
  String get enrichPreviewTitle => 'Pré-visualização das informações';

  @override
  String get apply => 'Aplicar';

  @override
  String get nothingFound => 'Nenhuma informação encontrada';

  @override
  String get userEditedLocked => 'Editado por si: não será substituído';

  @override
  String get fieldCover => 'Capa';

  @override
  String get fieldLyrics => 'Letra';

  @override
  String get fieldCuriosity => 'Curiosidades';

  @override
  String get enrichAlbum => 'Enriquecer álbum';

  @override
  String get enrichLibrary => 'Completar os dados de todas as faixas';

  @override
  String enrichResult(int notFound, int updated) {
    return '$updated atualizadas, $notFound não encontradas';
  }

  @override
  String get enrichBusy => 'Já existe um enriquecimento em curso';

  @override
  String get enrichNothingToDo =>
      'Nada para completar: não falta nada às músicas';

  @override
  String get serviceUnavailable =>
      'Serviço indisponível, tente novamente mais tarde';

  @override
  String get lyrics => 'Letra';

  @override
  String get searchLyrics => 'Pesquisar letra';

  @override
  String get noLyrics => 'Nenhuma letra disponível';

  @override
  String get lyricsNotFound => 'Letra não encontrada';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get sourceWikipedia => 'Fonte: Wikipédia (CC BY-SA)';

  @override
  String get youtube => 'YouTube';

  @override
  String get ytHint => 'Pesquise ou cole um link';

  @override
  String get ytDownload => 'Descarregar';

  @override
  String get listenAction => 'Ouvir';

  @override
  String get ytAlreadyInLibrary => 'Já na biblioteca';

  @override
  String get ytNoResults => 'Sem resultados';

  @override
  String get ytDownloading => 'A descarregar';

  @override
  String get ytErrUnavailable => 'Vídeo indisponível (idade/região/privado)';

  @override
  String get ytErrNetwork => 'Rede indisponível';

  @override
  String get ytErrChanged =>
      'O YouTube mudou alguma coisa: atualize a app ou o pacote';

  @override
  String get ytNoFolder => 'Adicione primeiro uma pasta de música';

  @override
  String get ytLegal =>
      'Apenas para uso pessoal. Respeite os direitos de autor e os termos do YouTube.';

  @override
  String get useDefaultFolder => 'Usar a pasta Música do dispositivo';

  @override
  String get ytErrToolMissing =>
      'yt-dlp não encontrado: instale-o (pip install -U yt-dlp) e tente novamente';

  @override
  String get ytErrRateLimited =>
      'O YouTube pediu para abrandar: tente novamente dentro de alguns minutos';

  @override
  String get playlistChangeCover => 'Alterar capa';

  @override
  String get playlistRemoveCover => 'Remover capa';

  @override
  String get coverTooLarge => 'Imagem demasiado grande (máx. 4 MB)';

  @override
  String get addSongs => 'Adicionar faixas';

  @override
  String addNSongs(int count) {
    return 'Adicionar ($count)';
  }

  @override
  String get allSongsInPlaylist => 'Todas as faixas já estão na playlist';

  @override
  String get shareTitle => 'Ligar à mão';

  @override
  String get shareAll => 'Toda a biblioteca';

  @override
  String get sharePick => 'Escolher faixas';

  @override
  String get shareStart => 'Iniciar partilha';

  @override
  String get shareStop => 'Parar';

  @override
  String get shareActive => 'Partilha ativa';

  @override
  String get shareAddress => 'Endereço';

  @override
  String get sharePin => 'PIN';

  @override
  String get shareConnect => 'Ligar';

  @override
  String shareDownloadSelected(int count) {
    return 'Descarregar selecionadas ($count)';
  }

  @override
  String shareProgress(int done, int total) {
    return 'Faixa $done de $total';
  }

  @override
  String shareDone(int count) {
    return '$count faixas recebidas';
  }

  @override
  String shareConnectedTo(String name) {
    return 'Ligado a $name';
  }

  @override
  String get shareErrUnreachable =>
      'Dispositivo inacessível: verifique o endereço e o Wi-Fi';

  @override
  String get shareErrPin => 'PIN incorreto';

  @override
  String get shareErrBlocked =>
      'Demasiadas tentativas: tente novamente dentro de um minuto';

  @override
  String get shareErrNotCodecore => 'Não é um dispositivo FreeKmusic';

  @override
  String get shareErrFailed =>
      'Falha na transferência. Verifique a ligação e tente novamente.';

  @override
  String get shareNoNetwork => 'Nenhuma rede local encontrada';

  @override
  String get shareFirewall =>
      'O Windows pode pedir autorização da firewall na primeira partilha.';

  @override
  String get shareHint =>
      'Inicie aqui e escreva o endereço e o PIN no outro dispositivo. Mesma rede Wi-Fi.';

  @override
  String get shareAction => 'Partilhar';

  @override
  String get shareCopied => 'Texto copiado para a área de transferência';

  @override
  String get sendToDeviceMenu => 'Enviar para um dispositivo';

  @override
  String get shareDeviceName => 'Nome do dispositivo';

  @override
  String get sleepTimer => 'Temporizador de repouso';

  @override
  String sleepMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get sleepEndOfTrack => 'No fim da faixa';

  @override
  String get sleepCancel => 'Cancelar temporizador';

  @override
  String get pause => 'Pausa';

  @override
  String get nextTrack => 'Faixa seguinte';

  @override
  String get previousTrack => 'Faixa anterior';

  @override
  String get repeat => 'Repetir';

  @override
  String get repeatModeOff => 'Repetir: desligado';

  @override
  String get repeatModeAll => 'Repetir: tudo';

  @override
  String get repeatModeOne => 'Repetir: faixa';

  @override
  String get back => 'Voltar';

  @override
  String get seekPosition => 'Posição na faixa';

  @override
  String get normalizeVolume => 'O mesmo volume para todas as faixas';

  @override
  String get normalizeVolumeHint => 'Nivela as faixas gravadas mais alto';

  @override
  String get searchingDevices => 'A procurar dispositivos na rede…';

  @override
  String get noDevicesHint =>
      'Nenhum dispositivo encontrado. No outro dispositivo, abra a app na mesma rede e ative lá «Receber da rede local».';

  @override
  String sendToDevice(String name) {
    return 'Enviar para $name';
  }

  @override
  String offerSent(String name) {
    return 'Pedido enviado a $name';
  }

  @override
  String get offerChooseFirst => 'Escolha primeiro as faixas a enviar';

  @override
  String get sentRequests => 'Pedidos enviados';

  @override
  String get receivedRequests => 'Pedidos recebidos';

  @override
  String get offerPending => 'A aguardar resposta';

  @override
  String get offerAccepted => 'Aceite';

  @override
  String get offerDeclined => 'Recusada';

  @override
  String get offerCancelled => 'Cancelada';

  @override
  String get offerExpired => 'Expirada';

  @override
  String get offerDone => 'Concluída';

  @override
  String get offerFailed => 'Falhada';

  @override
  String incomingTitle(String name) {
    return '$name quer enviar-lhe faixas';
  }

  @override
  String incomingBody(int count, String size) {
    return '$count faixas, $size MB';
  }

  @override
  String get accept => 'Aceitar';

  @override
  String get decline => 'Recusar';

  @override
  String receivingProgress(int done, int total) {
    return 'A receber $done/$total';
  }

  @override
  String get receiveFromLan => 'Receber da rede local';

  @override
  String get receiveFromLanHint =>
      'Torna o dispositivo visível e recebe pedidos mesmo em segundo plano. No Android mostra uma notificação fixa com a qual pode desativá-lo';

  @override
  String get receiveServiceTitle => 'O FreeKmusic está visível na rede';

  @override
  String get receiveServiceText =>
      'Pronto para receber faixas de dispositivos próximos';

  @override
  String get receiveServiceDisable => 'Desativar';

  @override
  String get jamTitle => 'Jam';

  @override
  String jamWaiting(String name) {
    return 'A aguardar que $name aceite…';
  }

  @override
  String jamDeclined(String name) {
    return '$name recusou a Jam';
  }

  @override
  String jamBusy(String name) {
    return '$name já tem uma Jam em curso';
  }

  @override
  String get jamUnreachable => 'Dispositivo inacessível';

  @override
  String jamIncomingTitle(String name) {
    return '$name quer iniciar uma Jam';
  }

  @override
  String get jamIncomingBody => 'Ouçam juntos a partir de uma fila partilhada.';

  @override
  String get jamQueue => 'Fila partilhada';

  @override
  String get jamModeHost => 'Fila do anfitrião';

  @override
  String get jamModeTogether => 'Fila conjunta';

  @override
  String get jamModeGuestHint => 'O anfitrião escolhe o modo da fila';

  @override
  String get jamSuggested => 'Sugerido';

  @override
  String get jamEmpty =>
      'Ponha faixas na fila a partir da biblioteca ou da pesquisa';

  @override
  String jamOnlineFailed(String title) {
    return 'Não foi possível adicionar «$title» à Jam';
  }

  @override
  String jamAddedBy(String name) {
    return 'adicionada por $name';
  }

  @override
  String get jamJumpHere => 'Saltar para aqui';

  @override
  String get jamYou => 'si';

  @override
  String get jamGuest => 'Convidado';

  @override
  String get jamAddToJam => 'Adicionar à Jam';

  @override
  String jamAdded(int count) {
    return 'Adicionadas à Jam: $count';
  }

  @override
  String get jamOutput => 'Saída de áudio';

  @override
  String get jamOutputHere => 'Este dispositivo';

  @override
  String get jamEnd => 'Terminar Jam';

  @override
  String get jamLeave => 'Sair da Jam';

  @override
  String get jamEnded => 'A Jam terminou';

  @override
  String get jamLost => 'Ligação perdida';

  @override
  String get jamNothingPlaying => 'Nada a reproduzir';

  @override
  String get jamUnavailable => 'Indisponível';

  @override
  String get jamPlaying => 'A Jam está ativa';

  @override
  String get jamOpen => 'Abrir a Jam';

  @override
  String jamSynced(int ms) {
    return 'Sincronizado, desvio $ms ms';
  }

  @override
  String get jamSyncing => 'A alinhar o som…';

  @override
  String get renamePlaylist => 'Mudar o nome da playlist';

  @override
  String get confirmRemoveFolderTitle => 'Remover a pasta?';

  @override
  String get confirmClearCoversTitle => 'Esvaziar a cache das capas?';

  @override
  String get confirmClearCoversBody =>
      'As capas serão recriadas na próxima análise.';

  @override
  String get confirmRestoreTitle => 'Restaurar a partir das tags do ficheiro?';

  @override
  String get confirmRestoreBody =>
      'As suas alterações a esta faixa serão substituídas pelos dados do ficheiro.';

  @override
  String get removedFromPlaylist => 'Removida da playlist';

  @override
  String get removedFromQueue => 'Removida da fila';

  @override
  String get ytSearchPrompt => 'Pesquise uma faixa ou cole um link';

  @override
  String get loadFailed =>
      'Não foi possível carregar os dados. Tente novamente.';

  @override
  String get artistLoadingSongs => 'A carregar músicas…';

  @override
  String get artistTopMissing => 'Top indisponível';

  @override
  String get navHome => 'Início';

  @override
  String get navSearch => 'Pesquisar';

  @override
  String get devicesTitle => 'Dispositivos';

  @override
  String get devicesJamActive => 'Jam ativa';

  @override
  String jamPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jam, $n pessoas',
      one: 'Jam, 1 pessoa',
      zero: 'Jam, 0 pessoas',
    );
    return '$_temp0';
  }

  @override
  String get devicesVisibleTitle => 'Receber da rede local';

  @override
  String get devicesVisibleHint =>
      'Para receber faixas ou fazer uma Jam, os outros dispositivos têm de o poder ver na rede.';

  @override
  String get devicesJamShort => 'Jam';

  @override
  String get devicesSendShort => 'Enviar';

  @override
  String get devicesMore => 'IP, PIN e receção';

  @override
  String jamParticipantsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pessoas',
      one: '1 pessoa',
      zero: '0 pessoa',
    );
    return '$_temp0';
  }

  @override
  String get playingFrom => 'A reproduzir de';

  @override
  String get playContextSearch => 'Pesquisa';

  @override
  String get allTracks => 'Todas as faixas';

  @override
  String get trackInfo => 'Detalhes';

  @override
  String get searchCuriosity => 'Pesquisar curiosidades';

  @override
  String get copyLink => 'Copiar link';

  @override
  String get moreActions => 'Mais ações';

  @override
  String get sleepChipEnd => 'fim da faixa';

  @override
  String get yourLibrary => 'A sua biblioteca';

  @override
  String playlistCountLabel(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Playlist com $n faixas',
      one: 'Playlist com 1 faixa',
      zero: 'Playlist com 0 faixas',
    );
    return '$_temp0';
  }

  @override
  String get sortRecent => 'Ouvidos recentemente';

  @override
  String get sortAddedRecently => 'Adicionados recentemente';

  @override
  String get sortTitleAToZ => 'Título A–Z';

  @override
  String get sortMostPlayed => 'Mais ouvidas';

  @override
  String get sortTrackCount => 'Número de faixas';

  @override
  String get sortAscending => 'Crescente';

  @override
  String get sortDescending => 'Decrescente';

  @override
  String get viewAsGrid => 'Ver em grelha';

  @override
  String get viewAsList => 'Ver em lista';

  @override
  String get kindAlbum => 'Álbum';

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
  String get mostPlayed => 'Mais ouvidos';

  @override
  String get albumsSection => 'Álbuns';

  @override
  String get editOrder => 'Editar ordem';

  @override
  String get finishEditing => 'Concluir';

  @override
  String get removeFromPlaylistAction => 'Remover da playlist';

  @override
  String get noTracksInPlaylist => 'Esta playlist está vazia';

  @override
  String get greetingMorning => 'Bom dia';

  @override
  String get greetingAfternoon => 'Boa tarde';

  @override
  String get greetingEvening => 'Boa noite';

  @override
  String get resumeAreaTrack => 'Faixa';

  @override
  String get homeResume => 'Retomar';

  @override
  String get homeTopTracks => 'Os mais ouvidos';

  @override
  String get homeRediscover => 'Para redescobrir';

  @override
  String get homeShuffleAll => 'Aleatório com tudo';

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
      zero: 'menos de uma hora',
    );
    return '$_temp0';
  }

  @override
  String get homeAddedLately => 'Adicionados há pouco';

  @override
  String homeResumeQueue(int n, int m) {
    return 'Faixa $n de $m';
  }

  @override
  String homeResumeQueueFrom(String source, int n, int m) {
    return '$source: faixa $n de $m';
  }

  @override
  String homeEpisodeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'faltam $count min',
      one: 'falta 1 min',
      zero: 'faltam 0 min',
    );
    return '$_temp0';
  }

  @override
  String get homeFanOpen => 'Mostrar as músicas adicionadas recentemente';

  @override
  String get showAll => 'Todos';

  @override
  String get recentSearches => 'Pesquisas recentes';

  @override
  String get genresTitle => 'Géneros';

  @override
  String get gotIt => 'Entendido';

  @override
  String get searchEmptyLibrary => 'Nenhum resultado na biblioteca';

  @override
  String get ytInfoTooltip => 'Informações sobre a utilização';

  @override
  String removeRecentSearch(String query) {
    return 'Remover «$query» das pesquisas recentes';
  }

  @override
  String get groupGoTo => 'Ir para';

  @override
  String get goToAlbum => 'Ir para o álbum';

  @override
  String get goToArtist => 'Ir para o artista';

  @override
  String get groupQueue => 'Fila';

  @override
  String get groupCollection => 'Coleção';

  @override
  String get groupEdit => 'Editar';

  @override
  String get groupOther => 'Outros';

  @override
  String get queueNowPlaying => 'A reproduzir';

  @override
  String get queueNext => 'A seguir';

  @override
  String get queueClear => 'Esvaziar';

  @override
  String get queueCleared => 'Fila limpa';

  @override
  String get jamHostTag => 'anfitrião';

  @override
  String get jamSeekInvalid => 'Posição inválida para esta faixa';

  @override
  String get jamEndConfirmTitle => 'Terminar a Jam para todos?';

  @override
  String jamEndConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Os $n convidados serão desconectados e a fila partilhada será fechada.',
      one: 'O convidado será desconectado e a fila partilhada será fechada.',
      zero: 'A fila partilhada será fechada.',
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
      zero: '0 participantes: $names',
    );
    return '$_temp0';
  }

  @override
  String get jamWaitingEmpty => 'Nenhuma Jam em curso';

  @override
  String get activityTitle => 'Atividade';

  @override
  String activityScan(int done, int total) {
    return 'Análise: $done de $total';
  }

  @override
  String get activityScanIdle => 'Análise em curso';

  @override
  String activityEnrich(int done, int total) {
    return 'Enriquecimento: $done de $total';
  }

  @override
  String activityDownload(String title) {
    return 'Transferência, $title';
  }

  @override
  String activityTransfer(String name, int n) {
    return 'Envio para $name, $n faixas';
  }

  @override
  String get activityNone => 'Nenhuma atividade';

  @override
  String get importPhaseSearching => 'A procurar…';

  @override
  String importPhaseDownloading(int percent) {
    return 'A transferir $percent %';
  }

  @override
  String get importPhaseRetry => 'Nova tentativa em breve';

  @override
  String get importPhaseEnriching => 'A enriquecer…';

  @override
  String get importPhaseDownloadStart => 'A transferir…';

  @override
  String get importFilterAll => 'Todos';

  @override
  String get importFilterActive => 'Em curso';

  @override
  String get importFilterProblems => 'Por resolver';

  @override
  String get importFilterDone => 'Feitos';

  @override
  String get importRowsNone => 'Nenhuma faixa aqui';

  @override
  String get activityLog => 'Registo';

  @override
  String activityLogCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
      zero: 'Vazio',
    );
    return '$_temp0';
  }

  @override
  String get activityLogEmpty => 'Ainda não há nada para mostrar';

  @override
  String logImport(String name) {
    return 'Importação «$name»';
  }

  @override
  String importNotificationText(int done, int total) {
    return '$done de $total';
  }

  @override
  String importWaitRateLimited(String time) {
    return 'O YouTube pede uma pausa: retomo às $time';
  }

  @override
  String importWaitNetwork(String time) {
    return 'Sem rede: nova tentativa às $time';
  }

  @override
  String importPausedTitle(String name) {
    return 'Importação «$name» em pausa';
  }

  @override
  String get downloadsNotificationTitle => 'Transferências em curso';

  @override
  String downloadsNotificationText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
    );
    return '$_temp0';
  }

  @override
  String activityRunning(int n) {
    return '$n atividades em curso';
  }

  @override
  String get removeAll => 'Remover todas';

  @override
  String get csvImportMenu => 'Importar do Exportify (CSV)';

  @override
  String get csvImportIntroTitle => 'Importar uma playlist';

  @override
  String get csvImportStep2 =>
      'Toque em «Get Started» e inicie sessão com a sua conta Spotify.';

  @override
  String get csvImportNote =>
      'O FreeKmusic procura as faixas na sua biblioteca e descarrega as restantes do YouTube Music.';

  @override
  String get csvImportNoteOffline =>
      'Só serão associadas as faixas que já estão na sua biblioteca.';

  @override
  String get csvImportCopy => 'Copiar endereço';

  @override
  String get csvImportCopied => 'Endereço copiado';

  @override
  String get csvImportPick => 'Escolher ficheiro';

  @override
  String get csvImportNotExportify =>
      'Formato não reconhecido. Escolha um CSV (Exportify, TuneMyMusic, Soundiiz, Last.fm) ou uma playlist M3U/M3U8/XSPF.';

  @override
  String get csvImportReadFailed => 'Não foi possível ler o ficheiro.';

  @override
  String get csvImportPreviewTitle => 'Importar playlist';

  @override
  String get csvImportName => 'Nome da playlist';

  @override
  String csvImportSummary(int total, int known, int todo) {
    return '$total faixas, $known já na biblioteca, $todo por descarregar';
  }

  @override
  String csvImportSkipped(int n) {
    return '$n linhas ignoradas (podcasts ou ficheiros locais)';
  }

  @override
  String csvImportEstimate(int minutes) {
    return 'Tempo estimado: cerca de $minutes min';
  }

  @override
  String get csvImportExists => 'Já existe uma playlist com este nome';

  @override
  String get csvImportUpdate =>
      'Atualizar a existente (adiciona apenas as faixas novas)';

  @override
  String get csvImportNew => 'Criar uma nova playlist';

  @override
  String get csvImportGo => 'Importar';

  @override
  String get csvImportStarted =>
      'Importação iniciada: acompanhe-a em Atividade';

  @override
  String activityImport(String name, int done, int total) {
    return 'Importação «$name»: $done de $total';
  }

  @override
  String activityImportPaused(String name, int done, int total) {
    return 'Importação «$name»: em pausa, $done de $total';
  }

  @override
  String csvImportBanner(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing não encontradas',
      one: '1 não encontrada',
      zero: '0 não encontradas',
    );
    return 'Importação: $done de $total, $review por verificar, $_temp0';
  }

  @override
  String csvImportBannerPaused(int done, int total, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing não encontradas',
      one: '1 não encontrada',
      zero: '0 não encontradas',
    );
    return 'Importação em pausa: $done de $total, $review por verificar, $_temp0';
  }

  @override
  String get csvImportReview => 'Rever';

  @override
  String get csvImportResume => 'Retomar';

  @override
  String get csvImportPause => 'Pausa';

  @override
  String get csvImportCancelTitle => 'Cancelar a importação?';

  @override
  String get csvImportCancelBody =>
      'As faixas já descarregadas permanecem na playlist.';

  @override
  String csvImportDone(int added, int review, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added adicionadas',
      one: '1 adicionada',
      zero: '0 adicionadas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing não encontradas',
      one: '1 não encontrada',
      zero: '0 não encontradas',
    );
    return 'Importação concluída: $_temp0, $review por verificar, $_temp1';
  }

  @override
  String get csvImportFailing =>
      'Demasiados erros seguidos: importação em pausa';

  @override
  String get csvImportReviewTitle => 'Por resolver';

  @override
  String get csvImportRetryAll => 'Tentar todas novamente';

  @override
  String get csvImportSkip => 'Saltar';

  @override
  String get csvImportManual => 'Pesquisar manualmente';

  @override
  String get csvImportNothing => 'Nada para rever.';

  @override
  String get csvImportDownload => 'Descarregar';

  @override
  String get csvImportCancelGo => 'Cancelar importação';

  @override
  String get exportLog => 'Exportar diagnóstico';

  @override
  String get exportLogHint =>
      'Ficheiro de texto sem caminhos pessoais, endereços de rede nem PIN';

  @override
  String get exportLogDebugOnly =>
      'Disponível apenas na versão instalada (em debug o Ficheiro de diagnóstico não é gravado)';

  @override
  String get exportLogNone => 'Ainda não há diagnóstico para exportar';

  @override
  String get exportLogSaved => 'Diagnóstico guardado';

  @override
  String get exportLogFailed => 'Não foi possível guardar o diagnóstico';

  @override
  String get exportPlaylist => 'Exportar…';

  @override
  String get exportPlaylistTitle => 'Exportar playlist';

  @override
  String get exportRelativePaths => 'Caminhos relativos';

  @override
  String get exportRelativeHint =>
      'Relativos à pasta comum das faixas: guarde o ficheiro aí';

  @override
  String get exportAction => 'Exportar';

  @override
  String get exportSaved => 'Playlist exportada';

  @override
  String get exportEmpty => 'A playlist está vazia';

  @override
  String get exportFailed =>
      'Não foi possível exportar a playlist. Tente novamente.';

  @override
  String get ytErrToolOutdated =>
      'O yt-dlp é demasiado antigo: atualize-o (Definições, Online e transferências, Transferências do YouTube, Atualizar) e tente novamente';

  @override
  String ytDlpOutdatedBanner(String version) {
    return 'O yt-dlp $version é demasiado antigo: as transferências podem não funcionar';
  }

  @override
  String ytDlpVersion(String version) {
    return 'yt-dlp $version';
  }

  @override
  String get ytDlpUnknownVersion => 'yt-dlp não encontrado';

  @override
  String get ytDlpUpdate => 'Atualizar';

  @override
  String ytDlpUpdating(int percent) {
    return 'A atualizar… $percent%';
  }

  @override
  String ytDlpUpdated(String version) {
    return 'Atualizado para a versão $version';
  }

  @override
  String get ytDlpTooOld => 'Demasiado antigo: toque em Atualizar';

  @override
  String get ytDlpUpdateErrNetwork => 'Falha na atualização: rede inacessível';

  @override
  String get ytDlpUpdateErrHash =>
      'Atualização cancelada: o ficheiro descarregado não passou a verificação de integridade';

  @override
  String get ytDlpUpdateErrOther =>
      'Falha na atualização (detalhes no Ficheiro de diagnóstico)';

  @override
  String get downloadParallel => 'Transferências em simultâneo';

  @override
  String get downloadParallelHint =>
      'Mais em simultâneo é mais rápido, mas o YouTube pode pedir para abrandar';

  @override
  String get downloadRateLimit => 'Limite de velocidade';

  @override
  String get downloadRateNone => 'Nenhum';

  @override
  String downloadRateKb(int kb) {
    return '$kb KB/s';
  }

  @override
  String downloadRateMb(int mb) {
    return '$mb MB/s';
  }

  @override
  String get searchCacheClear => 'Esvaziar cache de pesquisas';

  @override
  String searchCacheCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pesquisas guardadas',
      one: '1 pesquisa guardada',
      zero: 'Vazia',
    );
    return '$_temp0';
  }

  @override
  String get searchCacheCleared => 'Cache limpa';

  @override
  String csvImportLengthOff(String found, String wanted) {
    return 'Duração diferente: $found em vez de $wanted';
  }

  @override
  String get csvImportKeep => 'Manter esta';

  @override
  String get csvImportTooBig =>
      'O ficheiro é demasiado grande para ser uma playlist (máximo 5 MB e 10 000 faixas)';

  @override
  String get csvImportPlanned =>
      'Correspondências prontas: verifique-as e descarregue';

  @override
  String get csvImportLinkOnly => 'Só associar (sem transferências)';

  @override
  String get csvImportLinkOnlyHint =>
      'Cria a playlist com o que já tem e mais nada';

  @override
  String get csvImportPlanFirst => 'Rever antes de descarregar';

  @override
  String get csvImportPlanFirstHint =>
      'Procura tudo e depois escolha o que descarregar';

  @override
  String get csvImportPlanTitle => 'Correspondências';

  @override
  String csvImportPlanGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Descarregar $n faixas',
      one: 'Descarregar 1 faixa',
      zero: 'Descarregar 0 faixas',
    );
    return '$_temp0';
  }

  @override
  String get csvImportPlanKnown => 'já descarregada';

  @override
  String get csvImportPlanEmpty => 'Nada para descarregar';

  @override
  String csvImportBannerPlanned(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n faixas por descarregar',
      one: '1 faixa por descarregar',
      zero: '0 faixas por descarregar',
    );
    return 'Correspondências prontas: $_temp0';
  }

  @override
  String get settingsAdvanced => 'Avançadas';

  @override
  String get importSureThreshold => 'Importação: quando confiar sem perguntar';

  @override
  String get importSureThresholdHint =>
      'Acima desta pontuação, uma faixa da importação é descarregada sem perguntar';

  @override
  String get importReviewThreshold => 'Importação: quando pedir confirmação';

  @override
  String get importReviewThresholdHint =>
      'Entre esta pontuação e a segura, a faixa vai para «Por verificar»; abaixo, para «Não encontradas»';

  @override
  String get importThresholdsReset => 'Valores predefinidos da importação';

  @override
  String csvImportEstimateHours(int hours, int minutes) {
    return 'Tempo estimado: cerca de $hours h $minutes min';
  }

  @override
  String csvImportBlocks(int size) {
    return 'Importar em blocos de $size';
  }

  @override
  String csvImportBigWarning(int n) {
    return 'São $n faixas a descarregar: vai demorar horas. Em blocos, um a seguir ao outro, a ordem da playlist mantém-se correta e pode parar entre blocos.';
  }

  @override
  String get etaLessThanMinute => 'menos de 1 min';

  @override
  String etaMinutes(int minutes) {
    return 'cerca de $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'cerca de $hours h $minutes min';
  }

  @override
  String get csvImportOwnFolder => 'Pasta para esta playlist';

  @override
  String get csvImportOwnFolderHint =>
      'Guarda as faixas descarregadas numa subpasta com o nome da playlist';

  @override
  String get csvImportNumberFiles => 'Numerar os ficheiros';

  @override
  String get csvImportNumberFilesHint =>
      '07 - Artista - Título: a pasta ouve-se na ordem certa mesmo fora do FreeKmusic';

  @override
  String get csvImportFetchCovers => 'Procurar as capas';

  @override
  String get csvImportFetchCoversHint =>
      'Após cada transferência, procura a capa do álbum no iTunes (álbum e artista do ficheiro)';

  @override
  String get csvImportExport => 'Exportar resultado';

  @override
  String get csvImportExported => 'Resultado guardado';

  @override
  String get csvOutHeaderRow => 'Linha';

  @override
  String get csvOutHeaderTitle => 'Título';

  @override
  String get csvOutHeaderArtists => 'Artistas';

  @override
  String get csvOutHeaderAlbum => 'Álbum';

  @override
  String get csvOutHeaderDuration => 'Duração (ms)';

  @override
  String get csvOutHeaderIsrc => 'ISRC';

  @override
  String get csvOutHeaderStatus => 'Resultado';

  @override
  String get csvOutHeaderNote => 'Motivo';

  @override
  String get csvOutHeaderVideo => 'Vídeo escolhido';

  @override
  String get csvOutHeaderScore => 'Pontuação';

  @override
  String get importStatusPending => 'Por procurar';

  @override
  String get importStatusQueued => 'Na fila';

  @override
  String get importStatusDownloaded => 'Descarregada';

  @override
  String get importStatusLinked => 'Já na biblioteca';

  @override
  String get importStatusReview => 'Por verificar';

  @override
  String get importStatusNotFound => 'Não encontrada';

  @override
  String get importStatusFailed => 'Erro';

  @override
  String get importStatusSkipped => 'Saltada';

  @override
  String get importStatusPlanned => 'Planeada';

  @override
  String get importStatusRemoved => 'Removida da origem';

  @override
  String get importNoteNoResults => 'Sem resultados';

  @override
  String get importNoteLowScore => 'Correspondência pouco segura';

  @override
  String get importNoteLinkOnly => 'Só associação: não pesquisada';

  @override
  String get importNoteYoutubeOff => 'Transferências desativadas';

  @override
  String get importNoteDownloadFailed => 'Falha ao descarregar';

  @override
  String get importNoteLengthOff => 'Duração diferente da do ficheiro';

  @override
  String get importNoteUnchanged => 'Já está na playlist';

  @override
  String get csvImportSync => 'Sincronizar';

  @override
  String csvImportSyncCounts(int added, int removed) {
    return '$added novas, $removed removidas da playlist (os ficheiros permanecem)';
  }

  @override
  String get csvImportSyncChecking => 'A verificar as diferenças…';

  @override
  String get playbackSpeed => 'Velocidade de reprodução';

  @override
  String get playbackSpeedHint =>
      'O tom mantém-se o original. O temporizador de repouso conta o tempo real, não o da faixa.';

  @override
  String resumeFrom(String time) {
    return 'retomar em $time';
  }

  @override
  String get restartFromBeginning => 'Recomeçar do início';

  @override
  String get previewTrack => 'Pré-visualização de 20 s';

  @override
  String get equalizer => 'Equalizador';

  @override
  String get eqOutputSpeaker => 'Altifalante';

  @override
  String get eqOutputHeadphones => 'Auscultadores';

  @override
  String get eqHint =>
      'Cada saída memoriza a sua curva: muda sozinha quando liga os auscultadores.';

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
  String get eqReset => 'Repor';

  @override
  String get eqWaiting => 'As bandas aparecem quando a primeira faixa começa.';

  @override
  String get eqUnavailable =>
      'O equalizador não está disponível neste dispositivo.';

  @override
  String get transitionMode => 'Entre uma faixa e outra';

  @override
  String get transitionNormal => 'Normal';

  @override
  String get transitionGapless => 'Sem pausas';

  @override
  String get transitionCrossfade => 'Fusão cruzada';

  @override
  String get transitionHint =>
      'Sem pausas funciona melhor com faixas do mesmo formato (por exemplo, todas FLAC).';

  @override
  String crossfadeLength(int seconds) {
    return 'Duração da fusão: $seconds s';
  }

  @override
  String get crossfadePlainInAlbum => 'Sem fusão dentro do mesmo álbum';

  @override
  String get crossfadePlainInAlbumHint =>
      'Dentro de um álbum as faixas seguem-se sem pausas e sem se sobreporem.';

  @override
  String get selectedRow => 'Selecionado';

  @override
  String selectedRowAt(int position) {
    return 'Selecionado, número $position';
  }

  @override
  String get curiositySong => 'Sobre a música';

  @override
  String get curiosityArtist => 'Sobre o artista';

  @override
  String get showMore => 'Mostrar mais';

  @override
  String get showLess => 'Mostrar menos';

  @override
  String get curiosityNoSong => 'Nenhuma página sobre esta música';

  @override
  String get curiosityNoArtist => 'Nenhuma página sobre o artista';

  @override
  String get themeNew => 'Criar o teu tema';

  @override
  String get themeEdit => 'Editar';

  @override
  String get themeDuplicate => 'Duplicar';

  @override
  String get themeDelete => 'Excluir';

  @override
  String get themeExport => 'Exportar';

  @override
  String get themeImport => 'Importar tema';

  @override
  String get themeName => 'Nome do tema';

  @override
  String get themeBase => 'Começar de';

  @override
  String get themeModeSimple => 'Simples';

  @override
  String get themeModeAdvanced => 'Avançado';

  @override
  String get themeSave => 'Salvar';

  @override
  String get themeEditorTitle => 'Tema personalizado';

  @override
  String get themeDiscardTitle => 'Descartar as alterações?';

  @override
  String get themeDiscardBody => 'As alterações deste tema não foram salvas.';

  @override
  String get themeDiscard => 'Descartar';

  @override
  String get smartDiscardBody =>
      'As alterações desta playlist não foram salvas.';

  @override
  String get themePreview => 'Pré-visualização';

  @override
  String get themeResetColor => 'Restaurar a cor';

  @override
  String get themeContrastTitle => 'Legibilidade';

  @override
  String get themeContrastLow => 'Pouco legível';

  @override
  String get themeContrastOk => 'Legível';

  @override
  String get themeFix => 'Corrigir';

  @override
  String get themeSaved => 'Tema salvo';

  @override
  String get themeLimit => 'Você já tem 20 temas: exclua um';

  @override
  String get themeImported => 'Tema importado';

  @override
  String get themeImportFailed => 'O arquivo não é um tema válido';

  @override
  String get themeDeleted => 'Tema excluído';

  @override
  String get tokenBg => 'Fundo';

  @override
  String get tokenSurface1 => 'Superfície 1';

  @override
  String get tokenSurface2 => 'Superfície 2';

  @override
  String get tokenSurface3 => 'Superfície 3';

  @override
  String get tokenAccent => 'Destaque';

  @override
  String get tokenAccentSoft => 'Destaque suave';

  @override
  String get tokenOnAccent => 'Texto sobre o destaque';

  @override
  String get tokenText => 'Texto';

  @override
  String get tokenTextMuted => 'Texto secundário';

  @override
  String get tokenTextFaint => 'Texto suave';

  @override
  String get tokenHero => 'Fundo do player';

  @override
  String get tokenError => 'Erro';

  @override
  String get pickerHue => 'Matiz';

  @override
  String get pickerSv => 'Saturação e brilho';

  @override
  String get pickerAlpha => 'Transparência';

  @override
  String get pickerHex => 'Código de cor';

  @override
  String get pickerInvalid => 'Código inválido';

  @override
  String get pickerRecent => 'Usadas recentemente';

  @override
  String get contrastTextBg => 'Texto sobre o fundo';

  @override
  String get contrastMutedSurface => 'Texto secundário sobre superfície';

  @override
  String get contrastOnAccent => 'Texto sobre o destaque';

  @override
  String get contrastAccentBg => 'Destaque sobre o fundo';

  @override
  String get contrastDangerSurface => 'Perigo sobre superfície';

  @override
  String get themeBackground => 'Fundo das páginas';

  @override
  String get bgSolid => 'Cor sólida';

  @override
  String get bgGradient => 'Gradiente';

  @override
  String get bgImage => 'Imagem';

  @override
  String get bgGradientEnd => 'Cor final';

  @override
  String get bgAngle => 'Direção';

  @override
  String get bgPickImage => 'Escolher imagem…';

  @override
  String get bgRemoveImage => 'Remover a imagem';

  @override
  String get bgDim => 'Escurecimento';

  @override
  String get bgBlur => 'Desfoque';

  @override
  String get bgCoverBackdrop => 'Tocando: tom da capa';

  @override
  String get blurredChrome => 'Barras desfocadas';

  @override
  String get blurredChromeHint => 'Dock e cabeçalhos com efeito de vidro';

  @override
  String get bgImageFailed => 'Não foi possível usar a imagem. Escolha outra.';

  @override
  String themeCopyName(String name) {
    return '$name (cópia)';
  }

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
      zero: '0 selecionados',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Selecionar tudo';

  @override
  String get exitSelection => 'Sair da seleção';

  @override
  String get bulkActions => 'Ações';

  @override
  String addedToQueueMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas adicionadas à fila',
      one: '1 faixa adicionada à fila',
      zero: '0 faixas adicionadas à fila',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistMany(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas adicionadas a «$name»',
      one: '1 faixa adicionada a «$name»',
      zero: '0 faixas adicionadas a «$name»',
    );
    return '$_temp0';
  }

  @override
  String addedToPlaylistSkipped(int added, int skipped, String name) {
    return '$added adicionadas a «$name», $skipped já presentes';
  }

  @override
  String allAlreadyInPlaylist(String name) {
    return 'Já estavam todas em «$name»';
  }

  @override
  String favoritesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas nos favoritos',
      one: '1 faixa nos favoritos',
      zero: '0 faixas nos favoritos',
    );
    return '$_temp0';
  }

  @override
  String favoritesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas dos favoritos',
      one: '1 faixa removida dos favoritos',
      zero: '0 faixas removidas dos favoritos',
    );
    return '$_temp0';
  }

  @override
  String get bulkAddToFavorites => 'Adicionar aos favoritos';

  @override
  String get bulkRemoveFromFavorites => 'Remover dos favoritos';

  @override
  String removeManyFromPlaylistTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count faixas da playlist?',
      one: 'Remover 1 faixa da playlist?',
      zero: 'Remover 0 faixas da playlist?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromPlaylistBody =>
      'Os ficheiros e a biblioteca não são alterados.';

  @override
  String removedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas',
      one: '1 faixa removida',
      zero: '0 faixas removidas',
    );
    return '$_temp0';
  }

  @override
  String removeManyFromLibraryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count faixas da biblioteca?',
      one: 'Remover 1 faixa da biblioteca?',
      zero: 'Remover 0 faixas da biblioteca?',
    );
    return '$_temp0';
  }

  @override
  String get removeManyFromLibraryBody =>
      'Os ficheiros já não existem: desaparecem apenas da biblioteca (perde os favoritos e as playlists destas faixas).';

  @override
  String removedManyFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas da biblioteca',
      one: '1 faixa removida da biblioteca',
      zero: '0 faixas removidas da biblioteca',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transferências iniciadas',
      one: '1 transferência iniciada',
      zero: '0 transferências iniciadas',
    );
    return '$_temp0';
  }

  @override
  String ytDownloadsSkipped(int started, int skipped) {
    return '$started transferências iniciadas, $skipped já na biblioteca ou em curso';
  }

  @override
  String get ytNothingToDownload => 'Já estão todas na biblioteca ou em curso';

  @override
  String get themeChiaro => 'Claro';

  @override
  String get settingsAccent => 'Cor de destaque';

  @override
  String get accentViola => 'Violeta';

  @override
  String get accentBlu => 'Azul';

  @override
  String get accentAcqua => 'Verde-água';

  @override
  String get accentVerde => 'Verde';

  @override
  String get accentAmbra => 'Âmbar';

  @override
  String get accentArancio => 'Laranja';

  @override
  String get accentRosa => 'Rosa';

  @override
  String get accentRosso => 'Vermelho';

  @override
  String get onboardingNext => 'Seguinte';

  @override
  String get onboardingStart => 'Começar';

  @override
  String onboardingPageOf(int page, int total) {
    return 'Página $page de $total';
  }

  @override
  String onboardingStepOf(int page, int total) {
    return '$page de $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Bem-vindo ao FreeKmusic';

  @override
  String get onboardingWelcomeBody =>
      'O seu leitor de música pessoal: sem conta e sem servidor. A sua música fica no seu dispositivo.';

  @override
  String get onboardingFoldersTitle => 'A sua música';

  @override
  String get onboardingFoldersBody =>
      'Escolha as pastas onde guarda as suas faixas. O FreeKmusic apenas as lê: não as altera nem as move.';

  @override
  String onboardingFoldersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas adicionadas',
      one: '1 pasta adicionada',
      zero: '0 pastas adicionadas',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAllowAccess =>
      'Permitir o acesso aos ficheiros de áudio';

  @override
  String get onboardingAccessGranted => 'Acesso permitido';

  @override
  String get onboardingOnlineTitle => 'Funcionalidades online';

  @override
  String get onboardingOnlineBody =>
      'Estão ativadas: enriquecem as suas músicas com dados online. Pode desativá-las aqui ou mais tarde nas Definições.';

  @override
  String get onboardingShareTitle => 'Transferências, Jam e partilha';

  @override
  String get onboardingYoutubeBody =>
      'Pode transferir faixas do YouTube para o seu dispositivo e ouvi-las como o resto da sua música.';

  @override
  String get onboardingJamBody =>
      'Com uma Jam ouve a mesma música em conjunto com outro dispositivo na mesma rede.';

  @override
  String get onboardingSendBody =>
      'Pode enviar faixas para outros dispositivos próximos com um PIN, sem passar pela Internet.';

  @override
  String get historyTitle => 'Histórico';

  @override
  String get historyToday => 'Hoje';

  @override
  String get historyYesterday => 'Ontem';

  @override
  String get historyOff =>
      'O histórico está desligado: ative-o em Definições, Reprodução, Mais opções.';

  @override
  String get historyClear => 'Esvaziar histórico';

  @override
  String get historyClearTitle => 'Esvaziar o histórico deste dispositivo?';

  @override
  String get historyClearBody =>
      'Todas as reproduções são removidas, também das estatísticas. Os favoritos, as playlists e os contadores das faixas ficam. Os seus outros dispositivos mantêm o histórico deles.';

  @override
  String get historyCleared => 'Histórico limpo';

  @override
  String get settingsRecordHistory => 'Lembrar o que ouço';

  @override
  String get settingsRecordHistoryHint =>
      'Fica no dispositivo. Desligado, nada mais é adicionado à lista.';

  @override
  String get statsTitle => 'Estatísticas';

  @override
  String get statsMonth => 'Mês';

  @override
  String get statsYear => 'Ano';

  @override
  String get statsPrevious => 'Período anterior';

  @override
  String get statsNext => 'Período seguinte';

  @override
  String get statsEmpty => 'Nenhuma reprodução neste período.';

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções',
      one: '1 reprodução',
      zero: '0 reproduções',
    );
    return '$_temp0';
  }

  @override
  String statsDistinct(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas diferentes',
      one: '1 faixa diferente',
      zero: '0 faixas diferentes',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get statsTopTracks => 'Faixas mais ouvidas';

  @override
  String get statsTopArtists => 'Artistas mais ouvidos';

  @override
  String get statsTopAlbums => 'Álbuns mais ouvidos';

  @override
  String get statsFavouriteHour => 'Hora preferida';

  @override
  String get statsFirstListen => 'Primeira reprodução';

  @override
  String get statsYourMonth => 'O seu mês';

  @override
  String ruleWarning(String term) {
    return 'Não percebo «$term»: procuro-o como texto.';
  }

  @override
  String get smartPlaylistNew => 'Nova playlist inteligente';

  @override
  String get smartPlaylistEdit => 'Editar playlist inteligente';

  @override
  String get smartPlaylistLabel => 'Playlist inteligente';

  @override
  String get smartName => 'Nome';

  @override
  String get smartNameRequired => 'Escreva um nome';

  @override
  String get smartNoRules => 'Sem regras, a playlist contém toda a biblioteca.';

  @override
  String get smartSortBy => 'Ordenar por';

  @override
  String get smartSortMostPlayed => 'Mais ouvidas';

  @override
  String get smartSortRandom => 'Aleatório';

  @override
  String get smartTemplates => 'Modelos';

  @override
  String get smartTplNever => 'Nunca ouvidas';

  @override
  String get smartTplRecent => 'Adicionadas recentemente';

  @override
  String get smartTplTop => 'As mais ouvidas';

  @override
  String get smartTpl90s => 'Anos 90';

  @override
  String get smartConvert => 'Converter em playlist normal';

  @override
  String smartConverted(String name) {
    return 'Criada a playlist «$name» com a lista atual';
  }

  @override
  String get smartAutoNote => 'A lista atualiza-se sozinha.';

  @override
  String get duplicatesTitle => 'Duplicados';

  @override
  String get duplicatesExactBadge => 'Idênticos';

  @override
  String get duplicatesProbableBadge => 'Prováveis';

  @override
  String get duplicatesMerge => 'Unir';

  @override
  String get duplicatesNotDuplicates => 'Não são duplicados';

  @override
  String get duplicatesDeleteListTitle => 'Eliminar estes ficheiros?';

  @override
  String get duplicatesDeleteListBody =>
      'Serão eliminados do dispositivo e não se podem recuperar. As músicas que manténs ficam onde estão.';

  @override
  String get duplicatesDeleteContinue => 'Continuar';

  @override
  String duplicatesDeleteFinalTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar definitivamente $count ficheiros?',
      one: 'Eliminar definitivamente 1 ficheiro?',
      zero: 'Eliminar definitivamente 0 ficheiros?',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFinalBody(String size) {
    return 'Espaço libertado: $size. Esta ação não se pode anular.';
  }

  @override
  String get duplicatesDeleteGo => 'Eliminar definitivamente';

  @override
  String get duplicatesDeleteDoneTitle => 'Concluído';

  @override
  String duplicatesDeleteDone(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros eliminados',
      one: '1 ficheiro eliminado',
      zero: '0 ficheiros eliminados',
    );
    return '$_temp0 ($size).';
  }

  @override
  String duplicatesDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros não eliminados:',
      one: '1 ficheiro não eliminado:',
      zero: '0 ficheiros não eliminados:',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ficheiros intocados: são o mesmo ficheiro da música mantida.',
      one: '1 ficheiro intocado: é o mesmo ficheiro da música mantida.',
      zero: '0 ficheiros intocados: são o mesmo ficheiro da música mantida.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesDeleteAndroidHint =>
      'No Android só se podem eliminar ficheiros das pastas a que a app tem acesso.';

  @override
  String activityCleanup(int done, int total) {
    return 'A procurar duplicados: $done de $total';
  }

  @override
  String get unnamedPlaylist => 'Sem nome';

  @override
  String hiddenExcludedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ocultas excluídas',
      one: '1 oculta excluída',
      zero: '0 ocultas excluídas',
    );
    return '$_temp0';
  }

  @override
  String get hiddenTracksTitle => 'Músicas ocultas';

  @override
  String hiddenTracksCount(int count) {
    return 'Músicas ocultas ($count)';
  }

  @override
  String get hiddenTracksEmpty => 'Nenhuma música oculta';

  @override
  String get hiddenTracksHint =>
      'Os duplicados unidos não aparecem na biblioteca. «Restaurar» volta a pô-los no lugar.';

  @override
  String get hiddenRestore => 'Restaurar';

  @override
  String hiddenRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas restauradas',
      one: '1 música restaurada',
      zero: '0 músicas restauradas',
    );
    return '$_temp0';
  }

  @override
  String get albumMergeWith => 'Unir com…';

  @override
  String get albumMergeTitle => 'Unir álbuns';

  @override
  String albumMergeIntro(String name) {
    return 'Escolhe os álbuns a unir a «$name». As músicas passam para um só álbum com o título e o artista que indicares; a capa continua a de «$name».';
  }

  @override
  String get albumMergeSearch => 'Procurar um álbum';

  @override
  String get albumMergeNone => 'Não há outros álbuns';

  @override
  String get albumFieldTitle => 'Título do álbum';

  @override
  String get albumFieldArtist => 'Artista do álbum';

  @override
  String get albumMergeAction => 'Unir álbuns';

  @override
  String albumMerged(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count álbuns unidos em «$name»',
      one: '1 álbum unido em «$name»',
      zero: '0 álbuns unidos em «$name»',
    );
    return '$_temp0';
  }

  @override
  String get moveToAlbum => 'Mover para um álbum novo…';

  @override
  String get moveToAlbumTitle => 'Mover para um álbum';

  @override
  String moveToAlbumBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas irão',
      one: '1 música irá',
      zero: '0 músicas irão',
    );
    return '$_temp0 para o álbum indicado. Se já existir, juntam-se a ele.';
  }

  @override
  String get moveToAlbumGo => 'Mover';

  @override
  String movedToAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas movidas para «$name»',
      one: '1 música movida para «$name»',
      zero: '0 músicas movidas para «$name»',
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
  String get playlistSourceTitle => 'Playlist ou canal do YouTube';

  @override
  String get playlistSourceLoading => 'A ler a lista de vídeos…';

  @override
  String get playlistSourceName => 'Nome da playlist';

  @override
  String playlistSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos',
      one: '1 vídeo',
      zero: '0 vídeos',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos indisponíveis (privados ou removidos)',
      one: '1 vídeo indisponível (privado ou removido)',
      zero: '0 vídeos indisponíveis (privados ou removidos)',
    );
    return '$_temp0';
  }

  @override
  String playlistSourceTruncated(int count) {
    return 'A mostrar os primeiros $count vídeos.';
  }

  @override
  String playlistSourceLong(int count, String time) {
    return 'São $count vídeos: vai demorar $time.';
  }

  @override
  String get playlistSourceEmpty => 'Não há vídeos para descarregar aqui.';

  @override
  String playlistSourceGo(int count) {
    return 'Descarregar para uma playlist ($count)';
  }

  @override
  String playlistSourceStarted(String name) {
    return 'Descargas iniciadas na playlist «$name»';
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
  String get podcastsEmpty => 'Ainda não segues nenhum podcast.';

  @override
  String get podcastRefreshAll => 'Atualizar todos';

  @override
  String get podcastRefresh => 'Atualizar';

  @override
  String podcastRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios novos',
      one: '1 episódio novo',
      zero: 'Nenhum episódio novo',
    );
    return '$_temp0';
  }

  @override
  String podcastRefreshFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts por atualizar',
      one: '1 podcast por atualizar',
      zero: '0 podcasts por atualizar',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUrl => 'Endereço do feed';

  @override
  String get podcastSubscribe => 'Seguir';

  @override
  String get podcastSearchHint => 'Procura um podcast pelo nome';

  @override
  String get podcastSearchNone => 'Nenhum podcast encontrado';

  @override
  String podcastSubscribed(String name) {
    return 'Agora segues «$name»';
  }

  @override
  String podcastEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios',
      one: '1 episódio',
      zero: '0 episódios',
    );
    return '$_temp0';
  }

  @override
  String podcastToListen(int count) {
    return '$count por ouvir';
  }

  @override
  String get podcastNoEpisodes => 'Nenhum episódio.';

  @override
  String get podcastStateDownloaded => 'Descarregado';

  @override
  String podcastStateDownloading(int percent) {
    return 'A descarregar… $percent%';
  }

  @override
  String get podcastStateHeard => 'Ouvido';

  @override
  String podcastStateRemaining(String time) {
    return 'Faltam $time';
  }

  @override
  String get podcastMarkHeard => 'Marcar como ouvido';

  @override
  String get podcastMarkNotHeard => 'Marcar como não ouvido';

  @override
  String get podcastDeleteFile => 'Eliminar o ficheiro';

  @override
  String get podcastAutoDelete => 'Eliminar os episódios ouvidos';

  @override
  String get podcastAutoDeleteNever => 'Nunca';

  @override
  String podcastAutoDeleteAfter(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias',
      one: '1 dia',
      zero: '0 dias',
    );
    return '$_temp0';
  }

  @override
  String get podcastUnsubscribe => 'Eliminar podcast';

  @override
  String get podcastUnsubscribeTitle => 'Eliminar o podcast?';

  @override
  String podcastUnsubscribeBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'O podcast e $count episódios descarregados serão eliminados do dispositivo.',
      one: 'O podcast e 1 episódio descarregado serão eliminados do dispositivo.',
      zero: 'O podcast será eliminado do dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String podcastLastChecked(String when) {
    return 'Atualizado $when';
  }

  @override
  String get podcastNeverChecked => 'Nunca atualizado';

  @override
  String get podcastErrInvalidUrl => 'Isso não parece um endereço web válido.';

  @override
  String get podcastErrTooLarge => 'O feed é demasiado grande.';

  @override
  String get podcastErrNetwork =>
      'Não consigo alcançar o servidor. Verifique a ligação e tente novamente.';

  @override
  String get podcastErrNotFeed => 'Esse endereço não é um feed de podcast.';

  @override
  String get podcastErrUnsupportedFormat => 'Formato de áudio não suportado.';

  @override
  String get podcastErrEpisodeTooLarge =>
      'O episódio é demasiado grande ou não há espaço livre suficiente.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists novas',
      one: '1 playlist nova',
      zero: '0 playlist nova',
    );
    return '$_temp0';
  }

  @override
  String syncUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atualizadas',
      one: '1 atualizada',
      zero: '0 atualizadas',
    );
    return '$_temp0';
  }

  @override
  String syncMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas em falta',
      one: '1 faixa em falta',
      zero: '0 faixas em falta',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'As playlists já estão sincronizadas';

  @override
  String syncKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists são mais recentes aqui e ficam como estão',
      one: '1 playlist é mais recente aqui e fica como está',
      zero: '0 playlists são mais recentes aqui e ficam como estão',
    );
    return '$_temp0';
  }

  @override
  String get syncReplaceNote =>
      'As playlists atualizadas substituem as deste dispositivo.';

  @override
  String get syncTagNew => 'Nova';

  @override
  String get syncTagUpdated => 'Atualizada';

  @override
  String get syncDetailRenamed => 'renomeada';

  @override
  String get syncDetailReordered => 'reordenada';

  @override
  String syncDetailRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas',
      one: '1 faixa removida',
      zero: '0 faixas removidas',
    );
    return '$_temp0';
  }

  @override
  String get syncAskMissing => 'Pedir as faixas em falta';

  @override
  String syncApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists sincronizadas',
      one: '1 playlist sincronizada',
      zero: '0 playlists sincronizadas',
    );
    return '$_temp0';
  }

  @override
  String get trustedSection => 'Dispositivos emparelhados';

  @override
  String trustedFingerprint(String fingerprint) {
    return 'Impressão digital $fingerprint';
  }

  @override
  String trustedPairedOn(String date) {
    return 'Emparelhado em $date';
  }

  @override
  String get trustedAutoAccept => 'Aceitar automaticamente';

  @override
  String get trustedAutoAcceptHint =>
      'Receber faixas deste dispositivo sem perguntar.';

  @override
  String get trustedMine => 'Meu dispositivo';

  @override
  String get trustedMineHint =>
      'As exclusões de playlists, favoritos e faixas guardadas só viajam entre os meus dispositivos. Os ficheiros no disco nunca são eliminados.';

  @override
  String get trustedRevoke => 'Revogar';

  @override
  String trustedRevokeTitle(String name) {
    return 'Revogar «$name»?';
  }

  @override
  String get trustedRevokeBody =>
      'Para enviar de novo sem PIN terão de emparelhar outra vez.';

  @override
  String get carMode => 'Modo carro';

  @override
  String get carExit => 'Sair';

  @override
  String get carKeepAwake => 'Ecrã sempre ligado';

  @override
  String get carPlaylists => 'Playlists';

  @override
  String get carNothing => 'Nada a tocar';

  @override
  String get updateCheck => 'Procurar atualizações';

  @override
  String get updateCheckHint =>
      'Pergunta ao GitHub a última versão, só quando pedes.';

  @override
  String get updateOnStart => 'Verificar ao iniciar';

  @override
  String get updateOnStartHint =>
      'No máximo uma vez por dia. Se houver uma versão nova, podes atualizar a partir do aviso.';

  @override
  String get updateChecking => 'A verificar…';

  @override
  String updateAvailable(String version) {
    return 'Está disponível a versão $version';
  }

  @override
  String updateUpToDate(String version) {
    return 'Tens a última versão ($version)';
  }

  @override
  String get updateRateLimited =>
      'O GitHub pede para esperar: tenta mais tarde.';

  @override
  String get updateFailed =>
      'Não consigo ler a última versão. Verifica a ligação.';

  @override
  String get updateDo => 'Atualizar';

  @override
  String get updateFromBrowser => 'Descarregar pelo navegador';

  @override
  String updateProgress(int done, int total) {
    return '$done de $total MB';
  }

  @override
  String updateMeteredAsk(int size) {
    return 'Estás a usar dados móveis. O ficheiro tem $size MB: descarregá-lo?';
  }

  @override
  String get updateDownload => 'Descarregar';

  @override
  String get updateInterruptedTitle => 'Transferência interrompida';

  @override
  String get updateInterruptedBody => 'Falta a ligação. A app fica como está.';

  @override
  String get updateCorruptTitle => 'Ficheiro danificado';

  @override
  String get updateCorruptBody =>
      'O ficheiro descarregado não corresponde ao da Release e foi eliminado.';

  @override
  String get updateSignatureTitle => 'Assinatura inválida';

  @override
  String get updateSignatureBody =>
      'O ficheiro descarregado não tem uma assinatura válida do FreeKmusic: não foi instalado e foi eliminado.';

  @override
  String get updateDifferentSignerTitle => 'Assinatura diferente';

  @override
  String get updateDifferentSignerBody =>
      'Esta cópia da app não vem da Release do GitHub (compilação de teste ou de depuração): o Android não a pode atualizar. Desinstala-a e instala a versão da Release.';

  @override
  String get updateInstallFailed => 'Não foi possível iniciar a instalação.';

  @override
  String get updatePermissionBody =>
      'Permite que o FreeKmusic instale apps: abre-se a definição do Android e depois voltas aqui.';

  @override
  String get updateInstalling => 'A instalar…';

  @override
  String get backupCreate => 'Criar cópia';

  @override
  String get backupCreateHint =>
      'Playlists, favoritos, letras e edições num zip. Sem música.';

  @override
  String get backupRestore => 'Restaurar de cópia';

  @override
  String get backupRestoreHint =>
      'Substituir esta biblioteca ou juntar os dados de outro dispositivo.';

  @override
  String get backupCreating => 'A criar a cópia…';

  @override
  String get backupSaved => 'Cópia guardada';

  @override
  String get backupFailed =>
      'Falha na cópia. Tente novamente ou verifique o espaço livre.';

  @override
  String get restoreTitle => 'Restaurar de cópia';

  @override
  String restoreInfo(String date, String version, int tracks, int playlists) {
    return 'De $date, app $version, $tracks faixas, $playlists playlists';
  }

  @override
  String get restoreReplace => 'Substituir tudo (mesmo dispositivo)';

  @override
  String get restoreMerge => 'Juntar a esta biblioteca';

  @override
  String get restoreMergeHint =>
      'Acrescenta favoritos, playlists, letras e edições às faixas que encontra. Não elimina nada.';

  @override
  String get restoreReplaceConfirmTitle => 'Substituir toda a biblioteca?';

  @override
  String get restoreReplaceConfirmBody =>
      'No próximo arranque, os dados desta app passam a ser os da cópia. Os atuais ficam numa cópia de segurança junto à base de dados.';

  @override
  String get restoreReplaceGo => 'Substituir';

  @override
  String get restoreNotBackup =>
      'Este ficheiro não é uma cópia do FreeKmusic que eu consiga ler.';

  @override
  String get restoreRestartNeeded =>
      'Pronto: fecha a app e abre-a de novo para concluir o restauro.';

  @override
  String restoreMergeDone(
    int recognized,
    int missing,
    int playlists,
    int favorites,
  ) {
    return 'Junção feita: $recognized faixas reconhecidas, $missing não encontradas, $playlists playlists criadas, $favorites favoritos adicionados.';
  }

  @override
  String restoreMergePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções adicionadas ao histórico',
      one: '1 reprodução adicionada ao histórico',
      zero: '0 reproduções adicionadas ao histórico',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeSmart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists inteligentes adicionadas',
      one: '1 playlist inteligente adicionada',
      zero: '0 playlists inteligentes adicionadas',
    );
    return '$_temp0';
  }

  @override
  String restoreMergePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts adicionados',
      one: '1 podcast adicionado',
      zero: '0 podcasts adicionados',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeUnlinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções não associadas',
      one: '1 reprodução não associada',
      zero: '0 reproduções não associadas',
    );
    return '$_temp0';
  }

  @override
  String restoreMergeThemesDropped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temas personalizados não adicionados: limite atingido',
      one: '1 tema personalizado não adicionado: limite atingido',
      zero: '0 temas personalizados não adicionados: limite atingido',
    );
    return '$_temp0';
  }

  @override
  String get restoreMergeDbUnreadable =>
      'A base de dados da cópia não pode ser lida: histórico, playlists inteligentes e podcasts não foram unidos.';

  @override
  String get restoreNotFound => 'Faixas não encontradas';

  @override
  String get restoreCopyList => 'Copiar lista';

  @override
  String get restoreFailed => 'Falha no restauro. Tente com outra cópia.';

  @override
  String get exportAllPlaylists => 'Exportar todas as playlists';

  @override
  String get shareErrIdentity =>
      'A identidade deste dispositivo mudou: remove-o dos de confiança e emparelha de novo.';

  @override
  String incomingTrustedTitle(String name) {
    return '$name (de confiança)';
  }

  @override
  String get pairAction => 'Emparelhar';

  @override
  String pairPinTitle(String name) {
    return 'Emparelhar com $name';
  }

  @override
  String pairPinHint(String name) {
    return 'Escreve o PIN de 6 dígitos mostrado em $name.';
  }

  @override
  String pairPinWrong(int count) {
    return 'PIN errado. Tentativas restantes: $count.';
  }

  @override
  String pairFingerprint(String fingerprint) {
    return 'Impressão digital: $fingerprint';
  }

  @override
  String get pairCompare =>
      'Confirma que a impressão digital é a mesma no outro ecrã.';

  @override
  String pairRequestTitle(String name) {
    return '$name quer emparelhar';
  }

  @override
  String get pairRequestBody =>
      'Escreve este PIN no outro dispositivo e toca em Confirmar.';

  @override
  String get pairConfirm => 'Confirmar';

  @override
  String pairDone(String name) {
    return 'Emparelhado com $name';
  }

  @override
  String get pairBlocked => 'Demasiadas tentativas erradas: tenta mais tarde.';

  @override
  String get pairRejected => 'Emparelhamento recusado.';

  @override
  String get pairExpired => 'O pedido expirou: tenta de novo.';

  @override
  String get pairFailed =>
      'Falha no emparelhamento. Verifique a ligação e tente novamente.';

  @override
  String get syncDevice => 'Sincronizar playlists';

  @override
  String get syncUnreachable => 'O dispositivo não está visível na rede local.';

  @override
  String get syncFailed => 'Falha na sincronização. Tente novamente.';

  @override
  String syncAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pedido enviado: $count faixas a caminho',
      one: 'Pedido enviado: 1 faixa a caminho',
      zero: 'Nenhuma das faixas está no outro dispositivo',
    );
    return '$_temp0';
  }

  @override
  String get translateLyrics => 'Traduzir';

  @override
  String get translateLyricsFrom => 'Idioma da letra';

  @override
  String get translateLyricsHint =>
      'Traduzido no telefone, nenhum texto é enviado pela rede.';

  @override
  String get translateRemove => 'Mostrar só o original';

  @override
  String translateDownloadTitle(String language) {
    return 'Baixar o modelo $language?';
  }

  @override
  String translateDownloadBody(int mb) {
    return 'Cerca de $mb MB por idioma, melhor com Wi-Fi. É baixado uma só vez e depois funciona também offline.';
  }

  @override
  String get translateDownload => 'Baixar';

  @override
  String translateDownloading(String language) {
    return 'Baixando o modelo $language…';
  }

  @override
  String get translateDownloadFailed =>
      'Modelo não baixado. Verifique a conexão e o espaço.';

  @override
  String get translateFailed =>
      'A tradução falhou. Verifique a ligação e tente novamente.';

  @override
  String get translateSameLanguage => 'A letra já está neste idioma.';

  @override
  String get translationModels => 'Modelos de tradução';

  @override
  String get scanCode => 'Ler código';

  @override
  String get scanTitle => 'Aponta ao código QR';

  @override
  String get scanNotCodecore => 'Este código não é do FreeKmusic.';

  @override
  String get scanCameraDenied =>
      'É preciso a permissão da câmara para ler o código.';

  @override
  String get scanOpenSettings => 'Abrir definições';

  @override
  String get ownFingerprint => 'Código de controlo deste dispositivo';

  @override
  String get ownFingerprintHint =>
      'Compara-a com a do outro ecrã ao emparelhar.';

  @override
  String get writeTagsToFiles =>
      'Guardar as alterações nos ficheiros de música';

  @override
  String get writeTagsToFilesHint =>
      'O título, artista, álbum, ano, género e faixa editados aqui são também gravados nos ficheiros MP3, FLAC, M4A e OGG. O original de cada ficheiro é guardado. Desligado por defeito.';

  @override
  String get writeTagsAfterDownload =>
      'Gravar as etiquetas nos ficheiros descarregados';

  @override
  String get writeTagsAfterDownloadHint =>
      'Apenas nos ficheiros que o FreeKmusic descarregou ou recebeu. O ISRC fica na aplicação.';

  @override
  String get writeTagsWarnTitle => 'Gravar as alterações nos ficheiros?';

  @override
  String get writeTagsWarnBody =>
      'Ao guardar uma alteração, as etiquetas são também reescritas no ficheiro de música (MP3, FLAC, M4A, OGG). Trabalha-se sobre uma cópia, verifica-se o resultado e o ficheiro só é substituído se tudo coincidir; antes, o original é guardado em «Cópias dos ficheiros antes da alteração» (as últimas 200 ou 2 GB). A capa, as letras e o ReplayGain não são tocados. Antes de ativar, convém fazer uma cópia de segurança da biblioteca (Definições, Cópia de segurança).';

  @override
  String get writeTagsEnable => 'Ativar';

  @override
  String get tagsAlsoInFile => 'Gravar também no ficheiro';

  @override
  String tagsNoWriteUnsupported(String format) {
    return 'Formato não editável ($format): só a biblioteca muda';
  }

  @override
  String get tagsNoWriteReadOnly =>
      'Ficheiro só de leitura: só a biblioteca muda';

  @override
  String get tagsNoWriteMissing =>
      'Ficheiro não encontrado: só a biblioteca muda';

  @override
  String tagsFileWriteFailed(int count, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros não foram alterados',
      one: '1 ficheiro não foi alterado',
      zero: '0 ficheiros não foram alterados',
    );
    return 'Guardado na biblioteca, mas $_temp0: $reason';
  }

  @override
  String get tagReasonUnsupported => 'formato não suportado';

  @override
  String get tagReasonNotFound => 'ficheiro não encontrado';

  @override
  String get tagReasonReadOnly => 'ficheiro só de leitura';

  @override
  String get tagReasonVerifyFailed =>
      'a verificação após a gravação falhou, o ficheiro ficou como estava';

  @override
  String get tagReasonWriteFailed =>
      'a gravação falhou, o ficheiro ficou como estava';

  @override
  String get tagReasonBackupFailed =>
      'não foi possível guardar o original, o ficheiro ficou como estava';

  @override
  String get tagReasonIoError => 'erro de disco ou de permissões';

  @override
  String get tagBackupsTitle => 'Cópias dos ficheiros antes da alteração';

  @override
  String tagBackupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cópias dos ficheiros antes da alteração ($count)',
      one: 'Cópias dos ficheiros antes da alteração (1)',
      zero: 'Cópias dos ficheiros antes da alteração',
    );
    return '$_temp0';
  }

  @override
  String get tagBackupsEmpty =>
      'Sem cópias: ainda nenhum ficheiro foi reescrito.';

  @override
  String get tagBackupRestore => 'Restaurar original';

  @override
  String tagBackupRestoreBody(String name) {
    return 'O ficheiro «$name» volta a ficar como estava antes da alteração. A biblioteca mantém as alterações feitas na app.';
  }

  @override
  String get tagBackupRestored => 'Original restaurado';

  @override
  String tagBackupRestoreFailed(String reason) {
    return 'Não foi possível restaurar: $reason';
  }

  @override
  String get tagBackupDelete => 'Eliminar cópia';

  @override
  String get tagBackupDeleteBody =>
      'Já não poderá devolver o ficheiro ao estado anterior à alteração.';

  @override
  String get tagBackupDeleted => 'Cópia eliminada';

  @override
  String get deleteFromDevice => 'Eliminar do dispositivo';

  @override
  String deleteTrackTitle(String title) {
    return 'Eliminar «$title»?';
  }

  @override
  String get deleteTrackBody =>
      'O ficheiro é eliminado do dispositivo e a faixa desaparece da biblioteca, das playlists, dos favoritos e do histórico. Não é possível anular.';

  @override
  String deleteTracksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count faixas?',
      one: 'Eliminar 1 faixa?',
      zero: 'Eliminar 0 faixas?',
    );
    return '$_temp0';
  }

  @override
  String get deleteTracksBody =>
      'Os ficheiros são eliminados do dispositivo e as faixas desaparecem da biblioteca, das playlists, dos favoritos e do histórico. Não é possível anular.';

  @override
  String get deleteConfirm => 'Eliminar';

  @override
  String get trackDeleted => 'Faixa eliminada';

  @override
  String trackDeleteFailed(String reason) {
    return 'Não foi possível eliminar o ficheiro: $reason';
  }

  @override
  String tracksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas eliminadas',
      one: '1 faixa eliminada',
      zero: '0 faixas eliminadas',
    );
    return '$_temp0';
  }

  @override
  String tracksDeletedSome(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas eliminadas',
      one: '1 faixa eliminada',
      zero: '0 faixas eliminadas',
    );
    return '$_temp0, $failed não eliminadas';
  }

  @override
  String get trackDeleteRefused => 'O Android não permitiu eliminar o ficheiro';

  @override
  String reviewRetryStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
      zero: '0 faixas',
    );
    return 'Pesquisa iniciada para $_temp0';
  }

  @override
  String reviewDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas da lista',
      one: '1 faixa removida da lista',
      zero: '0 faixas removidas da lista',
    );
    return '$_temp0';
  }

  @override
  String activitySecondOpinion(int done, int total) {
    return 'Segunda opinião: $done de $total';
  }

  @override
  String get secondOpinionLogTitle => 'Segunda opinião';

  @override
  String get secondOpinionLogEmpty => 'Nenhuma faixa verificada';

  @override
  String get secondOpinionConfirmed => 'Confirmado, nada a acrescentar';

  @override
  String secondOpinionConfirmedFields(String fields) {
    return 'Confirmado, acrescentado: $fields';
  }

  @override
  String get secondOpinionNotConfirmed => 'Não confirmado';

  @override
  String get secondOpinionNetwork => 'Rede indisponível, para tentar de novo';

  @override
  String get secondOpinionThrottled =>
      'O YouTube Music pediu para ir mais devagar';

  @override
  String get sourceYoutubeMusic => 'Origem: YouTube Music';

  @override
  String get curiositySourceDiscogs => 'Do álbum, via Discogs';

  @override
  String get navMemory => 'Armazenamento';

  @override
  String get memoryMusicLabel => 'Música';

  @override
  String get memoryOtherLabel => 'Outros';

  @override
  String get memoryFreeLabel => 'Livre';

  @override
  String memoryDeviceLine(String free, String total) {
    return '$free livres de $total';
  }

  @override
  String get memoryPlaylists => 'Playlists';

  @override
  String get memoryPlaylistsNote =>
      'Uma faixa em várias playlists conta em cada uma, por isso a soma pode ultrapassar o total.';

  @override
  String get memoryByFormat => 'Formatos';

  @override
  String get memoryByFolder => 'Pastas';

  @override
  String get memoryNoFolder => 'Fora das pastas';

  @override
  String get memoryHeaviest => 'Os mais pesados';

  @override
  String get memoryHeaviestTracks => 'Faixas';

  @override
  String get memoryHeaviestAlbums => 'Álbuns';

  @override
  String get memoryNeverPlayed => 'Nunca ouvidas';

  @override
  String get memoryNeverPlayedHint =>
      'Faixas que nunca foram reproduzidas. Selecione algumas para eliminá-las do dispositivo.';

  @override
  String get memoryNeverPlayedNone => 'Você ouviu toda a sua música';

  @override
  String get memoryAppData => 'Dados do app';

  @override
  String get memoryCovers => 'Capas';

  @override
  String get memoryDatabase => 'Biblioteca';

  @override
  String get memoryImageMemory => 'Imagens na memória';

  @override
  String get memoryJamCache => 'Cache do Jam';

  @override
  String get memorySearchCache => 'Cache de buscas';

  @override
  String get memoryCatalogCache => 'Catálogo online';

  @override
  String get memoryBlurCopies => 'Fundos desfocados';

  @override
  String get memoryTagBackups => 'Cópias dos ficheiros antes da alteração';

  @override
  String get memoryLog => 'Ficheiro de diagnóstico';

  @override
  String get memoryPodcasts => 'Episódios de podcast';

  @override
  String memoryCleared(String size) {
    return '$size liberados';
  }

  @override
  String memoryClearedJamKept(String size) {
    return '$size liberados. O cache do Jam está em uso e não foi tocado';
  }

  @override
  String get memoryClearFailed =>
      'Não foi possível esvaziar o cache. Tente novamente.';

  @override
  String get memoryOfMusic => 'de música';

  @override
  String get memoryShowAll => 'Mostrar tudo';

  @override
  String get memoryCache => 'Cache';

  @override
  String get memoryCacheHint => 'Imagens, buscas, Jam';

  @override
  String get memoryDatabaseHint => 'O banco de dados com faixas e reproduções';

  @override
  String get memoryTagBackupsHint => 'Antes de cada alteração nos arquivos';

  @override
  String get memoryTinyNote => 'Dados abaixo de 1 MB não são listados.';

  @override
  String get memoryTools => 'Ferramentas';

  @override
  String get memoryUnavailable => 'Indisponível';

  @override
  String ytmArtistWithAudience(String audience) {
    return 'Artista, $audience';
  }

  @override
  String ytmOffline(String date) {
    return 'Offline, dados de $date';
  }

  @override
  String get ytmArtistNotFound => 'Artista não encontrado';

  @override
  String get ytmPageUnreadable =>
      'Não é possível ler a página (o YouTube mudou algo)';

  @override
  String get ytmArtistUnreadable =>
      'Não é possível ler a página do artista (o YouTube mudou algo)';

  @override
  String ytmSearchSongsOf(String name) {
    return 'Buscar músicas de $name';
  }

  @override
  String get ytmInYourLibrary => 'Na sua biblioteca';

  @override
  String get ytmAbout => 'Sobre';

  @override
  String get ytmMore => 'Mais';

  @override
  String get ytmLess => 'Menos';

  @override
  String get ytmDownloadAlbum => 'Baixar álbum';

  @override
  String ytmDownloadAlbumTitle(String album) {
    return 'Baixar “$album”?';
  }

  @override
  String ytmAlbumConfirmBody(int tracks, String duration, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      tracks,
      locale: localeName,
      other: '$tracks faixas',
      one: '1 faixa',
      zero: '0 faixas',
    );
    return '$_temp0, $duration, cerca de $size';
  }

  @override
  String ytmAlbumConfirmOwned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas já estão na biblioteca e serão vinculadas',
      one: '1 faixa já está na biblioteca e será vinculada',
      zero: '0 faixas já estão na biblioteca e serão vinculadas',
    );
    return '$_temp0';
  }

  @override
  String ytmAlbumStarted(String name) {
    return 'Importação “$name” iniciada';
  }

  @override
  String get ytmShowImport => 'Mostrar';

  @override
  String get ytmOnYoutubeMusic => 'No YouTube Music';

  @override
  String get ytmArtistOnYoutubeMusic => 'Artista no YouTube Music';

  @override
  String get ytmSearchingArtist => 'Buscando no YouTube Music…';

  @override
  String get ytmPickArtist => 'Qual artista?';

  @override
  String get ytmArtistNone => 'Nenhum artista encontrado no YouTube Music';

  @override
  String get suggestedBadge => 'Sugerido';

  @override
  String suggestedSimilarTo(String seed) {
    return 'Sugerido: parecido com «$seed»';
  }

  @override
  String get suggestionDownloadStarted => 'Transferência iniciada';

  @override
  String suggestionAddWhenDownloaded(String name) {
    return 'A transferir e a adicionar a «$name»';
  }

  @override
  String get dislikesTitle => 'Faixas e artistas excluídos';

  @override
  String get dislikesHint =>
      'O que não queres entre as sugestões. As músicas só voltam se forem muito parecidas com o que ouves; os artistas, nunca.';

  @override
  String dislikesTracksTab(int count) {
    return 'Músicas $count';
  }

  @override
  String dislikesArtistsTab(int count) {
    return 'Artistas $count';
  }

  @override
  String get dislikesEmptyTracks => 'Nenhuma música excluída';

  @override
  String get dislikesEmptyArtists => 'Nenhum artista excluído';

  @override
  String get dislikesEmptyHint =>
      'Quando tocas em «Não gosto» numa sugestão, ela aparece aqui e podes removê-la.';

  @override
  String get dislikesRemove => 'Remover';

  @override
  String dislikesRemoveLabel(String name) {
    return 'Remover «$name» de Não gosto';
  }

  @override
  String dislikesRemoved(String name) {
    return '«$name» removido de Não gosto';
  }

  @override
  String get dislikesTileHint => 'Os que marcaste com «Não gosto»';

  @override
  String get suggestionDislike => 'Não gosto';

  @override
  String get suggestionDisliked => 'Não voltará a ser sugerido';

  @override
  String get removeFromQueueAction => 'Remover da fila';

  @override
  String get shuffleModeOff => 'Aleatório: desligado';

  @override
  String get shuffleModeOn => 'Aleatório: ligado';

  @override
  String get shuffleModePlus =>
      'Casuale+: ligado (prima longamente para definições)';

  @override
  String get shufflePlusTitle => 'Casuale+';

  @override
  String get shufflePlusNote =>
      'Ativa-se pelo botão aleatório (terceiro toque). Indisponível para álbuns em streaming, Jam e rádio';

  @override
  String shufflePlusEvery(int n) {
    return 'Uma sugestão a cada $n faixas';
  }

  @override
  String get shufflePlusData =>
      'Consumo estimado: cerca de 15 MB por hora com uma sugestão a cada 4 faixas.';

  @override
  String get shufflePlusActive => 'Ativo: as sugestões chegam enquanto ouve.';

  @override
  String get shufflePlusOff => 'Desligado: o aleatório fica normal.';

  @override
  String get shufflePlusBlockJam => 'Inativo durante uma Jam';

  @override
  String get shufflePlusBlockShort =>
      'Precisa de uma lista com pelo menos 5 faixas';

  @override
  String get shufflePlusBlockNoTool => 'yt-dlp indisponível';

  @override
  String get shufflePlusBlockMetered => 'Em pausa: dados móveis';

  @override
  String get shufflePlusBlockStopped =>
      'Desligado até reiniciar: demasiados erros de reprodução';

  @override
  String get shufflePlusBlockOnline =>
      'Indisponível para um álbum em streaming';

  @override
  String get shufflePlusBlockRadio => 'Indisponível com a rádio';

  @override
  String get shufflePlusNoticeRateLimited =>
      'O YouTube pede para abrandar: sugestões em pausa durante 15 minutos';

  @override
  String get shufflePlusNoticeTooManyErrors =>
      'Demasiados erros de reprodução: sugestões desligadas até reiniciar';

  @override
  String get suggestionsRecentTitle => 'Sugeridos recentemente';

  @override
  String get suggestionsRecentEmpty =>
      'Ainda não há sugestões. Aparecem aqui quando usas o Casuale+.';

  @override
  String get suggestionsClear => 'Esvaziar sugestões';

  @override
  String get suggestionsClearBody =>
      'Esquece as sugestões e os «Não gosto»: as músicas podem voltar.';

  @override
  String suggestionsRowNote(String seed, String outcome) {
    return 'parecido com «$seed», $outcome';
  }

  @override
  String get suggestionOutcomeQueued => 'Na fila';

  @override
  String get suggestionOutcomeSkipped => 'Ignorado';

  @override
  String get suggestionOutcomeHeard => 'Ouvido';

  @override
  String get suggestionOutcomeDownloaded => 'Transferido';

  @override
  String get suggestionOutcomeDisliked => 'Não gosto';

  @override
  String get memorySuggestions => 'Sugestões do Casuale+';

  @override
  String searchOnline(String query) {
    return 'Pesquisar «$query» online';
  }

  @override
  String get onlineBestResults => 'Melhores resultados';

  @override
  String onlineOthersChip(int count) {
    return 'Outros resultados ($count)';
  }

  @override
  String get onlineNoneSure => 'Nenhum resultado seguro';

  @override
  String get onlineInLibrary => 'Na sua biblioteca';

  @override
  String onlineShowAllCount(int count) {
    return 'Mostrar tudo ($count)';
  }

  @override
  String onlineArtistSongs(String artist) {
    return 'Músicas de $artist';
  }

  @override
  String get onlineFilterAll => 'Todas';

  @override
  String onlineFromSource(String source) {
    return 'De $source';
  }

  @override
  String get onlineAlsoVideo => 'também como vídeo';

  @override
  String get onlineListenVideo => 'Ouvir o vídeo';

  @override
  String onlineNoticeRateLimited(String source, String other) {
    return '$source pede uma pausa: resultados só de $other';
  }

  @override
  String onlineNoticeFailed(String source, String other) {
    return '$source não respondeu: resultados só de $other';
  }

  @override
  String get radioTitle => 'Rádio';

  @override
  String radioLibrarySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rádios guardadas',
      one: '1 rádio guardada',
      zero: 'Nenhuma rádio guardada',
    );
    return '$_temp0';
  }

  @override
  String get radioSearchHint => 'Procurar uma rádio';

  @override
  String radioOnlyCountry(String country) {
    return 'Só $country';
  }

  @override
  String get radioMine => 'Rádios guardadas';

  @override
  String get radioNearYou => 'Perto de mim';

  @override
  String get radioGenres => 'Géneros';

  @override
  String get radioTopListened => 'As mais ouvidas';

  @override
  String get radioChooseRegion => 'Escolher a região';

  @override
  String get radioRegionHint =>
      'As rádios próximas vêm do país e da região que escolher: a aplicação não usa a sua localização.';

  @override
  String radioCountryChip(String country) {
    return 'País: $country';
  }

  @override
  String get radioChooseCountry => 'Escolher o país';

  @override
  String radioOfflineList(String date) {
    return 'Sem ligação, lista de $date';
  }

  @override
  String get radioLoadFailed => 'Não foi possível carregar as rádios';

  @override
  String get radioNoResults => 'Nenhuma rádio encontrada';

  @override
  String get radioResults => 'Resultados';

  @override
  String get radioSave => 'Guardar rádio';

  @override
  String get radioUnsave => 'Remover das rádios guardadas';

  @override
  String get radioSavedDone => 'Rádio guardada';

  @override
  String get radioRemovedDone => 'Rádio removida';

  @override
  String get radioNotResponding => 'não responde';

  @override
  String get radioLive => 'Em direto';

  @override
  String get reasonRadioUnavailable => 'a rádio não responde';

  @override
  String radioDataPerHour(String mb) {
    return '≈ $mb MB por hora';
  }

  @override
  String get radioSite => 'Site da rádio';

  @override
  String get radioSiteCopied => 'Endereço do site copiado';

  @override
  String get radioSearchSong => 'Procurar esta faixa';

  @override
  String get radioRenameTitle => 'Nome da rádio';

  @override
  String get radioMobileNotice =>
      'A rádio usa cerca de 1 MB de dados por minuto.';

  @override
  String get radioAddAddress => 'Adicionar por endereço';

  @override
  String get radioAddName => 'Nome';

  @override
  String get radioAddUrl => 'Endereço do stream';

  @override
  String get radioAddTest => 'Testar 10 segundos';

  @override
  String get radioAddTesting => 'A testar… se ouvir, pode guardar.';

  @override
  String get radioLinkEmpty => 'Escreva o endereço do stream';

  @override
  String get radioLinkNotAnAddress =>
      'Não parece um endereço: escreva-o por inteiro, por exemplo https://…';

  @override
  String get radioLinkBadScheme =>
      'O endereço deve começar por http:// ou https://';

  @override
  String get radioLinkNoEntries =>
      'O ficheiro não contém nenhum endereço para reproduzir';

  @override
  String get radioLinkTooBig =>
      'O ficheiro é demasiado grande para ser uma lista de rádios';

  @override
  String get radioLinkFetchFailed =>
      'Não foi possível transferir o ficheiro. Verifique a ligação e tente novamente.';

  @override
  String get radioReorder => 'Arraste para reordenar';

  @override
  String get radioReorderFailed =>
      'Não foi possível guardar a nova ordem. Tente novamente.';

  @override
  String get memoryRadio => 'Rádio (listas de rádios)';

  @override
  String get radioGenrePop => 'Pop';

  @override
  String get radioGenreRock => 'Rock';

  @override
  String get radioGenreClassicRock => 'Rock clássico';

  @override
  String get radioGenreJazz => 'Jazz';

  @override
  String get radioGenreBlues => 'Blues';

  @override
  String get radioGenreClassical => 'Clássica';

  @override
  String get radioGenreDance => 'Dance';

  @override
  String get radioGenreElectronic => 'Eletrônica';

  @override
  String get radioGenreHouse => 'House';

  @override
  String get radioGenreHipHop => 'Hip hop';

  @override
  String get radioGenreLoFi => 'Lo-fi';

  @override
  String get radioGenreChillout => 'Chillout';

  @override
  String get radioGenreSixties => 'Anos 60';

  @override
  String get radioGenreSeventies => 'Anos 70';

  @override
  String get radioGenreEighties => 'Anos 80';

  @override
  String get radioGenreNineties => 'Anos 90';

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
  String get radioGenreNews => 'Notícias';

  @override
  String get radioGenreTalk => 'Conversa';

  @override
  String get radioGenreSports => 'Desporto';

  @override
  String get newReleasesTitle => 'Novidades';

  @override
  String get releasesTopArtists => 'Seguir automaticamente os mais ouvidos';

  @override
  String get releasesTopArtistsHint =>
      'Os 15 artistas mais ouvidos nos últimos 90 dias, procurados no YouTube Music.';

  @override
  String get releasesNotify => 'Notificações de novidades';

  @override
  String get releasesNotifyHint =>
      'No máximo uma por dia, no Android e no computador.';

  @override
  String get releasesTopCardTitle =>
      'Quer saber quando os seus artistas mais ouvidos lançam músicas novas?';

  @override
  String get releasesTopCardYes => 'Ativar';

  @override
  String get releasesTopCardNo => 'Não, obrigado';

  @override
  String get releasesCheckNow => 'Verificar agora';

  @override
  String releasesLastCheck(String when) {
    return 'Última verificação: $when';
  }

  @override
  String get releasesNeverChecked => 'Nunca verificado';

  @override
  String releasesPaused(String time) {
    return 'O YouTube pede uma pausa: tento de novo às $time';
  }

  @override
  String get releasesChecking => 'Verificando…';

  @override
  String get releasesCheckNone => 'Sem novidades';

  @override
  String releasesCheckFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novidades',
      one: '1 novidade',
      zero: '0 novidades',
    );
    return '$_temp0';
  }

  @override
  String get releasesCantCheck =>
      'Não é possível verificar agora: sem rede ou sem artistas seguidos.';

  @override
  String get releasesChanged =>
      'O YouTube Music mudou de formato: tento de novo na próxima ronda.';

  @override
  String get releasesEmpty =>
      'Sem novidades nos últimos 90 dias. Abra a página de um artista e toque em «Seguir».';

  @override
  String get releasesAllArtists => 'Todos';

  @override
  String get releasesFollowedLibrary => 'Artistas seguidos';

  @override
  String get followedEmpty =>
      'Ainda não segue nenhum artista. Abra a página de um artista e toque em «Seguir».';

  @override
  String get followAction => 'Seguir';

  @override
  String get followingAction => 'A seguir';

  @override
  String followStopTitle(String name) {
    return 'Deixar de seguir $name?';
  }

  @override
  String get followStopBody => 'As novidades deixarão de ser avisadas.';

  @override
  String get followStop => 'Deixar de seguir';

  @override
  String followedNow(String name) {
    return 'Agora segue $name';
  }

  @override
  String get followMute => 'Silenciar notificações';

  @override
  String get followUnmute => 'Reativar notificações';

  @override
  String get followedTopListened => 'Mais ouvido';

  @override
  String get followedToConfirm => 'A confirmar';

  @override
  String get followedNotFound => 'Não encontrado';

  @override
  String get followedRetry => 'Tentar de novo';

  @override
  String get releaseAlbumPlain => 'Álbum';

  @override
  String get releaseSinglePlain => 'Single';

  @override
  String releaseVariants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'e mais $count versões',
      one: 'e mais 1 versão',
      zero: 'e mais 0 versões',
    );
    return '$_temp0';
  }

  @override
  String get activityReleases => 'Verificando novidades';

  @override
  String releaseNotifyOne(String title, String artist) {
    return 'Novidade: $title de $artist';
  }

  @override
  String releaseNotifyMany1(int count, String a) {
    return '$count novidades: $a';
  }

  @override
  String releaseNotifyMany2(int count, String a, String b) {
    return '$count novidades: $a e $b';
  }

  @override
  String releaseNotifyManyMore(int count, String a, String b, int others) {
    return '$count novidades: $a, $b e mais $others';
  }

  @override
  String get releaseNotifyShow => 'Mostrar';

  @override
  String get reportIssue => 'Comunicar um problema';

  @override
  String get reportIssueHint => 'Abre o GitHub com o texto já preenchido';

  @override
  String get reportKindBug => 'Defeito';

  @override
  String get reportKindIdea => 'Ideia';

  @override
  String get reportTitleLabel => 'Título';

  @override
  String get reportDescLabel => 'Descrição';

  @override
  String reportDescHelper(int n) {
    return 'O que aconteceu e como reproduzir (pelo menos $n caracteres)';
  }

  @override
  String get reportAttach => 'Anexar informações técnicas';

  @override
  String get reportAttachPreview => 'Será enviado exatamente isto:';

  @override
  String get reportOpen => 'Abrir no GitHub';

  @override
  String get reportCopy => 'Copiar texto';

  @override
  String get reportCopied => 'Texto copiado';

  @override
  String get reportGithubNote =>
      'É preciso uma conta do GitHub; sem ela, copie o texto e envie como preferir.';

  @override
  String get reportOpenFailed =>
      'Não foi possível abrir o navegador: o texto foi copiado';

  @override
  String get reportSend => 'Enviar';

  @override
  String get reportSending => 'A enviar';

  @override
  String get reportSent => 'Relatório enviado, obrigado. Encontra-o aqui:';

  @override
  String get reportOpenSent => 'Abrir o relatório';

  @override
  String get reportSendFailed =>
      'Falha no envio. Copie o texto, ou abra-o no GitHub.';

  @override
  String get reportLogShortened =>
      'O diagnóstico foi encurtado para caber nos limites de envio.';

  @override
  String get reportSendRateLimited =>
      'Demasiados envios recentes: tenta de novo daqui a uma hora ou copia o texto.';

  @override
  String get reportSendUnsure =>
      'Sem resposta: o relatório pode já ter chegado. Confirma no GitHub antes de tentar de novo, ou copia o texto.';

  @override
  String get reportAnonNote =>
      'Envio anónimo: cria de imediato uma issue pública no GitHub; o serviço intermediário vê o seu endereço IP (o GitHub não), sem conta necessária.';

  @override
  String reportWhyDisabled(int n) {
    return 'Para enviar, escreva um título e uma descrição de pelo menos $n caracteres.';
  }

  @override
  String reportWhyDisabledCopy(int n) {
    return 'Para copiar, escreva um título e uma descrição de pelo menos $n caracteres.';
  }

  @override
  String get reportNoLog =>
      'Sem avisos nem erros recentes no Ficheiro de diagnóstico';

  @override
  String get iconAskTitle => 'Mudar também o ícone do app?';

  @override
  String get iconProblems =>
      'O ícone muda quando você sai do app. Possíveis problemas:\n• o launcher pode levar alguns segundos para atualizá-lo, ou mostrar por um instante dois ícones ou nenhum;\n• em alguns launchers o ícone da tela inicial é removido ou movido e precisa ser recolocado à mão (os widgets ficam);\n• atalhos da tela inicial criados com o ícone antigo podem parar de funcionar;\n• o app pode sumir por um instante dos apps recentes;\n• raramente o Android fecha o app e a música para.\nNo computador o ícone não muda.';

  @override
  String get iconChange => 'Mudar o ícone';

  @override
  String get iconKeep => 'Deixar como está';

  @override
  String get iconDontAsk => 'Não perguntar de novo';

  @override
  String get iconFollowTitle => 'O ícone da app muda de cor';

  @override
  String get iconFollowSubtitle =>
      'O ícone acompanha o tema e a cor quando você sai do app';

  @override
  String get exportifySyncTitle => 'Sincronizar do Spotify';

  @override
  String exportifySyncChanges(int added, int removed) {
    return '+$added novas, −$removed removidas';
  }

  @override
  String get exportifySyncNew => 'Nova playlist';

  @override
  String get exportifySyncChoose => 'A escolher';

  @override
  String get exportifySyncNoChanges => 'Sem alterações';

  @override
  String exportifySyncSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos ignorados: não são playlists legíveis',
      one: '1 arquivo ignorado: não é uma playlist legível',
      zero: '0 arquivos ignorados: não são playlists legíveis',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncGo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sincronizar $n playlists',
      one: 'Sincronizar 1 playlist',
      zero: 'Sincronizar 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncDone(int n) {
    return '$n playlists sincronizando: acompanhe em Atividade';
  }

  @override
  String get exportifySyncEmpty => 'Nenhuma playlist no ZIP';

  @override
  String get exportifySyncPickTitle => 'Escolher a playlist';

  @override
  String get csvImportOpenExportify => 'Abrir exportify.net';

  @override
  String get csvImportOpenFailed => 'Não foi possível abrir o navegador';

  @override
  String get exportifySyncFailed =>
      'Falha na sincronização. Verifique o ZIP e tente novamente.';

  @override
  String get exportifySyncEntryFailed => 'Não foi possível ler esta playlist';

  @override
  String get exportifySyncLoadFailed =>
      'Não foi possível ler as playlists do ZIP';

  @override
  String get deezerMeta => 'Capas e números de faixa do Deezer';

  @override
  String get deezerMetaHint =>
      'Só dados (capas, números de faixa), nunca música';

  @override
  String get deezerMetaNote =>
      'Uso privado e não comercial. Os termos do Deezer proíbem promover o download não autorizado, e o FreeKmusic baixa do YouTube: o risco é seu.';

  @override
  String get acoustId => 'Reconhecer as faixas pelo som';

  @override
  String get acoustIdHint =>
      'Só a impressão digital da faixa é enviada, nunca o áudio';

  @override
  String get settingsSpinCover => 'Capa giratória';

  @override
  String get settingsSpinCoverHint => 'No leitor, como um disco';

  @override
  String get themeLowContrastWarning =>
      'Algumas cores de texto ficam difíceis de ler sobre o fundo (abaixo de 4,5:1). O tema fica como está.';

  @override
  String get streamCacheTitle => 'Espaço para streaming';

  @override
  String streamCacheUsage(String used, String limit) {
    return '$used de $limit';
  }

  @override
  String get streamCacheClear => 'Esvaziar';

  @override
  String get streamCacheCleared => 'Cache de streaming esvaziado';

  @override
  String get playerLoading => 'A carregar…';

  @override
  String get karaokeVideoLabel => 'Vídeo de karaoke';

  @override
  String get karaokeVideoLoading => 'A carregar o vídeo…';

  @override
  String get karaokeVideoFailed => 'Vídeo indisponível: só toca a base.';

  @override
  String get addedToLibrary => 'Adicionada à biblioteca';

  @override
  String get promoteNoSpace => 'Espaço insuficiente para transferir a faixa';

  @override
  String get promoteFailed =>
      'Não foi possível mover a faixa. Tente novamente.';

  @override
  String get creditsDetails => 'Autores e produtores das faixas';

  @override
  String get creditsDetailsHint => 'Autores, produtores e detalhes das faixas';

  @override
  String get creditsDetailsNote => 'Usa também uma API não oficial do Deezer';

  @override
  String get creditRoleVocals => 'Voz';

  @override
  String get creditRoleBackingVocals => 'Vocais de apoio';

  @override
  String get creditRoleGuitar => 'Guitarra';

  @override
  String get creditRoleBassGuitar => 'Baixo';

  @override
  String get creditRoleDrums => 'Bateria';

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
  String get creditRoleArranger => 'Arranjador';

  @override
  String get creditRoleProducer => 'Produtor';

  @override
  String get creditRoleAdditionalProducer => 'Produtor adicional';

  @override
  String get creditRoleMix => 'Mixagem';

  @override
  String get creditRoleMastering => 'Masterização';

  @override
  String get creditRoleRecording => 'Gravação';

  @override
  String get creditRoleEngineer => 'Engenheiro de som';

  @override
  String get creditRoleProgramming => 'Programação';

  @override
  String get creditRoleDrumProgrammer => 'Programação de bateria';

  @override
  String get creditRoleMusicPublisher => 'Editora musical';

  @override
  String get creditsGroupPerformers => 'Intérpretes e instrumentos';

  @override
  String get creditsGroupWriters => 'Autores';

  @override
  String get creditsGroupProduction => 'Produção e técnicos';

  @override
  String get creditsGroupOther => 'Outros';

  @override
  String get creditsTitle => 'Créditos e detalhes';

  @override
  String get creditsShowAll => 'Mostrar tudo';

  @override
  String get creditsRefresh => 'Atualizar';

  @override
  String get creditsAppearsAs => 'Aparece como';

  @override
  String get creditsInCredits => 'Nos créditos';

  @override
  String get creditsRefreshFailed => 'Falha na atualização';

  @override
  String get creditsBpm => 'BPM';

  @override
  String get creditsLabel => 'Gravadora';

  @override
  String get creditsDigitalRelease => 'Lançamento digital';

  @override
  String get creditsPhysicalRelease => 'Lançamento físico';

  @override
  String get creditsKindSingle => 'Single';

  @override
  String get creditsKindEp => 'EP';

  @override
  String get creditsRank => 'Posição nas paradas';

  @override
  String get creditsAlbumFans => 'Fãs do álbum';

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
      'Procura curiosidades na Wikipédia para as faixas novas';

  @override
  String memoryEnrichment(String size) {
    return 'Enriquecimento: $size';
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
  String get activityPodcastRefresh => 'A atualizar os podcasts';

  @override
  String get activityRadio => 'A verificar as rádios guardadas';

  @override
  String activityEnrichBackground(int done, int total) {
    return 'A completar o enriquecimento: $done de $total';
  }

  @override
  String get enrichRoundTitle => 'Ronda de enriquecimento';

  @override
  String get enrichRoundUpdated => 'Atualizados';

  @override
  String get enrichRoundNone => 'Sem resultado';

  @override
  String get enrichRoundGone => 'Nenhuma música para mostrar';

  @override
  String get enrichPartMeta => 'Dados da música';

  @override
  String get enrichPartLyrics => 'Letra';

  @override
  String get enrichPartSynced => 'Letra sincronizada';

  @override
  String get enrichPartCurio => 'Curiosidades';

  @override
  String get enrichPartCredits => 'Créditos';

  @override
  String get coverChange => 'Alterar capa';

  @override
  String get coverRestoreOriginal => 'Restaurar capa original';

  @override
  String get artistImageRestore => 'Restaurar imagem automática';

  @override
  String get coverSourceDevice => 'Do dispositivo';

  @override
  String get coverSourceLibrary => 'Da biblioteca';

  @override
  String get coverSourceOnline => 'Online';

  @override
  String coverSizePx(int w, int h) {
    return '$w × $h';
  }

  @override
  String get speakerPermTitle => 'Permissão de Bluetooth';

  @override
  String get speakerPermBody =>
      'Para reconhecer a tua coluna, o FreeKmusic precisa de ver que dispositivos Bluetooth estão ligados. Não lê mais nada.';

  @override
  String get speakerPermAllow => 'Permitir';

  @override
  String get speakerNotNow => 'Agora não';

  @override
  String speakerAskTitle(String name) {
    return '$name é uma coluna?';
  }

  @override
  String get speakerAskBody =>
      'Se for, ao ligar o FreeKmusic abre sozinho uma Jam a que os outros se podem juntar.';

  @override
  String get speakerYes => 'Sim';

  @override
  String get speakerNo => 'Não';

  @override
  String get speakerJamSection => 'Jam na coluna';

  @override
  String get speakerJamHint =>
      'Quando uma coluna Bluetooth se liga, o FreeKmusic abre sozinho uma Jam a que os outros se podem juntar.';

  @override
  String get speakerNoDevices => 'Ainda não há dispositivos marcados';

  @override
  String get speakerIsSpeaker => 'Coluna';

  @override
  String get speakerNotSpeaker => 'Não é uma coluna';

  @override
  String get speakerPermDenied => 'Permissão de Bluetooth recusada';

  @override
  String get speakerPermRetry => 'Toca para pedir de novo';

  @override
  String speakerChange(String name) {
    return 'Alterar $name';
  }

  @override
  String jamInviteBanner(String name) {
    return 'Entrar na Jam de $name';
  }

  @override
  String get jamInviteDismiss => 'Ocultar';

  @override
  String get speakerAwayNotice => 'Liga uma coluna';

  @override
  String get jamFull => 'A Jam está cheia';

  @override
  String get jamAddFailed => 'Não adicionado à Jam';

  @override
  String get jamNotFoundOnline =>
      'Não encontrado online, não pode ser adicionado';

  @override
  String get jamLeft => 'Saiu da Jam';

  @override
  String get speakerContinueOnPhone => 'Continuar no telemóvel';

  @override
  String get speakerContinueOnPhoneLabel =>
      'Continuar no telemóvel: a Jam toca no altifalante deste telemóvel, sem a coluna';

  @override
  String get speakerOfferTitle => 'Tocar a Jam na tua coluna?';

  @override
  String get speakerOfferBody =>
      'A tua coluna está ligada e a Jam está parada. Se quiseres, a música continua a partir daqui.';

  @override
  String get jamRemoteTitle => 'Jam pela internet';

  @override
  String get jamRemoteHint =>
      'Os servidores da Jam pela internet, por ordem de preferência.';

  @override
  String get jamBrokerAdd => 'Adicionar servidor';

  @override
  String get jamBrokerHost => 'Endereço';

  @override
  String get jamBrokerPort => 'Porta';

  @override
  String get jamBrokerTls => 'Ligação protegida';

  @override
  String get jamBrokerNoTls =>
      'Sem ligação protegida, qualquer pessoa na rede pode ler o que passa pelo servidor. Usa só se souberes o que fazes.';

  @override
  String get jamBrokerInvalid => 'Endereço ou porta inválidos';

  @override
  String get jamBrokerTest => 'Testar ligação';

  @override
  String jamBrokerTestOk(String broker) {
    return '$broker: ligação bem-sucedida';
  }

  @override
  String jamBrokerTestFail(String broker) {
    return '$broker: não consigo ligar (rede, certificado ou servidor inacessível)';
  }

  @override
  String get jamBrokerRestore => 'Repor';

  @override
  String get jamBrokerMoveUp => 'Subir';

  @override
  String get jamBrokerRemove => 'Remover';

  @override
  String get jamBlock => 'Bloquear';

  @override
  String get jamSuspendTitle => 'Suspender por quanto tempo?';

  @override
  String get jamUntilJamEnds => 'Até ao fim da Jam';

  @override
  String get jamBlockedTitle => 'Dispositivos bloqueados';

  @override
  String get jamSuspendedTitle => 'Suspensos';

  @override
  String get jamUnblock => 'Desbloquear';

  @override
  String jamSuspendedUntil(String time) {
    return 'Até às $time';
  }

  @override
  String get jamTooSoon => 'Espera um momento antes de tentar de novo';

  @override
  String enrichInterrupted(int updated, int notFound) {
    return 'Enriquecimento interrompido por um erro: $updated atualizadas, $notFound não encontradas';
  }

  @override
  String enrichLibraryDue(int count, int minutes) {
    return '$count faixas por completar, cerca de $minutes minutos';
  }

  @override
  String get enrichLibraryComplete => 'Biblioteca completa';

  @override
  String get enrichLibraryStop => 'Interromper';

  @override
  String get activityEnrichWaiting => 'A completar: em espera';

  @override
  String logRecogSources(String list) {
    return 'Reconhecidas: $list';
  }

  @override
  String get recogSrcTags => 'tags';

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
    return 'Sugestão: $identity';
  }

  @override
  String get recogAccept => 'Aceitar';

  @override
  String get recogDiscard => 'Descartar';

  @override
  String recogAcceptSem(String identity) {
    return 'Aceitar a sugestão $identity';
  }

  @override
  String recogDiscardSem(String identity) {
    return 'Descartar a sugestão $identity';
  }

  @override
  String get recogCover => 'Cover';

  @override
  String recogCoverOf(String identity) {
    return 'Cover de $identity';
  }

  @override
  String recogToConfirm(int count) {
    return 'Por confirmar ($count)';
  }

  @override
  String get recogNoProposals => 'Tudo confirmado';

  @override
  String recogFromTo(String from, String to) {
    return 'De $from para $to';
  }

  @override
  String get logRevert => 'Restaurar';

  @override
  String get recogActionFailed => 'A ação falhou. Tente novamente.';

  @override
  String get logRevertFailed =>
      'Não foi possível restaurar esta correção. Tente novamente.';

  @override
  String get jamInviteNearby => 'Convidar quem está por perto';

  @override
  String get jamInviteHint => 'Quem ler o QR ou digitar o código entra na Jam.';

  @override
  String get jamBridgeConnecting => 'Conectando…';

  @override
  String get jamBridgeRetrying => 'Conexão interrompida, tentando de novo…';

  @override
  String get jamBridgeUnreachable => 'Servidor inacessível';

  @override
  String jamCodeExpiresIn(int seconds) {
    return 'Expira em $seconds s';
  }

  @override
  String get jamEnterCode => 'Entrar com um código';

  @override
  String get jamCodeLabel => 'Código';

  @override
  String get jamScanQr => 'Ler o QR';

  @override
  String get jamJoinAction => 'Entrar';

  @override
  String get jamCodeInvalid => 'Código inválido';

  @override
  String get jamCodeExpired => 'Código expirado, peça um novo';

  @override
  String get jamHostNoAnswer => 'O anfitrião não respondeu';

  @override
  String get jamCustomBroker =>
      'Esta Jam usa um servidor personalizado: leia o QR';

  @override
  String get jamLinkReconnecting => 'Conexão perdida, tentando de novo…';

  @override
  String get jamLinkUnreachable =>
      'Servidor inacessível: verifica a rede ou sai da Jam';

  @override
  String get jamHostSilent => 'Anfitrião inacessível, tentando de novo…';

  @override
  String get jamMemberUnreachable => 'inacessível';

  @override
  String get jamRemoteActive => 'Jam remota ativa';

  @override
  String get jamRemoteEnd => 'Encerrar';

  @override
  String get jamDeclinedHost => 'O anfitrião recusou o pedido';

  @override
  String get jamBusyHost => 'O anfitrião já tem uma Jam em curso';

  @override
  String get jamWaitingHost => 'À espera de que o anfitrião aceite…';

  @override
  String get jamFriendsTitle => 'Amigos da Jam';

  @override
  String get jamFriendsEmpty =>
      'Ainda sem amigos. Após a primeira entrada aceite, os dois dispositivos guardam-se mutuamente.';

  @override
  String get jamFriendRemove => 'Remover';

  @override
  String jamFriendRemoveTitle(String name) {
    return 'Remover $name?';
  }

  @override
  String get jamFriendRemoveBody =>
      'Deixam de se reconhecer sem perguntar. Este dispositivo muda a sua chave de anúncio.';

  @override
  String get jamAutoAcceptFriends => 'Aceitar amigos sem perguntar';

  @override
  String get jamAutoAcceptFriendsHint =>
      'Se o telemóvel de um amigo for roubado, quem o tiver pode entrar na tua Jam estando perto.';

  @override
  String get jamFriendBadge => 'Amigo';

  @override
  String get jamNearbyJoin => 'Entrar numa Jam por perto';

  @override
  String get jamBleTitle => 'Procurar Jams por perto';

  @override
  String get jamBleBody12 =>
      'O Android pede a permissão «Dispositivos por perto» para procurar e anunciar Jams por Bluetooth. A app não lê onde estás.';

  @override
  String get jamBleBody11 =>
      'É preciso a permissão de localização: o Android exige-a para procurar por Bluetooth; a app não lê onde estás.';

  @override
  String get jamBleAllow => 'Permitir';

  @override
  String get jamBleNotNow => 'Agora não';

  @override
  String get jamBleLocationOff =>
      'Liga a localização do Android: é precisa para procurar Jams por Bluetooth. Entretanto podes usar o código ou o QR.';

  @override
  String get jamNearbyScanTitle => 'Procurar Jams por perto';

  @override
  String get jamNearbyScanHint => 'Por Bluetooth, só com a app aberta';

  @override
  String get streamCardsUnavailable => 'Indisponível';

  @override
  String get streamCardsUnavailableBody =>
      'A letra, as curiosidades e os créditos desta faixa não chegaram. Pode ser da rede ou da fonte.';

  @override
  String get closeKeyboard => 'Fechar teclado';

  @override
  String get loadingContent => 'Carregando…';

  @override
  String shufflePlusChoosing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Casuale+ está escolhendo $count faixas…',
      one: 'Casuale+ está escolhendo 1 faixa…',
      zero: 'Casuale+ está escolhendo 0 faixas…',
    );
    return '$_temp0';
  }

  @override
  String statsBarValue(String when, String time) {
    return '$when, $time';
  }

  @override
  String get homeRadioLive => 'Ao vivo';

  @override
  String get closeSearch => 'Fechar a pesquisa';

  @override
  String get librarySearchHint => 'Pesquisar na biblioteca';

  @override
  String get genreMixTag => 'Sugerida';

  @override
  String get genreMixOffJam => 'Sugestões desativadas: Jam em curso';

  @override
  String get genreMixOffMetered => 'Sugestões desativadas: dados móveis';

  @override
  String get genreMixOffOffline => 'Sugestões desativadas: sem rede';

  @override
  String get genreMixOffNoTool =>
      'Sugestões desativadas: ferramenta online ausente';

  @override
  String get genreMixOffRateLimited => 'Sugestões em pausa: demasiados pedidos';

  @override
  String get playerEmptyTitle => 'Nada a tocar';

  @override
  String get playerEmptyHint => 'Escolhe por onde continuar.';

  @override
  String get playerEmptyNoQueue => 'Escolhe uma faixa para começar';

  @override
  String playerLastQueue(String name) {
    return 'Última fila: $name';
  }

  @override
  String get playerResumeLastQueue => 'Retomar a última fila';

  @override
  String playerResumeLastQueueSub(String name, String tracks) {
    return '$name, $tracks';
  }

  @override
  String get playerShufflePlusLibrary => 'Casuale+ da biblioteca';

  @override
  String get playerShufflePlusLibrarySub =>
      'A tua biblioteca aleatória, com sugestões';

  @override
  String get playerRecentlyAdded => 'Adicionadas há pouco';

  @override
  String get recogTitle => 'Por confirmar';

  @override
  String recogSuggested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correções sugeridas. Revê-as uma a uma ou aceita todas.',
      one: '1 correção sugerida',
      zero: '0 correções sugeridas. Revê-as uma a uma ou aceita todas.',
    );
    return '$_temp0';
  }

  @override
  String recogAcceptAllCount(int count) {
    return 'Aceitar todas ($count)';
  }

  @override
  String recogAcceptedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correções aceites',
      one: '1 correção aceite',
      zero: '0 correções aceites',
    );
    return '$_temp0. Os ficheiros são atualizados em segundo plano.';
  }

  @override
  String get recogNoProposalsHint => 'Já não há nada para verificar.';

  @override
  String logDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
      zero: '0 entradas',
    );
    return '$_temp0';
  }

  @override
  String get logRetention =>
      'O registo guarda os últimos 30 dias. As audições não estão aqui: estão no Histórico.';

  @override
  String get logPickEntry => 'Escolha uma entrada para ver os detalhes.';

  @override
  String get logClearMenu => 'Esvaziar o Registo';

  @override
  String get logPauseAll => 'Pausar tudo';

  @override
  String get logCancelAll => 'Cancelar tudo';

  @override
  String get logImportsActionFailed =>
      'A operação falhou em algumas importações (detalhes no Ficheiro de diagnóstico)';

  @override
  String get logCancelAllTitle => 'Cancelar todas as importações?';

  @override
  String get logCancelAllBody =>
      'As importações em curso param para sempre. As faixas já descarregadas ficam.';

  @override
  String get logCancelAllConfirm => 'Cancelar tudo';

  @override
  String get logClearTitle => 'Esvaziar o Registo?';

  @override
  String get logClearConfirm => 'Esvaziar';

  @override
  String get logPendingSub =>
      'Propostas da aplicação: a rever, não estão no Registo';

  @override
  String get logHowTitle => 'Como resolver';

  @override
  String get logTechTitle => 'Detalhe técnico';

  @override
  String get logOpenSongs => 'Ver as músicas';

  @override
  String logHowSettings(String settings, String page) {
    return 'Abra $settings e depois «$page».';
  }

  @override
  String logHowUpdate(String button) {
    return 'Toque em «$button» junto ao yt-dlp.';
  }

  @override
  String get logHowWait => 'Aguarde alguns minutos.';

  @override
  String get logHowOnline => 'Verifique se está online.';

  @override
  String get logDlDone => 'Música transferida';

  @override
  String get logDlFailed => 'Transferência falhada';

  @override
  String logDlGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas transferidas',
      one: '1 música transferida',
      zero: '0 músicas transferidas',
    );
    return '$_temp0';
  }

  @override
  String get logDlGroupShow => 'Mostrar as músicas';

  @override
  String get logDlGroupHide => 'Ocultar as músicas';

  @override
  String get logTransferDone => 'Músicas enviadas';

  @override
  String get logTransferFailed => 'Envio falhado';

  @override
  String get logScanDone => 'Biblioteca atualizada';

  @override
  String get logScanDoneSub => 'Todas as pastas verificadas.';

  @override
  String get logScanStopped => 'Análise parada';

  @override
  String get logScanFailed => 'Análise falhada';

  @override
  String get logStoppedSub => 'Parou antes do fim.';

  @override
  String get logFailedSub => 'Parou devido a um erro.';

  @override
  String get logEnrichDone => 'Enriquecimento concluído';

  @override
  String get logEnrichInterrupted => 'Enriquecimento interrompido';

  @override
  String get logEnrichInterruptedSub =>
      'Parou devido a um erro; o trabalho feito está guardado.';

  @override
  String get logBgDone => 'Letras e capas adicionadas';

  @override
  String get logBgDoneSub => 'Conclusão em segundo plano.';

  @override
  String get logBgStopped => 'Conclusão parada';

  @override
  String get logBgStoppedSub => 'Nenhuma fonte responde neste momento.';

  @override
  String get logBgFailed => 'Conclusão falhada';

  @override
  String get logBgFailedSub => 'Um erro parou-a.';

  @override
  String get logSecondOpinion => 'Segunda opinião do YouTube Music';

  @override
  String get logSecondOpinionSub => 'As músicas incertas foram verificadas.';

  @override
  String get logSecondOpinionFailed => 'Segunda opinião interrompida';

  @override
  String get logCleanup => 'Duplicados procurados';

  @override
  String get logCleanupSub => 'As músicas da biblioteca foram comparadas.';

  @override
  String get logGenres => 'Géneros das músicas relidos';

  @override
  String get logGenresSub =>
      'As etiquetas das músicas foram lidas para encontrar todos os géneros.';

  @override
  String get logCountries => 'Países dos artistas procurados';

  @override
  String get logCountriesSub =>
      'Foi procurado o país de origem dos artistas da biblioteca.';

  @override
  String get logReleases => 'Novidades verificadas';

  @override
  String get logReleasesSub =>
      'Procurados os novos lançamentos dos artistas que segue.';

  @override
  String get logPodcasts => 'Podcasts atualizados';

  @override
  String get logRadio => 'Rádios verificadas';

  @override
  String get logTaskFailed => 'Tarefa falhada';

  @override
  String logImportDone(String name) {
    return 'Lista «$name» importada';
  }

  @override
  String logImportReady(String name) {
    return 'Lista «$name» pronta';
  }

  @override
  String get logImportFailed => 'Importação falhada';

  @override
  String get logImportRate => 'Importação abrandada pelo YouTube';

  @override
  String get logImportPaused => 'Importação em pausa';

  @override
  String get logWhyToolMissing =>
      'Falta o componente para transferir do YouTube.';

  @override
  String get logWhyToolOld =>
      'O componente para transferir do YouTube é demasiado antigo.';

  @override
  String get logWhyNetwork => 'Rede indisponível.';

  @override
  String get logWhyRate => 'O YouTube pediu para abrandar.';

  @override
  String get logWhyFailing =>
      'Demasiados erros seguidos: foi colocada em pausa.';

  @override
  String get logCorrectionTitle => 'Título e artista corrigidos';

  @override
  String logChipSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
      zero: '0 músicas',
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
      zero: '0 artistas',
    );
    return '$_temp0';
  }

  @override
  String logChipSongsOf(int done, int total) {
    return '$done de $total músicas';
  }

  @override
  String logChipUpdated(int count) {
    return '$count atualizadas';
  }

  @override
  String logChipNotFound(int count) {
    return '$count não encontradas';
  }

  @override
  String logChipNoResult(int count) {
    return '$count sem resultado';
  }

  @override
  String get logFileTitle => 'Correção guardada, ficheiro não atualizado';

  @override
  String get logHowFileMissing =>
      'Verifique se a música ainda está na sua pasta.';

  @override
  String get logHowFileReadOnly =>
      'Remova o modo só de leitura do ficheiro ou da sua pasta e corrija a música novamente.';

  @override
  String get logHowFileRetry =>
      'Verifique se há espaço no disco e se o ficheiro não está em uso e corrija a música novamente.';

  @override
  String get logClearBody =>
      'Elimina todas as entradas e remove da lista as transferências concluídas. Depois já não poderá repor as correções. As suas músicas ficam onde estão.';

  @override
  String logHowResume(String button) {
    return 'Toque em «$button» na importação em pausa, na lista de atividades.';
  }

  @override
  String get logEnrichStopped => 'Enriquecimento parado';

  @override
  String logCorrectionSem(String from, String to) {
    return 'De $from para $to';
  }

  @override
  String get smartAll => 'Todas as condições';

  @override
  String get smartAny => 'Pelo menos uma';

  @override
  String get smartAllNote => 'As faixas têm de cumprir todos os filtros.';

  @override
  String get smartAnyNote => 'Basta cumprir um filtro.';

  @override
  String get smartAddFilter => 'Adicionar filtro';

  @override
  String get smartGroupMusic => 'Música';

  @override
  String get smartGroupListening => 'Audição';

  @override
  String get smartGroupFile => 'Ficheiro';

  @override
  String get smartFieldAlbumArtist => 'Artista do álbum';

  @override
  String get smartFieldCountry => 'Nacionalidade';

  @override
  String get smartFieldPlays => 'Reproduções';

  @override
  String get smartFieldLastPlayed => 'Última reprodução';

  @override
  String get smartFieldAdded => 'Adicionado';

  @override
  String get smartFieldBitrate => 'Taxa de bits';

  @override
  String get smartFieldFolder => 'Pasta';

  @override
  String get smartFlagLyrics => 'Com letra';

  @override
  String get smartEnrichedOnly => 'Só para faixas enriquecidas';

  @override
  String get smartInclude => 'Incluir';

  @override
  String get smartExclude => 'Excluir';

  @override
  String get smartPickValues => 'Escolher valores';

  @override
  String get smartAddValue => 'Adicionar';

  @override
  String get smartValueHint => 'Escreva um valor';

  @override
  String get smartDone => 'Concluído';

  @override
  String get smartIncomplete =>
      'Incompleto: conclua-o ou remova-o para guardar.';

  @override
  String get smartRemoveFilter => 'Remover filtro';

  @override
  String smartRemoveValue(String value) {
    return 'Remover $value';
  }

  @override
  String get smartFrom => 'De';

  @override
  String get smartTo => 'Até';

  @override
  String get smartMoreThan => 'Mais de';

  @override
  String get smartLessThan => 'Menos de';

  @override
  String get smartEqualTo => 'Igual a';

  @override
  String get smartAgeRecent => 'Nos últimos';

  @override
  String get smartAgeOlder => 'Há mais de';

  @override
  String get smartDays => 'dias';

  @override
  String get smartMinutes => 'minutos';

  @override
  String get smartContains => 'Contém';

  @override
  String get smartAdvancedNote => 'O texto da regra, só de leitura.';

  @override
  String get smartNotVisual =>
      'Esta regra é demasiado elaborada para o editor de filtros. Fica como está: vê-la em Avançadas e, se a guardar sem mexer, não muda.';

  @override
  String get smartNoFilters => 'Adicione um filtro para começar.';

  @override
  String get smartLimitShort => 'Máximo';

  @override
  String get smartIs => 'É';

  @override
  String get smartRestart => 'Recomeçar com filtros';

  @override
  String get smartRestarted => 'Regra eliminada';

  @override
  String get smartCountError => 'Contagem indisponível. Verifique as regras.';

  @override
  String artistMergedNote(int count) {
    return '$count perfis unidos';
  }

  @override
  String get artistSplit => 'Separar perfis';

  @override
  String get artistMergeWith => 'Unir com…';

  @override
  String artistSameWarn(String name) {
    return 'Parece o mesmo artista de outro perfil ($name).';
  }

  @override
  String get artistMergeYes => 'Unir';

  @override
  String get artistNotSame => 'São diferentes';

  @override
  String get artistMerged => 'Perfis unidos.';

  @override
  String get artistSplitDone => 'Perfis separados.';

  @override
  String get artistNotSameDone =>
      'Certo, não vou perguntar de novo para estes dois perfis.';

  @override
  String get artistMergePick => 'Com qual perfil?';

  @override
  String get mergedSheetTitle => 'Perfis unidos';

  @override
  String get artistMainProfile => 'Principal';

  @override
  String artistOtherProfileOf(String name) {
    return 'Outro perfil de $name';
  }

  @override
  String get artistSeparate => 'Separar';

  @override
  String get artistSeparated => 'Perfil separado.';

  @override
  String get settingsMergedArtists => 'Artistas unidos';

  @override
  String get settingsMergedArtistsHint =>
      'Veja os perfis unidos e separe-os, ou remova as marcas de «diferentes».';

  @override
  String get mergedArtistsEmpty => 'Nenhum artista unido.';

  @override
  String get mergedArtistsEmptyHelp =>
      'Quando une dois perfis do mesmo artista, eles aparecem aqui.';

  @override
  String get mergedArtistsSplitAll => 'Separar tudo';

  @override
  String get notSameTitle => 'Marcados como diferentes';

  @override
  String get notSameRemove => 'Remover';

  @override
  String get podcastSearchLens => 'Pesquisar podcasts';

  @override
  String get podcastSubscribedLabel => 'A seguir';

  @override
  String get podcastOriginApple => 'Apple Podcasts';

  @override
  String get podcastChartError =>
      'A tabela não responde. Acontece, não é culpa tua.';

  @override
  String get podcastNoFeed => 'A Apple não tem feed para este podcast.';

  @override
  String get podcastGenreArts => 'Artes';

  @override
  String get podcastGenreBusiness => 'Negócios';

  @override
  String get podcastGenreComedy => 'Comédia';

  @override
  String get podcastGenreEducation => 'Educação';

  @override
  String get podcastGenreKids => 'Crianças e família';

  @override
  String get podcastGenreHealth => 'Saúde e fitness';

  @override
  String get podcastGenreTvFilm => 'TV e cinema';

  @override
  String get podcastGenreMusic => 'Música';

  @override
  String get podcastGenreNews => 'Notícias';

  @override
  String get podcastGenreReligion => 'Religião e espiritualidade';

  @override
  String get podcastGenreScience => 'Ciência';

  @override
  String get podcastGenreSports => 'Desporto';

  @override
  String get podcastGenreTechnology => 'Tecnologia';

  @override
  String get podcastGenreSociety => 'Sociedade e cultura';

  @override
  String get podcastGenreGovernment => 'Governo';

  @override
  String get podcastGenreHistory => 'História';

  @override
  String get podcastGenreTrueCrime => 'True crime';

  @override
  String podcastSubscribeTo(String name) {
    return 'Seguir $name';
  }

  @override
  String get searchSimilarLooking => 'A procurar músicas semelhantes…';

  @override
  String searchSimilarQueued(String title) {
    return 'Fila: «$title» e músicas semelhantes';
  }

  @override
  String searchSimilarNone(String title) {
    return 'Sem músicas semelhantes: a tocar só «$title»';
  }

  @override
  String get searchSeeQueue => 'Ver fila';

  @override
  String queueSimilarTo(String title) {
    return 'Semelhantes a «$title»';
  }

  @override
  String get queueSimilarTag => 'rádio do YouTube Music';

  @override
  String queueSimilarCount(int total, int owned) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total músicas',
      one: '1 música',
      zero: '0 músicas',
    );
    return '$_temp0, $owned já na biblioteca';
  }

  @override
  String get queueSimilarSearching => 'A procurar músicas semelhantes…';

  @override
  String get dislikeSheetTitle => 'Não gostas da música ou do artista?';

  @override
  String get dislikeSheetTrack => 'Só esta música';

  @override
  String dislikeSheetTrackHint(String title) {
    return '«$title» não volta, a menos que seja muito parecida com o que ouves.';
  }

  @override
  String dislikeSheetArtist(String artist) {
    return 'Tudo de $artist';
  }

  @override
  String dislikeSheetArtistHint(String artist) {
    return 'Nenhuma música de $artist voltará a ser sugerida.';
  }

  @override
  String dislikeArtistDone(String artist) {
    return '$artist não voltará a ser sugerido';
  }

  @override
  String get artistBlockedLabel => 'Artista bloqueado';

  @override
  String dislikesBlockedOn(String date) {
    return 'Excluído em $date';
  }

  @override
  String get podcastFollow => 'Seguir';

  @override
  String get podcastFollowing => 'A seguir';

  @override
  String podcastFollowLabel(String name) {
    return 'Seguir $name';
  }

  @override
  String podcastUnfollowLabel(String name) {
    return 'Deixar de seguir $name';
  }

  @override
  String get podcastPreviewNote =>
      'Pré-visualização: ainda não o segue. Os episódios ouvem-se em streaming.';

  @override
  String get podcastPreviewFollowed =>
      'Agora está nos seus podcasts. O ponto de retoma continua guardado.';

  @override
  String get podcastFollowedMsg => 'Adicionado aos seus podcasts';

  @override
  String get podcastUnfollowedMsg =>
      'Já não o segue. Os episódios continuam disponíveis';

  @override
  String podcastPlayStream(String title) {
    return 'Reproduzir em streaming: $title';
  }

  @override
  String get podcastStreamUnavailable =>
      'Este podcast ainda não pode ser ouvido em streaming.';

  @override
  String get podcastUnfollowTitle => 'Deixar de seguir?';

  @override
  String podcastUnfollowBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Tem $count episódios transferidos. Quer mantê-los ou eliminá-los?',
      one: 'Tem 1 episódio transferido. Quer manter ou eliminar?',
      zero: 'Tem 0 episódios transferidos. Quer mantê-los ou eliminá-los?',
    );
    return '$_temp0';
  }

  @override
  String get podcastKeepDownloads => 'Manter';

  @override
  String get podcastDeleteDownloads => 'Eliminar';

  @override
  String get lyricsWrite => 'Escrever';

  @override
  String get lyricsEdit => 'Editar letra';

  @override
  String get lyricsDelete => 'Eliminar letra';

  @override
  String get lyricsSyncSwitch => 'Letra sincronizada';

  @override
  String get lyricsEditorTitle => 'Letra da faixa';

  @override
  String get lyricsEditorLabel => 'Cole ou escreva aqui';

  @override
  String get lyricsEditorHint =>
      'Escreva ou cole a letra, uma linha por verso.';

  @override
  String get lyricsEditorInfo =>
      'Se as linhas começam com um tempo, como [01:23.45], o texto é reconhecido como sincronizado e acompanha a faixa. Caso contrário, fica como texto simples. Guardá-lo aqui impede que a pesquisa automática o substitua.';

  @override
  String get lyricsEditorSaveA11y => 'Guardar a letra';

  @override
  String get lyricsDetectNone => 'Ainda nada para guardar';

  @override
  String lyricsDetectSynced(int count) {
    return 'Reconhecida como sincronizada: $count linhas com tempo';
  }

  @override
  String get lyricsDetectPlain => 'Texto simples, sem tempos';

  @override
  String get lyricsEmptyWarn => 'Escreva algo antes de guardar';

  @override
  String get lyricsSavedSynced => 'Letra guardada, sincronizada';

  @override
  String get lyricsSavedPlain => 'Letra guardada, texto simples';

  @override
  String get lyricsDeleted => 'Letra eliminada';

  @override
  String get lyricsSyncedKept =>
      'A versão sincronizada fica guardada: volte a ativá-la no menu.';

  @override
  String memoryOpenFolderLabel(String name, String path) {
    return 'Abrir a pasta $name no gestor de ficheiros. $path';
  }

  @override
  String get memoryOpenFolderFailed =>
      'Não consigo abrir a pasta: caminho copiado';

  @override
  String get lyricsSyncStateOn => 'ativado';

  @override
  String get lyricsSyncStateOff => 'desativado';

  @override
  String get lyricsDeleteFailed => 'Não foi possível eliminar a letra';

  @override
  String get lyricsSaveFailed => 'Não foi possível guardar a letra';

  @override
  String get daylistSlot0 => 'Manhã cedo';

  @override
  String get daylistSlot1 => 'Fim da manhã';

  @override
  String get daylistSlot2 => 'Início da tarde';

  @override
  String get daylistSlot3 => 'Fim da tarde';

  @override
  String get daylistSlot4 => 'Noite';

  @override
  String get daylistSlot5 => 'Fim da noite';

  @override
  String get daylistSlot6 => 'Madrugada';

  @override
  String get daylistSlot7 => 'Alta madrugada';

  @override
  String get daylistTitle => 'Daylist';

  @override
  String get daylistNow => 'Daylist, agora';

  @override
  String daylistCardLabel(num count, Object name, Object time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
      zero: '0 faixas',
    );
    return 'Daylist: $name. $_temp0. Atualiza às $time';
  }

  @override
  String get daylistPlay => 'Reproduzir a daylist';

  @override
  String daylistUpdates(Object slot, Object time) {
    return 'Atualiza às $time com «$slot»';
  }

  @override
  String daylistShortNote(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Só $count faixas: a biblioteca tem poucas para esta parte do dia.',
      one: 'Só 1 faixa: a biblioteca tem poucas para esta parte do dia.',
      zero: 'Só 0 faixas: a biblioteca tem poucas para esta parte do dia.',
    );
    return '$_temp0';
  }

  @override
  String daylistSuggestedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sugestões',
      one: '1 sugestão',
      zero: '0 sugestões',
    );
    return '$_temp0 do YouTube Music';
  }

  @override
  String get daylistSettingsOpen => 'Definições da daylist';

  @override
  String get settingsPageDaylist => 'Daylist';

  @override
  String get daylistIntro =>
      'Uma playlist de 50 faixas que muda em cada parte do dia. Toca numa parte para escolher géneros.';

  @override
  String daylistSummaryPage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes ativas',
      one: '1 parte ativa',
      zero: '0 partes ativas',
    );
    return '$_temp0';
  }

  @override
  String daylistSlotSummary(Object genres, Object percent) {
    return '$genres, parte $percent%';
  }

  @override
  String get daylistSlotOff => 'Desligada';

  @override
  String get daylistTooFewWarn => 'Menos de 15 faixas: a daylist não é criada';

  @override
  String daylistSlotRowLabel(Object name, Object summary, Object time) {
    return '$name, $time, $summary';
  }

  @override
  String daylistSwitchOn(Object name) {
    return '$name, ativa';
  }

  @override
  String daylistSwitchOff(Object name) {
    return '$name, desligada';
  }

  @override
  String get daylistResetAll => 'Repor os valores de origem';

  @override
  String get daylistResetTitle => 'Repor tudo?';

  @override
  String get daylistResetBody =>
      'Horários, géneros, filtros e quotas de todas as partes voltam aos valores de origem. As daylists já criadas ficam até à próxima mudança.';

  @override
  String get daylistResetGo => 'Repor';

  @override
  String get daylistSlotSwitch => 'Daylist nesta parte';

  @override
  String daylistRegenAt(Object time) {
    return 'Regenera às $time';
  }

  @override
  String get daylistNoCard => 'Sem cartão no Início';

  @override
  String get daylistStartsAt => 'Começa às';

  @override
  String daylistEndsAt(Object time) {
    return 'Termina às $time';
  }

  @override
  String get daylistEarlier => 'Uma hora mais cedo';

  @override
  String get daylistLater => 'Uma hora mais tarde';

  @override
  String get daylistPrefer => 'Géneros';

  @override
  String get daylistAvoid => 'Géneros a evitar';

  @override
  String get daylistAdd => 'Adicionar';

  @override
  String get daylistAddPrefer => 'Adicionar um género preferido';

  @override
  String get daylistAddAvoid => 'Adicionar um género a evitar';

  @override
  String daylistAddNamed(Object genre) {
    return 'Adicionar $genre';
  }

  @override
  String daylistRemovePrefer(Object genre) {
    return '$genre, preferido, toca para remover';
  }

  @override
  String daylistRemoveAvoid(Object genre) {
    return '$genre, evitado, toca para remover';
  }

  @override
  String get daylistShare => 'Quota de sugestões online';

  @override
  String get daylistShareFrom => 'Sugeridas pelo YouTube Music';

  @override
  String daylistShareSplit(Object own, Object suggested) {
    return '$own minhas + $suggested sugeridas';
  }

  @override
  String get daylistResetSlot => 'Repor esta parte nos valores de origem';

  @override
  String get romanization => 'Transliteração';

  @override
  String get romanizationEdit => 'Editar transliteração';

  @override
  String get romanizationDelete => 'Eliminar transliteração';

  @override
  String get romanizationDeleted => 'Transliteração eliminada';

  @override
  String get romanizationDeleteFailed =>
      'Não foi possível eliminar a transliteração';

  @override
  String get romanizationSaveFailed =>
      'Não foi possível guardar a transliteração';

  @override
  String get romanizationEditorTitle => 'Transliteração da letra';

  @override
  String get romanizationEditorLabel => 'Uma linha por cada linha da letra';

  @override
  String get romanizationEditorHint =>
      'Escreva a transliteração, uma linha por cada linha da letra.';

  @override
  String get romanizationEditorInfo =>
      'As linhas seguem a ordem da letra; deixe vazia uma linha sem transliteração. O que escrever aqui tem prioridade sobre a encontrada.';

  @override
  String get romanizationEmptyWarn => 'Nada para guardar';

  @override
  String get romanizationSaveA11y => 'Guardar a transliteração';

  @override
  String get romanizationSaved => 'Transliteração guardada';

  @override
  String get romanizationUnavailable =>
      'Transliteração não disponível para esta letra';

  @override
  String get romanizationDownloading => 'A transferir o dicionário chinês…';

  @override
  String get chineseDictionary => 'Dicionário chinês';

  @override
  String get chineseDictionaryDownload => 'Transferir';

  @override
  String get aboutCedictBody =>
      'CC-CEDICT, o dicionário chinês da MDBG usado para a transliteração. Licença CC BY-SA 4.0: https://creativecommons.org/licenses/by-sa/4.0/ Fonte: https://www.mdbg.net/chinese/dictionary?page=cedict';

  @override
  String get editorDiscardBody => 'As alterações não foram guardadas.';

  @override
  String get queueUpNext => 'A seguir na fila';

  @override
  String get downloadedNoPlaylist => 'Transferidas sem playlist';

  @override
  String get downloadedNoPlaylistEmpty =>
      'Todas as faixas transferidas já estão numa playlist';

  @override
  String get pauseOnZeroVolume => 'Pausar quando o volume está em zero';

  @override
  String get extMatching => 'a associar';

  @override
  String get extFindByHand => 'Procurar à mão';

  @override
  String get extNotFoundLabel => 'não encontrado, procurar à mão';

  @override
  String get extDownloadAll => 'Descarregar tudo';

  @override
  String get extNotPublic => 'Esta playlist não é pública ou não existe';

  @override
  String get extUnreadable => 'Não consigo ler esta playlist (a página mudou)';

  @override
  String get extExportifyFull => 'Importar a playlist completa com o Exportify';

  @override
  String extTruncated(int count) {
    return 'A mostrar as primeiras $count músicas.';
  }

  @override
  String get pauseOnZeroVolumeHelp =>
      'Ao subir o volume de novo a música continua, só se esta função a pausou.';

  @override
  String queueBlockPosition(int n, int total) {
    return 'Posição $n de $total';
  }

  @override
  String get queueReorderHandle => 'Arraste para reordenar';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
      zero: '0 resultados',
    );
    return '$_temp0';
  }

  @override
  String extSavedAs(String name) {
    return 'Guardada como «$name»';
  }

  @override
  String get extSaveNothing => 'Nenhuma música pronta para guardar';

  @override
  String get shareLinkInvalid => 'Este link de partilha não é válido';

  @override
  String get shareImportBusy => 'Já existe uma importação em curso';

  @override
  String get shareImportNeedsYoutube =>
      'Para ouvir é preciso a versão completa do FreeKmusic.';

  @override
  String get shareImportOffline =>
      'É necessária ligação para importar as músicas';

  @override
  String get shareImportNetwork => 'Verifica a ligação e tenta de novo';

  @override
  String shareImportSearching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
      zero: '0 músicas',
    );
    return 'A procurar $_temp0…';
  }

  @override
  String extSavedPartial(String name, int found, int total) {
    return 'Guardada como «$name»: $found de $total';
  }

  @override
  String get extRefresh => 'Atualizar';

  @override
  String shazamAdded(String title) {
    return 'Adicionada a Da Shazam: $title';
  }

  @override
  String shazamDuplicate(String title) {
    return 'Já está em Da Shazam: $title';
  }

  @override
  String shazamNotFound(String title) {
    return 'Não encontrada no YouTube Music: $title';
  }

  @override
  String get shazamOffline =>
      'Sem conexão: a música do Shazam não foi adicionada.';

  @override
  String get ytErrInternal =>
      'Erro interno da app (não do YouTube): reinicie a app e tente novamente';

  @override
  String get activityYtDlp => 'A transferir o yt-dlp';

  @override
  String get ytDlpMissingBanner =>
      'Falta o yt-dlp: é preciso para pesquisar e transferir online';

  @override
  String get csvImportNoPortal =>
      'O seletor de ficheiros não responde: instale xdg-desktop-portal-gtk (ou xdg-desktop-portal-kde) e reinicie a sessão';

  @override
  String get logPlayFailed => 'Reprodução falhou';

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
  String get chartGenreDance => 'Dance e Eletrónica';

  @override
  String get chartGenreRnb => 'R&B e Soul';

  @override
  String get chartGenreLatin => 'Latina e Reggaeton';

  @override
  String get chartGenreItalian => 'Italiana';

  @override
  String get chartGenreIndie => 'Indie e Alternativo';

  @override
  String get chartGenreJazz => 'Jazz';

  @override
  String get chartGenreClassical => 'Clássica';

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
    return 'Tabela do Deezer, atualizada $when';
  }

  @override
  String chartSourceApple(String country, String when) {
    return 'Tabela do Apple Music, $country, atualizada $when';
  }

  @override
  String get chartGridTitle => 'Top 20 por género';

  @override
  String get chartCountryTitle => 'País das tabelas';

  @override
  String get chartCountryAuto => 'Automático (região do dispositivo)';

  @override
  String get storageWhere => 'Onde guardas a música';

  @override
  String get storageModeDevice => 'No dispositivo';

  @override
  String get storageModeStream => 'Em streaming';

  @override
  String get downloadFolder => 'Onde guardar os downloads';

  @override
  String get downloadFolderDefault => 'A pasta Música (predefinida)';

  @override
  String get downloadFolderReset => 'Voltar à pasta predefinida';

  @override
  String get downloadMemory => 'Memória dos downloads';

  @override
  String get downloadMemoryInternal => 'Memória interna';

  @override
  String downloadMemorySd(String name) {
    return 'Cartão SD ($name)';
  }

  @override
  String downloadMemorySdMissing(String name) {
    return 'Cartão SD não inserido ($name)';
  }

  @override
  String get downloadMemoryRestart =>
      'A alteração aplica-se no próximo arranque.';

  @override
  String get downloadMemorySdLegacy =>
      'Nesta versão do Android os ficheiros do cartão SD ficam na pasta da app e desaparecem se a desinstalar.';

  @override
  String get onboardingStorageSdHint =>
      'Guardar downloads e cache no cartão SD.';

  @override
  String get onboardingStorageTitle => 'Onde guardas a música?';

  @override
  String get onboardingStorageBody =>
      'Podes manter as músicas como ficheiros no dispositivo ou guardá-las e ouvi-las em streaming. Mudas quando quiseres nas definições.';

  @override
  String onboardingStorageFree(String size) {
    return 'Espaço livre: $size';
  }

  @override
  String get onboardingStorageDeviceHint =>
      '«Adicionar» descarrega o ficheiro: fica no dispositivo e toca sem rede.';

  @override
  String get onboardingStorageStreamHint =>
      '«Adicionar» guarda a música na biblioteca sem ficheiro: ouve-se em streaming e ocupa pouco espaço.';

  @override
  String queueOfflineBanner(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de $total faixas disponíveis',
      one: '1 de $total faixas disponível',
      zero: '0 de $total faixas disponíveis',
    );
    return 'Sem rede: $_temp0';
  }

  @override
  String get addToLibrary => 'Adicionar à biblioteca';

  @override
  String get ytDownloadOnDevice => 'Transferir para o dispositivo';

  @override
  String get libraryFilterLabel => 'Filtro da biblioteca';

  @override
  String get libraryAddFailed =>
      'Não foi possível adicionar a música à biblioteca';

  @override
  String libraryAddedSomeFailed(int added, int failed) {
    return '$added adicionadas à biblioteca, $failed com falha';
  }

  @override
  String libraryAddedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas adicionadas à biblioteca',
      one: '1 música adicionada à biblioteca',
      zero: '0 músicas adicionadas à biblioteca',
    );
    return '$_temp0';
  }

  @override
  String libraryAddedSkipped(int added, int skipped) {
    return '$added adicionadas à biblioteca, $skipped já existentes ou em curso';
  }

  @override
  String get noStreamedTracks =>
      'Nenhuma faixa em streaming. Use «Adicionar à biblioteca» numa faixa online.';

  @override
  String get autoBackup => 'Backup automático';

  @override
  String get autoBackupHint =>
      'Uma vez por semana guarda um backup na pasta que escolheres, mantendo os últimos 3.';

  @override
  String get autoBackupFolder => 'Pasta do backup';

  @override
  String get autoBackupNever => 'nunca';

  @override
  String autoBackupSummary(String folder, String last) {
    return '$folder, último: $last';
  }

  @override
  String get logBackup => 'Backup automático';

  @override
  String get logBackupSub => 'Guardado na pasta escolhida.';

  @override
  String get autoBackupHintAndroid =>
      'Os backups vão para Documentos/FreeKmusic: copia-os para outro lado para os manter seguros.';

  @override
  String get logBackupFailed => 'Backup automático falhou';

  @override
  String get qualityDownload => 'Qualidade dos downloads';

  @override
  String get qualityStream => 'Qualidade do streaming';

  @override
  String get qualityHigh => 'Alta';

  @override
  String get qualityMedium => 'Média (~128 kbps)';

  @override
  String get qualityLow => 'Baixa (~64 kbps)';

  @override
  String get freeSpaceTitle => 'Liberar espaço';

  @override
  String get freeSpaceIntro =>
      'Estas músicas passam a streaming: o arquivo é eliminado, ficam favoritos, playlists e reproduções.';

  @override
  String get freeSpaceStale => 'Não ouvidas há 90 dias';

  @override
  String get freeSpaceOthers => 'Outros downloads';

  @override
  String freeSpaceAll(int n, String size) {
    return 'Todos os downloads ($n) $size';
  }

  @override
  String freeSpaceButton(String size) {
    return 'Liberar $size';
  }

  @override
  String get freeSpaceEmpty => 'Nenhum download para liberar.';

  @override
  String get freeSpaceBusy =>
      'Há uma varredura em andamento: tente de novo quando terminar.';

  @override
  String get freeSpaceConfirmTitle => 'Liberar o espaço?';

  @override
  String freeSpaceConfirmBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas passam a streaming e os arquivos são eliminados.',
      one: '1 música passa a streaming e o arquivo é eliminado.',
      zero: '0 músicas passam a streaming e os arquivos são eliminados.',
    );
    return '$_temp0';
  }

  @override
  String freeSpaceDone(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas liberadas',
      one: '1 música liberada',
      zero: '0 músicas liberadas',
    );
    return '$_temp0, $size';
  }

  @override
  String freeSpaceFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas não foram liberadas: os arquivos continuam lá.',
      one: '1 música não foi liberada: o arquivo continua lá.',
      zero: '0 músicas não foram liberadas: os arquivos continuam lá.',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineQueued(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas em download',
      one: '1 música em download',
      zero: '0 músicas em download',
    );
    return '$_temp0';
  }

  @override
  String get keepOfflineAlready => 'Já está tudo offline';

  @override
  String logVanishedReplaced(String name) {
    return 'Música substituída: $name';
  }

  @override
  String logVanishedGone(String name) {
    return 'Música não está mais disponível: $name';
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
  String get karaokeBypassed => 'Desligado em episódios e rádio';

  @override
  String get karaokeHighQualityNote =>
      'Separando no telefone, cerca de 1–2 minutos.';

  @override
  String get karaokeHighQualityModel => 'Baixando o modelo';

  @override
  String get karaokeHighQualitySeparating => 'Separando no telefone';

  @override
  String get karaokeHighQualityWaiting => 'Aguardando o download da faixa';

  @override
  String get karaokeHighQualityFailed =>
      'Separação falhou: continua o original.';

  @override
  String get showKaraoke => 'Mostrar o karaokê';

  @override
  String get showKaraokeHint => 'O botão do microfone no leitor';

  @override
  String karaokeCostModel(int mb) {
    return 'Baixa $mb MB na primeira vez';
  }

  @override
  String get karaokeCostTrack => 'A faixa precisa ser baixada por inteiro';

  @override
  String get karaokeStart => 'Iniciar';

  @override
  String get karaokeRetry => 'Tentar de novo';

  @override
  String get grantPermission => 'Conceder';

  @override
  String get audioPermissionBanner =>
      'Sem a permissão para ler áudio, o FreeKmusic não vê a sua música.';

  @override
  String playbackErrorsInRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas não podem ser reproduzidas',
      one: '1 música não pode ser reproduzida',
      zero: '0 músicas não podem ser reproduzidas',
    );
    return '$_temp0';
  }

  @override
  String get karaokeIdleReminder =>
      'Karaoke ligado há 20 minutos sem ser usado';

  @override
  String get karaokeTurnOff => 'Desligar';

  @override
  String get instrumentalTrack => 'Faixa instrumental';

  @override
  String get backupContents =>
      'O backup contém: biblioteca, capas, playlists (também inteligentes) e favoritos, reproduções, letras, rádios, podcasts, artistas seguidos, definições e temas. A música não está incluída.';

  @override
  String get backupExportPlaylists => 'Exportar playlists';

  @override
  String get backupExportPlaylistsHint =>
      'Um ficheiro por playlist, para usar noutro lado.';

  @override
  String get backupImportPlaylists => 'Importar playlists';

  @override
  String get backupImportPlaylistsHint => 'De um ficheiro de playlist (CSV).';

  @override
  String get restoreRestarting =>
      'Pronto: a app reinicia para concluir o restauro.';

  @override
  String get restoreSearchOnline => 'Pesquisar online';

  @override
  String get restoreListCopied => 'Lista copiada para a área de transferência';

  @override
  String get deselectAll => 'Desmarcar tudo';

  @override
  String get downloadBarDone => 'Transferido';

  @override
  String downloadBarProgress(int percent) {
    return 'A transferir… $percent%';
  }

  @override
  String get csvImportDownloadToo => 'Transferir também os ficheiros';

  @override
  String get csvImportDownloadTooHint =>
      'Normalmente as músicas são guardadas para streaming, sem ficheiro. Ligado, também são transferidas para o dispositivo.';

  @override
  String get onboardingFoldersDownloadsNote =>
      'As músicas que transferir vão para a pasta FreeKmusic, dentro da pasta que escolher aqui.';

  @override
  String get albumMissingTitle => 'Mais músicas do álbum';

  @override
  String incomingStreams(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas em streaming',
      one: '1 música em streaming',
      zero: '0 músicas em streaming',
    );
    return '$_temp0';
  }

  @override
  String keepOfflineMeteredAsk(int n, int mb) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n faixas',
      one: '1 faixa',
      zero: '0 faixas',
    );
    return 'Estás a usar dados móveis. $_temp0, cerca de $mb MB: descarregar?';
  }

  @override
  String get modelsTitle => 'Traduções e dicionários descarregados';

  @override
  String modelsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instalados, $size',
      one: '1 instalado, $size',
      zero: 'Nenhum instalado',
    );
    return '$_temp0';
  }

  @override
  String modelsUsed(String size) {
    return 'Espaço ocupado: $size';
  }

  @override
  String modelsInstalledSize(String size) {
    return 'Instalado, $size';
  }

  @override
  String modelsNotInstalledSize(String size) {
    return 'Não instalado, cerca de $size';
  }

  @override
  String get modelsDownloading => 'A transferir…';

  @override
  String get modelsQueued => 'Na fila';

  @override
  String get modelsOffline => 'É preciso ligação para transferir os modelos.';

  @override
  String get modelsLoadFailed => 'Não foi possível ler os modelos.';

  @override
  String get modelsCancelled =>
      'Cancelado. A transferência de um idioma já iniciada não pode ser parada.';

  @override
  String modelsDeleteOne(String name) {
    return 'Eliminar $name';
  }

  @override
  String modelsDownloadSelected(int count) {
    return 'Transferir selecionados ($count)';
  }

  @override
  String modelsDeleteSelected(int count) {
    return 'Eliminar selecionados ($count)';
  }

  @override
  String get modelsDownloadTitle => 'Transferir os modelos selecionados?';

  @override
  String modelsDownloadBody(String size) {
    return 'Serão transferidos cerca de $size.';
  }

  @override
  String modelsDownloadMeteredBody(String size) {
    return 'Estás a usar dados móveis. Serão transferidos cerca de $size: continuar?';
  }

  @override
  String get modelsDeleteTitle => 'Eliminar os modelos selecionados?';

  @override
  String modelsDeleteBody(String size) {
    return 'Serão libertados cerca de $size. Podes transferi-los de novo aqui.';
  }

  @override
  String modelsDownloadFailed(String name) {
    return 'Falha na transferência: $name. Verifique a ligação e tente novamente.';
  }

  @override
  String modelsDeleteFailed(String name) {
    return 'Não foi possível eliminar: $name. Tente novamente.';
  }

  @override
  String get syncNow => 'Sincronizar agora';

  @override
  String syncRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists removidas',
      one: '1 playlist removida',
      zero: '0 playlist removida',
    );
    return '$_temp0';
  }

  @override
  String syncFavAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos adicionados',
      one: '1 favorito adicionado',
      zero: '0 favoritos adicionados',
    );
    return '$_temp0';
  }

  @override
  String syncFavRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favoritos removidos',
      one: '1 favorito removido',
      zero: '0 favoritos removidos',
    );
    return '$_temp0';
  }

  @override
  String syncSavedAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas salvas',
      one: '1 faixa salva',
      zero: '0 faixas salvas',
    );
    return '$_temp0';
  }

  @override
  String syncSavedRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas das salvas',
      one: '1 faixa removida das salvas',
      zero: '0 faixas removidas das salvas',
    );
    return '$_temp0';
  }

  @override
  String syncHeartAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corações adicionados',
      one: '1 coração adicionado',
      zero: '0 corações adicionados',
    );
    return '$_temp0';
  }

  @override
  String syncHeartRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corações removidos',
      one: '1 coração removido',
      zero: '0 corações removidos',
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
      zero: '0 letras',
    );
    return '$_temp0';
  }

  @override
  String syncPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções',
      one: '1 reprodução',
      zero: '0 reproduções',
    );
    return '$_temp0';
  }

  @override
  String syncIncoming(String items) {
    return 'A receber: $items';
  }

  @override
  String get syncSettingsTitle =>
      'Configurações diferentes (escolhe quais aplicar)';

  @override
  String syncSettingValues(String local, String remote) {
    return 'aqui: $local, lá: $remote';
  }

  @override
  String get syncOn => 'ativado';

  @override
  String get syncOff => 'desativado';

  @override
  String get syncSettingUndo => 'Mostrar «Anular» depois de uma ação';

  @override
  String get syncSettingSortDirection => 'Direção da ordenação';

  @override
  String get syncSettingShuffleEvery =>
      'Casuale+: a cada quantas músicas um sugerido';

  @override
  String get syncSettingCrossfade => 'Duração do crossfade';

  @override
  String get syncRemovalNote =>
      'Alguns itens serão removidos da biblioteca deste dispositivo. Os arquivos nunca são eliminados.';

  @override
  String syncApplyRemoving(int count) {
    return 'Aplicar e remover $count';
  }

  @override
  String get syncNotMineNote =>
      'Só chegam as playlists. Se esperavas mais, marca este dispositivo como teu também no outro.';

  @override
  String syncDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sincronizados: $count itens',
      one: 'Sincronizado: 1 item',
      zero: 'Nada para sincronizar',
    );
    return '$_temp0';
  }

  @override
  String updateArrived(String version) {
    return 'Chegou a $version';
  }

  @override
  String updateFrom(String version) {
    return 'da $version';
  }

  @override
  String updateWithSize(int size) {
    return 'Atualizar ($size MB)';
  }

  @override
  String get updateSelfHint =>
      'O app fecha, atualiza e reabre. Os teus dados ficam.';

  @override
  String get updateBrowserHint =>
      'O navegador abre para descarregar o ficheiro. Os teus dados ficam.';

  @override
  String get updateKeepListening => 'Podes continuar a ouvir.';

  @override
  String get updateHighlight => 'Em destaque';

  @override
  String get updateAlsoHere => 'Também nesta versão';

  @override
  String updateFixes(int count) {
    return 'Correções ($count)';
  }

  @override
  String get updateFixesGeneric => 'Correções e melhorias';

  @override
  String get updateAllChanges => 'Todas as alterações no GitHub';

  @override
  String whatsNewTitle(String version) {
    return 'Atualizada para a $version';
  }

  @override
  String get whatsNewSafe =>
      'A biblioteca, as playlists e as definições estão onde as deixaste.';

  @override
  String get whatsNewStart => 'Concluído';

  @override
  String get whatsNewTile => 'Novidades da versão';

  @override
  String get updateNews => 'Novidades';

  @override
  String get updateNew => 'nova';

  @override
  String get shareKindTrack => 'Faixa';

  @override
  String get shareUntitled => 'Sem título';

  @override
  String get libraryHistorySub => 'Ouvidos recentemente';

  @override
  String genresCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count géneros',
      one: '1 género',
      zero: '0 géneros',
    );
    return '$_temp0';
  }

  @override
  String openOutsideLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros estão fora das pastas da biblioteca',
      one: 'O ficheiro está fora das pastas da biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get openAddToLibrary => 'Adicionar à biblioteca';

  @override
  String get openPortalFile =>
      'O ficheiro está fora das pastas que a app pode ler: adicione a sua pasta a partir da Biblioteca';

  @override
  String get flatpakDataTitle => 'Dados de outra versão?';

  @override
  String flatpakDataBody(String oldDir, String newDir) {
    return 'Este app Flatpak usa a sua própria pasta de dados, vazia. Se antes usava AppImage ou deb, a sua biblioteca está em $oldDir. Para a trazer, feche o app, cole este comando num terminal (fora do Flatpak) e depois reabra o app: dados e definições irão para $newDir. O app não copia nada sozinho.';
  }

  @override
  String get flatpakDataCopy => 'Copiar comando';

  @override
  String get updateFlatpakHint =>
      'Descarrego o ficheiro; depois feche o app e cole o comando num terminal.';

  @override
  String tableSortBy(String column) {
    return 'Ordenar por $column';
  }

  @override
  String tableSortedAscending(String column) {
    return '$column, crescente';
  }

  @override
  String tableSortedDescending(String column) {
    return '$column, decrescente';
  }

  @override
  String get tableNumberColumn => 'Número';

  @override
  String get viewDensity => 'Densidade da grelha';

  @override
  String get densitySmall => 'pequena';

  @override
  String get densityMedium => 'média';

  @override
  String get densityLarge => 'grande';

  @override
  String get settingsPageShortcuts => 'Atalhos';

  @override
  String get shortcutGroupPlayback => 'Reprodução';

  @override
  String get shortcutGroupNavigation => 'Navegação';

  @override
  String get shortcutGroupSearch => 'Pesquisa';

  @override
  String get shortcutGroupApp => 'App';

  @override
  String get shortcutPlayPause => 'Reproduzir ou pausar';

  @override
  String get shortcutPrevious => 'Faixa anterior';

  @override
  String get shortcutNext => 'Próxima faixa';

  @override
  String get shortcutVolumeDown => 'Diminuir o volume';

  @override
  String get shortcutVolumeUp => 'Aumentar o volume';

  @override
  String get shortcutBack => 'Voltar';

  @override
  String get shortcutForward => 'Avançar';

  @override
  String get shortcutReload => 'Recarregar a página';

  @override
  String get shortcutSettings => 'Abrir as configurações';

  @override
  String get shortcutSearch => 'Ir para a pesquisa';

  @override
  String get shortcutPasteLink => 'Pesquisar e colar um link';

  @override
  String get shortcutShowList => 'Mostrar a lista de atalhos';

  @override
  String get shortcutQuit => 'Sair do FreeKmusic';

  @override
  String get shortcutKeySpace => 'Espaço';

  @override
  String get trayPlayPause => 'Reproduzir/Pausar';

  @override
  String get trayNext => 'Seguinte';

  @override
  String get trayShowHide => 'Mostrar/Ocultar';

  @override
  String get trayQuit => 'Sair';

  @override
  String get closeToTray => 'Ao fechar a janela a música continua';

  @override
  String get closeToTrayHint =>
      'Fechar a janela deixa a música tocando em segundo plano, com o menu na bandeja do sistema. Desligado no Linux: o GNOME só mostra a bandeja com a extensão AppIndicator.';

  @override
  String get closeToTrayUnavailable =>
      'Este ambiente não tem bandeja do sistema: a janela sempre fecha.';

  @override
  String get dropHint => 'Solte para ouvir';

  @override
  String get dropRejected => 'Solte apenas arquivos de áudio, não pastas';

  @override
  String get playlistSearchOrCreate => 'Procurar ou criar uma playlist';

  @override
  String playlistCreateNamed(String name) {
    return 'Criar «$name»';
  }

  @override
  String addToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Adicionar a $n playlists',
      one: 'Adicionar a 1 playlist',
      zero: 'Adicionar a 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String get alreadyPresent => 'Já está';

  @override
  String addedToNPlaylists(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Adicionado a $n playlists',
      one: 'Adicionado a 1 playlist',
      zero: 'Adicionado a 0 playlists',
    );
    return '$_temp0';
  }

  @override
  String noPlaylistNamed(String name) {
    return 'Nenhuma playlist chamada «$name»';
  }

  @override
  String get playlistAddFailed =>
      'Não foi possível adicionar as faixas a uma playlist';

  @override
  String get smartMixSwitch => 'Adicionar músicas parecidas que você não tem';

  @override
  String get offerNothingToSend => 'Nenhuma destas músicas pode ser enviada';

  @override
  String offerPartialMissing(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent músicas',
      one: 'Enviada 1 música',
      zero: 'Enviadas 0 músicas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n arquivos em falta',
      one: '1 arquivo em falta',
      zero: '0 arquivos em falta',
    );
    return '$_temp0 de $total para $name: $_temp1';
  }

  @override
  String offerPartialUnsupported(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent músicas',
      one: 'Enviada 1 música',
      zero: 'Enviadas 0 músicas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n streams que não são do YouTube não podem ser enviados',
      one: '1 stream que não é do YouTube não pode ser enviado',
      zero: '0 streams que não são do YouTube não podem ser enviados',
    );
    return '$_temp0 de $total para $name: $_temp1';
  }

  @override
  String offerPartialShadow(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent músicas',
      one: 'Enviada 1 música',
      zero: 'Enviadas 0 músicas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n não disponíveis neste dispositivo',
      one: '1 não disponível neste dispositivo',
      zero: '0 não disponíveis neste dispositivo',
    );
    return '$_temp0 de $total para $name: $_temp1';
  }

  @override
  String offerPartialMixed(int sent, int total, String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: 'Enviadas $sent músicas',
      one: 'Enviada 1 música',
      zero: 'Enviadas 0 músicas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n não podem ser enviadas',
      one: '1 não pode ser enviada',
      zero: '0 não podem ser enviadas',
    );
    return '$_temp0 de $total para $name: $_temp1';
  }

  @override
  String incomingPlaylist(String name) {
    return 'A playlist «$name»';
  }

  @override
  String continueOn(String name) {
    return 'Continuar em $name';
  }

  @override
  String continueFrom(String name) {
    return 'Continuar aqui de $name';
  }

  @override
  String get continueUnreachable => 'Inacessível';

  @override
  String get continueOutdated => 'Atualiza a app para continuar aqui';

  @override
  String get continueJamNote => 'Sai da Jam para continuar noutro sítio';

  @override
  String continueListeningOn(String name) {
    return 'A ouvir em $name';
  }

  @override
  String continueListeningResume(String name) {
    return 'A ouvir em $name: Continuar aqui';
  }

  @override
  String continueResumeTrack(String track) {
    return 'Continuar aqui: $track';
  }

  @override
  String continueArrived(String name) {
    return 'A continuar de $name';
  }

  @override
  String continueSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas ignoradas',
      one: '1 faixa ignorada',
      zero: '0 faixas ignoradas',
    );
    return '$_temp0';
  }

  @override
  String continueArrivedSkipped(String name, String skipped) {
    return 'A continuar de $name, $skipped';
  }

  @override
  String continueDone(String name) {
    return 'Continuar em $name: feito';
  }

  @override
  String continueFailUnreachable(String name) {
    return '$name está inacessível';
  }

  @override
  String continueFailRefused(String name) {
    return '$name não aceitou';
  }

  @override
  String continueFailTimeout(String name) {
    return '$name não respondeu a tempo';
  }

  @override
  String get continueFailBusy => 'Já há uma passagem em curso';

  @override
  String continueFailOutdated(String name) {
    return 'Atualiza a app em $name para continuar';
  }

  @override
  String get continueFailNothing => 'Não há nada a tocar';

  @override
  String continueSharingWith(String name) {
    return 'A partilhar faixas com $name';
  }

  @override
  String continueSuggestion(String name, String track) {
    return 'No $name está a tocar $track';
  }

  @override
  String get continueSuggestionAction => 'Continuar aqui';

  @override
  String get continueSuggestionDismiss => 'Agora não';

  @override
  String get continueSuggestSetting => 'Sugerir continuar aqui';

  @override
  String get continueSuggestSettingHint =>
      'Mostra um aviso quando outro dos teus dispositivos está a reproduzir';

  @override
  String get playlistDeleted => 'Playlist eliminada';

  @override
  String get podcastDeleteFileTitle => 'Eliminar o ficheiro?';

  @override
  String get podcastDeleteFileBody => 'Poderá descarregá-lo de novo.';

  @override
  String podcastDeleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar $count ficheiros?',
      one: 'Eliminar 1 ficheiro?',
      zero: 'Eliminar 0 ficheiros?',
    );
    return '$_temp0';
  }

  @override
  String get podcastDeleteFilesBody => 'Poderá descarregá-los de novo.';

  @override
  String get podcastDeleteFiles => 'Eliminar os ficheiros';

  @override
  String get podcastMarkHeardMany => 'Marcar como ouvidos';

  @override
  String get podcastMarkNotHeardMany => 'Marcar como não ouvidos';

  @override
  String get podcastStateStarted => 'Iniciado';

  @override
  String get podcastStateNotDownloaded => 'Não descarregado';

  @override
  String get podcastNoDescription => 'Sem descrição.';

  @override
  String get podcastFilterUnplayed => 'Não ouvidos';

  @override
  String get podcastFilterDownloaded => 'Descarregados';

  @override
  String get podcastFilterStarted => 'Iniciados';

  @override
  String get podcastEpisodeSearchHint => 'Pesquisar nos episódios';

  @override
  String get podcastOrderNewest => 'Mostrar primeiro os mais recentes';

  @override
  String get podcastOrderOldest => 'Mostrar primeiro os mais antigos';

  @override
  String podcastFilesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros não eliminados',
      one: '1 ficheiro não eliminado',
      zero: '0 ficheiros não eliminados',
    );
    return '$_temp0';
  }

  @override
  String get podcastActionFailed => 'A ação falhou em alguns episódios';

  @override
  String get offlineAutoTitle => 'Descarregar sozinho as faixas das listas';

  @override
  String get offlineAutoSub =>
      'Baixa sozinho as músicas das listas escolhidas, sem dados móveis';

  @override
  String get offlineBatteryNotice => 'Baixar automaticamente consome bateria';

  @override
  String get offlineListFavorites => 'Favoritos';

  @override
  String get offlineListDaylist => 'Daylist do momento';

  @override
  String get offlineListRecent => 'Últimas 50 ouvidas';

  @override
  String get offlineCapTitle => 'Espaço para o Offline';

  @override
  String offlineRowTitle(String size) {
    return 'Offline: $size';
  }

  @override
  String get offlineCleared => 'Área Offline esvaziada';

  @override
  String get offlineDownloadNow => 'Baixar agora';

  @override
  String get offlineMeteredAsk =>
      'Você está usando dados móveis. Baixar mesmo assim?';

  @override
  String get offlineSection => 'Offline';

  @override
  String offlineProgress(int done, int total) {
    return '$done de $total músicas';
  }

  @override
  String get offlineClearFailed => 'Não foi possível esvaziar a área Offline';

  @override
  String get offlineClearAsk =>
      'Esvaziar a área Offline? As músicas voltam ao streaming.';

  @override
  String get offlineNoNetwork => 'Sem ligação: não é possível transferir agora';

  @override
  String get resumeSection => 'Retomar quando conecto os fones';

  @override
  String get resumeHint =>
      'A fila continua de onde parou quando o dispositivo escolhido se conecta';

  @override
  String get resumeNoDevices =>
      'Nenhum dispositivo Bluetooth emparelhado: emparelha um nas definições do Android';

  @override
  String get resumePermission =>
      'A permissão de Bluetooth é necessária para ver os dispositivos';

  @override
  String get resumePermissionDenied =>
      'Permissão negada: ativa-a nas definições da app';

  @override
  String get resumeReadFailed =>
      'Não foi possível ler os dispositivos Bluetooth';

  @override
  String get resumeAuto => 'Retomar sozinho';

  @override
  String get resumeAutoHint =>
      'O Android pede para confirmar cada dispositivo, uma só vez';

  @override
  String resumeDevice(String name) {
    return 'Retomar com $name';
  }

  @override
  String get betterMenu => 'Procurar uma versão melhor';

  @override
  String get betterTitle => 'Versão melhor';

  @override
  String get betterSearching => 'A procurar online…';

  @override
  String get betterDownloading => 'A transferir a versão encontrada…';

  @override
  String get betterNotFound => 'Não há uma versão melhor online.';

  @override
  String get betterNow => 'Atual';

  @override
  String get betterFound => 'Encontrada online';

  @override
  String get betterQuality => 'Qualidade';

  @override
  String get betterDuration => 'Duração';

  @override
  String get betterFormat => 'Tipo de ficheiro';

  @override
  String get betterListenNow => 'Ouvir o ficheiro atual';

  @override
  String get betterListenFound => 'Ouvir a versão encontrada';

  @override
  String betterTruncated(int seconds) {
    return 'O seu ficheiro termina $seconds s antes da versão encontrada: está cortado.';
  }

  @override
  String get betterTrashNote =>
      'O ficheiro antigo vai para o Lixo da app durante 30 dias: pode restaurá-lo de lá. Listas, reproduções, favorito e letras ficam com a música. As etiquetas só são escritas no novo ficheiro se a escrita de etiquetas estiver ativa.';

  @override
  String get betterListenFirst =>
      'Ouça a versão encontrada antes de substituir.';

  @override
  String get betterReplace => 'Substituir';

  @override
  String get betterDiscard => 'Descartar';

  @override
  String get betterReplaced =>
      'Ficheiro substituído. O antigo está no Lixo da app.';

  @override
  String get betterErrNetwork =>
      'Falha de rede ou de transferência: a música não mudou.';

  @override
  String get betterErrDeleteRefused =>
      'O sistema recusou eliminar o ficheiro antigo: a música não mudou.';

  @override
  String get betterErrIo => 'Erro de ficheiro: a música não mudou.';

  @override
  String get trashTitle => 'Lixo da app';

  @override
  String trashSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros, guardados 30 dias',
      one: '1 ficheiro, guardado 30 dias',
      zero: 'Vazio',
    );
    return '$_temp0';
  }

  @override
  String get trashEmpty => 'O Lixo está vazio.';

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
      other: 'Expira em $days dias',
      one: 'Expira em 1 dia',
      zero: 'Expira em 0 dias',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'Ficheiro restaurado.';

  @override
  String get trashRestoreFailed => 'Falha no restauro. Tente novamente.';

  @override
  String get healthBetterVersion => 'Versão melhor';

  @override
  String homeYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Há $count anos',
      one: 'Há 1 ano',
      zero: 'Há 0 anos',
    );
    return '$_temp0';
  }

  @override
  String get smartFlagDownloadedHere => 'Baixado aqui';

  @override
  String get smartFlagStreamOnly => 'Só em streaming';

  @override
  String get smartFlagOffline => 'Disponível offline';

  @override
  String get smartFieldDevice => 'No dispositivo';

  @override
  String smartDeviceUpdated(String date) {
    return 'atualizado em $date';
  }

  @override
  String get smartDeviceNeverSynced => 'ainda não sincronizado';

  @override
  String get smartDeviceUnknown => 'dispositivo desconhecido';

  @override
  String get smartDeviceNone =>
      'Nenhum dispositivo seu: marque um dispositivo emparelhado como seu nas Definições.';

  @override
  String homeYearsAgoPlay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reproduzir as faixas de há $count anos',
      one: 'Reproduzir as faixas de há 1 ano',
      zero: 'Reproduzir as faixas de há 0 anos',
    );
    return '$_temp0';
  }

  @override
  String get moveSection => 'Passar tudo para outro dispositivo';

  @override
  String get moveSectionHint =>
      'Passa tudo para outro dispositivo na mesma rede. Este fica como está.';

  @override
  String get moveSend => 'Enviar daqui';

  @override
  String get moveSendHint =>
      'Este é o antigo: os dados e os ficheiros saem daqui.';

  @override
  String get moveReceive => 'Receber aqui';

  @override
  String get moveReceiveHint => 'Este é o novo: espera por outro dispositivo.';

  @override
  String get moveOfferTitle => 'Vens de outro dispositivo?';

  @override
  String get moveOfferBody =>
      'Traz para aqui a biblioteca, as playlists, os podcasts e os ficheiros de áudio do telemóvel ou computador antigo. Basta a mesma rede Wi-Fi.';

  @override
  String get moveOfferNote =>
      'O dispositivo antigo não perde nada. Encontras isto depois em Definições, em Passar tudo para outro dispositivo.';

  @override
  String get moveSkip => 'Saltar';

  @override
  String get movePhasePair => 'Emparelhar';

  @override
  String get movePhaseCheck => 'Verificar';

  @override
  String get movePhaseCopy => 'Transferir';

  @override
  String get movePhaseDone => 'Concluído';

  @override
  String get movePinTitle => 'Escreve este PIN no antigo';

  @override
  String get movePinBody =>
      'No antigo abre Definições, Cópia de segurança, Passar tudo para outro dispositivo, Enviar daqui e escolhe este dispositivo.';

  @override
  String get moveWaitingPin => 'À espera do dispositivo antigo';

  @override
  String get movePickTitle => 'Escolhe o novo dispositivo';

  @override
  String get movePickBody => 'O PIN está no dispositivo que recebe.';

  @override
  String get moveNoPeers => 'Nenhum dispositivo encontrado na mesma rede.';

  @override
  String get moveChecking => 'A verificar os dois dispositivos';

  @override
  String get moveAskingOld => 'Responde no dispositivo antigo';

  @override
  String get moveAskingOldBody =>
      'No antigo aparece a pergunta «Enviar tudo para aqui?».';

  @override
  String moveConfirmTitle(String name) {
    return 'Enviar tudo para $name?';
  }

  @override
  String get moveConfirmBody =>
      'Biblioteca, playlists, podcasts e ficheiros de áudio são copiados para lá. Este dispositivo fica como está.';

  @override
  String get moveConfirmSend => 'Enviar';

  @override
  String get moveSpaceTitle => 'Espaço insuficiente';

  @override
  String moveSpaceBody(String needed, String free) {
    return 'São precisos $needed, há $free livres. Liberta espaço no novo e tenta de novo: nada foi copiado.';
  }

  @override
  String get moveExistsTitle => 'Já há faixas aqui';

  @override
  String get moveExistsBody => 'O que faço com elas?';

  @override
  String get moveReplace => 'Substituir';

  @override
  String get moveReplaceHint =>
      'O novo fica igual ao antigo. O que existe agora é eliminado e a app reinicia.';

  @override
  String get moveMerge => 'Juntar';

  @override
  String get moveMergeHint => 'Acrescenta-se o que falta, sem eliminar nada.';

  @override
  String get moveCopying => 'A copiar os ficheiros de áudio';

  @override
  String moveProgress(String done, String total) {
    return '$done de $total';
  }

  @override
  String moveCurrent(String name) {
    return 'Agora: $name';
  }

  @override
  String get moveApplying => 'A organizar biblioteca e dados';

  @override
  String get moveDoneTitle => 'Mudança concluída';

  @override
  String get moveNeedsUpdate => 'Atualiza a app para a mudança';

  @override
  String get moveNeedsUpdateBody =>
      'O outro dispositivo tem uma versão da app sem a mudança. Atualiza-a e tenta de novo.';

  @override
  String get moveUpdateThis => 'Atualiza a app neste dispositivo';

  @override
  String get moveUpdateThisBody =>
      'Os dados do outro dispositivo são mais recentes do que esta app. Atualiza e tenta de novo.';

  @override
  String get moveDeclined => 'O dispositivo antigo disse que não.';

  @override
  String get moveRefused => 'Estes dois dispositivos não estão emparelhados.';

  @override
  String get moveBusy => 'Já há outra mudança em curso.';

  @override
  String get moveFailed => 'Algo correu mal: tenta de novo.';

  @override
  String get moveUnreachable =>
      'O outro dispositivo não responde. Verifica a rede.';

  @override
  String get moveSendWait => 'À espera do novo';

  @override
  String get moveSendWaitBody =>
      'Inicia a mudança no novo: a pergunta aparece aqui.';

  @override
  String get moveSending => 'A enviar a biblioteca';

  @override
  String get moveSendingBody =>
      'Nenhum ficheiro ou dado deste dispositivo é tocado.';

  @override
  String get moveProgressLabel => 'Progresso da mudança';

  @override
  String movePinFrom(String name) {
    return 'Pedido de $name';
  }

  @override
  String get moveIssuesTitle => 'Não copiados ou renomeados';

  @override
  String moveIssueLine(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get moveReasonRenamedExists => 'renomeado: o nome já existia';

  @override
  String get moveReasonRenamedRefused =>
      'renomeado: o sistema de ficheiros recusou o nome';

  @override
  String get moveReasonUnreadable => 'não lido do dispositivo antigo';

  @override
  String get moveReasonHashMismatch =>
      'conteúdo diferente após a transferência';

  @override
  String get moveReasonNoSpace => 'sem espaço';

  @override
  String get moveReasonWriteFailed => 'não foi possível escrever';

  @override
  String get moveReasonCancelled => 'cancelado';

  @override
  String get moveSendEnded => 'A mudança terminou';

  @override
  String get moveSendEndedBody =>
      'O novo dispositivo encerrou a mudança (concluída ou cancelada). Podes fechar esta página.';

  @override
  String get moveKeepTitle => 'Mudança em curso';

  @override
  String get moveKeepText => 'O FreeKmusic está a mover a biblioteca.';

  @override
  String get moveKeepStop => 'Parar';

  @override
  String get moveStageData => 'Dados';

  @override
  String get moveStageFiles => 'Ficheiros';

  @override
  String moveFilesCount(String done, String total) {
    return '$done de $total ficheiros';
  }

  @override
  String get moveEtaLabel => 'Tempo estimado';

  @override
  String moveEta(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'cerca de $minutes minutos',
      one: 'cerca de 1 minuto',
      zero: 'menos de um minuto',
    );
    return '$_temp0';
  }

  @override
  String get moveKeepHint =>
      'Podes desligar o ecrã: se a rede cair, continua de onde estava.';

  @override
  String moveAnnounce(int percent) {
    return 'Mudança: $percent%';
  }

  @override
  String get moveLiteTitle => 'Versão lite';

  @override
  String get moveLiteBody =>
      'As músicas em streaming não vão tocar nesta versão.';

  @override
  String get moveLiteContinue => 'Continuar';

  @override
  String get moveResumeTitle => 'Retomar a mudança?';

  @override
  String moveResumeBody(String name) {
    return 'A mudança a partir de $name foi interrompida. Os ficheiros já copiados e verificados não são copiados de novo.';
  }

  @override
  String get moveResume => 'Retomar';

  @override
  String get moveRestart => 'Recomeçar';

  @override
  String moveSumTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas',
      one: '1 música',
      zero: '0 músicas',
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
      other: '$count ficheiros copiados',
      one: '1 ficheiro copiado',
      zero: '0 ficheiros copiados',
    );
    return '$_temp0';
  }

  @override
  String moveSumSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros ignorados',
      one: '1 ficheiro ignorado',
      zero: '0 ficheiros ignorados',
    );
    return '$_temp0';
  }

  @override
  String get moveWaitOldBody =>
      'No outro dispositivo abre «Enviar daqui»: espero que esteja pronto.';

  @override
  String get moveStoppedByOld =>
      'O outro dispositivo parou a mudança. O que já chegou fica: podes retomar mais tarde.';

  @override
  String get lcheckTitle => 'Verificação da biblioteca';

  @override
  String get lcheckInOrder => 'Faixas em ordem';

  @override
  String lcheckOutOf(String total) {
    return 'de $total';
  }

  @override
  String lcheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas têm',
      one: '1 faixa tem',
      zero: '0 faixas têm',
    );
    return '$_temp0 pelo menos um problema. Uma faixa pode estar em mais de uma seção.';
  }

  @override
  String lcheckBarLabel(String total, String inOrder) {
    return '$inOrder faixas em ordem de $total';
  }

  @override
  String lcheckSectionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verificações, uma regra cada',
      one: '1 verificação, uma regra',
      zero: '0 verificações, uma regra cada',
    );
    return '$_temp0';
  }

  @override
  String get lcheckNothingFoundTitle => 'Nada encontrado online';

  @override
  String get lcheckNothingFoundSub => 'A busca online não trouxe dados';

  @override
  String get lcheckNothingFoundRule =>
      'Regra: a busca online não achou nada e você não escolheu “Está bom assim”.';

  @override
  String get lcheckNothingFoundEmpty => 'Nenhuma faixa sem resultado online.';

  @override
  String get lcheckMissingTagsTitle => 'Sem dados';

  @override
  String get lcheckMissingTagsSub =>
      'Falta artista, álbum, ano ou gênero nas tags';

  @override
  String get lcheckMissingTagsRule =>
      'Regra: nas tags falta o artista, o álbum, o ano ou o gênero.';

  @override
  String get lcheckMissingTagsEmpty =>
      'Todas as faixas têm artista, álbum, ano e gênero.';

  @override
  String get lcheckNoCoverTitle => 'Sem capa';

  @override
  String get lcheckNoCoverSub => 'Nenhuma imagem no arquivo nem na pasta';

  @override
  String get lcheckNoCoverRule => 'Regra: a faixa não tem capa.';

  @override
  String get lcheckNoCoverEmpty => 'Todas as faixas têm capa.';

  @override
  String get lcheckNoLyricsTitle => 'Sem letra';

  @override
  String get lcheckNoLyricsSub => 'Nem sincronizada nem simples';

  @override
  String get lcheckNoLyricsRule =>
      'Regra: a faixa não tem nem letra sincronizada nem letra simples.';

  @override
  String get lcheckNoLyricsEmpty => 'Todas as faixas têm letra.';

  @override
  String get lcheckMissingTitle => 'Não encontrados';

  @override
  String get lcheckMissingSub => 'Arquivo não está mais no dispositivo';

  @override
  String get lcheckMissingRule =>
      'Regra: o arquivo não está mais no caminho salvo. A faixa fica nas playlists até você removê-la.';

  @override
  String get lcheckMissingEmpty => 'Todos os arquivos estão no lugar.';

  @override
  String get lcheckDuplicatesTitle => 'Duplicados';

  @override
  String lcheckDuplicatesSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grupos',
      one: '1 grupo',
      zero: '0 grupos',
    );
    return '$_temp0';
  }

  @override
  String get lcheckDuplicatesRule =>
      'Regra: mesma gravação, duração até 3 s. Grupos marcados como “Não são duplicados” não contam.';

  @override
  String get lcheckDuplicatesEmpty => 'Nenhum duplicado para unir.';

  @override
  String get lcheckBrokenTitle => 'Arquivos corrompidos';

  @override
  String get lcheckBrokenSub => 'Não abrem ou estão danificados';

  @override
  String get lcheckBrokenRule =>
      'Regra: o arquivo existe mas não tem duração legível ou está vazio.';

  @override
  String get lcheckBrokenEmpty => 'Nenhum arquivo corrompido.';

  @override
  String get lcheckLowQualityTitle => 'Baixa qualidade';

  @override
  String get lcheckLowQualitySub => 'Abaixo de 128 kbps';

  @override
  String get lcheckLowQualityRule =>
      'Regra: formato com perdas abaixo de 128 kbps.';

  @override
  String get lcheckLowQualityEmpty => 'Nenhuma faixa abaixo de 128 kbps.';

  @override
  String get lcheckUnavailableTitle => 'Não mais disponíveis online';

  @override
  String get lcheckUnavailableSub => 'Faixa removida do catálogo online';

  @override
  String get lcheckUnavailableRule =>
      'Regra: a faixa salva do YouTube não abre mais online.';

  @override
  String get lcheckUnavailableEmpty =>
      'Todas as faixas salvas ainda estão online.';

  @override
  String get lcheckSearch => 'Buscar';

  @override
  String lcheckSearchAll(int count) {
    return 'Buscar todas ($count)';
  }

  @override
  String get lcheckRetry => 'Tentar de novo';

  @override
  String get lcheckRelocate => 'Localizar';

  @override
  String get lcheckHide => 'Ocultar';

  @override
  String get lcheckDismiss => 'Está bom assim';

  @override
  String get lcheckIgnoreAll => 'Ignorar…';

  @override
  String lcheckIgnoreTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ignorar $count faixas?',
      one: 'Ignorar 1 faixa?',
      zero: 'Ignorar 0 faixas?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckIgnoreBody =>
      'As faixas saem desta seção. As ocultas voltam em “Faixas ocultas”.';

  @override
  String lcheckShowMore(int count) {
    return 'Mostrar mais $count';
  }

  @override
  String lcheckRemoveAll(int count) {
    return 'Remover da biblioteca ($count)';
  }

  @override
  String get lcheckRemoveNote => 'Pede confirmação: o arquivo não é tocado.';

  @override
  String lcheckRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count faixas da biblioteca?',
      one: 'Remover 1 faixa da biblioteca?',
      zero: 'Remover 0 faixas da biblioteca?',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRemoveBodyFiles =>
      'Os arquivos não existem mais. Você perde favoritos e playlists dessas faixas.';

  @override
  String get lcheckRemoveBodyStreams =>
      'Ficam nas playlists e no histórico; saem só da biblioteca.';

  @override
  String lcheckRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas removidas da biblioteca',
      one: '1 faixa removida da biblioteca',
      zero: '0 faixas removidas da biblioteca',
    );
    return '$_temp0';
  }

  @override
  String lcheckHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas ocultas',
      one: '1 faixa oculta',
      zero: '0 faixas ocultas',
    );
    return '$_temp0';
  }

  @override
  String lcheckDismissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas ignoradas',
      one: '1 faixa ignorada',
      zero: '0 faixas ignoradas',
    );
    return '$_temp0';
  }

  @override
  String duplicatesDeleteFiles(int count, String size) {
    return 'Eliminar também os ficheiros ($count, $size)';
  }

  @override
  String lcheckMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias ocultas',
      one: '1 cópia oculta',
      zero: '0 cópias ocultas',
    );
    return '$_temp0';
  }

  @override
  String get lcheckRescanStarted =>
      'Varredura iniciada: arquivos movidos dentro das pastas da biblioteca voltam sozinhos.';

  @override
  String get lcheckCheckNow => 'Verificar agora';

  @override
  String get lcheckNotChecked => 'Não verificada.';

  @override
  String get lcheckNotCheckedBody =>
      'A verificação usa a rede e não começa sozinha: sem número até você iniciá-la.';

  @override
  String lcheckChecking(int done, int total) {
    return '$done de $total';
  }

  @override
  String get lcheckPartial =>
      'Verificação interrompida: o YouTube pediu para ir mais devagar. O resultado é parcial.';

  @override
  String get lcheckRecheck => 'Verificar de novo';

  @override
  String lcheckCheckedOn(int count) {
    return '$count faixas verificadas.';
  }

  @override
  String trustedFpPaired(String fingerprint, String date) {
    return 'Impressão $fingerprint, emparelhado em $date';
  }

  @override
  String trustedRemoveOld(String name, int count) {
    return 'Remover os antigos «$name» ($count)';
  }

  @override
  String trustedRemoveOldTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos antigos',
      one: '1 dispositivo antigo',
      zero: '0 dispositivos antigos',
    );
    return 'Remover $_temp0 «$name»?';
  }

  @override
  String trustedRemoveOldBody(String date) {
    return 'Fica só o mais recente (emparelhado em $date). Para enviar de novo aos outros sem PIN, terão de emparelhar outra vez.';
  }

  @override
  String trustedRemoveOldKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos marcados como «meus» ficam',
      one: '1 dispositivo marcado como «meu» fica',
      zero: '0 dispositivos marcados como «meus» ficam',
    );
    return '$_temp0.';
  }

  @override
  String jamBrokerRemoveTitle(String broker) {
    return 'Remover o servidor $broker?';
  }

  @override
  String get jamBrokerRemoveBody =>
      'Sai da lista; podes voltar a adicioná-lo ou repor os predefinidos.';

  @override
  String get devicesSyncShort => 'Sincronizar';

  @override
  String get devicesOtherSection => 'Outros';

  @override
  String get devicesSettingsHint =>
      'Enviar, Continuar aqui, Jam, Sincronizar: tudo a partir daí';

  @override
  String get manualConnectionOn => 'Receber da rede local: ativo';

  @override
  String get shareManualIntro =>
      'Só é preciso se os dispositivos não se encontrarem sozinhos';

  @override
  String get shareOpenDevices => 'Abrir Dispositivos';

  @override
  String get shareConnectTitle => 'Obter de outro dispositivo';

  @override
  String get shareAddressHelp => 'Escreva o que vê no outro, em “Ligar à mão”.';

  @override
  String get sharePinHelp => '6 algarismos, muda a cada pedido.';

  @override
  String get shareMineTitle => 'Deixar obter';

  @override
  String get offlineChoiceHint => 'Escolha como manter estas músicas sem rede';

  @override
  String get offlineForever => 'Para sempre';

  @override
  String get offlineManaged => 'Geridas pela app';

  @override
  String get offlineNone => 'Não manter offline';

  @override
  String get offlineAutoAsk =>
      'Ativar «Descarregar sozinho as faixas das listas»?';

  @override
  String get offlineAutoAskBody =>
      'Está desligado: as músicas geridas não serão baixadas até você o ligar. Vale para todas as listas geridas.';

  @override
  String get offlineAutoAskYes => 'Ativar';

  @override
  String get mobileDataTitle => 'Usar dados móveis';

  @override
  String get mobileDataOnHint => 'Ligado: tudo pode usar dados móveis.';

  @override
  String get mobileDataOffHint =>
      'Desligado: tudo espera pelo Wi-Fi, exceto as exceções escolhidas em «Mais opções».';

  @override
  String get mobileDataExceptions => 'Também com dados móveis';

  @override
  String get mobileDataPrefetch => 'Pré-carregar as músicas da fila';

  @override
  String get mobileDataPrefetchHint => 'Até 3 músicas à frente';

  @override
  String get mobileDataEnrich => 'Completar os dados também com dados móveis';

  @override
  String get mobileDataEnrichHint => 'Capas, letras e tags da rede';

  @override
  String get mobileDataSuggestions => 'Sugestões, Casuale+ e Daylist';

  @override
  String get mobileDataSuggestionsHint => 'Propostas que descarregam da rede';

  @override
  String get mobileDataReleases => 'Novos lançamentos';

  @override
  String get mobileDataReleasesHint => 'Verificação de novidades dos artistas';

  @override
  String get mobileDataNoteFree =>
      'Só com «Usar dados móveis» desligado: cada função escolhida usa dados mesmo fora do Wi-Fi.';

  @override
  String get mobileDataWhyWaiting =>
      'Pré-carregamento, enriquecimento, sugeridos e novidades não começam com dados móveis: esperam pelo Wi-Fi.';

  @override
  String get shufflePlusMobileDataHint =>
      'Definido em Rede e dispositivos, Mais opções, Dados móveis: exceções';

  @override
  String get offlineManagedOn => 'Geridas pela app, ativo';

  @override
  String get offlineMenuOn => 'Offline, ativo';

  @override
  String get offlineMenuOff => 'Offline, desativado';

  @override
  String get memoryCacheGeneral => 'Cache geral';

  @override
  String get memoryStreamCache => 'Streaming';

  @override
  String get memoryStreamCacheHint => 'Músicas ouvidas online';

  @override
  String get memoryCoversHint => 'Recriadas na próxima verificação';

  @override
  String get memoryClearGeneralTitle => 'Esvaziar o cache geral?';

  @override
  String get memoryClearGeneralBody =>
      'Imagens, buscas, o catálogo online e o cache Jam serão baixados de novo quando precisar. Músicas, capas e reproduções ficam.';

  @override
  String get memoryClearStreamTitle => 'Esvaziar o cache de streaming?';

  @override
  String get memoryClearStreamBody =>
      'As músicas ouvidas online serão baixadas de novo ao tocá-las. A música atual e a fila ficam.';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get autoBackupChooseFolder => 'Escolhe onde guardar';

  @override
  String get rememberedValuesReset =>
      'Repor velocidade, atraso e karaoke como no início';

  @override
  String get rememberedValuesHint =>
      'A velocidade de reprodução, a latência da Jam e o nível do karaoke voltam ao valor inicial.';

  @override
  String get rememberedValuesDone => 'Valores repostos';

  @override
  String searchOnlineRow(String query) {
    return 'Pesquisar online: $query';
  }

  @override
  String get podcastsBackground => 'Atualizar os podcasts em segundo plano';

  @override
  String get podcastsBackgroundHint =>
      'Uma vez por dia, só com Wi-Fi (ou com os dados móveis ligados). No computador avisa dos novos episódios.';

  @override
  String get podcastsNewEpisodesTitle => 'Novos episódios';

  @override
  String podcastsNewEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novos episódios',
      one: '1 novo episódio',
      zero: '0 novos episódios',
    );
    return '$_temp0';
  }

  @override
  String get queueRepeated => 'Repetido: mesma faixa da linha de cima';

  @override
  String get newerDatabaseTitle => 'Biblioteca de uma versão mais recente';

  @override
  String get newerDatabaseBody =>
      'Os dados desta app foram guardados por uma versão mais recente. Para não os danificar, esta versão não os abre nem os altera. Reinstala a versão nova ou restaura uma cópia de segurança.';

  @override
  String get confirmRemoveFolderHides =>
      'As faixas da pasta ficam ocultas na biblioteca; o histórico e as playlists permanecem; voltam se adicionares a pasta de novo. Os ficheiros não são tocados.';

  @override
  String get databaseErrorTitle => 'Não foi possível abrir a biblioteca';

  @override
  String get databaseErrorBody =>
      'Ocorreu um erro ao abrir os dados da app. Reinicia a app; se o erro continuar, reinstala a versão mais recente ou restaura uma cópia de segurança.';

  @override
  String get settingsNoticeBackup =>
      'Definições restauradas a partir da cópia de segurança';

  @override
  String get settingsNoticePlugin =>
      'Definições restauradas a partir do ficheiro anterior';

  @override
  String get settingsNoticeReset =>
      'Definições repostas: o ficheiro estava ilegível';

  @override
  String get memoryTagCopies => 'Cópias das tags';

  @override
  String get memoryClearTagCopiesTitle => 'Eliminar as cópias das tags?';

  @override
  String get memoryClearTagCopiesBody =>
      'As cópias dos arquivos originais guardadas antes de cada alteração das tags serão eliminadas: não poderás restaurar as tags anteriores. As faixas não mudam.';

  @override
  String get memoryTagCopiesCleared => 'Cópias das tags eliminadas';

  @override
  String get moveReasonAlreadyThere =>
      'já existia com o mesmo conteúdo: não copiado de novo';

  @override
  String get restoreNewerApp =>
      'Este backup vem de uma versão mais recente do FreeKmusic: atualize o app e tente de novo.';

  @override
  String get memoryBeforeRestore => 'Cópia antes da restauração';

  @override
  String get memoryBeforeRestoreHint =>
      'O banco de dados anterior, mantido por alguns inícios';

  @override
  String get memoryClearBeforeRestoreTitle =>
      'Excluir a cópia anterior à restauração?';

  @override
  String get memoryClearBeforeRestoreBody =>
      'O banco de dados como estava antes da restauração será excluído: não será possível voltar atrás. A música não muda.';

  @override
  String get memoryBeforeRestoreCleared => 'Cópia excluída';

  @override
  String get jamCommandUnreachable =>
      'Anfitrião inacessível: comando não enviado';

  @override
  String get jamCommandRefused => 'A Jam recusou o comando';

  @override
  String get continueNotRestored => 'Não foi possível repor a fila anterior';

  @override
  String get settingsNotSaved =>
      'Não é possível guardar as definições: as últimas alterações podem perder-se ao reiniciar';

  @override
  String get podcastErrOffline =>
      'Não foi possível ligar: verifique a ligação à internet.';

  @override
  String get logMixDiffers =>
      'Mistura ou versão diferente: verifique antes de aceitar.';

  @override
  String get smartNoFilterShort => 'Nenhum filtro';

  @override
  String get daylistSaveAsPlaylist => 'Salvar como playlist';

  @override
  String daylistSaveNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As $count faixas de agora, uma cópia que não muda mais.',
      one: 'A faixa de agora, uma cópia que não muda mais.',
    );
    return '$_temp0';
  }

  @override
  String daylistSaved(String name) {
    return 'Playlist «$name» criada';
  }

  @override
  String get daylistSavedOpen => 'Abrir';

  @override
  String get daylistSaveFailed =>
      'Não foi possível salvar a playlist. Tente novamente.';

  @override
  String get daylistRegenerate => 'Regenerar';

  @override
  String highlightsMonthSemantics(String time) {
    return 'Este mês ouviu $time';
  }

  @override
  String highlightsMonthSemanticsDelta(String time, String delta) {
    return 'Este mês ouviu $time, $delta';
  }

  @override
  String get excludeFromStats => 'Excluir das estatísticas';

  @override
  String get includeInStats => 'Incluir novamente nas estatísticas';

  @override
  String statsExcludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas excluídas das estatísticas',
      one: '1 faixa excluída das estatísticas',
      zero: '0 faixas excluídas das estatísticas',
    );
    return '$_temp0';
  }

  @override
  String statsIncludedDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas incluídas novamente nas estatísticas',
      one: '1 faixa incluída novamente nas estatísticas',
      zero: '0 faixas incluídas novamente nas estatísticas',
    );
    return '$_temp0';
  }

  @override
  String statsExcludedTitle(int count) {
    return 'Excluídas das estatísticas ($count)';
  }

  @override
  String get statsReadmit => 'Incluir novamente';

  @override
  String statsReadmitLabel(String title) {
    return 'Incluir $title novamente nas estatísticas';
  }

  @override
  String syncExcluded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n faixas excluídas ou readmitidas nas estatísticas',
      one: '1 faixa excluída ou readmitida nas estatísticas',
      zero: '0 faixas excluídas ou readmitidas nas estatísticas',
    );
    return '$_temp0';
  }

  @override
  String get statsExcludedScreenTitle => 'Excluídas das estatísticas';

  @override
  String get statsExcludedHelp =>
      'Estas faixas não contam em reproduções, mais ouvidas nem tempo total. Continuam na biblioteca e tocam como sempre.';

  @override
  String get statsExcludedEmpty =>
      'Nenhuma faixa excluída. No menu ⋮ de uma faixa você pode excluí-la das estatísticas.';

  @override
  String get eqPresetRock => 'Rock';

  @override
  String get eqPresetPop => 'Pop';

  @override
  String get eqPresetJazz => 'Jazz';

  @override
  String get eqPresetClassical => 'Clássica';

  @override
  String get eqPresetElectronic => 'Eletrônica';

  @override
  String get eqPresetHiphop => 'Hip-hop';

  @override
  String get eqPresetDance => 'Dance';

  @override
  String get eqPresetAcoustic => 'Acústica';

  @override
  String get eqPresetPodcast => 'Voz/Podcast';

  @override
  String get eqPresetBassBoost => 'Graves reforçados';

  @override
  String get eqUnavailableDesktop =>
      'O equalizador não está disponível no computador.';

  @override
  String get shazamNote =>
      'Aqui você encontra as músicas que compartilha do Shazam. Não há vínculo automático: no Shazam, toque em Compartilhar e escolha FreeKmusic.';

  @override
  String lcheckEntryMeta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas a verificar',
      one: '1 faixa a verificar',
      zero: '0 faixas a verificar',
    );
    return '$_temp0';
  }

  @override
  String mergedProfilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perfis',
      one: '1 perfil',
      zero: '0 perfis',
    );
    return '$_temp0';
  }

  @override
  String mergedOnDate(String date) {
    return 'Unidos em $date';
  }

  @override
  String get artistUnknownProfile => 'Perfil desconhecido';

  @override
  String get smartPreviewTitle => 'Pré-visualização';

  @override
  String smartPreviewMatches(String cards) {
    return 'Corresponde a: $cards';
  }

  @override
  String get smartPreviewEmpty => 'Nenhuma faixa corresponde às regras.';

  @override
  String get smartPreviewError =>
      'Pré-visualização indisponível. Verifique as regras.';

  @override
  String get smartPreviewLoading => 'A carregar a pré-visualização';

  @override
  String get trimSection => 'Corte';

  @override
  String get trimStart => 'Início';

  @override
  String get trimEnd => 'Fim';

  @override
  String trimHelp(String duration) {
    return 'Formato m:ss. Vazio = sem ponto. Parte reproduzida: $duration.';
  }

  @override
  String get trimRestoreWhole => 'Restaurar inteiro';

  @override
  String get trimErrFormat => 'Escreva o tempo como m:ss, por exemplo 3:50';

  @override
  String get trimErrNegative => 'O tempo não pode ser negativo';

  @override
  String trimErrPastEnd(String duration) {
    return 'Depois do fim do arquivo ($duration)';
  }

  @override
  String get trimErrTooShort => 'Restariam menos de 5 segundos';

  @override
  String get trimErrEpisode => 'Episódios não podem ser cortados';

  @override
  String get trimmedLabel => 'cortado';

  @override
  String get listenWhole => 'Ouvir inteiro';

  @override
  String get trimDroppedNotice => 'O arquivo mudou: o corte foi removido.';

  @override
  String memoryFormatTitle(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
      zero: '0 faixas',
    );
    return '$format ($_temp0)';
  }

  @override
  String get memoryFormatUnknown => 'Formato desconhecido';

  @override
  String get memoryFormatEmpty => 'Nenhuma faixa neste formato';

  @override
  String get trimErrNotFound => 'A faixa mudou ou não existe mais: não salvo';

  @override
  String get trimMenuEntry => 'Cortar início/fim';

  @override
  String trimSheetSubtitle(String title, String duration) {
    return '$title, arquivo inteiro $duration';
  }

  @override
  String get trimPlayedLabel => 'Duração';

  @override
  String trimStepBack(String field) {
    return '$field: 1 segundo para trás';
  }

  @override
  String trimStepForward(String field) {
    return '$field: 1 segundo para frente';
  }

  @override
  String get trimPreviewStart => 'Ouvir desde o início';

  @override
  String get trimPreviewEnd => 'Ouvir o fim';

  @override
  String get trimOpenEditor => 'Abrir editor';

  @override
  String get bulkTrimEntry => 'Pular início/fim…';

  @override
  String get bulkTrimClear => 'Remover corte';

  @override
  String get bulkTrimTitle => 'Pular início/fim';

  @override
  String get bulkTrimSkipStart => 'Pular os primeiros (segundos)';

  @override
  String get bulkTrimCutEnd => 'Cortar os últimos (segundos)';

  @override
  String get bulkTrimNote =>
      'Igual para todos. Faixas que ficariam com menos de 5 segundos e episódios não são alterados.';

  @override
  String get bulkTrimApply => 'Aplicar';

  @override
  String get bulkTrimCleared => 'Cortes removidos';

  @override
  String bulkTrimResult(int trimmed, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      trimmed,
      locale: localeName,
      other: '$trimmed cortadas',
      one: '1 cortada',
      zero: '0 cortadas',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped ignoradas',
      one: '1 ignorada',
      zero: '0 ignoradas',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String syncTrims(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cortes de faixas',
      one: '1 corte de faixa',
      zero: '0 cortes de faixas',
    );
    return '$_temp0';
  }

  @override
  String get highlightsSoFar => 'ouvido até agora';

  @override
  String get highlightsLongestDay => 'Dia mais longo:';

  @override
  String get shareNoQrNote =>
      'Sem código QR: a lista é longa demais para um QR legível. Usa o link.';

  @override
  String get sharedPlaylistBar => 'Playlist compartilhada';

  @override
  String get sharedTrackBar => 'Faixa compartilhada';

  @override
  String get sharedViaLink => 'Compartilhada por link';

  @override
  String sharedCountMinutes(int count, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '1 faixa',
      zero: '0 faixa',
    );
    return '$_temp0, $minutes min';
  }

  @override
  String get sharedLinkingTitle => 'Vinculando as faixas ao YouTube Music…';

  @override
  String sharedLinkingBody(int done, int total) {
    return '$done de $total. Você já pode tocar em Reproduzir.';
  }

  @override
  String sharedNotFoundTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas não encontradas',
      one: '1 faixa não encontrada',
      zero: '0 faixa não encontrada',
    );
    return '$_temp0 no YouTube Music.';
  }

  @override
  String get sharedNotFoundBody =>
      'Elas ficam na lista: tente procurá-las uma a uma.';

  @override
  String get sharedOfflineTitle => 'Você está offline.';

  @override
  String get sharedOfflineListBody =>
      'A lista está aqui, mas para ouvir e salvar é preciso rede.';

  @override
  String get sharedOfflineTrackBody =>
      'Título e artista estão aqui, para ouvir é preciso rede.';

  @override
  String get sharedLiteTitle => 'Esta versão não toca do YouTube.';

  @override
  String get sharedLiteListBody =>
      'Você vê a lista e pode copiar o link; para ouvir é preciso a versão completa do FreeKmusic.';

  @override
  String get sharedFullVersion => 'Versão completa';

  @override
  String get sharedNotFoundRow => 'não encontrada';

  @override
  String get sharedFind => 'Buscar';

  @override
  String sharedFindLabel(String title) {
    return 'Buscar $title';
  }

  @override
  String get sharedUntitledRow => 'Faixa do YouTube Music';

  @override
  String get sharedSavedBtn => 'Salva';

  @override
  String get sharedSavedNoteTitle => 'Na biblioteca.';

  @override
  String get sharedSavedNoteBody =>
      'Você encontra também offline: ficam título, artista e capa.';

  @override
  String get sharedTrackGoneTitle =>
      'Esta faixa não está mais disponível no YouTube Music.';

  @override
  String sharedTrackGoneBody(String query) {
    return 'Você pode buscar «$query» no catálogo.';
  }

  @override
  String get sharedFindCatalog => 'Buscar no catálogo';

  @override
  String sharedMoreOf(String artist) {
    return 'Mais faixas de $artist';
  }

  @override
  String get sharedOpenYtm => 'Abrir no YouTube Music';

  @override
  String get sharedOpenWebPage => 'Abrir a página';

  @override
  String get sharedInLibrary => 'Na biblioteca';

  @override
  String get sharedCheckTitle => 'Algumas faixas não puderam ser verificadas.';

  @override
  String get sharedCheckBody =>
      'O YouTube Music não respondeu. Tente de novo daqui a pouco.';

  @override
  String get sharedCheckRow => 'a verificar de novo';

  @override
  String sharedRetryLabel(String title) {
    return 'Tentar de novo $title';
  }

  @override
  String get sharedFileBar => 'Ficheiro recebido';

  @override
  String sharedFileFrom(String folder) {
    return 'Ficheiro recebido de «$folder»';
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
      other: '$count faixas.',
      one: '$count faixa.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count já estão na tua biblioteca.',
      one: '$count já está na tua biblioteca.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileNoteLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '$count faixa',
    );
    return 'O ficheiro traz também a letra de $_temp0: ficam com a playlist.';
  }

  @override
  String sharedImportedTitle(int found, int total) {
    return '$found de $total faixas prontas.';
  }

  @override
  String sharedImportedMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não foram encontradas: podes procurá-las abaixo.',
      one: 'Uma não foi encontrada: podes procurá-la abaixo.',
    );
    return '$_temp0';
  }

  @override
  String sharedFileImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faixas',
      one: '$count faixa',
    );
    return 'Playlist importada: $_temp0';
  }

  @override
  String sharedFileImportedPartial(int found, int total) {
    return 'Playlist importada: $found de $total faixas';
  }

  @override
  String get sharedFileOpen => 'Abrir';

  @override
  String get sharedFileUnreadable => 'Não é possível ler este ficheiro';

  @override
  String get sharedFileEmpty => 'O ficheiro não tem faixas';

  @override
  String get translateSaved => 'Tradução guardada';

  @override
  String get translateAgain => 'Traduzir de novo';

  @override
  String get panelsLabel => 'Painéis';

  @override
  String get lyricsEdgeHint => 'Toque ou arraste para cima para abrir';

  @override
  String get lyricsSynced => 'Sincronizada';

  @override
  String get lyricsNotSynced => 'Sem sincronização';

  @override
  String get lyricsNotSyncedNote =>
      'Esta letra não está sincronizada: deslize-a enquanto ouve.';

  @override
  String get lyricsEmptyTitle => 'Sem letra para esta faixa';

  @override
  String get lyricsEmptyHelp => 'Pode procurá-la online ou escrevê-la.';

  @override
  String get lyricsSearching => 'A procurar a letra…';

  @override
  String get lyricsSearchingHelp => 'Normalmente bastam alguns segundos.';

  @override
  String get panelServiceDown => 'Serviço indisponível';

  @override
  String get lyricsSearchFailedHelp =>
      'Não é possível procurar a letra agora. Verifique a ligação e tente novamente.';

  @override
  String get instrumentalHelp => 'Não há nada para cantar aqui.';

  @override
  String get lyricsWriteAnyway => 'Escrever uma letra mesmo assim';

  @override
  String get curiosityNever => 'Curiosidades ainda não procuradas';

  @override
  String get curiosityNeverHelp =>
      'Procura uma história sobre a música e quem a escreveu.';

  @override
  String get curiositySearching => 'A procurar curiosidades…';

  @override
  String get curiosityNone => 'Nenhuma curiosidade encontrada';

  @override
  String get curiosityNoneHelp =>
      'Não foi encontrado nada sobre a música nem sobre o artista.';

  @override
  String get curiosityFailedHelp =>
      'Não é possível aceder às fontes. Tente novamente daqui a pouco.';

  @override
  String get searchAgain => 'Procurar novamente';

  @override
  String get creditsLoading => 'A atualizar os créditos…';

  @override
  String get creditsEmpty => 'Sem créditos para esta faixa';

  @override
  String get creditsKeptHelp =>
      'Os créditos guardados continuam aqui. Tente novamente quando houver rede.';

  @override
  String get creditsPeople => 'Pessoas';

  @override
  String creditsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas',
      one: '1 pessoa',
      zero: '0 pessoas',
    );
    return '$_temp0';
  }

  @override
  String get queueFollowing => 'A seguir';

  @override
  String get queueEmptyHelp =>
      'Adicione faixas a partir da biblioteca ou de um álbum.';

  @override
  String get panelRadioEmpty =>
      'A rádio em direto não tem letra, curiosidades nem créditos.';

  @override
  String get lyricsMoreActions => 'Mais sobre a letra';

  @override
  String get lyricsMore => 'Mais';

  @override
  String get creditRoleArtist => 'Artista';

  @override
  String get creditsType => 'Tipo';

  @override
  String get creditsCopyright => 'Copyright';

  @override
  String get creditsContent => 'Conteúdo';

  @override
  String get settingsPlayerBars => 'Barras de frequência';

  @override
  String get settingsPlayerBarsHint =>
      'No player, barras ao redor da capa que acompanham a música';

  @override
  String get memorySpectra => 'Análises para as barras';

  @override
  String jamOfHost(String name) {
    return 'Jam de $name';
  }

  @override
  String get jamInviteShort => 'Convidar';

  @override
  String jamPeopleShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n pessoas',
      one: '$n pessoa',
      zero: '$n pessoa',
    );
    return '$_temp0';
  }

  @override
  String jamPlayerAddedBy(String name) {
    return 'Adicionado por $name';
  }

  @override
  String get jamStatHere => 'Toca aqui';

  @override
  String jamStatHereAnd(String names) {
    return 'e também $names';
  }

  @override
  String get jamStatNotHere => 'Não toca aqui:';

  @override
  String jamStatFrom(String names) {
    return 'o som sai de $names';
  }

  @override
  String jamStatDelay(int ms) {
    return 'atraso $ms ms';
  }

  @override
  String get jamOutputsShort => 'Saídas';

  @override
  String get jamTrackDetails => 'Detalhes da faixa';

  @override
  String get jamShareLink => 'Partilhar a ligação';

  @override
  String get jamEndForAll => 'Terminar a Jam para todos';

  @override
  String get jamWaitingSomeone => 'À espera de alguém?';

  @override
  String get jamAddSongs => 'Adicionar músicas';

  @override
  String get jamMetaLoading => 'A carregar as informações…';

  @override
  String jamTurnsOrder(String names) {
    return 'Por turnos: $names';
  }

  @override
  String jamTurnsNext(String name) {
    return 'A vez é de $name';
  }

  @override
  String get jamShuffleTogether => 'Aleatório: desligado na «Fila conjunta»';

  @override
  String get jamTogetherModesNote =>
      '«Fila conjunta»: as vezes seguem a ordem, por isso o aleatório está desligado e «Repetir» vale só para uma faixa.';

  @override
  String get jamHostTooOld => 'O anfitrião tem um app antigo: botão removido';

  @override
  String get jamSleepNote => 'Só o seu telemóvel para.';

  @override
  String jamHeartFileOf(String name) {
    return 'ficheiro de $name';
  }

  @override
  String get bgMesh => '3-4 cores';

  @override
  String get bgBlobs => 'Manchas suaves';

  @override
  String get bgWaves => 'Ondas';

  @override
  String get bgCover => 'Da capa';

  @override
  String get bgStyle => 'Estilo';

  @override
  String get bgMeshA => 'Suave';

  @override
  String get bgMeshB => 'Em faixas';

  @override
  String get bgBlobsA => 'Nuvens';

  @override
  String get bgBlobsB => 'Gotas';

  @override
  String get bgWavesA => 'Camadas';

  @override
  String get bgWavesB => 'Curvas de nível';

  @override
  String get bgCoverA => 'Cores suaves';

  @override
  String get bgCoverB => 'Capa desfocada';

  @override
  String bgColors(int count) {
    return 'Cores ($count)';
  }

  @override
  String bgColorN(int n) {
    return 'Cor $n';
  }

  @override
  String get bgAddColor => 'Adicionar uma cor';

  @override
  String get bgRemoveColor => 'Remover uma cor';

  @override
  String get bgPresetSunset => 'Pôr do sol';

  @override
  String get bgPresetLagoon => 'Lagoa';

  @override
  String get bgPresetForest => 'Bosque';

  @override
  String get bgPresetRaspberry => 'Framboesa';

  @override
  String get bgPresetPaper => 'Papel';

  @override
  String get bgPresetEmber => 'Brasa';

  @override
  String get bgCoverColors =>
      'Tiradas da capa da faixa em reprodução: mudam com a faixa.';

  @override
  String get bgIntensity => 'Intensidade';

  @override
  String get bgAnimated => 'Fundo animado';

  @override
  String get bgAnimatedHint => 'Para com as animações reduzidas';

  @override
  String get themeColorAdapted => 'adaptada para leitura';

  @override
  String get themeFaintAsMuted =>
      'em fundos coloridos é igual ao texto secundário';

  @override
  String get bgIntensityHint =>
      'Mais baixa: cores mais próximas do tema. O texto continua legível em qualquer valor.';

  @override
  String get bgAdapted => 'Adaptadas para ler bem';

  @override
  String get bgNoneAdapted => 'Nenhuma cor a adaptar';

  @override
  String bgRatio(String ratio) {
    return 'Texto secundário $ratio:1, legível';
  }

  @override
  String bgRatioDarkened(String ratio) {
    return 'Texto secundário $ratio:1, legível, cores escurecidas';
  }

  @override
  String bgRatioLightened(String ratio) {
    return 'Texto secundário $ratio:1, legível, cores clareadas';
  }

  @override
  String get statsArtistOfMonth => 'Artista do mês';

  @override
  String get statsArtistOfYear => 'Artista do ano';

  @override
  String get statsShowAll => 'Mostrar tudo';

  @override
  String get statsShowAllArtists => 'Mostrar todos os artistas';

  @override
  String get statsShowAllTracks => 'Mostrar todas as faixas';

  @override
  String get statsShowAllAlbums => 'Mostrar todos os álbuns';

  @override
  String get statsPlayedTracks => 'Faixas ouvidas';

  @override
  String get statsFewNote =>
      'Com menos de 10 reproduções aparecem apenas o tempo e as faixas. Artistas, álbuns e horas surgem a partir de 10 reproduções.';

  @override
  String get statsEmptyHelp => 'Ouve uma faixa e volta aqui.';

  @override
  String get statsTableToggle => 'Ver os dados em tabela';

  @override
  String get statsBarPrevious => 'Valor anterior';

  @override
  String get statsBarNext => 'Valor seguinte';

  @override
  String get statsLongestDay => 'Dia mais longo';

  @override
  String get statsLongestMonth => 'Mês mais longo';

  @override
  String get statsHoursTitle => 'A que horas ouves';

  @override
  String statsPeakHour(String range, String plays) {
    return '$range, $plays, mais do que em qualquer outra hora';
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
    return 'em relação a $range ($time)';
  }

  @override
  String statsSameAs(String range, String time) {
    return 'O mesmo tempo que $range ($time)';
  }

  @override
  String statsDeltaMore(String time) {
    return '$time a mais';
  }

  @override
  String statsDeltaLess(String time) {
    return '$time a menos';
  }

  @override
  String statsScaleHours(int hours) {
    return '$hours h';
  }

  @override
  String statsToday(String day) {
    return '$day (hoje)';
  }

  @override
  String statsComparedToRange(String range) {
    return 'em relação a $range';
  }

  @override
  String jamNoticeJoinTitle(String name) {
    return '$name quer entrar na tua Jam';
  }

  @override
  String jamNoticeSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pedidos para a tua Jam',
      one: '1 pedido para a tua Jam',
      zero: '0 pedidos para a tua Jam',
    );
    return '$_temp0';
  }

  @override
  String jamNoticeDesktopTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pedidos para entrar',
      one: '1 pedido para entrar',
      zero: '0 pedidos para entrar',
    );
    return '$_temp0';
  }

  @override
  String get jamNoticeOpen => 'Abrir os pedidos';

  @override
  String get jamRequestsTitle => 'Pedidos de entrada';

  @override
  String jamRequestsTitleCount(int count) {
    return 'Pedidos de entrada ($count)';
  }

  @override
  String jamRequestsCounter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pedidos de entrada',
      one: '$count pedido de entrada',
      zero: '0 pedidos de entrada',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsJoinHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Querem entrar na sua Jam.',
      one: 'Quer entrar na sua Jam.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsStartHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Querem iniciar uma Jam: a música toca neste dispositivo.',
      one: 'Quer iniciar uma Jam: a música toca neste dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String jamRequestsToStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pedidos para iniciar uma Jam',
      one: '$count pedido para iniciar uma Jam',
      zero: '0 pedidos para iniciar uma Jam',
    );
    return '$_temp0';
  }

  @override
  String get jamRequestsSee => 'Ver';

  @override
  String get jamRequestsEmpty => 'Nenhum pedido';

  @override
  String get jamRequestLan => 'Rede local';

  @override
  String get jamRequestRemote => 'À distância';

  @override
  String get jamRequestLeft => 'restantes';

  @override
  String get jamRequestEnding => 'expira em breve';

  @override
  String jamRequestExpiredAt(String time) {
    return 'Expirou às $time';
  }

  @override
  String get jamRequestRemove => 'Remover da lista';

  @override
  String jamRequestMore(String name) {
    return 'Mais sobre $name';
  }

  @override
  String jamRequestAccept(String name) {
    return 'Aceitar $name';
  }

  @override
  String jamRequestDecline(String name) {
    return 'Recusar $name';
  }

  @override
  String get jamAcceptAlways => 'Aceitar sempre';

  @override
  String get jamDoNotDisturb => 'Não incomodar por um tempo';

  @override
  String get jamAlwaysTitle => 'Entram sem perguntar';

  @override
  String get jamAlwaysRemove => 'Remover';

  @override
  String jamAskHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se for aceito, você entra sozinho. Há $count minutos para responder.',
      one:
          'Se for aceito, você entra sozinho. Há $count minuto para responder.',
      zero: 'Se for aceito, você entra sozinho.',
    );
    return '$_temp0';
  }

  @override
  String jamAskLeft(String time) {
    return 'Expira em $time';
  }

  @override
  String get jamRequestCancelled => 'Pedido cancelado';

  @override
  String get jamLooking => 'A procurar a Jam…';

  @override
  String get settingsMoreOptions => 'Mais opções';

  @override
  String settingsMoreTitle(String page) {
    return '$page: mais opções';
  }

  @override
  String get settingsAvFiles => 'Gestão de ficheiros e importação';

  @override
  String get settingsAvExceptions => 'Dados móveis: exceções';

  @override
  String get settingsAvSongData => 'Dados das faixas online';

  @override
  String get settingsAvReleases => 'Novidades e podcasts';

  @override
  String get settingsAvDownloader => 'Transferências do YouTube';

  @override
  String get settingsAvConnections => 'Ligações avançadas';

  @override
  String get mobileDataNotNeeded =>
      'As exceções não são precisas agora: já usas os dados móveis para tudo';

  @override
  String get mobileDataTurnOff => 'Desligar os dados móveis';

  @override
  String get settingsCompactHint => 'Linhas sem subtítulo';

  @override
  String get settingsReducedMotionHint => 'Para os efeitos e as animações';

  @override
  String get settingsSpinCoverReduced => 'Desligada por Animações reduzidas';

  @override
  String get showUndoHint => 'Para repor o que acabaste de mudar';

  @override
  String get karaokeUnavailable =>
      'O karaoke não está disponível neste dispositivo';

  @override
  String get iconFollowUnavailable =>
      'O ecrã principal deste telemóvel não o permite';

  @override
  String get downloadChoiceOriginal => 'Original';

  @override
  String get downloadChoiceOriginalHint =>
      'Mantém o ficheiro como está no YouTube Music, sem o converter. Melhor qualidade, ficheiros maiores.';

  @override
  String get downloadChoiceM4a => 'M4A';

  @override
  String get downloadChoiceM4aHint =>
      'Converte para M4A. Boa qualidade, ficheiros médios, abre em quase todo o lado.';

  @override
  String get downloadChoiceMp3High => 'MP3 alta';

  @override
  String get downloadChoiceMp3HighHint =>
      'Converte para MP3 de alta qualidade. Abre em qualquer leitor, ficheiros um pouco maiores que M4A.';

  @override
  String get downloadChoiceMp3Light => 'MP3 leve';

  @override
  String get downloadChoiceMp3LightHint =>
      'Converte para MP3 de qualidade mais baixa. Ficheiros pequenos, com bons auscultadores nota-se a diferença.';

  @override
  String get downloadChoiceSaveSpace => 'Poupar espaço';

  @override
  String get downloadChoiceSaveSpaceHint =>
      'O ficheiro mais pequeno possível. Serve para ouvir, não para guardar a música.';

  @override
  String get settingsSecThemeColors => 'Tema e cores';

  @override
  String get settingsSecTextLanguage => 'Texto e idioma';

  @override
  String get settingsSecMotion => 'Movimento';

  @override
  String get settingsSecBarsIcon => 'Barras e ícone';

  @override
  String get settingsSecLists => 'Listas';

  @override
  String get settingsSecMyThemes => 'Os teus temas';

  @override
  String get settingsSecSound => 'Som';

  @override
  String get settingsSecHeadphones => 'Auscultadores e Bluetooth';

  @override
  String get settingsSecPlayer => 'Leitor';

  @override
  String get settingsSecComputer => 'No computador';

  @override
  String get settingsSecExcluded => 'Faixas excluídas';

  @override
  String get settingsSecHistory => 'Histórico';

  @override
  String get settingsSecVolume => 'Volume';

  @override
  String get settingsSecFolders => 'Pastas';

  @override
  String get settingsSecStreaming => 'Streaming';

  @override
  String get settingsSecSpaceChecks => 'Espaço e verificações';

  @override
  String get settingsSecImporting => 'Importação';

  @override
  String get settingsSecSongData => 'Dados das faixas';

  @override
  String get settingsSecCharts => 'Tabelas';

  @override
  String get settingsSecDownload => 'Downloads';

  @override
  String get settingsSecOnlineData => 'Dados online';

  @override
  String get settingsSecPodcast => 'Podcasts';

  @override
  String get settingsSecMobileData => 'Dados móveis';

  @override
  String get settingsSecOtherDevices => 'Outros dispositivos';

  @override
  String get settingsSecConnection => 'Ligação';

  @override
  String get settingsSecThisDevice => 'Este dispositivo';

  @override
  String get settingsSecBackupCopy => 'Cópia de segurança';

  @override
  String get settingsSecPlaylists => 'Playlists';

  @override
  String get settingsSecOtherDevice => 'Outro dispositivo';

  @override
  String get settingsSecVersion => 'Versão';

  @override
  String get settingsSecHelp => 'Ajuda';

  @override
  String get settingsSecKeyboard => 'Teclado';

  @override
  String get audioPermissionTitle => 'Permissão para ler o áudio';

  @override
  String get crossfadeDurationTitle => 'Duração da transição';

  @override
  String get offlineListsTitle => 'Listas a manter offline';

  @override
  String get offlineSpaceUsedTitle => 'Offline: espaço usado';

  @override
  String get shuffleEveryTitle => 'Casuale+: a cada quantas faixas';

  @override
  String get ytDlpTitle => 'Programa de download';

  @override
  String get daylistSlotsTitle => 'Partes do dia';

  @override
  String settingsMoreRare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count definições pouco usadas.',
      one: '1 definição pouco usada.',
      zero: '0 definições pouco usadas.',
    );
    return '$_temp0';
  }

  @override
  String get downloadChoiceFooter =>
      'Vale para todos os downloads. Antes havia duas escolhas, «Qualidade» e «Formato», que se contradiziam.';

  @override
  String summaryTextSize(String size) {
    return 'Texto $size';
  }

  @override
  String summaryDownload(String choice) {
    return 'Download: $choice';
  }

  @override
  String get summaryMobileOn => 'Dados móveis ligados';

  @override
  String get summaryWifiOnly => 'Apenas Wi-Fi';

  @override
  String summaryBackupLast(String date) {
    return 'Última cópia: $date';
  }

  @override
  String get summaryShortcuts => 'Atalhos de teclado (só computador)';

  @override
  String summaryMemory(String size) {
    return '$size de música';
  }

  @override
  String get summaryMemoryIdle => 'Espaço ocupado pela música';

  @override
  String get summaryLogIdle => 'O que a app fez';

  @override
  String get freeSpaceHint => 'Vê o que ocupa espaço';

  @override
  String get lcheckHint => 'Duplicados, erros, faixas sem capa';

  @override
  String get qualityDownloadHint => 'Uma só escolha para qualidade e formato';

  @override
  String get settingsKwA1 => 'escuro claro noite preto modo';

  @override
  String get settingsKwA2 => 'cores personalizar criar meu tema fundo';

  @override
  String get settingsKwA3 => 'copiar salvar arquivo apagar tema mudar cores';

  @override
  String get settingsKwA4 => 'carregar abrir arquivo de tema';

  @override
  String get settingsKwA5 => 'cor destaque tom realçar';

  @override
  String get settingsKwA6 => 'transparência vidro desfoque efeito';

  @override
  String get settingsKwA7 => 'ícone launcher tela inicial';

  @override
  String get settingsKwA8 =>
      'texto grande letra tamanho ampliar ler melhor fonte';

  @override
  String get settingsKwA9 =>
      'linhas espaço mais faixas juntas densidade compacta';

  @override
  String get settingsKwA10 => 'movimento efeitos parar animações';

  @override
  String get settingsKwA11 => 'disco vinil toca-discos girar rotação';

  @override
  String get settingsKwA12 => 'idioma português inglês língua';

  @override
  String get settingsKwA13 =>
      'barras ondas tocador animação música espectro capa';

  @override
  String get settingsKwR1 => 'graves agudos som predefinição EQ';

  @override
  String get settingsKwR2 => 'transição crossfade pausas sem intervalo';

  @override
  String get settingsKwR3 => 'segundos transição duração';

  @override
  String get settingsKwR4 => 'álbum sem sobrepor';

  @override
  String get settingsKwR6 => 'sugestões recomendações mistura aleatório';

  @override
  String get settingsKwR9 => 'bloquear excluir não quero mais não gosto';

  @override
  String get settingsKwR10 => 'microfone cantar voz';

  @override
  String get settingsKwR11 => 'histórico reproduções privacidade estatísticas';

  @override
  String get settingsKwR12 => 'desfazer aviso restaurar';

  @override
  String get settingsKwR13 =>
      'normalizar nivelar faixas altas demais replaygain';

  @override
  String get settingsKwR14 => 'mudo silêncio volume zero';

  @override
  String get settingsKwR15 => 'fones carro bluetooth retomar caixa';

  @override
  String get settingsKwR16 => 'automático bluetooth confirmação fones';

  @override
  String get settingsKwI1 =>
      'pc computador bandeja segundo plano fechar janela';

  @override
  String get settingsKwI5 => 'redefinir velocidade atraso restaurar';

  @override
  String get settingsKwL1 => 'permissão acesso não vejo a música';

  @override
  String get settingsKwL2 => 'pasta de música caminho remover pasta';

  @override
  String get settingsKwL3 => 'nova pasta cartão sd';

  @override
  String get settingsKwL4 => 'atualizar procurar varredura faixas faltando';

  @override
  String get settingsKwL5 => 'streaming baixar ocupar espaço';

  @override
  String get settingsKwL6 => 'cache memória liberar';

  @override
  String get settingsKwL12 => 'áudio qualidade economizar dados';

  @override
  String get settingsKwL13 => 'memória cheia limpeza apagar';

  @override
  String get settingsKwL14 => 'duplicadas erros faixas sem capa';

  @override
  String get settingsKwL15 => 'ocultas removidas restaurar faixa';

  @override
  String get settingsKwL16 => 'etiquetas título artista id3 gravar';

  @override
  String get settingsKwL17 => 'etiquetas downloads metadados';

  @override
  String get settingsKwL18 =>
      'cópia etiquetas restaurar original desfazer alteração';

  @override
  String get settingsKwI2 => 'importar limite combinar faixas seguro';

  @override
  String get settingsKwI3 => 'importar a verificar limite';

  @override
  String get settingsKwI4 => 'redefinir valores padrão';

  @override
  String get settingsKwL7 => 'sem rede avião viagem offline';

  @override
  String get settingsKwL8 => 'favoritos listas últimas 50';

  @override
  String get settingsKwL9 => 'memória limite';

  @override
  String get settingsKwL10 => 'baixar agora';

  @override
  String get settingsKwL11 => 'apagar offline liberar espaço';

  @override
  String get settingsKwO1 =>
      'capas letras metadados baixar informações completar';

  @override
  String get settingsKwO2 => 'sucessos país região paradas';

  @override
  String get settingsKwO3 => 'capas informações automático completar';

  @override
  String get settingsKwO4 => 'letra música canção';

  @override
  String get settingsKwO5 => 'wikipedia histórias curiosidades saber';

  @override
  String get settingsKwO6 => 'deezer capas álbum';

  @override
  String get settingsKwO7 =>
      'acoustid shazam faixa desconhecida impressão digital';

  @override
  String get settingsKwO8 => 'créditos compositor produtor';

  @override
  String get settingsKwO9 => 'artistas seguir novidades';

  @override
  String get settingsKwO10 => 'avisos álbuns novos notificação';

  @override
  String get settingsKwO11 => 'artistas repetidos separar perfis';

  @override
  String get settingsKwO12 => 'episódios novos';

  @override
  String get settingsKwO13 => 'pasta cartão sd memória interna';

  @override
  String get settingsKwO14 =>
      'qualidade kbps tamanho do arquivo mp3 m4a formato';

  @override
  String get settingsKwO15 => 'yt-dlp atualizar não baixa';

  @override
  String get settingsKwO16 => 'ao mesmo tempo velocidade quantos simultâneos';

  @override
  String get settingsKwO18 => 'banda desacelerar kb/s';

  @override
  String get settingsKwO19 => 'apagar pesquisas resultados salvos';

  @override
  String get settingsKwO20 => 'playlist do dia manhã noite';

  @override
  String get settingsKwO22 => 'redefinir daylist';

  @override
  String get settingsKwO23 => 'tradução chinês karaoke modelos traduzir';

  @override
  String get settingsKwN1 => '4g 5g wifi economia de dados gigas tráfego';

  @override
  String get settingsKwN2 => 'pré-carregar faixas gigas dados móveis';

  @override
  String get settingsKwN3 => 'capas letras gigas dados móveis';

  @override
  String get settingsKwN4 => 'recomendações mistura gigas dados móveis';

  @override
  String get settingsKwN5 => 'novidades artistas gigas dados móveis';

  @override
  String get settingsKwN6 =>
      'outro celular enviar faixas sincronizar jam compartilhar';

  @override
  String get settingsKwN7 => 'ip pin código receber';

  @override
  String get settingsKwN8 => 'continuar no outro celular retomar';

  @override
  String get settingsKwN9 => 'jam amigos distantes servidor broker';

  @override
  String get settingsKwN10 => 'jam por perto bluetooth';

  @override
  String get settingsKwN11 => 'amigos jam entrada';

  @override
  String get settingsKwN12 => 'impressão digital pareamento verificar';

  @override
  String get settingsKwN13 => 'nome do celular como me veem';

  @override
  String get settingsKwN14 => 'confiáveis revogar pareados';

  @override
  String get settingsKwN15 => 'bloqueados desbloquear';

  @override
  String get settingsKwN16 => 'caixa de som bluetooth alto-falante';

  @override
  String get settingsKwB1 => 'cópia de segurança salvamento pasta';

  @override
  String get settingsKwB2 => 'salvar biblioteca exportar tudo';

  @override
  String get settingsKwB3 => 'recuperar celular novo importar restauração';

  @override
  String get settingsKwB4 => 'arquivo de playlist m3u compartilhar';

  @override
  String get settingsKwB5 => 'spotify csv carregar playlist';

  @override
  String get settingsKwB6 => 'mudança troca de celular transferir';

  @override
  String get settingsKwI6 => 'número da versão';

  @override
  String get settingsKwI7 => 'licença código aberto gpl';

  @override
  String get settingsKwI8 => 'dicionário chinês';

  @override
  String get settingsKwI9 => 'nova versão atualizar app';

  @override
  String get settingsKwI10 => 'o que mudou alterações changelog';

  @override
  String get settingsKwI11 => 'atualizações automáticas';

  @override
  String get settingsKwI12 => 'registro erros diagnóstico exportar';

  @override
  String get settingsKwI13 => 'bug erro contato';

  @override
  String get settingsKwS1 => 'teclas atalhos teclado pc computador';

  @override
  String get settingsKwMemory => 'espaço gigas limpeza esvaziar';

  @override
  String get settingsKwLog => 'erros atividade histórico';

  @override
  String get settingsKwRomanization => 'pinyin romaji letras latinas pronúncia';

  @override
  String get settingsKwLibrarySort =>
      'ordem ordenar crescente decrescente sentido';

  @override
  String get settingsKwPlaybackSpeed => 'rápido lento desacelerar acelerar';

  @override
  String get settingsSearchTry1 => 'tema';

  @override
  String get settingsSearchTry2 => 'fones';

  @override
  String get settingsSearchTry3 => 'dados móveis';

  @override
  String get settingsSearchHint => 'Pesquisar nas configurações';

  @override
  String settingsSearchNone(String q) {
    return 'Nada encontrado para “$q”';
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
    return 'Altera-se em: $where';
  }

  @override
  String get settingsSearchNeedsTrack => 'Abra uma música para alterar';

  @override
  String settingsSearchFoundAs(String word) {
    return 'Encontrado como «$word»';
  }

  @override
  String get syncSettingListSorts => 'Ordem das listas';

  @override
  String get sortName => 'Nome';

  @override
  String get sortAddedDate => 'Data de adição';

  @override
  String get sortLastPlayed => 'Última audição';

  @override
  String get sortAlbumCount => 'Número de álbuns';

  @override
  String get sortFavorited => 'Adicionados aos favoritos';

  @override
  String get sortFollowed => 'Seguidos recentemente';

  @override
  String get sortLastEpisode => 'Último episódio';

  @override
  String get sortAtoZ => 'A-Z';

  @override
  String get sortZtoA => 'Z-A';

  @override
  String get sortNewestFirst => 'Mais recentes primeiro';

  @override
  String get sortOldestFirst => 'Mais antigos primeiro';

  @override
  String get sortHighestFirst => 'Do maior para o menor';

  @override
  String get sortLowestFirst => 'Do menor para o maior';

  @override
  String searchInName(String name) {
    return 'Pesquisar em $name';
  }

  @override
  String get librarySearchEverything => 'Pesquisar em toda a biblioteca';

  @override
  String get libraryNoPermissionTitle =>
      'É precisa permissão para ler a música';

  @override
  String get libraryNoPermissionHelp =>
      'Sem ela o FreeKmusic não vê as tuas músicas. Nada é enviado para fora do telefone.';

  @override
  String get libraryAllowAccess => 'Permitir o acesso';

  @override
  String get libraryNoFolderTitle => 'Nenhuma pasta de música';

  @override
  String get libraryNoFolderHelp =>
      'Escolhe a pasta com as tuas músicas: o FreeKmusic lê-a e não copia nada.';

  @override
  String get libraryReadFailed => 'Não consigo ler a biblioteca';

  @override
  String get libraryScanTitle => 'A analisar a música';

  @override
  String libraryScanProgress(int done, int total, String folder) {
    return '$done de cerca de $total músicas, $folder';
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
  String get libraryNoAlbums => 'Nenhum álbum';

  @override
  String get libraryNoArtists => 'Nenhum artista';

  @override
  String get libraryCreatePlaylist => 'Criar playlist';

  @override
  String get playlistsFilterLabel => 'Quais playlists mostrar';

  @override
  String get playlistsAll => 'Todas';

  @override
  String get playlistsMine => 'Suas';

  @override
  String get playlistsSmart => 'Inteligentes';

  @override
  String get settingsSearchListSortHint =>
      '“Ordenar por” muda-se dentro de cada página da Biblioteca';

  @override
  String showAllOf(String group) {
    return 'Todos: $group';
  }

  @override
  String get followedNoNews => 'Sem novidades';

  @override
  String followedNewReleases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lançamentos novos',
      one: '1 lançamento novo',
      zero: '0 lançamentos novos',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwL19 => 'lixeira arquivos substituídos restaurar';

  @override
  String noResultsFor(String query) {
    return 'Nenhum resultado para “$query”';
  }

  @override
  String get genreEmpty => 'Nenhuma faixa deste género';

  @override
  String get genresEmpty => 'Nenhum género';

  @override
  String get genreSuggestedTitle => 'Sugestões online';

  @override
  String get genreMixOnTitle => 'Casuale+ ligado';

  @override
  String get genreMixOnHelp =>
      'Depois das suas faixas aparecem sugestões online, marcadas «Sugerida». Não são guardadas.';

  @override
  String get genreMixNone => 'Nenhuma sugestão encontrada para este género';

  @override
  String get searchNoMusic => 'Esta versão não procura música online';

  @override
  String get searchTopArtistsTitle => 'Os teus artistas mais ouvidos';

  @override
  String searchTop100Title(String country) {
    return 'Top 100, $country';
  }

  @override
  String get searchTop100Open => 'Abrir o Top 100';

  @override
  String get searchChangeCountry => 'Mudar de país';

  @override
  String get podcastLiked => 'Episódio entre os que gostas';

  @override
  String get podcastUnliked => 'Retirado dos que gostas';

  @override
  String get podcastLikedTitle => 'Episódios de que gosto';

  @override
  String get podcastLikedEmpty => 'Nenhum episódio com coração';

  @override
  String get podcastLikedEmptyHelp =>
      'Toca no coração de um episódio: encontra-lo aqui, mesmo que depois deixes de seguir o podcast.';

  @override
  String get podcastNotFollowed => 'Podcast que já não segues';

  @override
  String get podcastEmptyHelp =>
      'Procura por nome ou categoria, ou adiciona um programa com o endereço do seu feed.';

  @override
  String get podcastAddByAddress => 'Adicionar por endereço';

  @override
  String get podcastAddHint => 'Cola o endereço do feed (RSS) do podcast.';

  @override
  String get podcastLoadFailed => 'Não consigo ler os teus podcasts';

  @override
  String podcastFailingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts não são atualizados',
      one: '1 podcast não é atualizado',
      zero: '0 podcasts são atualizados',
    );
    return '$_temp0';
  }

  @override
  String podcastFailingHelp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Os seus endereços não respondem. Os episódios que já tens ficam.',
      one: 'O seu endereço não responde. Os episódios que já tens ficam.',
    );
    return '$_temp0';
  }

  @override
  String get podcastFeedUnreachable => 'Feed inacessível';

  @override
  String podcastRefreshProgress(int current, int total, String name) {
    return '$current de $total, $name';
  }

  @override
  String podcastNoneMatch(String query) {
    return 'Nenhum podcast seguido com «$query»';
  }

  @override
  String get podcastNoneMatchHelp =>
      'Procuro apenas nos podcasts que segues. Para encontrar outros usa Pesquisar.';

  @override
  String podcastSearchInSearch(String query) {
    return 'Procurar «$query» em Podcasts';
  }

  @override
  String podcastsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts',
      one: '1 podcast',
      zero: '0 podcasts',
    );
    return '$_temp0';
  }

  @override
  String get sortToListen => 'Por ouvir';

  @override
  String get sortEpisodeDate => 'Data do episódio';

  @override
  String get sortHeartDate => 'Data do coração';

  @override
  String get podcastWorld => 'No mundo';

  @override
  String get podcastMoreCountries => 'Mais países…';

  @override
  String get podcastCategories => 'Categorias';

  @override
  String podcastCollecting(int done, int total) {
    return 'Reunida de $done de $total países';
  }

  @override
  String podcastCollected(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reunida de $count países, atualizada $date',
      one: 'Reunida de 1 país, atualizada $date',
    );
    return '$_temp0';
  }

  @override
  String get podcastGenreFiction => 'Ficção';

  @override
  String get podcastGenreLeisure => 'Lazer';

  @override
  String get radioChange => 'Mudar';

  @override
  String get radioChangeRegion => 'Mudar de região';

  @override
  String get radioRegionWhy =>
      'Para ver as rádios da sua zona. A localização não é lida.';

  @override
  String get radioLoadMore => 'Carregar mais';

  @override
  String get radioLoadMoreFailed => 'Não consigo carregar mais';

  @override
  String radiosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rádios',
      one: '1 rádio',
      zero: '0 rádios',
    );
    return '$_temp0';
  }

  @override
  String get radioSavedSearch => 'Pesquisar rádios';

  @override
  String get radioSavedEmpty => 'Nenhuma rádio guardada';

  @override
  String get radioSavedEmptyHelp =>
      'Encontre uma rádio por nome, por género ou na sua região e guarde-a com o coração: aparecerá aqui.';

  @override
  String get radioSavedLoadFailed => 'Não consigo ler as rádios';

  @override
  String radioSavedNoneMatch(String query) {
    return 'Nenhuma rádio guardada com “$query”';
  }

  @override
  String get radioSavedNoneMatchHelp =>
      'Procuro apenas nas rádios guardadas. Para encontrar novas, use Pesquisar.';

  @override
  String radioSearchInSearch(String query) {
    return 'Pesquisar “$query” em Rádio';
  }

  @override
  String radioOnAirLine(String title) {
    return 'No ar: $title';
  }

  @override
  String get sortMyOrder => 'Minha ordem';

  @override
  String get radioSearchTooShort =>
      'Escreva pelo menos 2 caracteres para pesquisar.';

  @override
  String get historyEmptyTitle => 'O histórico está vazio';

  @override
  String get historyEmptyHelp =>
      'As músicas que ouve aparecem aqui, por dia. Podcasts e rádio não entram.';

  @override
  String get historyReadError => 'Não é possível ler o histórico';

  @override
  String get historySearchHint => 'Pesquisar no histórico';

  @override
  String historyNoResults(String query) {
    return 'Nenhuma reprodução com «$query»';
  }

  @override
  String get historyNoResultsHelp =>
      'A pesquisa abrange o título, o artista e o álbum das músicas ouvidas.';

  @override
  String historyFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count encontrados',
      one: '1 encontrado',
      zero: '0 encontrados',
    );
    return '$_temp0';
  }

  @override
  String historyStatsOf(String month) {
    return 'Ver estatísticas de $month';
  }

  @override
  String get historyLoadingMore => 'A carregar mais…';

  @override
  String get historyMoreFailed => 'Não é possível ler mais reproduções.';

  @override
  String get historyEnd => 'Estas são todas as reproduções';

  @override
  String get historyNoListens => 'Sem reproduções';

  @override
  String get historyNoListensDay => 'Nesse dia não ouviu nada.';

  @override
  String historyRepeat(int count) {
    return '× $count';
  }

  @override
  String historyRepeatLabel(int count) {
    return '$count vezes seguidas';
  }

  @override
  String get historyPrevMonth => 'Mês anterior';

  @override
  String get historyNextMonth => 'Mês seguinte';

  @override
  String get historyPrevYear => 'Ano anterior';

  @override
  String get historyNextYear => 'Ano seguinte';

  @override
  String get historyGoToMonth => 'Ir para um mês';

  @override
  String get historyOpenCalendar => 'Abrir o calendário';

  @override
  String historyWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyLegendLess => 'Menos';

  @override
  String get historyLegendMore =>
      'Mais reproduções (também os pontos sob o número)';

  @override
  String get historyDaySelected => 'escolhido';

  @override
  String get historyRemove => 'Remover do histórico';

  @override
  String get historyRemoveOne => 'Remover uma reprodução';

  @override
  String historyRemoveAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover as $count reproduções',
      one: 'Remover a reprodução',
      zero: 'Remover as reproduções',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveNote => 'Sai também das estatísticas';

  @override
  String get historyRemoveAllNote => 'Saem também das estatísticas';

  @override
  String historyRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reproduções removidas do histórico',
      one: 'Reprodução removida do histórico',
      zero: '0 reproduções removidas',
    );
    return '$_temp0';
  }

  @override
  String get historyActionFailed => 'Não foi possível. Tente novamente.';

  @override
  String get historyUndoGone =>
      'A música já não existe: a reprodução não voltou ao histórico.';

  @override
  String get logAreaAll => 'Tudo';

  @override
  String get logAreaSongs => 'Músicas';

  @override
  String get logAreaOnline => 'Online';

  @override
  String get logAreaSystem => 'Sistema';

  @override
  String get logAttention => 'A verificar';

  @override
  String get logLead => 'O que a app fez nos últimos 30 dias.';

  @override
  String get logUnknownTitle => 'Atividade desconhecida';

  @override
  String get logUnknownSub => 'escrita por uma versão mais recente da app';

  @override
  String get logNoCause =>
      'A causa não foi registada: a entrada é de uma versão antiga da app.';

  @override
  String get logNoCauseShort => 'causa não registada';

  @override
  String get logStateDone => 'Concluído';

  @override
  String get logStateFailed => 'Falhou';

  @override
  String get logStateStopped => 'Parado';

  @override
  String get logStateWarning => 'Com aviso';

  @override
  String get logStateRunning => 'Em curso';

  @override
  String get logEmptyHelp =>
      'Aqui aparecem as análises, transferências, atualizações, cópias de segurança e correções, durante 30 dias.';

  @override
  String get logLoadingMore => 'A carregar mais entradas…';

  @override
  String get logReadFailed => 'Não é possível ler o Registo';

  @override
  String get logReadFailedHelp =>
      'A base de dados não responde. O problema foi anotado no Ficheiro de diagnóstico.';

  @override
  String logAreaEmpty(String area) {
    return 'Nada em «$area»';
  }

  @override
  String get logAreaEmptyHelp =>
      'Não há nenhuma entrada deste tipo nos últimos 30 dias.';

  @override
  String get logShowAll => 'Mostrar tudo';

  @override
  String logImportsRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count importações por terminar, abrir Atividade',
      one: '1 importação por terminar, abrir Atividade',
      zero: '0 importações por terminar, abrir Atividade',
    );
    return '$_temp0';
  }

  @override
  String get logCauseTitle => 'O que aconteceu';

  @override
  String get logRetrying => 'A tentar de novo…';

  @override
  String get logRetryFailed =>
      'Não foi possível voltar a pôr a transferência na fila. Tente novamente daqui a pouco.';

  @override
  String get logRetryOld =>
      'A entrada é de uma versão antiga: pesquise a faixa novamente.';

  @override
  String get logRetryNoYoutube => 'Esta versão não transfere do YouTube.';

  @override
  String get logRetryDone => 'Já tentou de novo: veja a entrada mais recente.';

  @override
  String get logRetryBusy => 'Já em curso';

  @override
  String get logRetryAlready => 'A faixa já está no dispositivo.';

  @override
  String get logSearchSong => 'Pesquisar a faixa';

  @override
  String get logResultTitle => 'Resultado';

  @override
  String logSoResult(int confirmed, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      confirmed,
      locale: localeName,
      other: '$confirmed confirmadas',
      one: '1 confirmada',
      zero: '0 confirmadas',
    );
    return '$_temp0, $review a rever';
  }

  @override
  String get logSoToReview => 'A rever';

  @override
  String get logSoGone =>
      'A lista já não existe: o Registo só guarda o resumo.';

  @override
  String get logGiroAdded => 'O que foi acrescentado';

  @override
  String logSummaryAttention(int count) {
    return '$count a verificar';
  }

  @override
  String get logSummaryOk => 'Está tudo bem';

  @override
  String get logRetryGone =>
      'O episódio já não está disponível: volte a seguir o podcast e tente novamente.';

  @override
  String activityDownloadRetrySoon(String title, int attempt, int max) {
    return 'Download, $title, nova tentativa em breve ($attempt/$max)';
  }

  @override
  String get spectrumAnalyzing => 'A analisar';

  @override
  String get markSaving => 'A guardar';

  @override
  String get markSaved => 'Na biblioteca, toque para remover';

  @override
  String get markOnDevice =>
      'Na biblioteca e no dispositivo, toque para remover';

  @override
  String get markUserFile => 'Na biblioteca e no dispositivo';

  @override
  String get markError => 'Não foi possível guardar, toque para tentar de novo';

  @override
  String markAddRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicionar as $count músicas em falta à biblioteca',
      one: 'Adicionar $count música em falta à biblioteca',
      zero: 'Adicionar as músicas em falta à biblioteca',
    );
    return '$_temp0';
  }

  @override
  String get markRemoveFileTitle => 'Remover também o ficheiro?';

  @override
  String markRemoveFileBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count músicas estão no dispositivo. Se as remover da biblioteca, os ficheiros transferidos são apagados.',
      one:
          '$count música está no dispositivo. Se a remover da biblioteca, o ficheiro transferido é apagado.',
      zero: 'Nenhuma música no dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String get markFileKept =>
      'O ficheiro não foi removido: está a tocar ou foi alterado';

  @override
  String markWaitingStop(int percent) {
    return 'A procurar as músicas, $percent%: toque para parar';
  }

  @override
  String markNotFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas não encontradas',
      one: '$count música não encontrada',
      zero: '0 músicas não encontradas',
    );
    return '$_temp0';
  }

  @override
  String get isFavoriteLabel => 'nos favoritos';

  @override
  String get panelEpisode => 'Episódio';

  @override
  String get panelChapters => 'Capítulos';

  @override
  String get panelOtherEpisodes => 'Mais episódios';

  @override
  String get skipBack15 => 'Voltar 15 segundos';

  @override
  String get skipAhead30 => 'Avançar 30 segundos';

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
    return 'Tocando, restam $time';
  }

  @override
  String get episodeNoDescription => 'Sem descrição';

  @override
  String get episodeNoDescriptionHint =>
      'O podcast não escreveu nenhuma para este episódio.';

  @override
  String get episodeWebPage => 'Página do episódio';

  @override
  String get goToPodcast => 'Ir para o podcast';

  @override
  String get episodeNext => 'O próximo';

  @override
  String get episodeStreaming => 'em streaming';

  @override
  String episodeJumped(String time) {
    return 'Movido para $time';
  }

  @override
  String get shortcutSkipBack => 'Voltar 15 segundos (episódios)';

  @override
  String get shortcutSkipAhead => 'Avançar 30 segundos (episódios)';

  @override
  String get radioOnAirNow => 'No ar agora';

  @override
  String get radioSongOnAir => 'Música no ar';

  @override
  String get radioNoSong => 'A rádio não diz o que está tocando.';

  @override
  String get radioWait => 'Um momento';

  @override
  String get radioWaitHint => 'Assim que o som chegar, a música aparece aqui.';

  @override
  String get radioConnecting => 'Conectando…';

  @override
  String get radioLost => 'Conexão perdida';

  @override
  String radioRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'O rádio parou. Nova tentativa em $seconds segundos.',
      one: 'O rádio parou. Nova tentativa em $seconds segundo.',
      zero: 'O rádio parou. Nova tentativa em 0 segundo.',
    );
    return '$_temp0';
  }

  @override
  String radioLiveOn(String name) {
    return '$name, ao vivo';
  }

  @override
  String get panelAired => 'Acabaram de tocar';

  @override
  String get panelSimilar => 'Parecidas';

  @override
  String get radioSimilarTitle => 'Rádios parecidas';

  @override
  String radioSimilarWhy(String genre, String country) {
    return 'Mesmo gênero ($genre) e mesma região ($country).';
  }

  @override
  String get radioSimilarNone => 'Nenhuma rádio parecida';

  @override
  String get radioAiredNone => 'Nenhuma música ainda';

  @override
  String get radioAiredNote =>
      'Só o que tocou enquanto você ouvia. Fica 7 dias, só neste dispositivo.';

  @override
  String get radioAiredOff =>
      'O histórico de reprodução está desligado: nada é salvo aqui.';

  @override
  String get radioAiredClear => 'Esvaziar';

  @override
  String get radioAiredClearAsk => 'Esvaziar “Acabaram de tocar”?';

  @override
  String get radioNow => 'Agora';

  @override
  String get radioListening => 'Tocando';

  @override
  String get radioPickTitle => 'Qual música?';

  @override
  String get radioSongAlready => 'Já está na sua biblioteca';

  @override
  String get radioSearchFailed => 'A busca falhou: verifique a conexão.';

  @override
  String get radioInfo => 'Informações da rádio';

  @override
  String get genreBigPop => 'Pop';

  @override
  String get genreBigHipHop => 'Hip hop';

  @override
  String get genreBigRock => 'Rock';

  @override
  String get genreBigMetal => 'Metal';

  @override
  String get genreBigElectronic => 'Eletrônica';

  @override
  String get genreBigRnb => 'R&B e soul';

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
  String get genreBigClassical => 'Clássica';

  @override
  String get genreBigSoundtrack => 'Trilhas sonoras';

  @override
  String get genreBigFolk => 'Folk e country';

  @override
  String get genreBigReligious => 'Música religiosa';

  @override
  String get genreBigKids => 'Infantil';

  @override
  String get genreBigOther => 'Outros';

  @override
  String get genreStyleItalianRap => 'Rap italiano';

  @override
  String get genreStyleChristmas => 'Natal';

  @override
  String get genreRecheck => 'Verificar os géneros novamente';

  @override
  String get genreRecheckHelp =>
      'Volta a perguntar ao MusicBrainz e ao Discogs por todas as músicas; as tuas escolhas mantêm-se.';

  @override
  String get genreWaitOff => 'O preenchimento automático está desligado';

  @override
  String get genreWaitOffline => 'Sem rede';

  @override
  String get genreWaitIdle =>
      'À espera de que deixes a app em paz por um momento';

  @override
  String get genreWaitOtherFirst => 'Primeiro completo os outros dados';

  @override
  String get genreWaitResting =>
      'Uma fonte está a descansar, tento de novo dentro de alguns minutos';

  @override
  String get genreSourcesTitle => 'Fontes dos géneros';

  @override
  String get discogsKeyTitle => 'Chave Discogs, opcional';

  @override
  String get discogsKeyWhat =>
      'Com a chave os estilos são mais precisos, álbum a álbum, e voltam as curiosidades dos álbuns. Sem ela, a aplicação usa MusicBrainz e Apple.';

  @override
  String get discogsKeyWhere =>
      'A chave é gratuita: crie uma conta em discogs.com, abra Definições, Programadores e gere um token.';

  @override
  String get discogsOpenPage => 'Abrir a página do Discogs';

  @override
  String get discogsKeyHint => 'Cole aqui a chave';

  @override
  String get discogsKeyTest => 'Testar a chave';

  @override
  String get discogsKeyWorks => 'A chave funciona.';

  @override
  String get discogsKeyRefused =>
      'O Discogs recusou a chave. Verifique se a copiou por inteiro.';

  @override
  String get discogsKeyUnreachable =>
      'Agora não é possível verificar a chave. Tente mais tarde.';

  @override
  String get discogsRowOff => 'MusicBrainz e Apple';

  @override
  String get discogsRowOn => 'Com a chave Discogs';

  @override
  String get discogsOpenFailed =>
      'Não é possível abrir o navegador. Vá a discogs.com.';

  @override
  String get settingsKwO24 => 'discogs chave token géneros estilos musicbrainz';

  @override
  String get enrichPartGenres => 'Géneros';

  @override
  String get genresSearchHint => 'Pesquisar nos géneros';

  @override
  String genreShareOfLibrary(String tracks, int percent) {
    return '$tracks, $percent% da Biblioteca';
  }

  @override
  String get genreStylesTitle => 'Estilos';

  @override
  String genreStylesCount(int count) {
    return 'Estilos, $count';
  }

  @override
  String genreStyleClear(String style) {
    return 'Remover o filtro $style';
  }

  @override
  String get genreStylesShowAll => 'Mostrar todos os estilos';

  @override
  String get genreStyleRest => 'Outros';

  @override
  String genreStyleBar(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name, $count de $total faixas',
      one: '$name, 1 faixa de $total',
      zero: '$name, 0 faixas de $total',
    );
    return '$_temp0';
  }

  @override
  String get genreNone => 'Sem género';

  @override
  String get genreNoneHelp =>
      'Nenhuma fonte as reconheceu: toque nos três pontos de uma faixa para lhe dar um género.';

  @override
  String genreProgress(int done, int total) {
    return 'A procurar géneros mais precisos, $done de $total';
  }

  @override
  String get genreProgressHelp =>
      'Pode continuar a ouvir, a lista atualiza-se sozinha.';

  @override
  String get genreMergeGenre => 'Unir a outro género';

  @override
  String get genreMergeStyle => 'Unir a outro estilo';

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
          'As $count faixas passam para $to, tal como as que chegarem. Os ficheiros não mudam.',
      one:
          'A faixa passa para $to, tal como as que chegarem. Os ficheiros não mudam.',
      zero:
          'As 0 faixas passam para $to, tal como as que chegarem. Os ficheiros não mudam.',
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
  String get genreRenamed => 'Nome alterado';

  @override
  String get genreOriginalName => 'Voltar ao nome original';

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
      other: 'Género de $count faixas',
      one: 'Género de 1 faixa',
      zero: 'Género de 0 faixas',
    );
    return '$_temp0';
  }

  @override
  String get genreSheetNote =>
      'O ficheiro não muda; a escolha vale na app e mantém-se após as pesquisas.';

  @override
  String genreSheetStyle(String genre) {
    return 'Estilo em $genre';
  }

  @override
  String get genreStyleNone => 'Nenhum';

  @override
  String get genreStyleNew => 'Novo estilo';

  @override
  String get genreAuto => 'Voltar à escolha automática';

  @override
  String get discogsKeyKept =>
      'A chave guardada mantém-se e continua a funcionar.';

  @override
  String get genreStylePopItalian => 'Pop italiano';

  @override
  String get genreStyleFrenchRap => 'Rap francês';

  @override
  String get genreStyleItalianRock => 'Rock italiano';

  @override
  String get genreStyleBaroque => 'Barroca';

  @override
  String get genreStyleRomantic => 'Romântica';

  @override
  String get genreStyleOpera => 'Ópera';

  @override
  String get genreStyleContemporaryClassical => 'Clássica contemporânea';

  @override
  String get genreStyleClassicalPiano => 'Piano clássico';

  @override
  String get genreStyleChoral => 'Coral';

  @override
  String get genreStyleGames => 'Música de videogame';

  @override
  String get genreStyleCeltic => 'Celta';

  @override
  String get genreStyleLiturgical => 'Litúrgica';

  @override
  String get genreStyleLullabies => 'Canções de ninar';

  @override
  String get genreStyleNeapolitan => 'Canção napolitana';

  @override
  String get genreStyleItalianFolk => 'Folk italiano';

  @override
  String get genreStyleItalianLight => 'Música ligeira italiana';

  @override
  String genreRenameTaken(String name) {
    return '«$name» já existe. Para juntar os dois use «Unir».';
  }

  @override
  String get importHaveFile => 'Já tem o ficheiro?';

  @override
  String get importFormats =>
      'CSV do Exportify, TuneMyMusic, Soundiiz ou Last.fm, playlists M3U, M3U8 ou XSPF, ou o ZIP com todas as playlists.';

  @override
  String get importReading => 'A ler o ficheiro…';

  @override
  String get importFromSpotify => 'Do Spotify, com o Exportify';

  @override
  String get csvImportStep1 =>
      'Abra exportify.net: é grátis e não precisa de nenhuma app.';

  @override
  String get csvImportStepExport =>
      'Toque em «Export» junto à playlist, ou em «Export All» para ter todas num ZIP.';

  @override
  String get exportM3u8Hint => 'Para abrir noutros leitores de música';

  @override
  String get exportCsvHint =>
      'Como o Exportify, para a levar para outros serviços';

  @override
  String get exportJsonHint =>
      'Formato FreeKmusic: título, artista, duração e localização de cada faixa';

  @override
  String get exportAllHint =>
      'Um ficheiro por playlist, favoritos incluídos, todos num ZIP';

  @override
  String get releasesToListen => 'Para ouvir';

  @override
  String get releasesSeen => 'Já vistas';

  @override
  String get releaseFoundToday => 'encontrada hoje';

  @override
  String get releaseFoundYesterday => 'encontrada ontem';

  @override
  String releaseFoundDaysAgo(int count) {
    return 'encontrada há $count dias';
  }

  @override
  String releaseFoundOn(String date) {
    return 'encontrada: $date';
  }

  @override
  String homeResumeQueueLower(int n, int m) {
    return 'faixa $n de $m';
  }

  @override
  String get syncSortArtistTracks => 'Músicas de um artista';

  @override
  String daylistChangesAt(String time) {
    return 'muda às $time';
  }

  @override
  String daylistSlotOffTitle(String slot) {
    return 'O período «$slot» está desligado';
  }

  @override
  String get daylistSlotOffHelp => 'Ligue-o nas definições da daylist.';

  @override
  String daylistFewTitle(String slot) {
    return 'Poucas faixas para «$slot»';
  }

  @override
  String daylistFewHelp(int count) {
    return 'Na biblioteca há menos de $count adequadas. Mude os géneros ou os filtros deste período.';
  }

  @override
  String devicesReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos prontos',
      one: '1 dispositivo pronto',
      zero: '0 dispositivo pronto',
    );
    return '$_temp0';
  }

  @override
  String devicesOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inacessíveis',
      one: '1 inacessível',
      zero: '0 inacessível',
    );
    return '$_temp0';
  }

  @override
  String devicesStatusBoth(String ready, String offline) {
    return '$ready, $offline';
  }

  @override
  String get deviceOn => 'Ligado';

  @override
  String get deviceOnPaused => 'Ligado, em pausa';

  @override
  String devicePlayingNow(String title) {
    return 'Tocando “$title”';
  }

  @override
  String get deviceNoAnswer => 'Ligado, não responde';

  @override
  String get deviceOfflineHint => 'Ligue-o ou coloque-o na mesma rede Wi-Fi.';

  @override
  String get devicesNotPaired => 'Próximos, não emparelhados';

  @override
  String get devicesContinueThere => 'Continuar lá';

  @override
  String devicesNameAt(String name, String address) {
    return '$name, $address';
  }

  @override
  String devicesSendTo(String name) {
    return 'Enviar para $name';
  }

  @override
  String devicesSyncWith(String name) {
    return 'Sincronizar com $name';
  }

  @override
  String devicesJamWith(String name) {
    return 'Iniciar uma Jam com $name';
  }

  @override
  String devicesPairWith(String name) {
    return 'Emparelhar $name';
  }

  @override
  String get devicesInviteJam => 'Convidar quem está perto para a Jam';

  @override
  String get devicesEnterJam => 'Entrar numa Jam com um código';

  @override
  String get shareConnecting => 'A ligar…';

  @override
  String shareConnectingTo(String host) {
    return 'A ligar a $host.';
  }

  @override
  String get shareSaving => 'A guardar as músicas…';

  @override
  String syncHeadFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas sairão de “$name” neste dispositivo',
      one: '1 música sairá de “$name” neste dispositivo',
      zero: '0 música sairá de “$name” neste dispositivo',
    );
    return '$_temp0';
  }

  @override
  String syncHeadMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas sairão das playlists deste dispositivo',
      one: '1 música sairá das playlists deste dispositivo',
      zero: '0 música sairá das playlists deste dispositivo',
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
    return 'A Jam toca em $name';
  }

  @override
  String get jamVolume => 'Volume';

  @override
  String jamVolumeOf(String name) {
    return 'Volume de $name';
  }

  @override
  String get jamDelayTitle => 'Atraso de áudio';

  @override
  String jamDelayMs(int ms) {
    return '$ms ms';
  }

  @override
  String get jamDelayLess => 'Reduzir o atraso de áudio';

  @override
  String get jamDelayMore => 'Aumentar o atraso de áudio';

  @override
  String get jamDelayHelp =>
      'Se ouvir um eco entre os dispositivos, altere o atraso desta saída.';

  @override
  String devicesSilent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count não respondem',
      one: '1 não responde',
      zero: '0 não responde',
    );
    return '$_temp0';
  }

  @override
  String syncAskRemoving(int count) {
    return 'Remover $count e pedir as que faltam';
  }

  @override
  String syncHeadPlaylists(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists serão removidas deste dispositivo: $names',
      one: '1 playlist será removida deste dispositivo: $names',
      zero: '0 playlist será removida deste dispositivo: $names',
    );
    return '$_temp0';
  }

  @override
  String get syncAskFailed =>
      'Sincronização aplicada, mas não consegui pedir as músicas que faltam.';

  @override
  String get syncNotPaired =>
      'O dispositivo já não está emparelhado: nada mudou.';

  @override
  String get importDiffSameLength => 'Mesma duração';

  @override
  String get importDiffMatches => 'Confere';

  @override
  String importDiffVersion(String name) {
    return 'Versão $name';
  }

  @override
  String get importDiffOtherVersion => 'Outra versão';

  @override
  String importDiffLonger(int n) {
    return '$n s mais longa';
  }

  @override
  String importDiffShorter(int n) {
    return '$n s mais curta';
  }

  @override
  String get importWantedLabel => 'Procurava';

  @override
  String importDownloadNamed(String title, String duration) {
    return 'Descarregar $title, $duration';
  }

  @override
  String importManualNamed(String title) {
    return 'Pesquisar manualmente $title';
  }

  @override
  String importSkipNamed(String title) {
    return 'Saltar $title';
  }

  @override
  String importMoreResults(String title) {
    return 'Mais resultados para $title';
  }

  @override
  String importReviewStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas por resolver',
      one: '1 música por resolver',
      zero: '0 músicas por resolver',
    );
    return '$_temp0';
  }

  @override
  String importReviewChoose(int n) {
    return '$n por escolher';
  }

  @override
  String importReviewMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n não encontradas',
      one: '1 não encontrada',
      zero: '0 não encontradas',
    );
    return '$_temp0';
  }

  @override
  String importReviewErrors(int n) {
    return '$n com erros';
  }

  @override
  String importPlanStatus(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas escolhidas',
      one: '1 música escolhida',
      zero: '0 músicas escolhidas',
    );
    return '$_temp0';
  }

  @override
  String importPlanToCheck(int n) {
    return '$n por verificar';
  }

  @override
  String get importStatusPaused => 'Em pausa';

  @override
  String importStatusReady(int ready, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      ready,
      locale: localeName,
      other: '$ready de $total músicas prontas',
      one: '1 de $total música pronta',
      zero: '0 de $total músicas prontas',
    );
    return '$_temp0';
  }

  @override
  String importStatusActive(int n) {
    return '$n em curso';
  }

  @override
  String importStatusToFix(int n) {
    return '$n por resolver';
  }

  @override
  String importFixSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Resolver $n músicas',
      one: 'Resolver 1 música',
      zero: 'Resolver 0 músicas',
    );
    return '$_temp0';
  }

  @override
  String get importCheckedBar => 'Músicas verificadas';

  @override
  String get csvImportStartFailed =>
      'Não foi possível iniciar a transferência: tenta novamente.';

  @override
  String get csvImportSyncFailed => 'Não foi possível verificar as diferenças';

  @override
  String get importManualFailed => 'A pesquisa falhou: tenta novamente.';

  @override
  String get exportifySyncSelectAll => 'Selecionar todas';

  @override
  String get exportifySyncPickFirst => 'Escolhe as playlists';

  @override
  String exportifySyncToPickNew(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlists novas por escolher',
      one: '1 playlist nova por escolher',
      zero: '0 playlists novas por escolher',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncToPick(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n playlists por escolher',
      one: '1 playlist por escolher',
      zero: '0 playlists por escolher',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPickedNew(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total playlists novas escolhidas',
      one: '1 de $total playlists novas escolhida',
      zero: '0 de $total playlists novas escolhidas',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncPicked(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total playlists escolhidas',
      one: '1 de $total playlists escolhida',
      zero: '0 de $total playlists escolhidas',
    );
    return '$_temp0';
  }

  @override
  String exportifySyncUpToDate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n já atualizadas',
      one: '1 já atualizada',
      zero: '0 já atualizadas',
    );
    return '$_temp0';
  }

  @override
  String hiddenBack(String title) {
    return '«$title» está de novo na biblioteca';
  }

  @override
  String hiddenStatus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas ocultas da biblioteca',
      one: '1 música oculta da biblioteca',
      zero: '0 músicas ocultas da biblioteca',
    );
    return '$_temp0';
  }

  @override
  String hiddenRestoreName(String title) {
    return 'Restaurar $title';
  }

  @override
  String get dupKeeps => 'Fica';

  @override
  String get dupHides => 'Será ocultada';

  @override
  String get dupKeepThis => 'Manter esta';

  @override
  String dupKeepThisName(String name) {
    return 'Manter $name';
  }

  @override
  String detailsOf(String name) {
    return 'Detalhes de $name';
  }

  @override
  String moreActionsFor(String name) {
    return 'Mais ações para $name';
  }

  @override
  String get tagBackupsShortTitle => 'Cópias dos ficheiros';

  @override
  String tagBackupsSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias, $size',
      one: '1 cópia, $size',
      zero: '0 cópias, $size',
    );
    return '$_temp0';
  }

  @override
  String tagBackupsKept(int count, String size) {
    return 'O original de cada ficheiro reescrito. Guardam-se as últimas $count, até $size.';
  }

  @override
  String get exportifySyncNewWord => 'Nova';

  @override
  String dupNameIn(String name, String folder) {
    return '$name na pasta $folder';
  }

  @override
  String duplicatesDeleteKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ficheiros não tocados: as músicas já não estão ocultas ou as cópias mantidas já não existem.',
      one: '1 ficheiro não tocado: a música já não está oculta ou a cópia mantida já não existe.',
      zero: '0 ficheiros não tocados.',
    );
    return '$_temp0';
  }

  @override
  String get importCardProblem =>
      'Não resultou: tenta novamente ou pesquisa manualmente';

  @override
  String get importDiffOtherTitle => 'Outro título';

  @override
  String exportifySyncNothing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nada a sincronizar: $n já atualizadas',
      one: 'Nada a sincronizar: 1 já atualizada',
      zero: 'Nada a sincronizar: 0 já atualizadas',
    );
    return '$_temp0';
  }

  @override
  String importStatusToChoose(int n) {
    return '$n à espera da sua escolha';
  }

  @override
  String get duplicatesDeleteNone =>
      'Nenhum ficheiro para eliminar: a cópia mantida já não existe ou é o mesmo ficheiro.';

  @override
  String get sidebarCollapse => 'Recolher a barra lateral';

  @override
  String get sidebarExpand => 'Expandir a barra lateral';

  @override
  String get shortcutSidebar => 'Recolher ou expandir a barra lateral';

  @override
  String get shortcutQueue => 'Mostrar ou ocultar a fila';

  @override
  String get shortcutFullScreen => 'Tela cheia';

  @override
  String activityMeasure(int done, int total) {
    return 'A medir $done de $total';
  }

  @override
  String get measureNotificationText => 'Ritmo e intensidade';

  @override
  String get measureCardTitle => 'Medição de ritmo e intensidade';

  @override
  String measureCount(int done, int total) {
    return '$done de $total';
  }

  @override
  String get measureProgressLabel => 'Músicas medidas';

  @override
  String get measureNow => 'Medir agora';

  @override
  String get measureRunning => 'Medição em andamento.';

  @override
  String get measurePaused => 'Em pausa. A contagem é mantida.';

  @override
  String get measureWaiting =>
      'Começa sozinha quando o dispositivo está carregando. Você também pode iniciar agora.';

  @override
  String get measureDone => 'Todas as músicas mensuráveis já foram medidas.';

  @override
  String get measureEmpty => 'Não há músicas para medir.';

  @override
  String measureImpossible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas não podem ser medidas',
      one: '1 música não pode ser medida',
      zero: '$count música não pode ser medida',
    );
    return '$_temp0';
  }

  @override
  String get measureBadFormat => 'Formato não compatível (Opus, WebM)';

  @override
  String get measureBadFile => 'Arquivo ilegível';

  @override
  String get traitIntensity => 'Intensidade';

  @override
  String get traitVoice => 'Voz';

  @override
  String get traitLanguage => 'Idioma';

  @override
  String traitLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'Baixa',
      'medium': 'Média',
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
      'manual': 'à mão',
      'measured': 'medido',
      'deezer': 'Deezer',
      'lyrics': 'da letra',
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
      'en': 'Inglês',
      'it': 'Italiano',
      'es': 'Espanhol',
      'fr': 'Francês',
      'de': 'Alemão',
      'pt': 'Português',
      'ja': 'Japonês',
      'ko': 'Coreano',
      'zh': 'Chinês',
      'ru': 'Russo',
      'ar': 'Árabe',
      'hi': 'Híndi',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get measureIdleWait =>
      'Começa quando você deixar o celular em paz. Você pode iniciar agora.';

  @override
  String get measureIdleWaitDesktop =>
      'Começa quando você não estiver usando o computador. Você pode iniciar agora.';

  @override
  String measureUnreachable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos não estão acessíveis agora.',
      one: '1 arquivo não está acessível agora.',
      zero: '$count arquivo não está acessível agora.',
    );
    return '$_temp0';
  }

  @override
  String get settingsKwO25 => 'bpm ritmo intensidade medir';

  @override
  String get daylistPreferHint => 'basta um';

  @override
  String get daylistAvoidChip => 'Evitar';

  @override
  String get daylistTempo => 'Ritmo';

  @override
  String get daylistTempoHint => 'batidas por minuto';

  @override
  String get daylistBpmSlow => 'Lento';

  @override
  String get daylistBpmMedium => 'Médio';

  @override
  String get daylistBpmFast => 'Rápido';

  @override
  String get daylistBpmAll => 'Todos';

  @override
  String daylistBpmUpTo(int max) {
    return 'até $max BPM';
  }

  @override
  String daylistBpmFrom(int min) {
    return 'a partir de $min BPM';
  }

  @override
  String daylistBpmLowEnd(int value) {
    return '$value ou menos';
  }

  @override
  String daylistBpmHighEnd(int value) {
    return '$value ou mais';
  }

  @override
  String get daylistBpmMinHandle => 'Ritmo mínimo';

  @override
  String get daylistBpmMaxHandle => 'Ritmo máximo';

  @override
  String get daylistBpmNoLimit => 'sem limite';

  @override
  String get daylistIntensityHint => 'uma ou várias';

  @override
  String get daylistEra => 'Época';

  @override
  String get daylistLyricsLanguage => 'Língua da letra';

  @override
  String daylistIncludeBpm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir as $count músicas sem BPM',
      one: 'Incluir a música sem BPM',
      zero: 'Incluir as músicas sem BPM',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir as $count músicas sem intensidade',
      one: 'Incluir a música sem intensidade',
      zero: 'Incluir as músicas sem intensidade',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir as $count músicas sem ano',
      one: 'Incluir a música sem ano',
      zero: 'Incluir as músicas sem ano',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeVoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir as $count músicas sem dados de voz',
      one: 'Incluir a música sem dados de voz',
      zero: 'Incluir as músicas sem dados de voz',
    );
    return '$_temp0';
  }

  @override
  String daylistIncludeLang(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Incluir as $count músicas sem língua',
      one: 'Incluir a música sem língua',
      zero: 'Incluir as músicas sem língua',
    );
    return '$_temp0';
  }

  @override
  String daylistDatum(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'BPM',
      'intensity': 'intensidade',
      'era': 'ano',
      'voice': 'dados de voz',
      'other': 'língua',
    });
    return '$_temp0';
  }

  @override
  String daylistMissing(int count, String what) {
    return '+ $count sem $what';
  }

  @override
  String daylistIncluded(int count, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'incluídas $count sem $what',
      one: 'incluída 1 sem $what',
    );
    return '$_temp0';
  }

  @override
  String get daylistNoneMissing => 'nenhuma excluída por falta de dados';

  @override
  String daylistSuitable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'músicas adequadas',
      one: 'música adequada',
    );
    return '$_temp0';
  }

  @override
  String get daylistSuitableOpen => 'abrir a lista';

  @override
  String daylistTooFewNow(int min) {
    return 'Poucas demais: são precisas $min, a daylist não é criada.';
  }

  @override
  String get daylistOneNotEnough => 'Retirar um só filtro não basta.';

  @override
  String daylistFilterName(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'tempo': 'Ritmo',
      'intensity': 'Intensidade',
      'era': 'Época',
      'voice': 'Voz',
      'other': 'Língua',
    });
    return '$_temp0';
  }

  @override
  String daylistWithout(String name, int count) {
    return 'Sem $name: $count';
  }

  @override
  String get daylistDrop => 'Retirar';

  @override
  String daylistMeasured(int done, int total) {
    return 'Medidas $done de $total';
  }

  @override
  String get daylistCopy => 'Copiar de outra faixa';

  @override
  String daylistCopyNote(String slot) {
    return 'Substitui géneros, evitados e filtros de $slot. A hora, a quota e o ligado ficam.';
  }

  @override
  String get daylistCopyOff => 'desligada';

  @override
  String get daylistAllGenres => 'Todos os géneros';

  @override
  String daylistFilterIntensity(String list) {
    return 'intensidade $list';
  }

  @override
  String daylistFilterEra(String list) {
    return 'anos $list';
  }

  @override
  String daylistAnd(String head, String last) {
    return '$head e $last';
  }

  @override
  String get daylistNoSuitable => 'Nenhuma música adequada';

  @override
  String get daylistNoSuitableHelp =>
      'Alargue os filtros ou os géneros do período.';

  @override
  String get traitsEditTitle => 'Corrigir ritmo, voz e idioma';

  @override
  String traitsSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n músicas escolhidas',
      one: '$n música escolhida',
      zero: '0 músicas escolhidas',
    );
    return '$_temp0';
  }

  @override
  String get traitsBpmField => 'Ritmo (BPM)';

  @override
  String get traitsDouble => 'Duplicar';

  @override
  String get traitsHalve => 'Reduzir à metade';

  @override
  String get traitsLangTwo => 'Idioma, no máximo dois';

  @override
  String get traitsBackToAuto => 'Voltar ao automático';

  @override
  String get traitsAutomatic => 'Automático';

  @override
  String get traitsKeep => 'Não alterar';

  @override
  String get traitsDiffer => 'Valores diferentes';

  @override
  String get traitsUnknown => 'Desconhecido';

  @override
  String get traitsBpmError => 'Escreva um número entre 30 e 300';

  @override
  String get traitsSaveFailed => 'Correção não salva, tente novamente';

  @override
  String traitsSaveMany(int n) {
    return 'Salvar em $n';
  }

  @override
  String syncTraits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n correções de ritmo, voz e idioma',
      one: '$n correção de ritmo, voz e idioma',
      zero: '0 correções de ritmo, voz e idioma',
    );
    return '$_temp0';
  }

  @override
  String get backgroundEnrich => 'Continuar em segundo plano';

  @override
  String get backgroundEnrichHint =>
      'Sem limites a carregar, com bateria até aos 50%.';

  @override
  String get backgroundEnrichNever => 'Última vez em segundo plano: nunca';

  @override
  String backgroundEnrichLast(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count músicas completadas',
      one: '1 música completada',
      zero: '0 músicas completadas',
    );
    return 'Última vez em segundo plano: $when, $_temp0';
  }

  @override
  String get logChipBackground => 'App em segundo plano';

  @override
  String get settingsKwO26 =>
      'segundo plano ecrã desligado carregar bateria notificação';

  @override
  String get themeWallpaper => 'Papel de parede do PC';

  @override
  String get themeWallpaperHint =>
      'Segue as cores do papel de parede do computador';
}
