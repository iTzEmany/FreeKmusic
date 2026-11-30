# Feature «Podcast» (I-02, I-03, I-04, I-08)

Il menu della puntata diventa come quello dei brani, le puntate si selezionano in blocco, la cancellazione del file chiede conferma e l'elenco delle puntate ha ricerca e filtri.
Per chi: l'utente che segue podcast con feed lunghi, su telefono e desktop. Perché ora: oggi su una puntata si può solo segnarla ascoltata o cancellarne il file, subito e senza conferma.

Kickoff del 2026-11-30 (idee I-02, I-03, I-04, I-08 in `docs/ideas.md`). Decisioni: D-780, D-786…D-789, D-802 in `docs/decisioni.md`.
Codice di partenza: `lib/ui/screens/podcast/podcast_detail_screen.dart` (menu della puntata, riproduzione), `PodcastEpisodes` (`lib/data/db/tables.dart`: `played`, `playedAt`, `trackId` nullo = non scaricata),
`EpisodeDownloader.deleteFile` (`lib/services/podcast/episode_downloader.dart`), `watchEpisodes` (`lib/data/repositories/podcast_repository.dart`), `SelectionBar` (`lib/ui/widgets/selection_bar.dart`), `normalize` (`lib/core/text_utils.dart`, D-500).
Fasi: vedi la colonna «Fase» (file in `docs/fasi/`).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Tutto vale su Android, Linux e Windows.
«Puntata in streaming» = non scaricata, suonata dal feed (D-431).

### Menu della puntata (I-02)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-315 | Il menu della puntata (⋮, pressione lunga, tasto destro sul desktop) ha: aggiungi a playlist, metti in coda (dopo il brano corrente / in fondo), preferito, condividi, dettagli, segna ascoltata o non ascoltata (secondo lo stato), scarica (se non scaricata), elimina file (se scaricata, in rosso, R-321) | I | Test widget: puntata scaricata e non scaricata → voci giuste per ciascuna; tasto destro apre lo stesso menu | 174 |
| R-316 | Una puntata in streaming entra in playlist, coda e preferiti come un brano in streaming; suonata da lì riprende dal punto salvato come oggi | I | Test: puntata non scaricata aggiunta a una playlist → riga presente, suonabile; cuore messo; posizione ripresa | 174 |
| R-317 | «Condividi» manda il link della puntata (pagina web dal feed, altrimenti l'indirizzo dell'audio) con titolo della puntata e nome del podcast | I | Test: feed con `<link>` → testo con titolo, podcast e link della pagina; senza `<link>` → indirizzo dell'audio | 174 |
| R-318 | «Dettagli» mostra titolo, podcast, data, durata, descrizione e stato (ascoltata, iniziata, scaricata) | I | Test widget: i campi compaiono con i valori della puntata | 174 |

### Selezione multipla (I-03)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-319 | Pressione lunga (o Ctrl/Maiusc + clic sul desktop) su una puntata apre la stessa barra di selezione delle liste di brani | I | Test widget: pressione lunga → barra con il conteggio; secondo tocco aggiunge; «Esci» chiude | 174 |
| R-320 | Azioni della selezione: segna ascoltate, segna non ascoltate, scarica (solo le non scaricate), elimina file (solo le scaricate, R-321), metti in coda e aggiungi a playlist nell'ordine dell'elenco mostrato | I | Test: 5 puntate miste → ascoltate tutte; «scarica» accoda solo le 3 non scaricate; coda e playlist nell'ordine mostrato | 174 |

### Cancellazione del file (I-04)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-321 | Prima di cancellare il file di una puntata compare la conferma «Eliminare il file? Potrai riscaricarla»; dalla selezione una sola conferma con il numero («Eliminare i file di 4 puntate?»). Annullare non tocca nulla | I | Test widget: elimina → dialogo; «Annulla» → file ancora presente; «Elimina» → `deleteFile` chiamato; 4 selezionate → un dialogo con «4» | 174 |

### Ricerca e filtri (I-08)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-322 | Ricerca nell'intestazione della pagina del podcast (D-415): cerca in titolo e descrizione, ignorando maiuscole e accenti | I | Test: «perche» trova «Perché»; parola solo nella descrizione → trovata; nessun risultato → messaggio vuoto | 174 |
| R-323 | Filtri combinabili «Non ascoltate», «Scaricate», «Iniziate» (posizione salvata > 0 e non ascoltata) | I | Test: elenco di 10 con stati misti → ciascun filtro e la loro combinazione danno le puntate giuste | 174 |
| R-324 | Ordine «Prima le nuove» / «Prima le vecchie», ricordato per ogni podcast; filtri e ricerca ripartono da zero a ogni apertura | I | Test: ordine cambiato, pagina chiusa e riaperta → ordine tenuto, filtri spenti, ricerca vuota | 174 |
| R-325 | Avviare una puntata mette in coda le puntate visibili (dopo ricerca e filtri) nell'ordine mostrato | I | Test: filtro «Non ascoltate» con ordine «nuove» → coda = puntate non ascoltate dalla più nuova, a partire da quella toccata | 174 |
| R-326 | Feed lunghi: ricerca e filtri restano fluidi con 2000 puntate (lavoro sul DB fuori dal thread UI) | U | Test con 2000 puntate in memoria: filtro + ricerca < 100 ms nel repository | 174 |

### Testi, accessibilità, compatibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-327 | Testi nei sei ARB; etichette per TalkBack e lettori di schermo su voci, filtri, ricerca e barra; il numero di risultati si annuncia | I | Test: chiavi presenti in it/en/de/es/fr/pt; test widget delle semantiche | 174 |
| R-328 | Iscrizione, aggiornamento dei feed, scaricamento e riproduzione delle puntate restano come oggi | I | Test di oggi su podcast verdi senza modifiche ai casi esistenti | 174 |

## Fuori perimetro
- «Annulla» che riscarica una puntata cancellata.
- Ricerca fra tutti i podcast insieme (qui solo dentro un podcast).
- Selezione di puntate di podcast diversi insieme.
