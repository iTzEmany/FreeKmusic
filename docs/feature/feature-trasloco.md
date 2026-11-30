# Feature «Trasloco» (I-15)

Dal telefono (o PC) vecchio a quello nuovo, nella LAN e senza cloud: libreria, impostazioni, file audio, podcast e temi passano con un abbinamento e un tocco.
Per chi: l'utente che cambia telefono. Perché ora: oggi serve un backup, copiarlo a mano, ripristinarlo e copiare a parte la musica.

Kickoff del 2026-11-30 (idea I-15 in `docs/ideas.md`). Decisioni: D-799, D-801…D-803 in `docs/decisioni.md`.
Codice di partenza: backup e ripristino (`lib/services/backup/backup_service.dart`, `restore_service.dart`: `stageFullRestore`, `applyPendingRestore`, `mergeBackup`, D-680),
abbinamento con PIN e dispositivi fidati (`lib/services/share/trusted_devices.dart`), nodo LAN HTTP/HTTPS e rotte firmate (`docs/architettura/sync-backup-jam.md`),
ricezione su Android (`ReceiveService.kt`, servizio in primo piano), `kDeviceBoundKeys`.
Fasi: vedi la colonna «Fase» (file in `docs/fasi/`).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Vale fra qualsiasi coppia: telefono → telefono, PC → telefono, telefono → PC.
«Vecchio» = il dispositivo da cui si parte; «nuovo» = quello che riceve.

### Avvio e abbinamento
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-367 | Al primo avvio dell'app il nuovo propone «Vieni da un altro dispositivo?» (si può saltare); in entrambi la voce «Trasloco» nelle impostazioni, con i ruoli «Manda da qui» e «Ricevi qui» | I | Test widget: primo avvio → proposta; «Salta» → non ricompare; voce nelle impostazioni con i due ruoli | 179 |
| R-368 | Abbinamento con il PIN di oggi; dopo il trasloco i due sono fidati `mine` l'uno dell'altro | I | Test con due nodi in memoria: PIN giusto → abbinati e `mine`; PIN sbagliato → rifiutato, nulla passa | 179 |

### Cosa passa
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-369 | Passa il contenuto del backup di oggi (libreria con playlist, preferiti, cronologia, tag, testi, copertine; impostazioni senza `kDeviceBoundKeys`; temi e sfondi; podcast con iscrizioni), con il formato del backup invariato (D-280, D-319) | I | Test con due nodi: dopo il trasloco playlist, preferiti, ascolti, iscrizioni e temi del nuovo = quelli del vecchio; zip identico a quello di «Esporta backup» | 179 |
| R-370 | Passano tutti i file audio della libreria e le puntate scaricate, copiati via LAN nella cartella musica del nuovo (stessa struttura di cartelle relativa); i brani del DB puntano ai nuovi percorsi | I | Test con due nodi e 3 file in 2 cartelle → stessi file e cartelle sul nuovo, `sha256` uguali, brani suonabili dai nuovi percorsi | 179 |
| R-371 | Prima di iniziare il nuovo controlla lo spazio (file + margine di 500 MB, D-84); se non basta lo dice con i numeri e non parte | I | Test con spazio finto: 10 GB da copiare e 8 GB liberi → messaggio con i due valori, nulla copiato | 179 |
| R-372 | Non passano: altri dispositivi fidati, chiavi segrete (D-255), area Offline, cache dello streaming, cestino dell'app | I | Test: dopo il trasloco il nuovo non ha i fidati del vecchio (tranne il vecchio stesso), nessuna chiave, nessun file di Offline e cache | 179 |
| R-373 | Nuovo vuoto → si sostituisce tutto (come «Sostituisci», con riavvio, D-680); nuovo con brani → chiede «Sostituisci» o «Unisci» (unione di oggi, che non cancella nulla) | I | Test: nuovo vuoto → nessuna domanda, sostituito; nuovo con 5 brani → dialogo; «Unisci» → 5 brani + quelli del vecchio | 179 |
| R-374 | Nuovo con la versione lite: avviso «I brani in streaming non suoneranno su questa versione» prima di iniziare | I | Test: flavor lite finto → avviso; full → niente | 180 |

### Andamento ed errori
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-375 | Avanzamento su entrambi: fase (dati, file), N di M file, GB copiati, tempo stimato; «Annulla» ferma senza toccare il vecchio | I | Test widget con trasporto finto: valori aggiornati; «Annulla» → trasferimento fermo, vecchio invariato | 180 |
| R-376 | Rete caduta o schermo spento: il trasloco riprende da dove era, saltando i file già copiati e verificati (`sha256`); su Android un servizio in primo piano con notifica tiene viva l'app su entrambi durante il trasloco | I | Test: interruzione dopo 2 di 5 file → ripresa copia solo 3; prova adb a due telefoni con schermo spento 5 min a metà | 180 |
| R-377 | Il vecchio resta com'è: nessun file o dato cancellato | I | Test: dopo il trasloco DB e file del vecchio identici a prima (confronto `sha256`) | 179 |
| R-378 | Fine: riepilogo sul nuovo (brani, playlist, file copiati, file saltati con il motivo) | I | Test widget: riepilogo con i conteggi; un file illeggibile sul vecchio → elencato fra i saltati | 180 |

### Testi, accessibilità, compatibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-379 | Compatibilità (D-07): rotte nuove senza cambiare quelle di oggi; con una versione vecchia dall'altra parte «Aggiorna l'app per il trasloco» | I | Test: nodo senza la capacità → messaggio, nessun errore; rotte di sync e invio invariate | 179 |
| R-380 | Testi nei sei ARB; etichette per TalkBack e lettori di schermo su proposta, ruoli, avanzamento e riepilogo; l'avanzamento si annuncia a tappe (ogni 25%) | I | Test: chiavi presenti in it/en/de/es/fr/pt; test widget delle semantiche | 180 |

## Fuori perimetro
- Trasloco via internet o cloud.
- Scelta delle cartelle da copiare.
- Svuotare il vecchio dopo il trasloco.
