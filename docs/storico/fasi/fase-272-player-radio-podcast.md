# Fase 272 — Player di radio ed episodi

## Obiettivo
Quando suona una radio o un episodio il player mostra ciò che serve a quel contenuto, non i pezzi della musica. Chiesta dall'utente il 27/12/2026, che ha scelto sui mockup: **radio variante B** (stazione sopra con il suo cuore, riquadro «In onda ora» con «+» e cerca) ed **episodio variante A** (come le canzoni, capitolo in corso, salti di 15 e 30 secondi). Si fa **prima della 271** (chiusura). Resta fuori: il player delle canzoni (rifatto in 270), Android Auto e i widget, che non cambiano.

## Riferimenti
Mockup: `../mockups/libreria-e-ricerca/player-radio-podcast.html` (solo radio B ed episodio A, con le tavole «extra»: chiaro, 200 %, 360×640, mini player, computer). Segni, anello e tacche: task 270.11-270.16. Prima: `lib/ui/screens/now_playing/`, `lib/services/radio/icy_title.dart`, `lib/services/podcast/rss_parser.dart`, `podcast_service.dart`. Aree: `../../architettura/ui-e-design.md`, `../../architettura/online-e-download.md`.
Scelte dell'utente: «+» sul brano in onda salva il primo risultato con «Annulla», e mostra i risultati da scegliere solo se il titolo è dubbio; «Appena passati» resta 7 giorni, solo su questo dispositivo.
Regole: file ≤ 600 righe, `build` ≤ 150; testi nelle 6 lingue; errori con `AppLog`; bersagli ≥ 48 dp, testo al 200 %; niente in più in background (D-1108); nessun pacchetto nuovo; nessuna ricerca online senza un tocco.

## Task
- [x] 272.1 I dati degli episodi: capitoli, link, orari
  - Capitoli da `psc:chapters` (nel feed, nessuna richiesta in più) e da `podcast:chapters` (indirizzo JSON: una richiesta alla prima apertura dell'episodio, poi copia su disco; limiti su dimensione, numero e tempo; solo http/https). La descrizione tiene i link (oggi il lettore li scarta), sempre come testo e mai come HTML eseguito; gli orari nel testo diventano toccabili. Un feed ostile o rotto non ferma l'aggiornamento.
  - Fatto quando: test su feed veri ridotti, su capitoli disordinati, doppi, oltre la durata, senza titolo; un episodio già salvato prende i capitoli al primo aggiornamento.
- [x] 272.2 Il player dell'episodio (variante A)
  - Salti 15 s indietro e 30 s avanti attorno a pausa (precedente e successivo restano; via casuale e ripeti), velocità in evidenza, titolo su tre righe, capitolo in corso e tacche sulla barra solo se ci sono i capitoli. Pannelli «Episodio», «Capitoli», «Altri episodi», «Coda» al posto di Testo, Curiosità e Crediti; via Karaoke. Menu: ricomincia, segna come ascoltato, scarica, playlist, vai al podcast, pagina web, condividi, dettagli con i dati dell'episodio.
  - I due salti anche dalla tastiera e, dove il sistema li prevede per i podcast, dalla notifica.
  - Fatto quando: con e senza capitoli, con e senza descrizione, in streaming e scaricato, il confronto con il mockup è senza differenze; passare da un brano a un episodio e ritorno cambia pannelli e pulsanti senza stati vecchi.
- [x] 272.3 «Appena passati» della radio
  - Ogni titolo comunicato dalla radio in ascolto si salva con ora e stazione, 7 giorni, con un tetto di righe; pubblicità, nome della stazione e titoli ripetuti non entrano. Non si sincronizza e non entra nel backup. «Svuota» nel pannello. Se la cronologia degli ascolti è spenta non si salva nulla e il pannello lo dice.
  - Divisione artista e titolo in un solo punto (`icy_title.dart`), con i casi dubbi segnati come tali.
- [x] 272.4 Il player della radio (variante B)
  - Stazione con logo, qualità, sito e cuore; riquadro «In onda ora» con cerca e «+» (270.11); pannelli «Appena passati», «Le mie radio» (si cambia stazione senza uscire), «Radio simili» (una richiesta all'apertura del pannello, genere e paese, copia di 10 minuti), «Coda». Senza logo il nome intero sul disco, non una lettera; logo trasparente su fondo chiaro; anello pieno e fermo con «In diretta», che non sembri una rotella; stati «Mi collego…» e «Connessione persa» con «Riprova» veri, non decorativi. Nell'edizione lite niente «+» né cerca.
  - Fatto quando: ogni stato del mockup ha un test; il tempo di nuova prova scritto è quello vero.
- [x] 272.5 Mini player, computer e accessibilità
  - Mini player e finestra del computer coerenti con i due nuovi player (tavole «extra»); schermo 360×640, testo al 200 %, tema chiaro, tastiera e lettore dello schermo.
- [x] 272.6 Verifica sul telefono e documenti
  - Prova sul Redmi di radio con e senza titoli, episodio con e senza capitoli, rete spenta; foto accanto al mockup. Aggiornare `features.md`, guida e documenti d'area.

## Criteri di fine fase
Test mirati e `flutter analyze` verdi; confronto con il mockup da un agente indipendente senza differenze aperte; nessuna richiesta di rete in più ascoltando senza aprire i pannelli (test).

## Tocca a te
Niente.

## Note di deviazione

- 272.1: nessun passo di schema. Capitoli in linea, indirizzo del file e link stanno in `<appSupport>/podcast_info/` (`EpisodeInfoStore`), scritti a ogni lettura del feed: un episodio già salvato li ha dal primo aggiornamento. Con `psc:chapters` il file `podcast:chapters` non si chiede. Specifiche: https://podlove.org/simple-chapters/ , https://podcasting2.org/docs/podcast-namespace/tags/chapters , https://github.com/Podcastindex-org/podcast-namespace/blob/main/docs/examples/chapters/jsonChapters.md
- 272.2 (con la parte episodi di 272.5): il mini player mostra il podcast, non il capitolo (i capitoli si chiedono solo dal player aperto); la finestra di testo/info del computer mostra la descrizione senza i link scritti dal feed; il menu ⋮ tiene l'equalizzatore e, a episodio scaricato, «Elimina il file» al posto di «Scarica»; «Invia a un dispositivo» non c'è; sul telefono «Apri la pagina web» e i link copiano l'indirizzo (come «Sito della stazione»); gli orari nel testo sono parole toccabili, non pastiglie da 48 dp; Shift+← e Shift+→ per i due salti; con «Barre» acceso il file dell'episodio non si analizza (tacche spente).
- 272.3: «Appena passati» mostra tutte le stazioni (il nome solo per le altre) e la nota dice la durata vera (7 giorni, solo qui), non «si svuota quando chiudi l’app»; il «+» ricorda la spunta solo finché l’app è aperta.
- 272.4: dopo il terzo tentativo fallito il player si chiude con l’avviso, come prima; il «+» prende da solo il primo risultato solo da 0,70 in su (titolo e artista), altrimenti fa scegliere fra al massimo tre; il menu ⋮ tiene il gruppo «Coda» e la modalità in auto; il pannello Coda è quello di sempre, senza la frase su precedente e successivo; il pannello laterale della shell del computer per testo e info resta come prima.
- 272.5 (radio): il mini player non ha «Dispositivi» per la radio; con un brano in onda «+» prende il posto del cuore. L’intestazione dell’episodio dice «In riproduzione da» e il podcast; «Apri la pagina web» è «Pagina dell’episodio».
- 272 (revisione): si aprono, si copiano e diventano toccabili solo gli indirizzi http e https; un link `mailto:` nella descrizione resta testo.
- 272 (prove sul telefono): gli errori del lettore non arrivavano (vedi la trappola in `riproduzione-e-coda.md`); posizione ogni 200 ms anche per la radio; etichette dei pannelli su due righe, con il testo al massimo al 130 % come nel mockup; la scheda «Riprendi l’ultima coda» di un episodio non conta i «brani». «Il prossimo» e l’episodio segnato come ascoltato arrivando in fondo c’erano già.
- 272 (note rimaste da 270): l’intestazione della tabella mette «Durata» sopra i tempi (golden di «Tutti i brani» rifatti); «Annulla» del cuore nell’anteprima di un podcast funziona anche a pagina chiusa; un risultato salvato in streaming da un altro video ha la spunta vuota (la sua chiave entra nel segno, quindi il tocco lo rimuove); se la ricerca dei brani di una pagina da link fallisce, il «+» di testata non aspetta più e salva i brani trovati.
- 272 (ultima prova sul telefono): il posto salvato non viene più preso dall’evento di errore del lettore (trappola in `riproduzione-e-coda.md`); mini player, barra del computer e modalità auto dicono «Mi collego…»/«Connessione persa» come il player (a radio persa il tasto del mini e della barra è «Riprova»); la scheda «Riprendi l’ultima coda» di una radio non conta i «brani»; «Rimuovi dalla libreria» di un brano in streaming toglie anche il cuore, «Annulla» lo ridà. Un brano online non ha un posto salvato (F-1300): persa la rete per sempre, riparte dall’inizio.
- Prove sul Redmi (27/12, due giri): radio, episodi, pannelli, menu e testo a 1,45 come nel mockup. Rete tolta: la radio lo dice, riprova dopo 2, 5 e 15 secondi e torna da sola entro 5 secondi dal Wi-Fi, anche a schermo spento; in pausa resta in pausa. Radio, uso di un core: player aperto 23 % (era 26-28), chiuso 16-23 % (27), schermo spento 26 % (30-33). Corretti dopo l'ultima prova, con test ma non riprovati sul telefono: il punto di un episodio in streaming quando cade la rete, «In diretta» nel mini player di una radio scollegata, la scheda «Riprendi l'ultima coda» della radio, il cuore del mini player dopo una rimozione. Non provati: cuffie staccate e chiamata durante l'attesa della radio, TalkBack.
- Resta com'era: un errore su una sola uscita della Jam salta il brano; pausa e subito Play mentre una radio si collega la prima volta apre due connessioni.
