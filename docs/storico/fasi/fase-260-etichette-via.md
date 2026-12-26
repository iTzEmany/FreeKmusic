# Fase 260 — Etichette via del tutto (schema 32)

## Obiettivo
Le Etichette spariscono dall'app e dal database: schermata, pulsanti, campo nelle regole, ricerca, testi e le tabelle `user_tags` e `track_tags`. I backup vecchi e i dispositivi 1.8.0-1.9.2 continuano a funzionare; niente altro cambia.

## Riferimenti
Chiude F-1665, F-1666, F-1676, F-1677, F-1679, F-1680, F-1871, F-1872, F-1873.
Piano: `../../refactor/libreria-e-ricerca/analisi.md` («Rete» n. 1, «Correzioni ai reperti» 1 e 2). F-1667..F-1675 non si fanno come scritti.
Decisioni: «Etichette: via del tutto (libreria-e-ricerca)»; D-892 (un'app vecchia non apre un database più nuovo); D-668 (le etichette non hanno segni di cancellazione).
Mockup: nessuno. Area: `../../architettura/libreria-e-dati.md`, `../../architettura/sync-backup-jam.md`.
Codice: elencato nei task. **Ricontrolla i numeri di riga**; conta il simbolo.
Regole: file ≤ 600 righe, `build` ≤ 150; errori con `AppLog`; testi nelle 6 lingue.

**Non toccare, hanno nomi simili**: i tag dentro i file audio (`SafeTagWriter`, `lib/providers/tag_backup_providers.dart`, testi `tagBackup*`, `tagsNoWrite*`, `tagsAlsoInFile`, `tagsFileWriteFailed`, `tagsLibraryOnly`, `tagReason*`, `recogSrcTags`), `radio_stations.tags`, `CleanQuery.tagged`, la casa discografica (`RuleField.recordLabel`, `creditsLabel`).

**Revisione dell'intera fase con il revisore su Opus** (schema, backup e sincronizzazione). Si unisce solo a schema verde: dopo questa fase non si torna indietro (F-1873).

## Task
- [x] 260.1 Via dall'interfaccia e dalla ricerca (F-1676)
  - File: da cancellare `lib/ui/screens/tags/` (`tags_screen.dart`, `tags_sheet.dart`), `lib/providers/tag_ops.dart`, `lib/providers/tag_providers.dart`; da cambiare `lib/ui/widgets/create_flows.dart`, `lib/ui/screens/library/library_shortcuts_section.dart`, `lib/ui/widgets/bulk_actions.dart`, `lib/ui/widgets/track_actions.dart`, `lib/ui/widgets/track_actions/library_actions.dart`, `lib/providers/selection_providers.dart` (`tagOf`), `lib/providers/library_providers.dart` (`_indexTagsProvider`, `_buildIndex`, `searchIndexProvider`), `lib/data/repositories/smart_search.dart` (secondo parametro di `SearchIndex`, `tags` in `SearchEntry`, `_wordScore`, `_score`).
  - Passi: 1) togliere pulsante, voci di menu e azioni su più brani; 2) togliere il nome dell'etichetta dall'indice di ricerca, senza cambiare i punteggi degli altri campi; 3) cancellare `test/ui/tags_test.dart` e `test/providers/tag_providers_test.dart`; adattare `test/data/smart_search_test.dart`, `test/ui/create_flows_test.dart`, `test/ui/library_screen_test.dart`, `test/ui/collection_pages_more_test.dart`, `test/ui/desktop_pages_157_test.dart`, `test/ui/lists_sheets_characterization_test.dart`, `test/ui/anello_text_scale_test.dart`.
  - Comando mirato: `flutter test test/data/smart_search_test.dart test/ui/create_flows_test.dart test/ui/library_screen_test.dart test/ui/collection_pages_more_test.dart test/ui/desktop_pages_157_test.dart test/ui/lists_sheets_characterization_test.dart` + `flutter analyze`
  - Fatto quando: nessun punto dell'app nomina le etichette; i risultati di `smart_search_test` senza etichette sono identici.
- [x] 260.2 Via dalle regole delle playlist intelligenti (F-1872)
  - File: `lib/data/rules/rule_ast.dart` (`RuleField.tag`), `rule_parser.dart`, `rule_sql.dart`, `rule_rewrite.dart` (da cancellare: lo usa solo il repository delle etichette), `lib/ui/screens/smart/smart_filter_model.dart` (`FilterGroup.tags`), `smart_filter_widgets.dart`, `lib/data/repositories/track_repository.dart` (`_ruleTables`), nuovo `test/data/rules/smart_rule_without_tag_test.dart`.
  - Passi: 1) `tag:x` diventa un campo sconosciuto come gli altri: testo libero più avviso `RuleWarningKind.unknownField`, strada che esiste già; **nessuna conversione**; 2) una riga `AppLog.w` quando una regola **salvata** con un campo `tag:` (anche negato) si apre, una volta per playlist e per avvio, con l'id e mai il testo della regola; 3) il test: `tag:gym`, `-tag:gym`, `tag:gym genre:rock` si aprono senza errore, l'editor mostra l'avviso, la regola salvata non viene riscritta; 4) cancellare `test/data/rules/rule_rewrite_test.dart`; adattare gli altri test di `test/data/rules`, `test/data/smart_preview_test.dart`, `test/data/performance_stats_test.dart`, `test/data/chunked_repository_test.dart`, `test/ui/smart_playlists_test.dart`.
  - Comando mirato: `flutter test test/data/rules test/data/smart_preview_test.dart test/data/performance_stats_test.dart test/data/chunked_repository_test.dart test/ui/smart_playlists_test.dart`
  - Fatto quando: verdi; `-tag:x` prende tutta la libreria, come accettato dall'utente, ed è scritto nel test.
- [x] 260.3 Sincronizzazione: liste vuote in uscita, ignorate in entrata (F-1665, F-1666)
  - File: `lib/services/share/sync_routes.dart`, `lib/services/share/sync_client.dart` (`collections`), `lib/providers/hub_routes.dart` (`exportTags`), `lib/data/sync/tables_sync.dart` (`TagEntry`, `TaggedTrack`, `limitTagged`, `kMaxTaggedPairs`, `kMaxTagsPerTrack`, campi di `TablesBundle`), `lib/data/repositories/playlist_sync_texts.dart` (`newTables`), `lib/data/repositories/playlist_sync_repository.dart` (`tags()`, riga di log), `lib/ui/screens/share/sync_preview_dialog.dart`.
  - Passi: 1) la rotta `/collections` manda `'tags': const []` e `'tagged': const []` in **entrambi** i rami, con un commento di una riga: «1.8.0-1.9.2 fail without these keys»; 2) il client nuovo non legge più le due chiavi, presenti o no; 3) l'anteprima perde la riga «N tag»; 4) ribaltare il gruppo etichette di `test/data/sync/labels_wire_compat_test.dart` (259.2); adattare `test/data/sync/tables_sync_test.dart`, `test/services/share/sync_two_devices_test.dart`, `sync_transport_test.dart`, `sync_inventory_test.dart`, `test/ui/sync_preview_dialog_test.dart`.
  - Comando mirato: `flutter test test/data/sync test/services/share test/ui/sync_preview_dialog_test.dart`
  - Fatto quando: `wire/1.9.0` con etichette piene si importa senza scrivere etichette e con tutto il resto uguale; la risposta contiene le due chiavi vuote; la lettura della 1.9.2 (verifica «chiave mancante = errore», F-1665) passa sulla risposta nuova.
- [x] 260.4 Schema 32: le tabelle si eliminano (F-1871, F-1873, F-1677)
  - File: `lib/data/db/tables/library.dart` (`UserTags`, `TrackTags`), `lib/data/db/app_database.dart` (`kSchemaVersion`, elenco delle tabelle, passo `from < 7`, passo nuovo), `lib/data/db/app_database.g.dart` (generato), `lib/data/repositories/tag_repository.dart` (da cancellare), `lib/providers/database_providers.dart` (`tagRepositoryProvider`), `lib/data/repositories/duplicate_repository.dart` (passo `tags` e i due `customUpdate`), nuovo `test/fixtures/db/schema_v32.sql`, nuovo `test/data/migration_v32_user_tags_test.dart`.
  - Passi: 1) il passo `from < 7` non crea più le due tabelle (le classi non esistono più); 2) passo `from < 32`, in SQL: `DROP TABLE IF EXISTS track_tags`, poi `DROP TABLE IF EXISTS user_tags`, in quest'ordine per il legame tra le due; `IF EXISTS` serve a chi arriva da prima della 7 e a chi ripete il passo; 3) sta nella stessa transazione degli altri passi: se qualcosa fallisce, il database resta alla versione di prima; 4) `dart run build_runner build --delete-conflicting-outputs`; 5) l'unione dei doppioni perde il passo `tags` e resta in una sola transazione; 6) `schema_v32.sql` è `schema_v31.sql` meno le due tabelle, e nient'altro: lo verifica un test in `test/data/schema_v28_snapshot_test.dart`, come quelli 30→31.
  - Prove: `migration_v32_user_tags_test.dart` parte da **ogni** versione di `kFixtureVersions` (19, 20, 24, 25, 28, 31), dalla 14 (`extractV14Database`) e da **una più vecchia della 7** (il caso v6 di `migration_test.dart`): a 32 le due tabelle non ci sono, `PRAGMA foreign_key_check` è vuoto, ogni altra riga è uguale valore per valore; ripetere il passo non dà errore; un errore iniettato lascia la versione 31 con le etichette ancora lì. Si adattano `migration_chain_test.dart` (le due tabelle escono dal confronto), `migration_test.dart`, `migration_schema_equality_test.dart`, `migration_guard_test.dart`, `migration_idempotent_test.dart`, `migration_trim_test.dart`, `migration_v30_exclude_test.dart`, `duplicate_merge_test.dart`. Si cancella `test/data/tag_repository_test.dart`.
  - Comando mirato: `flutter test test/data/migration_v32_user_tags_test.dart test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_guard_test.dart test/data/migration_idempotent_test.dart test/data/migration_test.dart test/data/migration_trim_test.dart test/data/migration_v30_exclude_test.dart test/data/schema_v28_snapshot_test.dart test/data/duplicate_merge_test.dart`
  - Fatto quando: verdi; un database nuovo e uno aggiornato hanno lo stesso schema.
- [x] 260.5 Backup vecchi in «Sostituisci» e in «Unisci» (F-1871, F-1872)
  - File: `lib/data/backup/backup_db_reader.dart` (`userTags`, `trackTags`, righe di `_columns`), `lib/data/repositories/backup_merge_tables.dart` (`_tags`, `tagsAdded`, `trackTagsAdded`), `lib/ui/screens/settings/merge_report_dialog.dart`, `test/services/backup/restore_labels_compat_test.dart`, `test/data/backup_merge_tables_test.dart`, `test/data/backup/backup_db_reader_test.dart`, `test/services/backup/restore_service_test.dart`.
  - Passi: 1) «Sostituisci»: il database del backup si aggiorna a 32 all'apertura, nessun codice nuovo; 2) «Unisci»: le due tabelle non si leggono proprio, quindi un backup che le ha e uno che non le ha (schema 32) fanno la stessa strada; 3) il resoconto perde la riga delle etichette; 4) si ribalta il gruppo etichette di 259.2.
  - Prove: `v14_backup.zip`, `v28_backup.zip` e `v31_labels_backup.zip` in entrambi i modi: brani, playlist, ascolti, preferiti, impostazioni identici a prima; una playlist intelligente con `tag:` entra e si apre. Un backup a 32 si ripristina in entrambi i modi.
  - Comando mirato: `flutter test test/services/backup test/data/backup_merge_tables_test.dart test/data/backup/backup_db_reader_test.dart`
  - Fatto quando: verdi; il gruppo «non deve cambiare mai» di 259.2 non è stato toccato.
- [x] 260.6 Testi, documenti, note di rilascio (F-1679, F-1873)
  - File: `lib/l10n/app_*.arb`, `docs/features.md` (FE-001, FE-077, FE-206, FE-207, FE-208), `README.md`, `docs/guida/ricerca.md`, `docs/architettura/libreria-e-dati.md`, `sync-backup-jam.md`, `ui-e-design.md`.
  - Passi: 1) togliere le 19 chiavi in 6 lingue: `tagsTitle`, `tagsCount`, `tagsEllipsis`, `tagNew`, `tagRename`, `tagColor`, `tagNoColor`, `tagNameTaken`, `tagDeleteTitle`, `tagDeleteBody`, `tagsEmpty`, `tagAddToSelection`, `tagRemoveFromSelection`, `tagAssigned`, `tagUnassigned`, `tagNoneToRemove`, `smartFieldTag`, `syncTags`, `restoreMergeTags`; 2) correggere `backupContents` e `restoreMergeDbUnreadable`, che nominano le etichette; 3) nei documenti: schema 32, le due tabelle via, e perché `tags`/`tagged` viaggiano ancora vuoti; 4) testo per le note di rilascio, da riportare in `release-notes/` nella 271: «Le Etichette non ci sono più. Dopo l'aggiornamento il database e i backup nuovi non si aprono con la 1.9.2 o versioni precedenti: aggiorna tutti i dispositivi prima di usare Trasloco o un backup nuovo. La sincronizzazione con le versioni vecchie continua a funzionare.»
  - Comando mirato: `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart && python3 scripts/arb_unused.py && python3 scripts/check_docs_links.py`
  - Fatto quando: nessuna chiave orfana; nella guida non c'è più la parola «etichetta» per questa funzione.

## Criteri di fine fase
- `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`.
- `flutter test test/data test/services/backup test/services/share test/jam` verde.
- Il `grep` delle etichette in `analisi.md` («Metriche») dà solo i punti ammessi, elencati uno per uno nella PR.
- `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart`.
- Redmi: app 1.9.2 di prova con il backup `v31_labels_backup.zip`, aggiornata alla build nuova: si apre, brani e playlist ci sono, nessun errore nel registro tecnico. Si toglie tutto alla fine.
- Revisione su Opus chiusa; CI verde su tutti i job; `python3 scripts/check_docs_links.py`.

## Tocca a te
Prima di installare la versione nuova fai un backup dalla 1.9.2: è l'unico modo per tornare indietro.

## Note di deviazione

- 260.2: `tag_repository.dart` resta fino a 260.4, ma `rename` non riscrive più le regole (`rule_rewrite.dart` è cancellato); tolti da `tag_repository_test.dart` i due test sulla riscrittura.
- 260.2: aprire una regola con `tag:` non la riscrive; salvarla dall'editor la scrive tra virgolette (`"tag:gym"`), come ogni campo sconosciuto.
- 260.2: nelle due caratterizzazioni delle regole `-tag:chill` è diventato `artista:Queen` (stessa selezione, valori attesi invariati); le voci `tag:chill` sono tolte.
- 260.1: `ratchet_exceptions.txt`, `cycles-files` sceso da 319 a 315.
- 260.3: in `labels_wire_compat_test` il gruppo «una risposta senza `tags`/`tagged` fa fallire la sync» (segnato «mai da ribaltare») è ribaltato: il client nuovo non legge più le chiavi. La garanzia per 1.9.x è passata a `sync_transport_test` (la rotta vera manda le due liste vuote). Adattato anche `wire_lan_offer_test`, non in elenco.
- 260.4: per la 14 e la 6 si ripete solo il passo nuovo (31→32): i passi sotto il 18 non sono ripetibili (già noto). L'errore iniettato è una tabella che riferisce `user_tags` con le chiavi esterne accese: la seconda `DROP` fallisce dopo la prima.
- 260.5: «identico a prima» provato confrontando il codice di prima (commit 260.1-2) con il nuovo su `v14`, `v28` e `v31_labels` in «Sostituisci» e «Unisci»: uguali tutte le tabelle (etichette escluse) e le preferenze, a parte le date prese dall'orologio. Il confronto è stato fatto una volta, non è nel repo.
- 260, dopo la revisione: il pianificatore Offline salta una playlist intelligente salvata con `tag:` (anche negato) e non riconcilia (`ready = false`): nessuna copia cancellata né accodata per quella regola.
- Prova sul Redmi (26/12): 1.9.2 con `v31_labels_backup.zip` aggiornata sul posto, schema 32, stessi brani, playlist, ascolti, preferiti e impostazioni; «Sostituisci» riuscito; «Unisci» solo nei test (il selettore dei file mostrerebbe i file personali).
- Prima della 260 una playlist intelligente segnata «Offline» non si scaricava con la pagina chiusa: corretto qui.
