# Riproduzione e coda

## Scopo

Lo stack audio, la coda (`PlayQueue`) con il blocco dell'utente, shuffle e ripetizione, riempimento «simili» e radio, gapless e crossfade, controlli di sistema (notifica, Android Auto, widget, tile, MPRIS, SMTC), timer di spegnimento, pausa a volume zero, riprese di posizione, podcast.

## Mappa del codice

| Cosa | Dove (`lib/`) |
|---|---|
| Interfaccia backend | `services/audio/audio_backend.dart` (`AudioBackend`, `BackendState`, `TransitionMode {normal, gapless, crossfade}`, `BackendException`, `GaplessCapable` con `setNext`/`park`) |
| Backend reale | `services/audio/just_audio_backend.dart` (`JustAudioBackend`; equalizzatore solo Android, `_AndroidEq`) |
| Crossfade | `services/audio/crossfade_engine.dart` (`CrossfadeEngine`, due backend, `MirrorEqualizer`) |
| Finestra del prossimo | `services/audio/next_window.dart` (`NextWindow`: `refresh`, `consume`, `invalidate`) |
| Coda | `services/audio/play_queue.dart` (`PlayQueue`) |
| Handler (facciata) | `services/audio/codecore_audio_handler.dart` (`CodecoreAudioHandler extends BaseAudioHandler with SeekHandler, EpisodeSkips`, `episode_skips.dart`): solo API pubblica che delega, più il cablaggio dei collaboratori |
| Collaboratori del handler (fasi 202 e 203) | tutti in `services/audio/`: `listen_tracker`, `episode_bookmarks`, `radio_session`, `karaoke_link`, `playable_finder`, `media_session_publisher`, `remote_link`, `track_loader`, `stream_loader`, `load_failure_policy`, `load_state`, `player_state`, `resume_restorer`, `queue_editor`, `playback_events`, `play_controls`, `window_control`, `volume_control` (vedi «Collaboratori del handler») |
| Persistenza | `services/audio/playback_persistence.dart` (`PlaybackPersistence`) |
| Riprese | `services/audio/resume_point.dart` |
| Voci online/radio | `services/audio/online_entries.dart` (`OnlineEntries`, `OnlineEntry`, `RadioEntry`) |
| Android Auto | `services/audio/media_browse_tree.dart` (`MediaBrowseTree`, `DbBrowseSource`, `BrowseLabels`) |
| Desktop | `mpris_controls`, `mpris_mapping` (Linux), `smtc_controls` (Windows), `system_media_controls` |
| Uscite audio | `speaker_monitor`, `bluetooth_outputs`, `output_route`, `equalizer` |
| Anteprima | `preview_player.dart` (`PreviewPlayer`, 20 s, backend separato) |
| Barre di frequenza | `third_party/metadata_god/rust/src/api/spectrum.rs` (analisi), `services/spectrum/` (`SpectrumService`, `SpectrumCache`, `spectrum_codec`), `providers/spectrum_providers.dart`; disegno in [interfaccia e design](ui-e-design.md) |
| Jam | `remote_transport.dart` (`RemoteTransport`, `RemoteStatus`) |
| Streaming | `services/stream/` (`stream_preparer`, `stream_promoter`, `stream_key`, `stream_cache`, `stream_enrich_trigger`) |
| Shuffle+ e simili | `services/shuffle_plus/` (`ShufflePlusController`, `RadioFill`, `RadioGate`, `SimilarQueue`, `SuggestionPool`, `SuggestionGate`, `SuggestionLog`, `DislikeStore`, `SeedIndex`, `SeedResolver`, `genre_mix`, `plus_allowed`, `insertion_plan`) |
| Provider | `providers/player_providers.dart`, `sleep_timer_provider.dart`, `volume_zero_pause_provider.dart`, `equalizer_providers.dart`, `speaker_providers.dart`, `shuffle_plus_providers.dart`, `stream_providers.dart` |
| Android nativo | `services/android/widget_sync.dart`, `widget_bridge.dart` (`PrefsWidgetBridge`); Kotlin `NowPlayingWidget`, `PlayTileService`, `WidgetStore`, `WidgetActionReceiver`, `VolumeBridge` |
| Podcast | `services/podcast/` |
| Video karaoke | `services/karaoke_video/` (`KaraokeVideoGate`, `KaraokeVideoController`, `syncStep`, `KaraokeVideoPort`/`MediaKitVideoPort`), `providers/karaoke_video_providers.dart` (`karaokeVideoProvider`); nel gestore `videoGate`; `LoadState.seekHold`, `LoadState.seekGen` |
| Karaoke | `providers/karaoke_providers.dart` (`karaokeProvider`, `karaokeBypassProvider`, `karaokeButtonVisibleProvider`, base e separazione), `services/karaoke/separation_service.dart`; UI in `ui/widgets/karaoke_sheet.dart` |

Piattaforme: Android usa ExoPlayer via just_audio; Linux e Windows usano libmpv via `just_audio_media_kit` (inizializzato in `main.dart`).

## Come funziona

### Dalla lista alla coda

1. La UI chiama `PlayerController` (`playFromList`, `playAll`, `playMixed`, `playShufflePlus`, `playStations`, `playOnline`, `playFromSearch`, `enqueueOnline`) con uno snapshot degli id.
2. `CodecoreAudioHandler.playQueue(ids, index)` (→ `PlayControls.playQueue`) riempie `PlayQueue` e chiama `TrackLoader.loadCurrent`.
3. `TrackLoader.loadCurrent` risolve l'id: negativo = voce online (`OnlineEntries`); se nel frattempo il brano è stato scaricato, suona il file di libreria, non lo stream (D-81).
4. Il backend carica; `NextWindow` tiene il prossimo brano allineato a `PlayQueue.peekNext()` e a `revision`.
5. A fine brano `PlaybackEvents` (`onBackendState` con `completed`, oppure `onAdvanced` col gapless) avanza la coda.
6. Un errore di caricamento passa da `LoadFailurePolicy.onLoadFailure(reason, track, token)` (fase 140: un'uscita sola che decide fra restare fermo nel ripristino a freddo, permesso negato e salto; il «freddo» vale solo per il token del caricamento in corso, `LoadState.coldToken`, azzerato nel `finally`; gli azzeramenti degli errori passano da `LoadFailurePolicy.resetErrors()`, le scelte dell'utente da `PlayControls.loadChosen()`): salta al successivo, con un contatore di errori consecutivi (`maxConsecutiveErrors = 3`, controllo `>=`: al terzo la coda si ferma, D-679). `PlaybackFailure.streak` porta il numero di errori di fila: la shell mostra un solo messaggio che si aggiorna («N brani non riproducibili»), non un popup per brano. Il contatore si azzera con un caricamento riuscito o con una scelta esplicita dell'utente.
7. **Ripristino a freddo** (`restore` senza un play in attesa, `cold`): un brano che non si carica (file illeggibile, riga sparita dal DB, stream senza rete) resta selezionato, va solo nel log, nessun salto né messaggio; lo stato torna `idle`. Un ▶ premuto durante l'attesa toglie `cold` (D-679).
8. **Permesso audio revocato** (Android, D-678): quando un file locale non si apre l'handler chiede la callback `audioPermission` (da `main.dart`, `hasAudioPermission`); se manca, coda ferma sul brano, un solo `PlaybackFailure(permissionDenied)` fino al prossimo caricamento riuscito. La UI legge `audioPermissionProvider` (`providers/permission_providers.dart`, riletto a ogni ritorno nell'app): banner in home, voce in Impostazioni › Libreria, snackbar con «Concedi» (`grant()`: richiesta, o impostazioni di sistema se negato per sempre).

`PlayContextKind {album, artist, playlist, favorites, library, search, podcast, radio, daylist}` (in `lib/data/play_context_kind.dart`, riesportato da `player_providers.dart`) è solo in aggiunta: l'indice è salvato; l'unica lettura di un indice salvato è `PlayContextKind.fromIndex` (sconosciuto = `library`).

**Liste online e contesto.** Un tocco su una riga di un album, di una playlist YouTube Music o dei brani di un artista (`OnlineSongTile.list` → `tapOnlineInList`) fa `playMixed(lista, index: riga, context: album|playlist|artist + nome, listKey: chiave della pagina)`: la coda è la lista intera, nessun `SimilarQueue`/radio. Il Play delle stesse pagine (`playMixed` con il contesto) riceve il `PlayContext` dal chiamante. Solo il brano scelto in Cerca (`playFromSearch`) ha contesto `search` e il riempimento radio. **Eccezione a R-18 (liste online):** con Casuale+ attivo, una lista di album, playlist YouTube Music o brani di un artista suona la lista e Casuale+ aggiunge brani simili come per le liste della libreria (stessi filtri, distanza, «Non mi piace», memoria dei suggeriti, durate). I semi sono i brani online della lista (`RadioSeed.online`, fino a 3 a caso, mescolati agli eventuali brani della libreria: `chooseMixedSeeds`); la lista conta come sorgente se ha almeno 5 brani tra libreria e online (`minSourceSize`). Non cambia: Casuale+ spento = solo la lista, nessuna radio; se la radio fallisce la lista suona lo stesso; `playMixed` lo spegne solo per un mix di genere (brani con `seedTitle`, che porta i suoi suggerimenti); un singolo brano di Cerca (sorgente di 1 brano) resta bloccato (`ShufflePlusBlock.online`: ora solo per liste online sotto i 5 brani); nel Jam il tocco accoda solo il brano.

### `PlayQueue` e blocco utente

Campi: `_items`, `_keys` (chiavi mai riusate), `_natural` (ordine naturale per lo shuffle), `_history` (max 100), `_user` (blocco), `_currentFromUser`, `revision`.

Operazioni: `enqueue`, `next`, `previous`, `jumpTo`, `move`, `removeAt`/`removeId`, `putBack`, `insertAt`, `setItems(keepUser, userAhead, alreadyShuffled)`, `rebuildUpcoming`, `restoreState(QueueState)`, `peekNext`.

Regole del blocco:

- I1: le chiavi del blocco stanno in `_pos+1 .. _pos+userAhead`, nell'ordine di `_user`.
- I2: il brano corrente non è mai nel blocco.
- `insertAt` non entra mai nel blocco: un indice dentro il blocco finisce subito dopo. `move` verso l'interno o subito dopo il blocco ci entra, altrove ne esce. Lo shuffle rimescola solo il resto: `_settle` rimette il blocco subito dopo il corrente. `previous` e `jumpTo` lasciano il blocco subito dopo il nuovo corrente (D-493, D-494). La scheda «Coda» titola «Prossimi in coda» e «Seguono», o «Prossimi» quando non c’è un blocco (D-495, D-1171).
- `_settle` ripristina entrambe dopo ogni operazione; `invariantError` è controllato da un test a operazioni casuali.
- `playQueue` mantiene il blocco (D-488); `playStations` lo azzera (D-496). Un brano del blocco già suonato diventa normale (D-492). `enqueue` inserisce in `_pos+1+userAhead`: dopo il corrente e dietro le aggiunte precedenti, in ordine di arrivo (D-487).

### Svuota e Annulla (fase 187.5, F-711, D-865)
«Svuota», azione della scheda «Coda» dei pannelli del player (`showPlayerPanels`; vedi [interfaccia e design](ui-e-design.md), «Player e pannelli»), toglie tutto ciò che c'è dopo il brano che suona (blocco utente incluso). Compare lo snackbar «Coda svuotata» con «Annulla»: ripristina la coda com'era e tiene i brani aggiunti dopo lo svuotamento. Il conteggio dei brani si mostra una volta sola; una riga identica a quella sopra è marcata «Ripetuto: stesso brano della riga sopra» (fase 187.5, F-1424). Codice: `queue_sheet.dart` e `queue_headers.dart` (sezioni «In riproduzione», «Prossimi in coda» numerati, «Seguono», «Simili a…»; la testata porta conteggio e durata, D-1171; il tocco su una riga salta a quel brano), test `test/ui/queue_clear_characterization_test.dart`.

### Shuffle e ripetizione

- `ShuffleMode {off, shuffle, plus}`; `cycleShuffle`, `cycleListShuffle` (D-534). `repeat` è `PlayQueue.repeat` (`PlayRepeat {off, all, one}`), salvato anche in `AppSettings.repeat`.
- Il «Casuale» di una playlist (normale o intelligente) è salvato: `PlaylistShuffleKey(id, smart)` è la chiave di `ListShuffle`, che legge e scrive `AppSettings.playlistShuffles` (`'<id>'` / `'smart:<id>'` → `off|shuffle|plus`; fuori dalla sync, azzerata dal ripristino, tolta all'eliminazione). Le altre chiavi (`listKeyOf`, `libraryListKey`) restano in memoria.
- **Giro unico (fase 169, D-767..D-769).** `nextShuffleMode(current, {plusAllowed, neverOff})` (`services/shuffle_plus/next_shuffle_mode.dart`) è l'unica funzione che decide il modo successivo: la usano `_cycleList`, `_cycleShuffle` e `toggleShuffle`. `neverOff` ogni passo verso «spento» diventa Casuale.
- **Blocco della Home.** La coda avviata con `libraryListKey` («Casuale su tutto», `isPlayingList(libraryListKey)`) non si spegne mai: player intero, barra desktop e MPRIS (il setter `Shuffle` passa da `PlayerController.setShuffleFromSystem`, poi ripubblica lo stato) fanno Casuale ↔ Casuale+. `ListShuffle(libraryListKey)` parte da Casuale (uno spento si legge come Casuale). Con Casuale+ bloccato resta Casuale e `_cycleWithNotice` mostra il motivo a ogni tocco. Una nuova coda con un'altra chiave toglie il blocco; le altre liste girano spento → Casuale → Casuale+ (D-534, D-770).
- **Chiave salvata.** `PlaybackPersistence` scrive `lastListKey` (stringa, accanto a `lastContextKind`) solo mentre la coda è quella della Home, la cancella per ogni altra; al ripristino `PlayerController.restoreListKey` rimette `_listKey`/`_listKeySource`. Nessun nuovo `PlayContextKind`, nessuna migrazione.
- Shuffle+: `ShufflePlusController` inserisce brani secondo `insertion_plan`. Salta il blocco utente (`plusPlan(skip: userAhead)`).
- `plus_allowed` dice quando Shuffle+ è bloccato: `ShufflePlusBlock {jam, shortList, noTool, metered, stopped, online, radio}`.
- Skip = lasciare un brano prima degli ultimi 3 s (D-497).

### Simili e radio

- `SimilarQueue`: blocco da 10, riempie quando scende a 5, nuovo tentativo dopo 1 min. Il seme viene da Search (D-467).
- Sessione karaoke (fase 168, D-765/D-766): `playFromSearch` su un brano online YouTube con «karaoke» nel titolo (`isKaraokeTitle`) usa `karaokeOriginal` (`karaoke_session.dart`: `karaokeLyricsQuery`, ricerca su YouTube Music, `decide()`; non trovato → nessuna sessione, `false`) come seme della radio, e `SimilarQueue(swap: karaokeSwap)`: ogni simile diventa il suo karaoke (ricerca intelligente `videoOnly` «artista titolo karaoke», `karaokeResults`, primo che `decide()` accetta; altrimenti scartato). Ritmo delle ricerche: primo gruppo da 3 (poi `block`), al massimo 2× ricerche per gruppo, cache di 10 min del motore; un 429 da `swap` ferma la fonte video (`SourceCooldown`) e `RadioGate`. Un brano non karaoke non chiama mai `swap`.
- `RadioFill` passa da `RadioGate`: `minGap` 1 min, pausa 15 min dopo un 429.
- `SuggestionPool`, `SuggestionGate`, `SuggestionLog` e `DislikeStore` (`dislikes.json`) filtrano e ricordano i suggerimenti.
- **Playlist intelligenti con brani simili (fase 164, D-756..D-758)**: `smartMixProvider` (gemello di `genreMixProvider`, `shuffle_plus_providers.dart`) mescola ai brani di `smartTracksProvider` righe online con `genreMix` (uno ogni 2, al massimo 9; stessi motivi di stop: Jam, rete a consumo, offline, yt-dlp mancante, troppe richieste). Semi solo dai brani della playlist; ogni candidato passa `genreMix(accept: …)` → `RadioFill.take`, dove `accept` è `onlineMatches(regole, YtResult)` (`data/rules/rule_online.dart`); il limite di brani della playlist conta solo quelli della libreria. Si ricalcola quando le regole cambiano. Regole di `onlineMatches`: si verificano artista e artista dell'album (il canale senza « - Topic» se mancano gli artisti), album, durata e testo libero (su titolo, artisti e album); album o durata mancanti nel risultato non si verificano; genere, anno, nazionalità, etichetta, bpm e i campi di sola libreria sono **ignorati**: contano come rispettati anche sotto «Non», e un `RuleAnd` di soli termini ignorati è ignorato; in un `RuleOr` un lato ignorato rende vera l'alternativa; `RuleNot` di un termine ignorato resta ignorato (il «Non» vale sull'insieme, non sul singolo termine). L'interruttore per playlist è `AppSettings.smartMixOff` (insieme di id col mix spento; acceso di base): fuori dalla sync (`kMergeSkippedKeys`) e dal ripristino completo (azzerato), voce tolta con la playlist; si salva con «Salva» dell'editor. Il Casuale+ della coda non cambia.

### Collaboratori del handler (fasi 202 e 203)

`CodecoreAudioHandler` è una facciata: cede ogni gruppo di comportamento a una classe che non conosce il handler. Ognuna riceve nel costruttore solo valori, funzioni, flussi o oggetti di stato condivisi (`LoadState`, `PlayerState`); il handler ha gli stessi metodi pubblici di prima, che delegano, e cabla tutto con `late final`. Timer e sottoscrizioni si fermano ancora in `dispose`.

| Collaboratore | Cosa possiede |
|---|---|
| `ListenTracker` | il tempo davvero ascoltato del brano, la riga in `plays`, il contesto della lista (`playContext`, uuid) |
| `EpisodeBookmarks` | il punto di ripresa degli episodi, «ascoltato a mano», l'avviso a 95 % |
| `RadioSession` | le stazioni come coda, il testo «in onda», i nuovi tentativi dopo una caduta, la radio lasciata in pausa |
| `KaraokeLink` | il file base che il brano suona e quello dato alla finestra gapless, `onInUse` per la cache |
| `PlayableFinder` | cosa può suonare: il file di una voce (`plainNextFile`, `nextFile`), il salto offline (`skipOffline`, `availableIndex`, `jumpToAvailable`, `offlineSkipTarget`), la ricerca «scaricato?» |
| `MediaSessionPublisher` | la sessione mostrata al sistema (`publish`, `toMediaItem`), l'albero di Android Auto (`getChildren`, `getMediaItem`, `search`, `playFromMediaId`), la chiusura dopo 30 minuti |
| `RemoteLink` | il collegamento al Jam (`attach`, `transport`) e lo stato che il Jam dice |
| `TrackLoader` | `loadCurrent` a fasi: sceglie la sorgente, prepara, lega la riga ombra, avvia |
| `StreamLoader` | l'indirizzo dello stream: `onUrlError`, `recoverFromUrl`, `syncPreparer`, `bindShadow`, `retryShadow` |
| `LoadFailurePolicy` | cosa fare quando un caricamento fallisce: salto, contatore, `goIdle`, cadute di LAN e podcast |
| `LoadState` | lo stato condiviso del caricamento: token, `waitingStream`, `playWhenReady`, `seekHold`/`seekGen`, `shadowId`, `coldToken` |
| `PlayerState` | il brano corrente, la posizione, la durata, lo stato del backend, la velocità e la lista di partenza (`source`) |
| `ResumeRestorer` | il ripristino della coda salvata (con `RestorePlan`: un solo punto decide cosa ripristinare) |
| `QueueEditor` | le modifiche alla coda (togli, inserisci, sposta, «Svuota» e annulla, `nextInQueue`) e `inUse`, gli id che `OnlineEntries` non pota |
| `PlaybackEvents` | gli eventi del backend: stato, durata, posizione, fine brano, passaggio gapless, conteggio ascolti, punto di ripresa |
| `PlayControls` | i tasti: play, pausa, stop, seek, salti, `playQueue`, casuale e ripetizione; con un Jam vanno al Jam |
| `WindowControl` | il modo di legare i brani (normale, gapless, crossfade), la finestra del prossimo, «pausa a fine brano» |
| `VolumeControl` | il volume di base, la normalizzazione ReplayGain, `gainFactor` |

Gli id di coda sono `QueueId` (`core/audio/queue_id.dart`; negativo = voce online, radio o LAN), le righe della tabella `TrackId`; restano `int` sul filo. Un solo predicato a lotti, `playableAmong` (in `playable_finder.dart`), dice quali id della coda hanno un file senza rete: lo usano il salto offline (a blocchi di 200 voci) e `queueOfflineOutProvider` (F-101). `PlayQueue.items` e `keys` sono viste non modificabili, non copie (F-126): chi aspetta (`await`) tenendole ne fa prima una copia (`queueIds`, `queueKeys`, `availableIndex`, `removeTracks`). Il handler è sceso da 2475 righe a meno di 600, ogni collaboratore sta sotto le 400 (`../storico/refactor/audit-completo/misure.md`).

### Gapless e crossfade

- `transition`: `normal`, `gapless`, `crossfade` (`setTransition`). `crossfadeSeconds` 2-12 (default 6); `crossfadePlainInAlbum`.
- `CrossfadeEngine` usa due backend, rampa a potenza uguale in 20 passi, scambio a metà. Brani corti (< 2x la durata) e l'opzione «stesso album» ripiegano sulla finestra gapless.
- Un backend `GaplessCapable` riceve il prossimo con `setNext`; se la coda cambia, `NextWindow.invalidate`.
- Gapless da URL verso un brano in cache: D-142.

### Karaoke (fasi 128 e 130, D-618..D-624)
- Il filtro della voce in tempo reale è stato tolto (D-624, fase 130): niente `VoiceFilter`, `KaraokeController`, copie di `just_audio` in `third_party/` (tornano i pacchetti di pub.dev). Resta solo la separazione AI («Alta qualità», sotto), che c'è solo su Android; il microfono (`karaokeButtonVisibleProvider`) compare solo dove c'è il motore e mai in una Jam (D-623). Bypass su episodi, radio e video karaoke (`karaokeBypassProvider`): nessuna base (l'audio del video è già la base, D-639), compresi hook `karaokeSource` e precarico.
- **Prefetch e «Elimina» dei modelli (D-707, fase 144).** Con il karaoke acceso `karaokeAutoProvider` non avvia nessuna separazione che richieda i modelli finché mancano e il segnaposto `modelsRemovedByUser` è alzato (`SeparationService.deleteModels`): vale per il brano in ascolto e per il prefetch della coda manuale (che salta comunque se i modelli mancano). L'avvio esplicito (accendere il karaoke, «Avvia», «Riprova» del foglio, «Scarica» della pagina Modelli) abbassa il flag. In `SeparationService` download, delete e `ensureModels` passano da `_exclusive` (una coda sola).
- **«Alta qualità» (fase 128, D-618..D-622, solo Android).** `services/karaoke/separation_service.dart`: modelli Spleeter 2-stem scaricati alla prima richiesta (Hugging Face, revisione fissa, sha256) in `models/spleeter-2stems-7001ba31/`; il lavoro va al canale `codecore/separation` (`SeparationBridge.kt`, `SpleeterDsp.kt`: decodifica MediaCodec, STFT, ONNX Runtime da Kotlin su un thread a priorità bassa, base WAV scritta a pezzi, limite 20 min). La base finisce in `StreamCache` con chiave `karaoke:<chiave stream>` o `karaoke:local:<id>:<mtime>`. Il gestore consulta l'hook `karaokeSource` in `TrackLoader.loadCurrent` e `PlayableFinder.nextFile`; `karaokeChanged()` invalida la finestra gapless e ricarica il brano alla stessa posizione senza ricontare l'ascolto (`sameTrack`). Fase 130 (D-625..D-627): la separazione salva base e voce (`karaoke:base:…`, `karaoke:voice:…`; base + voce = originale); il cursore «Voce» al rilascio chiede `mixFor` (mix nativo `mix` = base + livello × voce, chiave `karaoke:mix:…:<passo di 5 %>`, 100 % = originale, 0 % = base) e il gestore ricarica alla stessa posizione. Le chiamate native passano da una sola coda in Dart (un mix aspetta la separazione); `MixResult` distingue originale, file, fallito, superato: un mix fallito lascia suonare ciò che c'è. File del karaoke fissati (pin) mentre suonano o si mescolano, e cancellati 15 minuti dopo l'ultimo uso (`StreamCache.expire`, controllo ogni 2 min). «Mostra il karaoke» (Impostazioni › Riproduzione) spento nasconde il microfono e spegne il karaoke; con rete a consumo il foglio avvisa del download del modello o del brano da scaricare per intero. **Alla riapertura (D-664):** il karaoke resta acceso (`karaokeOn` si salva subito, senza il debounce delle impostazioni) ma `karaokeAutoProvider` non separa nulla finché non suona qualcosa (eccezione: «Avvia» confermato a mano). **Promemoria (D-685):** `karaokeReminderProvider` conta i promemoria; dopo 20 minuti di karaoke acceso con `karaokeInUseProvider` vuoto la shell propone «Spegni». **Avvio automatico (D-629):** accendere il karaoke separa subito il brano in ascolto e a ogni cambio brano riparte da solo (la riga «Alta qualità» non c'è più; in caso di errore il foglio dà un messaggio e «Riprova», senza ripetizioni automatiche). Con rete a consumo, se serve il modello o il brano intero, il foglio mostra il costo e «Avvia» (`karaokeConfirmedProvider`). `karaokeAutoProvider` (radice dell'app) poi separa uno alla volta, in ordine, i brani messi in coda a mano (`handler.userAhead` dopo `currentIndex`) che hanno già un file locale o in cache, e ne fissa base e voce finché restano in coda; spento, non parte altro ma il lavoro nativo in corso finisce. Tempi: Motorola edge 40 circa 50 s per 4:20 (con il primo download del modello); Redmi Note 9 Pro (Snapdragon 720G) circa 38 s di separazione per 4 min più ~20 s di preparazione, cambio di livello sotto 1 s.

### Video karaoke (fase 131, D-632, D-646, D-647)
- L'audio resta quello di sempre (coda, notifica, cuffie, Android Auto). Il video è un secondo player media_kit muto (`aid=no`), uno per caricamento, che segue l'audio, unico orologio (D-156): `syncStep` fa seek del video oltre 300 ms di scarto, al più uno ogni 2 s; un seek dell'utente passa sempre.
- Il gestore parla col video solo tramite `KaraokeVideoGate`, collegato da `karaokeVideoProvider` (letto in `main.dart` se `kEnableYoutube`).
- `beforePlay(track, start)` in `TrackLoader.loadCurrent`, prima di `play()`: se risponde un Future il gestore mostra `loading` (`LoadState.waitingStream`) e aspetta il primo fotogramma al massimo 10 s, poi suona comunque; pausa o ▶ nel frattempo cambiano solo il desiderio. Brano senza video: null, nessuna attesa.
- `afterSeek(pos)`: se suonava, pausa del backend, attesa del video al massimo 3 s e ripresa. Intanto `LoadState.seekHold` fa ignorare a `PlaybackEvents.onBackendState` pausa e play (stato mostrato «in riproduzione», nessun punto di ripresa salvato); `LoadState.seekGen` fa cedere l'attesa a un seek o a un caricamento più nuovo.
- Un brano karaoke non entra mai nella finestra gapless (`PlayableFinder.nextFile`), anche con `karaokeSource`.
- In background il video si ferma e l'audio no; al ritorno si riallinea o chiede un indirizzo nuovo se `expire` è passato. Un errore: nuovo indirizzo; due errori di fila (contatore azzerato a `ready`): `failed`, suona solo l'audio con l'avviso.

### Streaming

- `StreamPreparer` (`setQueue`, `ready`, `start`, `restart`, `cachedFile`): scarica al massimo 2 file insieme (`maxParallel`), prefetch al massimo dei 3 brani dopo il corrente, per posizione in coda (`StreamItem.pos`), e su rete a consumo 0 se `mobilePrefetch` è spento (eccezione `mobileData.prefetch`, D-609, D-912), 1 nuovo tentativo. Il gestore gli passa fino a 30 righe di libreria (`_lookupAhead`).
- Senza rete il gestore salta al primo brano con un file (`PlayableFinder.skipOffline`, `preparer.isOnline` dalla sonda di rete); la coda ingrigisce le righe con `queueOfflineOutProvider` (D-577).
- Avvio rapido dall'URL (NewPipe su Android, riga yt-dlp altrove), il download in cache prosegue in parallelo, al replay si usa il file. Recupero da URL scaduto fino a 2 volte per brano (R-76), poi si aspetta il file.
- `StreamPromoter.promote` sposta dalla cache alla cartella download; la riga ombra diventa kind 0.
- In Jam non c'è streaming da URL: si aspetta il file in cache.
- Dettagli di rete e limiti in `online.md`.

### Notifica e controlli di sistema

- **Sessione «playing» mentre il brano dopo si carica (fase 247.10, D-1162).** `MediaSessionPublisher` pubblica `playing: true` (con `processingState` loading/buffering) finché l'utente vuole ascoltare: backend `playing`, oppure brano in attesa dello stream o `playPending` (`LoadState`). Così `audio_service` non lascia il primo piano e non rilascia il WakeLock proprio quando serve la rete. `playPending` si imposta quando `backend.play()` è stato chiesto e non c'è ancora l'evento `playing`; si azzera con un evento non `paused`/loading/ready, `pause()`, `goIdle`, `stayStill`, un nuovo caricamento, e comunque dopo al massimo 5 s (timer a colpo singolo che chiama `republish()`), così una pausa del backend (focus perso, chiamata) non lascia la sessione `playing` senza fine. `play()` e `pause()` durante l'attesa dello stream ripubblicano.

- Android: `audio_service` (canale `com.freekmusic.player.audio`), Android Auto via `MediaBrowseTree`, widget 4x1 e tile (`WidgetSync` + `PrefsWidgetBridge`).
- Linux: `MprisControls().attach`. Windows: `SmtcControls().attach` (entrambi in `main.dart`).
- Jam: `attachRemote(RemoteTransport?)` instrada i tasti media al Jam (`hasRemote`).
- Tasti: `click(media)` (85, HEADSETHOOK, widget, tile) → `togglePlayPause()`; 126 e 127 arrivano come `play`/`pause` dalla copia di `audio_service` (`third_party/`). `pause()` senza brano caricato non pubblica nulla.
- Sessione viva in Jam: `RemoteLink` non pubblica mai `idle`; `attachRemote(null)` ricalcola dal player locale (`idle` solo senza brano).
- `play()` a freddo (processo ucciso, tasto cuffie): senza coda ricorda `LoadState.playOnRestore`, e il `restore()` della coda salvata parte suonando; `pause()` lo annulla.
- Chiusura dopo 30 minuti (solo Android, `stopServiceWhenIdle`, R-228): in pausa senza Jam e senza stream in attesa `MediaSessionPublisher` (timer di `idleParkAfter`) «parcheggia» la sessione: salva la ripresa e pubblica `idle` (il servizio si ferma, la notifica sparisce) senza toccare coda, brano e posizione; `play()` o un Jam la riattivano (`unpark`).

### Equalizzatore, preset per genere e Daylist più varia (fasi 231 e 237, D-1050, D-1051)
`EqPreset` (`core/audio/audio_prefs.dart`) ha i preset piatto, bassi, voce, acuti, una decina per genere e `custom` per ultimo; si salva per **nome** dell'enum (`eqPreset.*`), quindi i nomi sono permanenti. Un nome sconosciuto ricade su `flat`. Le curve a 10 punti (`_curves` in `equalizer.dart`) si interpolano sulle bande del dispositivo e sono un punto di partenza, non misurate; i chip stanno in `settings/eq_preset_chips.dart`. Sul computer l'equalizzatore non c'è: la schermata lo dice (`eqUnavailableDesktop`).
`DaylistBuilder` estrae i brani propri a caso fra quelli adatti ai filtri della fascia (R-419…R-422, vedi [«Daylist: filtri al posto degli umori»](libreria-e-dati.md#daylist-filtri-al-posto-degli-umori-kickoff-del-2912), «Estrazione»); `random` e `now` sono iniettati. Senza rete la daylist non si salva e il seme viene dalla fine della fascia (D-1076). «Salva come playlist» sta in `providers/daylist_save_provider.dart`.

### Timer di spegnimento

`SleepTimerNotifier` (`sleep_timer_provider.dart`): per minuti, con fade-out di 5 s in 25 passi via `setVolume` poi `pause`; oppure `startAtTrackEnd` → `handler.pauseAtTrackEnd`. Lo stream `pausedAtTrackEnd` lo azzera. In una Jam ferma solo il telefono su cui è acceso (vedi [Jam](sync-backup-jam.md), «Comandi del player»).

### Pausa a volume zero

`VolumeZeroPauseController` (impostazione `pauseOnZeroVolume`; D-504..D-509):

- Android legge il volume di sistema col canale `codecore/volume` (`VolumeBridge.kt`, ContentObserver); su desktop vale lo slider dell'app.
- Nessun effetto durante un Jam (`hasRemote`).
- La pausa decisa dall'app si dimentica al cambio uscita, a fine timer, a un play dell'utente o al cambio brano.

### Barre di frequenza (fase 249)

- **Interruttore** «Barre di frequenza» (`playerBars`, Impostazioni › Aspetto, «Movimento», dopo «Copertina che ruota»): acceso di serie su computer (Windows, Linux), spento su Android; non si sincronizza (D-1549). Chi aggiorna su computer lo trova acceso una volta (`SettingsStore.migratePlayerBarsD1549`, flag `playerBarsD1549` legato al dispositivo, fuori da backup e sincronizzazione). Ripristino, unione e «Trasloco» su un computer ignorano `playerBars` del backup (`applySettingsJson`); su Android si ripristina. Spento, non si analizza niente.
- **Quando parte l'analisi**: al primo ascolto, anche a player chiuso (`spectrumWarmupProvider`, D-1095), o quando il player mostra un brano che non l'ha (anche in pausa); mai per tutta la libreria. Solo file locali di `listenKinds`, con un formato che `Fingerprinter.supports` accetta (niente Opus e WebM, niente streaming) e al massimo 30 minuti.
- **Una alla volta**: `SpectrumService` ne esegue una e ne tiene una sola in attesa; una richiesta nuova prende il posto di quella in attesa, quella in corso finisce. Se fallisce, il brano non si riprova nella stessa sessione. A che punto è lo dice `spectrumStatusProvider` (in corso, pronta, non riuscita, non prevista, in attesa: fase 270, [disegno](ui-e-design.md)).
- **Analisi** (`spectrum.rs`, sul thread del ponte): decodifica symphonia in mono, FFT scritta a mano su finestre di 2048 campioni con Hann, 24 bande logaritmiche 40 Hz–16 kHz, 10 quadri al secondo. Ogni quadro è il massimo di ogni banda su tutto il suo intervallo; i livelli coprono 60 dB sotto il 95º percentile del brano. Il limite di 30 minuti si conta anche sui campioni decodificati.
- **Cache**: `spectra/` nella cartella cache del sistema, un file `<idBrano>-<dimensione>-<mtime>.bin` (intestazione `FKSP` versione 1, poi un byte per banda per quadro), scrittura atomica. Tetto 150 MiB (esce il meno usato di recente); al primo uso si tolgono i file dei brani non più in libreria. Un file illeggibile si ricalcola; se la scrittura fallisce l'analisi resta in memoria per la sessione. «Svuota cache» la cancella (`AppDataKind.spectra`).

### Riprese e persistenza

- `PlaybackPersistence` (fase 247, D-1161): due timer. Un cambio di sola posizione arma il salvataggio a 15 s; un cambio di coda, brano o modalità lo porta a 2 s (se il timer lento è armato lo si accorcia). Pausa, fine riproduzione e `dispose` (se c'è una scrittura in attesa) salvano subito con `flush`, che ferma entrambi i timer e legge lo stato al momento della scrittura. Formato e chiave invariati. Con un'uscita forzata durante l'ascolto si perdono al più 15 s di posizione; `savedQueue` scarta gli id online; salva `lastQueueUser`; `restore(applyPlus)`. All'avvio `restore` poi `start` (dopo il primo frame).
- **Sessione in una chiave (fase 191.4-191.5, F-1301, F-1300, F-1303)**: `playbackSession` è un JSON `{ids, index, positionMs, contesto…}` scritto con una sola `set`; in lettura vale la chiave nuova, se manca le 10 chiavi vecchie (tolte in una versione successiva, `kRetiredSettingKeys`; una 1.9.0 al ritorno trova l'ultima coda salvata). Una coda di sole voci online/radio **non scrive** (né coda né volume): l'ultima coda reale resta. La posizione di una voce corrente online si salva 0, così `restore()` non la applica al brano di libreria successivo (F-1300; una posizione sbagliata già salvata si ripristina male una volta). Salvataggio anche alla pausa (`flush()`) e all'uscita. `start()` parte **subito dopo** il `restore`, non prima: partendo prima, gli stati intermedi del ripristino sovrascriverebbero la sessione.
- `resume_point.dart`: `kResumeThreshold` 20 min (sotto non si salva), `kResumeEdge` 30 s, `kResumeRewind` 5 s, `kResumeSaveEvery` 15 s, `kSeekConfirm`; funzioni `resumePointFor`, `resumeStartFor`, `isPastEnd`.
- Posizione in `tracks.resume_position_ms`. Un episodio con posizione salvata compare in «Riprendi».

### Podcast

Gli episodi sono `kind = 1`. Soglie: `kEpisodeEdge` 10 s, `kEpisodeHeardAt` 0.95 (ascoltato). Ripresa come sopra. Salti: `rewind`/`fastForward` su un episodio sono 15 s indietro e 30 avanti (`EpisodeSkips`, fino a 1 s dalla fine; niente in Jam), per player, mini player, tastiera e notifica; la notifica aggiunge i due tasti (sotto Android 13 la versione piccola mostra salto, pausa, salto). Pulizia in `podcast_cleanup.dart`. Il giro in background dei feed e la notifica dei nuovi episodi sono in [online.md](online.md) (sezione Podcast).

### Ascolti e radio

- Conteggio ascolti: `ListenTracker` (`begin`, `tick`, `end`, chiamato da `PlaybackEvents.onPosition`) scrive in `plays`.
- `LoadState.shadowId` (la riga ombra a cui vanno gli ascolti di un brano online in coda) segue `QueueEditor.replaceQueueId` (riga ombra fusa in una scaricata: gli ascolti contano sulla riga tenuta) e si azzera in `QueueEditor.removeTracks` (la riga cancellata non riceve ascolti).
- `replaceQueueId(old, new)` (in `QueueEditor`) è l'unico punto del riallaccio dopo una fusione di riga ombra: aggiorna coda (anche lo slot corrente, così «indietro» non porta a un id morto), `LoadState.shadowId`, `PlayerState.source`, il brano corrente e (`online?.rebindRow`) le voci online. Per una voce online in corso (id negativo) il brano corrente e il suo slot restano com'erano: continua in streaming. Chi fonde ne propaga l'id cancellato: `demoteToStream` e `rekeyStream` lo danno al callback `onMerged` a transazione chiusa (Libera spazio e sostituzione dei brani spariti lo girano a `replaceQueueId`), `mergeStreamRow` lo restituisce a promozione e download.
- Radio: `playStations`, ritentativi e riconnessione, titolo in onda da ICY. Le stazioni sono `RadioEntry` con id negativo; casuale e ripeti sono messi da parte finché suona una radio. Caduta: nuovi tentativi dopo 2, 5 e 15 s sulla stessa stazione, poi `onFailure` e riposo; la pausa li ferma (`RadioSession.hold`) e ▶ ricollega, come dopo oltre 30 s di pausa; cuffie staccate e interruzioni fermano anche una radio in attesa (`radio_interruptions.dart`, Android). `radioLink` (collegamento in corso, ora del prossimo tentativo) alimenta il player. Ogni titolo nuovo va a «Appena passati» (`radio_aired.dart`) solo con la cronologia accesa e l’utente che vuole ascoltare.

## Invarianti da non rompere

- La coda di riproduzione è separata dalla lista mostrata.
- I1 e I2 del blocco: ogni operazione di `PlayQueue` finisce in `_settle`. Le chiavi in `_keys` non si riusano.
- `test/services/audio/play_queue_characterization_test.dart` non si tocca.
- La UI parla solo con `PlayerController` e i provider, mai col backend.
- Il prossimo brano nel backend deve coincidere con `peekNext()`: dopo ogni modifica alla coda ricalcolare la finestra (`revision`).
- `savedQueue` non contiene id online (negativi).
- Nessun lavoro pesante sul thread UI.
- Aggiungere campi a `PlayerController` richiede di aggiornare gli spy dei test (vedi trappole).
- Il video non comanda mai l'audio, salvo l'attesa del gate, sempre con un limite di tempo. Ogni nuovo ingresso al karaoke AI deve saltare `isKaraokeVideo`.

## Come si estende

- **Nuovo punto d'ingresso di riproduzione**: metodo in `PlayerController` che costruisce gli id e chiama `handler.playQueue`; scegliere un `PlayContextKind` nuovo solo in coda all'enum.
- **Nuova operazione sulla coda**: in `PlayQueue`, mantenendo `_settle`; aggiungere il caso al test a operazioni casuali.
- **Nuovo backend o piattaforma**: implementare `AudioBackend` (+ `GaplessCapable` se supporta il prossimo) e collegarlo in `main.dart`.
- **Nuovo controllo di sistema**: come `MprisControls`/`SmtcControls`, agganciato in `main.dart` dopo l'handler.
- **Nuova causa di blocco di Shuffle+**: valore in `ShufflePlusBlock` e regola in `plus_allowed`.
- **Nuova soglia o impostazione audio**: `AppSettings` + il codec del dominio in `lib/data/settings/codecs/` (`read` e `encode`: senza, il campo non viene mai salvato) + `SettingsStore` + ARB, poi `handler` o controller che la legge.
- **Nuovo servizio in background**: provider tenuto vivo da `CodecoreApp`.

## Trappole
- **La posizione di un errore è vecchia** (Android): just_audio manda l'evento di errore con la posizione dell'ultima pausa, seek o ri-buffering. `JustAudioBackend.position` la scarta; chi legge `playbackEvent.updatePosition` dopo un errore deve fare lo stesso.
- **Tolta dai recenti (Android, D-1150)**: `TaskRemoval` (`services/audio/`, collegato da `providers/task_removal_wiring.dart`) mette in pausa, salva e parcheggia la sessione (`idle`, come R-228): non `stop()`, che scarica il brano. Con una Jam (attiva, richiesta o in avvio) aspetta `jamReleasedProvider`, chiamato da `JamHold.release` prima di fermare il servizio; un invito aperto e la cassa in attesa si chiudono. `onTaskRemoved` arriva solo se il servizio audio è stato avviato (ha suonato almeno una volta).
- Trappola «il motore sopravvive all'activity» (D-1150): `cleanUpFlutterEngine` gira a ogni distruzione dell'activity, mentre il motore condiviso di `audio_service` può restare vivo (Jam, musica). I canali stanno nel plugin `EngineBridges` (registrati una volta per motore, staccati solo da `onDetachedFromEngine`) e non catturano l'activity; ciò che ne ha bisogno (finestre di permesso, salva/elimina, companion, schermo acceso) la riceve con `attach`/`detach` e senza risponde `no_activity`. I tasti delle notifiche tolgono la notifica solo quando Dart ha risposto (`ShareBridge.deliver`).
- **Il motore Flutter vive quanto il servizio di `audio_service`**: quando è distrutto distrugge il motore (Jam, importazione e invii compresi) anche se un altro servizio tiene il processo. `ReceiveService` e `ImportService` lo tengono legato (`AudioEngineHold`); un nuovo servizio in primo piano che lavora in Dart deve fare lo stesso.
- **Pannelli del player (fase 248)**: `StreamCardsWait` e `QueueSheet` restano in un posto fisso fra un cambio di scheda e l'altro; rimontata, l'attesa dello stream riparte e la coda perde lo scorrimento. Provare a 800×360; le altre trappole sono in [interfaccia e design](ui-e-design.md).
- **Barre, cache fuori dai backup (fase 249)**: `spectra/` non entra in backup, sincronizzazione ed esportazione; si rifà dal file.
- **Barre, analisi solo in primo piano**: con l'app `hidden`, `paused` o `detached` non ne parte una nuova (quella in corso finisce); quella in attesa parte al ritorno. `inactive` (finestra desktop senza focus, schermo diviso) conta come primo piano (`spectrumForeground`).
- **Nomi di `EqPreset` permanenti** (fase 237): rinominarne uno fa perdere la scelta salvata; aggiungere valori è sicuro.
- **Daylist e `recent`** (fase 231): `DaylistStore.clear()` cancella anche lo storico delle ultime daylist (lo usa Memoria); `clear(keepRecent: true)` lo lascia.

- **`PlayContextKind` solo in coda (fase 142)**: l'indice è salvato (prefs `lastContextKind`, `plays.context`); un valore sconosciuto (da una versione più nuova) si legge come `library` (`PlayContextKind.fromIndex`, usata da `playContextOf` e dalla ripresa). La daylist suona con `daylist`. Un indice sconosciuto letto come `library` viene riscritto come `library.index` alla prima ripresa della coda: il tipo originale si perde.
- **Limite errori e ripristino a freddo (fase 135)**: il limite è `>=` (prima `>` lasciava 4 errori); ogni ramo che salta o mostra un errore in `TrackLoader.loadCurrent` (anche `PlayableFinder.skipOffline`, `PlayableFinder.jumpToAvailable`, `notInLibrary`) deve rispettare `cold`, e ogni ramo che esce senza caricare deve ripubblicare `idle` (altrimenti lo spinner resta acceso).
- **Errori di `just_audio` solo su `errorStream` (fase 272)**: da 0.10 `playerStateStream` non li porta. Un errore lascia il player `idle` con `errorCode`, con `playing` ancora vero, e butta il player nativo; `JustAudioBackend` ingoia quell'`idle`, fa `pause()` e dice solo `BackendState.error` (durante un caricamento niente: lo dice l'eccezione del `load`, più un `idle`). L'indice dell'errore è quello del brano in corso anche se a rompersi è il prossimo: il gestore riapre ciò che suonava (un file rotto di nuovo nello stesso punto si salta) e il backend non rimette in finestra il prossimo di allora. Si prova con `just_audio` vero sopra una piattaforma finta (`test/services/audio/just_audio_errors_test.dart`): un `FakeBackend` non lo vede.
- **Rotture dopo il caricamento (fase 272)**: un caricamento riuscito non azzera il conto dei brani rotti (`LoadFailurePolicy.cuts`, un’uscita audio guasta li carica tutti): lo azzerano 10 s ascoltati o una scelta dell’utente, e a 3 si va a riposo. Da fermi il brano resta, ▶ lo riapre dov’era. Una radio che aspetta di riprovare non «suona», quindi just_audio non la mette in pausa su cuffie staccate o interruzione: lo fa `radio_interruptions.dart`.
- **Posizione ogni 200 ms (fase 272)**: `AudioPlayer.positionStream` senza durata (radio) batte ogni 16 ms, anche a schermo spento; il backend usa `createPositionStream()`.
- **Caricamento «interrotto» da nessuno (fase 161)**: con due `setFilePath`/`setAudioSource` ravvicinati mentre il player nativo si sta ancora attivando (il primo della sessione, es. doppio clic su una riga), just_audio resta incastrato: anche l'ultimo caricamento e tutti i successivi finiscono «Loading interrupted», finché non passa uno `stop()`. `JustAudioBackend._setSource` lo fa una volta (se nessun caricamento più recente è in corso) e il gestore non conta mai una `BackendException.interrupted` come brano non riproducibile (la ripete al massimo 2 volte, poi va a riposo).
- **Radio e LAN: registrare e caricare nello stesso turno (fase 203, F-124)**: `OnlineEntries` pota da solo le voci non più in uso (oltre 2000 voci o più vecchie di 12 ore; mai quelle in coda, correnti, nella lista di partenza, nell'annullamento di «Svuota», né quelle registrate da meno di 2 minuti). Una stazione o una sorgente LAN registrata e poi lasciata in una variabile oltre un `await` lungo può sparire: `registerRadio`/`registerLan` e l'inserimento in coda (o il caricamento) vanno nello stesso turno, senza attese in mezzo; un id potato non si riusa, la stazione riregistrata ne riceve uno nuovo.
- **`PlayQueue.items` è una vista (fase 202, F-126)**: segue la coda. Un ciclo che toglie voci o un `await` a metà lettura deve partire da `List.of(queue.items)`; `queueIds` e `queueKeys` del handler restano copie.
- **Promemoria karaoke**: `karaokeInUseProvider` riceve un Set nuovo a ogni brano; chi lo ascolta per un timer usa `.select((s) => s.isEmpty)` (fase 135).

Dalle vecchie trappole (archivio `../storico/gotchas.md`):

- Uno spy di `PlayerController` basato su `noSuchMethod` va aggiornato quando si aggiungono campi.
- `MarqueeText` e le snackbar con anello (D-541) fanno scadere `pumpAndSettle`.
- Un `StreamProvider<void>` non rinotifica: emettere un contatore `int`.
- `ref.listen` su un provider derivato può vedere il valore vecchio: leggere la fonte diretta.
- Pausa a volume zero in background su Android: limite di circa 2 s.
- I receiver Bluetooth vogliono `RECEIVER_EXPORTED`.
- `IndexedStack` non ferma i ticker: usare `TickerMode`.
- Un `TextScaler` custom deve avere `==` e `hashCode`.
- `Semantics(excludeSemantics: true)` toglie il tap.
- Movimento ridotto via adb: servono 3 impostazioni di scala.
- **Hook del karaoke in `TrackLoader.loadCurrent`**: va dopo la pubblicazione dello stato di caricamento, dentro il `try`; nessun `await` prima del ramo dello stream (`LoadState.waitingStream`), altrimenti `online_playback_test` si rompe (fase 128).
- Il `done` di `mqtt_client` può dare errore dentro `runZonedGuarded` (Jam).
- **`waitUntilFirstFrameRendered` di un `VideoController` si completa una volta sola per tutta la sua vita**: Player e VideoController nuovi a ogni caricamento.
- **`volume 0` e `muted` non bastano per il video: serve `aid=no`** (F-2).
- **Test del gestore con `karaokeSource` impostato**: la finestra gapless va provata con l'hook che risponde null (il caso reale di Android).
- **Test di cache e controller del video**: niente attese a tempo dove si può (`StreamCache.touch` usa l'orologio vero).

- **`playPending` non deve sopravvivere a una pausa del backend.** Se resta vero dopo una pausa esterna, la sessione resta `playing` (servizio in primo piano, WakeLock, tasto pausa) senza che suoni nulla, e `togglePlayPause` chiede due tocchi. Vale il limite di 5 s (D-1162); un test con un backend che emette solo sui cambi (come just_audio) e un `play()` a porte chiuse copre il vuoto.
- **Nessun timer periodico nuovo in sottofondo** (giro-natale, limite di consumo): un timer o un ticker si ferma con l’app nascosta o lo schermo spento; l’anello di «Riprendi» segue la posizione senza timer.

## Decisioni chiave

Link a `../decisioni.md`:

- D-68: lo streaming funziona anche a consumo.
- D-81 / D-142: cache e righe ombra; gapless da URL verso un brano in cache.
- D-138..D-145: streaming veloce.
- D-467: `SimilarQueue`.
- D-483..D-497: blocco in coda (D-487 dopo il corrente, D-488 `keepUser`, D-492 blocco suonato diventa normale, D-496 radio azzera, D-497 cos'è uno skip).
- D-504..D-509: pausa a volume zero.
- D-86 / D-94: Shuffle+.
- D-534: shuffle della lista.
- D-541: snackbar.
- D-632, D-646, D-647: video muto sincronizzato e attesa dell'audio.

## «Offline e ripresa» (I-10, I-11) — Offline automatico (fase 175) e ripresa all'aggancio (fase 176) fatti
Requisiti R-329…R-345 in [`storico/feature/feature-offline-e-ripresa.md`](../storico/feature/feature-offline-e-ripresa.md). **Una migrazione** (oggi prevista come **27**, la successiva a quella del pacchetto Podcast): tabella `offline_files(stream_key TEXT PK, file_name TEXT, bytes INT, source INT /* 0 preferiti, 1 daylist, 2 recenti, 3 playlist */, added_at INT)`. Chiavi di impostazioni nuove: `offlineAuto` (bool, spenta), `offlineLists` (insieme delle liste attive), `offlineCapMb` (2048), `offlinePlaylists` (playlist segnate: `p:<uuid>` per le normali, `s:<id>` per le intelligenti, che non hanno `uuid`; per queste la chiave va in `kMergeSkippedKeys`, come `smartMixOff`), `resumeDevices` (indirizzi Bluetooth scelti: **in `kDeviceBoundKeys`**, come gli abbinamenti), `offlineBatteryNoticeSeen`.

### Offline automatico (I-10) — fatto nella fase 175
Costruito come descritto sotto; R-337 (download ad app chiusa) resta «Dopo v1». Interfaccia: `settings/offline_tiles.dart` (interruttore, liste, cursore 256 MB…32 GB, «Scarica ora» con conferma su dati mobili, riga «Offline: N GB» con «Svuota», avviso batteria solo alla prima accensione), `activity/offline_section.dart` (sezione «Offline» in cima alla scheda Attività: N di M e spazio su tetto; M = brani voluti dall'ultimo piano, `offlineWantedProvider`), riga «Offline» nel menu di playlist normali (`p:<uuid>`) e intelligenti (`s:<id>`), `offline_ui_providers.dart`. Il backup non contiene `offline/`; dopo un ripristino `reconcile` all'avvio toglie le righe senza file.
**Dove va il codice.** `lib/services/offline/` (nuovo, puro Dart): `offline_store.dart` (cartella `<appSupportDir>/offline`, mai sotto una cartella della musica né sotto `stream_cache`; file `<streamKey>.<ext>`; `fileFor`, `put`, `remove`, `clear`, `usedBytes`, `reconcile`), `offline_plan.dart` (funzione pura: liste attive + tetto + spazio libero → elenco ordinato da scaricare e insieme da tenere), `offline_runner.dart` (un download alla volta, `RetryPolicy` di oggi, si ferma su rete a consumo). Provider in `providers/offline_providers.dart`, avviato da `CodecoreApp` (come gli altri servizi in background).

**Perché non la cache dello streaming.** `StreamCache` ha LRU, `expire`, `clear` («Libera spazio») e un tetto suo (D-67, D-84): un file Offline lì dentro sarebbe cancellato da regole che non lo conoscono. `OfflineStore` è un'altra cartella con un'altra regola sola: si tiene ciò che il piano chiede, nient'altro.

**Insieme da tenere.** Unione, senza doppioni e solo brani **senza file** in libreria: preferiti `kind` 2; daylist del momento (voci `DaylistItem.own` di `kind` 2 e `suggested`, per chiave dello stream); ultimi 50 ascolti `kind` 2 (`plays` ordinati per `played_at`); i brani `kind` 2 delle playlist in `offlinePlaylists` (normali e intelligenti). Una playlist eliminata (anche dopo l'attesa di I-05) esce dall'insieme da sola: il piano legge solo le playlist che esistono. Chiave = `keyOfStreamPath(path)` o `indexKey` del suggerito. Il piano riempie per priorità (preferiti → daylist → recenti → playlist) fino a `min(offlineCapMb, spazio libero − 500 MB)` (D-84, `disk_space.dart`); ciò che non entra resta in streaming.

**Quando parte.** Con l'app aperta o in riproduzione (nessun lavoro ad app chiusa: R-337 dopo v1), a ogni cambio di: rete (`NetworkProbe.changes`), liste (stream drift di preferiti, daylist, playlist), impostazioni; con un debounce di 30 s. Solo se `!metered && online` (su desktop `NetworkProbe` dice sempre «non a consumo», R-338). «Scarica ora» ignora la rete a consumo dopo la conferma. Download con `YoutubeService.download` e le `DownloadOptions` delle impostazioni (`downloadFormat`, `downloadQuality`, limite di banda) in una cartella `.part` dentro `offline/`, poi `rename` al nome definitivo e riga in `offline_files` nella stessa operazione logica (prima il file, poi la riga). Niente `DownloadQueue`: quella registra brani in libreria. Parallelismo 1, così non ruba banda a «Scarica» (`downloadParallel`, di serie 2: il default 1 del costruttore di `DownloadQueue` non vale perché il provider passa sempre l'impostazione; D-69 parla invece dei 2 download in parallelo dello `StreamPreparer`, `maxParallel = 2`).

**Uscita dalle liste.** `reconcile(keep)`: cancella le righe e i file Offline la cui chiave non è più nell'insieme; all'apertura toglie le righe senza file e i file senza riga. Ogni cancellazione controlla che il percorso stia **dentro** `offline/` (stessa guardia di `EpisodeDownloader._inside`) e che il nome sia `isStreamKey`: nient'altro si cancella mai (R-334).

**Riproduzione.** `StreamPreparer._cached` guarda prima `OfflineStore.fileFor(key)`, poi `StreamCache.fileFor(key)`: un file Offline suona senza rete e conta come «ha un file» anche per `PlayableFinder.skipOffline` e per `queueOfflineOutProvider` (righe grigie senza rete, D-577). Il file Offline non si «tocca» nell'LRU e non si fissa (`pin`): nessuno lo sfratta. «Scarica» (`StreamPromoter.promote`, D-67) prende il file da Offline se c'è (poi `remove` della riga Offline), altrimenti dalla cache come oggi (R-335).

**Backup e sync.** Cartella fuori dal backup (come la cache, D-76/D-81); la tabella `offline_files` finisce nella copia `VACUUM INTO` ma sul dispositivo che ripristina `reconcile` all'apertura toglie le righe senza file: nessun cambio al formato (D-280/D-319). Nulla nel sync.

### Ripresa all'aggancio (I-11, solo Android) — fatta nella fase 176
**Dove sta il codice.** Kotlin: `MainActivity.kt` (l'ascoltatore A2DP manda `bluetoothConnected {address, name}` su `codecore/audio`; metodi per l'elenco degli abbinati, il permesso, il componente del ricevitore e il Companion), `ResumeReceiver.kt` (dichiarato nel manifest per `ACTION_ACL_CONNECTED`, abilitato con `setComponentEnabledSetting` solo se `resumeDevices` non è vuota), `CompanionResume.kt` (associazione e `CompanionDeviceService`, API 31+). Dart: `services/audio/resume_on_connect.dart` (pura), `providers/resume_on_connect_providers.dart` (avviato da `CodecoreApp`), `settings/resume_devices_tiles.dart`, `bluetooth_outputs.dart` (`fetchBluetoothOutputs`: gli A2DP **abbinati**, anche non collegati, e `BLUETOOTH_CONNECT` come D-201). Chiave `resumeDevices` (indirizzi, in `kDeviceBoundKeys`: né backup né sync).

**Flussi.** (1) App viva: evento di un indirizzo in `resumeDevices` → attesa che l'uscita diventi Bluetooth (max 5 s) → se `!playing && !jamActive && queue.isNotEmpty` → `play()` sulla coda già ripristinata da `restore`, senza `playFromList`. (2) App chiusa: `ResumeReceiver` filtra sull'indirizzo scelto prima di ogni lavoro, aspetta **6 s** (l'app viva può aver già ripreso), controlla il flag nativo `blocked` (Jam o sessione remota, scritto dal Dart) e che esista una coda salvata, poi mostra la notifica «<nome> collegato» + «Tocca per riprendere la musica» (due stringhe Android localizzate, senza pulsante); il tocco apre `MainActivity` con l'extra `codecore.target = resume`, letto come `takeLaunchTarget` (R94), e il Dart fa `play()`: mai un `play()` nudo dal ricevitore (Android 15). Ogni tocco riprende, anche dopo una pausa. (3) Android 12+ (API 31+): interruttore «Riprendi da solo» (compare solo se `companionSupported`) che associa ogni dispositivo scelto con `CompanionDeviceManager`; `onDeviceAppeared` avvia il servizio in primo piano. Togliere un dispositivo toglie anche la sua associazione. Sotto API 31 o su rifiuto resta la notifica (R119). Dispositivi scelti ma non più abbinati restano in elenco per poterli spegnere.

**Pausa allo stacco (R-343).** Già data da `audio_session` (`AUDIO_BECOMING_NOISY`): nessun codice aggiunto.

**Invarianti.** Mai ripresa in Jam, a coda vuota o se suona già (R-342); la coda non cambia. Una riconnessione Bluetooth dopo una pausa manuale riprende comunque (R-340/R-342 non prevedono il filtro «pausa recente»): accettato.

**Esiti sul telefono (Mi A3, Android 11, JBL Tune 720BT, volume 0).** Stacco da Impostazioni › Dispositivi connessi (`svc bluetooth disable` è rifiutato): `media_session` da stato 3 a 2 in 1–3 s, uscita sull'altoparlante. App viva: ricollegando le JBL la riproduzione riparte (stato 3) e il ricevitore non mostra nulla. App chiusa (processo ucciso con `am crash`: un'app fermata a forza non riceve broadcast): dopo 6 s la notifica «JBL Tune 720BT collegato / Tocca per riprendere la musica»; il tocco, simulato con lo stesso intent (`am start … --es codecore.target resume`), riprende alla posizione salvata (138 s); il tocco vero dalla tendina non è stato provato. Companion: non verificabile (API 30, la voce non compare); codice compilato, mai provato su un telefono. Redmi Note 9 Pro non provato (usato da un'altra chat).

**Punti di prova.** `offline_plan` puro (tetto 100 MB, liste da 150 MB, spazio sotto il margine); `OfflineStore` su cartella temporanea con **file sentinella** fuori da `offline/` e un file in libreria della stessa chiave; `NetworkProbe` con canale finto (a consumo → fermo, Wi-Fi → ripresa); `StreamPreparer` con Offline finto (rete spenta → file Offline); `ResumeOnConnect` con canale Bluetooth finto, stato di riproduzione e Jam finti; ricevitore Kotlin provato con adb (nessun test strumentale).

## «Taglio inizio e fine» (kickoff del 15/12) — costruito, fase 240

Requisiti R-381…R-402 in [`feature/feature-taglio.md`](../feature/feature-taglio.md); aspetto: `docs/mockups/taglio/a-foglio.html`. Il file audio non si tocca mai: i punti stanno nel DB e li applica il lettore.

**Dati.** `Tracks` riceve `trimStartMs`, `trimEndMs` (interi nullable, millisecondi dall'inizio del file) e `trimUpdatedAt` (data dell'ultima modifica, anche della rimozione; serve a sync e backup). Migrazione `if (from < 31)` in `app_database.dart` (la 30 è della fase 232; se cambia l'ordine si prende il numero libero successivo). `durationMs` resta la durata del file: la durata suonata si calcola (`fine ?? durationMs` − `inizio ?? 0`) con un solo helper Dart (liste, editor, «Salta inizio/fine…») e una sola espressione SQL in `rule_sql.dart` (`RuleField.duration`). Nessuno scrive la durata tagliata in `durationMs`, così scansione e «versione migliore» non perdono nulla.

**Riproduzione.** `AudioBackend.load`, `loadUri` e `setNext` ricevono un `Clip?` (inizio, fine); solo se non è nullo `JustAudioBackend` avvolge la sorgente in `ClippingAudioSource` (Android: `ClippingMediaSource` di media3; desktop: `just_audio_media_kit` 2.0.6+ la traduce in `Media(start, end)` di mpv). I brani senza taglio passano per la strada di oggi (stessa sorgente, stesso gapless). `TrackLoader._loadSource`, gli `streams.load*` e `CrossfadeEngine._prepareOther` passano il clip del brano. Con il clip il lettore riporta posizione e durata relative alla parte suonata: `MediaItem.duration` (`media_session_publisher.dart`), la soglia d'ascolto (`playback_events.dart`, 30 s o metà durata) e l'innesco della dissolvenza incrociata (`_onMainPosition`, `remaining = duration − p`) si adattano senza codice nuovo, ma vanno provati sui brani tagliati.
- **Ripresa**: `resumePositionMs` si salva assoluto (posizione del lettore + inizio); al caricamento `start = resume − inizio` se cade dentro la parte suonata, altrimenti 0.
- **Spostamenti**: il controller limita il seek a `[0, durata)`; un seek alla fine o oltre passa al brano dopo (issue just_audio #778: posizione oltre la durata dopo un seek alla fine).
- **Dissolvenza del taglio (0,5 s)**: riusa `RampTicker` e `Side.factor/apply` di `crossfade_engine.dart`; rampa in entrata se c'è l'inizio, in uscita a `durata − 0,5 s` se c'è la fine; mai quando la dissolvenza incrociata è attiva; il fattore torna a 1 a ogni cambio di brano, pausa, seek o stop (il volume non resta mai basso).
- **«Ascolta intero»**: flag transitorio sull'elemento della coda (non nel DB, non nella coda salvata): quel caricamento usa `Clip` nullo; si azzera a ogni nuova richiesta di riproduzione (`loadChosen`), non nei tentativi di recupero dello stesso caricamento.
- **Salvare un nuovo taglio del brano in riproduzione** non cambia la riproduzione in corso: vale dal prossimo avvio del brano.
- **Anteprima dell'editor**: un `AudioBackend` a parte, creato dall'editor e chiuso alla chiusura, non registrato in `audio_service`, senza `ListenTracker` né cronologia; il lettore principale va in pausa all'apertura dell'anteprima e resta dov'era.

**File sostituito.** Una sola funzione (`TrimPolicy.onDurationChanged(old, new)`) chiamata da `BetterVersionService.replace`, da `AppTrash.restore` (il cestino salva i punti in `meta.json` e li rimette con la riga, in una transazione; una voce vecchia senza chiavi passa dalla funzione) e dall'aggiornamento della scansione (`upsertBatch`, senza avviso) quando `durationMs` cambia; l'annullamento di `replace` rimette le tre colonne. Oltre 2 s di differenza → punti a null, `trimUpdatedAt` invariato (non è una rimozione dell'utente: sync e backup non la propagano), avviso (`ReplaceResult.trimDropped`); entro 2 s restano, ma si tolgono anche se non stanno più nel file (fine oltre la nuova durata o parte suonata sotto 5 s). Durata 0 (sconosciuta), vecchia o nuova, non toglie mai i punti per la differenza. «Scarica» di un brano in streaming (`mergeStreamRow`) porta i punti sulla riga del file se questa non ne ha; `rekeyStream` (altro video) li toglie. `setTrim` salva `null` per i punti che non cambiano nulla (inizio 0, fine = durata); id sconosciuto → `TrimError.notFound`.

**Dove viaggia.** Backup: campo `trim` (`{startMs, endMs, updatedAt}`, omesso se assente) in `TrackUserData` (`user_data.dart`), scritto da `collectUserData` (`backup_queries.dart`) e unito da `mergeUserData` (`backup_merge.dart`): vince il `updatedAt` più recente; chiave assente = nulla da fare (backup vecchi), chiave ignota per le app vecchie (`fromJson` legge per chiave). `kBackupFormat` non cambia. Sync: lista `trims` a parte nel pacchetto (`TrimEntry`, `playlist_sync_repository.dart`), solo brani della libreria (`kind` 0; le righe in streaming no) e solo da un dispositivo «mio»: vince `trimUpdatedAt` strettamente più recente, rimozione compresa; parità = nulla; punti non validi (`checkTrim`, tetto 24 h se la durata è 0) o file di durata diversa oltre `TrimPolicy.toleranceMs` (un altro rip) ignorati; una sola voce per brano (la più recente); all'`apply` la data locale si ricontrolla. Un pacchetto senza `trims` non tocca nulla. Il backup scarta una voce `trim` con un punto presente ma non numerico (non è una rimozione). Jam: `JamItem` riceve `trimStartMs`/`trimEndMs` (omessi se assenti); l'ospite costruisce il clip anche per `JamSource.remote`.

**UI.** Voce «Taglia inizio/fine» e «Ascolta intero» in `track_actions/menu.dart` (`menuGroups`; non sugli episodi, `kind = 1`); foglio `TrimSheet` nuovo in `lib/ui/widgets/` (finestra centrata su desktop) con maniglie accessibili (azioni semantiche ±1 s, frecce e Maiusc+frecce); campi Inizio/Fine in `track_edit_dialog.dart`; forbici nella riga del brano (`track_row/`); «Salta inizio/fine…» e «Togli taglio» in `bulk_actions.dart`. Solo token del tema.

**Invarianti.** Brano senza taglio = comportamento identico a prima (stessa sorgente). Parte suonata ≥ 5 s, controllato nel repository, non solo nella UI. Nessuna scrittura su file o tag. Un backup o messaggio Jam senza i campi non dà mai errore.
