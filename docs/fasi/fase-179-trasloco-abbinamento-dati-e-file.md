# Fase 179 — Trasloco: abbinamento, dati e file

## Obiettivo
Dal dispositivo vecchio al nuovo, in LAN e senza cloud: abbinamento con il PIN di oggi, poi libreria, impostazioni non legate al dispositivo, temi, podcast e tutti i file audio passano e i brani del nuovo puntano ai nuovi percorsi.
Nuovo vuoto → sostituisce tutto; nuovo con brani → «Sostituisci» o «Unisci». Il vecchio non cambia. Restano fuori (fase 180): ripresa dopo un'interruzione, servizio in primo piano, avanzamento completo e riepilogo;
fuori perimetro: trasloco via internet, scelta delle cartelle, svuotare il vecchio. Idea I-15.

## Riferimenti
Requisiti R-367…R-373, R-377, R-379 in `../feature/feature-trasloco.md` (R-374…R-376, R-378, R-380 nella fase 180). Decisioni del kickoff del 30/11: D-799 (Trasloco (I-15)), D-801 (Aspetto del trasloco (I-15)), D-802 (Architettura dei pacchetti A-E: file audio in HTTP con gettone, libreria e backup in HTTPS fidato, `sha256` mentre si serve).
Architettura: `../architettura/sync-backup-jam.md` § «Trasloco (I-15) — progetto» e `../architettura/piattaforme.md` § «Rimandi dal kickoff del 30/11 (Android)». Rischi R130…R132, R134…R137 in `../99-rischi-e-fallback.md`.
**Specifica visiva**: mockup A «Procedura a passi» approvato, `../mockups/trasloco/a-procedura/index.html` (schermate intere con barra di fase a quattro tratti e un pulsante principale chiaro in basso; desktop come pannello centrale). Token approvati (D-730), nessuno nuovo; icone dal set dell'app.
Nessuna migrazione del DB, formato del backup invariato (D-280, D-319). Chiave nuova `moveOfferSeen` (in `kDeviceBoundKeys`). Cartella di lavoro `<appSupportDir>/move/` fuori dal backup.
Vincoli: rotte nuove **solo** sotto `/move`, capacità `move: 1` nel JSON di `/hello` senza toccare le chiavi di oggi, nessun cambiamento a sync, «Invia», Jam, «Continua qui» (R130, D-07).
Codice: `lib/services/backup/backup_service.dart` (`createBackup`), `restore_service.dart` (`stageFullRestore`, `applyPendingRestore`, `mergeBackup`, D-680, D-546), `lib/services/share/` (`offer_node.dart` `/hello`, `pairing.dart`, `pairing_client.dart`, `trusted_devices.dart`, `lan_client.dart`, `_secureRoutes` e `_localOnly` in `lib/providers/share_hub.dart`),
`/jam/<sid>/file/<n>` come modello del flusso in chiaro, `kDeviceBoundKeys`, `disk_space.dart` (margine D-84), `publishesToMediaStore`, `track_resolver.dart`, scansione delle cartelle (`library_scanner`), flavor lite/full.

## Task
- [x] 179.1 Capacità, manifest e avvio del passaggio
  - File: `lib/services/share/offer_node.dart` (chiave `move: 1` in `/hello`), nuovi `lib/services/share/move_manifest.dart` (righe `kind` 0 presenti e non nascoste più i file delle puntate scaricate: indice, cartella come indice in `folders`, percorso relativo, dimensione, `sha256` se noto) e `lib/services/share/move_routes.dart`
    (`POST /move/start`: dialogo sul vecchio «Mandare tutto a <nome>?», segna il nuovo `mine`, crea gettone casuale, risponde `{token, schemaVersion, appVersion, flavor}`; `GET /move/manifest`), montaggio in `_secureRoutes` (`share_hub.dart`) con chiamante fidato e `isMine`,
    `lib/services/share/move_client.dart` (solo `start` e `manifest`), test nuovo `test/services/share/move_routes_test.dart` con due nodi in memoria.
  - Passi: 1) abbinamento col PIN di oggi, dopo `start` i due sono `mine` l'uno dell'altro; 2) `schemaVersion` del vecchio maggiore di quello del nuovo → stop «Aggiorna l'app su questo dispositivo» **prima** di copiare (R132); 3) nodo senza la capacità → messaggio «Aggiorna l'app per il trasloco», nessun errore; 4) nessun percorso del manifest esce dalle cartelle della musica e dei podcast; il manifest non elenca `stream_cache`, `offline/`, `trash/`, `better/`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_routes_test.dart test/services/share test/providers/share_hub_settings_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: PIN giusto → abbinati e `mine`, PIN sbagliato → rifiutato e nulla passa (R-368); nodo senza `move` → messaggio e nessun errore (R-379); schema più nuovo → stop prima di ogni copia (R132); manifest senza i file esclusi (R-372, parte file);
    i test esistenti di sync, offerte e Jam verdi **senza modifiche**, `git diff` non tocca rotte esistenti né `discovery.dart` (R-379, R130).
- [x] 179.2 Servire dati e file: zip, `sha256`, gettone
  - File: `move_routes.dart` (`GET /move/backup` = zip di `createBackup` scritto in una cartella temporanea del vecchio, nessuna scrittura nel suo DB; `GET /move/sha/<n>`; file audio in HTTP sul nodo in chiaro `GET /move/<token>/file/<n>` sul modello di `/jam/<sid>/file/<n>`, solo indirizzi locali `_localOnly`),
    gettone casuale valido solo per quel passaggio e che scade con «Annulla», a fine trasloco o dopo 12 h, `sha256` calcolato mentre si serve (o letto da `tracks.sha256`), test `test/services/share/move_serving_test.dart`.
  - Passi: 1) manifest e zip solo su HTTPS fidato, file in HTTP col gettone (R137); 2) gettone sbagliato o scaduto → 403/404; 3) lo zip è quello di «Esporta backup» senza `kDeviceBoundKeys`, chiavi segrete (D-255), fidati; 4) nessun nome ricevuto esce dalla radice (guardie di `stageFullRestore`); 5) il vecchio è solo letto: confronto `sha256` di DB e file prima e dopo.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_serving_test.dart test/services/share test/services/backup` + `flutter analyze`
  - Fatto quando: test verdi: zip identico a quello di «Esporta backup» e senza fidati, chiavi segrete e chiavi legate al dispositivo (R-369, R-372); gettone sbagliato o scaduto rifiutato (R137); `sha256` dell'impronta servita = quello del file; DB e file del vecchio identici dopo il passaggio (R-377).
- [x] 179.3 Copia dei file sul nuovo e controllo dello spazio
  - File: `move_client.dart` (copia in serie dei file in `<radiceMusica>/<cartella>/<relPath>.part`, impronta calcolata mentre si scrive e confronto con `/move/sha/<n>`, poi `rename`; su Android pubblicazione via MediaStore come i download, `publishesToMediaStore`),
    controllo dello spazio (somma dei file + 500 MB, D-84, `disk_space.dart`, ricontrollo prima di ogni file, R134), regola delle cartelle (una sola → radice della musica; più cartelle → una sottocartella per ciascuna col nome del vecchio, doppioni con suffisso), test nuovo `test/services/share/move_copy_test.dart` con trasporto e spazio finti.
  - Passi: 1) spazio insufficiente → messaggio con i due numeri e nulla copiato (R-371); 2) file illeggibile sul vecchio o hash diverso → saltato col motivo, copia dei successivi; 3) nomi sanificati solo se il sistema li rifiuta (R11, R135) con il motivo registrato; 4) il giornale di ripresa è della fase 180: qui basta il risultato per file (copiato / saltato con motivo).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_copy_test.dart test/services/share` + `flutter analyze`
  - Fatto quando: test verdi: 3 file in 2 cartelle → stessi file e cartelle sul nuovo con `sha256` uguali (R-370); 10 GB da copiare e 8 GB liberi → messaggio con i due valori e nulla copiato (R-371); file corrotto in viaggio → saltato e non lasciato nella libreria.
- [x] 179.4 Applicare i dati: nuovo vuoto, «Sostituisci» o «Unisci», rimappa dei percorsi
  - File: nuovo `lib/services/share/move_apply.dart` (nuovo vuoto = nessuna riga `kind` 0 → `stageFullRestore` dello zip, poi **rimappa nello staging** del prefisso della cartella del vecchio in `folders.path` e `tracks.path` verso quella del nuovo, puntate nella cartella dei podcast del nuovo, marcatore `ready` scritto per ultimo, riavvio D-680;
    nuovo con brani → «Sostituisci» come sopra oppure «Unisci»: prima la scansione delle cartelle copiate, così `TrackResolver` trova i file, poi `mergeBackup` che non cancella nulla, R136), test nuovi `test/services/share/move_apply_test.dart` e `test/services/backup/restore_service_test.dart` (caso rimappa).
  - Passi: 1) rimappa su un sqlite di prova (una e più cartelle, Windows → Android) con il DB precedente che resta `codecore.sqlite.before-restore` (R131, R24); 2) il nuovo tiene i propri fidati (compreso il vecchio appena abbinato) e nessuna chiave segreta; 3) nessun file di `offline/`, cache o cestino (R-372).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_apply_test.dart test/services/backup test/data/migration_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: nuovo vuoto → nessuna domanda, tutto sostituito, brani suonabili dai nuovi percorsi; nuovo con 5 brani → «Unisci» dà 5 brani + quelli del vecchio e playlist/ascolti risolti (R-373, R136); dopo il trasloco playlist, preferiti, ascolti, iscrizioni e temi del nuovo = quelli del vecchio (R-369);
    il nuovo non ha i fidati del vecchio (tranne il vecchio), né chiavi, né Offline né cache (R-372); rimappa corretta in tutti i casi di prova (R131).
- [x] 179.5 Interfaccia come il mockup A: proposta, ruoli e passi
  - File: nuovo `lib/ui/screens/move/` (proposta «Vieni da un altro dispositivo?» al primo avvio con «Salta» e `moveOfferSeen`; ruoli «Manda da qui» / «Ricevi qui»; abbinamento col PIN; scelta «Sostituisci» / «Unisci»; messaggio «Aggiorna l'app per il trasloco»; stati di spazio insufficiente), `lib/providers/move_providers.dart` (stato e azioni),
    voce «Trasloco» nelle impostazioni, ARB in `lib/l10n/` (it/en/de/es/fr/pt), test widget nuovo `test/ui/move_ui_test.dart`.
  - Passi: 1) schermate intere con barra di fase a quattro tratti e pulsante principale in basso, desktop come pannello centrale; 2) dialogo sul vecchio «Mandare tutto a <nome>?»; 3) nessun token di colore nuovo; 4) confronto a occhio con il mockup A (screenshot a 360 e 1440).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/move_ui_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: primo avvio → proposta, «Salta» → non ricompare, voce «Trasloco» nelle impostazioni con i due ruoli (R-367); nuovo con 5 brani → dialogo «Sostituisci»/«Unisci», nuovo vuoto → nessuna domanda (R-373); nodo senza la capacità → «Aggiorna l'app per il trasloco» (R-379); screenshot a 360 e 1440 senza differenze di struttura dal mockup A.
- [x] 179.6 Prova a due nodi, regressioni e documento d'area
  - File: nuovo `test/services/share/move_end_to_end_test.dart` (due nodi in memoria: abbinamento → manifest → copia → zip → applicazione), `../architettura/sync-backup-jam.md` (sezione «Trasloco … — progetto» → costruito per abbinamento, dati e file; la parte ripresa/servizio resta «progetto» fino alla 180),
    `../architettura/piattaforme.md`, `../feature/feature-trasloco.md` (colonna «Fase» = 179 per R-367…R-373, R-377, R-379).
  - Passi: 1) confronto `sha256` del vecchio prima e dopo; 2) test esistenti di offerte, sync, Jam e «Continua qui» fra i mirati senza modifiche (R130); 3) spunte e documenti.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_end_to_end_test.dart test/services/share test/providers/share_hub_settings_test.dart test/services/backup` + `flutter analyze`
  - Fatto quando: test di fine a fine verdi (R-369, R-370, R-377); nessuna regressione nei test di rete esistenti; documenti aggiornati.

## Criteri di fine fase
- Test mirati verdi e CI verde (suite completa).
- Prova adb a due dispositivi (Linux avviato dall'agente + telefono di prova, volume 0, solo l'app e mai i file già presenti sul Redmi, D-502): trasloco di una libreria di prova nei due versi; il vecchio invariato.

## Tocca a te
Provare un trasloco vero fra i tuoi due dispositivi solo dopo la fase 180 (qui manca ancora la ripresa dopo un'interruzione).

## Note di deviazione

- **179.5 rispetto al mockup A** (scelte di semplicità): il dispositivo si sceglie dall'elenco e si usa il dialogo del PIN già esistente (niente schermata di abbinamento propria); i ruoli sono due schede («Manda da qui» / «Ricevi qui»); nessuna schermata di riepilogo Dati/File/Non passa (solo conteggi e righe dei file saltati, fino a 50); il vecchio mostra solo un testo di attesa; i motivi di salto sono mostrati non tradotti (nome dell'enum o nota della copia).
- **Debito noto (180)**: l'impronta `sha256` e la scrittura dei file copiati girano sull'isolate dell'interfaccia (l'avanzamento è limitato a un aggiornamento ogni 250 ms); con file molto grandi l'interfaccia può scattare. Da spostare in un isolate di lavoro insieme alla ripresa.
- **179.6**: la prova a due nodi (`move_end_to_end_test.dart`) confronta i file del vecchio con `sha256` e il suo DB riga per riga (il DB di prova è in memoria, non un file), non il file `.sqlite` byte per byte.
