# Fase 232 — Esclusione dalle statistiche

## Obiettivo
Un brano si può escludere dalle statistiche e da Highlights dal suo menu e riammettere da un elenco in Statistiche. Gli ascolti restano registrati; Riprendi e Daylist non cambiano. Unico cambio di dati di tutto il piano: schema v30 (`tracks.exclude_from_stats`).

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1506, F-1507). Closes F-1506, F-1507.
Decisioni: «Esclusione dalle statistiche (giro-dicembre)», «Vincoli di giro-dicembre» (v30 è l'unico cambio di dati), D-882/D-926 (brani nascosti fuori dalle statistiche), FE-232 (`recordHistory` globale).
Codice: `lib/data/db/tables/library.dart:44, 83, 130`, `app_database.dart:14` (`kSchemaVersion`), `lib/data/repositories/stats_queries.dart:107, 127, 144, 161-168, 341, 360, 377, 433, 439`, `library_queries.dart:94, 201, 298`, `memory_queries.dart:16`, `backup_merge_tables.dart`, il controllo di sincronizzazione per brano, `TrackMenuHost`, `lib/ui/screens/stats/stats_screen.dart:30`. Area: `../architettura/libreria-e-dati.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/highlights.html` (parte «esclusi» con «Riammetti»).
Rete: `stats_snapshot_characterization_test.dart` di 230.2 (senza esclusi i numeri restano identici).
**Revisione**: la fase tocca dati salvati (migrazione, ripristino del backup, sincronizzazione): il `reviewer` di questa fase è su Opus, come da routine dell'utente.

## Task
- [x] 232.1 Migrazione v30 (F-1506)
  - File: `lib/data/db/tables/library.dart`, `app_database.dart` (`kSchemaVersion` = 30, passo di migrazione), `dart run build_runner build --delete-conflicting-outputs`; nuovo `test/fixtures/db/schema_v30.sql` (o il formato dei fixture esistenti, vedi `schema_v29.sql`), nuovo `test/data/migration_v30_exclude_test.dart`; aggiornare `migration_chain_test.dart`, `migration_schema_equality_test.dart`, `migration_idempotent_test.dart`.
  - Passi: 1) colonna `exclude_from_stats` intero 0/1 predefinito 0; 2) il test parte da `schema_v29.sql`: dopo la migrazione = 0 ovunque, il resto intatto, seconda esecuzione senza effetti; 3) aggiornare i documenti dello schema (area dati) nella 239.
  - Comando mirato: `flutter test test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_idempotent_test.dart test/data/migration_v30_exclude_test.dart` + `flutter analyze`
  - Fatto quando: `kSchemaVersion` = 30 e le quattro suite verdi.
- [x] 232.2 Backup e sincronizzazione (F-1506)
  - File: `backup_merge_tables.dart`, il codice di esportazione/ripristino del backup, il controllo di sincronizzazione per brano (vedi `settings_sync.dart` e il merge per brano); test dei backup esistenti (`test/data/backup_*_test.dart`).
  - Passi: 1) il backup v30 porta la colonna e il ripristino la rimette; 2) un backup v29 si legge sempre (colonna = 0); 3) la sincronizzazione per brano porta il flag come ogni altro dato del brano, regola di conflitto scritta nel commento; 4) un backup v30 su 1.9.0 è già rifiutato (limite noto di handoff), nessun lavoro.
  - Comando mirato: `flutter test test/data/backup` (i file backup esistenti) + `flutter analyze`
  - Fatto quando: andata e ritorno di backup mantiene il flag; il flag di un brano arriva sull'altro dispositivo nel test di sync.
- [x] 232.3 Un solo frammento SQL per tutte le query (F-1506)
  - File: `stats_queries.dart` (frammento condiviso), `library_queries.dart:94, 201, 298`, `memory_queries.dart:16`; test `test/data/stats_queries_test.dart` e `stats_snapshot_characterization_test.dart`.
  - Passi: 1) costante/funzione unica `AND t.exclude_from_stats = 0`; 2) applicarla a ogni query elencata (`listensSinceSql` :107, `playsIn` :144 con join nuovo, periodo per brano :161-168, somma per bucket :341, ore :360, primo ascolto :377, `topArtistsSince` :433 e ripiego su `play_count` :439, top brani, somme per album/artista, riscoperta); 3) Riprendi (`watchLastPlayPerContext`) e Daylist **non** lo usano, con un test che lo prova; 4) test: senza esclusi gli output di 230.2 identici; con 1 escluso cambia solo ciò che lo riguarda.
  - Comando mirato: `flutter test test/data/stats_queries_test.dart test/data/stats_snapshot_characterization_test.dart test/ui/resume_semantics_characterization_test.dart test/services/daylist` + `flutter analyze`
  - Fatto quando: le tre condizioni del punto 4 sono asserzioni verdi.
- [x] 232.4 `watchPeriod` ascolta anche `tracks` (F-1507)
  - File: `stats_queries.dart:127`; test `stats_snapshot_characterization_test.dart` (ribaltare il caso di 230.2).
  - Passi: 1) `readsFrom` include `tracks`; 2) il test: cambiare il flag riemette il periodo con i numeri nuovi.
  - Comando mirato: `flutter test test/data/stats_snapshot_characterization_test.dart test/data/stats_queries_test.dart` + `flutter analyze`
  - Fatto quando: il flusso si riemette dopo la modifica del flag.
- [x] 232.5 Voci nel menu del brano (F-1506)
  - File: `TrackMenuHost` e il repository dei brani (metodo `setExcludeFromStats(ids, value)`), ARB via `scripts/arb_add.py` («Escludi dalle statistiche», «Riammetti nelle statistiche», conferma con «Annulla»); test `test/ui/track_actions_test.dart` (estendere o nuovo).
  - Passi: 1) la voce cambia con lo stato del brano; 2) vale anche per la selezione multipla se il menu di gruppo le offre; 3) messaggio di conferma; 4) 6 lingue, glossario («Riammetti» non «Rimuovi»).
  - Comando mirato: `flutter test test/ui/track_actions_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: scegliere la voce imposta il flag e il brano sparisce dalle statistiche nel test.
- [x] 232.6 Elenco «Esclusi dalle statistiche (N)» in Statistiche (F-1506)
  - File: `lib/ui/screens/stats/stats_screen.dart` (restare sotto i limiti D-873: sezione in un file nuovo `stats_excluded_section.dart`), provider dell'elenco, ARB; test `test/ui/stats_excluded_test.dart`.
  - Passi: 1) sezione in fondo alla schermata, nascosta se N = 0; 2) righe con «Riammetti» (bersaglio ≥ 48dp, etichetta Semantics con il titolo); 3) stile del mockup `highlights.html`; 4) stato vuoto non mostrato.
  - Comando mirato: `flutter test test/ui/stats_excluded_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: escludere un brano lo fa comparire con N giusto; «Riammetti» lo toglie e le statistiche tornano ai numeri di prima.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Suite «Schema» e «Statistiche» di analisi verdi; guardie di 230 verdi; CI verde. Reviewer Opus senza difetti aperti.

## Tocca a te
Sul Redmi (solo l'app, volume 0): aggiornare l'app da una v29 esistente (la migrazione parte da sola) e controllare che Statistiche e brani siano come prima.

## Note di deviazione
- Seconda colonna `tracks.exclude_from_stats_at` nello stesso passo v30: backup e sincronizzazione tengono la modifica più recente (D-1077), altrimenti «Riammetti» tornava escluso alla sincronizzazione dopo.
- `listensSinceSql` (solo Daylist) e `memory_queries.dart` (pulizia, non statistiche) restano senza filtro; i totali di ascolti per album e artista in Libreria usano `CASE` per non nascondere i brani.
- Anche «Un anno fa oggi», il «più ascoltati» di Android Auto e il seguire automatico degli artisti non contano i brani esclusi (stessa query delle statistiche).
- Gli esclusi sono una voce «Esclusi dalle statistiche (N) ›» che apre una schermata propria, come nel mockup (non righe nel corpo delle Statistiche).
