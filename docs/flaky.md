# Test instabili sotto carico

Test che passano da soli ma falliscono con la suite intera su una macchina carica. Regola: mai uno sleep fisso, si aspetta la condizione (polling con scadenza) e il timeout del test copre il lavoro reale.

| Test | Causa | Rimedio |
|---|---|---|
| `test/providers/daylist_provider_test.dart`: «the slot changes while the app runs» | Timer reale di 1 s e rebuild lenti: l'attesa di 10 s non bastava | Attesa fino a 40 s (esce appena la condizione è vera), `timeout` del test 60 s |
| `test/data/backup_merge_tables_test.dart`: «a local episode already played, or with a track…» | Nessuna causa nel codice (logica deterministica, solo DB in memoria e file); non riprodotto | Nessuna modifica: se ricapita, guardare il log del lotto |
| `test/data/migration_guard_test.dart`: «user_version … background isolate» | Isolate reali (un worker più il pool di lettura) lenti da avviare sotto carico: il limite di 30 s | `timeout` 120 s sul test (il lavoro è davvero in isolate) |
| `test/ui/offline_ui_test.dart`: «Svuota» svuota l'area | Pausa reale fissa di 200 ms: la cancellazione di file e righe non finiva | `until()`: pompa il frame e dà tempo reale (max 20 s) finché la cartella è vuota. Non interrogare il DB dentro runAsync mentre la cancellazione è in corso: si blocca |
