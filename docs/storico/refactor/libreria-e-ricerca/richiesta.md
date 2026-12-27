# Richiesta — libreria-e-ricerca

Comando da lanciare in una chat nuova, nella cartella del progetto:

```
/refactor ui flows features data copy: richiesta completa in docs/refactor/libreria-e-ricerca/richiesta.md, leggila prima di iniziare
```

Nome del refactor: `libreria-e-ricerca`. Richiesta dell'utente del 2026-12-20, riordinata. Le **decisioni prese** non si richiedono; le **domande aperte** si fanno all'utente, con i mockup davanti quando riguardano l'aspetto.

## Obiettivo
Ogni parte dell'app ha un compito solo: in **Cerca** si trova tutto ciò che non si ha ancora (musica, podcast, radio), in **Libreria** c'è solo ciò che l'utente ha salvato, in **Impostazioni** stanno gli strumenti. Tutte le schermate seguono lo stesso schema grafico.

## Ambito
Cerca, Libreria e tutte le schermate aperte dai suoi pulsanti, Podcast, Radio, Cronologia, Registro, Etichette (da togliere). Per la coerenza grafica (punto 7): tutta l'app, in sola analisi, e mockup solo per le schermate fuori schema.

## Già sistemato nel piano «giro-natale» (non rifare)
Fase 256, task 256.8, e mockup `docs/storico/refactor/giro-natale/mockup/impostazioni.html` (variante B):
- Impostazioni è la quarta scheda della barra in basso al posto di Memoria;
- Memoria e Registro si aprono da due schede delle Impostazioni;
- il Registro esce dalle testate di Home e Libreria.

Qui resta solo il nuovo aspetto del Registro (punto 6).

## Decisioni prese

### 1. Cerca: Musica, Podcast, Radio
1. In Cerca ci sono tre pulsanti: Musica, Podcast, Radio. Ognuno cambia ciò che si vede sotto e ha la sua barra di ricerca.
2. **Musica**: resta com'è, con le top 20 per genere; sopra si può aggiungere qualcos'altro (proporre idee). La schermata dei risultati di ricerca **non cambia**.
3. **Radio**: due file singole che scorrono di lato, «Vicino a me» e «Le più ascoltate», come album e artisti nei risultati della musica. Sotto, i pulsanti dei generi: ognuno apre una pagina con tutte le radio di quel genere.
4. **Podcast**: una griglia estendibile con le classifiche, non solo italiane ma di tutto il mondo. Sotto, una griglia con le categorie. Disposizione libera: proporre soluzioni diverse.

### 2. Podcast e Radio in Libreria: solo ciò che ho salvato
1. Podcast: i podcast a cui sono iscritto e gli episodi che mi piacciono.
2. Radio: solo le stazioni salvate.
3. Classifiche, categorie e scoperta si spostano in Cerca. Servono mockup nuovi per tutte e due.

### 3. Libreria: una sola griglia di pulsanti
1. Spariscono i filtri in alto «Tutto, Album, Playlist, Artisti» e l'elenco che si carica sotto i pulsanti.
2. Album, Playlist e Artisti diventano pulsanti come Preferiti, Generi, Cronologia e gli altri.
3. La griglia dei pulsanti è l'unico contenuto della Libreria; ogni pulsante apre la sua schermata.

### 4. Etichette: via del tutto
La funzione si toglie da ovunque: schermate, menu dei brani, azioni in blocco, filtri delle playlist intelligenti, testi, documenti.

### 5. Ricerca e ordinamento uguali ovunque
1. Barra di ricerca in Artisti seguiti, Cronologia e Preferiti.
2. «Ordina per» è uno solo, completo come quello di oggi nella pagina principale della Libreria, in tutte le schermate della Libreria: playlist, album, artisti, scaricati senza playlist e le altre.

### 6. Cronologia e Registro: da ridisegnare
1. Cronologia: oggi è un lungo elenco senza organizzazione. Va divisa per giorni, settimane e mesi e resa facile da percorrere.
2. Registro: nuovo aspetto.

### 7. Coerenza grafica
Analizzare tutte le schermate, elencare quelle che non seguono lo schema comune (testate, righe, griglie, pulsanti, spazi, stati vuoti) e rifarne i mockup.

## Cosa deve cedere
Questa richiesta sostituisce «Libreria: rimandata» (D-1097) e riprende F-1598..F-1601 di `docs/storico/refactor/giro-natale/analisi.md`: con «Tutto» tolto, F-1599 (ricordare l'ultima scheda) non serve più. La parte a di `docs/storico/refactor/giro-natale/mockup/libreria-memoria.html` è superata. Ogni altra decisione precedente che contrasta con le scelte qui sopra si segnala e si sostituisce in `decisioni.md`.

## Vincoli
- **Non contraddire i mockup approvati** in `docs/storico/refactor/giro-natale/mockup/`: `player-scelto.html`, `jam-condivisione.html` (richieste A), `sfondi.html`, `statistiche.html` (A), `impostazioni.html` (B), `libreria-memoria.html` (parti b e c). Sono il riferimento dello schema comune al punto 7; se una schermata approvata stona, si segnala all'utente e non si cambia da soli.
- Mockup con `design-taste-frontend`, 2-3 direzioni davvero diverse per: Cerca (tre sezioni), Libreria, Podcast e Radio salvati, Cronologia, Registro. Telefono e computer, scuro e chiaro, testo grande. File `.html` in `docs/storico/refactor/libreria-e-ricerca/mockup/`.
- Le fasi nuove partono da 259, **dopo** la 258: Memoria, Impostazioni, caselle di testo e immagini degli artisti saranno già cambiate. Se conviene anticiparne una, si propone all'utente.
- Nessun pacchetto nuovo senza via dell'utente; testi nelle 6 lingue; contrasto ≥ 4,5:1, bersagli ≥ 48 dp, testo al 200 %; in background nessun consumo in più (D-1108).

## Da verificare nella scansione (visto nel codice il 2026-12-20)
- **Cerca sul computer, versione senza YouTube**: la barra laterale nasconde Cerca (`lib/ui/shell/desktop_sidebar.dart`, `kEnableYoutube`). Se podcast e radio si scoprono solo lì, la voce deve comparire anche in quella versione.
- **Etichette e dati salvati**: tabelle `UserTags` e `TrackTags` (`lib/data/db/tables/library.dart`), sincronizzazione (`tables_sync.dart`), backup (`backup_db_reader.dart`, `backup_merge_tables.dart`), regola `RuleField.tag` delle playlist intelligenti, doppioni (`duplicate_repository.dart`). I backup vecchi e i dispositivi non aggiornati devono continuare a funzionare. Non confondere con i tag dei file audio né con l'«Etichetta» (casa discografica) dei crediti: quelli restano.
- **Classifiche dei podcast**: `apple_podcasts.dart` le chiede per un paese alla volta (`chart(country, genreId)`); una classifica mondiale unica lì non c'è.
- **Ordinamento**: oggi ci sono tipi diversi (`LibrarySort`, `AlbumSort`, `PlaylistSort`, `SortOption`, `SmartSort`) e un foglio comune (`lib/ui/widgets/sort_sheet.dart`).
- **Radio da Home**: `home_blocks.dart` apre `RadioScreen`; con la divisione Cerca/Libreria va deciso dove porta.
- **Ricerca nelle Impostazioni** (fase 257): «ordinamento» apre la scheda Libreria; va portata dove starà «Ordina per».

## Domande aperte
1. «Tutto» sparisce e basta o diventa un pulsante? Consiglio: sparisce, perché «Tutti i brani» esiste già.
2. La lente della Libreria: resta e cerca in tutto ciò che è salvato, o si cerca solo dentro ogni schermata? Consiglio: resta.
3. Classifiche dei podcast «di tutto il mondo»: scelta del paese, una raccolta mista dai paesi principali, o tutte e due?
4. Quando si apre Cerca: sempre Musica, o l'ultima sezione usata?
5. Cosa aggiungere in Musica sopra le top 20? Arrivare con 2-3 idee realizzabili con i dati già disponibili.
6. Playlist intelligenti che usano un'etichetta: togliere solo quella regola, o trasformarle in playlist normali con i brani di oggi? Mostrare quante sono.
7. Etichette già assegnate: cancellarle dal database o lasciarle ferme e invisibili? La prima strada cambia lo schema dei dati.
8. «Radio» in Home: porta a Cerca › Radio o alle radio salvate?
9. Ordine dei pulsanti in Libreria, e dove sta «Nuova playlist».

## Risultato atteso
Analisi con i reperti, mockup approvati, decisioni registrate e fasi pronte per `/pilot`. Nessuna modifica al codice dell'app.
