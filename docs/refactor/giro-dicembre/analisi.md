# Analisi — giro-dicembre
ID: F-NN reperto del refactor · D-NN decisione · FE-NN funzione (`docs/features.md`)

**Tipi**: ui, features. **Ambito**: Home (Riprendi, statistiche «Highlights»), Memoria (cartelle, cache, strumenti, formati), Artisti uniti, ricerca in Libreria, editor delle playlist intelligenti, Daylist, equalizzatore, ricerca online YouTube/YTM, playlist «Da Shazam».
**Origine**: richiesta dell'utente del 2026-12-15 (testo integrale nello stato del refactor). Scansioni grezze: scratchpad di sessione `scans/home.md`, `scans/memoria.md`, `scans/funzioni.md` (non versionate).
**Base**: schema DB v29; Flutter 3.50.2; nessuna misura di prestazioni richiesta (il tipo `ui` qui riguarda forma e accessibilità di schermate esistenti).

## Reperti
Formato: F-NN · area · titolo · dove · prova · danno · impatto/rischio/costo · proposta.

### Home
- F-1501 · Riprendi · titoli illeggibili · `lib/ui/screens/home/resume_rows.dart:361-380` (costanti :297) · `MarqueeText` labelSmall 12sp in colonna da 56dp; il `FittedBox` riduce l'anello da 328dp a ~0,93 su 360dp → ~11sp, ~7 caratteri visibili; con animazioni ridotte «…» · non si capisce cosa riprendere · H/L/S · titolo fuori dalla tessera: grande sotto l'elemento centrale, aggiornato a ogni rotazione. Il contrasto non c'entra (textMuted 8,5:1 scuro, 6,4:1 chiaro).
- F-1502 · Riprendi · tessere quadrate · `resume_rows.dart:230` (raggio rList 4 / rCard 12), :243 (anello del centro = `CircularProgressIndicator`) · richiesta: tessere rotonde con anello spezzato da un pallino staccato; variante con copertina quadrata che esce dal varco · M/L/M · `_RingPainter` di `lib/ui/widgets/show_msg.dart:131` (D-541, privato) estratto in un painter pubblico con varco fisso e pallino; l'anello deve continuare a mostrare l'avanzamento che oggi dà il cerchio da 3dp. Variante «esce dal varco»: clip + Stack, costo M.
- F-1503 · Riprendi · nessuna rotazione per posizione · `resume_rows.dart:221` (`_ringItem`, coordinate polari) · oggi fisso; trascinare solo col dito escluderebbe TalkBack e tastiera · H/M/M · ruota fatta a mano (GestureDetector + offset d'angolo, inerzia con `ccDuration`, nessun pacchetto: in `pubspec.yaml` non ce n'è uno adatto) + tocco su un elemento laterale per portarlo al centro, frecce da tastiera, azioni di scorrimento per il lettore di schermo; solo i trascinamenti orizzontali, così la Home scorre ancora in verticale.
- F-1504 · Riprendi · centro che gira come il player · `lib/ui/widgets/motion.dart:252-330` `SpinWhilePlaying` (usato solo da `now_playing_player.dart:246`) · ascolta l'`isPlayingProvider` globale e l'impostazione `spinCover` (spenta di serie, D-11/FE-069) · senza guardia girerebbero tutte le tessere · M/M/S · gira solo il centro quando è la coda in riproduzione; già gestiti animazioni ridotte, tab nascosto (TickerMode) e app in background. Da decidere: segue `spinCover` o gira sempre.
- F-1505 · Highlights · gerarchia piatta, blocchi uguali · `lib/ui/screens/home/home_bottom_rows.dart:44-62, 97-137`, `home_row.dart:16` · ogni blocco è `HomeBlock` + righe da 44dp; il totale del mese è bodyLarge con un'icona segnaposto (:121) mentre `StatsScreen` usa displaySmall; i brani più ascoltati non mostrano conteggio né posizione (:50-58); su desktop tre liste identiche (:84-92) · poco invitante · H/L/M · numero del mese grande con mini barre (`msPerBucket`), classifica con posizione e ascolti, impaginazione diversa per blocco; resta dentro le regole di `ui-e-design.md:136` (superfici piatte, niente gradienti né ombre).
- F-1506 · Statistiche · nessun modo di escludere un brano · `lib/data/db/tables/library.dart:44` (`ignored` = nascosto ovunque), :83 `hiddenByFolder` (D-882/D-926), `recordHistory` globale (FE-232) · solo tutto o niente · H/H/M · colonna nuova `tracks.exclude_from_stats` (schema v30, migrazione, merge del backup, sincronizzazione) oppure insieme di id nelle impostazioni; gli ascolti restano registrati, nessun dato perso. Filtro unico condiviso da: `stats_queries.dart:107, 144, 161-168, 341, 360, 377, 433, 439`, `library_queries.dart:94, 201, 298` (top su `play_count` denormalizzato), `memory_queries.dart:16`.
- F-1507 · Statistiche · aggiornamento mancato · `stats_queries.dart:127` `watchPeriod` ascolta solo `plays` · cambiare il flag su `tracks` non aggiornerebbe le statistiche · M/M/S · ascoltare anche `tracks`.

### Memoria
- F-1508 · Cartelle · «Apri» schiaccia la riga · `lib/ui/screens/memory/memory_screen.dart:232-262`, `memory_widgets.dart:9-130` (`WeightRow`) · icona + testo dopo la colonna dimensione da 76dp rubano larghezza a nome e percorso · M/L/S · solo icona in uno slot finale da 48dp con tooltip (`memoryOpenFolderLabel`), Semantics invariata, chiave ARB `memoryOpenFolder` tolta.
- F-1509 · Cache · «Svuota» troppo al centro · `lib/ui/screens/memory/memory_app_data.dart:62-76` (`_cacheRow`) · TextButton largo 64 + padding 12 → etichetta ~24dp dentro il margine, fuori asse con le dimensioni · M/L/S · stesso slot finale di F-1508 (una sola modifica a `WeightRow`), disattivato a 0 byte come oggi.
- F-1510 · Strumenti · «Duplicati» e «Brani non trovati» sono scorciatoie · `memory_screen.dart:455-480` → `LibraryCheckScreen.open(section: …)`; il Controllo libreria (FE-016, D-861) ha già entrambe · due voci per una schermata · M/L/S · una sola voce «Controllo libreria» (chiave `lcheckTitle` esistente). Altri ingressi alle stesse sezioni: `settings/cleanup_tiles.dart:21`, `settings_pages/library_page.dart:65`, `cleanup/hidden_tracks_screen.dart:82`, `library_island.dart:391`.
- F-1511 · Formati · toccare un formato non fa nulla · `memory_screen.dart:~207-213` (nessun onTap) · M/L/M · schermata nuova sul modello di `memory/never_played_screen.dart` (selezione, `LiveTrackRow`, `playFromList`) con query per `lower(format)` in `memory_queries.dart` (non il motore delle regole, che esclude gli ignorati e darebbe conteggi diversi dalla riga di Memoria).

### Artisti, ricerca, playlist intelligenti
- F-1512 · Artisti uniti · solo nomi, id grezzi · `lib/ui/screens/settings/merged_artists_screen.dart` (FE-099), tabelle `ArtistAliases`/`ArtistNotSame` (`artists.dart:110`) · i profili non visti appaiono come `UC…` · M/L/M · `watchNames` restituisce anche `thumbUrl` (da `FollowedArtists`/`ArtistLookups`), riga con avatar (ripiego sul monogramma di `ArtistAvatar`), numero di profili, data dell'unione, segno «seguito». Le immagini sono URL remoti in sola cache di memoria; l'immagine scelta a mano (D-566) è per artista di libreria, non per id `UC…`.
- F-1513 · Ricerca in Libreria · nessuna cronologia · `library_screen.dart:~345-376` (query vuota → niente; `onSubmitted` non collegato) · la cronologia esiste solo nella ricerca online (`recentSearches`, max 10, `search/search_screen.dart:92, 236-275`) · M/L/S-M · elenco «recenti» sotto il campo; salvataggio su Invio o tocco di un risultato, non a ogni tasto.
- F-1514 · Playlist intelligenti · l'editor mostra solo il numero · `smart/smart_playlist_editor.dart:219-262`, `liveRuleCountProvider` (`filter_counts_providers.dart:30`) · H/M/M · anteprima dei brani (stesso ordinamento e limite della playlist) in un file nuovo (l'editor è a 496/600 righe, D-873); con «Almeno una» e ≥ 2 filtri, chip del filtro soddisfatto per brano: una query con `CASE WHEN (<sql della scheda>)` per scheda via `toSql()` (`data/rules/rule_sql.dart:28`); non per la regola grezza «Avanzate».

### Daylist
- F-1515 · Daylist · sempre gli stessi brani (diagnosi) · `lib/services/daylist/daylist_builder.dart` `plan()` (~230-270), `_pickOwn` (~395) · l'ordine è «ascolti nella fascia oraria negli ultimi 90 giorni», il caso rompe solo i pari merito, e si prendono i primi: i ~35 brani propri sono sempre gli stessi; varia solo la quota online (25-30%) · H/L/M · estrazione pesata da un bacino più largo, penalità ai brani delle ultime K daylist.
- F-1516 · Daylist · semi della radio sempre i primi 5 · `daylist_builder.dart` (`take(_seedCount)`) · suggerimenti online poco vari · H/L/S · semi estratti a caso fra i primi 20.
- F-1517 · Daylist · si rinforza da sola · `daylist_providers.dart:107` (90 giorni), :265 · ascoltare la daylist alza i conteggi dei suoi stessi brani · M/L/M · peso attenuato (radice o log) + quota «riscoperta» di brani non ascoltati da N giorni.
- F-1518 · Daylist · nessuna memoria delle precedenti · `daylist_store.dart`, `daylist_providers.dart:206` · «nuova daylist» torna quasi uguale; la stessa resta per tutta la fascia (D-474) · M/L/M · salvare gli id delle ultime daylist.
- F-1519 · Daylist · non si salva come playlist · `daylist_screen.dart:39`; D-433 la elencava fra le alternative scartate · H/L/S · voce «Salva come playlist» nel menu ⋮: brani propri per id, suggeriti con `ensureStreamRow`, `createWithStreams` (`playlist_repository.dart:382`); le playlist reggono già i brani online (righe ombra, D-761), nessun cambio di schema. Cambia D-433.

### Audio e online
- F-1520 · Equalizzatore · pochi preset, nessuno per genere · `equalizer.dart:~25-36` (`_curves`, `presetGains`), `audio_prefs.dart:7`, `equalizer_screen.dart:30-112` · le curve di riferimento a 10 punti si interpolano su qualunque numero di bande · H/L/S · ~10 preset per genere (curve + valori dell'enum + ARB nelle 6 lingue). Da verificare come si salva il preset (nome o indice dell'enum) prima di aggiungere valori.
- F-1521 · Equalizzatore · solo Android · `just_audio_backend.dart:19-31, 236` (`AndroidEqualizer`, bande del dispositivo, di solito 5); desktop senza equalizzatore (`piattaforme.md:144`; mpv avrebbe il filtro `af` ma il wrapper non espone il Player, non verificato) · M/M/L · dichiarare il limite nella schermata oppure studio a parte.
- F-1522 · Ricerca online · niente playlist degli utenti YTM · `ytm_catalog.dart:48-118`, `smart_search.dart:288-330` (filtri e righe solo per artisti e album); le playlist si aprono solo da un link incollato (`online_results.dart:109-115`) · H/M/M · filtro playlist + parser (modello `ytm_album_parser`) + riga orizzontale «Playlist» (D-401); il tocco apre `OnlineCollectionRef.youtubeListing(url)` già esistente (elenco via yt-dlp, 500 brani in ~25 s). Solo flavor `full`. Il valore del filtro InnerTube va provato dal vivo. +1 richiesta per ricerca.
- F-1523 · Da Shazam · nessuna spiegazione · è una playlist normale creata alla prima condivisione (`shazam_providers.dart:16, 49-110`, `shazam_share.dart:27`, manifest :87-96), quindi mai vuota: la nota non può stare nello stato vuoto · L/L/S · nota nell'intestazione di `playlist_detail_screen.dart` quando l'uuid è quello di Shazam. Collegamento automatico: non esiste (nessuna API pubblica della libreria Shazam; D-515 del 2026-11-09 ha già scartato la playlist Spotify «My Shazam Tracks» e la lettura delle notifiche); unica via semi-automatica: sincronizzazione Shazam→Spotify, poi Exportify, poi l'import esistente (FE-079, FE-082). Fonti: support.apple.com/guide/shazam/deve025522b3/web, support.apple.com/en-gb/108933, community.spotify.com (sincronizzazione poco affidabile).

## Riepilogo per area
- **Home**: Riprendi va ridisegnato (forma, ruota, titoli) riusando anello e rotazione esistenti; il vincolo vero è l'accessibilità della ruota. Highlights: solo impaginazione. L'esclusione dalle statistiche è l'unico cambio di dati (schema v30).
- **Memoria e dintorni**: ritocchi piccoli (F-1508..1510) e due schermate/arricchimenti (F-1511, F-1512); cronologia e anteprima riusano pezzi esistenti.
- **Daylist**: la monotonia è un difetto dell'algoritmo (presa dei primi in classifica), non dei dati; salvare come playlist è facile.
- **Audio e online**: preset per genere facili; playlist YTM costo medio e da provare dal vivo; Shazam solo una nota.

## Scelte
Diagnosi confermata dall'utente (2026-12-15). Righe «giro-dicembre» in `docs/decisioni.md`.
- **Scelti, tutti**: F-1501..F-1523, perché ognuno risponde a una richiesta esplicita. F-1521 si chiude dicendo il limite nella schermata dell'equalizzatore (niente equalizzatore sul computer).
- **Cambi di comportamento approvati**: rotazione per posizione di Riprendi; esclusione dalle statistiche; nuova scelta dei brani della Daylist; «Salva come playlist» dalla Daylist (sostituisce D-433); elenco per formato; cronologia della ricerca in Libreria; anteprima delle playlist intelligenti; riga «Playlist» nella ricerca online; preset per genere; un solo ingresso «Controllo libreria» anche in Impostazioni.
- **Rinviati / scartati**: equalizzatore su desktop (si dice il limite); esclusione di artisti o album interi; esclusione che vale anche per la Daylist; numero di brani in libreria negli artisti uniti; collegamento automatico con Shazam (non esiste, D-515).
- **Da non toccare**: nessun pacchetto nuovo; dati salvati invariati tranne la colonna di esclusione (schema v30, con backup e sincronizzazione); playlist intelligenti esistenti identiche; `spinCover` spento di serie; stile piatto (`ui-e-design.md:136`); limiti D-873 (file ≤ 600 righe, `build` ≤ 150); testi nelle 6 lingue con il glossario.
- **Ambizione**: ritocchi ovunque, tranne due ridisegni (Riprendi e Highlights) e il nuovo algoritmo della Daylist.
## Obiettivo
Direzione: lo stile resta quello di `ui-e-design.md` (superfici piatte, anello come unico segno di stato, token di `cc_colors.dart`); niente nuova direzione estetica, solo le schermate che cambiano. Mockup approvati il 2026-12-15 (`docs/mockups/giro-dicembre/`), specifica visiva per `/pilot`:

| Schermata | Mockup | Variante | Reperti |
|---|---|---|---|
| Home › Riprendi | `riprendi.html` | A (copertina tonda; il centro gira con `spinCover`; titolo grande sotto; ‹ › e tasti freccia; desktop con elenco a destra) | F-1501..F-1504 |
| Home › Highlights, Statistiche, esclusi | `highlights.html` | A (classifica numerata) | F-1505..F-1507 |
| Memoria | `memoria.html` | «Svuota» testo a filo destro; cartelle solo icona; «Controllo libreria»; formati → elenco con ricerca | F-1508..F-1511 |
| Artisti uniti, ricerca Libreria, editor smart, Daylist ⋮, ricerca online, «Da Shazam», equalizzatore | `liste.html` | unica; preset in una riga che scorre | F-1512..F-1514, F-1519, F-1520..F-1523 |

Le scritte nuove dei mockup sono bozze: entrano negli ARB nelle 6 lingue col glossario («Già seguito» del glossario vince sul «Seguito» del mockup). Prodotto prima → dopo: nessuna funzione rimossa né unita, tranne le scorciatoie «Duplicati»/«Brani non trovati», che diventano «Controllo libreria» (nessun dato salvato coinvolto).
## Rete
Dal `test-strategist` del 2026-12-15. Regole anti-instabilità del progetto: cartelle temporanee nuove, `now` e `randomSeed` iniettati (`DaylistBuilder` li accetta già), niente timer veri.

**Test di caratterizzazione (fase 230, prima di toccare codice; fissano l'oggi)**
- Riprendi: `test/ui/resume_semantics_characterization_test.dart`: etichetta Semantics e destinazione del tocco per ogni tipo, ordine di `recentResumeItems`.
- Statistiche: `test/data/stats_snapshot_characterization_test.dart`: una fixture (~6 brani, 3 artisti, 2 album, 2 mesi) con l'uscita completa di ogni query (totali, top brani/artisti/album, barre, ora preferita, primo ascolto, `topArtistsSince`); oggi `watchPeriod` si riemette solo per `plays` (verrà ribaltato da F-1507).
- Daylist: `test/services/daylist/daylist_selection_characterization_test.dart`: ≥ 80 brani con conteggi di fascia graduati; oggi la parte propria è esattamente la top-N e i semi sono i primi 5 (verrà ribaltato da F-1515/F-1516). Invarianti che restano: 50 voci, quota suggerimenti, nessun doppione, generi evitati, minimo 15.
- Playlist intelligenti (D-397): `test/data/rules/rule_order_limit_characterization_test.dart`: stringa di regola del corpus → elenco di id (ordine e limite).
- Memoria: in `test/ui/memory_screen_test.dart` Semantics/tooltip di «Apri» e «Svuota», «Svuota» disattivato a 0 byte, voci sotto Strumenti.
- Artisti uniti: mappa e ordine dei gruppi restituiti oggi da `watchNames`.
- Cronologia online: salvare una ricerca in Libreria non tocca `recentSearches` e viceversa.
- Equalizzatore: il preset si salva per **nome** dell'enum (`settings_reader.dart:34`, chiave `eqPresetPrefix`); i 5 nomi attuali (`flat`, `bass`, `voice`, `treble`, `custom`) si rileggono, un nome sconosciuto ricade su `flat`. I nomi nuovi sono definitivi: rinominarli dopo farebbe perdere la scelta.
- Schema: `test/data/migration_v30_exclude_test.dart` da `test/fixtures/db/schema_v29.sql`: dopo la migrazione `exclude_from_stats` = 0 ovunque, il resto intatto, seconda esecuzione senza effetti.

**Test nuovi per reperto**: elencati nei task delle fasi 231-238 (uno o più per F-NN).

**Metriche e comandi** (dalla radice del repo)
| Metrica | Soglia | Comando |
|---|---|---|
| Analisi statica | 0 problemi | `flutter analyze` |
| Limiti D-873 | file ≤ 600 righe, `build` ≤ 150 | `flutter test test/architecture/ratchet_test.dart` |
| Testi | 0 chiavi inutilizzate, 0 testi fissi | `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` (dopo `flutter gen-l10n`) |
| Accessibilità | bersagli ≥ 48dp, tocchi etichettati, contrasto | `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart` |
| Daylist varia | sovrapposizione dei brani propri fra due daylist consecutive ≤ 30% (scelta utente; oggi ~100%); su 10 semi l'unione dei brani propri ≥ 2× una daylist; ≥ 2 insiemi di semi diversi su 10 | `flutter test test/services/daylist` |
| Playlist intelligenti | 0 differenze negli id del corpus prima/dopo | `flutter test test/data/rules` |
| Statistiche | senza esclusi, numeri identici alla fixture; con 1 escluso cambia solo ciò che lo riguarda | `flutter test test/data/stats_queries_test.dart test/data/stats_snapshot_characterization_test.dart` |
| Schema | `kSchemaVersion` = 30; catena e uguaglianza verdi | `flutter test test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_idempotent_test.dart test/data/migration_v30_exclude_test.dart` |

**«Comportamento invariato» qui** significa: tutto ciò che non è nell'elenco dei cambi approvati dà la stessa uscita per lo stesso ingresso. Quindi stessi id per le playlist intelligenti esistenti, stessi numeri delle statistiche senza brani esclusi, stessi elementi, ordine ed etichette di Riprendi, impostazioni salvate invariate (si aggiungono solo valori), dati v29 intatti dopo la migrazione, `spinCover` spento di serie, nessun pacchetto nuovo.
