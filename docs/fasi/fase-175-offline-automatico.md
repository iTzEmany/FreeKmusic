# Fase 175 — Offline automatico

## Obiettivo
Preferiti in streaming, daylist del momento, ultimi 50 ascolti in streaming e playlist segnate «Offline» si scaricano da soli su rete non a consumo, con l'app aperta o in riproduzione,
in un'area «Offline» gestita dall'app con un tetto di spazio; un brano che esce dalle liste perde il suo file; suona senza rete. Restano fuori: download con l'app chiusa
(R-337 resta «Dopo v1», nessun task), la ripresa all'aggancio (fase 176). Idea I-10.

## Riferimenti
Requisiti R-329…R-336, R-338, R-344 (solo i testi di questa fase), R-345 in `../feature/feature-offline-e-ripresa.md` (R-337 «Dopo v1»). Decisioni del kickoff del 30/11:
D-790 (Offline automatico (I-10): cosa, dove, quando), D-792 (Offline e ripresa ad app chiusa), D-798 (Dettagli del pacchetto Offline e ripresa), D-802 (Architettura dei pacchetti A-E: cartella `offline/`, `offline_files`, migrazione 27).
Architettura: `../architettura/riproduzione-e-coda.md` § «Offline e ripresa (I-10, I-11) — progetto» (parte «Offline automatico») e `../architettura/libreria-e-dati.md` § «Rimandi dal kickoff del 30/11 (schema)».
Rischi R114…R117 in `../99-rischi-e-fallback.md`.
**Schema**: una migrazione, oggi 25 → previste 26 (Podcast, fase 174) e **27** (questa); il numero vero è quello successivo a `kSchemaVersion` quando la fase parte. Tabella `offline_files(stream_key TEXT PK, file_name TEXT, bytes INT, source INT, added_at INT)`.
Chiavi nuove: `offlineAuto` (spenta), `offlineLists`, `offlineCapMb` (2048), `offlinePlaylists` (`p:<uuid>` / `s:<id>`; le `s:` in `kMergeSkippedKeys`), `offlineBatteryNoticeSeen`.
Codice: `lib/services/stream/stream_cache.dart`, `StreamPreparer._cached`, `StreamPromoter.promote` (D-67), `lib/services/online/download_queue.dart` (non si usa), `YoutubeService.download`, `DownloadOptions`/`DownloadFormat`,
`lib/core/network_kind.dart` (`NetworkProbe.changes`), `lib/services/memory/disk_space.dart`, `lib/services/daylist/` (`DaylistItem`), `keyOfStreamPath`/`isStreamKey`, `EpisodeDownloader._inside`,
`codecore_audio_handler.dart` (`_skipOffline`), `queueOfflineOutProvider`, pagina dei download, `CodecoreApp`.

## Task
- [x] 175.1 Migrazione: tabella `offline_files` e chiavi di impostazioni
  - File: `lib/data/db/tables.dart` (`OfflineFiles`), `lib/data/db/app_database.dart` (`kSchemaVersion` successivo, passo `if (from < N)`), codice generato, chiavi in `lib/providers/settings*.dart` e `kMergeSkippedKeys`,
    test `test/data/migration_test.dart` e `test/services/backup/restore_service_test.dart`.
  - Passi: 1) tabella additiva; 2) passo `if (from < N)`; 3) `build_runner`; 4) un backup fatto prima si ripristina, uno fatto dopo su app più vecchia è rifiutato come oggi; 5) il backup resta nel formato di D-280/D-319.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/migration_test.dart test/services/backup test/providers/settings_acoustid_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: DB della versione precedente aggiornato con la tabella vuota; ripristino di un backup della versione precedente riuscito; la chiave `s:<id>` non viaggia nel sync delle impostazioni.
- [x] 175.2 `OfflineStore` e piano di scaricamento
  - File: nuovo `lib/services/offline/offline_store.dart` (cartella `<appSupportDir>/offline`, mai sotto la musica né sotto `stream_cache`; `fileFor`, `put`, `remove`, `clear`, `usedBytes`, `reconcile`), nuovo `lib/services/offline/offline_plan.dart` (funzione pura),
    `lib/data/repositories/offline_repository.dart` (righe di `offline_files`), test nuovi `test/services/offline/offline_store_test.dart`, `offline_plan_test.dart`.
  - Passi: 1) insieme da tenere = unione senza doppioni dei soli brani senza file: preferiti `kind` 2, daylist (`own` di `kind` 2 e `suggested`), ultimi 50 ascolti `kind` 2, brani delle playlist in `offlinePlaylists` (normali e intelligenti; una playlist eliminata esce da sola);
    2) riempimento per priorità preferiti → daylist → recenti → playlist fino a `min(offlineCapMb, libero − 500 MB)` (D-84); 3) `reconcile(keep)` cancella righe e file fuori dall'insieme e, all'apertura, righe senza file e file senza riga;
    4) ogni cancellazione verifica `_inside(offline/)` e `isStreamKey` (R115); nessun link simbolico seguito.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/offline test/data` + `flutter analyze`
  - Fatto quando: test verdi: insieme = unione delle liste attive senza doppioni e solo brani senza file; playlist segnata → entra, tolta → esce (R-329, R-330, parte logica); tetto 100 MB con liste da 150 MB → prima i preferiti poi gli altri fino al tetto, spazio sotto il margine → nessun download (R-333);
    cuore tolto → file Offline cancellato, file in libreria della stessa chiave intatto, **file sentinella fuori da `offline/` mai toccato** anche con chiave non valida e link simbolico (R-334, R115).
- [x] 175.3 Runner, rete e avvio automatico
  - File: nuovo `lib/services/offline/offline_runner.dart` (un download alla volta, `RetryPolicy` di oggi, pausa su 429 condivisa, file `.part` in `offline/` poi `rename` e riga nella stessa operazione logica: prima il file, poi la riga; si ferma su rete a consumo e mentre l'utente scarica),
    `lib/providers/offline_providers.dart` (avviato da `CodecoreApp`; ricalcolo a ogni cambio di rete, liste, impostazioni con debounce di 30 s; «Scarica ora» con conferma su dati mobili), `NetworkProbe` (desktop cablato = non a consumo), test nuovi `test/services/offline/offline_runner_test.dart`, `test/providers/offline_providers_test.dart`.
  - Passi: 1) parte solo con app aperta o in riproduzione e `!metered && online`; 2) `DownloadOptions` delle impostazioni (R-338); 3) parallelismo 1 (R117); 4) ricontrollo di tetto e margine prima di ogni file (R116); 5) «Scarica ora» ignora la rete a consumo dopo conferma.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/offline test/providers/offline_providers_test.dart test/services/stream` + `flutter analyze`
  - Fatto quando: test con rete finta: non a consumo → download avviati, a consumo → fermati e ripresi al ritorno del Wi-Fi (R-331); a consumo + «Scarica ora» → conferma → avviati (R-332); Linux cablato → avviati, formato = quello delle impostazioni (R-338);
    429 → pausa e nessun download dell'utente bloccato (R117).
- [x] 175.4 Riproduzione dal file Offline e «Scarica»
  - File: `StreamPreparer._cached` (guarda `OfflineStore.fileFor(key)` prima di `StreamCache.fileFor(key)`, **una riga in più per punto**), `StreamPromoter.promote` (prende da Offline se c'è, poi `remove` della riga), `_skipOffline` e `queueOfflineOutProvider` (il file Offline conta come «ha un file»),
    test `test/services/stream/stream_preparer_test.dart`, `stream_promoter_test.dart`, `stream_cache_test.dart` (casi di oggi senza modifiche, casi nuovi aggiunti).
  - Passi: 1) il file Offline non si tocca nell'LRU e non si fissa; 2) «Scarica» sposta il file in libreria e toglie la riga Offline; 3) «Libera spazio» non tocca `offline/`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/stream test/services/audio test/providers/offline_providers_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: rete spenta → il brano suona dal file Offline; «Scarica» → file in libreria e area Offline senza quel file (R-335); i test di `stream_preparer`, `stream_cache`, `stream_promoter` passano **senza modifiche ai casi esistenti** (R-345, R114).
- [x] 175.5 Interfaccia: impostazioni, pagina dei download, menu della playlist
  - File: impostazioni (interruttore «Offline automatico», liste attivabili, cursore del tetto, riga «Offline · N GB» con «Svuota» accanto alla cache, «Scarica ora», avviso «Scaricare in automatico consuma batteria» all'accensione, `offlineBatteryNoticeSeen`),
    sezione «Offline» in cima alla pagina dei download (N di M, spazio usato su tetto), interruttore «Offline» nel menu di una playlist normale e intelligente, test nuovo `test/ui/offline_ui_test.dart`.
  - Passi: 1) interruttori salvati e avviso solo alla prima accensione; 2) «Svuota» → area vuota e brani tornati in streaming; 3) interruttore del menu della playlist scrive `offlinePlaylists`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/offline_ui_test.dart test/ui/playlists_screen_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: interruttori presenti e salvati (R-329); avviso all'accensione (R-331); interruttore nel menu della playlist (R-330); sezione con i conteggi e «Svuota» che lascia l'area vuota (R-336).
- [x] 175.6 Testi, backup senza Offline e documento d'area
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt) e semantiche di impostazioni, interruttori e sezione (solo i testi di questa fase; il resto di R-344 chiude nella fase 176), test `test/ui/talkback_labels_test.dart`, `test/services/backup/backup_service_test.dart` (backup senza cartella Offline),
    `../architettura/riproduzione-e-coda.md` (parte «Offline automatico» da «progetto» a ciò che è stato costruito; R-337 resta «Dopo v1»), `../architettura/libreria-e-dati.md` (migrazione fatta), `../feature/feature-offline-e-ripresa.md` (colonna «Fase»).
  - Passi: 1) chiavi in sei lingue; 2) etichette TalkBack; 3) il backup creato non contiene `offline/` e dopo il ripristino `reconcile` toglie le righe senza file; 4) spunte e documenti.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/services/backup test/services/offline test/services/stream` + `flutter analyze`
  - Fatto quando: chiavi in sei lingue e semantiche verificate (R-344, parte di questa fase); backup senza cartella Offline e ripristino pulito (R-345); R-329…R-336 e R-338 con la fase 175, R-337 invariata «Dopo v1».

## Criteri di fine fase
- Tutti i test mirati sopra verdi e CI verde (suite completa).
- Prova adb sul telefono di prova (volume 0): accendere l'automatico con pochi preferiti, aereo → il brano suona; cuore tolto → file sparito; nessun file della libreria toccato (R115).

## Tocca a te
Valutare se il consumo di batteria dell'automatico è accettabile in una giornata normale (piano B del rischio R116: restringere a «solo in carica», decisione nuova) e scegliere il tetto di spazio che vuoi davvero.

## Note di deviazione
