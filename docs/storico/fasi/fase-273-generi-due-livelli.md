# Fase 273 — Generi in due livelli

## Obiettivo
Oggi il genere di un brano è il primo testo trovato (file, poi Apple, poi Deezer, poi MusicBrainz): centinaia di brani finiscono in «Pop» e nomi doppi («Hip-Hop/Rap», «Hip Hop») fanno generi da un brano solo. Dopo: pochi generi grandi con dentro gli stili, nomi uniti da una tabella nostra, stili più precisi da MusicBrainz e, con una chiave personale facoltativa, da Discogs. Vale solo nell'app: i file e il testo del genere già salvato non cambiano. Quello che l'utente scrive a mano vince sempre.

## Riferimenti
Bozze scelte (cambiate dall’utente il 27/12 sera): `../mockups/generi-libreria/index.html`: elenco A (griglia di tessere con segno, numero e stili principali), pagina del genere C (stili in righe con la barretta che dice quanto pesano nel genere), con gli stati disegnati nella stessa pagina. Segni: `lib/ui/widgets/genre_sign.dart` (fase 270). Aree: `../../architettura/libreria-e-dati.md`, `../../architettura/online.md`.
Regole: nessun pacchetto nuovo; un solo punto decide genere e stile (`core/genres`); nessuna richiesta in più mentre si guarda l'elenco; al massimo una richiesta al secondo verso MusicBrainz, limiti e riposi già in uso nell'app.

## Task
- [x] 273.1 Tabella dei generi e regola di scelta
  - File: nuovi `lib/core/genres/genre_table.dart`, `lib/core/genres/genre_pick.dart`; test.
  - Passi: generi grandi con id stabile (i 12 delle classifiche più quelli che servono: R&B e soul, Cantautori, Colonne sonore, Folk e country, Reggae, Latina, Metal…, massimo 18); stili con genere padre e alias in più lingue (scritti da noi, non copiati da elenchi senza licenza); confronto senza maiuscole, accenti, trattini, «&/and/e». `pickGenre` prende le etichette con fonte e peso e rende genere e stile: decide lo stile più votato che la tabella conosce; un'etichetta sconosciuta non crea generi («Altri»); parole che non sono generi (Italiano, anni, «Worldwide») si ignorano. L'artista fa da ripiego, non copre un'informazione del brano o dell'album.
  - Fatto quando: una prova con almeno 150 etichette vere (Apple in 5 lingue, Deezer, ID3, MusicBrainz, Discogs) dà il risultato atteso; ogni stile ha un padre; nessun alias doppio.
- [x] 273.2 Dati: schema 33
  - File: `lib/data/db/tables/library.dart`, `app_database.dart`, nuovo `lib/data/repositories/genre_pick_repository.dart`, istantanea dello schema e test di migrazione.
  - Passi: una riga per brano con genere, stile, fonte (file, online, a mano) e versione della tabella; le etichette online restano salvate per ricalcolare senza rete; rinomine e unioni dell'utente. Primo calcolo dalle etichette già presenti, a blocchi e fuori dal thread UI; ricalcolo quando cambia la tabella, il tag o la scelta. `tracks.genre` e `track_genres` non si toccano.
  - Fatto quando: catena delle migrazioni verde da ogni istantanea; 3.000 brani calcolati senza fermare lo scorrimento.
- [x] 273.3 Fonti più precise
  - File: `lib/services/online/catalog/musicbrainz_client.dart`, `discogs_client.dart`, `lib/services/online/enrich/`.
  - Passi: nuova parte dell'arricchimento «generi»: etichette MusicBrainz di brano, album e artista (l'artista una volta sola per tutti i suoi brani); con la chiave, stili Discogs dell'album. Tutto ripreso dopo una chiusura; 401, 429 e 503 fanno riposare la fonte, non segnano il brano come fatto. Rispetta Wi-Fi, risparmio e interruttori che già valgono per l'arricchimento.
  - Fatto quando: test con risposte vere salvate; un artista con 100 brani fa una sola richiesta d'artista; senza chiave nessuna richiesta a Discogs.
- [x] 273.4 Libreria › Generi e pagina del genere
  - File: `lib/ui/screens/library/library_genres_screen.dart`, `lib/ui/screens/search/genre_screen.dart`, `lib/data/repositories/library_queries.dart`, segni.
  - Passi: griglia di tessere con segno, numero e stili principali; pagina con gli stili in righe con barretta e numero, che filtrano i brani (le prime cinque, poi «Mostra tutti gli stili»); il blocco degli stili si chiude e si apre con una freccetta: chiuso è una riga sola che dice lo stile scelto e il suo numero («Trap, 188 brani», con la ✕ per tornare a tutti) e il filtro resta; aperto o chiuso si ricorda; uno stile con meno di 3 brani sta in «Altro»; «Senza genere» in fondo; riga «Sto cercando generi più precisi, N di M»; testo al 200 %, tema chiaro, computer come nelle bozze.
  - Fatto quando: confronto con le bozze senza differenze aperte; una sola interrogazione per l'elenco.
- [x] 273.5 Correggere, rinominare, unire
  - Passi: «Genere» nei tre puntini di un brano e di una selezione (genere, stile, «Torna alla scelta automatica»); rinomina e unione dai tre puntini del genere, valide anche per i brani che arrivano dopo, annullabili.
  - Fatto quando: una scelta a mano resta dopo scansione, arricchimento, cambio di tabella, backup e ripristino.
- [x] 273.6 Chiave Discogs
  - Passi: riga e pagina nelle Impostazioni come nelle bozze (assente, funziona, rifiutata), «Prova la chiave», «Rimuovi»; la chiave non entra in backup, sincronizzazione, registro e diagnostica; con la chiave tornano le curiosità degli album (oggi `masters/{id}` risponde 401 senza chiave), senza chiave quella richiesta non parte.
  - Fatto quando: test che la chiave non compare nel registro né nel backup.
- [x] 273.7 Chi usa il genere
  - Passi: playlist intelligenti (le regole salvate trovano almeno gli stessi brani di prima, più quelli del genere o stile nuovo), Daylist, Casuale+ e mix del genere, ricerca con una parola di genere, statistiche se presenti; backup e «Unisci» portano scelte a mano, rinomine e unioni; con la versione vecchia si sincronizza come prima.
  - Fatto quando: test di ogni consumatore con un brano «Pop» nel file e «Indie pop» trovato online.
- [x] 273.8 Verifica
  - Passi: revisione, prova ostile, telefono (elenco, pagina, correzione, unione, ricerca in corso, scorrimento), documenti, guida e `features.md`.

## Criteri di fine fase
Test mirati e `flutter analyze` verdi; nessun file dell'utente modificato; confronto con le bozze da un agente indipendente; migrazione provata da un database 1.11.0.

## Tocca a te
Facoltativo: creare la chiave gratuita su discogs.com e incollarla nell'app.

## Note di deviazione

- 273.1: «Pop» da solo (file o online) cede a un'informazione più precisa, anche dell'artista; un brano modificato a mano tiene il genere del file, tranne «Pop» da solo; un'etichetta sconosciuta va in «Altri», nessuna etichetta lascia il brano senza genere.
- 273.2: tre tabelle (`genre_picks`, `genre_labels`, `genre_rules`) in `tables/genres.dart`; i trigger (`genre_triggers.dart`) segnano da ricalcolare qualunque scrittura, senza agganci nei punti che scrivono; il calcolo sta sul filo dell'interfaccia a blocchi di 200 (il database è già in un isolate).
- 273.3: nessuna colonna nuova, lo stato è in `genre_labels` (righe con etichetta vuota); l'album si cerca su Discogs per nome (una o due richieste), non passando da MusicBrainz; l'artista di un brano senza id si cerca con una sola richiesta (i «tag» noti alla tabella).
- 273.6: la chiave sta nel file dei segreti locali (quello della Jam), non nelle preferenze, che il backup Android copia; la riga è in Online e download; `/oauth/identity` con token personale non verificato dalla documentazione ufficiale (403).
- 273.4: rispetto alle bozze, la pagina del genere tiene la ricerca dietro una lente nella barra e «Senza genere» non ha «Cerca di nuovo» (arriva con la ricerca); «Altro» comprende anche i brani senza stile; la lente della Libreria trova i generi calcolati e i loro stili, non più il testo grezzo.
- 273.5: rinomina e unione dello stile stanno nei tre puntini del genere, con lo stile scelto («Stile Trap»); corretto in `genre_pick_repository.dart` l'annullo di unione su un genere rinominato (il valore vuoto non veniva scritto).
- 273.7: le regole, la Daylist, i semi e la Jam aggiungono il genere calcolato al testo grezzo senza toglierlo; la ricerca cerca i nomi calcolati solo da inizio parola (una canzone K-pop si trova comunque con «pop» perché sta nel genere Pop); la sincronizzazione fra dispositivi non porta scelte a mano, rinomine e unioni (senza data, «torna automatica» non si potrebbe propagare); statistiche, esportazioni, playlist condivise ed equalizzatore non usano il genere calcolato.
- 273.7 (revisione): in una regola «non è» (`-genere:X`) resta l'esatto contrario di «è»: esclude anche i brani che hanno X solo come genere o stile calcolato (deciso con chi coordina).
- 273.8 (correzioni dalla prova ostile e dal telefono): le etichette seguono il brano con un trigger su `album_key` (stesso album e artista: passano alla nuova chiave; il brano torna da fare); quelle di Apple e Deezer si scrivono dopo le correzioni sicure; una richiesta fallita aspetta un'ora e al terzo fallimento di fila la fonte riposa; la chiave Discogs rifiutata non si salva; la scelta dei valori di una regola non elenca le grafie alternative di un genere già in lista.
- 273.8, limite noto: «Unisci» non distingue un genere scritto a mano prima della 273 da una modifica di solo titolo (il vecchio segno `user_edited` è lo stesso): resta il comportamento di prima.
- 273.8, telefono (Redmi, da 271 a 273, 3000 brani di prova): aggiornamento allo schema 33 riuscito (avvio 2,6 s, 3000 brani calcolati entro 7 s; brani, generi grezzi, cuori, playlist e copertine invariati; da 18 generi grezzi a 7 più 140 senza genere).
- 273.8, telefono: elenco, pagina del genere, stili aperti e chiusi, rinomina, unione, separazione, correzione a mano, playlist intelligente e ricerca a posto; fotogrammi: elenco 0 % oltre 25 ms, pagina Hip hop al massimo 5,5 % oltre 16,7 ms; tema chiaro e testo «Grande» a posto.
- 273.8, ricerca online sul telefono solo parziale: MusicBrainz ha dato stili (10 brani), ma spesso 503 o tempo scaduto; il giro dei generi parte solo dopo il completamento principale; la riga «Sto cercando generi più precisi» non si è mai vista.
- 273.8, non provati: precedenza ai brani nuovi, riga di avanzamento, chiave Discogs vera, «Genere» su più brani, rinomina di uno stile, pagina «Senza genere», TalkBack, carattere di sistema al 200 % (l'app è bloccata in verticale).
- Prova ostile (fuori dal telefono): cinque difetti corretti con un test ciascuno (generi persi scaricando un brano in streaming, dopo una correzione automatica o cambiando l’artista dell’album; «Ripristina dai tag del file»; un album problematico che fermava la ricerca). 600 operazioni casuali e 10.000 brani a posto. Queste correzioni non sono state riprovate sul telefono.
- Decisione: lo stile scelto non si ricorda uscendo dalla pagina (solo blocco aperto o chiuso, come chiesto).
- Dal telefono, corretti: la percentuale («8% della Libreria»), la chiave rifiutata che restava salvata, i doppioni grezzi nella scelta di una regola. Restano: «Rock; Ambient» finisce in Elettronica, Ambient; la pagina Generi non dice che MusicBrainz riposa.
- Documenti: guida `docs/guida/generi.md`, `features.md` (FE-340..343), aree, `handoff.md`, `prossimi-lavori.md`, note di rilascio `release-notes/1.12.0.md` (versione in `pubspec.yaml` non cambiata: la sceglie l'utente).
- Confronto con la bozza scelta, fatto da un agente indipendente: corrisponde. Differenze piccole tenute, perché seguono il resto dell'app: conteggio e «Ordina per» su due righe, «Predefinito» come ordine iniziale, simbolo su «Casuale», numero dei brani meno marcato nelle tessere, titoli lunghi tagliati con il testo al 200 %, titolo a sinistra sul computer.
