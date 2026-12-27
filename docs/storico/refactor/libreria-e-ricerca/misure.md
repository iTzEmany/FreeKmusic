# Misure — libreria-e-ricerca

Misurato «prima» il 2026-12-26 sul commit `f0a8c5cd` (ramo `test/259-library-net`, prima di ogni modifica in `lib/`). «Dopo» ed «Esito»: la Cronologia li riempie 268.6, il resto 271.1. I «prima» non si rifanno dopo la 260.

| Misura | Comando | Prima | Dopo | Esito |
|---|---|---|---|---|
| Tocchi: ascolta un brano, aggiungi a playlist, crea playlist, casuale | `flutter test test/ui/flows` (numeri dichiarati nei test) | 3, 5, 3, 2 |invariati (dichiarati nei flussi, 31 verdi in 271.2, 27/12) | Rispettata |
| Interrogazioni e righe lette, 10 blocchi di Cronologia su 50.000 ascolti | `flutter test test/data/history_scroll_baseline_test.dart` | 10 interrogazioni, 11.000 righe | 10 interrogazioni, 2.000 righe (27/12) | Raggiunto (≤ 2.000) |
| Richieste di classifica podcast e generi radio, con e senza copia | `flutter test test/services/podcast/chart_requests_baseline_test.dart test/services/radio/genre_requests_baseline_test.dart` | Classifica podcast: 1 senza copia (più 1 per i generi), 0 con copia. Genere radio: 1 senza, 0 con; chiesto due volte insieme senza copia: 2. Paese (due sezioni insieme): 2 senza, 0 con (F-1868) |Classifica mondiale: 10 senza copia (una per paese, più 1 per i generi), 0 con copia (test e Redmi, sotto). Generi radio invariati (1 senza, 0 con; 2 se chiesti insieme) | Rispettata (≤ 10, 0 con copia) |
| Righe dei file toccati | `wc -l lib/ui/screens/library/*.dart lib/ui/screens/history/*.dart lib/ui/screens/podcast/*.dart lib/ui/screens/radio/*.dart lib/ui/screens/search/*.dart lib/providers/library_providers.dart lib/data/repositories/track_repository.dart` | 9.705 in totale |12.803 (27/12, `a702548f`): comprende le schermate nuove | Informazione (nessuna soglia) |
| Lunghezza dei `build` | `python3 scripts/build_len.py` | 726 `build`: 27 oltre 120 righe, 0 oltre 150; il più lungo 150 (`ThemePreview`) |785 `build`: 29 oltre 120 righe, 0 oltre 150 | Rispettata (limite 150) |
| Etichette nel codice | il `grep` in [`analisi.md`](analisi.md), «Metriche» | 298 righe (di cui 158 in `app_database.g.dart`, 2 nella prova nuova `labels_wire_compat_test.dart`) |0 fuori dagli ammessi, 82 righe in tutto (271.2) | Rispettata (0) |
| Testi in totale e non usati | `python3 scripts/arb_unused.py` | 2.966 chiavi in `app_it.arb`, 0 non usate |3.097 chiavi in `app_it.arb`, 0 non usate | Rispettata (0 non usati) |
| Cronologia sul Redmi: frame lenti, memoria | `python3 scripts/perf_device.py 8bbad1cd --only Cronologia --no-push --label prima-259` con il backup di prova (condizioni sotto) | frame > 16,7 ms 4,3 % e 3,3 % (2146 e 2056 frame); build p50/p90/p99 1,4/4,4/12,8 e 1,3/4,3/13,4 ms; raster 4,4/7,9/18,1 e 4,7/7,6/18,1 ms; PSS 266 e 298 MB | 27/12, APK 268: frame > 16,7 ms 2,8 % e 3,7 % (2721 e 2756 frame); build p50/p90/p99 2,6/5,4/19,2 e 2,7/5,3/15,3 ms; raster 4,7/7,5/16,8 e 5,1/8,9/18,5 ms; PSS 274 e 277 MB. Primo blocco visibile già nella transizione (circa 0,1 s); risultati della ricerca circa 0,3 s dopo l’ultima lettera (da video) | Non peggio: media 3,25 % contro 3,8 % (il secondo giro, 3,7 %, supera il 3,3 % ma sta sotto il 4,3 %) |

## Backup di prova per la Cronologia
`flutter test tool/fixture_generators/gen_history_backup_test.dart` scrive `build/perf/history_backup.zip` (50.000 ascolti in 3 anni, 2.000 brani, seme fisso). I brani sono i primi 2.000 di `scripts/perf_library.py`, con i percorsi dell'app `.perf`: prima si caricano con `scripts/perf_device.py` (senza `--no-push`), poi si ripristina lo zip con «Sostituisci» nell'app `.perf`, mai in quella vera.

## Cronologia sul Redmi: condizioni da ripetere in 268.6
Misura del 26/12, APK `.perf` della fase 257, 50.000 ascolti su 2.000 brani, due giri.

- Lo script com'è si ferma con `uiautomator dump failed`: con questi dati la Home non è mai ferma. Il giro è stato fatto con lo script invariato, ma dopo ogni `am start` si aspettano 8 s e si tocca la scheda Libreria, poi 3 s.
- Il backup si mette con `run-as` nella cartella del ripristino in attesa dell'app (`files/restore`: `codecore.sqlite`, `settings.json`, `ready`), senza il selettore dei file del telefono.
- Prima del ripristino tutti i brani vanno segnati come già arricchiti (`track_enrich`, colonne `*_none_at` = adesso), altrimenti parte la ricerca dei dati in rete su 2.000 brani.
- Il 27/12 (268.6): stessi gesti (25 lanci su e 25 giù, il calendario si riduce da sé); lo script è una copia che dopo `am start` aspetta 8 s, tocca Libreria e aspetta 3 s.

## Registro: 15 stati (fase 269)
Coperti dai test `test/ui/activity_log_states_test.dart`, `activity_log_screen_test.dart`, `activity_log_failed_download_test.dart` (ricontrollati in 271.2 il 27/12: verdi).

## Controlli della rete (271.2)
Eseguiti il 2026-12-27 su `0125a712` (fasi 259-270; la 272 è ancora aperta, quindi vanno rifatti dopo che è entrata). I numeri sono i test passati; nessun rosso dal codice.

| # | Controllo | Esito |
|---|---|---|
| 1 | `flutter analyze` | nessun problema |
| 2 | `test/architecture` (ratchet, copertine di riga, larghezze, caselle di testo) e `scripts/ratchet.sh` | 17 verdi; cicli fra file 4 (entro il ratchet), fra cartelle di `services` 0 |
| 3 | Etichette nel codice (`grep` di `analisi.md`) | 0 fuori dagli ammessi (82 righe in tutto, da 298). Il filtro del piano ne dava 4 legittime ed è stato allargato |
| 4 | Catena delle migrazioni, uguaglianza degli schemi, migrazione 32 | 37 verdi (schema 32) |
| 5 | Condivisione, Jam, sincronizzazione, backup, preferenze; pagina di condivisione | 1.363 verdi e 15 in `node`. Il comando del piano (`node --test test/site`) non va con Node 24: corretto in `node --test test/site/fragment.test.mjs` |
| 6 | Ordinamento | 35 verdi |
| 7 | Cerca, Podcast, Radio | 212 verdi |
| 8 | Cronologia e Registro (con i 15 stati) | 104 verdi |
| 9 | `flutter gen-l10n` senza differenze, testi, `arb_unused.py` | 61 verdi; 0 chiavi non usate |
| 10 | Accessibilità | 202 verdi |
| 11 | Immagini di riferimento | 83 verdi, nessuna rigenerata |
| 12 | Libreria e flussi | 31 verdi (tocchi dichiarati nei flussi invariati) |
| — | Interrogazioni della Cronologia su 50.000 ascolti; ricerca e statistiche | 10 interrogazioni e 2.000 righe per 10 blocchi; 68 verdi |

«Comportamento invariato» (13), i 5 punti di `analisi.md`:

| Punto | Prova |
|---|---|
| 1. Risultati di ricerca, ordine e conteggi invariati | `library_search_test`, `smart_search_test`, `library_sort_characterization_test`, `stats_queries_test`, `stats_snapshot_characterization_test`: verdi |
| 2. Backup vecchio, con o senza etichette, in «Sostituisci» e «Unisci» | `test/services/backup` (`restore_labels_compat_test`, `backup_fixture_v28_test`, `legacy_backup_test`): verdi |
| 3. 1.8.0-1.9.2 si sincronizzano | `test/services/share`, `test/data/sync` (`labels_wire_compat_test`, `sort_map_sync_test`): verdi |
| 4. La scelta di ordinamento di oggi resta | `sort_map_migration_test`: verde |
| 5. Nessun consumo in più in background, nessun pacchetto nuovo | da `67bcd67d` (fine fase 258): in `pubspec.yaml` cambia solo la versione; `pubspec.lock` e `AndroidManifest.xml` invariati. Il consumo sul telefono si misura in 271.1 |

Nessun commento `// Flipped by` rimasto nei test. CI di `master` verde fino a `cb6d9ce6` (fase 270); quella di questo ramo arriva con la PR.

271.1 e 271.1b sono sotto. I controlli qui sopra non sono stati rifatti a mano dopo la 272: sul ramo finale vale la CI della PR.

## Misure finali sul Redmi (271.1 e diagnosi di 271.1b, 27/12)

**Condizioni.** APK `.perf` `--profile` arm64. «Prima» = `f0a8c5cd` (si presenta come 1.9.2), «Dopo» = `app272.apk` (ramo della 272, schema 32), stesso Redmi, stessa libreria di `scripts/perf_library.py` (3000 brani con copertina, 300 album), 50.000 ascolti presi dal backup di prova e 5 playlist inseriti nel database dell'app, brani segnati come già arricchiti, attività di arricchimento annullata a mano prima dei fotogrammi, volume 0, telefono sotto USB (batteria finta scollegata solo per S1/S2/S3). Gli script del repo non vanno più con la Libreria nuova (vedi «Limiti»): i gesti sono stati fatti con copie fuori dal repo, con gli stessi contatori dell'app (`perf/events.jsonl`).

**Aggiornamento 31 → 32** (prima 1.9.2 con dati di prova, poi la nuova sopra): brani 3000 → 3000, copertine 3000 → 3000, playlist 5 → 5 (200 voci → 200), ascolti 50.000 → 50.000, preferiti 60 → 60. L'app si apre.

### «Tutti i brani», 5 lanci su e 5 giù, due giri

| | frame > 16,7 ms | > 25 ms | build p50/p90/p99 ms | raster p50/p90/p99 ms |
|---|---|---|---|---|
| Prima | 10,6 % e 10,9 % | 1,3 % e 1,6 % | 12,1/16,8/25,1 e 12,2/17,2/26,8 | 3,3/6,0/8,6 e 3,4/5,5/9,2 |
| Dopo | 10,8 % e 12,3 % | 1,0 % e 1,1 % | 12,2/17,4/25,4 e 12,3/17,5/26,0 | 3,7/6,0/9,0 e 3,6/6,0/9,4 |

Rispettata (+0,8 punti in media su > 16,7 ms, meno fotogrammi oltre 25 ms). La copertina con il segno «Sul dispositivo» costa circa 0,3 ms di raster a p50. Il build è pesante uguale prima e dopo (p90 17 ms): il p95 non è stato registrato in questo giro, sta fra 17 e 26 ms in entrambe.

### Altre schermate (p95 build/raster; > 16,7 ms)

| Scenario | Prima | Dopo | Esito |
|---|---|---|---|
| Libreria: Playlist, Album, Artisti (prima: cambio di lente; dopo: apri e torna) | 4,1/18,2 ms; 14,9 % | 1,8/11,1 ms; 0,6 % | Rispettata (gesti non identici) |
| Lente della Libreria con «notte» | 4,8/8,1 ms; 0,4 % (454 frame) | 2,3/6,7 e 2,4/7,0 ms; 0,5 % e 0,6 % (887 e 823 frame; rimisura 271.1b) | Rispettata |
| Cerca: ricerca «notte» e scorrimento | 5,8/18,2 ms; 10,4 % | 5,7/10,1 ms; 1,3 % | Rispettata |
| Cerca: Musica, Podcast, Radio con rete vera | non esisteva | 4,1/9,6 ms; 2,3 % | Rispettata sul p95 (nessuna base) |
| Cronologia, 25 lanci su e 25 giù, due giri | 2,8 % e 3,7 % (268.6) | 7,0/11,0 ms; 2,2 % e 7,3/14,1 ms; 3,2 % | Rispettata |
| Registro | 1,8/7,9 ms; 0,6 % | 1,8/8,5 ms; 0,9 % | Rispettata |

### In background (base: «Dopo (258.1)» di giro-natale; soglie di giro-natale)

| Misura | Base | Finale (due giri, mediana) | Esito |
|---|---|---|---|
| S1 CPU % (≤ 26,9) | 23,84 | 21,07 e 21,43 → 21,25 | rispettata |
| S1 PSS MB (≤ 289,4) | 246,5 | 257,0 e 265,3 → 261,2 | rispettata |
| S1 mAh stimati (≤ 11,5) | 10,95 | 11,00 e 10,70 → 10,85 | rispettata |
| S2 senza arricchimento CPU % (≤ 0,55) | 0,44 | 0,41 e 0,42 | rispettata |
| S2 senza arricchimento PSS MB (≤ 220,6) | 229,9 e 226,0 | 226,4 e 238,3 → 232,4 (spread 5 %) | fuori soglia rispetto alla base di giro-natale; la 1.9.2 con i dati di oggi (un giro) fa 231,0 MB, quindi è dei dati di prova, non di questo lavoro |
| S2 senza arricchimento mAh (≤ 0,08) | 0,07 e 0,05 | 0,036 e 0,045 (spread 22 %) | rispettata la soglia; il valore è non concludente |
| S3 CPU %, barre e sfondo animato (≤ 62,6) | 63,2 (258.1) | 59,7 e 61,1 → 60,4 | rispettata |
| S3 PSS MB (nessuna soglia) | 307–311 | 307 e 322 | informazione |
| Servizi, allarmi, job, wakelock (a metà e a fine) | solo `AudioService`; S1 `AudioMix` + `AudioService`; S2 nessuno | uguale: nessun allarme, nessun job nuovo | rispettata |

Nel primo lancio il giro 1 di S1 (lo script ha letto «collegamento in corso», meno di 0,5 s fra due brani da 30 s) e il giro 2 di S2 (blocco schermo davanti) sono falliti e sono stati rifatti. S1 con l’arricchimento acceso, ma sui brani già segnati (nella base no).

### 271.1b: apertura del lettore con barre e sfondo animato («Lettore dal dock», due giri)

| Barre / sfondo animato | > 16,7 ms | p95 build/raster ms |
|---|---|---|
| accese / acceso | 4,4 % e 4,6 % | 4,1/14,6 e 3,4/13,5 |
| spente / acceso | 1,9 % e 2,4 % | 3,9/11,1 e 3,6/12,4 |
| accese / spento | 0,6 % e 0,3 % | 4,4/11,6 e 5,6/9,7 |
| spente / spento | 0,9 % e 1,1 % | 7,7/10,9 e 5,2/12,4 |

Soglia ≤ 2,0 %: **non rispettata** con gli effetti accesi (4,5 %). CPU S3 rispettata (60,4 %).

**Causa** (A/B sopra, traccia e lettura del codice; non provata con una modifica): il peso è nel raster e viene dallo sfondo animato; le barre aggiungono il resto. In apertura `now_playing_screen.dart` (`!_settled`, circa riga 346) mette un secondo `ThemeBackdrop` sopra quello della pagina sotto: `colored_background.dart` ridisegna le due immagini (`_draw` → `renderBackground`) e le compone in dissolvenza, ruotate e scalate, dentro il ritaglio di `grow_route.dart`. Nella traccia i fotogrammi della transizione hanno 3 passaggi di disegno e 6 `saveLayer` invece di 2 e 3. **Correzione proposta**: durante la transizione il lettore usa una sola immagine ferma (niente seconda immagine né movimento finché `!_settled`), o riusa le immagini già disegnate dalla pagina sotto. Nessun codice cambiato.

**Correzione** (27/12, da rimisurare sul telefono): la «dissolvenza, ruotate e scalate» era un `saveLayer` per copia (`FadeTransition`) e la copia non ridisegnava le immagini: le ricomponeva. Ora, durante apertura e chiusura, la copia è **una sola immagine ferma** (le due fuse una volta nella fase in cui si trovano) e il movimento aspetta, anche sotto: il primo fotogramma animato è uguale a quello fermo. L’opacità della seconda immagine sta sul pennello, senza livello. Prova: `now_playing_test` («a see-through player paints…»).

**Rimisura** (27/12 sera, `app271.apk`, `e518ae36`; tema «3-4 colori» animato scritto nelle preferenze, tinta della copertina spenta, 3000 brani, permesso di lettura della musica revocato):

| Barre / sfondo animato | > 16,7 ms | p95 build/raster ms |
|---|---|---|
| accese / acceso (due coppie) | 1,3 %, 3,1 %, 2,6 %, 2,0 % (mediana 2,3) | 4,0/13,9 · 4,7/13,2 · 2,9/12,4 · 2,8/13,2 |
| spente / acceso | 1,4 % e 0,8 % | 3,1/12,0 e 2,9/11,9 |
| accese / spento | 0,2 % e 0,0 % | 2,8/9,3 e 3,4/9,1 |

Soglia ≤ 2,0 %: **non rispettata di poco** con gli effetti accesi (era 4,5 %). **Chiusa così** (D-1414): ciò che resta è il raster dello sfondo animato; con lo sfondo spento 0,2 % e 0,0 %, con le barre spente 1,4 % e 0,8 %; succede solo con entrambi gli effetti accesi, che sono facoltativi. A vista (registrazione, sfondi «3-4 colori» e «macchie», con brano successivo a lettore aperto): apertura e chiusura senza salti né lampi (le copertine di prova sono quasi uguali fra loro).

Altri controlli: `perf_background.py` parte con la UI nuova (riscaldamento e giro 1 di S1 a scala 0,05 completi; il giro 2 interrotto da me). Radio senza Wi-Fi: dopo circa 30 s di buffer il mini player dice «Mi collego…» come quello intero. Episodio in streaming senza Wi-Fi: fermo dopo circa 2 minuti di buffer; «Riprendi l'ultima coda» riparte da circa 2:07 (entro 10 s). Cuore di un brano in streaming rimosso e «Annulla»: **non provato** (tempo).

### Lente della Libreria (lettura del codice, 27/12)

Rimisurata due volte: sotto soglia (tabella sopra). Lettura del codice, nessuna causa chiara per i giri precedenti: la ricerca parte dopo la pausa di battitura; i risultati si calcolano in un provider, una volta a ogni cambio dei dati e non in `build`; i nomi di artisti, album e playlist sono normalizzati una volta per elenco; l’indice dei brani si costruisce fuori dal thread dell’interfaccia; l’elenco ha al massimo 5 brani, 20 brani dai crediti e 3 voci per gruppo; le copertine sono decodificate alla misura mostrata. I pochi fotogrammi lenti (build p99 29 ms, 5 su 151) sono compatibili con il primo disegno di righe e scaffali tutti insieme, ma senza traccia non è provato. Si rimisura con due giri.

### Cronologia, classifiche, prove a mano

- Cronologia con 50.000 ascolti: dopo 12 lanci lo scorrimento resta dov'è (due foto a 4 s, F-1766). Interrogazioni per blocco: coperte da `history_period_queries_test` (verde in 271.2). Tempo del primo blocco non rimisurato (circa 0,1 s in 268.6); salto a un mese lontano **non misurato**.
- Classifica mondiale dei podcast, rete vera: 10 copie su disco, una per paese, chieste una dopo l'altra; riaprendo la sezione e dopo più riavvii dell'app 0 richieste (stesse date). Copie di 5 h: 0 richieste; di 7 h: richiesta. **La scadenza dei podcast è 6 h** (`CatalogKind.podcastChart`), non 24: le «23 h fresca, 25 h scaduta» del piano valgono per la classifica dei brani. Con 23 h e 25 h la classifica dei podcast viene richiesta in entrambi i casi.
- Tocchi dei flussi: test `test/ui/flows`, invariati (271.2).
- Tema chiaro (Libreria, Cronologia, Cerca Podcast e Radio): niente di rotto a vista. Testo grande: MIUI rifiuta la scala 2.0, provato 1,45 su Libreria e Cerca Podcast, niente tagli. Il 200 % resta coperto dai test (`text_scale_2x_test`).

**Non fatto**: aggiornamento di una 1.9.2 con dati veri dell'utente (fatto con dati di prova); sincronizzazione col tablet dopo «Svuota cronologia»; «Riprova» di un download fallito; categorie e riordino delle radio con il dito; S1 e S3 della 1.9.2 con la libreria di oggi (S2 sì, un giro: CPU 0,43 %, PSS 231,0 MB, 0,048 mAh).

**Script** (dopo la misura non danno più il permesso audio, lo revocano: non provato sul telefono). Altre correzioni, non riprovate: `perf_background.py` cercava il pulsante «Tutto», tolto con la Libreria a pulsanti; `perf_device.py` cercava la scheda «Memoria» (ora è in Impostazioni), non aveva «Cerca» e «Registro», e lo scenario «Libreria, Playlist, Album e Artisti» (ora «Libreria») non si poteva passare a `--only` perché la virgola separa i nomi.

## Esito finale (271)

| Misura | Base | Finale | Esito |
|---|---|---|---|
| «Tutti i brani», frame > 16,7 ms (soglia base + 2 punti) | 10,6 % e 10,9 % | 10,8 % e 12,3 % | rispettata |
| Libreria, Cerca, Registro, frame > 16,7 ms | 14,9 %, 10,4 %, 0,6 % | 0,6 %, 1,3 %, 0,9 % | rispettata |
| Cronologia, frame > 16,7 ms | 4,3 % e 3,3 % | 2,2 % e 3,2 % | rispettata |
| Interrogazioni e righe per 10 blocchi di Cronologia | 10 e 11.000 | 10 e 2.000 | rispettata |
| S1 CPU / PSS / mAh (soglie 26,9 / 289,4 / 11,5) | 23,84 / 246,5 / 10,95 | 21,25 / 261,2 / 10,85 | rispettata |
| S2 CPU / PSS / mAh (soglie 0,55 / 220,6 / 0,08) | 0,44 / 229,9 e 226,0 / 0,07 e 0,05 | 0,41 / 232,4 / 0,04 | CPU e mAh rispettate (mAh non concludente); PSS fuori soglia per i dati di prova (1.9.2 oggi: 231,0) |
| S3 CPU (≤ 62,6 %) | 63,2 % | 60,4 % | rispettata |
| Apertura del lettore con barre e sfondo (≤ 2,0 %) | 4,4 % e 4,6 % | 1,3, 3,1, 2,6, 2,0 % (mediana 2,3) | fuori di poco, chiusa (D-1414) |
| Classifica mondiale dei podcast, richieste | non esisteva | 10 senza copia, 0 con copia | rispettata |

**Non provato**: salto a un mese lontano in Cronologia; aggiornamento di una 1.9.2 con dati veri; tablet con due dispositivi; «Riprova» di un download; riordino delle radio; S1 e S3 sulla 1.9.2; cuore dopo aver rimosso un brano in streaming, sul telefono.
