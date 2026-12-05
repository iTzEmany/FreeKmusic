# Fase 188 — Schema v29: indici, cartelle nascoste, guardia

## Obiettivo
Un solo salto di schema da v28 a v29, tutto additivo e ripetibile: due indici FK mancanti (4887 ms → 19 ms misurati), «Rimuovi cartella» che nasconde davvero i brani della cartella (ascolti, statistiche e playlist restano; tornano riaggiungendo la cartella), colonna `plays.context_uuid` per «Riprendi» per uuid, `onUpgrade` in transazione con guardia contro uno schema più nuovo, uguaglianza di schema migrato/nuovo. Le tabelle dei dati per brano sono della fase 189. Restano fuori le colonne solo-scritte (si mostrano o si smette di scriverle, nessuna ricostruzione di tabella).

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §2.1 (SQL v29 e passo F-304; la nota in testa al documento prevale: i brani **nascosti**, stato distinto da `missing`), §2.3 (transazione, guardia, uguaglianza), §2.4 (ritorno a un APK vecchio, salti); `../refactor/audit-completo/rete.md` §2 B (8-12) e §3. Closes F-305, F-304, F-309, F-313, F-312.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (schema v29 senza perdite), D-882 «Rimuovi cartella»: cosa succede ai brani (F-304), D-892 «Database più nuovo aperto da una versione vecchia» (rifiuto con messaggio chiaro dalle prossime versioni).
Codice: `lib/data/db/app_database.dart:12` (`kSchemaVersion`), `lib/data/db/tables.dart`, `lib/data/repositories/folder_*`, `library_scanner.dart`, `plays`. Area: `../architettura/libreria-e-dati.md` (Trappole: regola «nessuna colonna futura NOT NULL senza default»).

## Task
- [x] 188.1 Indici FK e passo v29 (ripetibile) (F-305)
  - File: `lib/data/db/tables.dart` (`@TableIndex` su `playlist_import_items(track_id)` e `podcast_episodes(track_id)`), `lib/data/db/app_database.dart` (`kSchemaVersion = 29`, passo `from < 29` con `IF NOT EXISTS`), `dart run build_runner build --delete-conflicting-outputs`.
  - Passi: 1) indici; 2) `kSchemaVersion` a 29 con il passo che controlla `PRAGMA table_info` prima di ogni ALTER; 3) aggiornare `schema_v28.sql`/snapshot: il test 181.3 fallisce per le sole voci attese (flip voluto); 4) misura: cancellare un brano con 5000 voci di import va da ~4887 ms a pochi ms.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/migration_test.dart test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_idempotent_test.dart test/data/schema_v28_snapshot_test.dart` + `flutter analyze`
  - Fatto quando: da 14/19/20/24/25/28 si arriva a v29 con dati intatti riga per riga e schema uguale a un DB nuovo; `onUpgrade` due volte senza errori.
- [x] 188.2 `onUpgrade` in transazione e guardia dello schema più nuovo (F-309)
  - File: `lib/data/db/app_database.dart`, messaggio in ARB (6 lingue) e schermata d'errore all'avvio, test `test/data/migration_guard_test.dart`.
  - Passi: 1) corpo di `onUpgrade` dentro `transaction`; 2) se `from > to` l'app **rifiuta** di aprire con un messaggio chiaro («reinstalla la versione nuova o ripristina un backup»), senza toccare il file (decisione dell'utente; la 1.9.0 già pubblicata non cambia); 3) regola scritta in `libreria-e-dati.md`: nessuna colonna futura `NOT NULL` senza default; 4) un kill a metà lascia lo schema vecchio intatto (test con eccezione al passo N).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/migration_guard_test.dart test/data/migration_test.dart test/data/migration_idempotent_test.dart` + `flutter analyze`
  - Fatto quando: DB con `user_version` 30 → schermata di rifiuto, file invariato (hash uguale prima e dopo).
- [x] 188.3 «Rimuovi cartella» nasconde i brani (F-304)
  - File: repository delle cartelle (stessa transazione: `DELETE FROM folders` + `UPDATE tracks SET folder_id = NULL, missing = 1 WHERE kind = 0 AND folder_id = ?`, o stato dedicato `hidden_by_folder` se serve distinguerlo da `missing`: scelta documentata nella nota di deviazione), viste di libreria e categoria «mancanti» del Controllo (fase 183: `missing = 1 AND folder_id IS NOT NULL`), `library_scanner.dart` (riaggiungere la cartella aggiorna `folder_id` e riporta `missing = 0` anche per percorsi già presenti), passo di dati v29 per le righe già orfane (la cartella registrata più lunga che contiene il percorso, altrimenti staccata), `test/data/folder_remove_test.dart` (ribalta `folder_remove_characterization_test`).
  - Passi: 1) transazione unica; 2) staccate escluse dalle viste e dal Controllo; playlist, ascolti, preferiti intatti; 3) riaggiungere la cartella le riporta con lo storico; 4) passo per le righe orfane **anche per il passato** (domanda aperta 5 della direzione: sì); 5) testo di conferma che nomina la conseguenza; i file non si toccano mai.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/folder_remove_test.dart test/data/folder_remove_characterization_test.dart test/data/library_queries_test.dart test/data/migration_chain_test.dart` + `flutter analyze`
  - Fatto quando: flip del CHAR-DEFECT F-304 nello stesso commit; nessuna riga cancellata; round-trip rimuovi/riaggiungi conserva storico e playlist.
- [x] 188.4 `plays.context_uuid` e colonne solo scritte (F-313, F-312)
  - File: `tables.dart` (`context_uuid TEXT NULL`), scrittura degli ascolti di playlist, «Riprendi» (cerca per uuid poi per nome), elenco delle colonne mai lette.
  - Passi: 1) nuovi ascolti scrivono l'uuid; nessun riempimento retroattivo; 2) «Riprendi» dopo un rinomina funziona; 3) per ogni colonna solo scritta (F-312): mostrarla o smettere di scriverla, senza ricostruire tabelle.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/track_repository_test.dart test/providers/resume_test.dart test/data/migration_chain_test.dart` + `flutter analyze`
  - Fatto quando: rinominare una playlist non rompe «Riprendi»; colonne solo-scritte censite in `libreria-e-dati.md`.
- [x] 188.5 Prova di ritorno e documento d'area
  - File: `../architettura/libreria-e-dati.md` (F-911 comincia qui: `kSchemaVersion` 29, righe 26/27/28/29 nella tabella versioni, «Tabelle registrate»), `../99-rischi-e-fallback.md` solo se un rischio cambia.
  - Passi: 1) Mi A3: installa l'APK `v1.9.0` sopra un DB v29 e poi di nuovo il nuovo: tutto riappare, brani nascosti visibili alla 1.9.0 come mancanti (accettato); 2) Redmi solo l'app; 3) documento d'area allineato.
  - Comando mirato: `python3 scripts/check_docs_links.py`; prova adb
  - Fatto quando: ritorno avanti 28 → 29 senza perdite; documento d'area a v29.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; backup `v14` e `v28` ripristinabili con «Sostituisci» e «Unisci».

## Tocca a te
Sulla libreria vera: rimuovere e riaggiungere una cartella e controllare che ascolti e playlist restino.

## Note di deviazione
- 188.1: misura in memoria con 5000 voci di import: cancellare un brano va da 5 a 6 ms, perché il caso singolo era già veloce; cancellarne 1000 va da 465 a 43 ms. I 4887 ms dell'audit non si riproducono su un DB in memoria. Il passo 29 scrive `user_version` nella stessa transazione (D-924).
- 188.2: sopra il rifiuto con messaggio c'è anche «Ripristina da backup», che prepara il ripristino completo al prossimo avvio. Ogni altro errore di apertura mostra una schermata generica invece di una finestra vuota (D-925, D-929).
- 188.3: stato dedicato `hidden_by_folder`, insieme a `missing = 1` così la 1.9.0 li vede come non trovati. Gli orfani sono anche le righe con un `folder_id` pendente lasciato dalla 1.9.0 (D-923). Le cartelle annidate passano i brani alla cartella più lunga rimasta, e una cartella riaggiunta riporta subito i suoi brani (D-928). Mentre la cartella è tolta, i brani nascosti escono anche da cronologia e statistiche, come i non trovati (D-926). Lasciati: il cambio di maiuscole nel percorso su Linux e i percorsi NFD.
- 188.4: l'uuid della playlist non si salva con la coda: dopo un riavvio, i nuovi ascolti di quella coda hanno solo il nome. Le colonne solo scritte non si scrivono più: `podcasts.language`, `radio_stations.last_ok_at`, `followed_artists.last_error` (D-927).
- 188.5: andata e ritorno sul Mi A3 con un APK debug della v1.9.0 compilato dal tag (gli APK di release hanno un'altra firma). v28 (166 brani, 5 playlist, 178 ascolti) → v29 → 1.9.0, che apre il DB senza errori e riporta `user_version` a 28 → di nuovo v29: conteggi identici, nessun errore di colonna doppia. Il nascondere per cartella non è provato sul telefono, perché il selettore di cartelle di sistema ignora i tocchi via adb: resta nel «Tocca a te». Redmi: installazione pulita a v29 e avvio fino all'onboarding, poi app rimossa.

