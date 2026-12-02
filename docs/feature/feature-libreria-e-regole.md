# Feature «Libreria e regole» (I-12, I-13, I-14, I-16)

Una pagina di controllo conta i problemi della libreria (copertine, testi e tag mancanti, file spariti o rotti, bassa qualità, doppioni) e li corregge in blocco;
un brano di bassa qualità si sostituisce con una versione migliore tenendo playlist e ascolti; le playlist intelligenti hanno regole «su questo dispositivo» e «su un altro dispositivo»;
la Home mostra cosa ascoltavi in questo periodo negli anni passati.
Per chi: l'utente con una libreria grande e più dispositivi. Perché ora: oggi i problemi della libreria si vedono solo brano per brano.

Kickoff del 2026-11-30 (idee I-12, I-13, I-14, I-16 in `docs/ideas.md`). Decisioni: D-793…D-797, D-800, D-802 in `docs/decisioni.md`.
Codice di partenza: colonne di `tracks` (`lib/data/db/tables.dart`: `bitrateKbps`, `hasCover`, `lyricsPlain`/`lyricsSynced`, `missing`, `ignored`, `kind`, `isrc`, `sha256`),
`missing_tracks_screen.dart`, `hidden_tracks_screen.dart`, arricchimento (`lib/services/online/enrich_parts.dart`), `SafeTagWriter`, `TrackEditor.writeToFiles`,
regole (`lib/services/library/rules/`: `rule_ast.dart`, `rule_parser.dart`, `rule_sql.dart`), `smart_playlist_editor.dart`, tabella `plays`, `PlayHistoryRepository`,
blocchi della Home (`lib/ui/screens/home/home_bottom_rows.dart`, `home_blocks.dart`), criterio di confronto dei brani di «Continua qui» (`track_resolver`, D-779).
Fasi: vedi la colonna «Fase» (file in `docs/fasi/`).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Tutto vale su Android, Linux e Windows salvo dove è scritto.
«Cestino dell'app» = cartella dell'app dove un file sostituito resta 30 giorni, fuori da libreria, scansione e backup.

### Controllo della libreria (I-12)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-346 | Pagina «Controllo della libreria» dal menu ⋮ della Libreria; la voce mostra il numero totale dei problemi. I conteggi si calcolano all'apertura, fuori dal thread UI | I | Test widget: voce con il numero; test del repository con un DB di prova: conteggi giusti per ogni categoria | 177 |
| R-347 | Categorie: senza copertina, senza testo, tag mancanti (artista, album, anno o genere), file spariti, file rotti (illeggibili o durata 0), bassa qualità (R-353), doppioni (R-351); ciascuna apre l'elenco dei brani | I | Test: DB con un brano per categoria → ogni categoria conta 1 e il suo elenco mostra quel brano; un brano nascosto non si conta | 177 |
| R-348 | Categoria «Non più disponibili online»: brani in streaming salvati la cui sorgente non risponde più; il controllo parte solo con «Controlla» (rete), con avanzamento | I | Test con risolutore finto: 3 sorgenti, 1 sparita → categoria con 1; senza «Controlla» → categoria «non controllata» | 177 |
| R-349 | Azioni in blocco su un elenco (tutti o una selezione): arricchisci (tag, testi, copertina dalle fonti di oggi, senza toccare quello messo a mano, D-117, D-121), cerca copertina, nascondi, togli dalla libreria (solo spariti e non disponibili), scrivi i tag nei file (solo se chiesto, via SafeTagWriter) | I | Test: arricchisci su 3 brani, uno con copertina messa a mano → quella resta; «scrivi i tag» con la scrittura spenta → nessuna scrittura; «togli» non compare per i brani con file | 177 |
| R-350 | Dopo un'azione i conteggi si aggiornano | I | Test widget: nascondi 2 brani → categoria scende di 2 | 177 |
| R-351 | Doppioni: stesso titolo e artista (senza maiuscole e accenti) e durata entro 3 s, mostrati a gruppi; la tolleranza è una sola costante per tutta l'app (anche la pulizia dei doppioni della fase 21, oggi 2 s) | I | Test: «Perché» / «perche» stesso artista, 200 s e 202 s → un gruppo; 200 s e 205 s → nessuno | 177 |
| R-352 | In un gruppo di doppioni si sceglie il brano da tenere (riusa `DuplicateRepository.merge` della fase 21): gli altri si nascondono (nessun file cancellato) e le loro playlist, ascolti, preferito e testi passano al tenuto | I | Test: gruppo di 2, B in una playlist con 5 ascolti → tieni A: A nella playlist al posto di B, 5 ascolti su A, B nascosto, file di B presente | 177 |

### Versione migliore (I-13)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-353 | «Bassa qualità» = sotto 128 kbps (contato all'apertura della pagina, senza rete); «troncato» = più corto di oltre 10 s della versione online, controllato solo su «Cerca una versione migliore» e mostrato nel confronto | I | Test: 96 kbps → bassa; 192 kbps → no; ricerca con versione online di 15 s più lunga → foglio segna «troncato» | 177 |
| R-354 | «Cerca una versione migliore» nel menu di un brano con file (solo flavor full) e dall'elenco «Bassa qualità»; scarica la versione con l'audio migliore via yt-dlp in una cartella temporanea dell'app | I | Test con downloader finto: voce presente nel flavor full, assente in lite; file scaricato nella cartella temporanea, libreria non toccata | 177 |
| R-355 | Anteprima obbligatoria: foglio che confronta vecchio e nuovo (ascolto di entrambi, kbps, durata, formato) con «Sostituisci» e «Scarta»; «Scarta» cancella solo il file temporaneo | I | Test widget: foglio con i due valori; «Scarta» → file temporaneo cancellato, brano invariato | 177 |
| R-356 | «Sostituisci»: il nuovo file prende il posto del vecchio nella stessa cartella, con lo stesso nome e la nuova estensione; il brano tiene id, playlist, ascolti, preferito, testi e copertina; il vecchio file va nel cestino dell'app | I | Test: brano in 2 playlist con 10 ascolti → dopo la sostituzione stesso id, 2 playlist, 10 ascolti, bitrate nuovo; vecchio file nel cestino | 177 |
| R-357 | Cestino dell'app: elenco dei file sostituiti con «Ripristina» (rimette il vecchio file e i suoi valori) e cancellazione automatica dopo 30 giorni; mai file fuori dal cestino | I | Test con orologio finto: dopo 31 giorni file cancellato; «Ripristina» al giorno 5 → vecchio file al suo posto, bitrate vecchio | 177 |
| R-358 | I tag del nuovo file si scrivono dai valori del DB solo se la scrittura dei tag nei file è accesa (SafeTagWriter) | I | Test: scrittura spenta → nessuna chiamata a SafeTagWriter; accesa → una chiamata con i valori del brano | 177 |

### Regole «su questo dispositivo» e «su un altro» (I-14)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-359 | Nuovi campi nel linguaggio delle regole e nell'editor: «scaricato qui» (c'è il file su questo dispositivo), «solo in streaming», «offline» (nell'area Offline, feature «Offline e ripresa») | I | Test del parser e di `rule_sql`: ciascun campo dà i brani giusti su un DB di prova; il testo canonico fa andata e ritorno | 178 |
| R-360 | Campi «presente su <dispositivo>» e «non presente su <dispositivo>» per i tuoi dispositivi fidati (`mine`); l'editor propone i loro nomi | I | Test: inventario finto di B con 2 brani su 5 → «non presente su B» dà gli altri 3 | 178 |
| R-361 | Inventario: a ogni sincronizzazione i dispositivi `mine` si scambiano l'elenco dei brani che hanno come file, confrontati con il criterio di «Continua qui»; la regola usa l'ultimo elenco e l'editor mostra «aggiornato il <data>»; mai sincronizzato → la regola dice «non ancora sincronizzato» e non dà brani | I | Test di sync con due nodi: inventario ricevuto e salvato; brano uguale con percorso diverso → riconosciuto; nodo mai sincronizzato → messaggio e nessun brano | 178 |
| R-362 | Compatibilità (D-07): un dispositivo con una versione che non manda l'inventario non rompe la sincronizzazione; le regole vecchie si leggono uguali | I | Test: sync con un nodo senza la capacità → sync riuscita, nessun inventario; regole salvate prima → stesso testo e stesso risultato | 178 |

### «Un anno fa oggi» (I-16)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-363 | Riga in Home «Un anno fa oggi»: brani della libreria ascoltati da 3 giorni prima a 3 giorni dopo la data di oggi negli anni passati, a gruppi per anno («1 anno fa», «2 anni fa»), ordinati per ascolti nel periodo; un gruppo compare solo con almeno 5 brani, la riga solo se c'è un gruppo | I | Test con orologio finto: ascolti del 28/11/2025 e 1/12/2024 → due gruppi; 4 brani → nessun gruppo; brano in streaming → escluso (D-83) | 178 |
| R-364 | La riga ha il tasto per suonare il gruppo (coda nell'ordine mostrato) | I | Test widget: tocco → coda con i brani del gruppo nell'ordine | 178 |

### Testi, accessibilità, compatibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-365 | Testi nei sei ARB; etichette per TalkBack e lettori di schermo su pagina, categorie, foglio di confronto, campi delle regole e riga della Home | I | Test: chiavi presenti in it/en/de/es/fr/pt; test widget delle semantiche | 177 (parte), 178 |
| R-366 | Brani spariti, brani nascosti, arricchimento automatico, regole di oggi e blocchi della Home restano come oggi | I | Test di oggi verdi senza modifiche ai casi esistenti | 177 (parte), 178 |

## Fuori perimetro
- Notifiche dei problemi della libreria.
- Doppioni per impronta audio.
- Inviare i brani «non presenti su <dispositivo>» con un tocco (si usa «Invia a un dispositivo» di oggi).
