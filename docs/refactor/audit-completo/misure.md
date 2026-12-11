# Misure di base del refactor audit-completo

Misurate il 2026-12-05 sul commit `00a9af2c` (branch `test/181-rete-di-sicurezza`). Fra quel commit e `eb39a1b1` la cartella `lib/` non cambia, quindi i valori di codice valgono anche per `eb39a1b1`. I comandi sono quelli di `rete.md` §4 dove esistono, altrimenti il comando eseguito è scritto per esteso.

| Misura | Valore | Comando esatto | Data | Commit |
|---|---|---|---|---|
| `flutter analyze`: problemi | 0 | `flutter analyze` | 2026-12-05 | 00a9af2c |
| File in `lib/` > 600 righe (esclusi `*.g.dart` e `l10n`) | 33 file | `find lib -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' ! -path '*/l10n/*' -exec wc -l {} + \| awk '$2!="total" && $1>600' \| wc -l` | 2026-12-05 | 00a9af2c |
| File più grande | `lib/services/audio/codecore_audio_handler.dart`, 2475 righe | `find lib -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' ! -path '*/l10n/*' -exec wc -l {} + \| grep -v ' total$' \| sort -rn \| head -n 1` | 2026-12-05 | 00a9af2c |
| `codecore_audio_handler.dart` dopo i 5 passi della fase 202 (ListenTracker, EpisodeBookmarks, RadioSession, KaraokeLink, PlayableFinder) | 2093 righe (da 2475; i cinque collaboratori: 828 righe in tutto) | `wc -l lib/services/audio/codecore_audio_handler.dart` | 2026-12-08 | 87bd1401 |
| `codecore_audio_handler.dart` dopo la fase 203 (facciata) e i suoi collaboratori | facciata 567 righe (da 2093); `queue_editor` 185, `playback_events` 283, `play_controls` 276, `window_control` 117, `volume_control` 61, `player_state` 25 (nuovi); `track_loader` 401, `stream_loader` 333, `load_failure_policy` 230, `media_session_publisher` 236, `remote_link` 87, `resume_restorer` 65, `load_state` 106; nessuna eccezione `size` per il file | `wc -l lib/services/audio/*.dart` | 2026-12-08 | (fase 203) |
| Metodi `build` > 150 righe | 15 file | `dart tool/import_cycles.dart --all \| grep -c '^build '` | 2026-12-05 | eb39a1b1 |
| Metodi `build` > 150 righe dopo W5 (fase 210) | 0 file (da 15) | `dart tool/import_cycles.dart --all \| grep -c '^build '` | 2026-12-10 | 1a8e47fc |
| File in `lib/ui` > 600 righe dopo W5 (fase 210); il più grande | 0 file; `lib/ui/shell/app_shell.dart`, 589 righe | `find lib/ui -name '*.dart' -exec wc -l {} + \| awk '$2!="total" && $1>600' \| wc -l` e `... \| grep -v ' total$' \| sort -rn \| head -n 1` | 2026-12-10 | 1a8e47fc |
| File in `lib/` > 600 righe dopo W5 (fase 210) | 7 file (da 33), tutti in `lib/services/` | stesso comando della riga «File in `lib/` > 600 righe» | 2026-12-10 | 1a8e47fc |
| Cicli di import | fra file: 12 (399 archi dentro i cicli); fra cartelle di `services/`: 1 (43 archi) | `dart tool/import_cycles.dart` | 2026-12-05 | eb39a1b1 |
| Cicli di import dopo fase 211.4 | fra file: 3 (330 archi dentro i cicli, da 12 e 365); fra cartelle di `services/`: 0 | `dart tool/import_cycles.dart` | 2026-12-10 | 6e99cfac |
| Catch muti | 0 | `perl -0ne '$n++ while /catch \(\w+\)\s*\{\s*\}/g; END{print $n+0}' $(find lib -name '*.dart')` | 2026-12-05 | 00a9af2c |
| Righe in `lib/` rispetto a v1.9.0 | 20 file cambiati, +321 / -56 | `git diff --shortstat v1.9.0..HEAD -- lib` | 2026-12-05 | 00a9af2c |
| Suite completa: esito | 8471 passati, 49 saltati, 0 falliti | `flutter test --reporter json > build/t.json` (un giro, 31 min 37 s) | 2026-12-05 | 00a9af2c |
| Test più lenti (per file, somma dei test) | vedi sotto | stesso giro, durata per file dal JSON | 2026-12-05 | 00a9af2c |
| Durata CI di PR (mediana, run verdi) | 56,2 min | `gh run list --workflow=ci.yml --event pull_request --limit 20 --json createdAt,updatedAt,conclusion` (mediana di updatedAt−createdAt su 17 run verdi) | 2026-12-05 | 00a9af2c |
| APK full arm64-v8a (v1.9.0) | 102 275 109 byte (≈ 102,3 MB) | `gh release view v1.9.0 --json assets --jq '.assets[] \| "\(.name) \(.size)"'` | 2026-12-05 | 00a9af2c |
| APK lite arm64-v8a (v1.9.0) | 41 839 592 byte (≈ 41,8 MB) | stesso comando | 2026-12-05 | 00a9af2c |
| AppImage (v1.9.0) | 112 695 800 byte (≈ 112,7 MB) | stesso comando | 2026-12-05 | 00a9af2c |
| RSS desktop con griglia 3000 brani | max 1 081 MiB (1 107 304 KiB), a regime ≈ 1 070 MiB (ultimi campioni), build debug | `env -u WAYLAND_DISPLAY HOME=<home vuota> FREEKMUSIC_NON_UNIQUE=1 GDK_BACKEND=x11 xvfb-run -a -s "-screen 0 1280x800x24" flutter test integration_test/perf_test.dart -d linux`, RSS campionato ogni 2 s con `ps -o rss= -p <pid>` sul binario `freekmusic`; il test poi fallisce dopo la misura «Ricerca» (causa non isolata) | 2026-12-05 | f76b23ac |

## Test più lenti

Durata per file, somma delle durate dei singoli test nel giro JSON (la suite gira in parallelo, quindi la somma è maggiore del tempo di parete):

1. `test/data/backup_merge_tables_test.dart`: 100,3 s
2. `test/services/backup/restore_service_test.dart`: 67,1 s
3. `test/ui/track_actions_test.dart`: 61,1 s
4. `test/ui/app_shell_test.dart`: 49,8 s
5. `test/ui/library_screen_test.dart`: 44,5 s
6. `test/goldens/screens_golden_test.dart`: 43,2 s
7. `test/providers/shuffle_plus_test.dart`: 34,2 s
8. `test/ui/podcast_screens_test.dart`: 32,2 s
9. `test/services/shuffle_plus/genre_mix_test.dart`: 28,7 s
10. `test/goldens/desktop_widths_golden_test.dart`: 28,0 s

Il target di `rete.md` §4 è ≤ 5 s per file: oggi nessuno dei dieci lo rispetta. Il calcolo è stato fatto con uno script in `scratchpad` (non nel repo), che legge `build/t.json` con `python3 -I`.

## Test più lenti dopo la fase 218

Misura del 2026-12-11 (branch `test/218-fast-reliable-tests`), `flutter test --reporter json test/ui/track_actions_test.dart test/ui/app_shell_test.dart > build/t3.json`, durata per singolo test (JSON, con il carico di altre chat sulla macchina): 105 test, somma 79,8 s (prima: 58 s + 47 s = 105 s di somma per file). Il più lento è 4,8 s, quindi i dieci più lenti dei due file sono tutti ≤ 5 s:

| Test | Durata |
|---|---|
| `track_actions`: «⋯ → menu groups → «Vai all'album» opens the album» | 4,8 s |
| `app_shell`: «closing the app is not intercepted by the shell…» | 2,7 s |
| `app_shell`: «wide: a tab sheet blocks the queue panel behind it» | 2,0 s |
| `app_shell`: «opening an album keeps mini-player and bar; back closes it» | 2,0 s |
| `app_shell`: «phone: a root page is back at the top after other tabs» | 1,7 s |
| `app_shell`: «phone: leaving a tab closes its page; the active tab pops to its root» | 1,7 s |
| `app_shell`: «phone: leaving a tab and coming back resets it» | 1,7 s |
| `track_actions`: «a track with a bookmark says where it resumes and offers a restart» | 1,5 s |
| `track_actions`: «tracks listed in Library; tap plays and shows the mini-player: favourite…» | 1,5 s |
| `app_shell`: «the mini-player label is title and artist, with no progress value» | 1,5 s |

Altri file non rimisurati in questa fase (la suite completa è in CI, non in locale): la lista per file della tabella sopra resta quella del 2026-12-05.

## Note

- **RSS desktop (3000 brani)**: misurato in build di debug (`flutter test -d linux` ricompila da sé), campionando `ps -o rss=` ogni 2 s; `perf_test.dart` su Linux si ferma dopo «Ricerca» (causa da guardare nelle fasi 224/229), il valore vale per il giro eseguito.
- **Metodi `build` > 150 righe e cicli**: dal cricchetto (181.10); il cricchetto congela gli archi dentro i cicli, perché il numero di componenti resta 1 anche quando un ciclo cresce.

## Mi A3 (build `--profile` con `CODECORE_PERF`)

Build: `flutter build apk --profile` con `CODECORE_PERF=true` (lo fa `scripts/perf_device.py`; non è `--release`), app `com.freekmusic.player.perf`, Mi A3 (Android 11), data 2026-12-05, commit `f76b23ac` (con le correzioni di `perf_device.py`: risveglio e sblocco a inizio scenario, grant di `READ_EXTERNAL_STORAGE`). Comando: `PERF_UNLOCK="$HOME/.claude/scripts/device.sh unlock 0d7ae9df206e" python3 scripts/perf_device.py 0d7ae9df206e --label base --runs 5 --no-build` (APK del 2026-12-05 02:02). Output grezzo in `build/perf/base.md` (fuori dal repo). Libreria di prova: 3000 brani in 300 album (`python3 scripts/perf_library.py`).

| Misura | Valore |
|---|---|
| Scansione «Tutti i brani» (3000 brani) | 37,1 s (14,3-37,1 s nei tre giri) |
| Avvio a freddo, mediana di 15 avvii (`am start -W`, TotalTime) | 3038 ms (mediane dei tre giri: 3149, 3038, 2993; singoli 2908-3604 ms) |
| Da `main` al primo frame, mediana | 777 ms |
| PSS totale | 224 MB (224, 224, 225) |

Tabella degli scenari: mediana di 3 giri (etichette `base`, `base2`, `base3`, stesso APK e stesso comando con `--label` diverso), valore per valore; la mediana è per colonna e il numero di frame è quello mediano. Avvio a freddo: mediana di tutti i 15 avvii (5 per giro).

| Scenario | Frame | build p50/p90/p99 ms | raster p50/p90/p99 ms | > 16,7 ms |
|---|---|---|---|---|
| Pallino schede | 381 | 2,4/6,6/36,3 | 5,9/12,2/23,2 | 6,5 % |
| Tutti i brani | 599 | 12,6/21,4/36,0 | 5,8/9,0/29,1 | 37,9 % |
| Album | 927 | 2,8/6,1/11,0 | 6,3/8,7/15,3 | 0,9 % |
| Libreria Tutto→Playlist→Album→Artisti | 1153 | 3,5/8,7/21,8 | 6,8/12,1/22,1 | 5,6 % |
| Ricerca «notte» | 218 | 3,1/8,1/11,3 | 4,2/6,8/11,7 | 0,8 % |
| Scroll Libreria | 926 | 2,8/6,1/10,9 | 7,1/8,9/16,3 | 1,0 % |
| Lente Libreria | 896 | 3,9/8,4/19,1 | 5,6/9,3/18,7 | 3,3 % |
| Scroll Tutti i brani | 887 | 5,6/16,4/25,4 | 6,2/9,1/19,4 | 11,7 % |
| Cambio scheda | 856 | 3,2/8,6/28,0 | 6,4/13,6/23,6 | 6,5 % |
| Apri album | 506 | 3,3/8,2/18,1 | 7,2/11,9/19,1 | 3,7 % |

F-1400: avvio a freddo 3,1 s in build perf (mediana di 15) contro i ~15,6 s misurati in debug: il costo era della build debug, non dell'app. Il punto debole del profilo è «Tutti i brani» (37,9 % dei frame oltre 16,7 ms, build p50 12,6 ms).

## Dopo Flutter 3.50 (fase 197, 2026-12-07)

Stesso Mi A3 e stessa libreria, nello stesso giorno: `f350` è il ramo della fase 197 (Flutter 3.50.2, commit `d63787a1`), `base0712` è master `63f23e1f` con Flutter 3.47.9, per separare l'SDK dallo stato del telefono (sul telefono ci sono 81 brani in più rispetto al 5/12). Un giro da 5 avvii per etichetta: `PERF_UNLOCK=… python3 scripts/perf_device.py 0d7ae9df206e --label f350|base0712 --runs 5 --no-push`. In `perf_device.py` lo scenario «Apri album» parte ora dalla scheda Album (alfabetica): «Tutto», ordinato per ascolto recente, metteva in cima gli album degli 81 brani in più. Output grezzi in `build/perf/` (fuori dal repo).

| Misura | 3.47 (`base0712`) | 3.50 (`f350`) |
|---|---|---|
| Avvio a freddo, mediana di 5 | 2796 ms | 2698 ms (−3,5 %) |
| Da `main` al primo frame, mediana | 621 ms | 576 ms |
| PSS totale | 256 MB | 245 MB |
| APK full arm64-v8a release | 102 275 109 byte (v1.9.0) | 102 258 751 byte (−0,02 %) |
| APK lite arm64-v8a release | 41 839 592 byte (v1.9.0) | 41 832 602 byte (−0,02 %) |
| AppImage | 112 695 800 byte (v1.9.0) | 112 949 752 byte (+0,23 %) |

APK 3.50 costruiti in locale con la chiave di debug (`flutter build apk --release --split-per-abi`, lite con `CODECORE_LITE=1` e `--dart-define=CODECORE_YOUTUBE=false`, come in `release.yml`).

| Scenario | raster p90 3.47 → 3.50 (ms) | > 16,7 ms 3.47 → 3.50 |
|---|---|---|
| Pallino schede | 16,5 → 13,5 | 11,8 % → 8,1 % |
| Tutti i brani | 9,5 → 15,4 | 27,8 % → 20,3 % |
| Album | 13,7 → 7,2 | 5,9 % → 0,6 % |
| Libreria Tutto→Playlist→Album→Artisti | 12,1 → 17,3 | 6,2 % → 15,2 % |
| Ricerca «notte» | 9,1 → 9,3 | 3,0 % → 4,0 % |
| Scroll Libreria | 11,2 → 17,1 | 5,0 % → 14,0 % |
| Lente Libreria | 16,0 → 17,7 | 6,8 % → 16,6 % |
| Scroll Tutti i brani | 13,3 → 16,0 | 14,2 % → 14,8 % |
| Cambio scheda | 14,4 → 16,5 | 7,6 % → 10,7 % |
| Apri album | 10,2 → 17,3 | 6,0 % → 15,4 % |

Soglie della fase rispettate (avvio ≤ +5 %, APK ≤ +2 %). Il raster peggiora con la 3.50 nelle viste della Libreria (p90 intorno a 17 ms, frame oltre 16,7 ms da 5-7 % a 14-16 %); un giro per etichetta, quindi da ripetere prima di cercarne la causa (in `docs/prossimi-lavori.md`).

## Dopo avvio (fase 214, Redmi)
Il Mi A3 non c'è più: base e ramo misurati entrambi sul Redmi Note 9 Pro (`8bbad1cd`, Android 10), build profile, `scripts/perf_device.py 8bbad1cd --label <l> --runs 15` (10/12/2026). Base = master `ce5e7b6e`, misurata prima e dopo il ramo per stimare la deriva.

| Misura | base (`redmi-base15`) | ramo 214 (`redmi-avvio15`) | base di nuovo (`redmi-base15b`) |
|---|---|---|---|
| Avvio a freddo, mediana (min–max) | 757 ms (727–774) | 772 ms (744–904) | 744 ms (709–776) |
| Da `main` al primo frame | 344 ms | 349 ms | 343 ms |
| Fine dei passi prima di `runApp` (ultimo segno `startup`) | 179 ms | 188 ms | 172 ms |

Esito: nessun guadagno misurabile (+15–28 ms, dentro la deriva di 13 ms fra i due giri di base); l'obiettivo del –30 % non è raggiunto. Causa: sul Redmi i passi resi paralleli valgono in tutto ~180 ms e l'avvio è dominato dal motore Flutter fino al primo frame; il 3,1 s del Mi A3 non è confrontabile. Il ramo resta per lo splash nativo, l'ordine provato da test e il segno `markReady` prima di `runApp`.


## Dimensione dell'APK full (fase 217.4, F-517, 2026-12-11)

Comando: `flutter build apk --release --analyze-size --target-platform android-arm64` (6 min, chiave di debug, albero del ramo `ci/217-security-and-duration`). Risultato: APK universale 250,5 MB (239 MB compressi), perché le librerie JNI di youtubedl-android/ffmpeg ci sono per tutte le ABI nonostante `--target-platform`; l'APK per ABI di rilascio (`--split-per-abi`) è quello della tabella sopra (≈ 102 MB arm64).

| Voce | Peso |
|---|---|
| `lib/arm64-v8a` (nativo: Python/yt-dlp/ffmpeg, libmpv, Flutter, Rust) | 89 MB |
| `lib/armeabi-v7a` | 63 MB |
| `lib/x86_64` | 78 MB |
| Codice Dart AOT (decompresso), di cui `package:codecore` 9 MB, `flutter` 3 MB | 22 MB |
| `classes.dex` | 3 MB |
| `assets/` (flutter_assets 735 KB, modelli ML Kit 860 KB) | 1,6 MB |

Cosa pesa: quasi tutto è nativo (≈ 89 MB su 97-102 MB dell'APK arm64), gli asset e il Dart sono marginali. Azioni a costo basso (solo note, nessuna applicata): (1) verificare con `--analyze-size` per ABI se ffmpeg di youtubedl-android può diventare un download opzionale (stima 20-30 MB, da misurare); (2) `ndk.abiFilters` per togliere x86_64 dall'APK universale, senza effetto sugli APK per ABI; (3) `package:pointycastle` (894 KB) e `archive` (741 KB) sono i soli pacchetti Dart sopra mezzo MB oltre ai framework.

## Dopo UI (fase 224, Redmi, 2026-12-11)

Il Mi A3 non c'è più: base rifatta sul Redmi Note 9 Pro `8bbad1cd` (Android 10, MIUI) lo stesso giorno, con la stessa libreria di prova (3000 brani, 300 album). Comando: `PERF_UNLOCK="$HOME/.claude/scripts/device.sh unlock 8bbad1cd" python3 scripts/perf_device.py 8bbad1cd --label <etichetta> --runs 5` (il primo giro compila e copia la libreria, gli altri con `--no-build --no-push`). Base: master `3680bb60` (`rbase`, `rbase2`, `rbase3`); dopo: ramo della fase 224 (`rafter*`); dopo la correzione della griglia (`rfix*`, solo i due scenari peggiorati). Mediana di 3 giri per colonna. Lo script riporta p90 e p99 (non p95). Output grezzi in `build/perf/` (fuori dal repo).

| Misura | base | dopo |
|---|---|---|
| Avvio a freddo (mediana) | 792 ms | 791 ms |
| PSS totale | 287 MB | 293 MB (+2,1 %) |
| Scansione (1 giro) | 25,1 s | 26,9 s |

| Scenario (raster p90/p99 ms · frame > 16,7 ms) | base | dopo |
|---|---|---|
| Album | 12,8/18,4 · 2,4 % | 11,7/13,5 · 0,6 % |
| Lente Libreria | 13,1/15,6 · 0,4 % | 5,3/7,0 · 0,0 % |
| Scroll Tutti i brani | 8,7/12,5 · 2,5 % | 5,6/9,0 · 1,5 % |
| Tutti i brani | 5,8/10,5 · 9,4 % | 5,9/9,4 · 10,7 % |
| Cambio scheda | 6,5/12,4 · 2,6 % | 5,9/11,4 · 2,4 % |
| Apri album | 7,8/16,0 · 1,8 % | 10,8/17,3 · 2,2 % |
| Scroll Libreria (`rfix`) | 7,2/10,4 · 0,8 % | 5,7/11,1 · 0,6 % |
| Ricerca «notte» (`rfix`) | 8,2/12,7 · 0,8 % | 6,4/11,5 · 0,6 % |

Il primo «dopo» aveva Scroll Libreria a 15,9/20,5 ms · 6,3 %: il `scrollCacheExtent` di 600 dp sulla griglia faceva decodificare in anticipo le copertine a piena risoluzione (celle più larghe di `coverThumbSide`). Tolto, la griglia torna sotto la base. Non misurato: RSS sul computer (`integration_test/perf_test.dart` sotto `xvfb-run`).
