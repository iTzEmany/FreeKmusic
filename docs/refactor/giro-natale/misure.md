# Misure — giro-natale

Protocollo: [`analisi.md`](analisi.md), «Protocollo di misura». La fase 258 ripete gli stessi comandi con `--label dopo` e confronta con la tabella «Soglie».

## Ambiente («prima», 2026-12-20)
- Telefono: Redmi Note 9 Pro, Android 10, MIUI V12, build V12.0.3.0.QJZMIXM, serie `8bbad1cd`; Wi-Fi fisso, volume 0, USB collegato ma batteria simulata scollegata (`dumpsys battery unplug`).
- Codice dell'app: `afb3a046` (costruito da `c556f23e`: fra i due cambiano solo documenti). APK `--profile` arm64: `.perf` sha256 `06c07940b499ed11…`.
- Libreria: `scripts/perf_library.py`, 3000 brani muti in 300 album, già scansionati.
- Impostazioni dell'app `.perf` (`PerfProbe.prepareSettings`): «Arricchisci i dati» e crediti **accesi**, testi automatici spenti. S1 e S2 comprendono quindi l'arricchimento in background; un S2 in più con i due interruttori spenti (`--no-enrich`, che li spegne nell'app a ogni avvio) ne isola il costo. «Dopo» va misurato con le stesse impostazioni.
- I mAh sono stime dal profilo di potenza: valgono solo come confronto.

## Comandi
```
export PERF_UNLOCK="$HOME/.claude/scripts/device.sh unlock 8bbad1cd"
python3 scripts/perf_background.py 8bbad1cd --label prima --no-push --apk <perf.apk>
python3 scripts/perf_background.py 8bbad1cd --label prima-senza-arricchimento --scenarios S2 --no-push --no-enrich --apk <perf.apk>
python3 scripts/perf_device.py 8bbad1cd --apk <perf.apk> --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label prima
```

Giro `--real` (F-1664) **non eseguito**: sul Redmi l'app vera non è installata, quindi non c'è una libreria vera da misurare; il telefono che ce l'ha contiene i dati dell'utente e non si usa per le prove. F-1664 resta un limite noto di queste misure.

## Risultati «prima»
La CPU è riferita a un solo core (il Redmi ne ha 8). Durante le misure il PC eseguiva lavori di un'altra chat: i numeri vengono dal telefono.

| Scenario | Giro | CPU % | PSS MB | mAh stimati |
|---|---|---|---|---|
| S1 suono, schermo spento, 10 min | 1 | 26,29 | 272,6 | 11,20 |
| | 2 | 26,69 | 283,8 | 11,40 |
| | mediana (spread) | **26,49** (1,5 %) | **278,2** (4,0 %) | **11,30** (1,8 %) |
| S2 pausa in background, arricchimento acceso, 8 min | 1 | 1,17 | 230,5 | 0,14 |
| | 2 | 3,77 | 264,0 | 0,46 |
| | mediana (spread) | 2,47 (105 %) | 247,3 (13,6 %) | 0,30 (107 %) |
| S2 pausa in background, arricchimento **spento**, 8 min | 1 | 0,53 | 219,8 | 0,06 |
| | 2 | 0,50 | 218,2 | 0,07 |
| | mediana (spread) | **0,52** (6,4 %) | **219,0** (0,7 %) | **0,07** (9,9 %) |
| S3 player aperto, schermo acceso, 5 min | 1 | **54,44** | **310,4** | — |

- S2 con l'arricchimento acceso è **non concludente** e non si usa come soglia. Nel registro dell'app, nei minuti di quei giri, ci sono ricerche fallite per tempo scaduto (Deezer, MusicBrainz, AcoustID); con l'arricchimento spento non ce n'è nessuna e lo spread scende sotto il 10 %. Al posto di ripetere lo stesso giro si è fatto quello senza arricchimento.
- Thread più attivi: S1 motore audio 10,7 %, thread principale 5,4 %, I/O di Dart 1,6 %; S3 thread principale 25,2 %, raster 14,1 %, motore audio 7,1 %.
- Servizi: solo `AudioService`, in primo piano in S1 e non in S2. Nessun allarme. Un uid nell'elenco di `jobscheduler`, senza lavori propri rilevati dallo script.
- Wakelock: in S1 `AudioMix` e `com.ryanheise.audioservice.AudioService`, presi e rilasciati di continuo (circa 4 min 46 s su 10); in S2 nessuno.

| Frame (schermo acceso) | Frame | build p50/p90/p99 ms | raster p50/p90/p99 ms | > 16,7 ms |
|---|---|---|---|---|
| In riproduzione | 133 | 1,1/3,9/26,3 | 4,3/9,6/17,9 | 3,8 % |
| Lettore dal dock | 399 | 1,2/2,3/7,9 | 4,4/9,2/12,8 | 0,0 % |
| Apertura player | 429 | 1,6/3,0/14,1 | 4,6/10,7/13,3 | 0,9 % |

`perf_device.py` riporta p90 e p99, non p95: il confronto della 258 usa p90 e p99.

## Soglie per la 258
Mediana più la differenza fra i due giri della base; S3 +15 %; frame in ritardo +2 punti.

| Misura | Soglia |
|---|---|
| S1 CPU / PSS / mAh | ≤ 26,9 % / ≤ 289,4 MB / ≤ 11,5 |
| S2 senza arricchimento CPU / PSS / mAh | ≤ 0,55 % / ≤ 220,6 MB / ≤ 0,08 |
| S3 CPU, anche con barre o sfondo animato | ≤ 62,6 % |
| Frame > 16,7 ms: In riproduzione / Lettore dal dock / Apertura player | ≤ 5,8 % / ≤ 2,0 % / ≤ 2,9 % |
| Servizi, allarmi, wakelock | nessuno in più di quelli elencati sopra |
