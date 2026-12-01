# Fase 174 — Podcast

## Obiettivo
Il menu della puntata diventa come quello dei brani (playlist, coda, preferito, condividi, dettagli, segna ascoltata, scarica, elimina file), le puntate si selezionano in blocco,
la cancellazione del file chiede conferma e l'elenco ha ricerca, filtri e ordine. Le puntate entrano nelle playlist. Restano fuori: «Annulla» che riscarica, ricerca fra più podcast,
selezione di puntate di podcast diversi. Idee I-02, I-03, I-04, I-08.

## Riferimenti
Requisiti R-315…R-328 in `../feature/feature-podcast.md`. Decisioni del kickoff del 30/11: D-786 (Menu e selezione delle puntate), D-787 (Cancellare il file di una puntata),
D-788 (Ricerca e filtri nelle puntate), D-789 (Dettagli del pacchetto Podcast), D-802 (Architettura dei pacchetti A-E: playlist con `kind` 1, `EpisodeId`, migrazione 26).
Architettura: `../architettura/online.md` § «Podcast (I-02, I-03, I-04, I-08) — progetto» e `../architettura/libreria-e-dati.md` § «Rimandi dal kickoff del 30/11 (schema)».
Rischi R106…R113 in `../99-rischi-e-fallback.md`.
**Schema**: una migrazione, `kSchemaVersion` oggi 25 → **26** (`podcast_episodes.link TEXT NULL`); se a fase iniziata il numero è cambiato, la migrazione è quella successiva e si corregge qui.
Chiave di impostazioni nuova `podcastEpisodeOrder` (mappa `feedUrl` → `newest|oldest`).
Codice: `lib/ui/screens/podcast/podcast_detail_screen.dart`, `PodcastEpisodes` (`lib/data/db/tables.dart`), `PodcastRepository` (`watchEpisodes`, `playableTrack`, `upsertEpisodes`, `removeOrphans`, `backToRemote` da creare se manca),
`lib/services/podcast/rss_parser.dart`, `episode_downloader.dart` (`deleteFile`, `_inside`), `podcast_cleanup.dart` (`autoDeleteDays`), `PlaylistRepository` (`_addOfKinds`, `add`, `watchAll`, `watchTracks`),
`SelectionBar` (`lib/ui/widgets/selection_bar.dart`), `showConfirm`, `normalize` (`lib/core/text_utils.dart`, D-500), `lib/data/db/app_database.dart` (`kSchemaVersion`, `onUpgrade`).

## Task
- [x] 174.1 Migrazione 26: colonna `link`
  - File: `lib/data/db/tables.dart` (`PodcastEpisodes.link` nullable), `lib/data/db/app_database.dart` (`kSchemaVersion` = 26, passo `if (from < 26)` con `addColumn`), codice generato (`build_runner`),
    test `test/data/migration_test.dart` (caso 25 → 26) e `test/services/backup/restore_service_test.dart` (ripristino di un backup v25).
  - Passi: 1) colonna nullable; 2) passo `if (from < 26)`; 3) `dart run build_runner build --delete-conflicting-outputs`; 4) un backup fatto a v25 si ripristina e `link` resta nullo; un backup più nuovo di 26 è rifiutato come oggi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/migration_test.dart test/services/backup/restore_service_test.dart test/services/backup/backup_service_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: DB v25 con puntate → aggiornato a 26 senza perdere righe, `link` nullo; ripristino di un backup v25 riuscito (R113); avvio dell'app su un DB vecchio senza errori.
- [x] 174.2 `<link>` del feed e testo di condivisione
  - File: `lib/services/podcast/rss_parser.dart` (`PodcastEpisodeInfo.link` da `<link>` dell'`<item>`), `PodcastRepository.upsertEpisodes` (scrive `link` anche sulle righe già presenti), nuova funzione `episodeShareText` in `lib/services/podcast/` (titolo · podcast · `link ?? audioUrl`; per `source` 1 l'indirizzo `music.youtube.com` dalla chiave),
    feed fixture in `test/fixtures/` (con e senza `<link>`), test `test/services/podcast/rss_parser_test.dart` e nuovo test del testo.
  - Passi: 1) solo `isHttpAddress`, altrimenti l'indirizzo dell'audio (R111); 2) aggiornamento del feed che riempie `link` sulle righe vecchie; 3) nessun cambiamento a iscrizione e aggiornamento oltre la colonna.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/podcast test/data` + `flutter analyze`
  - Fatto quando: test verdi: feed con `<link>` → testo con titolo, podcast e link della pagina; senza `<link>` o con link non http(s) → indirizzo dell'audio (R-317, R111); i test podcast di oggi passano senza modifiche ai casi esistenti (R-328).
- [x] 174.3 Le playlist accettano le puntate
  - File: `lib/data/repositories/playlist_repository.dart` (`_addOfKinds`, `add`, `watchAll`, `watchTracks`, conteggio e durata passano a `kind IN (0, 1, 2)`), `PodcastRepository.backToRemote` (la riga torna al flusso se è in una playlist o ha il cuore),
    vie di pulizia: disiscrizione (D-470), `autoDeleteDays` (`podcast_cleanup.dart`), `EpisodeDownloader.deleteFile`, `removeOrphans`; sync/backup: voce di playlist che è una puntata viaggia come `TrackRef`;
    test `test/data/playlist_repository_test.dart` (nuovo caso), nuovo `test/services/podcast/podcast_cleanup_playlist_test.dart`, `test/services/backup/stream_playlist_backup_test.dart`, `test/providers/share_hub_playlist_test.dart`.
  - Passi: 1) elenco esplicito delle query toccate; statistiche (`listenKinds`), regole (`libraryRowSql`) e lista «Preferiti» non cambiano (R108); 2) ciascuna via di pulizia chiama `backToRemote` invece di cancellare quando la puntata è in una playlist o ha il cuore (R107);
    3) sull'altro dispositivo una puntata assente si salta e si conta come «non trovata» (D-546); 4) puntata non scaricata aggiunta alla playlist è suonabile e riprende dal punto salvato (`tracks.resumePositionMs`).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/podcast test/services/backup/stream_playlist_backup_test.dart test/providers/share_hub_playlist_test.dart test/data/migration_test.dart` + `flutter analyze`
  - Fatto quando: test verdi per ciascuna via di pulizia (la riga resta come `kind` 1 in flusso, voce di playlist e cuore intatti); puntata non scaricata in playlist → riga presente, suonabile, posizione ripresa (R-316);
    sync con una puntata in playlist → saltata e contata sull'altro dispositivo (R108); conteggi e durate delle playlist di soli brani invariati.
- [x] 174.4 Menu della puntata, dettagli e conferma
  - File: nuovo `lib/ui/screens/podcast/episode_actions.dart` (gruppi di voci con `TrackAction`/`menuGroups`, stesso foglio; ⋮, pressione lunga e tasto destro), nuovo `lib/providers/episode_selection_providers.dart`
    (`extension type const EpisodeId(int value)`, solo il tipo in questo task), `podcast_detail_screen.dart`, `showConfirm` prima di `EpisodeDownloader.deleteFile`, foglio dei dettagli, test nuovo `test/ui/episode_actions_test.dart` e `test/ui/podcast_screens_test.dart`.
  - Passi: 1) voci per scaricata e per non scaricata (playlist, coda dopo/in fondo, preferito, condividi, dettagli, segna (non) ascoltata secondo lo stato, scarica, elimina file in rosso); 2) le voci che vogliono un brano passano da `PodcastRepository.playableTrack(episodeId)`;
    3) dettagli: titolo, podcast, data, durata, descrizione, stato (ascoltata, iniziata, scaricata); 4) conferma «Eliminare il file? Potrai riscaricarla», «Annulla» non tocca nulla.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/episode_actions_test.dart test/ui/podcast_screens_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: scaricata e non scaricata → voci giuste, tasto destro apre lo stesso menu (R-315); dettagli con i valori della puntata (R-318); elimina → dialogo, «Annulla» → file presente, «Elimina» → `deleteFile` chiamato (R-321, singolo).
- [x] 174.5 Selezione multipla delle puntate
  - File: `lib/providers/episode_selection_providers.dart` (provider famiglia per podcast, autoDispose, su `EpisodeId`), nuovo `lib/ui/screens/podcast/episode_selection_bar.dart` (`EpisodeSelectionBar` che riusa `SelectionBox`, conteggio, tutto, ✕ di `SelectionBar`),
    Ctrl/Maiusc + clic come `RowSelection`, `podcast_detail_screen.dart`, test nuovo `test/ui/episode_selection_test.dart`.
  - Passi: 1) azioni: segna ascoltate / non ascoltate, scarica (solo non scaricate, in serie a `EpisodeDownloader`), elimina file (solo scaricate, **una** conferma col numero, poi `deleteFile` in serie), coda e playlist nell'ordine mostrato;
    2) niente passaggio da `bulk_actions` (R109): il compilatore rifiuta lo scambio di id; 3) «Esci» chiude la barra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/episode_selection_test.dart test/ui/selection_bar_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: pressione lunga → barra con conteggio, secondo tocco aggiunge, «Esci» chiude (R-319); 5 puntate miste → ascoltate tutte, «scarica» accoglie solo le 3 non scaricate, coda e playlist nell'ordine mostrato (R-320);
    4 selezionate → un solo dialogo con «4» (R-321, gruppo).
- [x] 174.6 Ricerca, filtri, ordine e coda delle visibili
  - File: nuovo `lib/providers/visible_episodes_provider.dart` (`visibleEpisodesProvider(podcastId)`: ricerca, filtri, ordine; testo normalizzato calcolato una volta per elenco ricevuto, in `Isolate.run` sopra le 500 puntate, e tenuto in cache), chiave `podcastEpisodeOrder` in `lib/providers/settings*.dart`,
    ricerca nell'intestazione e chip dei filtri in `podcast_detail_screen.dart` (D-415), `PodcastRepository.playableTrack` in **un** batch (una transazione), test nuovi `test/providers/visible_episodes_test.dart`, `test/data/podcast_episodes_2000_test.dart`.
  - Passi: 1) ricerca in titolo e descrizione con `normalize` (D-500); 2) filtri combinabili: «Non ascoltate» = `!played`, «Scaricate» = `downloaded`, «Iniziate» = `resumePositionMs > 0 && !played`; 3) ordine ricordato per `feedUrl`, filtri e ricerca da zero a ogni apertura (stato della pagina);
    4) tocco su una puntata → coda = visibili nell'ordine mostrato a partire dalla toccata, contesto `PlayContextKind.podcast` come oggi (R110); 5) cronometro nel test.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/visible_episodes_test.dart test/data/podcast_episodes_2000_test.dart test/ui/podcast_screens_test.dart test/data/performance_podcast_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: «perche» trova «Perché», parola solo nella descrizione trovata, nessun risultato → messaggio vuoto (R-322); ciascun filtro e le combinazioni su 10 puntate miste (R-323); ordine tenuto dopo chiusura e riapertura, filtri spenti, ricerca vuota (R-324);
    filtro «Non ascoltate» + ordine «nuove» → coda dalla toccata in poi (R-325); 2000 puntate: filtro + ricerca < 100 ms e batch di `playableTrack` misurato (R-326, R110, R112).
- [x] 174.7 Testi, accessibilità, regressioni e documento d'area
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt), semantiche di voci, filtri, ricerca, barra e annuncio del numero di risultati, `../architettura/online.md` (sezione «Podcast … — progetto» → «Podcast» con ciò che è stato costruito, scelta «puntate nelle playlist» ora una decisione presa),
    `../architettura/libreria-e-dati.md` (nota delle migrazioni: 26 fatta), `../feature/feature-podcast.md` (colonna «Fase» = 174), test `test/ui/talkback_labels_test.dart`.
  - Passi: 1) chiavi in sei lingue, `flutter gen-l10n` senza diff; 2) etichette TalkBack e annuncio dei risultati; 3) test di oggi su iscrizione, aggiornamento, download e riproduzione senza modifiche (R-328, R106); 4) aggiornare i documenti.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/services/podcast test/providers/podcast_cooldown_test.dart test/ui/podcast_screens_test.dart test/ui/no_separator_literals_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: chiavi presenti in sei lingue e semantiche verificate (R-327); test podcast di oggi verdi senza modifiche ai casi esistenti (R-328); ogni R-315…R-328 ha la fase 174; nessun «progetto» residuo nella sezione.

## Criteri di fine fase
- Tutti i test mirati sopra verdi e CI verde (suite completa, anche il job di migrazione).
- Prova a mano con un feed lungo su un telefono di prova (R106): iscrizione, aggiornamento, scaricamento e riproduzione come prima.

## Tocca a te
Ascoltare una puntata aggiunta a una playlist dopo averla tolta dal telefono (verifica a orecchio che riprenda dal punto giusto) e decidere se l'ordine «nuove/vecchie» di serie ti va bene.

## Note di deviazione
- Niente «riproduci dopo» nel menu della puntata: l'app non ha ancora quella azione, c'è solo «in coda» in fondo (D-820, deviazione da D-786).
- La coda dal tocco prende al massimo 200 puntate visibili (D-820), non tutte.
- I casi previsti per `test/ui/episode_actions_test.dart` stanno in `test/ui/podcast_screens_test.dart`.
