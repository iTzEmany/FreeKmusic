# Fase 189 — Dati dell'utente legati al brano: dalle preferenze al database

## Obiettivo
Romanizzazioni a mano, testi a mano/non sincronizzati, «Da rivedere» scartati/controllati e «Non sono duplicati» passano dalle preferenze a due tabelle con chiave esterna (`track_user_marks`, `not_duplicate_pairs`), così seguono le righe nelle fusioni, nei download e nelle cancellazioni. Doppia scrittura in questa versione (la 1.9.0 trova le preferenze complete), pulizia nella successiva. Il Controllo libreria legge le coppie. Restano fuori: fusione di `handWrittenLyrics` con `lyrics_by_user` (cambio di comportamento: prima un test, poi una decisione).

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §2.1 (tabelle), §2.2 (copia, verifica, rollback, salto di versioni, percorsi esterni), §2.5; `../refactor/audit-completo/rete.md` §3 (`track_user_marks_migration_test`, `not_duplicate_pairs_test`, `retired_keys_test`). Closes F-306 (F-307 parte: elenco `kIdKeyedKeys` classificato; il resto in fase 193).
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (dati per brano al DB), D-861 «Controlli della libreria (F-1006, F-1010)».
Codice: `lib/data/settings/settings_store.dart:493-499,1020-1033`, `lib/data/repositories/duplicate_repository.dart:143-144`, `track_ops.dart:101,118,151`, `track_repository.dart:1351,1377`, `lib/services/backup/backup_service.dart` (`collectUserData`), `restore_service.dart`, `move_apply.dart`, `kMergeSkippedKeys`. Area: `../architettura/libreria-e-dati.md`.

## Task
- [x] 189.1 Tabelle `track_user_marks` e `not_duplicate_pairs` (F-306)
  - File: `lib/data/db/tables.dart` e passo v29 (aggiunta al passo di 188, ripetibile: `CREATE TABLE IF NOT EXISTS`), nuovi repository `track_marks_repository.dart`, `not_duplicate_repository.dart`, `test/data/not_duplicate_pairs_test.dart`.
  - Passi: 1) colonne come nella direzione (romanizzazione, mano, non sincronizzato, scartato, controllato; coppie con `track_a < track_b` e cascata); 2) un gruppo è scartato se tutte le sue coppie lo sono; membro nuovo → ricompare; membro cancellato → resto scartato; 3) `tables.dart` e DB migrato restano uguali (test di uguaglianza).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/not_duplicate_pairs_test.dart test/data/migration_schema_equality_test.dart test/data/migration_chain_test.dart` + `flutter analyze`
  - Fatto quando: test verdi; schema migrato = schema nuovo.
- [x] 189.2 `LegacyIdPrefsImport` (copia verificata, doppia scrittura) (F-306)
  - File: nuovo `lib/data/settings/legacy_id_prefs_import.dart`, `lib/main.dart` (dopo l'apertura di DB e `SettingsStore`, prima di `runApp`), chiave legata al dispositivo `idPrefsImported`, test nuovo `test/data/track_user_marks_migration_test.dart`.
  - Passi: 1) legge le sei chiavi, scarta (e conta nel log) gli id inesistenti, in una transazione sostituisce il contenuto delle tabelle; 2) verifica: conteggi nel DB = voci valide nelle preferenze, solo allora scrive `idPrefsImported = 29` (altrimenti riprova al prossimo avvio, preferenze intatte); 3) da qui letture dal DB e ogni scrittura **nel DB e nelle preferenze**; 4) restore «Sostituisci», trasloco e `applyPendingRestore` tolgono `idPrefsImported` così la copia rigira; 5) la sincronizzazione delle impostazioni le esclude già (id stranieri): un test lo fissa.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/track_user_marks_migration_test.dart test/data/track_marks_in_prefs_test.dart test/services/backup test/services/share/move_apply_test.dart` + `flutter analyze`
  - Fatto quando: conteggi uguali e `idPrefsImported = 29`; ritorno alla 1.9.0 con preferenze intatte (test); ripetibile.
- [x] 189.3 Letture e scritture dal database e Controllo sulle coppie
  - File: `settings_store.dart` (via le sei chiavi dai lettori), `duplicate_repository.dart` (la fusione sposta anche romanizzazione e segni, non solo i testi), `library_check_repository.dart` (legge `not_duplicate_pairs`), `collectUserData` (legge dal DB; formato di `user_data.json` invariato), providers dei testi e di Da rivedere.
  - Passi: 1) un download che crea una riga nuova (`mergeStreamRow`) porta con sé romanizzazione e segni; 2) fusione di duplicati idem; 3) `user_data.json` identico a oggi (fixture 181.5); 4) «Unisci» fonde `romanization`/`handWritten` da `user_data.json` nel DB.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/duplicate_merge_test.dart test/data/library_check_repository_test.dart test/services/backup/user_data_test.dart test/data/track_user_marks_migration_test.dart` + `flutter analyze`
  - Fatto quando: flip del CHAR-DEFECT F-306 (il gruppo scartato non ricompare quando un membro sparisce).
- [x] 189.4 Versione successiva: pulizia delle sei chiavi (F-306)
  - File: `legacy_id_prefs_import.dart` (modalità pulizia: se `idPrefsImported = 29` e la verifica passa ancora, rimuove le sei chiavi e smette la doppia scrittura; la funzione resta come convertitore di ingresso per backup v ≤ 28 e per il trasloco da una 1.9.0), `kRetiredSettingKeys`, test.
  - Passi: 1) pulizia solo dopo verifica riuscita; 2) salto di versioni (es. 1.9 → N+1): import, verifica e pulizia nello stesso avvio; 3) restore e trasloco passano a `LegacyIdPrefsImport` prima di applicare le impostazioni.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/track_user_marks_migration_test.dart test/data/retired_keys_test.dart test/services/backup/backup_fixture_v28_test.dart` + `flutter analyze`
  - Fatto quando: backup `v28_backup.zip` con le sei chiavi ripristinato → dati nel DB e chiavi potate. **Nota**: se N e N+1 escono nello stesso rilascio, questo commit va in una PR a parte dopo il rilascio (in «Tocca a te»).
- [x] 189.5 Documento d'area (F-306)
  - File: `../architettura/libreria-e-dati.md` (tabelle nuove, doppia scrittura, convertitore), `../features.md`.
  - Passi: allineare; `check_docs_links`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documento allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; prova sul Mi A3: aggiornare sopra la 1.9.0 con dati veri di prova e controllare romanizzazioni e «Non sono duplicati».

## Tocca a te
Decidere se N+1 (pulizia, 189.4) esce nello stesso rilascio di N o in uno successivo.

## Note di deviazione
- 189.2: la copia si rifà con `force` quando il passo 29 è appena girato, anche dopo un giro su 1.9.0, che riporta la versione a 28 (D-930). Una chiave col tipo sbagliato fa fallire la copia, che riprova a ogni avvio (D-931). All'apertura si ripara un DB v29 a cui manca un pezzo della v29 (D-936): trovato sul Mi A3, che aveva una build della 188.
- 189.3: ogni notifier tiene un `loaded`, che chi scrive aspetta prima; il secondo parere aspetta i «controllati» (D-932). Romanizzazione e segni a mano seguono il testo nella fusione (D-933). Gruppi oltre 200 membri: si salvano solo le coppie del membro di id più piccolo (D-934). Il ripristino toglie tutte e sei le chiavi del DB sostituito, anticipando una parte di F-307 (D-935). Le coppie passano alla riga tenuta solo nel DB: le chiavi di gruppo nelle preferenze non si riscrivono. Le preferenze si scrivono dopo il commit del DB, e un errore lì si registra solo nel log.
- 189.4: dopo la 1.9.1 (D-901), in una PR a parte. Restore e trasloco non girano `LegacyIdPrefsImport` prima di applicare le impostazioni (il DB è solo in staging): le chiavi arrivano nelle preferenze e l'import dello stesso avvio le copia e le pota; `pruneRetiredSettings` le lascia a lui. Senza chiavi (backup v29+) l'import mette solo il segno: non svuota mai il DB.
- Prova sul Mi A3, aggiornando da un DB v29 di una build della 188: tabelle create all'apertura, coppia (3,93) e 38 segni «controllati» copiati (un id di un brano cancellato scartato), `idPrefsImported = 29`, preferenze invariate, il gruppo «Bohemian» resta nascosto nel Controllo. Le romanizzazioni non sono provate sul telefono, perché sul Mi A3 non ce n'erano.

