# Feature «Taglio inizio e fine»

Per ogni brano si possono fissare un punto d'inizio e uno di fine; la riproduzione salta quello che sta prima e dopo, senza toccare il file audio (i due punti stanno nel database).
Per chi: l'utente e i suoi amici con brani presi da YouTube che hanno intro o code lunghe. Perché ora: richiesta di un amico; serve anche sapere cosa succede ai backup fatti prima.

Stato: **fatta** (fasi 240 #377, 241 #380, 242 #379, chiuse il 2026-12-18; correzioni sul tablet vero: foglio sopra la barra di navigazione, «Ascolta intero» che si riarma). Kickoff del 2026-12-15. Decisioni: D-1062…D-1073 in `docs/decisioni.md`.
Codice di partenza: `Tracks` (`lib/data/db/tables/library.dart`, schema 29 in `app_database.dart`), `just_audio_backend.dart` (`setFilePath`, `loadUri`, finestra gapless `setNext`),
`track_loader.dart` (`startAt`), `stream_loader.dart`, `crossfade_engine.dart`, `listen_tracker.dart`, `media_session_publisher.dart` (durata del `MediaItem`),
backup `lib/data/backup/user_data.dart` e `restore_service.dart`, sync `lib/data/sync/track_meta.dart`, Jam `lib/services/jam/jam_models.dart`,
UI `track_edit_dialog.dart`, `track_details_sheet.dart`, `seek_bar.dart`.
Fasi (colonna «Fase»): [240](../storico/fasi/fase-240-taglio-riproduzione.md), [241](../storico/fasi/fase-241-taglio-editor.md), [242](../storico/fasi/fase-242-taglio-backup-sync-jam.md).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Tutto vale su Android, Linux e Windows.
«Brano tagliato» = brano con un punto d'inizio e/o di fine. «Parte suonata» = il tratto fra i due punti. Vale per i brani locali (anche quelli scaricati da YouTube) e per i brani in streaming; non per gli episodi dei podcast.

### Impostare il taglio
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-381 | Voce «Taglia inizio/fine» nel menu di un brano (locale o in streaming; assente sugli episodi) che apre l'editor: barra con tutto il file, due maniglie trascinabili (inizio, fine) con i tempi scritti accanto, «Salva», «Annulla», «Ripristina intero» | I | Test widget: trascina la maniglia d'inizio a 0:35 e salva → nel DB inizio = 35000 ms; «Annulla» → DB invariato; voce assente su un episodio | 241 |
| R-382 | Anteprima nell'editor: «Ascolta dall'inizio» suona 5 s dal punto d'inizio, «Ascolta la fine» suona i 5 s prima del punto di fine; chiudendo l'editor la riproduzione di prima riprende | I | Test con lettore finto: «Ascolta la fine» con fine 3:50 → carica 3:45–3:50; alla chiusura torna brano e posizione di prima | 241 |
| R-383 | In «Modifica brano» due campi «Inizio» e «Fine» (m:ss, mm:ss o h:mm:ss, decimi facoltativi; vuoto = nessun punto) e un tasto che apre l'editor | I | Test widget: «0:35» e «3:50» → 35000 e 230000 ms; «abc» → errore sul campo, nulla salvato; campi vuoti → nessun taglio | 240 |
| R-384 | Limiti: inizio ≥ 0, fine ≤ durata del file, almeno 5 s di parte suonata; valori fuori limite non si salvano e l'errore dice perché | I | Test: file 4:00, inizio 3:58 → rifiutato (meno di 5 s); fine 4:10 → rifiutato; inizio 0:10 fine 0:15 → accettato | 240 |
| R-385 | «Ripristina intero» (editor e «Modifica brano») toglie entrambi i punti | I | Test: brano tagliato → ripristina → DB senza punti, durata mostrata = intera | 240 |

### Riproduzione
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-386 | Si suona solo la parte suonata, per brani locali e in streaming, anche come brano successivo nel passaggio senza pause e nella dissolvenza incrociata (la dissolvenza parte prima del punto di fine) | I | Test con lettore finto: brano 0:35–3:50 → sorgente caricata con quei limiti, anche quando è il successivo in coda; con dissolvenza di 6 s il passaggio inizia a 3:44 | 240 |
| R-387 | Breve dissolvenza al taglio: 0,5 s di volume che sale dal punto d'inizio e scende prima del punto di fine; solo dove c'è un punto e non c'è dissolvenza incrociata attiva | I | Test con lettore finto: brano con solo inizio → rampa all'inizio, nessuna alla fine del file; con dissolvenza incrociata attiva → nessuna rampa del taglio | 240 |
| R-388 | Durata tagliata ovunque: liste, barra di avanzamento (0:00 = punto d'inizio), notifica e schermata di blocco, widget | I | Test: brano 4:40 tagliato 0:35–3:50 → lista «3:15», `MediaItem.duration` 3:15, barra da 0:00 a 3:15 | 240 |
| R-389 | Ci si sposta solo dentro la parte suonata; uno spostamento alla fine passa al brano dopo senza posizioni oltre la durata | I | Test: seek a 3:15 su brano da 3:15 → brano successivo; posizione mai > durata (issue just_audio #778) | 240 |
| R-390 | «Ripeti brano» ricomincia dal punto d'inizio; «riprendi da dove avevi lasciato» vale sulla parte suonata e una posizione salvata fuori dalla parte suonata riparte dall'inizio | I | Test: ripeti uno → riparte a 0:00 della parte suonata; posizione salvata 0:10 con nuovo inizio 0:35 → riparte da 0:00 | 240 |
| R-391 | «Ascolta intero» nel menu di un brano tagliato: suona il file completo solo questa volta; alla volta dopo il taglio torna | I | Test: «Ascolta intero» → sorgente senza limiti e durata intera; ascolto successivo → di nuovo tagliato | 240 |
| R-392 | Conteggio ascolti, cronologia, scrobbling e regole o filtri per durata usano la durata tagliata | I | Test: brano tagliato a 1:00, ascoltato 0:40 → conta come ascoltato con la stessa soglia degli altri brani; regola «durata > 2:00» non lo include | 240 |

### Liste e più brani
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-393 | Icona forbici accanto ai brani tagliati nelle liste, con etichetta per la lettura vocale («tagliato») | I | Test widget: brano tagliato → icona e semantica presenti; brano intero → assenti | 240 |
| R-394 | Selezione multipla: «Salta inizio/fine…» (salta i primi N s, togli gli ultimi M s, uguali per tutti) e «Togli taglio»; i brani che resterebbero sotto i 5 s non si toccano e il messaggio finale dice quanti tagliati e quanti saltati; gli episodi selezionati si saltano | I | Test: 3 brani (4:00, 3:00, 0:20), N=15 M=10 → primi due tagliati, terzo saltato, messaggio «2 tagliati, 1 saltato» | 241 |

### Dati
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-395 | Il taglio resta dopo una nuova scansione e dopo la modifica dei tag; se il file viene sostituito (versione migliore, riscaricato) e la durata cambia di più di 2 s il taglio si toglie e l'app lo dice; entro 2 s resta | I | Test: sostituzione con durata +5 s → punti tolti e avviso; +1 s → punti invariati; nuova scansione → punti invariati | 240 |
| R-396 | Il backup contiene i tagli e il ripristino li rimette; un backup fatto prima della feature si ripristina senza errori e con brani interi; un backup nuovo aperto da un'app vecchia segue il limite che esiste già (schema più nuovo → rifiutato con «backup di un'app più nuova»), il campo del taglio non aggiunge altri errori | I | Test: ripristino di un backup di prova senza il campo → nessun errore, brani interi; con il campo → punti ripristinati; `kBackupFormat` invariato | 242 |
| R-397 | La sincronizzazione tra dispositivi porta i tagli (aggiunta, modifica, rimozione) | I | Test: dispositivo A taglia, sync → B ha gli stessi punti; A toglie il taglio, sync → B intero | 242 |
| R-398 | Nella Jam gli altri sentono il brano tagliato come chi lo ha messo in coda; un'app senza la feature lo sente intero senza errori | I | Test sui modelli Jam: elemento con punti → l'ospite carica la sorgente con quei limiti; messaggio senza i campi → brano intero | 242 |
| R-399 | Il file audio e i suoi tag non si modificano mai per il taglio | I | Test: taglio salvato → mtime e hash del file invariati, nessuna chiamata a `SafeTagWriter` | 240 |

### Accessibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-400 | Le maniglie si regolano con la lettura vocale (azioni aumenta/diminuisci di 1 s, valore letto come tempo) e da tastiera su desktop (frecce: 1 s, Maiusc+frecce: 10 s) | I | Test widget: azione semantica «aumenta» sulla maniglia d'inizio → +1 s; tasto freccia destra con fuoco → +1 s | 241 |

### Rimandati
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-401 | «Inizia da qui» / «Finisci qui» nel menu del brano in riproduzione (usano la posizione attuale) | R | Test: posizione 0:42 → «Inizia da qui» → inizio 42000 ms | dopo v1 |
| R-402 | Proposta automatica di inizio e fine saltando i silenzi (analisi dell'audio) | R | Test su un file con 8 s di silenzio iniziale → proposta inizio ≈ 0:08 | dopo v1 |

## Fuori perimetro
- Tagliare davvero il file o esportare una copia tagliata.
- Taglio degli episodi dei podcast (hanno già la ripresa dal punto lasciato).
- Più tratti da saltare dentro lo stesso brano.
- Dissolvenze personalizzabili al taglio (la durata è fissa: R-387).
