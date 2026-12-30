# Prossimi lavori (backlog, riordinato il 12 dic 2026)

Solo ciò che è ancora aperto, per area (le stesse di [`architettura/`](architettura/00-panoramica.md)). Le voci fatte o chiuse sono nella storia (`storico/`, `storico/PROGRESS.md`). Una voce che diventa lavoro vero diventa una fase in `docs/fasi/`.

## Debito da «Regole su dispositivo» (fase 178)

- `device_inventories` e `device_tracks` finiscono nel backup con la copia completa del DB (`VACUUM INTO`) come `offline_files`: escluderle o svuotarle nella copia (e per `offline_files`).
- Il confronto di 20000 `TrackRef` dell'inventario gira sul thread UI (≈ 0,8 s su desktop): spostarlo in un isolate se sul telefono si sente.

## Dopo il refactor «desktop-e-coerenza» (chiuso il 25/11, D-748)
- **RSS della griglia**: dopo il giro della libreria (2263 album) 778 MB contro la soglia di 680 (partenza 618). Dalla 156 la Libreria desktop parte in griglia: limitare `imageCache` sul desktop o decodificare le copertine della griglia a dimensione ridotta (`cacheWidth`), poi rimisurare (161.1).
- **Menu al clic destro più ricco**: il mockup ha «Riproduci ora», «Riproduci dopo», le scorciatoie a destra e il sottomenu di «Aggiungi a playlist»; oggi il menu ha le voci del foglio (155). Album e playlist hanno menu minimi.
- **Daylist desktop**: i brani suggeriti online restano righe senza colonne; mancano l'intestazione a mosaico e i chip delle fasce del mockup (157.5).
- **Daylist aperta e brano eliminato** (17 dic, prova sul Redmi): dopo aver cancellato un file e riscansionato, la pagina tiene la riga e il conteggio vecchi fino al riavvio; «Salva come playlist» lo salta già.
- **Statistiche desktop**: i quattro numeri del mockup richiedono dati per periodo che l'app non ha (157.5).
- **Player a tutto schermo**: confermare a vista il layout senza barra laterale né barra del player (161.3).
- **Test instabili sotto carico**: `performance_lists_test` («in a background isolate…») e `daylist_provider_test` («the slot changes while the app runs…»).
- **Golden sensibile al tempo**: `desktop_100_home.png` e `desktop_w1000_home.png` possono cambiare per il tempo del player (0:00/0:01).
- **CI**: il job `check` dura ~21 min di test più i test JVM Android; `timeout-minutes` portato a 45 (#247).

## Dalla grande revisione (fasi 135-147)
Rinvii di codice delle review e delle schegge, per area; ogni voce rimanda alla fase di origine in `storico/`. Le prove su telefono ancora da fare sono in [`handoff.md`](handoff.md), «Tocca a te».

### Riproduzione e coda
- **Mix senza risultati muto** (28 nov, fase 164): pagina genere e playlist intelligente, se nessun seme si risolve su YouTube Music o le radio non danno nulla il mix finisce con `off == null`: niente righe, niente scritta, niente log. Proposta: `GenreMixOff.empty` con una scritta «nessun brano simile trovato» (6 lingue) e un `AppLog.i`; aggiornare il test «a radio that fails ends with… off null».
- **Riquadro Radio del Riprendi**: se la stazione suona già il tocco la riavvia (`playStations`); Android Auto mette il contesto a null (in `CodecoreAudioHandler`, il ramo di ricerca `search()`), quindi radio e album avviati dall'auto compaiono come «Brano» ([fase 142](storico/fasi/fase-142-riprendi-a-griglia.md)).
- **Griglia del Riprendi a 3 colonne**: la soglia è sul blocco (560 dp), su desktop serve una finestra di circa 1324 dp: rivedere la soglia o documentarla ([fase 142](storico/fasi/fase-142-riprendi-a-griglia.md)).
- **Riquadro Daylist** visibile per 90 giorni anche quando la daylist non può partire (`daylist_providers.dart`, ritorno silenzioso in `start`): nasconderlo o avvisare ([fase 142](storico/fasi/fase-142-riprendi-a-griglia.md)).
- **Log `discovery: socket error | Network is unreachable`** ogni 2 s su Android offline ([fase 142](storico/fasi/fase-142-riprendi-a-griglia.md)).

### Online e modelli
- **`SeparationService.deleteModels`**: finestra fra la cancellazione e un `request()` in arrivo (separazione che parte dopo `await _last`): ricontrollare `_activeKey` in ciclo o contare la separazione nella sezione esclusiva ([fase 144](storico/fasi/fase-144-modelli-e-dizionari.md)).
- **Test di contratto app↔Worker**: oggi solo i limiti; aggiungere 201 con `url`, 504 incerto, 429 e le chiavi della richiesta (`title`, `body`, `version`) ([fase 144](storico/fasi/fase-144-modelli-e-dizionari.md)).
- **Cancellazione di molte lingue di traduzione**: ogni `delete` rilegge le 20 lingue da ML Kit; se pesa, una sola lettura per selezione ([fase 144](storico/fasi/fase-144-modelli-e-dizionari.md)).

### Condivisione esterna
- **Importazione dal link**: spostare ricerca, `_busy` e `saveToLibrary` da `lib/ui/shell/shared_collection_import.dart` a un provider accanto a `saveToLibrary`; valutare `innerTube.songOf(id)` al posto di `yt.search(url)` ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **«Condividi…» di `online_album_screen.dart` e `online_playlist_screen.dart`** copia ancora il link negli appunti: portarlo al foglio di sistema (D-677) con testo da id ed etichette, poi togliere `shareMenu` dagli ARB; stesso costruttore per il brano online del menu ⋮ (oggi una `Track` finta) ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **Test di contratto** fra `kSharePageUrl`, manifest (host e percorsi), `IncomingBridge.kt`, `docs/site/fragment.js` e `index.html` (anche `kReleaseRepo`); test che `encodeShareFragment` riproduce i vettori positivi ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **`shortTitle`/`openSearchWith`** in un file neutro della shell, taglio per caratteri (`characters.take`) e non per unità UTF-16; «Senza titolo» del frammento localizzato dal chiamante ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **Menu ⋮**: un `shortcut:` sul perché l'host è statico (deve stare sotto il Navigator di radice) ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **m3u8 e pagina**: cancellare l'm3u8 a fine condivisione; su desktop negli appunti il testo leggibile e non `#EXTM3U`; CSP della pagina senza `unsafe-inline` (script in `main.js`); in `IncomingBridge.kt` controllo del percorso e un tetto a `pendingTexts` ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **Brano singolo da link senza rete**: Cerca mostra tre messaggi di rete e resta in errore finché non si preme Riprova ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- `share()` calcola il link una volta e lo passa. (fase 149, review di architettura)
- Helper `ytMusicWatchUrl` e riuso di `youtubeMusicSearchUri`. (fase 149, review di architettura)
- `toM3u8` con `urlOf` al posto di `shareM3u8Body`, `_clip` con `oneLine`. (fase 149, review di architettura)
- Riempire `tracks.video_id` dall'indice dei download una volta e togliere `downloadedId`. (fase 149, review di architettura)
- Icone delle novità in una sola fonte. (fase 149, review di architettura)
- `showAdaptivePage` comune e URL della release da una funzione. (fase 149, review di architettura)
- `WhatsNew` restituisce `(version, url, ReleaseNotes)`. (fase 149, review di architettura)
- La snackbar d'aggiornamento resta persa per quel giorno se si apre la pagina novità. (fase 149, review di architettura)
- Negli asset solo i `*.md` di versione. (fase 149, review di architettura)

### Sync, backup e Jam
- **Prove sul Redmi ancora da fare** per le fasi 166 (playlist come playlist), 168 (coda karaoke dai brani simili) e 169 («Casuale su tutto» mai spento).
- **Dialogo delle parti**: mostra solo il numero della parte, non il totale dei brani della playlist.
- **Parità al millisecondo**: due modifiche della stessa playlist con lo stesso `updatedAt` su due dispositivi non convergono (1 caso su 300 nel fuzz a passo 0): spareggio deterministico, per esempio l'uuid del dispositivo ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **`GET /sync/collections`** rimanda ogni volta gli ultimi 20000 ascolti e tutti i tombstone (13 MB in circa 2 s): un `since` futuro richiede di tornare a un POST, perché la firma non copre la query ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **`hasFile`** viene dall'indice dei download in memoria; i cuori su brani che qui sono file non viaggiano. Annullare un cuore messo per sbaglio lascia un tombstone `favoriteStream` datato adesso (caso accettato) ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **R2**: l'anteprima si calcola con `apply` in una transazione annullata, o con un helper `olderThan` comune (la precedenza è ripetuta in 7 punti). **R9**: dividere o rinominare `PlaylistSyncRepository` (`DeviceSyncRepository`) e riusare `_chunks`. **R10**: `StreamEntry` su `StreamOffer`, costanti di protocollo fuori da `tables.dart`. **R11**: `_drop` di una playlist importata ripulisce le prefs `importDownloadToo.<id>`. **R12**: `apply` restituisce i conteggi reali per il messaggio finale. **R13**: togliere i test doppi ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **`ShareHub.planPlaylistSync`** (caseInsensitive, keepTexts, recordHistory) resta senza test diretto: limite accettato, i pezzi sono coperti da `sync_two_devices_test` e `sync_transport_test` ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).

### Dalle sezioni «Da allineare», «Da riprendere», «Da sapere» delle fasi 140-146
Ancora aperte (verificate nel codice il 24/11):
- **`autofocus: true` nei campi dei dialoghi** (D-667): `prompt_name.dart:61`, `pairing_dialogs.dart:79`, `move_to_album_dialog.dart:98`, `jam_remote_settings.dart:187`; decidere se D-667 vale anche lì ([fase 141](storico/fasi/fase-141-collezioni.md)).
- **Stato del brano calcolato in più modi**: `inLibraryOfProvider` (`library_add_providers.dart:19`, usato in `jam_save.dart`) e `entryInLibrary` (`track_actions.dart:101`) accanto a `trackStateProvider`; `_onlinePrefix` copiato in `track_state_providers.dart:24` invece di un helper di `online_entries` ([fase 140](storico/fasi/fase-140-streaming-per-prima.md)).
- **Riga orfana di `followAlbumKey`**: se entrambi gli album erano preferiti resta la riga con la chiave vecchia (`shortcut:` in `favorite_collections_repository.dart:56`, filtrata in lettura); i preferiti di album spariti restano nel DB e nel backup: potarli o mostrarli ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **Preferiti di collezione nella sync**: `_mergeFavoriteCollections` scarta i preferiti di playlist il cui uuid non c'è ancora; chiavi non trasferibili (`unknown|<cartella>`, chiavi per brano); `FavoriteCollectionData.tryParse` limita la lunghezza della chiave (`kMaxKeyLength`) ma non il numero di voci per la LAN: da verificare ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **`ci.yml`, «Detect documentation-only change»**: `docs/*` conta come sola documentazione, quindi una PR che tocca solo `docs/site/` salterebbe la CI; la pagina ha ancora `script-src 'unsafe-inline'` ([fase 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **Menu ⋮** (`track_actions.dart`): host persistente unico al posto dell'`OverlayEntry` per ogni menu e di `hostX ?? callerX`; «Libera spazio» che compare a menu già aperto (aspettare `pristine()` prima del foglio); menu del brano che suona con voce online legata a una riga salvata ([fasi 140, 141, 145](storico/fasi/fase-145-condivisione-esterna.md)).
- **Indice dei download**: I/O sincrono (`pathForKey` → `existsSync`, `pruneGone`) nel thread UI ([fase 140](storico/fasi/fase-140-streaming-per-prima.md)).
- **Fusioni di riga**: `demoteToStream` e `rekeyStream` scartano l'id restituito da `mergeStreamRow` e riallacciano tramite la callback `onMerged`; meglio un record (`moved`, `gone`) e un solo percorso per `replaceQueueId` ([fasi 143 e 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **Import**: preferenze iniettate in `PlaylistImportService` e parametro `streaming` ormai morto (D-665); `OnlineSelectionScope` doppio nella pagina album ([fase 140](storico/fasi/fase-140-streaming-per-prima.md)).
- **Un solo ingresso per salvare righe in streaming da fuori** (backup, LAN, Jam, import), con `StreamOffer` che porta `albumBrowseId` e `addedAt` ([fase 146](storico/fasi/fase-146-sincronizzazione-dispositivi.md)).
- **Contratto app↔Worker** oltre i limiti: vedi la voce in «Online e modelli» ([fase 144](storico/fasi/fase-144-modelli-e-dizionari.md)).
- **`SectionHeader` fuori da una superficie** e `activity_log_screen.dart:378` (`cc.bg` senza backdrop): da decidere caso per caso (D-687) ([fase 142](storico/fasi/fase-142-riprendi-a-griglia.md)).
- **Test deboli**: `create_flows_test.dart:~53` (flag `autofocus`, basta il focus effettivo).

Già fatte (nominale): test `node` del Worker in CI e test di contratto dei limiti (144), `CcDims.sheetMaxWidth`, `ShrinkingHeader` senza `ClipRect`, `LogEntryCard.onHow` `required`, doppia barra su desktop (`AlphaScroller` con `scrollbars: false`), focus di «Cerca» sul clic della barra laterale su desktop, `albumBrowseId` conservato in `mergeStreamRow`, `PlayContextKind.fromIndex`, chiavi `importDownloadToo.*` fuori da backup e sync, `autofocus` del foglio `jam_remote_sheets`, `cc.bg` delle testate elencate in 141, `LibraryAdder.add` con `tag`.

## Dalla revisione di architettura delle fasi 162-169 (28/11)
- **Un solo «Home bloccata»**: il controllo «il casuale della Home non si spegne» è scritto in 6 punti (`player_providers.dart`, `shuffle_plus_providers.dart`, `shuffle_button.dart`); un `homeLocked()` sul PlayerController li sostituisce.
- **Pulizia delle impostazioni alla cancellazione di una playlist** nei `PlaylistOps.delete`/`deleteSmart`, non nell'interfaccia con chiavi scritte a mano (`playlist_detail_screen.dart`, `smart_playlist_screen.dart`, che ripetono `PlaylistShuffleKey.storeKey`).
- **Parti delle playlist grandi**: `PlaylistParts` dipende da 7 chiamate di `ShareHub` e 2 agganci di `OfferService`; meglio che `OfferService` emetta i cambi di stato e il tracker si iscriva (una chiamata dimenticata su un percorso nuovo blocca un trasferimento).
- **Esenzione dai limiti** in `offers.dart`: legge i campi della playlist a mano, prima della validazione del corpo; un'offerta esente con playlist poi rifiutata entra come offerta normale fuori dai limiti (rischio basso, solo dallo stesso mittente). Usare `OfferPlaylist.tryParse`.
- **Pausa 429 del karaoke**: i tre campi `cooldown` (`similar_queue.dart`, `player_providers.dart`) sembrano doppi rispetto a quella di `SmartSearch`; verificare che un 429 della ricerca solo video passi da `_fail`, poi toglierli (insieme a «Budget e pausa 429»).
- **PlayerController** (1100 righe, ~25 callback iniettati, 3 nuovi per il karaoke): raccogliere quelli del karaoke in un oggetto `KaraokeRadio`; i rami `swap == null` di `SimilarQueue` come piccola strategia.
- **Liste miste**: `smart_playlist_screen.dart` importa gli helper da `search/genre_screen.dart`; spostarli in `ui/widgets/mix_list.dart`.
- **Righe ombra create in due modi**: `received_playlist.dart` e `backup_merge.dart` divergono sul caso episodio; `saveToLibrary` ripete `createWithStreams` a mano. Codice morto: il parametro `ref` inutilizzato di `pickPlaylist` (`playlist_picker.dart`).

## Libreria e dati
- **Database più nuovo dell'app** (6 nov, fase 88): se si installa sopra un APK più vecchio, drift chiama `onUpgrade(from > to)`, salta le migrazioni e abbassa `user_version`; al prossimo aggiornamento le migrazioni ripartono su colonne già presenti e l'app va in crash. Rimedio: una guardia `from > to` in `onUpgrade`/`beforeOpen` di `app_database.dart`, con un messaggio chiaro. Il ripristino è già protetto (88.5b).
- **`m.createIndex` prima della v15 senza IF NOT EXISTS** (6 nov): dopo un ritorno a una build più vecchia e un nuovo aggiornamento l'avvio fallisce. Rimedio: un helper unico per gli indici con IF NOT EXISTS.
- **Una sola chiave per «stesso brano»** (6 nov): `LibraryIndex` e `LibraryOverlap` usano `libraryTitleKey` più le parole dell'artista; `TrackResolver`, `SeedIndex.keyOf`, `import_diff` e `playlist_import_service` usano `matchTitleKey` più l'artista principale. Unificarle evita che la sincronizzazione delle playlist riaggiunga un brano già collegato.
- **Credito annidato troppo largo** (6 nov): «Prince» contro «Prince Royce», stesso titolo e durata entro 5 s, risulta posseduto (raro). Rimedio: l'artista più corto deve essere prefisso dell'altro e avere almeno 2 parole non comuni.
- **Remaster con live** (6 nov): «Song (Remastered Live)» e «Song - 2011 Remaster - Live» coincidono con «Song» perché `_remasterGroup`/`_remasterTail` in `matchTitleKey` tolgono anche «Live».
- **Parentesi non chiuse** (6 nov): «Song (Deluxe Edition» non viene ripulito (falso negativo, innocuo).
- **Cache dei paesi divisa** fra la closure di `watchByRules` e `_watchWithCountries` (6 nov, bassa). Rimedio: una `CountryArtistsCache` in `rule_country.dart`.
- **Nomi paralleli della chiave artista** (6 nov): `artistCountryKey` → `ArtistInfoRepository.keyOf` → `artistKey`; `_artistKey` di `stats_queries.dart` è un'altra chiave (minuscole ASCII come `lower()`). Rimedio: rinominarla `_libraryNameKey` e togliere gli alias.
- **`spellingsOf`** fa `SELECT DISTINCT artist` su tutta la tabella a ogni apertura della pagina artista e vive in `services/library/rules` ma lo usa il repository (6 nov). Rimedio: spostarlo in `data/repositories` con una cache come `libraryIndexProvider`; `artistAllSongsProvider` legge i brani locali una volta sola.
- **SQL della copertina automatica ripetuto** in `memory_queries.dart` e `playlist_repository.dart` (7 nov, fase 103): una costante condivisa.
- **`FollowRepository.watchNames`** ricostruisce tutta la mappa nomi a ogni scrittura su `artist_lookups`/`followed_artists` (Artisti uniti si ridisegna durante l'arricchimento). Rimedio: limitarla agli ID uniti o «diversi», o `.distinct`.
- **Rilettura dei generi ferma mentre suona** (D-390): per chi ascolta quasi sempre può non finire mai. Rimedio: dopo N giorni leggere a basso ritmo anche durante la riproduzione.
- **Dopo «Elimina dal dispositivo»** `files/downloads.json` tiene la voce del brano cancellato (10 nov, scheggia 116): capire se si pulisce da sola, altrimenti toglierla alla cancellazione.
- **Orfani di testi** (7 nov): `unsyncedLyrics`, `manualRomanization`, `handWrittenLyrics` non vengono mai potati (solo crescono); l'unione dei doppioni (`duplicate_repository._mergeTrackFields`) sposta il testo senza traslitterazione a mano né segni.

## Riproduzione e coda
- **Crossfade sul Mi A3 (Android 11)** (27 ott): dopo alcuni cambi `AudioEffect: set/get parameter error` e il cambio ripiega sul caricamento normale (gap ~530 ms). Da capire con un log del player (fase 57, «Note»).
- **Pausa a volume zero in secondo piano** (10 nov): il tasto «volume su» la fa ripartire solo entro circa 2 s, poi Android lo manda alla suoneria. Valutare se tenere attiva la sessione multimediale più a lungo, o scriverlo nella descrizione dell'impostazione.
- **Scatti dopo la fase 113** (`refactor/coda-e-libreria/misure.md`, «Dopo la 113»): «Apri album» 11 → 17 %, «In riproduzione» 2,4 → 5–6 %, «Pallino schede» 7 → 9–10 % rispetto a prima-107. Profilare (`flutter run --profile`, DevTools) il titolo che scorre in Now Playing, i listener nuovi della radice e la pagina album.
- **`queueProvider`** combina indice, chiavi e `userAhead` letti dal vivo con una lista asincrona: per qualche ms può non combaciare; `queueTracks` scarta gli id che non trova e sfasa l'indice. Più robusto: uno snapshot `(tracks, keys, currentIndex, userAhead)`.
- **`_settle`** ricostruisce una mappa e due liste grandi quanto la coda a ogni next/jumpTo/move/previous mentre il blocco non è vuoto. Rimedio: via veloce se `_user` sta già subito dopo il corrente.
- **Shuffle+**: arrivo per (id, `currentFromUser`) non distingue due copie dello stesso id di fila (chiave della voce da `ShuffleHost`); `currentFromUser` non è salvato (dopo un riavvio un corrente nato dal blocco conta una volta); il controller ha ancora il suo giro radio (`_take`/`_fill`), non passa da `RadioFill`.
- **Blocco «in coda»**: `playQueue(keepUser)` suona due volte un brano toccato che sta anche nel blocco; in `move` una voce del blocco non si può lasciare come prima sotto «Poi».
- **`listPlayingProvider`** copia `sourceIds`, fa `listEquals` e calcola gli hash dell'intera sorgente per ogni pill visibile a ogni evento della coda. Rimedio: tenere l'hash della sorgente nel controller. **`listKeyOf`** usa il contenuto: aggiungere un brano a una playlist azzera la sua modalità Casuale (le chiavi non sono salvate); `_modeOf` in `shuffle_button.dart` → `listShuffleModeProvider(key)`.
- **`player_providers.dart`** (1039 righe) ha un ciclo d'import con `shuffle_plus_providers`. Rimedio: estrarre `SimilarSession` in `services/shuffle_plus/`, spostare `similarFillProvider`/`libraryMatchIdProvider` in `similar_providers.dart`, `playFromSearchNotice`/`playFromSearchAndOpen` in un file di Cerca. Doppia logica «id locale»: `_idOf` e `_similarId` (un parametro su `_idOf`).
- **File da spezzare** (rinviato, rischio medio senza guadagno di comportamento): `play_queue.dart`, `queue_sheet.dart`, `shuffle_plus_controller.dart`.
- **Simili da Cerca**: un brano della libreria senza abbinamento sicuro su YouTube Music (`SeedResolver`, esito negativo in `SeedIndex`) dà «Nessun brano simile» anche con la rete; ripiego su un seme dal primo risultato o «Brano non trovato su YouTube Music».
- **Brani dell'artista in libreria da due fonti**: scaffale «Dai tuoi» e `LibraryOverlap` per una sola grafia (`watchArtistTracks`), Play/Shuffle per tutte (`tracksOfArtist`); `artistAllSongsProvider` rifà la mappa titolo → brano. Rimedio: `watchArtistTracks` per chiave con `spellingsOf` e `LibraryOverlap.trackFor(r)`.
- **Copia di `audio_service` in `third_party/`** (16 nov, review della fase 123): con `dependency_overrides` né `pub outdated` né la CI dicono quando esce una versione nuova (correzioni per Android 14/15 perse in silenzio). Rimedio: uno step o uno script che confronta la versione della copia con l'ultima su pub.dev e avvisa; una riga nelle Trappole di `architettura/riproduzione-e-coda.md`.
- **Stato pubblicato dopo la Jam** (16 nov, review della fase 123): `attachRemote(null)` pubblica `ready` fisso invece di ricavarlo dal player locale come fa l'ascolto del backend (seconda copia della mappatura); anche i `_publish(playbackState.value.processingState)` dopo il parcheggio possono ripubblicare un `idle` vecchio per un attimo. Rimedio: un `_localProcessing()` unico. Da allineare anche D-610 («30 minuti anche in Jam») con D-589 e il codice (non in Jam).

- **Review di fine fase 125 (libreria in streaming)** (16 nov): (a) «cosa suona senza rete» è calcolato in due posti (`_availableIndex`/`_nextFile` nel gestore e `queueOfflineOutProvider`) e divergono sugli episodi http; `_availableIndex` legge il DB voce per voce a ogni salto. Rimedio: un predicato condiviso. (b) Il controllo «modo streaming» è ricopiato in 5 punti della UI e il filtro delle righe del backup è doppio (`backup_queries.dart`, `backup_service.dart`). Rimedio: `isStreamingModeProvider` e `isBackupRow`. (c) `StreamPreparer` ha 4 callback di rete e `_skipBack` è un campo del gestore. Rimedio: `_skipBack` come parametro di `_loadCurrent`. (d) Per la fase 126: la chiave della cache non contiene la qualità, quindi dopo un cambio di qualità si suona il file vecchio.

## Online (arricchimento, testi, riconoscimento, link, podcast, radio)
- **Ricerca per ISRC su YouTube Music poco utile** (17 dic): `InnerTubeClient.searchSongs(<ISRC>, limit: 3)` su 6 codici dà spesso brani estranei in testa e il brano giusto solo a volte, secondo o terzo (prova a mano sul PC). Nessun import sbagliato: `_byIsrc` (`row_search.dart`) verifica titolo, artista e durata. Resta una richiesta in più per riga: misurare su un CSV vero quante volte decide e, se quasi mai, toglierla.
- **Budget e pausa 429 scritti a mano** fuori da `budgetedYtm` (6 nov): `YtmPodcasts._guarded` (con attesa), `_askCard`/`_fail` di `smart_search`, `second_opinion_providers.dart`. Rimedio: variante con attesa e `tripIfRateLimited(cooldown, e)`. Restano aperte di proposito le pagine degli alias fuori dal budget (D-465) e la chiave propria di `mergeArtistShelves`. `YtmPodcasts._guarded`: `acquire()` attende fino a 60 s senza dirlo all'utente.
- **`mergeArtistWith`** (UI) compone cooldown, limiter e catalogo da sé, come `artistMergeSearchProvider` (la cui cache non ha limite). Rimedio: una ricerca degli artisti con budget in `ArtistMergeOps`.
- **Cerca senza rete** (8 nov, Mi A3): tre volte «Rete non disponibile» e nessuna sezione «Nella tua libreria»; tornata la rete la stessa query resta in errore per più di un minuto (cache dell'errore?).
- **«Non mi piace»** (7 nov): `SuggestionGate` non è l'unico filtro (`artistAllSongsProvider` rifà le regole; `suggestionArtistKey` vive in `suggestion_pool.dart`); «artista di un suggerito» calcolato in tre punti (`primaryArtist(YtResult)` e `SuggestionActions.artistToBlock(queueId)`); tre iscrizioni a `store.changes` (un `dislikesProvider` con istantanea immutabile); `dislikes_screen.dart` scrive sullo store dalla UI (`unblockTrack`/`unblockArtist` in `SuggestionActions`); percorso di `dislikes.json` in tre punti (`DislikeStore.defaultFile(dir)`).
- **Radio**: costruzione di `RadioFill` con `radioOffReason` → `log.load` → `filter.load` in 3-4 copie (`daylist_providers.dart`, `similarFillProvider`, `genreMixProvider`) e `gate.trip()` sul 429 in `genre_mix.dart`/`similar_queue.dart`. Rimedio: `radioFillFor(ref, seeds, inLibrary)` e `RadioFill.take` che fa il trip da solo.
- **Daylist** (8 nov): non si salva mai quando la radio è spenta per un motivo permanente e il seme casuale cambia a ogni build (a ogni avvio nella stessa fascia esce una daylist diversa): salvarla con un flag `partial` o un seme da chiave + `until`. L'avviso «Meno di 15 brani» (D-473) compare solo per la fascia in corso. `musicLight()` porta tutta la libreria nel main isolate e `Isolate.run` la copia a ogni build: da misurare sul Mi A3 con la fixture 50k.
- **Podcast** (7 nov): regola «riga remota di episodio» in più forme (`isRemoteEpisode(Track)`, `TrackKindX.isRemoteEpisode`, un'espressione SQL unica); la riga `tracks` di un episodio si costruisce in tre punti con regole della copertina diverse (`setCoverKey` aggiorna solo `podcasts`, `PodcastOps.save` aspetta la copertina in rete prima del play); il gestore audio conosce la politica dello streaming degli episodi (interfaccia `EpisodeMarks`); `unfollowPodcast` è un flusso di dominio nella UI (`PodcastOps.unfollow(id, deleteDownloads:)`, `showMsg` sull'errore); resta solo la ricerca del foglio «Aggiungi podcast» fuori da `PodcastOps`.
- **Testi traslitterati** (8 nov, fase 106): due giri su NetEase per lo stesso brano (con fonte `netease` salvare `romalrc` in `RomanizationCache`); le «righe come mostrate» si calcolano in 4-5 punti, con un testo CRLF la traduzione tiene un `\r` (`shownLines(plain, synced)` in `lyrics_shown.dart`); `romanization_cache.json` e `cedict/` non compaiono in Memoria né in «Svuota cache» (`AppDataPaths` e pulitore); download verificato duplicato fra `cedict_download` e `yt_dlp_updater` (`downloadVerified(...)`, `downloadDioProvider`); la tile «Scarica» del dizionario carica tutta la mappa solo per verificarla (basta lo sha256).
- **Link e Shazam** (9–10 nov): con il casuale della pagina link acceso, i brani pronti dopo Play vanno comunque in fondo; il timeout della ricerca di un link video sul telefono ha lasciato Cerca vuota (non riprodotto) e il messaggio «non disponibile» riusato per le playlist dice «video»; testo Shazam in arabo («ليلى di فيروز») abbinato a un video con titolo diverso (soglie del `CollectionMatcher` larghe su titoli non latini, da guardare con una fixture); solo testi Shazam it-IT riconosciuti (R-210): si aggiunge una riga per ogni testo vero raccolto.
- **Classifiche: logica nel file dei provider** (16 nov, review di fine fase 124): `_readChart`/`_fetchChart`, JSON e salvataggio degli abbinamenti stanno in `online_collection_providers.dart` (~150 righe) e `chartRefetchProvider` è un `Set` mutabile dentro un `Provider`. Rimedio: un `ChartService` in `services/online/` con un `force` per il ricaricamento. Minori: titolo segnaposto + `withTitle` e `sourceUrl: 'chart:…'` finto; selettore del paese duplicato da quello della radio (`CountryTile` comune); id dei generi come stringhe in 3 mappe (un `enum` darebbe lo switch esaustivo); le classifiche condividono le 60 voci di `CatalogCache` con artisti e album.

## Sync, backup e Jam
- Nessun lavoro aperto in backlog. Le prove a mano rimaste di Jam e broker sono nelle fasi archiviate (`storico/fasi/fase-84-broker-e-debito-jam.md`); su UniBA la scoperta con la maschera vera va riprovata (vedi le Trappole di [`sync-backup-jam.md`](architettura/sync-backup-jam.md)).

## Piattaforme
- **Video karaoke senza librerie** (fase 131): iOS non ha le librerie video; macOS e i pacchetti Linux (AppImage, `.deb`, Flatpak) con `media_kit_video` sono provati solo dalla CI. Da provare a mano. Poi un controllo in CI che la lite non contenga `libmpv.so` e la full sì.
- (10/11) Database desktop in `<Documenti>/codecore.sqlite`, condiviso con Codecore e fuori dalla cartella dell'app: spostarlo in `appSupportDir` con una migrazione all'avvio (copia se manca), poi aggiornare D-539 e `piattaforme.md`.
- **Runtime Flatpak `org.freedesktop.Platform/ffmpeg-full` 24.08 a fine vita**: passare a 25.08.
- **Accessibilità TalkBack, minori** (8 nov, prova fase 105): risultati di ricerca omonimi («Blue In Green, Artista» ×4) senza altro dettaglio; campo di Cerca e campo dell'editor del testo con `content-desc` vuoto (il suggerimento è un nodo a parte); chip del filtro di Cerca con un nodo cliccabile esterno senza etichetta accanto a quello interno.

- **libmpv per Windows con `pan`/`asplit`/`amix`/`lowpass` per il karaoke** (17/11, D-617): quella di `media_kit_libs_windows_audio` 1.0.9 ha `--disable-filters`, quindi il microfono non compare su Windows; con una libmpv che li abbia, abilitare `DesktopVoiceFilter.supported` anche lì.

## UI e design
- **«Aggiunti di recente» in due chiavi** (F-1843): `sortAdded` (editor delle playlist intelligenti) e `sortAddedRecently` (anteprima di sincronizzazione) hanno lo stesso testo: tenerne una.
- **Suggerimenti dei campi di Cerca** (F-1845): Musica, Podcast e Radio hanno ancora le frasi di prima; renderle parallele.
- **Errori senza azione** (F-1847): `test/l10n/error_shape_test.dart` guarda solo i messaggi fino a 3 parole; estenderlo a quelli più lunghi con «Impossibile» o «non riuscito».
- **«Nessuna novità» per un artista seguito** (F-1850): `followedNoNews` usa «novità» per le uscite (riga di «Artisti seguiti», accanto a «N uscite nuove»); allineare a «Nuove uscite» nelle 6 lingue.
- **Dialogo dell'icona dopo una cancellazione dei dati** (11/11, prova fase 117 sul Mi A3): dopo `pm clear` l'alias dell'icona resta il vecchio (Arancio) e a ogni avvio compare «Cambiare anche l'icona dell'app?», prima dell'onboarding. Allineare la preferenza all'alias attivo all'avvio.
- **`libraryEntriesProvider`** tiene vive fino a 64 combinazioni (scheda, ordine, verso) che si riordinano sul thread UI a ogni cambio della libreria; tenerle è voluto. Rimedio: tenere viva solo l'ultima combinazione per scheda.
- **`PlaylistOrder.apply`** viene chiamato dentro `build`.
- **`app_fr.arb` con chiavi duplicate** (`dislikeSheet*`, `dislikeArtistDone`, `artistBlockedLabel`, già su master): vale l'ultima, da ripulire.

## Online, video karaoke (fase 131)
- **Dipendenza fra cartelle** online → `karaoke_video` → online: spostare `KaraokeVideoStream` in `online/`, mettere `videoUrl` in `YoutubeService` con default `toolMissing`, togliere `KaraokeVideoSource` e il cast `yt as YtDlpProcessService`.
- **Doppio scarico dello stesso flusso video** (player dall'URL e download in cache): con i dati mobili il traffico raddoppia. Suonare dal file a download finito, o niente cache sui dati mobili.
- **Sequenza Dio + `.part` + rename in tre posti** (`SeparationService`, `JamCache`, `KaraokeVideoCache`): un helper comune.
- **Scadenza ripetuta** per prefisso: `StreamCache.expireEvery(prefix, idle)`.
- **Test con attese reali** in `karaoke_video_cache_test` e `karaoke_video_controller_test`: orologio iniettabile in `StreamCache`, `release()` che restituisce un Future.
- **Costante unica per i 10 s di attesa** (oggi nel gestore e nel controller).
- **Precarico fallito**: non riparte finché il brano resta in coda.
- **Avviso «Video non disponibile»** quando il player si apre con lo stato già `failed`.

## Qualità e rilascio
- **Aggiornamento Android: firma controllata dopo il download** (96 MB scaricati per poi dire «Firma diversa»): confrontare prima la firma installata con quella della Release (certificato noto), se si vuole evitarlo.
- **`StreamCache`**: default del costruttore 500 MB contro impostazione 1024 MB (vale l'impostazione): allineare.
- **Test di poco valore** in `settings_store_test` («blurred dock off by default and kept»): da togliere.
- **Karaoke: ~20 s senza testo** fra il 100 % del download del modello e lo 0 % della separazione (decodifica e caricamento dei modelli): mostrare «Preparo…» (prova sul Redmi, fase 130).

## Debito da «Offline automatico» (fase 175)
- Un preferito già nella cache dello streaming si scarica di nuovo nell'area Offline (doppia copia; prova 175: 4,1 MB due volte): spostarlo dalla cache invece di riscaricarlo.
- Un video non più disponibile si ritenta 4 volte a ogni giro e a ogni avvio, senza traccia nell'interfaccia: ricordare il fallimento definitivo e mostrarlo nella sezione Offline.
- Una riga che punta a un link simbolico resta all'avvio (il bersaglio non si tocca mai).
- Non provati sul telefono (prova 175): tetto pieno (il minimo è 256 MB), conferma sui dati mobili, «Scarica» da un file Offline, lista «recenti», segni delle playlist intelligenti, TalkBack, backup e ripristino con l'area piena; su Linux il controllo di rete risulta sempre in linea.

## Debito da «Podcast» (fase 174)
- «Riproduci dopo» per brani e puntate: l'app ha solo «in coda» in fondo (D-786 → D-820).
- Un nuovo download di una puntata con un'altra estensione lascia nella playlist una voce nascosta che punta al vecchio file.
- `isIn` delle query sulle puntate non è a blocchi (oltre ~32 000 id SQLite rifiuta la query).
- Il menu generico dei brani su una puntata in streaming offre «Invia a dispositivo» e «Mostra nella cartella».
- Telefono a 360 dp: intestazione, eliminazione automatica, ricerca e filtri occupano la prima schermata; con la tastiera aperta il numero di risultati e l'elenco restano nascosti fino a Invio (prova 174).
- Su questo PC `flutter build apk --debug` senza `--target-platform` fallisce sull'hash di `libsqlite3.x64.android.so` (hook di sqlite3); con `--target-platform android-arm64` va.

## Debito da «Azioni complete» (fase 173)

- L'avviso «Playlist eliminata · Annulla» copre per 10 s la barra del lettore sul desktop (trasporto, coda, volume): valutare un margine per gli avvisi sopra la barra (`show_msg.dart`, inset degli avvisi nella shell).
- Un'eliminazione di playlist che fallisce allo scadere si limita a scrivere nel log e la playlist ricompare senza messaggio (`playlist_delete_providers.dart`, `commit`).
- «Dettagli» di un brano in streaming già salvato mostra «Percorso stream:youtube:…», formato vuoto, «0.0 MB» e niente artista (`_DetailsDialog` in `track_actions.dart`; c'era già prima della 173): usare lo stesso foglio dei risultati online.
- Nei risultati online il tasto destro non apre il menu (solo ⋮), mentre nelle righe della pagina album sì.

## Debito da «Continua qui» (fase 172)

- `lib/providers/share_hub.dart:150-205, 507-520, 839-845`: il ciclo lease → notifica (`_sharingWith`, `_leaseSweep`, `_revokingAll`, `_onLease*`) sta nell'hub; spostarlo accanto a `ContinueLeases` quando si tocca la notifica.
- `lib/providers/continue_providers.dart` (805 righe): modelli, porta `ContinuePlayer` e controller in un file solo; dividere (`continue_player.dart`, poll e suggerimento in un notifier proprio) quando si tocca.
- `lib/providers/continue_providers.dart:373` e `:715-731`: `leases.revokeAll()` in tre punti; con un quarto, un `revokeSharing()` sull'hub.
- `lib/services/audio/online_entries.dart:76-87`: i brani LAN usano `isOnlineId` come le radio; manca un test di menu e badge per una riga LAN (`track_kind.dart:11`, `track_actions.dart:269`).
- `lib/services/share/continue_routes.dart:161-173`: blocco Range/206/416 duplicato da `jam_media.dart:688-706`, `offers.dart:663` e `lan_server.dart:166`; estrarre `rangedFile` in un refactor, non nella Jam ora.
- `lib/services/share/continue_leases.dart:8-18`: tre callback pubbliche (`onServed`, `onGranted`, `onRevoked`) al posto di un solo `onChange`.
- `lib/services/audio/codecore_audio_handler.dart:795-800, 1215-1226`: controlli `isLanId` in quattro punti; con un terzo tipo di sorgente, un `PlaySource` risolto in `_loadId`.
- Ritardo d'avvio dei brani dalla LAN 0,5–1,5 s contro l'obiettivo di 1 s (R96, prova 172.4): misurare dove va il tempo (connessione, primo byte, `loadUri`) e valutare una connessione aperta in anticipo.
- «Invia a un dispositivo» Linux → Mi A3 restava su «Ricezione 0/1» senza errori né log (prova 172.4): riprovare su master; un download senza corpo deve finire come fallito con una riga in `AppLog` (`share_hub.dart`, `_fetch` in `lan_client.dart`).
- Dopo il riavvio dell'app il telefono non trovava più Linux («Nessun dispositivo trovato», prova 172.4).

## Dalla prova a due telefoni della fase 196 (7/12)
- Invio LAN: se il ricevente non riesce a scaricare (`offer download failed: LanException(unreachable)`, per esempio mittente senza permesso di lettura o riga di un file sparito), chi invia resta su «Invio a …, 1 brani» senza errore. Da far tornare l'esito al mittente; candidato per la fase 212 (robustezza di Continua, Jam e rete locale).
- «Continua qui» compare solo dopo aver acceso «Mio dispositivo» per il peer in entrambi i telefoni: valutare un suggerimento nel foglio Dispositivi.

## Dalla fase 197 (Flutter 3.50, 7/12)
- **Raster nelle viste della Libreria**: con la 3.50 il raster p90 sale a ~17 ms in Libreria, Scroll Libreria, Lente e Apri album (frame oltre 16,7 ms da 5-7 % a 14-16 %), contro la 3.47 misurata lo stesso giorno (`docs/storico/refactor/audit-completo/misure.md`, «Dopo Flutter 3.50»). Da ripetere con 3 giri per parte; se resta, profilare con DevTools (shader, `saveLayer`, clip) sulle righe della Libreria.
- **Gradle, AGP e Kotlin**: la build Android avverte che presto serviranno Gradle ≥ 9.5.0, AGP ≥ 9.3.1 e Kotlin ≥ 2.4.20 (oggi 9.3.1, 9.1.1 e 2.4.10).
- **`desktop_drop` 0.9**: aspetta `share_plus` con `cross_file` 0.4.
- **`key.properties` locale**: punta al keystore nella vecchia cartella `codecore-music-player`, che non c'è più; le build release locali falliscono alla firma (la CI usa i secret).

## Dalla fase 198 (aiuti di rete e file, 7/12)
- Nomi finali oltre 255 byte: `sanitizeFileName` taglia a 120 caratteri, non a byte; un titolo di ~80+ caratteri CJK fa fallire il rename in `PartFile.commit` (già così prima della 198). Tagliare anche il nome finale a 255 byte, con un test CJK.
- `receive_tab.dart`: se `receiveDir` fallisce il tasto non mostra nessun errore (il nuovo tentativo funziona); avvolgere la chiamata e mostrare `_error`.
- `PartFile`: `commit` e `abort` rilasciano entrambi la prenotazione (finestra minima in cui `abort` libera il nome di un altro); controllo in `commit` e rename non atomici rispetto ad altri processi (accettato).
- `download_merge_test` rosso a intermittenza su Windows e in locale: passo di stabilizzazione.

## Dal giro-dicembre (fasi 230-238, chiuso il 18/12)
- Equalizzatore sul computer: non c'è (la schermata lo dice); mpv avrebbe il filtro `af` ma il wrapper non espone il Player, non verificato.
- Curve dei preset per genere (`_curves` in `equalizer.dart`): punto di partenza non misurato; da regolare all'ascolto.
- Playlist YTM nella ricerca: la scheda mostra titolo e autore, non il numero di brani (InnerTube dà solo le visualizzazioni); il valore del filtro può cambiare lato YouTube: rifare la prova dal vivo se la riga resta vuota.
- Esclusione dalle statistiche: solo per brano (non per artista o album interi); non vale per la Daylist né per la pulizia della Memoria.
- Due file di `lib/` esattamente a 600 righe (`codecore_audio_handler.dart`, `data/backup/user_data.dart`) e due a 598-599: il prossimo ritocco li deve prima spezzare (D-873).
- Backup con schema 30 o 31 sono rifiutati dalla 1.9.0 (schema 29): vale finché non esce una versione con il nuovo schema.
- `DaylistStore.clear(keepRecent: true)` e `regenerate()`: verificare che il menu «Rigenera» (PR #369) usi lo storico come previsto.

## Dalla revisione di architettura (fine fase)
- Le statistiche si ricalcolano a ogni scrittura su `tracks` (`stats_queries.dart:158` `watchRecomputed`; Highlights tiene 3 stream): trigger distinto economico + caso di prestazioni.
- «Il più recente vince» del taglio e il controllo «altro rip» sono duplicati in `backup_merge`, `playlist_sync_texts`, `playlist_sync_repository`, `stream_row_repository`: un solo percorso `mergeUserData` + `TrimPolicy.accepts`.
- Da spezzare (≥ 595 righe): `codecore_audio_handler`, `user_data`, `smart_search`, `track_repository`.
- La durata ascoltata è calcolata in 5 punti: un solo helper.
- `riproduzione-e-coda.md` (~287, ~300) non allineato al codice.
- Primo import di `drift` in `lib/ui`: `track_edit_dialog.dart` (~149).

## Dal giro-natale (19/12)
- Barra di navigazione di Android: dopo il passaggio da tema chiaro a scuro resta bianca fino al riavvio (`ui/theme/status_bar.dart` imposta solo la barra di stato, per scelta); visto sul Redmi il 25/12.
- `third_party/metadata_god/rust/src/api/fingerprint.rs`: con un MP3 senza etichetta Xing la decodifica può fermarsi prima della fine (`trim_end` stimato da symphonia 0.6.1); impronta e durata possono venire corte. Corretto solo nell'analisi delle barre (249.1).

## Dalla fase 249 (barre di frequenza)
- Nessun job della CI esegue `cargo test` del plugin `third_party/metadata_god`.
- MP3 con byte spuri in coda: la durata letta dall'analisi delle barre può risultare più lunga.
- Un WAV che dichiara 65535 canali manda in panic symphonia (solo nelle build di debug).
- `cover save failed` (visto sul Redmi, 272 righe in una prima scansione, `PathNotFoundException` nel rinominare): ipotesi non provata, due brani dello stesso album salvati insieme usano lo stesso file temporaneo di `writeAtomic` (`cover_store.dart`, `saveFromBytes`) e il secondo resta senza copertina.
- Foglio del player su «Coda»: 60 fotogrammi al secondo anche a barre spente; causa probabile l'icona animata della riga in riproduzione (`EqualizerBars`), non provata.
- Fotogrammi lenti durante l'analisi delle barre (7 su 618): da confrontare con l'analisi spenta.

## Dai generi in due livelli (fase 273)
- La sincronizzazione fra dispositivi non porta scelte a mano, rinomine e unioni dei generi: le scelte non hanno una data, quindi «torna automatica» non si potrebbe propagare.
- Mentre una fonte riposa (MusicBrainz occupato) la pagina Generi non dice niente.
- 22 test deboli trovati dalla prova ostile: conflitti fra scelte nella pulizia duplicati e in «Unisci» (scelta a mano contro automatica, rinomine e unioni da entrambe le parti), salvataggi e riscansione che non devono toccare scelte ed etichette, riprova dopo 5 minuti e giro dei generi a libreria completa, richieste di troppo (riconoscimento, artisti vari, segni «già chiesto» ignorati, etichette salvate sotto l'album o l'artista sbagliato), pesi della regola di scelta, ricalcolo dopo una tabella nuova, conteggi senza brani nascosti, ricerca dei nomi a metà parola.

## Da libreria-e-ricerca (27/12)
- Script di misura: con 3000 brani già nel database l'evento «scan» non è arrivato in 8 minuti (`wait_for("scan")`), causa non nota.

## Da album, artista e raccolte (fase 276)
- «Tutti i brani» di un artista ordina a ogni ricostruzione della pagina e i generi dell'album online si ricalcolano ogni volta (`ArtistTracksScreen`, `online_album_screen.dart`): da spostare in un provider se con migliaia di brani si sentono scatti (non misurato).
- Barra del player su PC: con testo al 200 % esce dai bordi a 1280x800 (c'era già).
- Un brano con artista «Alice» e artista dell'album «Artisti vari» viene salvato come «Artisti vari»: nelle raccolte si perde il nome (visto nella prova del 28/12, c'era già).
- «Earth, Wind & Fire» online propone di unirsi al profilo «EARTH», che non c'entra (c'era già).

## Da album, Daylist, importazione e dispositivi (fasi 276-280)
- **Impronte dell'associazione** (sicurezza, dalla fase 24): ogni schermo mostra l'impronta dell'altro dispositivo e chiede che siano uguali, quindi il confronto non può riuscire (`pairing_dialogs.dart`). Da progettare: le due impronte nello stesso ordine su entrambi, o un codice unico.
- **Copie con durata ignota**: un brano con più copie, di cui una senza durata, non entra in una playlist ricevuta e nessuno lo dice (`TrackResolver.equalCopies`).
- **Doppio tocco**: «Vai qui» nella Jam (`jam_track_info_screen.dart`) e la chiusura del karaoke a tutto schermo (`karaoke_video_fullscreen.dart`) possono chiudere anche la pagina sotto (dal codice, non riprodotto).
- **Codice ripetuto**: soglia del testo grande (5 punti, uno con soglia diversa), larghezza misurata con `TextPainter` (5 copie), regola degli omonimi in `sync_flow.dart` e `device_list.dart`, `ButtonSpinner` dentro una schermata.
- Al 200 % un artista ospite dal nome lungo, in una riga d'album, può tagliare la durata.

## Finestra del computer (PR #437)
- **F11 col player aperto**: il tasto vale solo sotto `AppShell`; con «In riproduzione» aperto non fa nulla ed Esc non esce dallo schermo intero. Rimedio: gestirlo sopra il Navigator principale, con un test.
- **Testo al 200 %**: la barra larga (da 840 px) trabocca di 31 px al centro e `home_blocks.dart:331` di 13 px (visti in revisione, probabilmente di prima).
- **Tablet in orizzontale** (prova del 29/12 sul Redmi Pad SE): su Android l'app è bloccata in verticale (manifest e `main.dart`), quindi la disposizione larga lì non si vede. Forzando l'orizzontale con una prova di compatibilità: la barra larga trabocca di 9 px già al 100 % (31 al 200 %, tempi tagliati); intorno a 900 dp il pulsante del volume è mezzo tagliato. Da sistemare prima di togliere il blocco. Coda affiancata, coda che copre e tasto Indietro vanno bene.
- **Barra laterale e lettura vocale**: nella stessa prova `uiautomator` non elencava le voci della barra laterale (Home, Cerca, Impostazioni), pur visibili. Causa non cercata: controllare la semantica anche sul computer.

## Rimasti dalla misura dei brani (fase 281)
- Un testo segnaposto di NetEase per i brani strumentali («纯音乐，请欣赏») conta come testo: il brano risulta cantato. Non controllato su una risposta vera.
- Riempitivi come «da da dum» possono aggiungere il portoghese come seconda lingua.
- Ripristinare i tag da una copia, o sostituire il file fuori dall’app prima di una scansione, può tenere buona la misura di un audio diverso.
- Titoli fatti solo di simboli («+», «÷») dello stesso artista contano come un brano solo nella Daylist (fase 282, c'era già prima).

## Rimasti da filtri e correzioni (fasi 282 e 283)
- Dopo v1: misura dei file Opus e WebM (R-442, quando symphonia li decodifica), voce riconosciuta dall'audio (R-443), misure ricevute da un altro proprio dispositivo (R-444).
- Correzioni a mano: due dispositivi con la stessa data al millisecondo e valori diversi restano diversi finché non si ricorregge; la sincronizzazione porta le 20 000 più recenti; un file spostato fuori dall'app è un brano nuovo e perde la correzione, come gli altri dati dell'utente.
- `trackIdsByBpm` (`enrich_filter_queries.dart`) legge solo Deezer e la usano solo i test: si può togliere.
