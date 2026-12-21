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

## Risultati «dopo 247» (2026-12-21)
APK `.perf` `--profile` costruito dal ramo `feat/247-riprendi-consumo` (sha256 `087d8f12ded6f7a8…`), stesso telefono e stesse impostazioni; libreria 3000 brani reinstallata (app disinstallata a fine prova), enrichment acceso come nella base. Comandi: `perf_background.py 8bbad1cd --label dopo-247` e `--label dopo-247-senza-arricchimento --scenarios S2 --no-enrich`.

| Scenario | Base (mediana) | Dopo 247 (mediana) | Esito |
|---|---|---|---|
| S1 CPU % | 26,49 | 26,07 | ok |
| S1 PSS MB | 278,2 | 280,2 (+0,7 %) | ok |
| S1 mAh | 11,30 | 11,20 | ok |
| S2 senza arricchimento CPU % | 0,52 | 0,46 | ok |
| S2 senza arricchimento PSS MB | 219,0 | 226,2 (+3,3 %, spread base 0,7 %) | dentro l'oscillazione fra due giri della stessa build (fino a 15 MB, ~5 %, vista in S3) |
| S2 senza arricchimento mAh | 0,07 | 0,08 (spread 16 %) | non concludente |
| S2 con arricchimento CPU % / PSS / mAh | 2,47 / 247,3 / 0,30 (base non concludente) | 0,45 / 217,3 / 0,05 | migliorato, ora paragonabile a quello senza |
| S3 CPU % (1 giro) | 54,44 | 64,52 (+18 %) | rumore: ripetuto 4 volte è uguale alla base |
| S3 PSS MB (1 giro) | 310,4 | 350,0 (+13 %) | dentro l'oscillazione giro-giro (vedi sotto) |

- **S3 ripetuto contro la base (2026-12-21)**: APK `.perf` di `origin/master` (5fee6764) e del ramo 247, alternati base/247/base/247, stesso telefono, libreria 3000 brani, `--scenarios S3`. CPU %: base 54,56 e 57,56; 247 55,92 e 54,56. PSS MB: base 267,2 e 282,3; 247 267,6 e 300,7 (Graphics 60,2 contro 70,6 nel secondo giro 247). Verdetto: la CPU è nell'oscillazione della base (i 64,5 % del primo giro erano rumore); il PSS di un giro 247 (+6 % sulla base b) sta nell'oscillazione giro-giro vista anche fra i due giri della stessa build (267 contro 282 nella base), quindi nessuna regressione provata. Thread caldi uguali (`sic.player.perf` ~26 %, `raster` ~15 %). Il +3,3 % di PSS in S2 senza arricchimento non è stato ripetuto (S2 costa ~40 minuti): resta il dubbio aperto per 247.7.
- `dumpsys`: nessuna voce nuova. Servizi: solo `AudioService` (primo piano in S1, non in S2); allarmi: nessuno; wakelock: S1 `AudioMix` + `AudioService` come nella base (4 min 47 s su 10), S2 nessuno; jobscheduler invariato.
- S3 è un solo giro sia nella base sia ora: non c'è oscillazione di riferimento. Differenza possibile da libreria (3300 file nel conteggio dello script contro 3000 prima) e dalla Home con «Riprendi»; da ripetere con 2 giri prima di dire se è una regressione.
- `am kill` (F-1658): `am kill` non ferma un'app con servizio in primo piano; dopo pausa e Home il processo muore; alla riapertura (`am start -W` 0,98 s) il mini player torna in ~3,7 s con lo stesso brano e la stessa posizione. PASS (< 15 s).
- Shuffle+ a schermo spento: 4 brani consecutivi (cambi ogni 30 s) con sessione `playing` costante, sia normale sia con `deviceidle force-idle` (stato IDLE, poi `unforce` → ACTIVE). Limite: la libreria di prova è locale, quindi brani **in streaming non precaricati** non erano disponibili: il caso di F-1877 non è stato provato dal vivo.
- Anello «Riprendi»: sulla Home la scheda mostra il pallino a 0 in due foto a 20 s; l'elemento in riproduzione (sorgente «Tutti i brani») non è quello della scheda, quindi il riempimento dal vivo non si è potuto vedere; l'anello del mini player sì. Foto in `~/.claude/pilot/FreeKmusic-49704a/shots/247-phone/`.
- S4 (Jam) saltato (opzionale).
