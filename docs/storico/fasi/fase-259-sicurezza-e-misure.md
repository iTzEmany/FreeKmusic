# Fase 259 — Rete di test e misure «prima» (libreria-e-ricerca)

## Obiettivo
Prima di ogni modifica: test che fissano il comportamento di oggi in elenchi, Podcast, Radio, Cronologia, Registro ed Etichette, i dati di prova che mancano e le misure di partenza. Nessun file in `lib/`, `android/`, `third_party/` cambia; nessuna immagine di riferimento si rigenera.

## Riferimenti
Non chiude reperti. Prepara F-1680 (la copertura da non perdere con le Etichette, chiuso da 260), F-1666, F-1687, F-1755, F-1766, F-1791, F-1868.
Piano: `../../refactor/libreria-e-ricerca/analisi.md` («Rete», «Metriche», «Comportamento invariato»).
Decisioni: «Piano: fasi 259-271 (libreria-e-ricerca)».
Codice: `test/support/flow_taps.dart`, `test/support/temp_dir.dart`, `test/fixtures/db/db_fixture.dart` (`kFixtureVersions`, `fixtureExecutor`), `tool/fixture_generators/gen_181_backup_test.dart` (modello del generatore), `test/fixtures/wire/1.9.0/sync/collections.json` (ha già etichette e un ascolto), `scripts/perf_device.py`.
**Ricontrolla i numeri di riga**: questa fase e le successive partono dopo la 258; dove un simbolo si è spostato, vale il simbolo.
Regola dei test: cartella propria (`test/support/temp_dir.dart`), DB e flussi chiusi prima di cancellarla, orologio finto (`nowMsOverride` di `lib/core/clock.dart`, `fakeAsync` o `now:`), rete finta, nessuno stato condiviso. Un test che fissa l'oggi porta in testa `// Flipped by F-NNNN (fase N)`: quella fase lo riscrive.

**Già protetto, non riscrivere**: tocchi dei flussi (`test/ui/flows`), giorni e «Svuota» della Cronologia (`test/ui/history_screen_test.dart`), ordine della Libreria (`test/data/library_sort_characterization_test.dart`), etichette nella sincronizzazione (`test/data/sync/tables_sync_test.dart`), ricerca mentre si scrive (`test/ui/search_typing_characterization_test.dart`), filtri del Registro (`test/ui/activity_log_screen_test.dart`).

## Task
- [x] 259.1 Dati di prova 1.9.2 con etichette (F-1680)
  - File: nuovo `tool/fixture_generators/gen_192_labels_test.dart`; nuovi `test/fixtures/backup/v31_labels_backup.zip` e `test/fixtures/db/schema_v31.json`; `test/fixtures/db/db_fixture.dart`.
  - Passi: 1) il generatore si scrive sul modello di `gen_181_backup_test.dart` e **si esegue sul codice del tag `v1.9.2`** (in una cartella di lavoro separata con `git worktree`, tolta alla fine), così il file è davvero di quella versione; 2) contenuto: 4 brani, 2 etichette di cui una con colore, 3 collegamenti, 2 playlist, 3 ascolti, 3 playlist intelligenti con regole `tag:gym`, `-tag:gym` e `genre:rock`; 3) lo stesso contenuto esce come `schema_v31.json`, nel formato di `schema_v28.json`; 4) aggiungere 31 a `kFixtureVersions`; 5) `v28_backup.zip` ha già un'etichetta e un collegamento: resta com'è, i file esistenti non si toccano.
  - Comando mirato: `flutter test test/data/migration_chain_test.dart test/data/migration_idempotent_test.dart test/services/backup/backup_fixture_v28_test.dart`
  - Fatto quando: verdi con il 31 nell'elenco; dentro lo zip nuovo `PRAGMA user_version` = 31, `user_tags` = 2 righe, `track_tags` = 3; nessun dato personale nei file.
- [x] 259.2 Etichette di oggi nei backup e nella sincronizzazione
  - File: nuovi `test/services/backup/restore_labels_compat_test.dart` e `test/data/sync/labels_wire_compat_test.dart`.
  - Passi: 1) backup 31 in «Sostituisci» e in «Unisci»: si confrontano brani, playlist, ascolti, preferiti (che non devono cambiare **mai**) in un gruppo, e le etichette in un gruppo a parte con `// Flipped by F-1871 (fase 260)`; 2) la raccolta `wire/1.9.0` con `tags`/`tagged` pieni si legge senza errore; oggi le etichette si scrivono: `// Flipped by F-1666 (fase 260)`; 3) togliere `tags` o `tagged` dalla risposta fa fallire `collections` con `SyncException`: questo **non** si ribalta, è il motivo per cui le liste vuote restano (F-1665).
  - Comando mirato: `flutter test test/services/backup/restore_labels_compat_test.dart test/data/sync/labels_wire_compat_test.dart`
  - Fatto quando: verdi sul codice di oggi; i due gruppi sono separati, così la 260 tocca solo il secondo.
- [x] 259.3 Ordinamento, elenchi vuoti e misure di oggi (F-1755, F-1791)
  - File: nuovi `test/ui/list_order_memory_characterization_test.dart` e `test/ui/list_error_as_empty_characterization_test.dart`.
  - Passi: 1) entrando da «Aggiunti da poco» della Home, «Tutti i brani» resta ordinato per data: `// Flipped by F-1755 (fase 264)`; l'ordine degli album cambia anche quello delle playlist: `// Flipped by F-1758 (fase 261)`; 2) con un provider che dà errore, Generi, Artisti seguiti, Nuove uscite, Brani nascosti, Copie dei tag e Mai ascoltati mostrano il testo del vuoto: `// Flipped by F-1791 (fase 262)`.
  - Comando mirato: `flutter test test/ui/list_order_memory_characterization_test.dart test/ui/list_error_as_empty_characterization_test.dart`
  - Fatto quando: verdi. Se il caso della Home non si riproduce, F-1755 era un'ipotesi sbagliata: si scrive in «Note di deviazione» e il test fissa ciò che succede davvero.
- [x] 259.4 Cronologia di oggi (F-1766, F-1687)
  - File: nuovi `test/data/history_scroll_baseline_test.dart`, `test/services/share/history_clear_sync_test.dart`.
  - Passi: 1) 50.000 ascolti su 2.000 brani; un `QueryInterceptor` (come `_Reads` di `test/providers/activity_log_test.dart`) conta interrogazioni e righe lette scorrendo 10 blocchi come fa lo schermo (limite 200, 400, …): `// Flipped by F-1766 (fase 268)`; si contano righe, non millisecondi; 2) due dispositivi finti come in `test/services/share/sync_two_devices_test.dart`: «Svuota» su A, sincronizza da B, gli ascolti tornano su A: `// Flipped by F-1687 (fase 268)`.
  - Comando mirato: `flutter test test/data/history_scroll_baseline_test.dart test/services/share/history_clear_sync_test.dart`
  - Fatto quando: verdi; i due numeri (interrogazioni, righe) sono in `misure.md`.
- [x] 259.5 Podcast, Radio e Registro di oggi (F-1868)
  - File: nuovi `test/services/podcast/chart_requests_baseline_test.dart`, `test/services/radio/genre_requests_baseline_test.dart`, `test/ui/activity_log_days_characterization_test.dart`.
  - Passi: 1) richieste contate: classifica dei podcast alla prima apertura e alla seconda (copia in memoria), `(fase 266)`; generi radio con copia assente e presente, `(fase 267)`: il valore contato si scrive com'è, anche se sono due uguali (F-1868); 2) Registro: «Oggi» e «Ieri» con orologio finto a mezzanotte e il 1 gennaio; non si ribalta.
  - Comando mirato: `flutter test test/services/podcast/chart_requests_baseline_test.dart test/services/radio/genre_requests_baseline_test.dart test/ui/activity_log_days_characterization_test.dart`
  - Fatto quando: verdi, nessuna rete vera. I risultati della ricerca musicale li fissa 265.1 e la scheda Libreria (primo avvio, scansione, errore) 263.1, prima del loro codice: non qui.
- [x] 259.6 Misure «prima»
  - File: nuovo `docs/refactor/libreria-e-ricerca/misure.md`; `scripts/perf_device.py` (scenario nuovo «Cronologia» in `SCENARIOS`); nuovo `tool/fixture_generators/gen_history_backup_test.dart`.
  - Passi: 1) tabella «Misura · Comando · Prima · Dopo · Esito», con il commit misurato in testa, «Dopo» ed «Esito» vuoti (li riempiono 268.6 per la Cronologia e 271.1 per il resto); le righe sono quelle sotto; 2) il generatore scrive in `build/perf/` (non si committa) un backup con 50.000 ascolti su 3 anni, dato fisso per seme; 3) sul Redmi si ripristina nell'app di prova (pacchetto `.perf`, mai quella vera) e lo scenario «Cronologia» scorre la Cronologia: frame lenti e memoria; 4) telefono solo con `~/.claude/scripts/device.sh` (preflight, take, restore, release), volume 0, e alla fine si toglie tutto.
  - Comando mirato: `python3 scripts/check_perf_labels.py` e i comandi della tabella
  - Fatto quando: ogni riga ha un numero e un comando che lo ridà; le misure non si rifanno dopo la 260.

| Misura | Comando |
|---|---|
| Tocchi: ascolta un brano, aggiungi a playlist, crea playlist, casuale | `flutter test test/ui/flows` (numeri dichiarati nei test) |
| Interrogazioni e righe lette, 10 blocchi di Cronologia su 50.000 ascolti | `flutter test test/data/history_scroll_baseline_test.dart` |
| Richieste di classifica podcast e generi radio, con e senza copia | `flutter test test/services/podcast/chart_requests_baseline_test.dart test/services/radio/genre_requests_baseline_test.dart` |
| Righe dei file toccati | `wc -l lib/ui/screens/library/*.dart lib/ui/screens/history/*.dart lib/ui/screens/podcast/*.dart lib/ui/screens/radio/*.dart lib/ui/screens/search/*.dart lib/providers/library_providers.dart lib/data/repositories/track_repository.dart` |
| Lunghezza dei `build` | `python3 scripts/build_len.py` |
| Etichette nel codice | il `grep` in `analisi.md`, «Metriche» |
| Testi in totale e non usati | `python3 scripts/arb_unused.py` |
| Cronologia sul Redmi: frame lenti, memoria | `python3 scripts/perf_device.py 8bbad1cd --only Cronologia --no-push --label prima-259` con il backup di prova |

## Criteri di fine fase
`git diff --stat origin/master -- lib android third_party` vuoto; `flutter analyze` pulito; i comandi mirati verdi due volte di fila e con `--test-randomize-ordering-seed=random`; `flutter test test/architecture/ratchet_test.dart`; `python3 scripts/check_docs_links.py`; CI verde.

## Tocca a te
Niente. Le misure sul Redmi le fa chi esegue la fase.

## Note di deviazione
- 259.1/259.2: comportamento di oggi come atteso. La regola `genre:rock` è confrontata nel gruppo che non si ribalta, le regole `tag:` nel gruppo etichette. La cartella `192-gen` è stata tolta con `--force` (restavano i file di `pub get` e la copia del generatore in `tool/`).
- 259.3: l'ordine di partenza di «Tutti i brani» è quello predefinito (per album), non per titolo; F-1755 si riproduce. «Artisti seguiti» con errore resta sulla barra di caricamento, non sul testo del vuoto. «Mai ascoltati» non ha F-1791: scheletro durante i ritentativi automatici di Riverpod, poi errore con «Riprova».
- 259.5: F-1868 si riproduce (paese chiesto da due sezioni insieme senza copia: 2 richieste); anche lo stesso genere chiesto due volte insieme ne fa 2.
- 259.6: la riga del Redmi è misurata due volte; condizioni e aggiramenti in `misure.md`, da ripetere uguali in 268.6.
- Chiusa il 26/12 senza cambi in `lib`.
