# Fase 230 — Rete di sicurezza

## Obiettivo
Fissare con test di caratterizzazione il comportamento di oggi nelle aree che il refactor «giro-dicembre» tocca, così le fasi 231-238 cambiano solo ciò che è approvato. Nessun codice di prodotto cambia: questi test sono **verdi sul codice attuale**; quelli che le fasi seguenti ribaltano (Daylist, `watchPeriod`) lo dicono nel commento di testa.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` § «Rete» (metriche e comandi). Regole anti-instabilità di `../01-regole-di-lavoro.md` e `../flaky.md`: cartella temporanea nuova per test, `now` e `randomSeed` iniettati (`DaylistBuilder` li accetta già), niente timer veri, ogni DB/stream chiuso prima della cancellazione.
Decisioni: «Piano di giro-dicembre», «Vincoli di giro-dicembre», «Soglia di varietà della Daylist (giro-dicembre)».
Area: `../architettura/ui-e-design.md` (Trappole), `../architettura/libreria-e-dati.md`.
Specifica visiva: nessuna (solo test).

## Task
- [x] 230.1 Riprendi: etichette e destinazioni (F-1501..F-1504)
  - File: nuovo `test/ui/resume_semantics_characterization_test.dart`; da leggere `lib/ui/screens/home/resume_rows.dart:221-380`, `lib/data/repositories/home_sections.dart:83` (`recentResumeItems`), `test/ui/resume_rows_test.dart` (harness).
  - Passi: 1) per ogni tipo di elemento (coda in riproduzione, brano, album, playlist, radio, daylist, episodio) l'etichetta Semantics «area, titolo, sottotitolo» e la destinazione del tocco; 2) l'ordine di `recentResumeItems` su un ingresso fisso (limite 8, coda sempre prima, nessun doppione con la card Daylist); 3) bersagli ≥ 48dp.
  - Comando mirato: `flutter test test/ui/resume_semantics_characterization_test.dart test/ui/resume_rows_test.dart` + `flutter analyze`
  - Fatto quando: il test passa sul codice di master e copre tutti i tipi elencati.
- [x] 230.2 Statistiche: uscita completa di ogni query (F-1506, F-1507)
  - File: nuovo `test/data/stats_snapshot_characterization_test.dart`; da leggere `lib/data/repositories/stats_queries.dart:107-440`, `library_queries.dart:94, 201, 298`, `memory_queries.dart:16`, `test/data/stats_queries_test.dart`.
  - Passi: 1) fixture in memoria di ~6 brani, 3 artisti, 2 album, 2 mesi, ascolti con date fisse (nessun orologio vero); 2) fotografare totali, top brani/artisti/album, barre per periodo (`msPerBucket`), ora preferita, primo ascolto, `topArtistsSince`, top per `play_count` e gli album da riscoprire; 3) un caso che documenta che `watchPeriod` si riemette solo per `plays` (commento: «ribaltato da F-1507 nella fase 232»).
  - Comando mirato: `flutter test test/data/stats_snapshot_characterization_test.dart test/data/stats_queries_test.dart` + `flutter analyze`
  - Fatto quando: tutte le uscite sono confrontate con valori scritti nel test e il test è verde due volte di fila.
- [x] 230.3 Daylist: scelta dei brani di oggi (F-1515..F-1518)
  - File: nuovo `test/services/daylist/daylist_selection_characterization_test.dart`; da leggere `lib/services/daylist/daylist_builder.dart` (`plan` ~230-270, `_pickOwn` ~395), `test/services/daylist/daylist_builder_test.dart`.
  - Passi: 1) ≥ 80 brani con conteggi di fascia graduati, `now` e `randomSeed` fissi; 2) oggi la parte propria è esattamente la top-N e i semi sono i primi 5 (commento: «ribaltato da F-1515/F-1516 nella fase 231»); 3) invarianti che restano: 50 voci, quota di suggerimenti, nessun doppione, generi evitati, minimo 15; 4) due daylist consecutive oggi coincidono quasi del tutto (misura la sovrapposizione, base ~100%).
  - Comando mirato: `flutter test test/services/daylist` + `flutter analyze`
  - Fatto quando: il test è verde su master e stampa/asserisce la sovrapposizione di base.
- [x] 230.4 Playlist intelligenti: id del corpus (D-397)
  - File: nuovo `test/data/rules/rule_order_limit_characterization_test.dart`; da leggere `test/data/rules/rule_corpus_test.dart`, `lib/data/rules/rule_sql.dart:28`, `track_repository.dart:238`.
  - Passi: 1) per ogni stringa di regola del corpus, con ordinamento e limite, l'elenco di id restituito da una libreria fissa; 2) includere «Almeno una», «Tutte», ordinamento casuale con seme, limite; 3) scrivere gli id attesi nel test.
  - Comando mirato: `flutter test test/data/rules` + `flutter analyze`
  - Fatto quando: 0 differenze negli id; il test è la metrica «Playlist intelligenti» di analisi.
- [x] 230.5 Memoria: «Apri», «Svuota», Strumenti (F-1508..F-1511)
  - File: `test/ui/memory_screen_test.dart` (estendere), `test/ui/memory_layout_test.dart`; da leggere `memory_screen.dart:207-262, 455-480`, `memory_widgets.dart:9-130`, `memory_app_data.dart:62-76`.
  - Passi: 1) Semantics/tooltip di «Apri» e «Svuota» di oggi; 2) «Svuota» disattivato a 0 byte; 3) le voci sotto Strumenti (oggi «Duplicati» e «Brani non trovati»); 4) la riga di un formato non ha `onTap`; 5) i numeri per formato (conteggio e byte) su una libreria fissa, compresi i brani nascosti (la riga di Memoria li conta).
  - Comando mirato: `flutter test test/ui/memory_screen_test.dart test/ui/memory_layout_test.dart` + `flutter analyze`
  - Fatto quando: i casi sono verdi su master e i punti 1-4 portano un commento «cambia nella fase 235».
- [x] 230.6 Artisti uniti e cronologie di ricerca (F-1512, F-1513)
  - File: `test/ui/merged_artists_screen_test.dart` (estendere), `test/ui/search_screen_test.dart`; nuovo `test/data/search_history_characterization_test.dart`; da leggere `follow_repository.dart:123` (`watchNames`), `providers/artist_merge_providers.dart:28-42`, `search/search_screen.dart:92-108, 236-275`.
  - Passi: 1) mappa e ordine dei gruppi restituiti oggi da `watchNames` e da `mergedGroupsProvider`; 2) salvare una ricerca online non cambia nulla in Libreria e viceversa (oggi la Libreria non salva: test della sola ricerca online, `recentSearches` max 10, più recente prima, doppioni senza maiuscole); 3) chiavi dei test esistenti (`group-row-*`, `separate-*`, `split-all-*`, `pair-*`, `unmark-*`) elencate nel commento di testa.
  - Comando mirato: `flutter test test/ui/merged_artists_screen_test.dart test/ui/search_screen_test.dart test/data/search_history_characterization_test.dart` + `flutter analyze`
  - Fatto quando: verdi su master; le chiavi da conservare sono scritte nel commento.
- [x] 230.7 Equalizzatore: preset salvato per nome (F-1520)
  - File: `test/ui/equalizer_screen_test.dart` (estendere) o nuovo `test/data/eq_preset_persistence_test.dart`; da leggere `lib/core/audio/audio_prefs.dart:7`, `settings_reader.dart:34` (chiave `eqPresetPrefix`), `lib/services/audio/equalizer.dart:~25-36`.
  - Passi: 1) i 5 nomi attuali (`flat`, `bass`, `voice`, `treble`, `custom`) si rileggono; 2) un nome sconosciuto ricade su `flat`; 3) le curve attuali (`presetGains`) su 5 e su 10 bande, valori scritti nel test; 4) un valore salvato per uscita (FE-049) resta valido.
  - Comando mirato: `flutter test test/ui/equalizer_screen_test.dart test/data/eq_preset_persistence_test.dart` + `flutter analyze`
  - Fatto quando: verdi su master.
- [x] 230.8 Guardie come criteri di fine fase
  - File: nessuno di prodotto; `scripts/guardie.sh`, `test/architecture/ratchet_test.dart`.
  - Passi: 1) eseguire una volta le tre guardie (limiti D-873, testi, accessibilità) e annotare in «Note di deviazione» i valori di base (righe del file più grande vicino a 600, es. `smart_playlist_editor.dart` 496); 2) ricordare nel file di ogni fase 231-238 che i criteri di fine sono i tre comandi sotto.
  - Comando mirato: `flutter test test/architecture/ratchet_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart` + `flutter analyze`
  - Fatto quando: tutte verdi su master prima di ogni altra modifica.

## Criteri di fine fase
- I test 230.1-230.7 sono verdi su master e non cambiano codice di `lib/`.
- Il test di migrazione `migration_v30_exclude_test.dart` previsto dalla rete **non** sta qui (richiede lo schema 30): si scrive nella fase 232 (task 232.1), partendo da `test/fixtures/db/schema_v29.sql`.
- Criteri validi per ogni fase seguente: `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.

## Tocca a te
Niente.

## Note di deviazione
- 230.8, base su master (16/12): `scripts/guardie.sh`, ratchet, l10n, testi e a11y verdi; `flutter analyze` pulito. File di `lib/` più grandi (limite D-873: 600 righe): `codecore_audio_handler.dart` 600 (sul limite), `smart_search.dart` 599, `jam_bridge_host.dart` 599, `jam_providers.dart` 598, `stream_preparer.dart` 596; `smart_playlist_editor.dart` 496. Le fasi 231-238 che toccano questi file devono prima spezzarli.
