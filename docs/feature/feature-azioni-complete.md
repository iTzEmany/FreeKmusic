# Feature «Azioni complete» (I-01, I-07, I-06, I-05)

I risultati online e la selezione multipla dei brani in streaming hanno le azioni che oggi hanno solo i brani locali (preferito, condividi, album, dettagli, playlist, coda);
dall'elenco delle playlist si rinomina e si elimina senza aprirle; eliminare una playlist (anche intelligente) si annulla.
Per chi: l'utente, su telefono e desktop. Perché ora: le stesse azioni si comportano in modo diverso a seconda di dove sta il brano.

Kickoff del 2026-11-30 (idee I-01, I-07, I-06, I-05 in `docs/ideas.md`). Decisioni: D-780…D-785, D-802 in `docs/decisioni.md`.
Codice di partenza: `onlineResultActions` e `onlineTrackActions` (`lib/ui/widgets/track_actions.dart`), gruppo dei brani in streaming in `lib/ui/widgets/bulk_actions.dart`,
`showPlaylistMenu` (`lib/ui/screens/playlists/playlists_screen.dart`), eliminazione in `playlist_detail_screen.dart` e `smart_playlist_screen.dart`.
Fasi: vedi la colonna «Fase» (file in `docs/fasi/`).

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Tutto vale su Android, Linux e Windows.
«Brano online» = risultato di ricerca o pagina online non ancora in libreria (id negativo). «Brano in streaming» = riga della libreria senza file (`kind` 2, D-77).

### Menu dei risultati online (I-01)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-298 | «Preferito» nel menu di un brano online: lo salva in libreria come brano in streaming (senza scaricarlo, come D-65) e mette il cuore; se è già salvato mette o toglie solo il cuore | I | Test: brano online non salvato → riga `kind` 2 salvata con cuore; secondo tocco → cuore tolto, riga ancora salvata | 173 |
| R-299 | «Vai all'album» apre la pagina album online (D-70); la voce compare solo se il risultato ha un album | I | Test widget: risultato con album → voce presente, tocco apre la pagina di quell'album; senza album → voce assente | 173 |
| R-300 | «Dettagli» apre lo stesso foglio dei dettagli dei brani in streaming | I | Test widget: tocco → foglio dei dettagli con titolo, artista, durata del risultato | 173 |
| R-301 | «Condividi» usa la condivisione dei brani online di oggi (`_shareAction`) | I | Test: tocco → stessa chiamata di condivisione di `onlineTrackActions` | 173 |

### Selezione multipla dei brani in streaming (I-07)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-302 | Preferiti: «Aggiungi ai preferiti» o, se lo sono già tutti, «Rimuovi dai preferiti»; il cuore compare anche nella barra rapida | I | Test: 3 brani in streaming senza cuore → tutti col cuore; tutti col cuore → voce «Togli» e cuori tolti; test widget: icona nella barra | 173 |
| R-303 | Condividi come elenco di brani (`shareTracks`, come la condivisione di una playlist) | I | Test: selezione di 3 → una condivisione con i 3 brani nell'ordine della lista | 173 |
| R-304 | Aggiungi a una playlist (foglio «Aggiungi» di oggi) | I | Test: 3 brani → in fondo alla playlist scelta, nell'ordine della lista | 173 |
| R-305 | Metti in coda (dopo il brano corrente e in fondo, come per i brani locali) | I | Test: 3 brani → in coda nell'ordine della lista, nel blocco «in coda» | 173 |
| R-306 | Selezione mista (brani locali e in streaming): compaiono le azioni valide per tutti (preferiti, condividi, playlist, coda); «scarica» agisce solo sui brani in streaming | I | Test: 2 locali + 2 in streaming → le quattro voci presenti e applicate ai 4; «scarica» scarica solo i 2 | 173 |

### Menu dell'elenco playlist (I-06)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-307 | Il menu di una riga dell'elenco playlist (pressione lunga o ⋮ sul telefono, tasto destro sul desktop) ha «Rinomina» ed «Elimina», per le playlist normali e per quelle intelligenti, oltre alle voci di oggi | I | Test widget: pressione lunga e tasto destro aprono il menu con le due voci, per una normale e per un'intelligente | 173 |
| R-308 | «Rinomina» usa lo stesso dialogo e le stesse regole della pagina della playlist | I | Test: nuovo nome salvato e visibile nell'elenco; nome vuoto → non salvato, come oggi | 173 |
| R-309 | «Elimina» è in rosso (D-157) e si comporta come R-310 | I | Test widget: voce in rosso; tocco → stesso esito di R-310 | 173 |

### Annulla dopo l'eliminazione di una playlist (I-05)
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-310 | Eliminare una playlist (normale o intelligente, dalla sua pagina o dall'elenco) non chiede conferma: la playlist sparisce e un avviso «Playlist eliminata · Annulla» resta per 10 s. Dalla pagina della playlist si torna all'elenco e l'avviso compare lì. Se l'app si chiude prima dei 10 s la playlist resta (si cancella davvero solo allo scadere) | I | Test widget: elimina → playlist assente dall'elenco, avviso visibile; dopo 10 s → avviso sparito e riga cancellata dal DB; chiusura simulata prima dei 10 s → playlist ancora nel DB | 173 |
| R-311 | «Annulla» rimette tutto com'era: brani nell'ordine, cuore della playlist, ordinamento e casuale salvati, regole e interruttore dei brani simili di un'intelligente, stesso `uuid` | I | Test: playlist di 20 brani con cuore, ordinamento e casuale → elimina, annulla → tutto identico (confronto riga per riga); intelligente con regole → regole identiche | 173 |
| R-312 | L'eliminazione arriva agli altri dispositivi solo quando l'avviso è sparito; con «Annulla» nessun dispositivo la vede | I | Test di sync: elimina e annulla → nessuna lapide (tombstone) scritta; elimina e attesa 10 s → lapide scritta come oggi | 173 |
| R-313 | Testi nei sei ARB; etichette per TalkBack e lettori di schermo sulle voci nuove; l'avviso si annuncia | I | Test: chiavi presenti in it/en/de/es/fr/pt; test widget delle semantiche | 173 |
| R-314 | I menu e la selezione dei brani locali restano come oggi | I | Test di oggi su `track_actions` e `bulk_actions` verdi senza modifiche ai casi dei brani locali | 173 |

## Fuori perimetro
- «Annulla» per altre cancellazioni (brani dal dispositivo: impossibile, già escluso in `docs/ideas.md`).
- Nuove azioni per i brani locali.
