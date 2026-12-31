# Inventario delle funzioni

Commit: 2faa573c (fasi 243–270 e 272)
Data: 2026-12-27

Come aggiornarlo: `git diff --stat <commit sopra>..HEAD -- lib android linux windows` e per ogni schermata, chiave di `settings_store.dart` o job nuovo/tolto aggiungere/togliere la riga; gli ID FE-NN non si riusano mai (FE-235, tolta: era un doppione di FE-084) (una funzione tolta resta come «rimossa in <commit>»); poi riscrivere Commit e Data.

Origine: «D-NN» è la decisione in `docs/decisioni.md` quando è stata trovata; il resto è il primo commit che ha creato il file d'ingresso (`git log --diff-filter=A`), quindi dà la data di nascita del file, non sempre della funzione (file spostati o rinominati perdono la storia). Le righe senza D-NN non hanno una decisione nota. La colonna «Impostazioni» elenca le chiavi di `shared_preferences` che cambiano la funzione.

## Libreria

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-001 | Libreria (tab): pagina di pulsanti con il conteggio | `lib/ui/screens/library/library_screen.dart (LibraryScreen)`, `library_body.dart` | Tre pulsanti grandi con copertina (Playlist, Album, Artisti) e i compatti; in testata lente, «Esporta playlist», «+»; stati di permesso, primo avvio, errore e scansione (fase 263) | D-28 · fase 3 dda28df1 2026-10-14 | librarySort, librarySortAscending, libraryGrid, libraryGridChosen, libraryDensity |
| FE-002 | Ordina, griglia/lista e densità | `lib/ui/screens/library/library_list_screen.dart (LibraryListScreen)`, `albums_screen.dart (AlbumsScreen)`, `artists_screen.dart (ArtistsScreen)` | La schermata di Album, Artisti e Playlist: campo di ricerca, filtri, «Ordina per», griglia o lista, tre densità (fase 263). Ogni schermata ha il suo «Ordina per», sincronizzato tra i dispositivi (D-1103, fase 261) | anello 6d1e8894 2026-10-22 | listSorts, librarySort, librarySortAscending, libraryGrid, libraryDensity |
| FE-003 | Isola della Libreria (menu ⋮ e cartelle) | rimossa nella fase 263 | Sostituita dalla pagina di pulsanti (FE-001) | fase 90 3a22efc7 2026-11-06 |  |
| FE-004 | Tutti i brani e Scaricati senza playlist | `lib/ui/screens/library/all_tracks_screen.dart (AllTracksScreen)` | Tabella/elenco dei brani con campo di ricerca, filtro Tutti/Sul dispositivo/In streaming, «Ordina per» proprio di ciascuna delle due schermate (con verso) e azioni di gruppo (fasi 261, 264) | fase 11 c1afb307 2026-10-15 | listSorts |
| FE-005 | Preferiti | `lib/ui/screens/library/favorites_screen.dart (FavoritesScreen)` | I brani col cuore (anche online salvati; gli episodi stanno in FE-324), con ricerca, «Ordina per» e gli album e le playlist preferiti | fase 11 56e47a4b 2026-10-15 | listSorts |
| FE-006 | Pagina album | `lib/ui/screens/library/album_detail_screen.dart:72 (AlbumDetailScreen)` | Brani dell'album, riproduzione, download dell'album mancante da YouTube Music (non nella build lite) | fase 3 dda28df1 2026-10-14 |  |
| FE-007 | Pagina artista | `lib/ui/screens/library/artist_screen.dart:39 (ArtistDetailScreen)` | Album a griglia, più ascoltati e «Tutti i brani» ordinabile (`ArtistTracksScreen`), «Segui», link a YouTube Music | fase 11 7af6d93b 2026-10-16 |  |
| FE-008 | Generi della libreria | `lib/ui/screens/library/library_genres_screen.dart:15 (LibraryGenresScreen)` | Generi grandi calcolati dall’app, a tessere con segno, numero e stili principali; ricerca, «Ordina per», «Senza genere» in fondo, riga di avanzamento della ricerca online (D-1130, fase 273) | 124 3bbbb1fc 2026-11-16 | listSorts |
| FE-009 | Lente della Libreria | `lib/ui/screens/library/library_results.dart (LibraryResults)`, `search_tracks_screen.dart` (SearchTracksScreen) | Cerca in tutto il salvato: Brani, Album, Artisti, Playlist (anche intelligenti), Generi, Podcast, Radio, ognuno con «Tutti» (fase 263) | D-399 · (storia non rintracciabile per questo file) |  |
| FE-010 | Sezione dei risultati | `lib/ui/screens/library/search_section_screen.dart (SearchSectionScreen)` | Pagina intera di un gruppo dei risultati (album, artisti, playlist, generi, podcast, radio) | (storia non rintracciabile per questo file) |  |
| FE-011 | Cartelle musicali (aggiungi, rimuovi, riscansiona) | `lib/ui/screens/library/folders_sheet.dart:28 (FoldersSheet)` | Gestione delle cartelle scansionate; da Impostazioni > Libreria e dall'onboarding | D-12 · fase 3 dda28df1 2026-10-14 |  |
| FE-012 | Scansione incrementale e stato | `lib/ui/screens/library/scan_status.dart` | Scanner che legge i tag, mostra l'avanzamento e il motivo di un fallimento | fase 1 c223e936 2026-10-14 | scan_needs_permission |
| FE-013 | Nuova scansione dopo il permesso audio (job) | `lib/providers/startup_providers.dart:85` | Android: ripete la scansione saltata quando il permesso arriva | 535a8d38 2026-10-20 | scan_needs_permission |
| FE-014 | Banner permesso audio | `lib/ui/screens/home/audio_permission_banner.dart` | Spiega e apre le impostazioni di sistema | PR #210 a3b35eef 2026-11-22 |  |
| FE-016 | Controllo libreria (unisce le ex FE-015, FE-017, FE-021, FE-023: unite in FE-016) | `lib/ui/screens/library/library_check_screen.dart:22 (LibraryCheckScreen)` | Una schermata a sezioni: niente trovato online (se > 0), senza dati, senza copertina, senza testo, non trovati, duplicati (rispetta «Non sono duplicati»), illeggibili, bassa qualità, non più disponibili online; azioni di gruppo; da Memoria e da Impostazioni > Libreria; il pulsante verso il registro della seconda opinione si chiama «Secondo parere» (voce unica «Controllo libreria»; le scorciatoie «Duplicati» e «Brani non trovati» tolte, 235) | 183 707d88b5 2026-12-05 | notDuplicates (per coppia nel DB `not_duplicate_pairs`; dalla 189.4 non più nelle preferenze) |
| FE-018 | Registro della seconda opinione | `lib/ui/screens/library/second_opinion_log_screen.dart:16 (SecondOpinionLogScreen)` | Cosa ha cambiato la seconda lettura dei dati e come annullare; nel Registro il lavoro è il dettaglio di una riga (FE-170) | fase 35 16514029 2026-10-22 |  |
| FE-019 | Cestino dell'app | `lib/ui/screens/library/app_trash_tile.dart` | File eliminati tenuti in un cestino proprio, ripristino e svuotamento; si apre da Impostazioni › Libreria (D-1134) | D-831 · 177 a5196a40 2026-12-02 |  |
| FE-020 | Svuotamento automatico del cestino (job) | `lib/providers/better_version_providers.dart:50` | All'avvio toglie dal cestino i file scaduti | D-831 · 177 a5196a40 2026-12-02 |  |
| FE-022 | Brani nascosti | `lib/ui/screens/cleanup/hidden_tracks_screen.dart:20 (HiddenTracksScreen)` | Elenco dei brani nascosti dal Registro/pulizia, con «Ripristina» sulla riga e «Annulla» | fase 21 a03ef1e3 2026-10-17 |  |
| FE-024 | Libera spazio | `lib/ui/screens/memory/free_space_screen.dart:17 (FreeSpaceScreen)` | Elimina i file scaricati che sono anche in streaming | D-615 · 126 76a16eef 2026-11-17 |  |
| FE-025 | Mai ascoltati | `lib/ui/screens/memory/never_played_screen.dart:22 (NeverPlayedScreen)` | Brani mai riprodotti, per decidere cosa togliere | memoria 3645d5eb 2026-10-22 |  |
| FE-026 | Cronologia ascolti | `lib/ui/screens/history/history_screen.dart:38 (HistoryScreen)` | Calendario con intensità, elenco per giorno a blocchi, ricerca, rimuovi un ascolto con «Annulla», svuota (solo su questo dispositivo) | D-68 · fase 20 97ffb2f1 2026-10-16, rifatta in 268 | recordHistory |
| FE-027 | Versione migliore | `lib/ui/screens/library/better_version_sheet.dart` | Propone una versione di qualità migliore di un brano di libreria | 177 a5196a40 2026-12-02 |  |
| FE-028 | Rilettura dei generi (job) | `lib/providers/genre_reread_providers.dart:27` | In background rilegge i generi della libreria esistente | fase 93 a4854033 2026-11-06 | genreRereadAfter, genreRereadDone |
| FE-029 | Correzione lunghezze mp3 (job una tantum) | `lib/providers/startup_providers.dart:65` | Una sola volta corregge le durate lette male | 70 773c4705 2026-11-02 | mp3DurationFix1 |
| FE-030 | Correzione copertine condivise (una tantum) | `lib/services/scanner/shared_cover_fix.dart` | Separa le copertine condivise per errore da brani diversi | PR #185 9364c42a 2026-11-12 | sharedUnknownCoverFix1 |
| FE-031 | Miniature delle copertine e potatura tombstone (dopo l'avvio) | `lib/main.dart:394` | 5 s dopo il primo frame crea le miniature mancanti e pota i segni di cancellazione della sync | 0991bb45 2026-10-20 |  |
| FE-032 | Scelta/ripristino copertina | `lib/ui/widgets/cover_picker_sheet.dart` | Cambia la copertina di un brano o album, torna all'originale | D-114 · fase 54 b5a728ff 2026-10-26 |  |
| FE-033 | Pulisci la cache delle copertine | `lib/ui/screens/memory/memory_app_data.dart` | Impostazioni > Memoria > Cache > Copertine: svuota le copertine in cache, con conferma (la voce è uscita dalle Impostazioni, 186.2) | anello 5ef79b00 2026-10-22 |  |
| FE-034 | Elimina dal dispositivo | `lib/ui/widgets/delete_tracks.dart` | Conferma ed elimina i file (anche da selezione) | libreria ba1cc555 2026-10-21 |  |
| FE-035 | Azioni di gruppo su selezione | `lib/ui/widgets/bulk_actions.dart` | Barra di selezione: in coda, playlist, preferiti, scarica, condividi, elimina | fase 19 72ec5a06 2026-10-16 |  |
| FE-036 | Menu azioni di un brano | `lib/ui/widgets/track_actions.dart:95 (TrackActionGroup)` | Un solo menu (foglio su telefono, menu contestuale su PC) con Raccolta, Vai a, Modifica, Coda, Altro | fase 11 94e69f20 2026-10-16 |  |
| FE-037 | Tabella brani con colonne (computer) | `lib/ui/widgets/track_table.dart` | Tabella ordinabile con selezione e trascinamento | 156 84e849c9 2026-11-25 |  |
| FE-038 | Scorciatoie della Libreria | `lib/ui/screens/library/library_shortcuts.dart`, `library_big_shortcuts.dart` | I pulsanti della pagina Libreria; `LibraryShortcuts` anche in Home | D-28 · anello 6d1e8894 2026-10-22 |  |
| FE-327 | «+» e spunta sui brani | `lib/ui/widgets/library_mark.dart (LibraryMark, TrackMark)`, `library_mark_actions.dart` | Un solo segno sulla copertina di ogni riga di brani (e nel player): «+» salva il brano online, la spunta dice che è in Libreria (piena se è sul telefono), anello durante lo scaricamento, errore. Tocco sulla spunta: rimuove, con «Annulla»; per un file scaricato dall’app chiede «Rimuovere anche il file?», un file tuo non si tocca. Nella Jam solo sui brani che il telefono può scaricare da sé | fase 270 cb6d9ce6 |  |
| FE-328 | «+» che salva tutta una lista | `lib/ui/widgets/library_mark.dart (MarkLook.header)` | Sulla copertina grande di album e playlist online: salva tutti i brani (senza scaricare) con un solo «Annulla»; se la lista è ancora in abbinamento aspetta (anello con la percentuale, secondo tocco per fermare) e dice quante canzoni non ha trovato | fase 270 cb6d9ce6 |  |
| FE-340 | Genere corretto a mano | `lib/ui/widgets/genre_edit_sheet.dart (showGenreSheet)` | «Genere» nel menu di un brano o di una selezione: genere, stile (anche nuovo), «Torna alla scelta automatica»; il file non cambia e la scelta vince sulle ricerche | fase 273 |  |
| FE-341 | Rinomina e unione di generi e stili | `lib/ui/screens/search/genre_manage.dart (showGenreMenu)` | Dai tre puntini del genere: «Rinomina», «Torna al nome originale», «Unisci», «Separa»; valgono anche per i brani che arrivano dopo | fase 273 |  |
| FE-342 | Generi e stili online | `lib/services/online/enrich/genre_enricher.dart` | In background, dopo il completamento: MusicBrainz (brano, album, artista) e, con la chiave, Discogs; se una fonte riposa riprova dopo 5 minuti | fase 273 | autoEnrich |
| FE-343 | Fonti dei generi (chiave Discogs) | `lib/ui/screens/settings/genre_sources_screen.dart (GenreSourcesScreen)` | Online e download: incolla, «Prova la chiave», «Rimuovi»; la chiave resta sul dispositivo (mai in backup, sincronizzazione, registro) | fase 273 |  |
| FE-344 | Correggi ritmo, voce e lingua | `lib/ui/widgets/track_actions/traits_sheet.dart (showTraitsSheet)` | Dal menu di un brano, da Dettagli o da una selezione: BPM (×2, ÷2), intensità, voce e fino a due lingue a mano, «Torna automatico» sul brano singolo; si scrive solo ciò che si tocca; non sugli episodi. Dettagli mostra i valori con la fonte | R-432, R-434, R-435 · fase 283 |  |

## Riproduzione e coda

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-039 | Coda di riproduzione | `lib/ui/screens/now_playing/queue_sheet.dart:27 (QueueSheet)` | Brano ora, blocco dell'utente, poi il resto; riordina, rimuovi, svuota, ricostruisci | fase 3 dda28df1 2026-10-14 |  |
| FE-040 | Aggiungi in coda / dopo | `lib/ui/widgets/track_actions/library_actions.dart` | Voce di menu con conferma «Messo in coda» | fase 2 2e15ef3c 2026-10-14 |  |
| FE-041 | Casuale e ripeti | `lib/ui/widgets/shuffle_button.dart` | Casuale (anche per lista: playlistShuffles) e ripeti off/tutto/uno | D-534, D-749 · 31 d91b3316 2026-10-22 | playlistShuffles, shuffle, repeat |
| FE-042 | Shuffle+ (casuale con suggerimenti) | `lib/ui/screens/now_playing/shuffle_plus_sheet.dart` | Inserisce brani simili ogni N brani; con i dati mobili solo se lo consente «Usa i dati mobili» o «Suggeriti, Casuale+ e Daylist» | D-137 · 31 be08a78b 2026-10-22 | shufflePlus, shufflePlusEvery, mobileData.suggestions |
| FE-043 | Impostazioni Shuffle+ | `lib/ui/screens/settings/shuffle_plus_tiles.dart` | Si attiva dal pulsante shuffle (terzo tocco); in Impostazioni > Riproduzione > Altre opzioni una sola riga «Casuale+: ogni quanti brani» con cursore, stato e consumo stimato nel sottotitolo; `shufflePlus` non viaggia nella sync | D-137 · 31 d91b3316 2026-10-22 | shufflePlus, shufflePlusEvery |
| FE-044 | Brani suggeriti | `lib/ui/screens/now_playing/suggestions_screen.dart:47 (SuggestionsScreen)` | Cronologia dei suggerimenti e come sono andati (ascoltato, saltato, scaricato); «Svuota suggeriti» ne cancella l’elenco (fase 269) | D-436 · 31 ffd3a787 2026-10-22 |  |
| FE-045 | Scheda «suggerito» e proposte di riconoscimento | `lib/ui/screens/now_playing/proposal_card.dart` | Nel player: accetta/scarta una proposta di identità del brano | 69e 820016bd 2026-11-02 |  |
| FE-046 | Non mi piace (brano o artista) | `lib/ui/widgets/dislike_sheet.dart` | Foglio per bloccare brano/artista dai suggerimenti | D-436 · fase 101 6b5c0a32 2026-11-09 |  |
| FE-047 | Elenco dei «Non mi piace» | `lib/ui/screens/settings/dislikes_screen.dart:16 (DislikesScreen)` | Brani e artisti bloccati, per toglierli | D-468 · fase 101 6b5c0a32 2026-11-09 |  |
| FE-048 | Transizione: normale, gapless, dissolvenza | `lib/ui/screens/settings/transition_settings_tiles.dart` | Sceglie il tipo, la durata (2-12 s) e se saltare la dissolvenza dentro un album | fase 18 f2e9c1ca 2026-10-16 | transition, crossfadeSeconds, crossfadePlainInAlbum |
| FE-049 | Equalizzatore (altoparlante/cuffie) | `lib/ui/screens/settings/equalizer_screen.dart:18 (EqualizerScreen)` | Preset (piatto, bassi, voce, acuti e preset per genere, in una riga che scorre) e bande proprie per uscita; scelta automatica dell'uscita; sul computer una nota dice che l'equalizzatore non c'è (237) | fase 17 40dc5aeb 2026-10-16 | eqEnabled, eqPreset.speaker, eqPreset.headphones, eqGains.speaker, eqGains.headphones |
| FE-286 | Preset dell'equalizzatore per genere | `lib/ui/screens/settings/eq_preset_chips.dart` | Una decina di preset per genere (curve a 10 punti interpolate sulle bande del dispositivo); il preset si salva per nome dell'enum `EqPreset` (nomi permanenti) | D-1051 · 237 663b9780 2026-12-18 | eqPreset.speaker, eqPreset.headphones |
| FE-050 | Velocità di riproduzione | `lib/ui/widgets/speed_button.dart` | Da 0,5x a 2x, ricordata | fase 17 2bbe2bff 2026-10-16 | playbackSpeed |
| FE-051 | Normalizza il volume | `lib/ui/screens/settings/registry/entries_playback.dart`, `lib/ui/screens/settings/playback_tiles.dart` | «Stesso volume per tutti i brani» in Impostazioni > Riproduzione (ReplayGain) | anello 5ef79b00 2026-10-22 | normalizeVolume |
| FE-052 | Pausa a volume zero | `lib/providers/volume_zero_pause_provider.dart` | Mette in pausa quando il volume di sistema va a zero | 111 045364f0 2026-11-10 | pauseOnZeroVolume |
| FE-053 | Timer di spegnimento | `lib/providers/sleep_timer_provider.dart` | Pausa dopo N minuti o a fine brano con dissolvenza di 5 s; chip nel player | fase 7 0c65d9a7 2026-10-14 |  |
| FE-054 | Ripristino della coda al riavvio | `lib/services/audio/playback_persistence.dart` | Salva coda, posizione, volume, casuale, ripeti e contesto; ripristina dopo il primo frame | D-342 · fase 2 766b3748 2026-10-14 | lastQueueIds, lastQueueUser, lastIndex, lastPositionMs, volume, shuffle, repeat, lastContextKind, lastContextName, lastListKey |
| FE-055 | Preascolto di un brano (computer) | `lib/ui/widgets/track_actions/library_actions.dart` | Ascolto breve senza toccare la coda; solo desktop | fase 17 11c43f26 2026-10-16 |  |
| FE-056 | Ripresa dopo il collegamento Bluetooth (Android) | `lib/services/audio/resume_on_connect.dart` | Un dispositivo scelto si collega e la coda riprende | 176 d7df1c7a 2026-12-02 | resumeDevices |
| FE-057 | Scelta dispositivi per la ripresa | `lib/ui/screens/settings/resume_devices_tiles.dart` | Elenco di uscite Bluetooth e associazione col servizio companion; in Impostazioni > Riproduzione (Android) | 176 d7df1c7a 2026-12-02 | resumeDevices |
| FE-058 | Uscite audio e rilevamento cuffie | `lib/services/audio/output_route.dart` | Aggiorna l'equalizzatore e il profilo secondo l'uscita | fase 17 40dc5aeb 2026-10-16 |  |
| FE-059 | Casuale su tutto (Home) | `lib/ui/screens/home/home_blocks.dart:61` | Una tessera della Home che mescola tutta la libreria | D-767 · anello ba68cd70 2026-10-22 |  |
| FE-060 | Ripresa dalla posizione (episodi, brani lunghi) | `lib/services/audio/resume_point.dart` | Ricorda dove eri nei brani lunghi e negli episodi | fase 17 b8a3ba25 2026-10-16 |  |
| FE-275 | Svuota e annulla (coda) | `lib/ui/screens/now_playing/queue_sheet.dart` | «Svuota» toglie tutto dopo il brano che suona; snackbar «Coda svuotata» con «Annulla» che ripristina la coda e tiene i brani aggiunti dopo; conteggio una volta sola; riga identica alla precedente marcata «Ripetuto» | D-865 · 187 f9ef4cad 2026-12-05 | |

## Player

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-061 | Player a schermo intero | `lib/ui/screens/now_playing/now_playing_screen.dart:76 (NowPlayingScreen)` | Copertina, controlli, coda, testi, crediti, curiosità, dispositivi, modalità auto; una radio e un episodio hanno il proprio contenuto e le proprie schede (fase 272, righe FE-332..FE-339) | fase 3 dda28df1 2026-10-14 | spinCover |
| FE-062 | Controlli e barra di avanzamento | `lib/ui/screens/now_playing/now_playing_controls.dart` | Play, avanti, indietro, casuale, ripeti, preferito, velocità; sull’episodio salti di 15 e 30 s al posto di casuale e ripeti, sulla radio «Riprova» al posto di play quando la connessione è persa; per i brani a sinistra del cuore c’è il «+»/spunta (FE-327), che radio ed episodi non hanno; «Playlist» e «Non mi piace» sono nei tre puntini; la copertina resta grande anche per i brani online e lo scorrimento di lato cambia brano (fase 270) | D-156 · fase 11 08e6cd03 2026-10-15 |  |
| FE-063 | Pannelli del player | `lib/ui/screens/now_playing/player_panels.dart`, `lib/ui/widgets/panel_shell.dart` (PanelPage) | Sotto il player si vede solo il bordo (sotto 560 dp niente bordo); tocco o trascinamento apre un foglio con le schede in basso, a destra del player sul computer. Brano: Testo, Curiosità, Crediti, Coda; episodio: Episodio, Capitoli (solo se ci sono), Altri episodi, Coda; radio: Appena passati, Radio salvate, Simili, Coda. Ogni scheda ha testata, azioni e stati propri; riga della coda = salto | fase 11 08e6cd03 2026-10-15 | creditsDetails, autoCuriosities |
| FE-064 | Crediti del brano | `lib/ui/screens/now_playing/credits_panel.dart` | Autori, produttori, ruoli e BPM da Deezer/MusicBrainz | 51 f59bb5ec 2026-10-26 | creditsDetails |
| FE-065 | Mini player | `lib/ui/widgets/mini_player.dart` | Barra in basso con brano corrente e controlli; sulla copertina di un brano il «+»/spunta in sola lettura (FE-327). Radio: brano in onda e stazione sotto, «+» al posto del cuore, niente «Dispositivi». Episodio: pausa e «Avanti 30», senza dispositivi e cuore | fase 3 dda28df1 2026-10-14 |  |
| FE-066 | Barra del player e pannello laterale (computer) | `lib/ui/shell/desktop_player_bar.dart` | Barra completa, su due righe sotto 840 px; pannello coda/testi/info scelto e ricordato. Radio con un brano in onda: «+» accanto al cuore. Episodio: salti di 15 e 30 s, niente casuale e ripeti, il pannello mostra la descrizione (senza i link scritti dal feed) | fase 11 56e47a4b 2026-10-15 | sidePanel |
| FE-330 | Anello del player «Filo e perla» | `lib/ui/widgets/ring_progress.dart (RingProgress, RingPainter)` | Anello sottile intorno alla copertina con la perla staccata alla punta (vuota in pausa); solo decorazione, per spostarsi c’è la barra (FE-062); durata ignota = solo la traccia, radio e Jam = arco pieno senza perla; stessa forma nel mini player, nella barra del computer e nella Jam | fase 270 cb6d9ce6 |  |
| FE-067 | Modalità in auto | `lib/ui/screens/car/car_mode_screen.dart:22 (CarModeScreen)` | Pulsanti da 96 dp, foglio playlist, schermo acceso opzionale | fase 25 9aac377c 2026-10-17 |  |
| FE-068 | Video karaoke a schermo intero | `lib/ui/screens/now_playing/karaoke_video_fullscreen.dart` | Video karaoke del brano, base audio del video | D-632 · 131 4949ba53 2026-11-19 |  |
| FE-069 | Copertina che ruota | `lib/ui/screens/settings/registry/entries_appearance.dart`, `lib/ui/screens/settings/appearance_tiles.dart` | Impostazioni > Aspetto, «Movimento»; spenta di default; la riga è spenta con «Spenta da Animazioni ridotte» quando le animazioni sono ridotte | D-11 · anello 5ef79b00 2026-10-22 | spinCover |
| FE-070 | Titoli che scorrono | `lib/ui/widgets/marquee_text.dart` | Testo lungo che scorre nelle righe | 109 1dd929a0 2026-11-10 |  |
| FE-071 | Titolo della finestra con il brano (computer) | `lib/services/platform/window_title.dart` | Barra del titolo mostra «artista - titolo» mentre suona | 158 975f2e3b 2026-11-25 |  |
| FE-304 | Barre di frequenza | `lib/ui/screens/now_playing/spectrum_bars.dart`, `lib/services/spectrum/spectrum_service.dart` | Raggi intorno alla copertina (anche nella Jam, per i brani in libreria), da un’analisi fatta al primo ascolto e salvata in `spectra/` (tetto 150 MiB); con «Barre di frequenza» accese le tacche ci sono da subito: spente con un’onda dal basso finché l’analisi è in corso, poi crescono senza scatti; spente e ferme per streaming, radio, Opus, WebM e analisi non riuscita; ferme con schermo spento o animazioni ridotte (allora «Analisi in corso» nella riga del formato; non nella Jam) (fase 270); interruttore «Barre di frequenza» in Aspetto, «Movimento», acceso di serie su computer e spento su Android, non sincronizzato (D-1549) | fase 249 · giro-natale | playerBars |

## Playlist

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-072 | Playlist | `lib/ui/screens/playlists/playlists_screen.dart (PlaylistsScreen)` | La stessa schermata da Libreria e Home: playlist normali e intelligenti, filtri «Tutte / Create da te / Intelligenti», ricerca, «Ordina per», «+»; crea, rinomina, elimina (con annulla) (fase 263) | fase 4 452a445a 2026-10-14 | listSorts |
| FE-073 | Dettaglio playlist | `lib/ui/screens/playlists/playlist_detail_screen.dart:46 (PlaylistDetailScreen)` | Ordina, modifica ordine, casuale proprio, copertina, esporta, condividi | D-749 · fase 4 452a445a 2026-10-14 | playlistSorts, playlistShuffles |
| FE-074 | Aggiungi brani alla playlist | `lib/ui/screens/playlists/add_tracks_screen.dart:21 (AddTracksScreen)` | Ricerca e selezione multipla | D-751 · 1851cf15 2026-10-14 |  |
| FE-075 | Foglio «Aggiungi alla playlist» | `lib/ui/screens/playlists/playlist_picker.dart` | Scelta multipla di playlist e creazione al volo | D-751, D-752, D-755 · 31 d91b3316 2026-10-22 |  |
| FE-076 | Esporta playlist (M3U, CSV, JSON) | `lib/ui/screens/playlists/export_dialog.dart` | Salva file con percorsi relativi opzionali. Unico punto con percorsi locali: i file di «Condividi» (FE-185) e i link non ne portano mai | fase 13 4f2a250b 2026-10-16 · 245 |  |
| FE-077 | Playlist intelligenti (regole) | `lib/ui/screens/smart/smart_playlist_editor.dart` | Filtri su artista, genere, anno, ascolti, cartella, dispositivo...; modelli; limite | fase 20 b91ccb88 2026-10-16 | smartMixOff |
| FE-078 | Playlist intelligente (pagina) | `lib/ui/screens/smart/smart_playlist_screen.dart:40 (SmartPlaylistScreen)` | Mostra i brani, rinnova, converti in playlist normale | fase 20 b91ccb88 2026-10-16 | smartMixOff |
| FE-288 | Anteprima della playlist intelligente | `lib/ui/screens/smart/smart_preview.dart` | Nell'editor, sezione «Anteprima» con i primi brani (stesso ordine e limite della playlist, al massimo 30); con «Almeno una» e almeno 2 schede, chip della scheda soddisfatta per brano; non per la regola «Avanzate» | D-1056 · 236 bdbd5870 2026-12-18 |  |
| FE-079 | Importa playlist da file (CSV, M3U, XSPF, Exportify) | `lib/ui/screens/import/import_flow.dart` | Intro, anteprima, piano, abbinamento con soglie, revisione; la pagina dell'importazione dice quanti brani sono pronti, da sistemare o in attesa della scelta. Un `.m3u`/`.m3u8` toccato fuori dall'app (o «Apri con») non passa da qui: apre la pagina del file con «Importa» (FE-185) | fase 12 9a001d32 2026-10-16 · 245 | importSureThreshold, importReviewThreshold, importDownloadToo.* |
| FE-080 | Piano e dettaglio dell'import | `lib/ui/screens/import/import_plan_screen.dart:18 (ImportPlanScreen)` | «Abbinamenti»: cosa verrà scaricato, i brani dubbi in cima (l’ordine della playlist non cambia), «Coincide» o cosa non torna; il pulsante parte una volta sola | fase 15 b142a91d 2026-10-16 |  |
| FE-081 | Revisione dell'import | `lib/ui/screens/import/import_review_screen.dart:26 (ImportReviewScreen)` | «Da sistemare»: una scheda per brano cercato su tutti i blocchi, candidati con la sola differenza utile, «Scarica», «Cerca a mano», «Salta», «Riprova tutti», esito in CSV | fase 12 9a001d32 2026-10-16 |  |
| FE-082 | Sincronizza Exportify | `lib/ui/screens/import/exportify_sync_screen.dart:42 (ExportifySyncScreen)` | Rilegge lo ZIP di Exportify e aggiorna le playlist importate (dalle Impostazioni > Backup, non più dalla Home): le nuove non sono scelte, «Seleziona tutte» e pulsante sempre visibile | 1764cd05 2026-10-23 | exportifyLastSyncAt |
| FE-083 | Promemoria Exportify | (tolto, fase 182: D-856, D-884) | Il promemoria e la carta nella Home sono stati tolti; resta la sincronizzazione manuale (FE-082) | 65d3ce57 2026-10-23 (tolto) | kRetiredSettingKeys |
| FE-084 | Soglie di abbinamento dell'import | `lib/ui/screens/settings/advanced_section.dart:9 (AdvancedSettingsTiles)` | Cursori «sicuro» e «da rivedere» con ripristino | fase 15 70e5a8e4 2026-10-16 | importSureThreshold, importReviewThreshold |
| FE-085 | Playlist online salvata (cuore) | `lib/ui/screens/online/online_playlist_screen.dart:42 (OnlinePlaylistScreen)` | Il cuore salva la pagina come playlist di libreria; il «+» sulla copertina salva invece i suoi brani (FE-328) | 112 25fad548 2026-11-10 | savedOnlinePlaylist.* |
| FE-086 | Dettaglio di un import | `lib/ui/screens/import/import_detail_screen.dart:28 (ImportDetailScreen)` | Una frase di stato, barra, «Sistema N», filtri di solo testo e una riga per brano con la sua fase; con la pagina aperta l’avviso di fine non compare | import 4ba5adb1 2026-10-21 |  |

## Ricerca

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-087 | Cerca (tab, build full) | `lib/ui/screens/search/search_screen.dart (SearchScreen)` (SearchPage) | Tre sezioni (Musica, Podcast, Radio), un campo per sezione; in Musica libreria e YouTube/YouTube Music, link incollati, ricerche recenti, artisti più ascoltati, Top 100 con scelta del paese, griglia dei generi. Senza YouTube (build lite) la scheda c’è con Podcast e Radio soltanto (fase 265) | D-399, D-430 · fase 11 d4ca85f0 2026-10-16 | recentSearches |
| FE-088 | Ricerche recenti | `lib/ui/screens/search/search_music_section.dart (_EmptyQuery)` | Solo in Cerca › Musica: una riga di chip con rimozione di una voce; nelle impostazioni sincronizzabili | fase 11 d4ca85f0 2026-10-16 | recentSearches |
| FE-284 | Cronologia della ricerca in Libreria | `lib/ui/screens/library/library_recent_searches.dart` | Elenco di ricerche recenti sotto il campo; si salva su Invio o al tocco di un risultato, separata da quella online | D-1048 · 236 bdbd5870 2026-12-18 | recentLibrarySearches |
| FE-287 | Playlist degli utenti YTM nella ricerca online | `lib/ui/screens/youtube/online_results_rows.dart (PlaylistsRow)` | Filtro e riga «Playlist» (solo flavor `full`); il tocco apre l'elenco via yt-dlp; filtro InnerTube provato dal vivo il 2026-12-18 | D-1055 · 238 d7dae507 2026-12-18 |  |
| FE-089 | Pagina di un genere della Libreria | `lib/ui/screens/search/genre_screen.dart (GenreScreen)` | Si apre da Libreria › Generi (e dai generi trovati nella ricerca della Libreria): solo i brani salvati; blocco degli stili con barrette, che filtrano i brani e si chiude (ricordato); con Casuale+ anche i suggeriti online. La classifica di un genere scelta in Cerca › Musica è un’altra pagina (`OnlinePlaylistScreen`) | fase 11 d4ca85f0 2026-10-16 | chartCountry |
| FE-331 | Tessere dei generi con un disegno | `lib/ui/widgets/genre_sign.dart`, `genre_sign_paths.dart` (GenreGrid) | Top 20 per genere, categorie dei Podcast e generi della Radio: tessera chiara con un segno a linea nel colore d’accento e il nome (i decenni sono il numero); un genere sconosciuto ha il segno neutro | fase 270 cb6d9ce6 |  |
| FE-090 | Incolla un link (Ctrl+L, computer) | `lib/ui/shell/shell_keys.dart:175` | Apre la ricerca con il link dagli appunti | D-718 · b82cec8f 2026-10-21 |  |
| FE-091 | Ricerca intelligente e cache delle ricerche | `lib/services/online/search/smart_search.dart` | Abbina query a brano/artista/album, con cache locale delle risposte | 32 bdff42cc 2026-10-22 |  |
| FE-276 | Risultati della libreria mentre si scrive | `lib/ui/screens/search/search_music_section.dart (_TypingResults)` | Risultati a ogni tasto (250 ms) con la riga «Cerca online: <testo>» in cima; la rete parte solo con Invio o con un tocco su quella riga | D-866, D-881 · 187 f9ef4cad 2026-12-05 | |
| FE-325 | Artisti più ascoltati e Top 100 (Cerca › Musica) | `lib/ui/screens/search/search_music_extras.dart (SearchTopArtists, SearchTop100)` | Una fila degli artisti più ascoltati negli ultimi 90 giorni (dati locali) e un riquadro «Top 100» del paese scelto | fase 265 d2f0f105 | chartCountry |

## Online, YouTube e streaming

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-092 | Risultati online | `lib/ui/screens/youtube/online_results.dart:57 (OnlineResults)` | Brani, album, artisti, playlist da YouTube Music/YouTube con filtro; i risultati già in Libreria restano, con la spunta (FE-327), e lo scaricamento della selezione li salta (fase 270) | D-61 · 32 684f6b46 2026-10-22 | ytNoticeSeen |
| FE-093 | Playlist da link (foglio) | `lib/ui/screens/youtube/playlist_source_sheet.dart` | Apre una playlist online incollata e propone di salvarla | D-510 · fase 22 0144bc9f 2026-10-17 |  |
| FE-094 | Pagina artista online | `lib/ui/screens/online/artist_page_screen.dart:44 (ArtistPageScreen)` | Canzoni, album, singoli, profili uniti, «Scarica tutto» nel menu della pagina; «+»/spunta sulle canzoni (FE-327) | 30 8fd92441 2026-10-22 |  |
| FE-095 | Tutte le canzoni dell'artista | `lib/ui/screens/online/artist_songs_screen.dart:16 (ArtistSongsScreen)` | Elenco completo dei brani di un artista online | 30 8fd92441 2026-10-22 |  |
| FE-096 | Discografia | `lib/ui/screens/online/discography_screen.dart:14 (DiscographyScreen)` | Album e singoli dell'artista | 30 8fd92441 2026-10-22 |  |
| FE-097 | Album online | `lib/ui/screens/online/online_album_screen.dart:41 (OnlineAlbumScreen)` | Brani con «+»/spunta; il «+» sulla copertina salva tutto l’album (FE-328); «Scarica album» è nei tre puntini | 30 8fd92441 2026-10-22 |  |
| FE-098 | Scegli il profilo artista | `lib/ui/screens/online/artist_picker_sheet.dart:110 (MergePickerSheet)` | Unisce o separa profili dello stesso artista | 30 8fd92441 2026-10-22 |  |
| FE-099 | Artisti uniti (impostazioni) | `lib/ui/screens/settings/merged_artists_screen.dart:19 (MergedArtistsScreen)` | Elenco delle unioni fatte, per separarle: avatar (o monogramma), numero di profili, data dell'unione, «Già seguito»; mai l'id grezzo (236) | fase 95 bdc60cb0 2026-11-06 |  |
| FE-100 | Paese delle classifiche | `lib/ui/screens/settings/chart_country_tile.dart` | Sceglie il paese per le classifiche (automatico o fisso); vale per Cerca › Musica (Top 20 e Top 100). Podcast e Radio hanno il proprio paese (FE-321, FE-142) | 124 3bbbb1fc 2026-11-16 | chartCountry |
| FE-101 | Link Spotify/Deezer e raccolte condivise | `lib/ui/shell/shared_collection_import.dart` | Un link a album/playlist apre una pagina ascoltabile subito (Riproduci, Casuale, «Salva» solo al tocco); offline o nella build lite elenco e «Copia link» | 112 25fad548 2026-11-10 |  |
| FE-102 | Brani da Shazam | `lib/ui/shell/shazam_share.dart` | «Condividi» da Shazam salva il brano nella playlist «Da Shazam» (senza interruttore di download, tolto in fase 182: D-867) | D-515 · 116 1fdfb083 2026-11-10 | shazamPlaylistUuid |
| FE-289 | Nota «Da Shazam» | `lib/ui/screens/playlists/playlist_detail_screen.dart` | Nell'intestazione della playlist «Da Shazam» una nota spiega come arrivano i brani (condivisione manuale; nessun collegamento automatico, D-515) | D-1057 · 237 663b9780 2026-12-18 |  |
| FE-103 | Avviso legale di YouTube | `lib/ui/screens/youtube/online_results.dart:374` | Nota mostrata la prima volta e icona di informazione | 32 684f6b46 2026-10-22 | ytNoticeSeen |
| FE-104 | Aggiornamento di yt-dlp (banner e pulsante) | `lib/ui/widgets/yt_dlp_update_button.dart` | Quando lo strumento è vecchio propone l'aggiornamento | fase 14 ab42017d 2026-10-16 |  |
| FE-105 | Catalogo e cache del catalogo | `lib/services/online/catalog/catalog_cache.dart` | Risposte di InnerTube tenute in cache | 30 e4981ec4 2026-10-22 |  |
| FE-106 | Dove tieni la musica (dispositivo o streaming) | `lib/ui/screens/settings/library_tiles.dart` (StorageModeTile) | Brani salvati in streaming oppure file sul dispositivo; streaming di default | D-575, D-665 · anello 5ef79b00 2026-10-22 | storageMode, storageModeD665 |
| FE-107 | Qualità di streaming | `lib/ui/screens/settings/quality_tiles.dart:18 (QualityTile)` | Bassa, media, alta | 126 76a16eef 2026-11-17 | streamQuality |
| FE-108 | Cache di streaming | `lib/ui/screens/settings/stream_cache_tile.dart` | Limite in MB nelle Impostazioni; «Svuota» è in Memoria > Cache > Brani in streaming, con conferma (il brano in corso e la coda restano); la cache del volume precedente viene tolta all'avvio | 45 1c5348a5 2026-10-25 | streamCacheMb, streamCacheVolume |
| FE-109 | Prepara i brani in streaming (pre-caricamento) | `lib/services/stream/stream_preparer.dart` | Porta in cache i brani in streaming prima o durante l'ascolto | D-63 · 45 1c5348a5 2026-10-25 | mobileData, mobileData.prefetch |
| FE-110 | Pre-caricamento su rete mobile | `lib/ui/screens/settings/mobile_data_tiles.dart` | Eccezione «Pre-carica» di «Usa i dati mobili», solo telefono (D-863, D-888) | anello 5ef79b00 2026-10-22 | mobileData, mobileData.prefetch |
| FE-111 | Brano sparito da YouTube e sostituzione | `lib/services/library/stream_availability.dart` | Cerca un sostituto di un salvato non più disponibile | 126 76a16eef 2026-11-17 |  |
| FE-112 | Nuove uscite degli artisti seguiti | `lib/ui/screens/releases/new_releases_screen.dart:26 (NewReleasesScreen)` | Album e singoli recenti con «Controlla ora» | 34 8a48ee1c 2026-10-22 |  |
| FE-113 | Artisti seguiti | `lib/ui/screens/releases/followed_artists_screen.dart:30 (FollowedArtistsScreen)` | Elenco, silenzia, smetti di seguire, con ricerca e «Ordina per» (nome, seguito da; i silenziati in fondo) | 34 8a48ee1c 2026-10-22 | listSorts |
| FE-114 | Segui artista (pulsante) | `lib/ui/screens/releases/follow_button.dart` | Cuore/segui su pagine artista e risultati | 34 8a48ee1c 2026-10-22 |  |
| FE-115 | Carta «artisti più ascoltati» | `lib/ui/screens/releases/top_artists_card.dart` | Propone di seguire gli artisti più ascoltati | 34 8a48ee1c 2026-10-22 | releasesTopArtists, releasesTopCardSeen |
| FE-116 | Controllo giornaliero delle uscite (job) | `lib/services/releases/release_check_controller.dart` | Ogni 24 h, non offline; con i dati mobili solo se lo consente «Usa i dati mobili» o «Nuove uscite»; notifica su Android e computer (187.2) | 34 7b201cb2 2026-10-22 | releasesLastRunAt, releasesRetryAt, releasesLastNotifiedAt, releasesNotify, mobileData, mobileData.releases |
| FE-117 | Impostazioni delle uscite | `lib/ui/screens/settings/release_settings_tiles.dart`, `lib/ui/screens/settings/mobile_data_tiles.dart` | Notifica (Android e computer, 187.2) e artisti più ascoltati in Impostazioni > Online e download > Altre opzioni; l’eccezione «Nuove uscite» dei dati mobili è in `mobile_data_tiles.dart`, sotto Rete e dispositivi > Altre opzioni | 34 8a48ee1c 2026-10-22 | releasesNotify, releasesTopArtists, mobileData.releases |
| FE-118 | Segui in automatico (servizio) | `lib/services/releases/auto_follow_service.dart` | Segue gli artisti più ascoltati se scelto | 34 f15a9f5f 2026-10-22 | releasesTopArtists |
| FE-296 | Pagina di una playlist condivisa | `lib/ui/screens/online/shared_playlist_view.dart` | Un link di lista si ascolta subito senza salvare: righe in streaming, Riproduci, Casuale, «Salva» (crea la playlist) solo al tocco, «+»/spunta sulle righe; una riga non trovata resta grigia con «Cerca» | fase 244 · giro-natale |  |
| FE-297 | Pagina di un brano condiviso | `lib/ui/screens/online/shared_track_screen.dart` (SharedTrackScreen) | Un link a un brano apre la sua pagina con «Riproduci» e «Salva» (mette il brano in Libreria, non nei Preferiti); incollarlo nella ricerca apre la stessa pagina | fase 244 · giro-natale |  |
| FE-298 | Link FK3 e pagina web | `lib/core/share/share_fragment.dart`, `docs/site/fragment.js` | I link portano id, durata, artista e titolo; sopra 2000 caratteri cadono prima titolo, artista, durata; FK1 e FK2 restano leggibili; le app vecchie non leggono FK3 | fase 244 · giro-natale |  |
| FE-299 | File `.m3u8` con metadati e «Importa» | `lib/services/share/share_m3u8.dart`, `lib/services/share/shared_m3u8_reader.dart`, `lib/ui/screens/online/shared_file_screen.dart` (SharedFileScreen) | Il file porta metadati e testi; aperto con un tocco mostra la pagina «File ricevuto», ascoltabile, con «Importa» | fase 245 · giro-natale |  |
| FE-302 | Copertina e dati di un brano in streaming sul dispositivo | `lib/services/online/catalog/cover_fetcher.dart` | Salvando un brano in streaming la miniatura resta sul disco: la copertina si vede dopo un riavvio anche senza rete | fase 246 · giro-natale |  |

## Download e offline

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-119 | Download in coda | `lib/services/online/ytdlp/download_queue.dart` | Coda con parallelismo, limite di banda, riprova, barra di avanzamento | fase 5 a300ef89 2026-10-14 | downloadParallel, downloadRateLimitKBps |
| FE-120 | Barra di download | `lib/ui/widgets/download_bar.dart` | Avanzamento nel menu e nelle pagine | 139 0fb0aa9a 2026-11-23 |  |
| FE-121 | Impostazioni download (qualità, parallelo, banda) | `lib/ui/screens/settings/download_settings_tiles.dart` | Una scelta sola «Qualità dei download»: Originale, M4A, MP3 alta, MP3 leggera, Risparmia spazio (si salvano le due chiavi di prima); 1-3 insieme e limite KB/s in Altre opzioni | fase 14 0080a3d7 2026-10-16 | downloadFormat, downloadParallel, downloadRateLimitKBps |
| FE-122 | Qualità dei download (unita in FE-121) | `lib/core/online/download_choice.dart` | Le vecchie coppie qualità/formato si leggono come la scelta più vicina; il file cambia solo se si sceglie di nuovo | 126 76a16eef 2026-11-17 | downloadQuality |
| FE-123 | Cartella dei download | `lib/ui/screens/settings/download_location_tile.dart` | Su Android scelta del volume; su PC cartella a scelta | 126 76a16eef 2026-11-17 | downloadLocation |
| FE-124 | Scarica album e piano di scarico | `lib/services/online/ytdlp/album_download_plan.dart` | «Scarica album» mancante da YouTube Music con conferma | 30 8fd92441 2026-10-22 |  |
| FE-125 | Offline automatico; «Offline» di playlist, playlist smart e album (unisce le ex FE-126: unita in FE-125) | `lib/ui/screens/settings/offline_tiles.dart:18 (OfflineTiles)`; `lib/ui/widgets/offline_choice.dart` | Tiene scaricate le liste scelte (Preferiti, Daylist, recenti) fino a un limite; per playlist e album «Per sempre» (download veri) o «Gestiti da soli» (area gestita) | D-790, D-862, D-913 · 175 80e68e4f 2026-12-02 | offlineAuto, offlineLists, offlineCapMb, offlineBatteryNoticeSeen, offlinePlaylists |
| FE-127 | Esecutore dell'offline (job) | `lib/providers/offline_providers.dart:268` | Riempie l'area offline con l'app aperta o in riproduzione, solo con «Offline automatico» | 175 80e68e4f 2026-12-02 | offlineAuto, offlineLists, offlineCapMb, offlinePlaylists |
| FE-128 | Sezione Offline nel foglio Attività | `lib/ui/screens/activity/offline_section.dart` | Avanzamento del riempimento (`OfflineSection`, montata da `activity_sheet.dart`) | 175 80e68e4f 2026-12-02 |  |
| FE-129 | Scrivi i tag dopo il download | `lib/ui/screens/settings/tag_write_tiles.dart` | Incorpora i dati nel file appena scaricato | fase 21 ac509568 2026-10-19 | writeTagsAfterDownload |

## Karaoke e testi

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-130 | Testi | `lib/ui/screens/lyrics/lyrics_panel.dart` | Testo sincronizzato o semplice, cerca, traduci, translitterazione | D-432 · fase 5 c999ae1a 2026-10-14 | autoLyrics, unsyncedLyrics (per brano nel DB `track_user_marks`; dalla 189.4 non più nelle preferenze) |
| FE-131 | Menu dei testi | `lib/ui/screens/lyrics/lyrics_menu.dart` | Modifica, elimina, sincronizza sì/no, traduci, traslitterazione | D-472 · fase 103 e358a1c8 2026-11-09 | unsyncedLyrics (per brano nel DB `track_user_marks`), romanization |
| FE-132 | Editor dei testi | `lib/ui/screens/lyrics/lyrics_editor.dart:48` | LyricsEditorScreen: scrivi o incolla, riconosce se è sincronizzato | D-475 · fase 103 e358a1c8 2026-11-09 | handWrittenLyrics (per brano nel DB `track_user_marks`; dalla 189.4 non più nelle preferenze) |
| FE-133 | Traslitterazione (editor e automatica) | `lib/ui/screens/lyrics/lyrics_romanization_editor.dart:20 (RomanizationEditorScreen)` | Pinyin, hangul e altri; modifiche a mano | D-456, D-475 · 106 f469c488 2026-11-09 | romanization, manualRomanization (per brano nel DB `track_user_marks`; dalla 189.4 non più nelle preferenze) |
| FE-134 | Traduzione dei testi | `lib/ui/screens/lyrics/lyrics_translate_flow.dart` | Scarica il modello (ML Kit) e traduce sul dispositivo | fase 22 f36e9e47 2026-10-19 |  |
| FE-135 | Modelli e dizionari | `lib/ui/screens/settings/models_screen.dart:22 (ModelsScreen)` | Scarica o elimina CC-CEDICT e il modello karaoke | D-476 · 144 a949a0cc 2026-11-24 |  |
| FE-136 | Cerca i testi in rete (catena) | `lib/services/online/catalog/lyrics_chain.dart` | LRCLIB, NetEase, lyrics.ovh in ordine, solo se «Testi automatici» | 52 f56f2c18 2026-10-26 | autoLyrics |
| FE-137 | Karaoke (voce tolta) | `lib/ui/widgets/karaoke_sheet.dart` | Livello della voce, attiva/disattiva; separazione sul dispositivo; le scadenze della cache (separazione e video) girano ogni 2 min solo se resta almeno un file da far scadere, si riarmano alla scrittura e si fermano a cache vuota (fase 247) | 128 4b1e9792 2026-11-17 | karaokeOn, karaokeLevel, showKaraoke |
| FE-138 | Mostra il karaoke | `lib/ui/screens/settings/registry/entries_playback.dart`, `lib/ui/screens/settings/playback_tiles.dart` | Interruttore (solo con il motore di separazione) | anello 5ef79b00 2026-10-22 | showKaraoke |
| FE-139 | Karaoke automatico e base | `lib/providers/karaoke_providers.dart:362` | Applica la base karaoke ai brani successivi | 127 64740b1b 2026-11-17 | karaokeOn |
| FE-140 | Video karaoke | `lib/ui/widgets/karaoke_video_view.dart` | Cerca e riproduce un video karaoke, anche nella Jam | D-632, D-647 · 131 4949ba53 2026-11-19 |  |
| FE-301 | Traduzione salvata | `lib/services/lyrics/translation_cache.dart` | La traduzione resta sul dispositivo (`translation_cache.json`, fuori dal backup) finché il testo non cambia; «Traduci di nuovo» la rifà (Android) | fase 246 · giro-natale |  |

## Radio e podcast

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-141 | Radio | `lib/ui/screens/radio/radio_screen.dart (RadioScreen)` | Libreria › Radio: solo le salvate, cerca tra loro, ordina (il mio ordine, nome, aggiunta), riordina, cuore sulla copertina e ⋮ a fine riga (FE-329), brano in onda, aggiungi per indirizzo. La scoperta (nome, «Vicino a me», le più ascoltate, generi) è in Cerca › Radio | D-370 · 33 054af9dd 2026-10-22, fase 267 | radioCountry, radioRegion, radioOnlyCountry, listSorts |
| FE-142 | Paese e regione della radio | `lib/ui/screens/radio/radio_region_sheet.dart` | Sceglie paese e regione per «Vicino a me»; si apre solo al tocco | 33 054af9dd 2026-10-22 | radioCountry, radioRegion |
| FE-143 | Aggiungi stazione a mano | `lib/ui/screens/radio/add_station_dialog.dart` | Indirizzo, prova, nome; anche da un link playlist | 33 054af9dd 2026-10-22 |  |
| FE-144 | Foglio e azioni della stazione | `lib/ui/screens/radio/radio_station_sheet.dart` | Salva col cuore, rinomina, rimuovi, vai al sito (solo indirizzi http e https; sul telefono si copia) | 33 054af9dd 2026-10-22 |  |
| FE-145 | Avviso dei dati della radio | `lib/services/radio/radio_prefs.dart` | Mostra una sola volta quanti dati consuma; ricorda l'ultimo aggiornamento | 33 054af9dd 2026-10-22 | radioDataNoticeSeen, radioRefreshedAt |
| FE-146 | Aggiornamento delle stazioni salvate | `lib/services/radio/saved_refresh.dart` | Riallinea le stazioni salvate con il catalogo | 33 054af9dd 2026-10-22 | radioRefreshedAt |
| FE-147 | Brano in onda e titolo ICY | `lib/ui/screens/now_playing/radio_player.dart`, `lib/ui/widgets/radio_now.dart`, `lib/services/radio/icy_title.dart`, `lib/ui/screens/radio/radio_saved_list.dart` | Titolo dichiarato dalla stazione, diviso in artista e titolo, anche nella riga di quella che suona in Libreria › Radio; cerca il brano. Solo su Android (su Linux e Windows il lettore non lo dà) | 33 efa24254 2026-10-22, fase 267 |  |
| FE-148 | Podcast | `lib/ui/screens/podcast/podcasts_screen.dart (PodcastsScreen)` | Libreria › Podcast: nuovi episodi, «Episodi che mi piacciono», «Preferiti» (FE-329, sopra i seguiti), podcast seguiti, aggiorna tutto, aggiungi per indirizzo. La scoperta (classifiche «Nel mondo» o di un paese, categorie) è in Cerca › Podcast | D-387, D-1122, D-1125 · fase 266 | podcastEpisodeOrder, podcastChartCountry, listSorts |
| FE-149 | Pagina del podcast | `lib/ui/screens/podcast/podcast_detail_screen.dart:44 (PodcastDetailScreen)` | Episodi con filtri, ordine, scarica, ascolta, segna ascoltato; il cuore del podcast è sulla copertina (FE-329) | D-403 · fase 23 85685080 2026-10-17 | podcastEpisodeOrder |
| FE-150 | Anteprima senza iscrizione | `lib/ui/screens/podcast/podcast_preview_screen.dart:70 (PodcastPreviewScreen)` | Ascolta in streaming senza seguire; cuore sulla copertina, con «Annulla» anche dopo aver lasciato la pagina | fase 102 09ae16e0 2026-11-09 |  |
| FE-151 | Segui un podcast | `lib/ui/screens/search/search_podcast_section.dart`, `lib/ui/screens/podcast/podcast_preview_screen.dart`, `lib/ui/screens/podcast/podcast_subscribe_sheet.dart` | Per nome o dalle classifiche in Cerca › Podcast; per indirizzo del feed dalla Libreria | fase 23 85685080 2026-10-17, fase 266 |  |
| FE-152 | Azioni sugli episodi e selezione | `lib/ui/screens/podcast/episode_actions.dart` | Coda, preferiti, segna ascoltato, elimina file; selezione multipla (il cuore mette l’episodio in «Episodi che mi piacciono», FE-324, non nei Preferiti) | 174 354d9ce6 2026-12-01 |  |
| FE-153 | Eliminazione automatica degli episodi | `lib/ui/screens/podcast/podcast_detail_screen.dart` | Per podcast, dopo un tempo scelto | fase 23 4b61ed42 2026-10-17 |  |
| FE-154 | Pulizia dei file orfani dei podcast (job) | `lib/providers/podcast_providers.dart:339` | All'avvio elimina file senza episodio | fase 23 4b61ed42 2026-10-17 |  |
| FE-155 | Aggiornamento dei feed | `lib/providers/podcast_ops.dart:68` | Solo manuale o all'apertura della pagina se i dati sono vecchi; il giro in background dei podcast è FE-277 | fase 23 2136f531 2026-10-17 |  |
| FE-156 | Podcast di YouTube Music | `lib/services/podcast/ytm_podcast_sync.dart` | Sincronizza gli show seguiti su YouTube Music con un feed | fase 96 190ad186 2026-11-06 |  |
| FE-277 | Podcast in background (job) | `lib/services/podcast/podcast_background.dart:17 (PodcastBackgroundController)` | Giro ogni ora che salta i podcast controllati da meno di 24 ore; sui dati mobili solo con «Usa i dati mobili»; dopo un giro con errori aspetta 24 ore | D-920 · 187 f9ef4cad 2026-12-05 | podcastsBackground, mobileData |
| FE-321 | Classifiche e categorie dei podcast (Cerca › Podcast) | `lib/ui/screens/search/search_podcast_section.dart (SearchPodcastSection)`, `lib/ui/screens/podcast/podcast_chart_grid.dart`, `lib/ui/screens/podcast/podcast_category_screen.dart (PodcastCategoryScreen)` | «Nel mondo» (raccolta da 10 paesi con copia su disco) o la classifica di un paese, 10 voci per volta fino a 100; categorie con la loro pagina; niente richieste a sezione nascosta | D-1122 · fase 266 126d2613 | podcastChartCountry |
| FE-322 | Scoperta delle radio (Cerca › Radio) | `lib/ui/screens/search/search_radio_section.dart (SearchRadioSection)` | Ricerca per nome, «Vicino a me», «Le più ascoltate», generi, con una sola richiesta per paese; riga «Sei offline» su Android | D-370 · fase 267 005f661b | radioCountry, radioRegion, radioOnlyCountry |
| FE-323 | Pagina di un genere radio | `lib/ui/screens/radio/radio_genre_screen.dart (RadioGenreScreen)` | Le stazioni del genere, altre scorrendo o con «Carica altre», ricerca nel genere, salva col cuore | fase 267 005f661b | radioOnlyCountry |
| FE-324 | Episodi che mi piacciono | `lib/ui/screens/podcast/liked_episodes_screen.dart (LikedEpisodesScreen)` | Gli episodi col cuore, anche di podcast non più seguiti, con ricerca e «Ordina per»; «Unisci» di un backup li ritrova | fase 266 126d2613 | listSorts |
| FE-329 | Cuore di radio e podcast | `lib/ui/screens/radio/radio_station_row.dart`, `podcast_detail_screen.dart`, `podcast_preview_screen.dart` | La stella delle radio è un cuore (stessi dati: le radio salvate). Il podcast ha un cuore separato da «Segui»; i preferiti stanno in Libreria › Podcast, entrano nel backup e in «Unisci», non nella sincronizzazione fra dispositivi | fase 270 cb6d9ce6 |  |
| FE-332 | Player della radio | `lib/ui/screens/now_playing/radio_player.dart` | Disco con logo (senza logo il nome intero) e anello fermo, stazione con qualità, sito e cuore, riquadro «In onda ora» con cerca e «+» | fase 272 |  |
| FE-333 | «+» sul brano in onda | `lib/ui/widgets/radio_song.dart`, `lib/providers/radio_song_providers.dart` | Salva il brano con «Annulla»; se il titolo è dubbio o il risultato incerto fa scegliere fra al massimo tre. Una ricerca per tocco, mai da solo; assente nella `lite` | fase 272 |  |
| FE-334 | Appena passati | `lib/services/radio/radio_aired.dart`, `lib/ui/screens/now_playing/radio_panels.dart` | I brani andati in onda mentre ascoltavi, di tutte le stazioni, per 7 giorni, solo su questo dispositivo; cerca, «+», «Svuota». Con la cronologia spenta non si salva nulla | fase 272 | recordHistory |
| FE-335 | Radio salvate e simili nel player | `lib/ui/screens/now_playing/radio_panels.dart` | Cambi stazione senza uscire; «Simili» (stesso genere e paese) chiede al catalogo solo quando si apre | fase 272 |  |
| FE-336 | Riconnessione della radio | `lib/services/audio/radio_session.dart`, `radio_interruptions.dart` | «Mi collego», «Connessione persa» con i secondi veri e «Riprova»; 3 tentativi (2, 5, 15 s), poi il player si chiude con l’avviso; la pausa ferma i tentativi | fase 272 |  |
| FE-337 | Player dell’episodio | `lib/ui/screens/now_playing/episode_player.dart`, `lib/services/audio/episode_skips.dart` | Salti di 15 s indietro e 30 avanti (anche notifica e Maiusc+frecce), velocità in vista, titolo su tre righe; menu ⋮ con le azioni dell’episodio | fase 272 | playbackSpeed |
| FE-338 | Capitoli | `lib/services/podcast/episode_details_loader.dart`, `lib/data/podcast/episode_info_store.dart` | Dal feed (`psc:chapters`) o dal file `podcast:chapters`, chiesto alla prima apertura; capitolo in corso, tacche sulla barra, scheda «Capitoli» | fase 272 |  |
| FE-339 | Descrizione e altri episodi | `lib/ui/screens/now_playing/episode_panels.dart` | Descrizione come testo con link e orari toccabili (l’orario salta lì, con «Annulla»); «Altri episodi»: il prossimo, poi i più vecchi, poi gli altri più nuovi | fase 272 |  |

## Home, Mix e Daylist

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-157 | Home | `lib/ui/screens/home/home_screen.dart:39 (HomeScreen)` | Saluto, riprendi, aggiunti di recente, riscopri, anni fa, Radio, Nuove uscite. «Playlist» e «Radio» aprono le stesse schermate della Libreria (senza radio salvate, «Radio» apre Cerca › Radio) | fase 11 804ab3af 2026-10-15 |  |
| FE-158 | Riprendi a ruota | `lib/ui/screens/home/resume_rows.dart`, `lib/ui/screens/home/resume_wheel.dart`, `lib/ui/widgets/broken_ring_painter.dart` | Ruota di tessere rotonde, ognuna con l'anello spezzato (l'apertura segue la tessera lungo la ruota; si riempie solo al centro): il centro mostra l'elemento (gira con `spinCover` se la coda è in riproduzione), titolo grande sotto, ‹ › e tasti freccia, trascinamento orizzontale con inerzia, tocco su un lato lo porta al centro (il secondo tocco lo apre); azioni di scorrimento per il lettore di schermo; su desktop l'elenco completo accanto o sotto la ruota. Elementi, ordine ed etichette come prima (D-1078, 234). Fase 247 (D-1163, D-1165): l'anello mostra il punto raggiunto di ogni tipo, brano e podcast con la posizione salvata, album e playlist con il brano raggiunto (da `LastPlay`) sul totale, coda e daylist `(indice+1)/lunghezza`; la tessera centrale che suona è viva: `(indice+1+pos/durata)/lunghezza`, partendo dalla base, quantizzata all'1 %, senza timer propri; la radio non ha anello pieno | anello ba68cd70 2026-10-22 |  |
| FE-290 | Rotazione di Riprendi | `lib/ui/screens/home/resume_wheel.dart` | La ruota gira col dito o a tocchi laterali con inerzia (fino a 3 voci), con frecce da tastiera e azioni di scorrimento per TalkBack; solo trascinamenti orizzontali, la Home scorre ancora in verticale; la posizione resta se cambia il numero di voci | D-1078 · 234 67eff6be 2026-12-18 |  |
| FE-159 | Blocchi della Home | `lib/ui/screens/home/home_blocks.dart` | Aggiunti di recente, Casuale su tutto, Preferiti, Playlist, Radio, Nuove uscite | anello ba68cd70 2026-10-22 |  |
| FE-160 | Highlights (righe basse della Home) | `lib/ui/screens/home/home_bottom_rows.dart`, `lib/ui/screens/home/highlights_month.dart`, `lib/ui/screens/home/highlights_top.dart` | Mese in primo piano (nome del mese accanto al titolo) con numero grande, barre per giorno, giorno più lungo e scarto dal mese prima; «I più ascoltati» del mese in corso (prime 3 righe; il tocco suona fino a 10 brani della classifica), non più di sempre; il primo artista del mese con la foto; classifiche e righe con gli stessi componenti di Statistiche; sotto 10 ascolti nel mese questi tre blocchi spariscono; riscopri e anni fa (233, D-1080). Non contano i brani esclusi dalle statistiche | anello ba68cd70 2026-10-22 |  |
| FE-161 | Daylist | `lib/ui/screens/daylist/daylist_screen.dart:61 (DaylistScreen)` | Mix che cambia con la fascia oraria; generi e filtri della fascia (ritmo, intensità, epoca, voce, lingua) scritti sotto il titolo; brani estratti a caso fra gli adatti, con le ultime 5 daylist per ultime (282); l’elenco dei brani adatti con i loro dati si apre dal numero nell’editor della fascia; dal menu ⋮ si rigenera o si salva come playlist (FE-282). Pagina come le altre raccolte (fase 277): testata con durata totale, righe comuni con selezione, stati distinti per caricamento, errore, fascia spenta e pochi brani | D-433 · 104 d133f496 2026-11-09 | daylistSlots |
| FE-162 | Carta della Daylist | `lib/ui/screens/daylist/daylist_card.dart` | Anteprima nella Home e nelle liste di ripresa; numero di brani e ora del cambio (la prossima fascia accesa) su due righe | D-433 · 104 d133f496 2026-11-09 |  |
| FE-163 | Impostazioni Daylist (fasce, preferisci/evita) | `lib/ui/screens/settings/daylist_settings.dart` | Pagina «Daylist» delle Impostazioni: le fasce; ripristino in Altre opzioni | D-433 · 104 d133f496 2026-11-09 | daylistSlots |
| FE-165 | Mix del genere (pagina di un genere, solo con Casuale+ acceso) | `lib/ui/screens/search/genre_screen.dart` | Coda di brani del genere, con motivi per cui non parte (Jam, offline, a consumo) | fase 80 dbaed63b 2026-11-04 |  |
| FE-282 | «Salva come playlist» della Daylist | `lib/providers/daylist_save_provider.dart` | Dal menu ⋮ crea una playlist fissa con i brani di adesso: propri per id, suggeriti come righe ombra, senza i bloccati; nome = fascia e data; i brani eliminati nel frattempo si saltano | D-1054 · 231 ac7f6baa 2026-12-17 |  |
| FE-303 | Anello vivo di «Riprendi» | `lib/ui/screens/home/resume_ring_progress.dart`, `lib/providers/resume_providers.dart` | La tessera in riproduzione avanza col brano; coda e Daylist = brano su totale, album e playlist = ultimo brano raggiunto, brani lunghi ed episodi = posizione | fase 247 · giro-natale |  |

## Statistiche e memoria

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-166 | Statistiche | `lib/ui/screens/stats/stats_screen.dart:29 (StatsScreen)` (StatsExcludedScreen, StatsFullListScreen) | Pagina «Il podio», mese o anno: primo artista con foto, tempo e confronto, barre con tabella, fatti, ascolti per ora, classifiche di brani, artisti e album con «Mostra tutti», righe e riquadri toccabili; sotto 10 ascolti solo tempo, barre e brani; si apre da Memoria > Strumenti e da Highlights; «Esclusi dalle statistiche (N)» (FE-283) | fase 20 0dd62e01 2026-10-16 | recordHistory |
| FE-167 | Memoria (da Impostazioni) | `lib/ui/screens/memory/memory_screen.dart:39 (MemoryScreen)` | Si apre da una scheda dell’indice delle Impostazioni (non più scheda in basso). Anello di spazio, per cartella (icona «Apri» sotto la dimensione) e per formato (un tocco apre l'elenco dei brani di quel formato, FE-285), più pesanti, cache («Svuota» sotto la dimensione per Cache generale, Copertine, Brani in streaming), Strumenti (Statistiche, un solo «Controllo libreria»), dati app | D-441 · memoria 3645d5eb 2026-10-22 |  |
| FE-168 | Dati dell'app e cache | `lib/ui/screens/memory/memory_app_data.dart` | Database, cache (Cache generale: ricerca, catalogo, Jam e immagini; Copertine; Brani in streaming), ciascuna con «Svuota» (disattivato a 0 byte) e conferma che dice la conseguenza; backup dei tag | memoria 3645d5eb 2026-10-22 |  |
| FE-169 | Registro delle attività (foglio) | `lib/ui/widgets/activity_button.dart` | Pulsante con i lavori in corso e i comandi delle importazioni («Ferma tutto», «Annulla tutto») | fase 11 41e074cb 2026-10-16 |  |
| FE-170 | Registro (schermata) | `lib/ui/screens/activity/activity_log_screen.dart (ActivityLogScreen)` | Si apre da Impostazioni > Registro o dal foglio delle attività. Ciò che l’app ha fatto negli ultimi 30 giorni: in cima «Da guardare» (ultimi 7 giorni), poi i giorni; aree Tutto, Brani, Online, Sistema; esito in parole e forma (fase 269) | import 4ba5adb1 2026-10-21 |  |
| FE-171 | Giro di arricchimento e proposte | `lib/ui/screens/activity/enrich_round_screen.dart:44 (EnrichRoundScreen)` | Le proposte di riconoscimento stanno nel riquadro «Da confermare» del Registro (ProposalsScreen); il giro di arricchimento è il dettaglio di una riga, con «Vedi i brani» che apre EnrichRoundScreen. Su Android, con l’app non visibile e nessuna musica in riproduzione il giro si ferma e riparte da solo (app visibile o musica ripresa; la pausa a mano resta a mano); il controllo si rifà solo quando la condizione cambia (fase 247, D-1157, D-1164) | 69e 820016bd 2026-11-02 |  |
| FE-326 | Dettaglio di una voce del Registro e «Riprova» | `lib/ui/screens/activity/log_detail.dart (LogDetail)`, `lib/ui/screens/activity/log_job_detail.dart` (LogDetailPage) | Causa e «Come risolvere»; «Riprova» di un download fallito; dettaglio di Secondo parere e del giro di arricchimento | fase 269 683df67f |  |
| FE-283 | Esclusi dalle statistiche | `lib/ui/screens/stats/stats_excluded_section.dart` | Voce «Escludi dalle statistiche» nel menu del brano e schermata degli esclusi con «Riammetti»; gli ascolti restano registrati; l'esclusione ha una data e vince la modifica più recente fra dispositivi (colonne `tracks.exclude_from_stats` e `exclude_from_stats_at`, schema 30) | D-1047, D-1077 · 232 5ec030f8 2026-12-18 |  |
| FE-285 | Brani per formato | `lib/ui/screens/memory/format_tracks_screen.dart` (FormatTracksScreen) | Un tocco su un formato in Memoria apre l'elenco dei suoi brani, con ricerca e selezione | D-1052 · 235 7e03e0ff 2026-12-18 |  |
| FE-317 | Colonna delle dimensioni in Memoria | `lib/ui/screens/memory/memory_widgets.dart` (WeightRow) | Dimensioni allineate a destra in ogni riga, con «Svuota» o «Apri» sotto; con poco spazio la colonna scende sotto il titolo | fase 254 · giro-natale |  |
| FE-318 | Foto degli artisti | `lib/services/covers/artist_photo_service.dart` | In Statistiche e Highlights: foto scelta a mano, poi quella di YouTube Music scaricata una volta (`artist_photos.json` ricorda «nessuna foto» e la pausa dopo 429), poi copertina o iniziali | fase 255 · giro-natale |  |

## Condivisione in rete locale e «Continua qui»

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-175 | Abbinamento con PIN e impronta | `lib/ui/screens/share/pairing_dialogs.dart` | Conferma reciproca con PIN o QR; dispositivi fidati | fase 24 1b174a07 2026-10-19 | trustedDevices, deviceId, deviceName |
| FE-176 | Scansione del QR | `lib/ui/screens/share/qr_scan_screen.dart:66` | Fotocamera per un codice di condivisione (QrScanScreen) | fase 24 ffa880b5 2026-10-19 |  |
| FE-177 | Offerta in arrivo | `lib/ui/screens/share/incoming_offer_dialog.dart` | Accetta o rifiuta da notifica o dialogo; stato dei trasferimenti, la scheda segue l'avanzamento del file | share 756c29a0 2026-10-15 |  |
| FE-178 | Ricevi dalla rete locale (servizio) | `lib/providers/share_hub.dart` | Avvio automatico del server LAN e dell'annuncio se acceso; Android ha un servizio in primo piano | fase 6 90fa604c 2026-10-14 | receiveFromLan |
| FE-179 | Dispositivi fidati (impostazioni) | `lib/ui/screens/settings/trusted_devices_tiles.dart` | Elenco, impronta propria, sincronizza ora; omonimi con impronta breve e data di abbinamento, «Rimuovi i vecchi» | fase 24 b42ac3e8 2026-10-17 | trustedDevices |
| FE-180 | Sincronizza le impostazioni fra dispositivi | `lib/ui/screens/share/sync_flow.dart` | Anteprima delle differenze e applicazione di impostazioni, playlist, tabelle. Per le versioni fino alla 1.9.2 le liste delle vecchie etichette partono vuote; viaggiano anche gli ordinamenti per schermata; gli ascolti tolti dalla cronologia non tornano | 146 23c7b8da 2026-11-24 |  |
| FE-181 | Nome del dispositivo | `lib/ui/screens/settings/network_tiles.dart` | Nome visibile agli altri | anello 5ef79b00 2026-10-22 | deviceName, deviceId |
| FE-182 | Continua qui (da un altro dispositivo) | `lib/ui/screens/devices/continue_ui.dart` | «Continua là» e «Continua qui» sulla scheda del dispositivo: porta coda e posizione | D-774 · 171 a070d03f 2026-12-01 | suggestContinueHere |
| FE-183 | Foglio dei dispositivi (unisce le ex FE-172, FE-173, FE-174: unite in FE-183) | `lib/ui/screens/devices/devices_sheet.dart`; `lib/ui/screens/share/share_screen.dart:16 (ShareScreen)`, `lib/ui/screens/share/track_picker_screen.dart:17 (TrackPickerScreen)` | Unico punto per ciò che si fa con un altro dispositivo, una scheda per dispositivo con stato e azioni (spenti in fondo): invia (con scelta dei brani se non ne hai già), Continua qui, Jam, sincronizza, trasloco; «Collega a mano» (indirizzo, PIN, QR, «Ricevi dalla rete locale») | D-774, D-864 · fase 11 eff04458 2026-10-15 | receiveFromLan, deviceName |
| FE-184 | Suggerimento «continua qui» | `lib/ui/screens/devices/continue_ui.dart:233` | Banner quando un altro dispositivo sta suonando | D-774 · 171 a070d03f 2026-12-01 | suggestContinueHere |
| FE-185 | Condividi (foglio di sistema e carta) | `lib/ui/widgets/share_collection.dart` | Condivide link (FK3 con titolo, artista e durata), carta immagine e raccolte con il foglio di sistema; la pagina web legge FK1, FK2 e FK3. Oltre 50 brani o 2000 caratteri esce un `.m3u8` con `#FK-META` (metadati e testi di ogni brano); un `.m3u8` ricevuto si apre con un tocco (Android) o «Apri con» (computer) in una pagina con «Importa». Tre vie per mandare una playlist: link FK3 (pagina web e app), file `.m3u8` arricchito, esportazione di Impostazioni (FE-076, unica con percorsi locali) | D-670 · 149 cfd72125 2026-11-25 |  |
| FE-186 | Condivisione esterna in ingresso (link/testo) | `lib/services/share/external_share.dart` | Un link ricevuto da un'altra app apre la pagina della raccolta o del brano (anche `music.youtube.com/watch`) | 145 7760021d 2026-11-24 |  |
| FE-300 | Crediti e testi nella sincronizzazione | `lib/data/sync/tables_sync.dart`, `lib/data/sync/track_meta.dart` | La sincronizzazione fra dispositivi porta anche crediti e dettagli, e i testi dei brani in streaming salvati; non sovrascrive ciò che c’è | fase 246 · giro-natale |  |
| FE-319 | Annuncio in rete locale in background | `lib/services/share/discovery.dart` | Con l’app in secondo piano l’annuncio passa da 2 s a 30 s; un’app vecchia può non vedere per un po’ il dispositivo | fase 247 · giro-natale | receiveFromLan |

## Jam

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-187 | Jam (sessione di ascolto condiviso) | `lib/ui/screens/jam/jam_screen.dart:18 (JamScreen)` | Ospite e partecipanti, coda, uscite, informazioni sul brano | D-71 · jam 4249f250 2026-10-15 |  |
| FE-188 | Unirsi con codice, QR o vicini | `lib/ui/screens/jam/jam_remote_sheets.dart` (JamJoinSheet), `lib/ui/screens/devices/devices_sheet.dart` | Codice a scadenza, scansione, vicini via Bluetooth | D-230 · fase 63 d7a528a3 2026-10-28 | jamNearbyScan, jamBlePermAsked |
| FE-189 | Jam a distanza (broker) | `lib/ui/screens/settings/jam_remote_settings.dart` | Broker MQTT scelti, amici accettati in automatico | D-251 · 69 6974628c 2026-10-29 | jamBrokers, jamAutoAcceptFriends |
| FE-190 | Blocco e sospensione degli ospiti | `lib/ui/screens/settings/jam_gate_tiles.dart` | Elenco bloccati e sospesi, sblocca | 69 6974628c 2026-10-29 | jamBlocked, jamSuspended, jamFriends, jamAnnounceKey |
| FE-191 | Coda della Jam e richieste | `lib/ui/screens/jam/jam_queue_sheet.dart` | Chi ha aggiunto cosa, suggerimenti, rimozione | fase 63 d7a528a3 2026-10-28 |  |
| FE-192 | Uscite e latenza della Jam (unisce le ex FE-195, FE-196: unite in FE-192) | `lib/ui/screens/jam/jam_outputs_sheet.dart`; `lib/ui/screens/jam/speaker_sheets.dart` | Scegli l'uscita, il volume e il «Ritardo audio» (-500..1000 ms); sezione «Jam sulla cassa» (Android): quali uscite sono casse, avvisi di permesso e risposte ricordate | fase 11 0fa4b57b 2026-10-16 | jamLatencyMs, speakerJam.enabled, speakerJam.permissionAsked, speakerJam.answers |
| FE-193 | Annuncio Bluetooth LE della Jam | `lib/ui/screens/jam/ble_permission.dart` | Permessi e segnale «c'è una Jam qui» (Android) | D-254 · 72 86d06221 2026-11-03 | jamBlePermAsked, jamNearbyScan |
| FE-194 | Coda messa da parte durante una Jam | `lib/providers/jam_local_queue.dart` | La coda di prima torna alla fine della Jam; quella dell'host riparte, in pausa, dal primo suo brano non ancora suonato nella Jam (quello a metà riprende dal punto raggiunto) | D-342, D-1079 · fase 2 766b3748 2026-10-14 | jamAside |
| FE-197 | Video karaoke nella Jam | `lib/services/karaoke_video/karaoke_video_gate.dart` | Il video del karaoke segue la Jam | 131 4949ba53 2026-11-19 |  |
| FE-198 | Informazioni sul brano della Jam | `lib/ui/screens/jam/jam_track_info_screen.dart:15 (JamTrackInfoScreen)` | Crediti e curiosità del brano in corso per gli ospiti | fase 47 9250c776 2026-10-25 |  |
| FE-305 | Player della Jam | `lib/ui/screens/jam/jam_player.dart`, `lib/ui/screens/jam/jam_np_source.dart` | La Jam usa lo stesso player: copertina, barra, pannelli con testo sincronizzato e crediti, «Invita» per l’host, azioni negli stati vuoti | fase 250 · giro-natale |  |
| FE-306 | Casuale e ripeti nella Jam | `lib/ui/screens/jam/jam_np_source.dart` | Casuale rimescola il seguito, ripeti off/tutta/uno per tutti; in «Insieme» casuale spento e ripeti solo «uno»; spariscono se l’host è di una versione vecchia | fase 251 · giro-natale |  |
| FE-307 | Cuore nella Jam | `lib/ui/screens/jam/jam_heart.dart` | Attivo sui propri brani e su quelli di YouTube (che si salvano in streaming); spento con «file di» sugli altri | fase 251 · giro-natale |  |
| FE-308 | Ascolti della Jam in cronologia | `lib/services/jam/jam_listen_recorder.dart` | Il telefono che suona conta l’ascolto (metà brano o 30 s) con la cronologia accesa | fase 251 · giro-natale | recordHistory |
| FE-309 | Equalizzatore e timer nella Jam | `lib/providers/jam_sound.dart`, `lib/ui/screens/jam/jam_header.dart` | Equalizzatore nel menu ⋮ solo se il proprio telefono è uscita; il timer di spegnimento ferma solo il proprio telefono | fase 251 · giro-natale |  |
| FE-310 | Richieste d’ingresso | `lib/ui/screens/jam/jam_requests_sheet.dart`, `lib/providers/jam_request_list.dart` | Elenco fino a 8 richieste (amici prima), accetta o rifiuta; chiudere il foglio non risponde; si riapre da contatore, menu e avviso; notifica Android e avviso sul computer; testi diversi per «avviare» ed «entrare» | fase 252 · giro-natale |  |

## Sync, backup e trasloco

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-199 | Backup e ripristino | `lib/ui/screens/settings/backup_section.dart` | Crea file di backup, ripristina o unisci, esporta le playlist; messaggi «aggiorna l'app» e «non è un backup»; copia di prima del ripristino in Memoria (193). I backup vecchi con etichette si aprono, le etichette si ignorano (schema 32) | fase 13 176cf69f 2026-10-19 | backupLastAt |
| FE-200 | Ripristino (conferma e rapporto di unione) | `lib/ui/screens/settings/restore_dialog.dart` | Informazioni, unione o sostituzione, copia l'elenco dei brani non trovati | D-545 · fase 13 176cf69f 2026-10-19 |  |
| FE-201 | Backup automatico | `lib/ui/screens/settings/auto_backup_tile.dart` | Settimanale, acceso di serie solo su un'installazione nuova; su Android in Documenti/FreeKmusic (fissa), su desktop `<Documenti>/FreeKmusic/Backup` (cambiabile); mai all'onboarding; primo elemento della pagina Backup, nel gruppo «Salva e ripristina»; senza cartella dice «Scegli dove salvarlo» (186.4) | 126 76a16eef 2026-11-17 |  |
| FE-202 | Controllo del backup settimanale (job) | `lib/providers/startup_providers.dart:105` | All'avvio e a ogni ripresa, senza lavoro in background | 535a8d38 2026-10-20 | autoBackup, backupFolder, backupLastAt |
| FE-203 | Trasloco da un altro dispositivo | `lib/ui/screens/move/move_screens.dart:166 (MoveRolesScreen)` | Sposta libreria e file fra due dispositivi | D-799 · 179 02f34e75 2026-12-03 | moveOfferSeen |
| FE-204 | Trasloco: invio e ricezione | `lib/ui/screens/move/move_screens.dart:185 (MoveSendScreen)` | Invia (MoveSendScreen) o ricevi (MoveReceiveScreen) con avanzamento, riepilogo, ripresa | D-801 · 179 02f34e75 2026-12-03 |  |
| FE-205 | Offerta di trasloco al primo avvio | `lib/ui/screens/move/move_screens.dart:129 (MoveOfferScreen)` | «Vieni da un altro dispositivo?» una volta | D-799 · 179 02f34e75 2026-12-03 | moveOfferSeen |

## Taglio inizio e fine

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-291 | Riproduzione col taglio e «Ascolta intero» | `lib/services/audio/trim_fade.dart:13 (TrimFade)` | Suona solo la parte fra inizio e fine (anche in streaming, nel passaggio senza pause e nella dissolvenza incrociata), con dissolvenza di 0,5 s ai punti; durata tagliata in liste, barra e notifica; «Ascolta intero» suona il file completo una sola volta | D-1062 · 240 #377 2026-12-18 |  |
| FE-292 | Campi Inizio e Fine in «Modifica brano» | `lib/ui/screens/track_edit_dialog.dart` | Due campi m:ss (decimi facoltativi, vuoto = nessun punto) con limiti (almeno 5 s di parte suonata) e tasto che apre l'editor; il file e i suoi tag non cambiano | D-1062 · 240 #377 2026-12-18 |  |
| FE-293 | Editor «Taglia inizio/fine» | `lib/ui/widgets/trim_sheet.dart:23 (showTrimSheet)` | Foglio con barra e due maniglie (tastiera e TalkBack ±1 s), «Ascolta dall'inizio» e «Ascolta la fine» di 5 s su un lettore separato, «Ripristina intero»; sta sopra la barra di navigazione di sistema | D-1062 · 241 #380 2026-12-18 |  |
| FE-294 | Taglio in blocco | `lib/ui/widgets/bulk_trim_dialog.dart:8 (showBulkTrimDialog)` | Selezione multipla: «Salta inizio/fine…» (primi N s e ultimi M s) e «Togli taglio»; i brani che resterebbero sotto i 5 s e gli episodi si saltano e il messaggio finale conta tagliati e saltati | D-1062 · 241 #380 2026-12-18 |  |
| FE-295 | Taglio in backup, sincronizzazione e Jam | `lib/data/backup/track_trim_data.dart:7 (TrackTrimData)` | Il taglio viaggia nel backup (schema 31), nella sync fra dispositivi (vince il più recente; non per i brani in streaming) e nella Jam (campi opzionali; i tagli degli ospiti remoti si scartano) | D-1062 · 242 #379 2026-12-18 |  |

## Tag e pulizia

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-206 | Tag dell'utente | (tolta, fase 260: F-1871) | Le Etichette sono state tolte con le loro tabelle (schema 32) | fase 20 1d5391a4 2026-10-16 (tolta) |  |
| FE-207 | Brani di un tag | (tolta, fase 260: F-1871) | Le Etichette sono state tolte con le loro tabelle (schema 32) | fase 20 1d5391a4 2026-10-16 (tolta) |  |
| FE-208 | Assegna tag (foglio) | (tolta, fase 260: F-1871) | Le Etichette sono state tolte con le loro tabelle (schema 32) | fase 20 1d5391a4 2026-10-16 (tolta) |  |
| FE-209 | Modifica i dati del brano | `lib/ui/screens/track_edit_dialog.dart` | Titolo, artista, album, genere, anno, copertina; scrive nel file se scelto | fase 4 452a445a 2026-10-14 | writeTagsToFiles, tagsAlsoInFile |
| FE-210 | Scrivi i tag nei file | `lib/ui/screens/settings/tag_write_tiles.dart` | Interruttore e copia di sicurezza prima di scrivere | fase 21 ac509568 2026-10-19 | writeTagsToFiles, tagsAlsoInFile |
| FE-211 | Copie dei tag | `lib/ui/screens/cleanup/tag_backups_screen.dart:24 (TagBackupsScreen)` | «Copie dei file»: quante e quanto pesano, i limiti del dispositivo, ripristino ed eliminazione | fase 21 ac509568 2026-10-19 |  |
| FE-212 | Anteprima di arricchimento | `lib/ui/screens/enrich_preview_dialog.dart` | Mostra cosa cambierebbe prima di applicare | fase 5 c999ae1a 2026-10-14 |  |
| FE-213 | Arricchisci la libreria | `lib/ui/screens/settings/enrich_library_tile.dart` | Avvia o ferma il giro sull'intera libreria | PR #73 970907d8 2026-10-31 | enrichMark |
| FE-214 | Completamento in background (job) | `lib/providers/startup_providers.dart:38` | Arricchisce la libreria dopo la scansione e a ogni cambio di impostazione | D-276 · fase 53 4e6847ca 2026-10-26 | autoEnrich, mobileData, mobileData.enrich, enrichMark |
| FE-215 | Passata di riconoscimento (job) | `lib/services/online/enrich/track_recognizer.dart` | Riconosce i brani senza dati fidati; una sola passata per versione | 69d 7d107d43 2026-11-02 | recogPassAfter, recogPassDone |
| FE-216 | Paese degli artisti (job) | `lib/providers/artist_country_providers.dart` | Trova da dove vengono gli artisti, solo con l'arricchimento acceso | fase 93 a4854033 2026-11-06 | autoEnrich |
| FE-217 | Arricchimento automatico, testi, curiosità, Deezer, AcoustID, crediti | `lib/ui/screens/settings/registry/entries_online.dart`, `lib/ui/screens/settings/online_switch_tiles.dart` | Interruttori per ciò che l'app può cercare in rete: «Completa da solo i brani nuovi» e testi in Online e download, gli altri in Altre opzioni | D-276 · anello 5ef79b00 2026-10-22 | autoEnrich, autoLyrics, autoCuriosities, mobileData.enrich, deezerMeta, acoustId, creditsDetails |
| FE-218 | Curiosità su brano e artista | `lib/services/online/catalog/curiosity_service.dart` | Scheda con una curiosità (Discogs, Wikipedia, YouTube Music) | 52 f56f2c18 2026-10-26 | autoCuriosities |
| FE-219 | Arricchimento al volo dei brani in streaming | `lib/services/stream/stream_enrich_trigger.dart` | Appena il brano ha la sua riga | D-351 · fase 75 b51e3e42 2026-11-03 | autoEnrich |
| FE-220 | Eliminazione dei duplicati e unione album | `lib/ui/screens/cleanup/album_merge_dialog.dart` | Unisce album con lo stesso nome | fase 21 0f282c69 2026-10-17 |  |

## Impostazioni e aspetto

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-221 | Impostazioni (indice e pagine) | `lib/ui/screens/settings/settings_screen.dart`, `lib/ui/screens/settings/settings_pages.dart`, `lib/ui/screens/settings/registry/settings_registry.dart` (SettingsScreen) | Quarta scheda della barra in basso. Indice a schede (Aspetto, Riproduzione, Libreria, Memoria, Daylist, Online e download, Rete e dispositivi, Backup, Informazioni e aiuto, Registro; Scorciatoie solo computer); ogni pagina mostra le voci essenziali a sezioni e in fondo «Altre opzioni»; tutto viene dal registro unico delle voci | D-720 · fase 4 452a445a 2026-10-14 |  |
| FE-222 | Riepiloghi dell'indice | `lib/ui/screens/settings/settings_summaries.dart` | Riga di sintesi per ogni pagina | anello 5ef79b00 2026-10-22 |  |
| FE-223 | Tema e accento | `lib/ui/screens/settings/theme_tiles.dart:29 (ThemeTiles)` | Temi chiari/scuri/propri, «Sistema» (Chiaro o Notte viola secondo il sistema, in tempo reale; D-917) e 8 accenti; «Sfondo del PC» su Linux, colori dal file scritto dal desktop (D-1558) | 27 65f13c36 2026-10-19 | theme, accent, customThemes |
| FE-224 | Editor del tema | `lib/ui/screens/settings/theme_editor_screen.dart:71 (ThemeEditorScreen)` | Colori, sfondo (immagine, sfumatura, copertina), avvisi di contrasto | D-13 · 27 65f13c36 2026-10-19 | customThemes |
| FE-225 | Sfondo con immagine | `lib/services/theme/background_image.dart` | Copia l'immagine scelta per lo sfondo | 27 65f13c36 2026-10-19 | customThemes |
| FE-226 | Sfocatura delle barre | `lib/ui/screens/settings/appearance_tiles.dart` | «Barre sfocate» in Impostazioni > Aspetto > Altre opzioni; ogni piattaforma | anello 5ef79b00 2026-10-22 | blurredChrome |
| FE-227 | Dimensione del testo | `lib/ui/screens/settings/appearance_tiles.dart` | Piccolo/normale/grande (ogni piattaforma dalla 186.3) | D-14 · anello 5ef79b00 2026-10-22 | fontScale |
| FE-228 | Modalità compatta | `lib/ui/screens/settings/registry/entries_appearance.dart`, `lib/ui/screens/settings/appearance_tiles.dart` | Impostazioni > Aspetto > Altre opzioni, «Elenchi più stretti» | anello 5ef79b00 2026-10-22 | compactMode |
| FE-229 | Riduci le animazioni | `lib/ui/screens/settings/registry/entries_appearance.dart`, `lib/ui/screens/settings/appearance_tiles.dart` | Impostazioni > Aspetto; anche se lo chiede il sistema | D-14 · anello 5ef79b00 2026-10-22 | reducedMotion |
| FE-230 | Lingua | `lib/ui/screens/settings/registry/entries_appearance.dart`, `lib/ui/screens/settings/appearance_tiles.dart` | Impostazioni > Aspetto: it, en, de, es, fr, pt; riavvio per l'icona | anello 5ef79b00 2026-10-22 | language |
| FE-231 | Icona del launcher che segue il tema | `lib/ui/screens/settings/icon_follow_tile.dart` | 16 alias dell'activity per accento e chiaro/scuro (Android) | icona 6f7b9c63 2026-10-22 | iconFollow |
| FE-232 | Registra la cronologia | `lib/ui/screens/settings/playback_tiles.dart` | «Ricorda cosa ascolto» in Riproduzione > Altre opzioni; spegne cronologia e statistiche | anello 5ef79b00 2026-10-22 | recordHistory |
| FE-233 | Annulla dopo un'azione (snackbar) | `lib/ui/widgets/favorite_actions.dart` | «Annulla» dopo preferito, playlist, rimozione; nessun interruttore in UI | fase 4 452a445a 2026-10-14 | showUndoSnackbar |
| FE-234 | Chiudi nella barra di sistema (computer) | `lib/ui/screens/settings/about_tiles.dart` | «Chiudendo la finestra la musica continua» in Impostazioni > Riproduzione; la X nasconde la finestra se c’è un tray | D-729 · 159 47c72b76 2026-11-25 | closeToTray |
| FE-236 | Esporta il registro tecnico | `lib/ui/screens/settings/log_export_tile.dart` | Salva il log (con la versione e il sistema) | fase 13 e1f54870 2026-10-16 |  |
| FE-237 | Segnala un problema | `lib/ui/screens/settings/report_issue_screen.dart:23 (ReportIssueScreen)` | Apre una segnalazione con anteprima di ciò che viene allegato | 5e6c08b3 2026-10-22 |  |
| FE-238 | Informazioni, licenze e CC-CEDICT | `lib/ui/screens/settings/about_tiles.dart` | Pagina «Informazioni e aiuto»: versione, licenza GPL, nota del dizionario | anello 5ef79b00 2026-10-22 |  |
| FE-239 | Scorciatoie da tastiera (computer) | `lib/ui/shell/shell_keys.dart:142 (ShortcutAction)` | Spazio, Ctrl+frecce, Alt+frecce, F5, Ctrl+, Ctrl+F, /, Ctrl+L, ?, Ctrl+Q. Ctrl+F apre la lente nella scheda Libreria (e sempre, senza YouTube), altrove il campo di Cerca › Musica; Maiusc+frecce = salti di 15 e 30 s negli episodi | D-718 · 158 a08b404c 2026-11-25 |  |
| FE-240 | Salvataggio delle impostazioni in pausa | `lib/providers/settings_providers.dart:150` | Scrive le preferenze quando l'app va in pausa | fase 3 dda28df1 2026-10-14 |  |
| FE-278 | Interruttore dei podcast in background | `lib/ui/screens/settings/podcast_background_tile.dart` | Impostazioni > Online e download > Altre opzioni: acceso di default, legato al dispositivo (non sincronizzato) | D-920 · 187 f9ef4cad 2026-12-05 | podcastsBackground |
| FE-311 | Sfondi a colori del tema | `lib/ui/theme/colored_background.dart`, `lib/ui/screens/settings/background_kind_grid.dart`, `lib/ui/screens/settings/background_colors_editor.dart` | Editor del tema: 3-4 colori, macchie, onde o colori dalla copertina, con animazione facoltativa (spenta di serie) e intensità; i colori si adattano per restare leggibili; con la tinta della copertina spenta lo sfondo si vede anche nel player | fase 253 · giro-natale | customThemes |
| FE-312 | Caselle di testo a riquadro | `lib/ui/theme/app_theme.dart`, `lib/ui/widgets/search_input_decoration.dart` | Le caselle sono riquadri arrotondati; solo le ricerche restano a pillola | fase 254 · giro-natale |  |
| FE-313 | Ricerca nelle Impostazioni | `lib/ui/screens/settings/settings_search_field.dart`, `lib/ui/screens/settings/registry/settings_search.dart`, `lib/ui/screens/settings/settings_jump.dart` | Cerca per nome, sinonimo (6 lingue), pagina o sezione; il tocco apre la pagina, scorre e illumina la voce; trova anche velocità, ordinamento e traslitterazione («Si cambia da: …»), Memoria e Registro | fase 257 · giro-natale |  |
| FE-314 | «Altre opzioni» delle Impostazioni | `lib/ui/screens/settings/settings_more_box.dart` | Riquadro tratteggiato in fondo alla pagina che apre le voci avanzate, col numero e i primi tre nomi | fase 256 · giro-natale |  |
| FE-315 | Impostazioni nella barra in basso | `lib/ui/shell/bottom_bar.dart`, `lib/ui/shell/desktop_sidebar.dart` | Quarta scheda al posto di Memoria; la scorciatoia da tastiera apre la scheda | fase 256 · giro-natale |  |
| FE-316 | Memoria e Registro dentro le Impostazioni | `lib/ui/screens/settings/settings_screen.dart` | Due schede dell’indice aprono Memoria e Registro; non sono più nelle testate di Home e Libreria | fase 256 · giro-natale |  |

## Piattaforma

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-241 | Notifica multimediale e tasti (Android) | `lib/services/audio/codecore_audio_handler.dart` | audio_service: notifica, tasti cuffie, Bluetooth; per gli episodi anche i tasti dei salti di 15 e 30 s | fase 2 2e15ef3c 2026-10-14 |  |
| FE-242 | Widget «In riproduzione» 4x1 e 2x2 | `android/app/src/main/kotlin/com/codecore/player/NowPlayingWidget.kt` | Titolo, artista, copertina, precedente/pausa/successivo | fase 25 64ba1907 2026-10-17 | widget.title, widget.artist, widget.cover, widget.playing, widget.stamp, widget.readyAt |
| FE-243 | Tile delle impostazioni rapide | `android/app/src/main/kotlin/com/codecore/player/PlayTileService.kt` | Play/pausa dal pannello rapido | fase 25 64ba1907 2026-10-17 |  |
| FE-244 | Android Auto e browser multimediali | `lib/services/audio/media_browse_tree.dart` | Preferiti, Playlist, Album, Più ascoltati, Ultimi aggiunti, Radio (fino a 200 voci); dalla 187.3 anche Podcast, Daylist e Offline (nove cartelle, la radio solo se ci sono radio) | fase 25 8f91e512 2026-10-17 |  |
| FE-245 | Controlli di sistema su Linux (MPRIS) | `lib/services/audio/mpris_controls.dart` | Il player appare nei controlli del desktop | fase 16 c46bb855 2026-10-19 |  |
| FE-246 | Controlli di sistema su Windows (SMTC) | `lib/services/audio/smtc_controls.dart` | Overlay dei tasti multimediali | fase 17 19177c09 2026-10-19 |  |
| FE-247 | Icona nella barra di sistema | `lib/services/window/tray_service.dart:24 (TrayService)` | Menu play/pausa, avanti, mostra/nascondi, esci | D-729 · 159 47c72b76 2026-11-25 | closeToTray |
| FE-248 | Posizione e dimensione della finestra | `lib/services/window/window_state.dart` | Ricorda l'ultima finestra su questo schermo | D-739 · 159 47c72b76 2026-11-25 | windowBounds |
| FE-249 | Istanza unica e «Apri con» (computer) | `lib/services/platform/open_files.dart:14 (OpenFiles)` | Un secondo avvio passa i file alla prima; brani in libreria, fuori cartella, portale Flatpak | D-736 · 158 975f2e3b 2026-11-25 |  |
| FE-250 | Trascina file sulla finestra (computer) | `lib/ui/shell/drop_overlay.dart` | Rilascia file o cartelle per ascoltarli o aggiungerli | 159 47c72b76 2026-11-25 |  |
| FE-251 | Avviso dati di Flatpak | `lib/ui/screens/onboarding/flatpak_data_dialog.dart` | Spiega dove sono i dati nel sandbox | 160 240e5910 2026-11-25 | flatpakNoticeShown |
| FE-252 | Importa da altre app (Android: apri/condividi ZIP, CSV, testo) | `android/app/src/main/AndroidManifest.xml:59 (SEND)` | Intent VIEW/SEND per zip/csv e testo che aprono l'import e i link | 65d3ce57 2026-10-23 |  |
| FE-253 | Link dell'app (itzemany.github.io/FreeKmusic) | `android/app/src/main/AndroidManifest.xml:71` | App Link che apre una raccolta condivisa | (storia non rintracciabile per questo file) |  |
| FE-254 | Servizio in primo piano per import e download | `android/app/src/main/kotlin/com/codecore/player/ImportService.kt` | Tiene viva l'app mentre importa e scarica | import 4ba5adb1 2026-10-21 |  |
| FE-255 | Notifiche della condivisione | `android/app/src/main/kotlin/com/codecore/player/ShareNotifications.kt` | Accetta/rifiuta un'offerta, spegni la ricezione | share aca36753 2026-10-15 |  |
| FE-256 | Servizio companion Bluetooth | `android/app/src/main/kotlin/com/codecore/player/CompanionResume.kt` | Presenza del dispositivo avvia la coda (Android 12+) | 176 d7df1c7a 2026-12-02 | resumeDevices |
| FE-257 | Pubblica i download in Music/FreeKmusic (MediaStore) | `android/app/src/main/kotlin/com/codecore/player/MediaPublishBridge.kt` | Copia il file finito nella cartella pubblica | libreria ba1cc555 2026-10-21 |  |
| FE-258 | Riavvio dell'app (cambio lingua o icona) | `lib/services/restart/app_restart.dart` | Processo separato che rilancia l'app | 137 4f76f487 2026-11-23 |  |
| FE-259 | Schermo acceso (modalità auto) | `lib/services/android/screen_flag.dart` | Tiene lo schermo acceso sulla modalità auto | fase 25 9aac377c 2026-10-17 |  |
| FE-260 | Sonda delle prestazioni (debug) | `lib/services/perf/perf_probe.dart` | Solo con kPerfProbe, non per l'utente | 28 e4a72dbe 2026-10-20 |  |
| FE-279 | Notifiche sul computer | `lib/services/notifications/desktop_notifier.dart:16 (DbusNotifier)` | Linux via D-Bus, Windows via windows_notification: nuove uscite, import finito, condivisione in arrivo, nuovi episodi; testo con escape, timeout 5 s | D-919, D-874 · 187 f9ef4cad 2026-12-05 | releasesNotify |
| FE-280 | «Apri con» su Android | `lib/services/android/incoming_files.dart` | Un file audio aperto da un'altra app: percorso reale o copia in cache (fino a 300 MB, pulita dopo 24 ore), fuori dalla libreria | D-921 · 187 f9ef4cad 2026-12-05 | |
| FE-281 | «Apri con» nell'installer Windows | `packaging/windows/freekmusic.iss` | Associa mp3, m4a, flac, ogg, opus e wav a FreeKmusic, senza impostarlo come predefinito | 187 f9ef4cad 2026-12-05 | |
| FE-320 | App tolta dai recenti | `lib/providers/task_removal_wiring.dart` | Android: salva coda e posizione e ferma tutto; durante una Jam la musica continua; importazioni e trasferimenti arrivano in fondo | D-1150 · fase 256 · giro-natale |  |

## Onboarding, novità e aggiornamenti

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-261 | Onboarding | `lib/ui/screens/onboarding/onboarding_screen.dart:18 (OnboardingScreen)` | Benvenuto, cartelle, archiviazione, online, condivisione, Spotify | D-12 · fase 19 e0d36799 2026-10-16 | onboardingFinished, ytNoticeSeen |
| FE-262 | Pagine dell'onboarding | `lib/ui/screens/onboarding/onboarding_pages.dart:156 (WelcomePage)` | Le sei pagine dell'introduzione (WelcomePage, FoldersPage, StoragePage, OnlinePage, SharePage, SpotifyPage, tutte _Page) | fase 19 e0d36799 2026-10-16 |  |
| FE-263 | Novità («Aggiornata alla X») | `lib/ui/screens/settings/whats_new_page.dart:12 (WhatsNewPage)` | Pagina mostrata al primo avvio dopo un aggiornamento | D-640 · 149 cfd72125 2026-11-25 | lastSeenVersion |
| FE-264 | Aggiornamento dell'app | `lib/ui/screens/settings/update_page.dart:19 (UpdatePage)` | Controlla, scarica, installa (Android) o apre il file (PC) | D-641 · 149 cfd72125 2026-11-25 | lastUpdateCheckDay |
| FE-265 | Controllo aggiornamenti all'avvio (job) | `lib/ui/screens/settings/update_tiles.dart` | Al massimo una volta al giorno e solo se l'utente lo ha chiesto | D-640 · fase 26 62bdb548 2026-10-17 | checkUpdatesOnStart, lastUpdateCheckDay |
| FE-266 | Pulizia degli aggiornamenti scaricati (job) | `lib/providers/update_providers.dart:103` | Svuota la cartella dei file scaricati | 132 b66d97f6 2026-11-19 |  |

## Lavori automatici trasversali

| ID | Funzione | Punto d'ingresso | Cosa fa | Origine | Impostazioni |
|---|---|---|---|---|---|
| FE-267 | Avvio «assestato» (porta d'ingresso dei job) | `lib/providers/startup_providers.dart:30` | LAN, controllo aggiornamenti e completamento attendono il primo frame e un attimo | 535a8d38 2026-10-20 |  |
| FE-268 | Registro sempre vivo | `lib/app.dart:62` | Il Registro registra con i tempi veri di ciò che termina | fase 0 99004427 2026-10-14 |  |
| FE-269 | Apertura di dislikes.json e import dei vecchi «disliked» | `lib/app.dart:36` | All'avvio, prima di ogni svuotamento dei suggerimenti | D-436 · fase 101 6b5c0a32 2026-11-09 |  |
| FE-270 | Scadenza dei file del karaoke (job ogni 2 min) | `lib/services/karaoke/separation_service.dart:465` | Toglie le basi e i video karaoke non fissati dopo un tempo | D-632 · 131 4949ba53 2026-11-19 |  |
| FE-271 | Dimensione della cache immagini (Android) | `lib/main.dart:153` | Calcola il limite dalla memoria del telefono all'avvio | fase 0 99004427 2026-10-14 |  |
| FE-272 | Orologio e sincronia della Jam | `lib/services/jam/jam_clock.dart` | Allinea gli orologi degli ospiti e corregge la deriva | D-71 · jam 9a40b1e3 2026-10-15 |  |
| FE-273 | Contratti di «Continua qui» (job) | `lib/providers/continue_providers.dart` | Contratti a scadenza fino al passaggio, poi liberati | D-774 · 172 a788741e 2026-12-01 |  |
| FE-274 | Scoperta dei dispositivi (annuncio e ascolto) | `lib/services/share/discovery.dart` | Annuncia e cerca i dispositivi sulla rete locale a intervalli | share 756c29a0 2026-10-15 |  |

## Copertura

- Righe FE: 328 in 20 aree (Libreria 36, Riproduzione e coda 24, Player 13, Playlist 16, Ricerca 10, Online, YouTube e streaming 33, Download e offline 10, Karaoke e testi 12, Radio e podcast 30, Home, Mix e Daylist 12, Statistiche e memoria 11, Condivisione LAN e «Continua qui» 14, Jam 16, Sync, backup e trasloco 7, Taglio inizio e fine 5, Tag e pulizia 15, Impostazioni e aspetto 26, Piattaforma 24, Onboarding, novità e aggiornamenti 6, Lavori automatici trasversali 8), comprese le righe delle funzioni tolte.
- Schermate: 87 classi `*Screen`/`*Page` trovate in `lib/ui` (7 sono le pagine dell'onboarding), tutte mappate (controllo automatico sul nome della classe nella colonna «Punto d'ingresso» o «Cosa fa»); tutte raggiungibili: nessuna ha zero chiamanti fuori dal proprio file oltre ai fogli/aperture indirette già verificate (`openLyricsEditor`, `scanShareLink`, `openSuggestions`, `showUpdate`, `showWhatsNew`, e le schermate aperte dal proprio file come `ModelsScreen`, `MoveSendScreen`, `DaylistMoodTableScreen`).
- Chiavi di `shared_preferences`: tutte quelle in uso al controllo delle fasi 243–257 (154) più `listSorts` (261) e `podcastChartCountry` (266) (quelle di `AppSettings`, le `const ...Key` e i metodi `read*/write*` di `settings_store.dart`, più le chiavi o famiglie scritte fuori dallo store: `eqPreset.*`, `eqGains.*`, `savedOnlinePlaylist.*`, `importDownloadToo.*`, `jam*` dei segreti, `speakerJam.*`, `radio*`, `widget.*`, `scan_needs_permission`, `mp3DurationFix1`, `sharedUnknownCoverFix1`), tutte elencate nella colonna «Impostazioni» di almeno una riga (le chiavi ritirate o di solo servizio non sono in tabella). Chiave rimossa e non più letta: `downloadOriginal` (la si cancella a ogni scrittura, riga 819 dello store).
- Chiavi senza controllo nell'interfaccia: `showUndoSnackbar` (letta in 4 punti, modificabile solo da ripristino/sincronizzazione; vedi F-600). Chiavi con controllo fuori da Impostazioni: `jamLatencyMs` (foglio delle uscite della Jam), `playbackSpeed`, `karaokeLevel`, `radioOnlyCountry`, `libraryGrid/Density`, `sidePanel`, `recentSearches`.
- Lavori automatici: 48 mappati (tabella sotto); 0 non mappati.

| Lavoro automatico | Riga |
|---|---|
| shareAutoStartProvider (server LAN e annuncio) | FE-178 |
| activityLogProvider | FE-268 |
| equalizerApplierProvider | FE-049 |
| karaokeBaseApplierProvider | FE-139 |
| karaokeAutoProvider | FE-139 |
| streamEnrichTriggerProvider | FE-219 |
| outputRouteSyncProvider | FE-058 |
| resumeOnConnectProvider | FE-056 |
| volumeZeroPauseProvider | FE-052 |
| settingsFlushOnPauseProvider | FE-240 |
| importNotificationProvider | FE-254 |
| releaseCheckControllerProvider (timer orario) | FE-116 |
| dislikeStoreProvider | FE-269 |
| enrichCompleterStartProvider | FE-214 |
| mp3LengthFixStartProvider | FE-029 |
| permissionRescanProvider | FE-013 |
| autoBackupStartProvider | FE-202 |
| trashSweepStartProvider | FE-020 |
| podcastOrphansStartProvider | FE-154 |
| offlineStartProvider | FE-127 |
| genreRereadStartProvider | FE-028 |
| artistCountryStartProvider | FE-216 |
| updatesCleanupProvider | FE-266 |
| updateOnStartProvider / whatsNewOnStartProvider | FE-265 |
| startupSettledProvider | FE-267 |
| main: ripristino coda + persistence.start (timer di salvataggio) | FE-054 |
| main: openFilesProvider.start (Linux/Windows) | FE-249 |
| main: WindowTitle (Linux/Windows) | FE-071 |
| main: miniature copertine + prune tombstone (5 s dopo il primo frame) | FE-031 |
| main: cache immagini da /proc/meminfo (Android) | FE-271 |
| main: vanishedTracksProvider (onStreamGone) | FE-111 |
| main: karaokeVideoProvider | FE-068 |
| main: TrayService.start | FE-247 |
| main: Mpris/SMTC attach | FE-245 |
| main: PerfProbe (solo kPerfProbe) | FE-260 |
| main: StreamCache.dropLeftBehind | FE-108 |
| Timer sleep (sleep_timer_provider) | FE-053 |
| Timer scadenza karaoke (2 min) | FE-270 |
| Timer jam_clock / jam_sync / jam_output | FE-272 |
| Timer continue_providers (contratti) | FE-273 |
| Timer discovery / share_hub | FE-274 |
| SharedCoverFix una tantum | FE-030 |
| Passata di riconoscimento una tantum per versione | FE-215 |
| Podcast refreshIfStale all'apertura (non è un job) | FE-155 |
| Podcast in background (ogni ora) | FE-277 |
| Radio saved_refresh | FE-146 |
| Download queue / offline runner | FE-119 |
| Android: ImportService, ReceiveService, widget update, Companion, release notifier | FE-254 |

### Non mappato o dubbio

- Nessuna schermata irraggiungibile e nessuna chiave orfana in senso stretto; l'unico caso limite è `showUndoSnackbar` (nessun interruttore).
- Il campo «Origine» è il primo commit del file d'ingresso: per 3 righe (FE-009, FE-010, FE-253) la storia del file non è rintracciabile (file spostato); la decisione D-NN è indicata solo dove il registro la nomina con certezza.
- Non letti riga per riga: i widget di `lib/ui/widgets` che non sono menu o fogli con azioni (skeleton, marquee, ring_progress, ecc.), `lib/ui/theme`, e i dettagli delle schermate Jam (`jam_cards`, `jam_parts`); sono coperti dalla riga della loro schermata madre.
- Le descrizioni a una riga derivano dal nome del file, dalle chiavi ARB in italiano e dal codice d'ingresso; non sono state provate eseguendo l'app. Vanno lette come inventario, non come specifica.
