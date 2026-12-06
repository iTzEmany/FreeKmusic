# Test instabili sotto carico

Test che passano da soli ma falliscono con la suite intera su una macchina carica. Regola: mai uno sleep fisso, si aspetta la condizione (polling con scadenza) e il timeout del test copre il lavoro reale.

| Test | Causa | Rimedio |
|---|---|---|
| `test/providers/daylist_provider_test.dart`: «the slot changes while the app runs» | Timer reale di 1 s e rebuild lenti: l'attesa di 10 s non bastava | Attesa fino a 40 s (esce appena la condizione è vera), `timeout` del test 60 s |
| `test/data/backup_merge_tables_test.dart`: «a local episode already played, or with a track…» | Nessuna causa nel codice (logica deterministica, solo DB in memoria e file); non riprodotto | Nessuna modifica: se ricapita, guardare il log del lotto |
| `test/data/migration_guard_test.dart`: «user_version … background isolate» | Isolate reali (un worker più il pool di lettura) lenti da avviare sotto carico: il limite di 30 s | `timeout` 120 s sul test (il lavoro è davvero in isolate) |
| `test/ui/offline_ui_test.dart`: «Svuota» svuota l'area | Pausa reale fissa di 200 ms: la cancellazione di file e righe non finiva | `until()`: pompa il frame e dà tempo reale (max 20 s) finché la cartella è vuota. Non interrogare il DB dentro runAsync mentre la cancellazione è in corso: si blocca |
| `test/services/stream/stream_preparer_test.dart`: «an absurd expire= …» (solo Windows) | Il finto download scrive il file dopo che il test è finito e il `tearDown` cancella la cartella nel frattempo: su Windows «directory not empty» (errno 145) | Il `tearDown` aspetta (max 2 s) che i download finti siano chiusi prima di cancellare |
| `test/providers/share_hub_ensure_running_characterization_test.dart`: «enter() brings the hub up with HTTPS …» (solo Windows) | Dopo `leave()` un solo giro della coda eventi non basta: la chiusura dei socket è I/O reale e su Windows dura di più, `active` era ancora true | Stessa attesa a polling già usata dal test «two enters» (helper `stopped()`, max 2 s) |
| `test/services/share/move_routes_test.dart`: «end() while the listing is being made…» e «a start while the person is still being asked…» (solo Windows) | Pausa fissa di 100 ms per far arrivare `/start` al server: su Windows (loopback + TLS più lenti) la richiesta non c'era ancora, `end()` non annullava nulla (annulla solo un `/start` già in corso) e il test non finiva nei 30 s | Segnale deterministico: il rig completa `snapshotEntered` quando il server entra nell'elenco, il secondo test aspetta che `confirm` sia chiamato. Nessun difetto in produzione |
