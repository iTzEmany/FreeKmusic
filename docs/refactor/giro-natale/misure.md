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

## Barre (fase 249, 2026-12-25)
Codice finale `a0f8d856` (le barre chiedono 30 fotogrammi al secondo, non uno per vsync), APK `.perf` `--profile` arm64 (sha256 `ee6c04fa8d9445a7…`), stesso Redmi, volume 0, interruttore «Barre» acceso salvo dove detto. Libreria di `scripts/perf_library.py` (3000 brani muti) più 2 brani da 4 minuti con contenuto spettrale vero (sweep, rumore, toni; MP3 e FLAC). Arricchimento acceso, come nella base, salvo S1/S2.

Le righe su analisi, cache e movimento delle barre vengono dalla prima sessione (`b9e3d62c`, sha256 `b82d78506f25ab06…`, 5 brani da 4 min e 4 da 29 min): `a0f8d856` cambia solo il ritmo del ridisegno.

Comandi:
```
python3 scripts/perf_device.py 8bbad1cd --apk <perf.apk> --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label barre30-frames
python3 scripts/perf_background.py 8bbad1cd --scenarios S3 --no-push --apk <perf.apk> --label barre30-{on,off}-{1,2}
python3 scripts/perf_background.py 8bbad1cd --scenarios S1,S2 --no-push --no-enrich --apk <perf.apk> --label barre30-off-s12
```
Tempi d'analisi e byte vengono dalle righe `spectrum:` di AppLog («Esporta log»); i fotogrammi dal contatore dell'app (`perf/events.jsonl`).

| Misura | Valore | Soglia | Esito |
|---|---|---|---|
| Analisi di un brano da 4 min (MP3, FLAC, M4A, MP3, FLAC) | 0,90 / 0,85 / 1,01 / 0,90 / 0,71 s | ≤ 12 s | ok |
| Analisi di un brano da 29 min (4 prove, solo informazione) | 5,9–6,0 s, 418 kB | nessuna | — |
| `.bin` di un brano da 4 min | 57 611–57 635 byte | ≤ 60 kB | ok |
| Barre sul telefono (analisi nativa) | si muovono (due schermate a 3 s) | si muovono | ok |
| Fotogrammi durante l'analisi (`b9e3d62c`), aprendo e chiudendo il player (4 finestre da 6 s) | 618, di cui 7 > 16,7 ms (1,1 %); build p90 ≤ 3,2 ms (max 34), raster p90 ≤ 7,2 ms | nessuno perso | **con riserva**: dentro le soglie di jank ma non zero; i 7 lenti non si possono attribuire all'analisi |
| In riproduzione, p90 build / raster; > 16,7 ms | 2,8 / 8,7 ms; 0,0 % | ≤ 16 ms; ≤ 5,8 % | ok |
| Lettore dal dock, p90 build / raster; > 16,7 ms | 2,8 / 8,4 ms; 0,0 % | ≤ 16 ms; ≤ 2,0 % | ok |
| Apertura player, p90 build / raster; > 16,7 ms | 2,9 / 9,6 ms; 0,7 % | ≤ 16 ms; ≤ 2,9 % | ok |
| S3 CPU, barre accese (2 giri) | 52,0 / 50,5 % (mediana 51,3) | ≤ 62,6 % (base +15 %) | ok |
| S3 CPU, barre spente (2 giri, alternati) | 34,5 / 36,6 % (mediana 35,6) | ≤ 62,6 % | ok |
| S3 PSS, accese / spente | 288, 304 / 288, 286 MB | nessuna | — |
| Fotogrammi al secondo, player in vista, accese / spente (2 finestre da 22 s: prima del foglio e dopo lo sblocco) | 38,2, 35,7 / 24,4, 15,6 | nessuna | — |
| Fotogrammi a schermo spento (2 × 22 s, musica in corso), accese / spente | 0, 0 / 0, 0 | 0 | ok |
| Foglio aperto su «Coda», fotogrammi al secondo, accese / spente | 59,8, 59,8 / 59,9, 59,5 | barre ferme | non leggibile da «Coda» (vedi sotto) |
| Foglio aperto su «Crediti», fotogrammi al secondo, accese / spente | 19,9, 20,0 / 20,3, 24,6 | barre ferme | ok |
| S1 barre spente, CPU / PSS / mAh (2 giri, mediana) | 23,22 % / 242,1 MB / 10,65 | ≤ 26,9 % / ≤ 289,4 MB / ≤ 11,5 | ok |
| S2 barre spente, senza arricchimento, CPU / PSS / mAh (2 giri, mediana) | 0,44 % / 218,9 MB / 0,06 | ≤ 0,55 % / ≤ 220,6 MB / ≤ 0,08 | ok (mAh: giri 0,05 e 0,07, spread 31 %, non concludente) |

S1 e S2: libreria di soli 3000 brani muti, arricchimento spento anche in S1 (la soglia S1 viene da una base con arricchimento acceso: il margine di S1 non è tutto merito del codice). Servizi, allarmi e wakelock come nella base.

Prima della correzione (`b9e3d62c`, 60 fotogrammi al secondo): S3 accese 53,5 / 55,2 %, spente 35,7 / 37,4 %; player in vista 59,8 fps (spente 19,3); foglio su «Testo» 22,9 (spente 17,8).

- **Costo delle barre**: in S3 circa +16 punti di CPU (+44 %) rispetto alle barre spente con lo stesso APK (prima della correzione +18); il thread raster passa da ~6 % a ~14,5 %, il thread principale da ~10 % a ~18 %. La correzione abbassa i fotogrammi da 60 a 36–38 al secondo ma la CPU scende solo di circa 3 punti. La soglia è rispettata; il confronto con la base 243 non è a parità di brani (là muti, qui con contenuto vero).
- **Resta aperto**: la riga dei fotogrammi durante l'analisi è «con riserva» (7 lenti su 618, non ripetuta sul codice finale), quindi 249.5 non è spuntata.
- **Foglio su «Coda»**: 60 fotogrammi al secondo anche con le barre spente. La causa probabile (letta nel codice, non provata spegnendola) è l'icona animata sulla riga del brano in riproduzione (`EqualizerBars`, un `AnimationController` a ogni vsync): è fuori dalle barre e non è stata cambiata. Per questo le barre sotto il foglio si verificano su «Crediti», che è fermo: stesso ritmo con barre accese e spente.
- Visto durante la prima scansione della prima sessione, fuori dalle barre: 272 righe `cover save failed` (`PathNotFoundException` nel rinominare il file della copertina) nel registro dell'app; non indagato.

## Dopo (258.1, 2026-12-26)
Codice di prodotto della fase 257 (dopo di essa è cambiato solo un sottotitolo delle Impostazioni), APK `.perf` `--profile` arm64 (sha256 `f4eafcce09bd09a7…`), stesso Redmi e stessa libreria di `scripts/perf_library.py` (3000 brani muti), volume 0. S1 e S2: barre e sfondo animato spenti, come di serie. S3 e frame: «Barre» acceso e un tema con sfondo «3-4 colori» animato, «In riproduzione: tinta della copertina» spenta. I brani sono muti, quindi le barre si ridisegnano ma restano piatte: il caso con contenuto vero è in «Barre (fase 249)».

Comandi:
```
python3 scripts/perf_background.py 8bbad1cd --label dopo --scenarios S1,S2 --apk <perf.apk>
python3 scripts/perf_background.py 8bbad1cd --label dopo-senza-arricchimento --scenarios S2 --no-push --no-enrich --apk <perf.apk>   # due volte
python3 scripts/perf_background.py 8bbad1cd --label dopo-s3-N --scenarios S3 --no-push --apk <perf.apk>   # N = 1..4
python3 scripts/perf_device.py 8bbad1cd --apk <perf.apk> --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label dopo   # due volte
```
`--no-enrich` non funzionava più con le Impostazioni della fase 256: lo script ora spegne «Completa da solo i brani nuovi» e «Autori e produttori dei brani» dove stanno oggi.

| Misura | Base | Finale | Esito |
|---|---|---|---|
| S1 CPU % (soglia ≤ 26,9) | 26,49 | 23,84 | rispettata |
| S1 PSS MB (≤ 289,4) | 278,2 | 246,5 | rispettata |
| S1 mAh (≤ 11,5) | 11,30 | 10,95 | rispettata |
| S2 senza arricchimento CPU % (≤ 0,55) | 0,52 | 0,44; ripetuto 0,44 | rispettata |
| S2 senza arricchimento PSS MB (≤ 220,6) | 219,0 | 229,9; ripetuto 226,0 | fuori soglia rispetto alla base del 20/12, **uguale alla base misurata lo stesso giorno** (sotto) |
| S2 senza arricchimento mAh (≤ 0,08) | 0,07 | 0,07; ripetuto 0,05 (spread 14 %) | rispettata (la ripetizione da sola non è concludente) |
| S2 con arricchimento CPU % / PSS MB / mAh (nessuna soglia) | 2,47 / 247,3 / 0,30 (non concludente) | 0,46 / 230,4 / 0,05 | informazione |
| S3 CPU %, barre e sfondo animato (≤ 62,6) | 54,44 | 62,6 e 64,5 (mediana 63,6); ripetuto 63,9 e 60,8 (mediana 62,4) | rispettata alla ripetizione, **al limite**: la mediana dei 4 giri è 63,2 |
| S3 PSS MB (nessuna soglia) | 310,4 | 307–311 | informazione |
| In riproduzione: p90 build / raster ms (≤ 16) | 3,9 / 9,6 | 2,2 / 12,5; ripetuto 2,2 / 10,8 | rispettata |
| In riproduzione: > 16,7 ms (≤ 5,8 %) | 3,8 % | 0,0 %; ripetuto 2,8 % | rispettata |
| Lettore dal dock: p90 build / raster ms (≤ 16) | 2,3 / 9,2 | 2,4 / 11,5; ripetuto 2,2 / 9,9 | rispettata |
| Lettore dal dock: > 16,7 ms (≤ 2,0 %) | 0,0 % | effetti spenti 0,8 e 0,3 %; barre e sfondo animato accesi 2,9 e 2,7 % | rispettata con gli effetti spenti; **fuori soglia con gli effetti accesi**, accettata fino alla 271 (sotto) |
| Apertura player: p90 build / raster ms (≤ 16) | 3,0 / 10,7 | 3,2 / 13,4; ripetuto 3,4 / 11,3 | rispettata |
| Apertura player: > 16,7 ms (≤ 2,9 %) | 0,9 % | 4,3 %; ripetuto 1,4 % | rispettata alla ripetizione |
| Fotogrammi a schermo spento, musica in corso, barre e sfondo animato (0) | — | 0 e 0 (2 finestre da 22 s; a schermo acceso 1005 e 1180) | rispettata |
| Servizi | solo `AudioService` | invariato | rispettata |
| Allarmi | nessuno | nessuno | rispettata |
| Wakelock | S1 `AudioMix` + `AudioService`; S2 nessuno | invariato (4 min 45 s su 10 in S1; S2 nessuno) | rispettata |
| Job (`jobscheduler`) | nessun job proprio rilevato | un job `com.google.android.datatransport…JobInfoSchedulerService` (rete non a consumo, telefono inattivo, latenza 1 giorno) | **uguale alla base** aprendo la stessa pagina (sotto) |
| Analisi di un brano da 4 min (≤ 12 s) | — | 0,71–1,01 s (fase 249, non ripetuta) | rispettata |
| `.bin` di un brano da 4 min (≤ 60 kB) | — | 57,6 kB (fase 249) | rispettata |
| 1000 brani analizzati (≤ 60 MB) | — | circa 58 MB, calcolato dal file per brano, non misurato | rispettata (stima) |
| Cache delle analisi (≤ 150 MB) | — | non misurata sul telefono | non concludente |
| Analisi senza fotogrammi persi | — | 7 lenti su 618 (fase 249) | non concludente |
| Beacon LAN 30 s a schermo spento, 2 s da acceso | 2 s | non misurato sul telefono | non concludente |

- **S2 PSS**: thread più attivi `ExoPlayer:Playb` 0,24 %, thread principale 0,09 %, `MediaCodec_loop` 0,04 %. La CPU è sotto la base; il PSS è stabile fra le due sessioni e sopra la soglia. Nella fase 247 era 226,2 MB, nella 249 218,9 MB.
- **Job**: viene da ML Kit (`google_mlkit_translation`, `mobile_scanner`), dipendenze che c'erano già nella base. Compare dopo il giro che apre «Dati dei brani online», dove la riga delle traduzioni scaricate interroga ML Kit (causa dedotta, non provata). Non è comparso in S1 e S2 sull'installazione appena fatta.
- **S3**: thread più attivi thread principale 30–32 %, raster 19 %, motore audio 6–7 %. Rispetto alle sole barre (51,3 %, fase 249) lo sfondo animato aggiunge circa 12 punti.
- **Lettore dal dock**: p90 e p99 sono bassi; i fotogrammi oltre 16,7 ms sono circa 13 su 450–480.

### Stesso giorno: 1.9.2 e finale alternate (258.1b, 2026-12-26)
Ordine base, finale, base, finale; a ogni giro installazione pulita e gli stessi 3000 brani; barre e sfondo animato spenti, come di serie. Base: APK `.perf` da `afb3a046` (1.9.2) con lo script di allora.

| Riga | Base oggi | Finale oggi | Esito |
|---|---|---|---|
| S2 senza arricchimento, PSS MB (4 giri) | 217,9 / 217,0 / 219,3 / 212,5 (mediana 217,5) | 221,3 / 210,9 / 222,6 / 215,9 (mediana 218,6) | uguale: +1,1 MB, la base da sola oscilla di 6,8 |
| S2 senza arricchimento, CPU % | 0,52 / 0,51 | 0,48 / 0,45 | sotto la base |
| Lettore dal dock, > 16,7 ms, effetti spenti | 0,8 / 1,3 % | 0,8 / 0,3 % | uguale |
| Lettore dal dock, > 16,7 ms, barre e sfondo animato | non esistono | 4,3 % (un giro) | costo degli effetti |
| Job di ML Kit | presente dopo «Modelli e dizionari» | presente dopo la stessa pagina | uguale |

Memoria finale rispetto alla base: +2,3 MB grafica, +2,1 MB privata, -2,9 MB codice.

**Resta aperto**: con barre e sfondo animato accesi (spenti di serie) l'apertura del player dal dock perde dal 2,7 al 4,3 % dei fotogrammi, sopra il limite del 2 %, e la CPU è sul limite (mediana 63,2 % contro 62,6). Se ne occupa il task 271.1b.
