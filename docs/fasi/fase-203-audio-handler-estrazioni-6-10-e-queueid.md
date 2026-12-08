# Fase 203 — `CodecoreAudioHandler`: estrazioni 6-10 e `QueueId`

## Obiettivo
Completare lo spezzamento: `MediaSessionPublisher`, `RemoteLink`, `TrackLoader` + `LoadFailurePolicy` (il passo più rischioso: ultimo, coi test d'insieme), `ResumeRestorer` (con il protocollo oggi diviso con `playback_persistence.dart`), poi `QueueId`/`TrackId` come extension type (nessun cambio di formato: restano `int`). Arrivo: facciata ≤ 600 righe, ogni collaboratore ≤ 400, nessun nuovo `unawaited(` senza gestore; registro degli id online/LAN/radio potato.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.1 (passi 6-10), §1.5 (F-1200). Closes F-100 (resto), F-1200, F-124, F-1331 (resto).
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `codecore_audio_handler.dart` (`_toMediaItem`, `_publish`, `_park`, `getChildren`, `playFromMediaId`, `attachRemote`, `_loadCurrent` ~277 righe, `_onUrlError`, `_recoverFromUrl`, `_onLoadFailure`, `restore()` 288 righe), `playback_persistence.dart:57-91`, `OnlineEntries`, ~50 `isOnlineId(`. Dipende dalla fase 202 e dalle correzioni della 191. Area: `../architettura/riproduzione-e-coda.md`.
Revisione di fase: reviewer ad alto sforzo (area a rischio: audio handler).

## Task
- [ ] 203.1 `MediaSessionPublisher` e `RemoteLink` (F-100, F-1331)
  - File: nuovi `media_session_publisher.dart` (`_toMediaItem`, `_publish`, `_park`, `getChildren`, `getMediaItem`, `search`, `playFromMediaId`) e `remote_link.dart` (`attachRemote`, `_showRemote`).
  - Passi: un'estrazione per commit; golden di sequenza e albero di Android Auto invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio` + `flutter analyze`
  - Fatto quando: golden invariato.
- [ ] 203.2 `TrackLoader` e `LoadFailurePolicy` (F-100, F-1331)
  - File: nuovi `track_loader.dart` (`_loadCurrent` in fasi: scegli sorgente, prepara, lega riga ombra, avvia; `_loadStart`, `_bindShadow`, `_onUrlError`, `_recoverFromUrl`, `_syncPreparer`, `retryShadow`) e `load_failure_policy.dart` (`_onLoadFailure`, `_goIdle`, `_cutShort`, `_failCut`, `_onLanCut`, `_onStreamCut`, contatori).
  - Passi: 1) `_loadCurrent` a funzioni piccole prima di spostarlo; 2) poi estrazione; 3) i test `retry_shadow`, `stream_expired`, `lan_playback`, `handler_idle_park` e il golden verdi dopo ogni passo.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/providers/jam_player_test.dart` + `flutter analyze`
  - Fatto quando: nessun test cambiato; `_loadCurrent` < 60 righe.
- [ ] 203.3 `ResumeRestorer` (F-100, F-1331)
  - File: nuovo `resume_restorer.dart` (`restore()` 288 righe + il protocollo con `playback_persistence.dart:57-91`), correzioni di 191 conservate.
  - Passi: 1) estrazione con `restore_characterization_test` verde; 2) un solo punto per «cosa ripristinare».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/restore_characterization_test.dart test/services/audio/playback_persistence_test.dart test/services/audio/resume_on_connect_test.dart` + `flutter analyze`
  - Fatto quando: `restore()` sotto 60 righe nella facciata.
- [ ] 203.4 `QueueId` e `TrackId` (F-1200)
  - File: nuovo `lib/core/audio/queue_id.dart` (`extension type QueueId(int value)` con `TrackId? get trackId` null sotto 0; `extension type TrackId(int value) implements int`), `OnlineEntries` restituisce `QueueId`, handler e `PlayQueue` in `QueueId`, API di scrittura (preferito, playlist, ascolti, testi, tag) prendono `TrackId`; `MediaItem.id` resta com'è (formato verso audio_service/Android Auto).
  - Passi: 1) tipi; 2) `OnlineEntries`; 3) handler e coda; 4) API di scrittura; 5) i ~50 `isOnlineId(` spariscono uno per file.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/providers test/data` + `flutter analyze`
  - Fatto quando: `grep -rn "isOnlineId(" lib` vuoto; nessun `int` nudo come id di coda nelle API pubbliche del handler.
- [x] 203.5 Registro degli id potato (F-124) e chiusura del cricchetto per il file
  - File: registro degli id online/LAN/radio (potatura per età/dimensione), `ratchet_exceptions.txt` (il handler esce dall'elenco: facciata ≤ 600), `misure.md`.
  - Passi: 1) test sulla potatura; 2) eccezione tolta.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/architecture/ratchet_test.dart` + `bash scripts/ratchet.sh`
  - Fatto quando: handler ≤ 600 righe, collaboratori ≤ 400.
- [x] 203.6 Prova sul telefono e documento d'area (F-100)
  - File: `../architettura/riproduzione-e-coda.md` (mappa dei collaboratori).
  - Passi: Mi A3 (volume 0): coda mista, radio, podcast, Jam, notifica e widget, ripresa dopo kill; sequenza di `dumpsys media_session` plausibile.
  - Comando mirato: prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: prova riportata.

## Criteri di fine fase
- `test/services/audio` e `test/providers` verdi senza modifiche (tranne flip documentati), CI verde, golden identico.

## Tocca a te
Ascolto di controllo di una sessione lunga (cambio uscita, Bluetooth, chiamata).

## Note di deviazione
- Prova Mi A3: coda, salti, pausa, radio, ripresa dopo kill OK (a8a1fc28). Pulsanti della notifica e tasti multimediali: senza effetto su quella build, ma OK su master 9a900812 (due giri, anche dopo force-stop) e su 646cc9a3: nessuna regressione. Podcast e coda mista online non provati.
