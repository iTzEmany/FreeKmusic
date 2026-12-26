# Fase 243 — Rete di test e misure «prima»

## Obiettivo
Prima di ogni modifica al prodotto: test che fissano il comportamento di oggi nelle aree di giro-natale e misure di batteria, processore, RAM e frame sul Redmi con il codice di `master` (`afb3a046`). Nessun file in `lib/`, `android/`, `third_party/`, `docs/site/` cambia.

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` («Rete», «Metriche e comandi», «Protocollo di misura»). Chiude F-1663 (`perf_device.py` non misura lo sfondo); tocca F-1664 (il pacchetto `.perf` non è l'app vera).
Decisioni: «Limite di consumo (giro-natale)», «Vincoli di giro-natale», «Piano di giro-natale».
Codice: `scripts/perf_device.py` (classe `Device`, `build`, `main` con guardia `__main__`), `scripts/perf_library.py`, `test/fixtures/wire/1.9.0/` (jam, sync, lan), `test/fixtures/prefs/1.9.0*.json`, `test/services/share/fragment_vectors.json`. Telefoni: `.claude/pilot.md` § Telefoni.
Regola dei test: ogni test crea la sua cartella temporanea e chiude tutto prima di cancellarla; orologio, seme casuale e timer finti (`fake_async`); nessuno stato globale. Un test che fissa l'oggi porta in testa il commento `// Flipped by F-NNNN (fase N)`: la fase indicata lo riscrive.
Il file di test sta nella cartella del codice che pinna (`test/services/share/`, `test/data/sync/`, `test/ui/`, `test/jam/`, `test/providers/`).

## Task
- [x] 243.1 Link e m3u8 di oggi (F-1524..F-1533)
  - File: `test/services/online/ytdlp/share_links_characterization_test.dart`, `test/services/share/share_m3u8_characterization_test.dart`, `test/services/share/fk_old_vectors_test.dart`, `test/fixtures/share/fk_old.txt`.
  - Passi: 1) `classifyYoutubeUrl` su 10 URL (watch, music.youtube.com/watch oggi `other`, playlist, browse, youtu.be, host ostile) e `routeSharedText` con solo un link; 2) byte esatti di `shareM3u8Body` per 3 brani (id, riga-ricerca, titolo con virgola e accento) e `readM3u` sul file prodotto (pinna cosa fa con le righe http); 3) con uno script usa-e-getta fuori dal repo (`encodeShareFragment`) genera 4 link veri FK1/FK2 (id, righe-ricerca, unicode) in `fk_old.txt`, mai rigenerati; il test li decodifica con id, titolo e righe attese.
  - Comando mirato: `flutter test test/services/online/ytdlp test/services/share/share_links_characterization_test.dart test/services/share/share_m3u8_characterization_test.dart test/services/share/fk_old_vectors_test.dart && node --test test/site`
  - Fatto quando: verdi su `master`; ribaltati da F-1526 (244), F-1530/F-1533 (245).
- [x] 243.2 Sync, traduzione, streaming di oggi (F-1534..F-1539)
  - File: `test/data/sync/text_entry_wire_characterization_test.dart`, `test/data/stream_row_persistence_characterization_test.dart`, `test/providers/translation_clear_characterization_test.dart`.
  - Passi: 1) `TextEntry` con soli plain/synced/curiosities (fixture `wire/1.9.0/sync/texts.json`), voce con tre testi vuoti scartata (`tables_sync.dart:85`), `texts()` filtra `kind==0` (`playlist_sync_texts.dart:13`); 2) `saveStream`, riapri il DB: colonne presenti, `coverKey` vuoto senza arricchimento; 3) `LyricsTranslationNotifier`: `clearFor` al cambio brano.
  - Comando mirato: `flutter test test/data/sync test/data/stream_row_persistence_characterization_test.dart test/providers/translation_clear_characterization_test.dart`
  - Fatto quando: verdi; ribaltati da F-1534/1535 (246), F-1538 (246).
- [x] 243.3 Riprendi e consumo di oggi (F-1570..F-1572, F-1650, F-1651, F-1653)
  - File: `test/ui/resume_ring_progress_characterization_test.dart`, `test/services/audio/playback_persistence_cadence_test.dart`; casi in `test/ui/smooth_position_test.dart` e `test/services/share/discovery_test.dart`.
  - Passi: 1) `progress` nullo per album, playlist, coda, radio; da `resumePositionMs` per ≥ 20 min e podcast; tessere laterali 0; 2) con `fake_async`, numero di `writePlayback` in 60 s di riproduzione simulata e contenuto (coda intera ogni 2 s); 3) «timer attivo con app in background» in `smooth_position_test`; 4) beacon `interval` 2 s in `discovery_test`.
  - Comando mirato: `flutter test test/ui/resume_ring_progress_characterization_test.dart test/services/audio/playback_persistence_cadence_test.dart test/ui/smooth_position_test.dart test/services/share/discovery_test.dart`
  - Fatto quando: verdi; ribaltati da F-1570/1572 e F-1651 (247), F-1650 e F-1653 (247).
- [x] 243.4 Player, pannelli e Jam di oggi (F-1550..F-1561, F-1573..F-1584)
  - File: `test/ui/now_playing_layout_characterization_test.dart`, `test/jam/jam_older_peer_characterization_test.dart`, `jam_request_busy_characterization_test.dart`, `jam_player_controls_characterization_test.dart`, `jam_listen_characterization_test.dart`.
  - Passi: come «Rete» punti 4 e 6: peek ≈105 dp su 800 e ≈32 su 640, tetto copertina `min(460, h·0,36)`, 4 pannelli, «Cerca testo» in 2 tocchi; `JamState` 1.9.0 (fixture `wire/1.9.0/jam`) si legge, chiavi ignote (`rep`) ignorate, comando ignoto → `invalid`; seconda richiesta = `busy` (host LAN e remoto); casuale/ripeti nascosti, cuore assente, timer sul player locale; in Jam `registerPlay` non chiamato. Golden `desktop_*_now_playing*` non toccati.
  - Comando mirato: `flutter test test/ui/now_playing_layout_characterization_test.dart test/jam`
  - Fatto quando: verdi; ribaltati da 248, 250, 251, 252.
- [x] 243.5 Sfondi, caselle, statistiche, impostazioni di oggi (F-1590..F-1637)
  - File: `test/ui/custom_theme_json_compat_test.dart` (+ 3 JSON `customThemes` v1 solid/gradient/image in `test/fixtures/prefs/`), `test/ui/input_shape_characterization_test.dart`, `test/ui/artist_avatar_source_test.dart`, `test/data/settings/download_choice_characterization_test.dart`, `test/ui/settings_pages_snapshot_test.dart`.
  - Passi: come «Rete» punti 7-10: decode/ri-encode identici; raggio 999 e i 6 override; `ArtistAvatar` ignora `artistKey`; tabella completa quality × format → argomenti yt-dlp ed estensione (oracolo della scelta unica, incluso MP3 192 + Alta); elenco pagina › gruppo › titolo con `debugIsDesktopOverride`; 4 eccezioni dati mobili.
  - Comando mirato: `flutter test` sui cinque file + `test/ui/settings_index_test.dart`
  - Fatto quando: verdi; `custom_theme_json_compat_test` resta vero dopo il giro, gli altri sono ribaltati da 253-256.
- [x] 243.6 `scripts/perf_background.py` (F-1663)
  - File: `scripts/perf_background.py` (nuovo), niente altro.
  - Passi: 1) `from perf_device import Device, build, PKG`; argomenti `device`, `--label`, `--apk`, `--no-push`, `--scenarios S1,S2,S3`, `--scale` (1 = minuti del protocollo, 0.1 per la prova); `--selftest` esegue assert sui parser con testi `dumpsys` incollati nel file; 2) prima: annota `stay_on_while_plugged_in`, `screen_off_timeout`, luminosità, mette `stay_on 0`, `dumpsys battery unplug`; alla fine (anche su errore, `try/finally`) `battery reset` e i tre valori; 3) ogni giro: `batterystats --reset`; `/proc/<pid>/stat` e `/proc/<pid>/task/*/stat` (CPU % e thread più caldi) a inizio e fine; a metà e fine `dumpsys activity services`, `alarm`, `jobscheduler`, `power` (wakelock) filtrati su `freekmusic`; a fine `meminfo` (PSS, Java/Native/Graphics) e `batterystats` (righe «Estimated power use», `cpu=`, `wake=`, `wifi=`, «partial wake locks»); 4) S0 riscaldamento 2 min scartato; S1 suono con schermo spento 2×10 min, S2 pausa in background schermo spento 2×8, S3 player aperto luminosità minima 1×5 (solo CPU e PSS); `am force-stop` + `am start` prima di ogni scenario; volume 0; 5) scrive `build/perf/background-<label>.json` e `.md` (mediana, differenza fra i due giri, spread %); errori con messaggio, mai traceback muto.
  - Comando mirato: `python3 scripts/perf_background.py --selftest && python3 scripts/perf_background.py 8bbad1cd --label prova --scale 0.1 --scenarios S2`
  - Fatto quando: selftest verde; la prova breve scrive il `.md`, e dopo `settings get` dei tre valori e `dumpsys battery` il telefono è com'era.
- [x] 243.7 Misure «prima» sul Redmi
  - File: `docs/storico/refactor/giro-natale/misure.md` (nuovo).
  - Passi: 1) `ListAgents`, avvisa le chat; `device.sh preflight/take/snapshot/unlock 8bbad1cd`; batteria > 40 %, volume 0; 2) APK `.perf` dal commit `afb3a046` (da un worktree se `master` è andato avanti nel codice); libreria `scripts/perf_library.py`; 3) `scripts/perf_background.py 8bbad1cd --label prima`; 4) `scripts/perf_device.py 8bbad1cd --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label prima` e un giro `--real` con l'APK `CODECORE_PERF_REAL` (solo lettura, F-1664); 5) in `misure.md`: ambiente (Android, commit, sha APK, libreria), tabelle S1/S2/S3 con i due giri, mediana, spread, elenco di servizi/allarmi/wakelock, frame p95 e jank, e una tabella «Soglie» (mediana + oscillazione misurata) che la fase 258 userà; spread ≥ 10 % = «non concludente», ripetere il giro; 6) `device.sh restore/release`, rimuovi l'APK `.perf` se non c'era e i brani copiati, `scripts/pulizia-auto.sh`.
  - Comando mirato: nessuno (misura); poi `python3 scripts/check_docs_links.py`
  - Fatto quando: `misure.md` ha S1, S2, S3 e frame con spread < 10 % (o la nota «non concludente» e il giro ripetuto); `git status` mostra solo test, fixture, `scripts/perf_background.py` e docs.

## Criteri di fine fase
`flutter analyze` pulito; `flutter test` sui file nuovi verde; `node --test test/site`; `python3 scripts/perf_background.py --selftest`; `git diff --stat origin/master -- lib android third_party docs/site` vuoto; `python3 scripts/check_docs_links.py`; telefono libero e ripristinato (`device.sh free`).

## Tocca a te
Lasciare il Redmi fermo, in Wi-Fi e senza chiamate per circa 50 minuti della misura (7); nessuna altra azione.

## Note di deviazione
- 243.1: con Node 24 `node --test test/site` fallisce (prende la cartella per un modulo): si usa `node --test test/site/*.test.mjs`. `readM3u` riconosce già le righe `music.youtube.com/watch?v=`; le righe-ricerca restano senza indirizzo.
- 243.2: `clearFor` non scatta al cambio di brano ma quando cambia il testo del brano (`track_ops.dart`); la copertina di una riga in streaming è `null`, non vuota. I test fissano questo.
- 243.6: la prova breve sul Redmi ha trovato due errori di lettura, corretti: i mAh erano quelli della prima app dell'elenco, e i blocchi di risveglio non si vedevano perché `dumpsys power` riporta il numero utente e non il nome del pacchetto. Aggiunto il controllo che la riproduzione sia ancora nello stato atteso a fine giro.
- 243.6: dopo la revisione un giro con musica, schermo o app nello stato sbagliato fallisce e non entra nella mediana; i mAh si leggono subito a fine finestra; il risultato riporta APK, build di Android, numero di file, carica e temperatura.
- 243.3: l'anello di «Riprendi» di una coda mostra la posizione salvata nel brano (0 se non c'è), non è nullo; album, playlist, radio e Daylist danno 0. Del beacon si fissano i valori di serie (2 s, scadenza 7 s), non un beacon vivo.
- 243.4: il bordo del testo misura 112 dp su 800, 80 su 640 e 0 su 500 (il piano diceva ≈105 e ≈32); la copertina è 280, 152 e 460 dp. Il pannello dei crediti non c'è se il brano non ne ha: i pannelli sono 3. Un comando Jam ignoto non risponde `invalid`: `tryParse` dà null, l'host in rete locale risponde 400 e il ponte a distanza scarta il messaggio.
- 243.5: i 6 raggi diversi da 999 sono 2 nella segnalazione di errori e 2 in «Ricevi» (4, quello di serie), più i due editor di testi e traslitterazione (12). La tabella dei download ha 12 righe con ffmpeg e 12 senza.
- 243.7: il giro `--real` non si fa (sul Redmi l'app vera non è installata); in più rispetto al piano, due giri in pausa con l'arricchimento spento (`--no-enrich`): con l'arricchimento acceso lo spread era del 105 % per le ricerche in rete che scadono a schermo spento, quindi la base di S2 è quella senza. L'app in pausa tolta dai recenti non si misura: in 2 prove su 2 Android ha chiuso subito il processo (`am_kill … remove task`); in una prova precedente era rimasto vuoto in memoria, senza servizio.
- Fuori piano: `jam_mixed_test` «a good code joins» falliva sotto carico per una pausa fissa di 300 ms; ora aspetta la richiesta (`docs/flaky.md`).
