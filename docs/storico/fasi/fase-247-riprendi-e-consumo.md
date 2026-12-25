# Fase 247 — «Riprendi» con l'anello vivo e consumo in background

## Obiettivo
L'anello di «Riprendi» mostra il punto raggiunto e si aggiorna mentre si ascolta: posizione per brani e podcast, brano raggiunto sul totale per album, playlist, coda e daylist. In più i difetti di consumo a schermo spento trovati in analisi: timer da 100 ms, scrittura della coda ogni 2 s, annuncio in rete locale, scadenze del karaoke. Nessuna colonna nuova (schema 31), nessun timer periodico nuovo. Fuori: barre e sfondi animati (249, 253), Jam (250-252).

## Riferimenti
Piano: `../../refactor/giro-natale/analisi.md` (F-1570, F-1571, F-1572, F-1650, F-1651, F-1652, F-1653, F-1654, F-1655, F-1656, F-1657, F-1658, F-1660). Chiude F-1570..F-1572, F-1650..F-1653, F-1655, F-1658; F-1654 solo misurato; F-1656/F-1657 senza modifiche (confermati dalle misure).
Decisioni: «Riprendi: anello (giro-natale)», «Annuncio in rete locale a schermo spento (giro-natale)», «Limite di consumo (giro-natale)», «Vincoli di giro-natale»; D-725 (tipi di «Riprendi»).
Codice: `lib/ui/screens/home/resume_rows.dart:156-300` (`_slot`, `_tile`, `_fraction`), `lib/providers/resume_providers.dart:12-40`, `lib/data/repositories/home_sections.dart:49-80` (`ResumeItem`, `recentResumeItems`), `lib/services/audio/resume_point.dart:3-45`, `lib/ui/widgets/broken_ring_painter.dart` (non cambia), `lib/data/repositories/track_repository.dart:477` (`watchResumable`), `lib/providers/player_streams.dart` (`positionProvider`, `durationProvider`), `lib/ui/widgets/smooth_position.dart:18-112`, `lib/services/audio/playback_persistence.dart:40-137`, `lib/ui/screens/lyrics/lyrics_view.dart:176`, `lib/services/share/discovery.dart:50-135`, `lib/providers/share_hub.dart:395`, `lib/services/karaoke/separation_service.dart:386`, `lib/services/karaoke_video/karaoke_video_cache.dart:106`, `lib/providers/karaoke_providers.dart:104`, `karaoke_video_cache_providers.dart:36`, `lib/providers/continue_providers.dart:97-128` (modello del `AppLifecycleListener`).
Rete: 243.3; misure «prima» in `../../refactor/giro-natale/misure.md` (243.7). Nessun mockup nuovo: l'anello è quello di `broken_ring_painter.dart`.
Regole che proteggono i dati: lo stato salvato della riproduzione (`writePlayback`) non cambia formato né nome di chiave, un salvataggio più raro non perde la coda (cambi di brano e pausa salvano subito); l'«ultimo brano raggiunto» si ricava dagli ascolti già registrati (`LastPlay.track`), senza scrivere nulla; errori con `AppLog`; testi nelle 6 lingue con `scripts/arb_add.py` solo se compaiono nuove etichette.

## Task
- [x] 247.1 Progresso per tipo (F-1570, F-1572)
  - File: `home_sections.dart` (`ResumeItem.progress`), `resume_providers.dart`, `track_repository.dart` o `library_queries.dart` (un lettore `reachedIndexInEntry`), `resume_rows.dart`, `test/ui/resume_ring_progress_characterization_test.dart` (ribaltato), `test/data/resume_rows_test.dart`, `resume_wheel_test.dart`.
  - Passi: 1) coda e daylist in riproduzione: `(queueIndex + 1) / queueLength` (3° di 10 = 0,3); 2) album e playlist: posizione del brano di `LastPlay` (il contesto registrato) nell'ordine dell'album (disco, numero) o della playlist, diviso `entry.count`; brano non più nell'elenco = anello vuoto; se la voce suona ora vale la coda; 3) brano e podcast: posizione già salvata (`resumePositionMs` / durata); un brano breve non in riproduzione senza punto salvato resta vuoto; 4) radio: nessun anello pieno (flusso senza durata); 5) il sottotitolo a testo non cambia.
  - Comando mirato: `flutter test test/ui/resume_ring_progress_characterization_test.dart test/ui/resume_wheel_test.dart test/ui/resume_rows_test.dart test/data/resume_rows_test.dart test/providers/resume_providers_test.dart`
  - Fatto quando: coda 3/10 → 0,3; album/playlist con l'ultimo brano → frazione; podcast = posizione; tessere laterali ancora senza colore.
- [x] 247.2 Anello vivo al centro (F-1571, F-1660)
  - File: `resume_rows.dart` (un widget `ResumeRingProgress` con `RepaintBoundary`), `test/ui/resume_ring_live_test.dart`.
  - Passi: 1) solo la tessera centrale che sta suonando legge `positionProvider.select`/`durationProvider` e quantizza all'1 % (al massimo 100 ricostruzioni per brano); nessun timer proprio, nessun `Ticker`; 2) in pausa o in background non ricostruisce; 3) con `MediaQuery.disableAnimationsOf` l'anello si aggiorna comunque senza animazione.
  - Comando mirato: `flutter test test/ui/resume_ring_live_test.dart test/ui/broken_ring_painter_test.dart test/ui/resume_spin_test.dart`
  - Fatto quando: con `positionProvider` finto l'anello passa 0 → 0,5 → 1 a scatti dell'1 %; nessun timer vivo a fine test.
- [x] 247.3 Timer da 100 ms fermo in background (F-1650, F-1652)
  - File: `smooth_position.dart`, `lyrics_view.dart`, `test/ui/smooth_position_test.dart` (ribaltato).
  - Passi: 1) in `SmoothPosition` un `AppLifecycleListener` ferma `_syncTimer` con stato `hidden`/`paused` e lo riavvia riallineando la posizione al ritorno (modello `continue_providers.dart:97-128`), e lo toglie in `dispose`; 2) in `lyrics_view.dart:176` l'ascolto della posizione salta il lavoro fuori da `build` quando `WidgetsBinding.instance.lifecycleState` non è `resumed`; `playback_events.dart` e `progress_frame.dart` restano (solo registrazione e `build`).
  - Comando mirato: `flutter test test/ui/smooth_position_test.dart test/ui/lyrics_view_test.dart`
  - Fatto quando: con `fake_async` il timer non scatta da `paused` e scatta di nuovo da `resumed` con la posizione giusta.
- [x] 247.4 Salvataggio della coda più raro (F-1651) — revisione con modello forte (dati persistiti)
  - File: `playback_persistence.dart`, `test/services/audio/playback_persistence_cadence_test.dart` (ribaltato), `playback_persistence_test.dart`.
  - Passi: 1) un cambio di sola posizione arma il salvataggio a 15 s; un cambio di coda, di brano o di modalità resta a 2 s (se un timer da 15 s è armato lo si accorcia); 2) pausa e fine riproduzione salvano subito, come oggi; 3) il contenuto salvato è identico a prima.
  - Comando mirato: `flutter test test/services/audio/playback_persistence_test.dart test/services/audio/playback_persistence_cadence_test.dart test/services/audio/resume_on_connect_test.dart`
  - Fatto quando: in 60 s di riproduzione simulata ≤ 4 scritture (erano ~30); un cambio di brano scrive entro 2 s; `flutter test test/data/settings_prefs_fixture_test.dart` verde.
- [x] 247.5 Annuncio in rete locale a schermo spento (F-1653)
  - File: `discovery.dart`, `share_hub.dart`, `test/services/share/discovery_test.dart`.
  - Passi: 1) `LanDiscovery.quiet = true` porta l'intervallo da 2 s a 30 s (riarma `_beat`) e `false` lo riporta a 2 s con un annuncio subito; `ShareHub` lo imposta da un `AppLifecycleListener` (`hidden`/`paused` = quieto); 2) il beacon porta il campo facoltativo `iv` (secondi) e chi riceve tiene il peer per `max(peerTtl, 2,5 × iv)`; i peer vecchi senza `iv` valgono 7 s come oggi; 3) lo sweep da 5 s di `share_hub.dart:395` va a 30 s da quieto.
  - Comando mirato: `flutter test test/services/share/discovery_test.dart` (fixture `wire/1.9.0/lan/hello.json` letta uguale)
  - Fatto quando: beacon 2 s da acceso e 30 s da quieto con `fake_async`; un annuncio senza `iv` si legge come prima.
- [x] 247.6 Scadenze del karaoke solo se c'è qualcosa (F-1655)
  - File: `separation_service.dart:386`, `karaoke_video_cache.dart:106`, i due provider, test accanto (`test/services/karaoke*`).
  - Passi: `startExpiry` esegue `expire()` una volta e arma il timer ogni 2 min solo se resta almeno un file da far scadere; si riarma quando un file viene scritto in cache; il timer si ferma quando la cache è vuota.
  - Comando mirato: `flutter test test/services/karaoke test/services/karaoke_video`
  - Fatto quando: con cache vuota nessun timer periodico è vivo; dopo una scrittura lo è.
- [x] 247.7 Prova sul Redmi: guardie di consumo e recupero (F-1654, F-1656, F-1657, F-1658)
  - File: `../../refactor/giro-natale/misure.md` (sezione «dopo 247»).
  - Passi: 1) con APK `.perf` da questo ramo: `scripts/perf_background.py 8bbad1cd --label dopo-247`, più S2 con `--no-enrich --label dopo-247-senza-arricchimento`, e confronto con la base di 243.7 in `misure.md` (S1, S3 e S2 senza arricchimento), `dumpsys` di servizi, allarmi, wakelock senza voci nuove (F-1656/F-1657 confermati); 2) opzionale S4: una Jam in pausa a schermo spento per 5 min (F-1654), solo dispositivi di prova (D-91); 3) `adb shell am kill` dell'app in riproduzione: riaprendo, coda e posizione tornano entro 15 s (F-1658); 4) Shuffle+ a schermo spento su Wi-Fi: svuotata la cache dei brani in streaming, almeno 3 cambi di brano di fila a schermo spento, poi lo stesso con `adb shell dumpsys deviceidle force-idle` (alla fine `unforce`): ogni brano non precaricato deve partire; 5) regole telefono di `.claude/pilot.md`, volume 0.
  - Comando mirato: nessuno (misura)
  - Fatto quando: CPU, PSS e mAh stimati in background non superano la mediana base oltre la sola oscillazione dei due giri della base; tabella aggiunta in `misure.md`.
- [x] 247.9 Arricchimento fermo quando l'app è in background e non suona (F-1876, chiesto dall'utente il 2026-12-20) — si fa prima di 247.7
  - File: `enrich_completer_providers.dart` (`_blocked`, `recheck`), `startup_providers.dart` (chi lo avvia), `test/providers/` accanto ai test del completamento.
  - Passi: 1) solo Android: con l'app non visibile (`hidden`/`paused`) **e** nessuna riproduzione in corso il giro si ferma (in pausa il servizio lascia il primo piano e rilascia il WakeLock: CPU e rete possono essere sospese e le richieste scadono); 2) riparte da solo, dal punto salvato, quando l'app torna visibile o la musica riprende; la pausa messa a mano resta a mano; 3) una richiesta interrotta così non segna «non trovato» né un errore di rete sul brano; 4) durante la riproduzione a schermo spento continua come oggi; 5) controllare se altri lavori di rete di fondo (nazioni degli artisti, uscite) hanno lo stesso difetto e applicare la stessa condizione, senza timer nuovi.
  - Fatto quando: con stati finti, in background e in pausa nessuna richiesta parte, riaprendo o premendo Riproduci il giro riprende; S2 con l'arricchimento acceso sta nella soglia di S2 senza arricchimento.
- [x] 247.10 Il servizio resta in primo piano mentre il brano dopo si carica (F-1877) — si fa prima di 247.7
  - Difetto (letto nel codice il 2026-12-20, da riprodurre): `media_session_publisher.dart:142` pubblica `playing` solo con `BackendState.playing`; durante il caricamento di un brano in streaming non precaricato vale `false`, quindi `AudioService.java:560` (`androidStopForegroundOnPause`) lascia il primo piano e rilascia il WakeLock proprio quando serve la rete. A schermo spento il brano può non partire; da Android 12 rientrare in primo piano dallo sfondo può anche essere rifiutato.
  - File: `media_session_publisher.dart`, `codecore_audio_handler.dart` (stato «sta per suonare»: `_ls.waitingStream && _ls.playWhenReady && !_ls.loadPaused`, vedi riga 195), i test accanto; il plugin vendorizzato solo se non basta.
  - Passi: 1) riprodurre sul Redmi (passo 4 di 247.7) e con un test; 2) finché l'utente vuole ascoltare e il brano si carica o riempie il buffer, la sessione resta `playing: true` con `processingState` loading/buffering; 3) pausa, errore finale, fine coda e rete assente senza altri brani la riportano a `false`: mai un WakeLock tenuto senza fine; 4) controllare notifica, widget, auto e Jam, che leggono lo stesso stato.
  - Fatto quando: fra due brani in streaming non precaricati il servizio non lascia mai il primo piano; dopo pausa o errore sì; la prova a schermo spento di 247.7 passa.
- [x] 247.8 Documenti
  - File: `../../architettura/riproduzione-e-coda.md` (cadenza del salvataggio), `piattaforme.md` (annuncio quieto), `../../features.md` («Riprendi»), `../../decisioni.md` se serve.
  - Fatto quando: `python3 scripts/check_docs_links.py` pulito.

## Criteri di fine fase
`flutter analyze`; `flutter test test/ui/resume_ring_progress_characterization_test.dart test/ui/resume_ring_live_test.dart test/ui/smooth_position_test.dart test/services/audio test/services/share/discovery_test.dart test/services/karaoke test/services/karaoke_video test/data/resume_rows_test.dart`; `flutter test test/architecture/ratchet_test.dart` (nessun file > 600 righe, nessun ciclo nuovo) e `bash scripts/guardie.sh`; test di 247.9 e 247.10; misure 247.7 dentro le soglie di `misure.md`.

## Tocca a te
Provare «Riprendi» a mano su un album e su una playlist (l'anello cresce); coprire il focus audio: durante la musica avviare per 30 s un video in un'altra app e tornare (F-1658).

## Note di deviazione
- Un'app vecchia (senza `iv`) fa scadere in 7 s un dispositivo nuovo in background: l'elenco di Condividi/Jam può sfarfallare finché non sono aggiornati tutti (D-1166).
- Il controllo orario delle uscite non è fermato in background: fuori dall'ambito.
- L'anello vivo parte dalla base `(indice+1)/lunghezza` (D-1163).
- Decisioni: D-1161..D-1166.
- Dalla misura di 243.7: in pausa a schermo spento l'arricchimento continua a riprovare servizi che scadono e porta la CPU da 0,5 % a 1,2–3,8 %. L'utente ha chiesto di fermarlo in quei casi: task 247.9.

## Note di deviazione (247.7, 2026-12-21)
S3 ripetuto 4 volte alternando base e 247: stessa CPU (54,6–57,6 % base contro 54,6–55,9 % 247); il PSS oscilla fino a 15 MB (~5 %) fra due giri della stessa build, quindi il +3,3 % (7 MB) di S2 sta dentro l'oscillazione. F-1877 (brano in streaming non precaricato a schermo spento) non provato sul telefono perché la libreria di prova era locale: coperto dai test (`media_session_publisher_test`, `play_pending_test`). `am kill` funziona solo dopo una pausa (con il servizio in primo piano non fa nulla), recupero in 3,7 s. Jam S4 saltata (facoltativa). Dettagli in `../../refactor/giro-natale/misure.md`.
