# Misure di base del refactor audit-completo

Misurate il 2026-12-05 sul commit `00a9af2c` (branch `test/181-rete-di-sicurezza`). Fra quel commit e `eb39a1b1` la cartella `lib/` non cambia, quindi i valori di codice valgono anche per `eb39a1b1`. I comandi sono quelli di `rete.md` §4 dove esistono, altrimenti il comando eseguito è scritto per esteso.

| Misura | Valore | Comando esatto | Data | Commit |
|---|---|---|---|---|
| `flutter analyze`: problemi | 0 | `flutter analyze` | 2026-12-05 | 00a9af2c |
| File in `lib/` > 600 righe (esclusi `*.g.dart` e `l10n`) | 33 file | `find lib -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' ! -path '*/l10n/*' -exec wc -l {} + \| awk '$2!="total" && $1>600' \| wc -l` | 2026-12-05 | 00a9af2c |
| File più grande | `lib/services/audio/codecore_audio_handler.dart`, 2475 righe | `find lib -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' ! -path '*/l10n/*' -exec wc -l {} + \| grep -v ' total$' \| sort -rn \| head -n 1` | 2026-12-05 | 00a9af2c |
| Metodi `build` > 150 righe | 15 file | `dart tool/import_cycles.dart --all \| grep -c '^build '` | 2026-12-05 | eb39a1b1 |
| Cicli di import | fra file: 12 (399 archi dentro i cicli); fra cartelle di `services/`: 1 (43 archi) | `dart tool/import_cycles.dart` | 2026-12-05 | eb39a1b1 |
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
