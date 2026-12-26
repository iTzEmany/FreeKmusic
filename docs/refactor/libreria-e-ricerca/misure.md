# Misure — libreria-e-ricerca

Misurato «prima» il 2026-12-26 sul commit `f0a8c5cd` (ramo `test/259-library-net`, prima di ogni modifica in `lib/`). «Dopo» ed «Esito»: la Cronologia li riempie 268.6, il resto 271.1. I «prima» non si rifanno dopo la 260.

| Misura | Comando | Prima | Dopo | Esito |
|---|---|---|---|---|
| Tocchi: ascolta un brano, aggiungi a playlist, crea playlist, casuale | `flutter test test/ui/flows` (numeri dichiarati nei test) | 3, 5, 3, 2 | | |
| Interrogazioni e righe lette, 10 blocchi di Cronologia su 50.000 ascolti | `flutter test test/data/history_scroll_baseline_test.dart` | 10 interrogazioni, 11.000 righe | | |
| Richieste di classifica podcast e generi radio, con e senza copia | `flutter test test/services/podcast/chart_requests_baseline_test.dart test/services/radio/genre_requests_baseline_test.dart` | Classifica podcast: 1 senza copia (più 1 per i generi), 0 con copia. Genere radio: 1 senza, 0 con; chiesto due volte insieme senza copia: 2. Paese (due sezioni insieme): 2 senza, 0 con (F-1868) | | |
| Righe dei file toccati | `wc -l lib/ui/screens/library/*.dart lib/ui/screens/history/*.dart lib/ui/screens/podcast/*.dart lib/ui/screens/radio/*.dart lib/ui/screens/search/*.dart lib/providers/library_providers.dart lib/data/repositories/track_repository.dart` | 9.705 in totale | | |
| Lunghezza dei `build` | `python3 scripts/build_len.py` | 726 `build`: 27 oltre 120 righe, 0 oltre 150; il più lungo 150 (`ThemePreview`) | | |
| Etichette nel codice | il `grep` in [`analisi.md`](analisi.md), «Metriche» | 298 righe (di cui 158 in `app_database.g.dart`, 2 nella prova nuova `labels_wire_compat_test.dart`) | | |
| Testi in totale e non usati | `python3 scripts/arb_unused.py` | 2.966 chiavi in `app_it.arb`, 0 non usate | | |
| Cronologia sul Redmi: frame lenti, memoria | `python3 scripts/perf_device.py 8bbad1cd --only Cronologia --no-push --label prima-259` con il backup di prova | da misurare | | |

## Backup di prova per la Cronologia
`flutter test tool/fixture_generators/gen_history_backup_test.dart` scrive `build/perf/history_backup.zip` (50.000 ascolti in 3 anni, 2.000 brani, seme fisso). I brani sono i primi 2.000 di `scripts/perf_library.py`, con i percorsi dell'app `.perf`: prima si caricano con `scripts/perf_device.py` (senza `--no-push`), poi si ripristina lo zip con «Sostituisci» nell'app `.perf`, mai in quella vera.
