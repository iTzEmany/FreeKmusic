# Feature «Offline e ripresa» (I-10, I-11)

Preferiti, daylist, ascolti recenti e playlist scelte si scaricano da soli su Wi-Fi in un'area «Offline» con un tetto di spazio;
collegando l'auto o le cuffie Bluetooth scelte la musica riparte dall'ultima coda, e allo stacco si mette in pausa.
Per chi: l'utente che ascolta in streaming e poi si trova senza rete (auto, viaggio), su telefono e desktop (ripresa solo Android). Perché ora: sono le due idee nuove di valore alto.

Kickoff del 2026-11-30 (idee I-10, I-11 in `docs/ideas.md`). Decisioni: D-790…D-792, D-798, D-802 in `docs/decisioni.md`.
Codice di partenza: `DownloadQueue` (`lib/services/online/ytdlp/download_queue.dart`), cache dello streaming (`lib/services/stream/stream_cache.dart`, D-67, D-81, D-84),
`lib/core/network_kind.dart` (rete a consumo), `lib/services/memory/disk_space.dart`, liste di `media_browse_tree.dart`, daylist (`lib/services/daylist/`),
`MainActivity.kt` (`AudioDeviceCallback`, ascoltatore A2DP), `lib/services/audio/bluetooth_outputs.dart`, ripresa della coda in `codecore_audio_handler.dart`.
Ricerca sui limiti di Android (30/11): appunti del kickoff; i punti non verificati sono passi di verifica nelle fasi.
Fasi: vedi la colonna «Fase» (file in `docs/fasi/`).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile.
«Area Offline» = cartella dell'app separata dalla cache dello streaming e dalla libreria: non si scansiona, non va nel backup (come D-76), l'LRU della cache non la tocca.

### Offline automatico (I-10)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-329 | Impostazione «Offline automatico» (spenta di base) con le liste da tenere offline: preferiti in streaming, daylist del momento, ultimi 50 brani in streaming ascoltati, playlist segnate «Offline»; ciascuna attivabile | I | Test widget: interruttori presenti e salvati; test: l'insieme dei brani da tenere = unione delle liste attive, senza doppioni, solo brani senza file | 175 |
| R-330 | Interruttore «Offline» nel menu di una playlist (normale o intelligente): la aggiunge alle liste di R-329 | I | Test: playlist segnata → i suoi brani in streaming entrano nell'insieme; tolta → escono | 175 |
| R-331 | Parte da solo con l'app aperta o in riproduzione, su rete non a consumo (Wi-Fi o cavo), anche fuori carica; si ferma se la rete diventa a consumo. Accendendo l'automatico compare l'avviso «Scaricare in automatico consuma batteria» | I | Test con rete finta: non a consumo → download avviati; a consumo → fermati e ripresi al ritorno del Wi-Fi; test widget: avviso all'accensione | 175 |
| R-332 | Pulsante «Scarica ora» che avvia subito, anche su rete a consumo (dopo la conferma «Stai usando dati mobili») | I | Test: rete a consumo + «Scarica ora» → conferma → download avviati | 175 |
| R-333 | Tetto di spazio con un cursore (di base 2 GB) oltre al margine di 500 MB libero (D-84); raggiunto il tetto si scarica secondo la priorità: preferiti, daylist, recenti, playlist; quello che non entra resta in streaming | I | Test: tetto 100 MB, liste da 150 MB → scaricati prima i preferiti, poi gli altri fino al tetto; spazio libero sotto il margine → nessun download | 175 |
| R-334 | Un brano che esce da tutte le liste (cuore tolto, daylist cambiata, playlist non più offline) perde il suo file Offline; un file fuori dall'area Offline non viene mai cancellato | I | Test: cuore tolto → file Offline cancellato; file in libreria dello stesso brano → intatto; nessuna cancellazione fuori dalla cartella Offline (test con file sentinella) | 175 |
| R-335 | Un brano con file Offline suona dal file senza rete; «Scarica» (D-67) lo sposta in libreria come oggi e lo toglie dall'area Offline | I | Test: rete spenta → il brano suona dal file Offline; «Scarica» → file in libreria, area Offline senza quel file | 175 |
| R-336 | Avanzamento nella scheda Attività (sezione «Offline»: N di M, spazio usato su tetto); riga «Offline: N GB» nelle impostazioni con «Svuota» | I | Test widget: sezione con i conteggi; «Svuota» → area vuota, brani tornati in streaming | 175 |
| R-337 | Download con l'app chiusa (attività programmata di Android su Wi-Fi) | R | — | Dopo v1 |
| R-338 | Tutte le piattaforme; su desktop la rete via cavo conta come non a consumo; qualità dei download di oggi (`DownloadFormat`) | I | Test: su Linux con rete cablata → download avviati; formato = quello delle impostazioni | 175 |

### Ripresa all'aggancio (I-11, solo Android)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-339 | Impostazione «Riprendi quando si collega» con l'elenco dei dispositivi audio Bluetooth visti (chiede `BLUETOOTH_CONNECT` se manca, D-201); ciascuno con un interruttore | I | Test widget: elenco con i dispositivi del canale finto, interruttori salvati per indirizzo | 176 |
| R-340 | Con l'app aperta (anche in background), quando un dispositivo scelto si collega e l'audio passa su di lui, riparte l'ultima coda dal punto in cui era | I | Test con canale finto: evento di collegamento → `play()` sulla coda salvata alla posizione salvata; prova a due telefoni non necessaria, una prova adb con le cuffie JBL | 176 |
| R-341 | Con l'app chiusa: la notifica «<nome> collegato · Riprendi» da toccare arriva sempre (ricevitore `ACL_CONNECTED` nel manifest); dove Android la permette (associazione di sistema, Companion Device, fatta una volta per dispositivo dall'impostazione) la coda riparte da sola senza notifica | I | Passo di verifica sul telefono (Android ≥ 12): app chiusa, cuffie collegate → riproduzione o notifica; test del ricevitore con intent finto | 176 |
| R-342 | Niente ripresa se sta già suonando, se c'è una Jam, o se la coda è vuota | I | Test: in riproduzione / Jam attiva / coda vuota → nessun `play()` | 176 |
| R-343 | Pausa allo stacco di qualsiasi cuffia o auto (oggi probabilmente già data da `audio_session` con AUDIO_BECOMING_NOISY: si verifica e si aggiunge solo se manca) | I | Prova adb: cuffie JBL staccate durante la riproduzione → pausa; test del gestore se serve codice nuovo | 176 |

### Testi, accessibilità, compatibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-344 | Testi nei sei ARB; etichette per TalkBack e lettori di schermo su impostazioni, interruttori e notifica | I | Test: chiavi presenti in it/en/de/es/fr/pt; test widget delle semantiche | 175, 176 (completo) |
| R-345 | Cache dello streaming, prefetch della coda (D-78), «Scarica» e «Libera spazio» restano come oggi; backup senza l'area Offline | I | Test di oggi verdi; test: backup creato non contiene la cartella Offline | 175 |

## Fuori perimetro
- Download ad app chiusa (R-337, dopo v1).
- Ripresa all'aggancio su desktop.
- Una playlist diversa per ogni dispositivo.
