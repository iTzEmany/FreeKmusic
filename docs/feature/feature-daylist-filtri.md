# Feature «Daylist: filtri al posto degli umori»

Nella Daylist gli umori spariscono: per ogni fascia oraria si scelgono i generi e si restringono per ritmo (BPM), intensità, epoca, voce (cantato o strumentale) e lingua del testo, vedendo subito quanti brani restano. Ritmo e intensità li misura l'app dall'audio dei file. I brani si estraggono a caso, con regole di varietà, senza spinta agli ascolti o ai preferiti.
Per chi: l'utente, sui suoi telefoni e sul PC, senza server. Perché ora: con i generi della fase 273 gli umori sono vaghi e doppi; servono scelte precise e misurabili.

Stato: **costruita** (fasi 281 e 282 chiuse, 283 fatta). Kickoff del 2026-12-29. Decisioni: D-1496…D-1515 in `docs/decisioni.md`. Rischi R148–R154 in [`99-rischi-e-fallback.md`](../99-rischi-e-fallback.md); architettura in [`libreria-e-dati.md`](../architettura/libreria-e-dati.md), ultima sezione.
Codice di partenza: `lib/core/daylist/{daylist_slots,mood_table}.dart`, `lib/services/daylist/{daylist_builder,daylist_taste,daylist_genres,daylist_store}.dart`, `lib/providers/daylist_providers.dart`, `lib/ui/screens/settings/daylist_settings.dart` e `daylist_settings/`, `lib/ui/screens/daylist/`,
`third_party/metadata_god/rust/src/api/spectrum.rs` (decodifica), `track_enrich.details` (BPM di Deezer) e `track_enrich.instrumental`, regole in `lib/data/rules/`, sync `lib/data/sync/tables_sync.dart`, backup `lib/data/backup/`.
Aspetto approvato: [`a-pagina.html`](../mockups/daylist-filtri/a-pagina.html) (editor) e [`comune.html`](../mockups/daylist-filtri/comune.html) (elenco, correzione, testata, misura, copia); si scostano dal requisito solo in due punti, dove vale il requisito: l'interruttore «Includi» (R-411) e il titolo dei generi evitati, che resta «Generi da evitare».
Fasi (colonna «Fase»): [281](../storico/fasi/fase-281-misura-ritmo-intensita.md), [282](../storico/fasi/fase-282-daylist-filtri.md), [283](../storico/fasi/fase-283-correzioni-regole-copie.md).
Prototipo del calcolo: [`daylist-filtri-prototipo.rs`](daylist-filtri-prototipo.rs).

## Parole
- **Filtri**: ritmo, intensità, epoca, voce, lingua. Un filtro senza scelte è spento.
- **Dato mancante**: il brano non ha il valore che un filtro acceso chiede.
- **Brani adatti**: brani di libreria (non mancanti, non nascosti) che passano generi, evitati e filtri della fascia.
- **Correzione**: valore messo a mano dall'utente.

## Requisiti
Priorità: **I** indispensabile · **U** utile · **R** rimandabile. Tutto vale su Android, Linux e Windows.

### Filtri di una fascia
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-403 | Gli umori spariscono da fasce, impostazioni e testi, compresa la tabella genere → umore | I | Test: nessuna stringa `daylistMood*` negli ARB e nessun `Mood` in `lib/`; l'editor di una fascia non mostra umori | 282 |
| R-404 | Aggiornando, ogni fascia tiene orario, acceso/spento, quota online, generi preferiti ed evitati; gli umori salvati si ignorano e i filtri sono vuoti; una fascia che aveva solo umori prende tutti i generi. Vale anche per un backup vecchio | I | Test: JSON salvato dalla 1.11.0 con umori → stessi campi, filtri vuoti; fascia con solo umori → `passes` vero per ogni genere non evitato | 282 |
| R-405 | I filtri valgono per tutta la fascia. Fra filtri diversi un brano deve passarli tutti; dentro un filtro basta una delle scelte. Nessun genere preferito = tutti i generi; gli evitati restano sempre fuori | I | Test: rock + '70–'80 + italiano → passa solo chi ha rock, anno 1970–1989 e italiano; nessun genere + Lento → un jazz lento passa | 282 |
| R-406 | Ritmo: cursore a due maniglie da 60 a 200 BPM e tre tasti che le spostano: Lento (<90), Medio (90–120), Veloce (>120). Maniglia a un estremo = nessun limite da quella parte (sotto 60 e sopra 200 compresi); cursore intero = filtro spento | I | Test widget: «Medio» → 90–120; maniglie agli estremi → filtro spento; brano a 210 BPM passa con 120–200 | 282 |
| R-407 | Intensità: Bassa, Media, Alta, anche più di una. Ogni livello è un terzo dei brani misurati della libreria; una correzione è un livello fisso | I | Test: 9 brani misurati → 3 per livello; un brano corretto ad «Alta» resta Alta qualunque sia il punteggio | 282 |
| R-408 | Epoca: tasti dei decenni presenti in libreria, anche più di uno e non vicini; usa l'anno del brano | I | Test: libreria con 1974, 1988, 2015 → tasti '70, '80, 2010; '70 + 2010 → il 1988 è fuori | 282 |
| R-409 | Voce: Cantato o Strumentale (uno solo; nessuno = filtro spento) | I | Test: Strumentale → solo brani strumentali | 282 |
| R-410 | Lingua: tasti delle lingue presenti in libreria, dalla più frequente, anche più di una. Un brano in due lingue passa con ognuna delle due | I | Test: brano it+en → passa con Italiano e passa con Inglese, non con Spagnolo | 282 |
| R-411 | Un brano con un dato mancante resta fuori dal filtro acceso; sotto un filtro acceso compare «Includi i 4 brani senza BPM», spento di serie, solo se quel filtro ne sta escludendo (o se è già acceso) | I | Test: 10 brani adatti e 4 senza BPM con filtro Lento → 10; con «Includi» → 14; nessun brano senza BPM → interruttore assente | 282 |

### Numero di brani adatti
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-412 | Nell'editor della fascia il numero di brani adatti è sempre visibile e cambia a ogni scelta, entro 300 ms con 2500 brani, senza bloccare l'interfaccia; accanto, quanti restano fuori per un dato mancante e quale («+ 120 senza BPM») | I | Test widget: tocco su un genere → numero nuovo; misura del calcolo con 2500 brani di prova sotto 300 ms | 282 |
| R-413 | Sotto 15 brani il numero diventa rosso e l'app propone il filtro da togliere che ne recupera di più («Senza Epoca: 84»), con un tocco per toglierlo; se nessuno da solo basta lo dice. Sotto 15 la daylist non si crea, come oggi (D-473) | I | Test: filtri che danno 6 brani, senza Epoca 84 → avviso con «Epoca» e 84; tocco → filtro Epoca spento | 282 |
| R-414 | Toccando il numero si apre l'elenco dei brani adatti, con genere, BPM, intensità, anno, voce e lingua di ogni brano; dalla riga si apre il menu del brano | I | Test widget: 20 brani adatti → elenco di 20 righe con i dati | 282 |
| R-415 | Se c'è un filtro di ritmo o intensità e la misura non è finita, l'editor lo dice («Misurati 800 di 2400») e porta a «Misura ora» | I | Test widget: 800 su 2400 misurati e filtro Lento → testo presente; tutto misurato → assente | 282 |

### Fascia: altro
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-416 | Fasce di serie e «Ripristina fascia»: solo generi, nessun filtro | I | Test: `DaylistConfig.defaults()` → filtri vuoti in tutte le fasce | 282 |
| R-417 | «Copia da un'altra fascia»: copia generi preferiti, evitati e filtri; orario, quota e acceso/spento non cambiano | U | Test: copia Sera in Mattina → stessi generi e filtri, orario invariato | 282 |
| R-418 | La pagina Daylist scrive sotto il titolo i filtri usati («60–90 BPM · anni '70 · italiano»; con una maniglia all'estremo «fino a 120 BPM» o «da 120 BPM»); senza filtri non scrive nulla | U | Test widget: con e senza filtri | 282 |

### Scelta dei brani
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-419 | I brani propri si estraggono a caso fra tutti quelli adatti: ascolti, preferiti, ore di ascolto e «riscoperte» non contano | I | Test: 1000 estrazioni da 200 brani dello stesso genere e di artisti diversi, uno con 500 ascolti e il cuore → esce quanto gli altri (±20 %) | 282 |
| R-420 | Al massimo 2 brani dello stesso artista, mai uno dopo l'altro; oltre 2 solo se altrimenti non si arriva a 50 | I | Test: 60 brani di 30 artisti → nessuno oltre 2 e nessuna coppia vicina; 60 brani di 3 artisti → 50 brani | 282 |
| R-421 | I brani delle ultime 5 Daylist escono solo quando non ce ne sono altri adatti; a quel punto prima quelli usciti da più tempo | I | Test: 300 brani adatti, 5 daylist passate → nessun ripetuto; 60 adatti → si riusano prima i più vecchi | 282 |
| R-422 | I generi della fascia hanno parti simili: ognuno contribuisce allo stesso numero di brani finché ne ha di non usciti nelle ultime 5 Daylist; il resto lo riempiono gli altri generi, senza ripetizioni. Senza generi scelti si equilibrano i generi presenti fra i brani adatti | I | Test: 1000 rock e 40 jazz, 34 brani da scegliere → 17 e 17; con 5 jazz → 5 e 29; 40 jazz tutti usciti di recente → 0 jazz e 34 rock | 282 |
| R-423 | I suggeriti online restano, con la quota per fascia; partono da brani propri adatti estratti a caso. Si scarta un suggerito che viola un filtro acceso per ciò che si sa (BPM e anno da Deezer, se noti); se il dato manca resta | I | Test: filtro Lento, suggeriti 80, 150 e ignoto → restano 80 e ignoto | 282 |
| R-424 | La Daylist della fascia in corso resta la stessa fino al cambio di fascia, a «Rigenera» o a una modifica della fascia; una misura nuova non la cambia | I | Test: misura di 100 brani a daylist fatta → stessi brani | 282 |

### Misura
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-425 | L'app misura ritmo e intensità dei file di libreria mp3, m4a, flac, ogg vorbis e wav, sui 120 secondi centrali; non Opus e WebM, non lo streaming, non gli episodi dei podcast | I | Test Rust su file sintetici: 100, 125 e 150 BPM entro il 4 %; file Opus → errore chiaro e brano segnato non misurabile | 281 |
| R-426 | Sul telefono la misura parte quando si apre l'app in carica, dopo qualche secondo senza tocchi, e continua a schermo spento con una notifica («Misura 800 di 2400», «Pausa»); lavora anche mentre si ascolta musica, un brano per volta a bassa priorità. Staccata la carica si ferma dopo il brano in corso e riprende alla prossima apertura in carica. Sul PC parte quando non lo si usa | I | Test con carica e attività finte: in carica → parte; staccato il cavo → fermo dopo il brano in corso; ricollegato → continua dal successivo | 281 |
| R-445 | Fino a 20 brani nuovi o cambiati si misurano appena arrivano, anche a batteria; oltre 20 aspettano la carica | I | Test: 20 da misurare a batteria → misurati; 21 → fermo finché non è in carica | 281 |
| R-427 | «Misura ora» nelle impostazioni Daylist parte subito anche a batteria, con avanzamento («800 di 2400»), «Pausa» e quanti brani non si possono misurare e perché | I | Test widget: tocco → avanzamento; «Pausa» → fermo e il conto resta | 281 |
| R-428 | Un file nuovo o cambiato torna da misurare; le correzioni restano. Un file che non si riesce a leggere si segna e non si riprova finché non cambia | I | Test: mtime o dimensione cambiati → da misurare; correzione invariata | 281 |
| R-429 | La misura usa un solo brano per volta e non rallenta la riproduzione né l'interfaccia | I | Misura sul Redmi in build `--profile`: fotogrammi lenti non peggiori di oggi con «Misura ora» acceso | 281 |

### Voce e lingua
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-430 | Voce: brano con testo = cantato; segnalato strumentale (LRCLIB o titolo) e senza testo = strumentale; altrimenti sconosciuto | I | Test sui tre casi; testo arrivato dopo → diventa cantato | 281 |
| R-431 | Lingua riconosciuta dal testo sul dispositivo, senza rete; si ricalcola quando il testo cambia. La seconda lingua si segna solo se è sicura e copre almeno il 30 % del testo | I | Test con testi scritti per la prova: tutto italiano → it; metà it e metà en → it+en; ritornello inglese del 10 % → it | 281 |

### Vedere e correggere
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-432 | Dettagli del brano: BPM, intensità, voce e lingua con la fonte (misurato, Deezer, dal testo, a mano) | I | Test widget: brano misurato a 96 → «96 BPM · misurato» | 281 |
| R-433 | Precedenza: a mano, poi misurato, poi Deezer | I | Test: Deezer 140, misurato 71, a mano 142 → 142; tolta la correzione → 71 | 281 |
| R-434 | «Correggi ritmo, voce e lingua» nel menu del brano: BPM con ×2, ÷2 e numero libero (30–300), intensità, voce, una o due lingue; «Torna automatico» per ogni dato | I | Test widget: 71 → ×2 → 142 salvato; «Torna automatico» → 71; 12 BPM → errore, nulla salvato | 283 |
| R-435 | La correzione vale anche su più brani scelti insieme: si scrivono solo i dati toccati, gli altri restano | I | Test: 12 brani, solo Voce = strumentale → 12 voci cambiate, lingue e BPM invariati | 283 |
| R-436 | Playlist intelligenti: regole nuove Intensità, Voce e Lingua; la regola BPM usa a mano, misurato, Deezer | I | Test SQL: «voce è strumentale» e «lingua è italiano» danno i brani giusti; BPM 90–100 trova un brano solo misurato | 283 |

### Dati
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-437 | Il backup porta misure e correzioni; il ripristino le rimette ai brani giusti. Una misura vale solo se il file è lo stesso, altrimenti si rimisura; le correzioni valgono sempre. Un backup senza questi dati si ripristina senza errori | I | Test: giro backup → ripristino uguale; backup della 1.11.0 → nessun errore | 283 |
| R-438 | La sincronizzazione fra i propri dispositivi porta solo le correzioni: vince la più recente, anche quando è «Torna automatico»; un'app vecchia le ignora senza errori | I | Test: A corregge, B più tardi torna automatico → automatico su tutti e due | 283 |
| R-439 | Correzioni e misure seguono il brano: unione di doppioni, download di un brano in streaming, versione migliore, cestino e ripristino | I | Test per ogni caso: la correzione resta sul brano che rimane | 283 |
| R-440 | La misura non modifica mai i file né i loro tag | I | Test: byte e mtime del file invariati | 281 |

### Accessibilità
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-441 | Cursore del ritmo usabile con lettura vocale (passi di 5 BPM, valore letto) e tastiera; il numero di brani è annunciato quando cambia; tasti con stato scelto; tutto leggibile al 200 % | I | Test widget su semantica, frecce e scala 2.0 a 360 dp | 282 |

### Rimandati
| ID | Requisito | Priorità | Criterio di accettazione | Fase |
|---|---|---|---|---|
| R-442 | Misura dei file Opus e WebM | R | Quando symphonia li decodifica (D-311) | dopo v1 |
| R-443 | Riconoscere la voce dall'audio | R | Quando esiste un modello con licenza libera e provato su musica | dopo v1 |
| R-444 | Ricevere le misure da un altro proprio dispositivo | R | Test: PC misurato → il telefono non rimisura | dopo v1 |

## Fuori perimetro
- Filtri diversi per ogni genere della stessa fascia.
- Scrivere BPM, voce o lingua nei tag dei file.
- Regolare a mano i livelli di intensità o le soglie Lento e Veloce.
- Lingua dei testi giapponesi e coreani scritti in lettere latine: riconosciuta male, si corregge a mano.
- Ordinare o cercare la libreria per intensità, voce o lingua fuori dalle playlist intelligenti.

## Prova tecnica (2026-12-29)
Prototipo in Rust fuori dal repo, sui file del PC (2423 brani, quasi tutti m4a) e sul Redmi. rustc 1.100, symphonia 0.6.1, stratum-dsp 2.2.0, whatlang 0.18.0, lingua 1.8.0.
- **Durata sul Redmi** (programma arm64, 10 m4a, 120 s centrali, `measure-arm64 measure 120 …`): per brano 0,24 s decodifica, 0,32 s ritmo, 0,17 s intensità; circa 30 minuti per 2400 brani su un core veloce, 3,5 volte tanto su un core lento. Con stratum-dsp 1,2–2,7 s in più per brano.
- **120 s o intero**: il ritmo coincide entro il 4 % in 58 brani su 60, l'intensità cambia livello in 4 su 60; analizzare il file intero con stratum-dsp arriva a 0,97 GB di memoria sul telefono.
- **Ritmo, confronto con Deezer** (97 brani; Deezer sbaglia a sua volta fra metà e doppio): calcolo proprio con preferenza centrata su 125 BPM, fascia giusta (<90, 90–120, >120) 84 %, entro il 4 % 75 su 97; stratum-dsp 72 % e 64 su 97. Sulla metà non usata per la taratura: 78 % contro 67 %. Pochi brani lenti nel campione (5): i lenti restano il punto debole.
- **Peso del battito doppio** (2026-12-30, fase 281; `traits.rs` compilato in release con peso variabile, 74 brani del PC con BPM di Deezer): peso 0 → fascia giusta 63 su 74, entro il 4 % 57; 0,25 → 61 e 56; 0,5 → 60 e 55; 1 → 62 e 57. Si usa 0.
- **Intensità**: `100 × (0,6 × clamp((centroide − 780)/2740) + 0,4 × clamp((flusso − 0,17)/0,14))`. Separa bene classica, folk e ambient da metal, hard rock e punk (AUC 0,885 su 56 brani, ottimistica), meno le vie di mezzo (AUC 0,69). Il volume è escluso: i dischi dopo il 2005 sono 1,1–3 dB più forti a parità di genere.
- **Lingua**: whatlang 107 testi giusti su 108. Seconda lingua: finestre di 4 righe e, a parte, di 8, che contano con confidenza ≥ 0,5; c'è se le finestre di una sola altra lingua coprono ≥ 30 % dei caratteri: 0 falsi su 108, 41 su 42 testi misti di prova trovati. lingua darebbe un risultato simile con circa 45 MB in più per processore.
- **Peso** su arm64: whatlang +0,25 MB.
