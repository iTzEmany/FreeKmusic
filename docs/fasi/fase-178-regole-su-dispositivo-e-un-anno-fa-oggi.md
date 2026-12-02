# Fase 178 — Regole su dispositivo e «Un anno fa oggi»

## Obiettivo
Le playlist intelligenti hanno i campi «scaricato qui», «solo in streaming», «offline» e «presente su / non presente su <dispositivo>» (dai tuoi dispositivi fidati, con un inventario scambiato a ogni sincronizzazione);
la Home ha la riga «Un anno fa oggi» con i brani ascoltati nel periodo negli anni passati, con il tasto per suonarli. Restano fuori: inviare i brani «non presenti su <dispositivo>» (si usa «Invia» di oggi), le regole nuove nel sync (le intelligenti non si sincronizzano). Idee I-14, I-16.

## Riferimenti
Requisiti R-359…R-366 in `../feature/feature-libreria-e-regole.md` (R-365 e R-366 chiudono qui per campi delle regole e riga Home, il resto è nella 177). Dipende dalla fase 175 (tabella `offline_files` per «offline» e «solo in streaming»).
Decisioni del kickoff del 30/11: D-796 (Regole «su questo dispositivo» (I-14)), D-797 («Un anno fa oggi» (I-16)), D-802 (Architettura dei pacchetti A-E: inventario in `device_inventories`/`device_tracks`, migrazione 28, `su:<deviceId>` mostrata col nome), D-798 (Dettagli del pacchetto Offline e ripresa).
Architettura: `../architettura/libreria-e-dati.md` § «Libreria e regole (I-12, I-13, I-14, I-16) — progetto» (parti «Regole», «Inventario», «Un anno fa oggi») e § «Rimandi dal kickoff del 30/11 (schema)»; `../architettura/sync-backup-jam.md` § «Rimandi dal kickoff del 30/11» (inventario). Rischi R122, R126, R128 in `../99-rischi-e-fallback.md`.
**Schema**: una migrazione, prevista **28** (dopo 26 Podcast e 27 Offline; il numero vero è il successivo a `kSchemaVersion` quando la fase parte): `device_inventories(device_id TEXT PK, name TEXT, updated_at INT, total INT)` e `device_tracks(device_id TEXT, track_id INT REFERENCES tracks ON DELETE CASCADE, PRIMARY KEY(device_id, track_id))`.
Codice: `lib/services/library/rules/` (`rule_ast.dart` con `RuleFlagKind`/`RuleField`, `rule_parser.dart`, `rule_sql.dart`), `smart_playlist_editor.dart`, `SmartPlaylistRepository.watchByRules`, `buildSyncRouter` (`lib/services/share/sync_routes.dart`), `SyncClient`, `TrustedDevices`,
`TrackResolver` (`lib/services/backup/track_resolver.dart`, D-779, pareggio = nessuno, R95), `kMaxSyncItems`, `TrackRef` (`user_data.dart`), `PlayHistoryRepository`, tabella `plays` (indice `plays_at`), `lib/ui/screens/home/home_bottom_rows.dart` (`_MonthBlock`), `home_blocks.dart`.

## Task
- [x] 178.1 Migrazione: `device_inventories` e `device_tracks`
  - File: `lib/data/db/tables.dart`, `lib/data/db/app_database.dart` (`kSchemaVersion` successivo, passo `if (from < N)`), codice generato, test `test/data/migration_test.dart` e `test/services/backup/restore_service_test.dart`.
  - Passi: 1) tabelle additive con `ON DELETE CASCADE` sulle righe di `device_tracks`; 2) `build_runner`; 3) le due tabelle non entrano nel backup utente né nel sync (sono una cache locale); 4) un backup fatto prima si ripristina.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/migration_test.dart test/services/backup` + `flutter analyze`
  - Fatto quando: test verdi: DB della versione precedente aggiornato con tabelle vuote; ripristino di un backup precedente riuscito; cancellando un brano le sue righe `device_tracks` spariscono.
- [x] 178.2 Campi locali: «scaricato qui», «solo in streaming», «offline»
  - File: `rule_ast.dart` (tre `RuleFlagKind`: `downloadedHere` = `kind = 0 AND missing = 0`, `streamOnly` = `kind = 2` senza riga in `offline_files`, `offline` = `kind = 2` con riga in `offline_files`), `rule_parser.dart`, `rule_sql.dart`, `smart_playlist_editor.dart` (voci nuove),
    test `test/services/library/rule_parser_test.dart`, `rule_sql_test.dart`, `rule_fields_test.dart` (casi nuovi) e `test/ui/smart_playlists_test.dart`.
  - Passi: 1) testo canonico con andata e ritorno; 2) i nomi nuovi non collidono con quelli di oggi: le regole salvate prima leggono uguale (R-362, R128); 3) `watchByRules` osserva anche `offline_files`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library test/ui/smart_playlists_test.dart test/ui/smart_playlist_screen_mix_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: ciascun campo dà i brani giusti su un DB di prova, il testo canonico fa andata e ritorno (R-359); regole salvate prima → stesso testo e stesso risultato, test di oggi sulle regole senza modifiche (R-362, parte regole; R-366).
- [x] 178.3 Inventario: rotta, client e salvataggio
  - File: `lib/services/share/sync_routes.dart` (rotta fidata `GET /sync/inventory`, solo `isMine`: `{v: 1, at, tracks: [TrackRef]}` dei brani `kind` 0 presenti e non nascosti, al massimo `kMaxSyncItems`), `lib/services/share/sync_client.dart` (`SyncClient.inventory()` → null su 404),
    nuovo `lib/data/repositories/device_inventory_repository.dart` (riscrive in una transazione le righe di quel dispositivo; i brani che qui non ci sono si scartano), chiamata alla fine di ogni sync verso un `mine`, rimozione delle righe di un dispositivo tolto dai fidati, `TrackResolver` (criterio di «Continua qui»),
    test nuovi `test/services/share/sync_inventory_test.dart` (due nodi in memoria) e `test/data/device_inventory_repository_test.dart`.
  - Passi: 1) nessuna modifica a `/sync/playlists`, `/sync/collections`, `/sync/texts`, `/sync/want`; 2) nodo vecchio senza la rotta → sync riuscita, nessun inventario (D-07); 3) risoluzione con pareggio = nessuno; 4) misura del tempo su 20000 `TrackRef` (R126).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/data/device_inventory_repository_test.dart test/providers/share_hub_settings_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: inventario ricevuto e salvato; brano uguale con percorso diverso riconosciuto (R-361); nodo senza la capacità → sync riuscita, nessun inventario (R-362); 20000 voci risolte entro la soglia scelta nel test (R126); i test di sync, offerte e Jam di oggi verdi senza modifiche.
- [x] 178.4 Campi «presente su / non presente su» e editor
  - File: `rule_ast.dart` (`RuleField.device`, etichetta canonica `su`), `rule_sql.dart` (`CASE WHEN EXISTS(SELECT 1 FROM device_inventories WHERE device_id = ?) THEN EXISTS(SELECT 1 FROM device_tracks d WHERE d.device_id = ? AND d.track_id = t.id) ELSE NULL END`: mai sincronizzato → né `su:X` né `-su:X` danno brani),
    `smart_playlist_editor.dart` (propone i nomi dei dispositivi `mine` da `TrustedDevices`, mostra «aggiornato il <data>» da `updated_at` e «non ancora sincronizzato»), `watchByRules` osserva le due tabelle nuove, test nuovi in `test/services/library/` e `test/ui/smart_playlists_test.dart`.
  - Passi: 1) la regola salva l'id del dispositivo e mostra il nome; 2) un dispositivo rinominato o tolto dai fidati non rompe la regola salvata (mostra l'id o «dispositivo sconosciuto», nessun brano); 3) la playlist si aggiorna quando arriva un inventario.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library test/ui/smart_playlists_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: inventario finto di B con 2 brani su 5 → «non presente su B» dà gli altri 3 (R-360); mai sincronizzato → messaggio «non ancora sincronizzato» e nessun brano né per `su` né per `-su`, data «aggiornato il …» dopo la sync (R-361); editor con i nomi dei `mine`.
- [x] 178.5 «Un anno fa oggi»
  - File: `PlayHistoryRepository.yearAgo(DateTime now)` (per ogni anno passato dal primo ascolto la finestra locale `[giorno − 3, giorno + 4)` calcolata in Dart, una query con intervalli in OR su `played_at`, join a `tracks` con `kind = 0` non sparite e non nascoste, raggruppate per anno, ordinate per ascolti nel periodo; gruppo con almeno 5 brani),
    provider con la data locale come chiave (cambia a mezzanotte) in `lib/providers/`, riga in `lib/ui/screens/home/home_bottom_rows.dart` dopo `_MonthBlock` («1 anno fa», «2 anni fa»; tasto «suona» = `playFromList` nell'ordine mostrato; la riga solo se c'è un gruppo),
    test nuovi `test/data/year_ago_test.dart` (con `nowMsOverride`) e `test/ui/year_ago_row_test.dart`.
  - Passi: 1) fine mese, fine anno e 29 febbraio gestiti da `DateTime`; 2) brani in streaming esclusi (D-83); 3) gli ascolti degli altri dispositivi `mine` ci sono già (`GET /sync/collections`, ultimi 20000): nessuna rotta nuova; 4) blocchi della Home di oggi invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/year_ago_test.dart test/ui/year_ago_row_test.dart test/data/home_sections_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test con orologio finto verdi: ascolti del 28/11/2025 e 1/12/2024 → due gruppi; 4 brani → nessun gruppo; brano in streaming escluso (R-363); tocco su «suona» → coda con i brani del gruppo nell'ordine (R-364).
- [x] 178.6 Testi, regressioni e documento d'area
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt) e semantiche dei campi delle regole e della riga Home, test `test/ui/talkback_labels_test.dart`, `../architettura/libreria-e-dati.md` (parti «Regole», «Inventario», «Un anno fa oggi» da «progetto» a costruito, migrazione 28 fatta),
    `../architettura/sync-backup-jam.md` (rotta `/sync/inventory` costruita), `../feature/feature-libreria-e-regole.md` (colonna «Fase» R-359…R-366).
  - Passi: 1) chiavi in sei lingue; 2) etichette TalkBack; 3) test di oggi su regole e blocchi della Home senza modifiche ai casi esistenti; 4) spunte.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/services/library test/ui/home_screen_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: chiavi in sei lingue e semantiche verificate (R-365); test di oggi su regole e Home verdi senza modifiche ai casi esistenti (R-366); R-359…R-366 con la fase 178.

## Criteri di fine fase
- Test mirati verdi e CI verde (suite completa, incluso il job di migrazione).
- Prova a due dispositivi (Linux + telefono di prova via adb, volume 0): dopo una sync la regola «non presente su <altro>» dà i brani attesi.

## Tocca a te
Guardare sul telefono vero che «Un anno fa oggi» mostri periodi che riconosci e che la regola «non presente su <dispositivo>» corrisponda a ciò che hai davvero.

## Note di deviazione
- **Backup (178.1, passo 3 non rispettato)**: le due tabelle del dispositivo viaggiano nella copia completa del DB (`VACUUM INTO`) come `offline_files`; non c'è un gancio per escluderle. Correzione per entrambe rimandata, annotata in `docs/prossimi-lavori.md`.
- **20000 `TrackRef` (178.3)**: il confronto gira sul thread UI: misurati 240 ms di scrittura + 535 ms di resolver su desktop; soglia 5 s.
- **R-362**: i vecchi testi `su:xyz` (prima testo libero) ora significano il campo dispositivo. Fuzz differenziale di 20000 testi senza le parole nuove: nessuna differenza.
- **Parole fra virgolette**: le parole dei flag fra virgolette restano testo al nuovo salvataggio (risolve anche `"preferiti"`).
- **178.5**: l'esempio con oggi = 2/12 non rientra nella finestra `[giorno − 3, giorno + 4)`; il test usa oggi = 1/12. La Home aggiorna la riga con `albumsProvider` come segnale.
- **Migrazione 28**: l'indice del dispositivo usa `CREATE INDEX IF NOT EXISTS`.
- **178.6**: il tasto «Riproduci» dei blocchi «N anni fa» ha un nome parlato col periodo (`SectionHeader.actionSemantics`, chiave `homeYearsAgoPlay`).
- **Prova a due dispositivi**: prova a due dispositivi (Linux isolato «ZZLinux» + Mi A3, entrambi «miei»): prima della sync «non ancora sincronizzato» e nessun brano per su/-su; dopo, su:ZZLinux = i 3 file di prova in comune, -su = gli altri 96; «aggiornato il 2 dic 2026»; revoca → tabelle vuote; campi locali 87/14/0 uguali al DB; «Un anno fa oggi» con ascolti vecchi sincronizzati: 1, 3, 4, 6 anni fa (2 anni con 4 brani assente), bordi della finestra giusti; migrazione 27→28 sul DB vero del Mi A3 riuscita (integrità ok, 150 brani, 4 playlist, 165 ascolti invariati).
- **Correzioni dal breaker (3 bassi)**: l'inventario si salva solo all'applicazione del piano (non con «Annulla»); l'intestazione della smart playlist mostra il nome del dispositivo al posto di `su:<id>`; una regola su un dispositivo mai sincronizzato mostra «non ancora sincronizzato» al posto di «Nessun brano».
