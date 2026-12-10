# Fase 213 — Robustezza di download, cache dello streaming, podcast e radio

## Obiettivo
Rendere affidabili i servizi di rete a lungo corso: `DownloadQueue` non quadratica sugli import grandi, yt-dlp con `--` prima dell'URL, download yt-dlp Android con timeout di stallo e annullabile, tetto di dimensione e controllo dello spazio per gli episodi podcast, cache dello streaming con indice in memoria e scrittori concorrenti corretti, pin con proprietario, `refreshAll` che non si ferma al primo errore, tetto del feed applicato una volta, controllo dello schema degli URL radio e mirror morti poco costosi.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (aree stream_cache, podcast, radio, yt-dlp Android). Closes F-125, F-107, F-1316, F-1317, F-1318, F-1319, F-1321, F-1322, F-1323, F-1324, F-1325, F-1327.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (errori silenziosi resi visibili).
Codice: `lib/services/online/ytdlp/download_queue.dart`, `yt_dlp_process_service.dart`, `android_yt_dlp_service.dart`, `lib/services/stream/stream_cache.dart:158-296`, `stream_preparer.dart`, `podcast/{episode_downloader,refresh,feed}`, `radio/{radio_browser,radio_catalog}`. Area: `../architettura/online.md`.

## Task
- [ ] 213.1 `DownloadQueue` e yt-dlp (F-125, F-107, F-1325, F-1327)
  - File: `DownloadQueue` (struttura dati senza scansioni lineari per voce), argomenti di `yt_dlp_process_service` (`--` prima dell'URL, test su `yt_dlp_args_test.dart`), `android_yt_dlp_service.dart` (timeout di stallo e annullamento del job nativo quando il consumatore smette di ascoltare; `progress` tardivo dopo `done` ignorato), test `test/services/online/download_queue_perf_test.dart`.
  - Passi: 1) import da 5000 voci: tempo e confronti con soglia larga; 2) argomenti; 3) stallo e annullo con canale finto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/online/download_queue_perf_test.dart test/services/online/yt_dlp_args_test.dart test/services/online/download_test.dart` + `flutter analyze`
  - Fatto quando: un URL che inizia con `-` non è un'opzione; job annullato quando serve.
- [x] 213.2 Cache dello streaming (F-1316, F-1317, F-1318)
  - File: `stream_cache.dart` (indice stem → size, mtime fonte di verità aggiornato in `put`/`remove`; riscansione solo a `open()` o dopo un errore; `_evict` una sola scansione), `put` concorrente della stessa chiave (due scrittori non rimuovono «l'altro» file), pin con proprietario (un `unpin` mancato non rende un file intoccabile per sempre), test.
  - Passi: test per ciascuno; contatore di `stat` nel test (soglia).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/stream` + `flutter analyze`
  - Fatto quando: `put` non fa più N `stat`; pin con proprietario.
- [ ] 213.3 Podcast e radio (F-1319, F-1321, F-1322, F-1323, F-1324)
  - File: `episode_downloader.dart` (tetto di dimensione + spazio libero prima di iniziare), `refreshAll` (continua dopo un errore generico), tetto del feed in un solo punto, `radio_browser.dart` (schema `http/https` dell'URL di stream; lista mirror con scadenza e mirror morto saltato in fretta), test.
  - Passi: un test per punto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/podcast test/services/radio` + `flutter analyze`
  - Fatto quando: un feed gigante o un URL `file://` viene rifiutato.
- [ ] 213.4 Documento d'area (F-125, F-1316)
  - File: `../architettura/online.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
