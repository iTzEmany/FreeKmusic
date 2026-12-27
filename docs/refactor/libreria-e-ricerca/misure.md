# Misure — libreria-e-ricerca

Misurato «prima» il 2026-12-26 sul commit `f0a8c5cd` (ramo `test/259-library-net`, prima di ogni modifica in `lib/`). «Dopo» ed «Esito»: la Cronologia li riempie 268.6, il resto 271.1. I «prima» non si rifanno dopo la 260.

| Misura | Comando | Prima | Dopo | Esito |
|---|---|---|---|---|
| Tocchi: ascolta un brano, aggiungi a playlist, crea playlist, casuale | `flutter test test/ui/flows` (numeri dichiarati nei test) | 3, 5, 3, 2 | | |
| Interrogazioni e righe lette, 10 blocchi di Cronologia su 50.000 ascolti | `flutter test test/data/history_scroll_baseline_test.dart` | 10 interrogazioni, 11.000 righe | 10 interrogazioni, 2.000 righe (27/12) | Raggiunto (≤ 2.000) |
| Richieste di classifica podcast e generi radio, con e senza copia | `flutter test test/services/podcast/chart_requests_baseline_test.dart test/services/radio/genre_requests_baseline_test.dart` | Classifica podcast: 1 senza copia (più 1 per i generi), 0 con copia. Genere radio: 1 senza, 0 con; chiesto due volte insieme senza copia: 2. Paese (due sezioni insieme): 2 senza, 0 con (F-1868) | | |
| Righe dei file toccati | `wc -l lib/ui/screens/library/*.dart lib/ui/screens/history/*.dart lib/ui/screens/podcast/*.dart lib/ui/screens/radio/*.dart lib/ui/screens/search/*.dart lib/providers/library_providers.dart lib/data/repositories/track_repository.dart` | 9.705 in totale | | |
| Lunghezza dei `build` | `python3 scripts/build_len.py` | 726 `build`: 27 oltre 120 righe, 0 oltre 150; il più lungo 150 (`ThemePreview`) | | |
| Etichette nel codice | il `grep` in [`analisi.md`](analisi.md), «Metriche» | 298 righe (di cui 158 in `app_database.g.dart`, 2 nella prova nuova `labels_wire_compat_test.dart`) | | |
| Testi in totale e non usati | `python3 scripts/arb_unused.py` | 2.966 chiavi in `app_it.arb`, 0 non usate | | |
| Cronologia sul Redmi: frame lenti, memoria | `python3 scripts/perf_device.py 8bbad1cd --only Cronologia --no-push --label prima-259` con il backup di prova (condizioni sotto) | frame > 16,7 ms 4,3 % e 3,3 % (2146 e 2056 frame); build p50/p90/p99 1,4/4,4/12,8 e 1,3/4,3/13,4 ms; raster 4,4/7,9/18,1 e 4,7/7,6/18,1 ms; PSS 266 e 298 MB | 27/12, APK 268: frame > 16,7 ms 2,8 % e 3,7 % (2721 e 2756 frame); build p50/p90/p99 2,6/5,4/19,2 e 2,7/5,3/15,3 ms; raster 4,7/7,5/16,8 e 5,1/8,9/18,5 ms; PSS 274 e 277 MB. Primo blocco visibile già nella transizione (circa 0,1 s); risultati della ricerca circa 0,3 s dopo l’ultima lettera (da video) | Non peggio: media 3,25 % contro 3,8 % (il secondo giro, 3,7 %, supera il 3,3 % ma sta sotto il 4,3 %) |

## Backup di prova per la Cronologia
`flutter test tool/fixture_generators/gen_history_backup_test.dart` scrive `build/perf/history_backup.zip` (50.000 ascolti in 3 anni, 2.000 brani, seme fisso). I brani sono i primi 2.000 di `scripts/perf_library.py`, con i percorsi dell'app `.perf`: prima si caricano con `scripts/perf_device.py` (senza `--no-push`), poi si ripristina lo zip con «Sostituisci» nell'app `.perf`, mai in quella vera.

## Cronologia sul Redmi: condizioni da ripetere in 268.6
Misura del 26/12, APK `.perf` della fase 257, 50.000 ascolti su 2.000 brani, due giri.

- Lo script com'è si ferma con `uiautomator dump failed`: con questi dati la Home non è mai ferma. Il giro è stato fatto con lo script invariato, ma dopo ogni `am start` si aspettano 8 s e si tocca la scheda Libreria, poi 3 s.
- Il backup si mette con `run-as` nella cartella del ripristino in attesa dell'app (`files/restore`: `codecore.sqlite`, `settings.json`, `ready`), senza il selettore dei file del telefono.
- Prima del ripristino tutti i brani vanno segnati come già arricchiti (`track_enrich`, colonne `*_none_at` = adesso), altrimenti parte la ricerca dei dati in rete su 2.000 brani.
- Il 27/12 (268.6): stessi gesti (25 lanci su e 25 giù, il calendario si riduce da sé); lo script è una copia che dopo `am start` aspetta 8 s, tocca Libreria e aspetta 3 s.

## Registro: 15 stati (fase 269)
Coperti dai test `test/ui/activity_log_states_test.dart`, `activity_log_screen_test.dart`, `activity_log_failed_download_test.dart` (da ricontrollare in 271.2).
