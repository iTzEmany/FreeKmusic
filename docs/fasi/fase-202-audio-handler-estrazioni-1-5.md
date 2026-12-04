# Fase 202 — `CodecoreAudioHandler`: estrazioni 1-5

## Obiettivo
Il handler da 2475 righe cede le sue responsabilità più isolate a collaboratori con porte esplicite, un'estrazione per commit con la sequenza `playbackState`/`mediaItem` identica: `ListenTracker`, `EpisodeBookmarks`, `RadioSession`, `KaraokeLink`, `PlayableFinder` (con un solo predicato a lotti e `PlayQueue.items` non copiato). Le correzioni di bug stanno in commit separati. Restano fuori: passi 6-10 (fase 203).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.1 (rete e passi 1-5); `../refactor/audit-completo/rete.md` §2 D (27-30). Closes F-100 (parte), F-101, F-126, F-1112 (parte `_reconnectRadio`), F-1331 (parte).
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `lib/services/audio/codecore_audio_handler.dart` (`_tickPlayed`, `setPlayContext`, `_beginListen`…, `_saveResume`, `playStations`, `_reconnectRadio`, `_setKaraoke`, `karaokeChanged`, `_skipOffline`, `_availableIndex`, `_jumpToAvailable`), `providers/stream_providers.dart:146-166`, `play_queue.dart`. Test: `test/services/audio/` (31 file) e quelli di 181.6. Area: `../architettura/riproduzione-e-coda.md` (Trappole).
Revisione di fase: reviewer ad alto sforzo (area a rischio: audio handler).

## Task
- [ ] 202.1 `ListenTracker` (modello di porta) (F-100)
  - File: nuovo `lib/services/audio/listen_tracker.dart` (costruttore con le funzioni che servono: `now`, `repo`, `currentTrack`), handler che delega.
  - Passi: 1) spostare `_tickPlayed`, `setPlayContext`, `_beginListen`, `_flushListen`, `_endListen`; 2) test delle porte.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio` + `flutter analyze`
  - Fatto quando: sequenza pubblicata (golden 181.6) invariata.
- [ ] 202.2 `EpisodeBookmarks` (F-100)
  - File: nuovo `episode_bookmarks.dart`: `_saveResume`, `episodeHeardByHand`, `episodeUnheardByHand`, `_markResumed`, `_tell`, `_markHeard`, `_writeResume`, `_forgetBookmarkOfFinished`.
  - Passi: come sopra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/podcast_handler_test.dart test/services/audio/resume_point_test.dart` + `flutter analyze`
  - Fatto quando: golden e test podcast verdi.
- [ ] 202.3 `RadioSession` (+ `_reconnectRadio` che logga)
  - File: nuovo `radio_session.dart` (`playStations`, `_leaveRadioMode`, `_streamUri`, `_notifyRadioStart`, timer, `_scheduleRadioRetry`, `_reconnectRadio`, `_onRadioDrop`, `_onStreamTitle`, `_setOnAir`, `_radioWentStale`, `_stopRadioForJam`).
  - Passi: 1) estrazione; 2) in un commit separato `_reconnectRadio` cattura tutto e logga (F-1112).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/radio_playback_test.dart test/services/audio` + `flutter analyze`
  - Fatto quando: golden «radio che cade» invariato.
- [ ] 202.4 `KaraokeLink` (F-100)
  - File: nuovo `karaoke_link.dart` (`_setKaraoke`, `karaokeChanged` spezzato, callback karaoke).
  - Passi: come sopra; i test 181.6 su origine assente e cambio durante il caricamento.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/karaoke_next_window_characterization_test.dart test/services/audio` + `flutter analyze`
  - Fatto quando: test karaoke verdi.
- [ ] 202.5 `PlayableFinder` e un solo predicato a lotti (F-101, F-126)
  - File: nuovo `playable_finder.dart` (`_skipOffline`, `_availableIndex`, `_jumpToAvailable`, `_offlineSkipTarget`, `_nextFile`, `_plainNextFile`, `_isRemoteEpisode`); in commit propri: un predicato a lotti usato anche da `stream_providers.dart:146-166` (F-101) e `PlayQueue.items` come `UnmodifiableListView` (F-126).
  - Passi: 1) estrazione; 2) predicato a lotti: il test 181.6 sul numero di letture DB scende (flip documentato); 3) niente copie della coda nei getter.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/skip_offline_cost_characterization_test.dart test/services/audio/play_queue_characterization_test.dart test/providers/queue_provider_test.dart` + `flutter analyze`
  - Fatto quando: salto offline su 10 000 voci con letture DB limitate (soglia scritta nel test).
- [ ] 202.6 Misura e documento d'area (F-100)
  - File: `docs/refactor/audit-completo/misure.md` (righe handler), `../architettura/riproduzione-e-coda.md` (collaboratori).
  - Passi: dimensione del handler dopo i 5 passi; cricchetto: eccezione del file aggiornata (si accorcia).
  - Comando mirato: `bash scripts/ratchet.sh` + `python3 scripts/check_docs_links.py`
  - Fatto quando: eccezione aggiornata; documento allineato.

## Criteri di fine fase
- Tutti i test `test/services/audio` verdi senza modifiche (tranne flip documentati), golden di sequenza identico, analyze pulito, CI verde.

## Tocca a te
Un ascolto di controllo (coda, radio, podcast) sul telefono.

## Note di deviazione
(vuoto)
