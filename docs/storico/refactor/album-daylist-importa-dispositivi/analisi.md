# Analisi — album e artista, Daylist, importazione e pulizia, dispositivi e condivisione

Refactor `ui` aperto il 2026-12-28. Percorsi relativi a `lib/ui/screens/`. ID: F-NN problema · D-NN decisione · FE-NN funzione.
Formato: F-NN · area · titolo · dove · prova · danno · impatto/rischio/costo · proposta. «Stima» = non misurato.

## Problemi

### Accessibilità e prestazioni
- **F-1878** · Daylist · umori di un genere muti per TalkBack · `settings/daylist_settings.dart:338` · `Semantics(excludeSemantics: true)` attorno a `FilterChip`, senza `onTap` né `selected` · chi usa TalkBack non legge e non cambia gli umori · H/L/S · passare `button`, `selected`, `onTap`
- **F-1879** · artista · «Separa» non attivabile con TalkBack · `online/merged_profiles.dart:107` · `Semantics(button, excludeSemantics: true)` senza `onTap` · profili uniti non separabili da qui · H/L/S · aggiungere `onTap`
- **F-1880** · pulizia · «⋮» sui brani nascosti ripristina subito · `cleanup/hidden_tracks_screen.dart:111` · `onMore: () => _restore(…)` sotto «Altre azioni»; `onTap: () {}` · un tocco ripristina senza menu; la riga è un pulsante che non fa nulla · H/L/S · menu vero o icona occhio con la sua etichetta
- **F-1881** · pulizia/condivisione · finestre con campi che non scorrono · `cleanup/album_merge_dialog.dart:111`, `cleanup/move_to_album_dialog.dart:88`, `share/pairing_dialogs.dart:64,158` · `AlertDialog` + `Column` senza scorrimento · campi o PIN tagliati con tastiera aperta o testo 200 % (stima) · M/L/S · contenuto scorrevole
- **F-1882** · importa · doppio tocco su «Scarica N» chiude due pagine · `import/import_plan_screen.dart:117-127` · `onPressed` asincrono, pulsante sempre attivo · pagina sotto chiusa, lavoro avviato due volte · M/L/S · stato occupato e controllo `mounted`
- **F-1883** · tutte · avanzamento ed esiti non annunciati · `import/import_banner.dart`, `import_detail_screen.dart`, `import_manual_search_sheet.dart`, `share/receive_tab.dart:254-290`, `incoming_offer_tile.dart`, `online/artist_picker_sheet.dart` · nessun `liveRegion` · silenzio per chi non vede · M/L/M · `liveRegion` sulle frasi di stato, non a ogni passo
- **F-1884** · condivisione · connessione senza segno di attività · `share/receive_tab.dart:112-137,251` · `_busy` spegne solo i campi · sembra bloccata · M/L/S · indicatore nel pulsante
- **F-1885** · album · link all'artista piccolo nell'album online · `online/online_album_screen.dart:210` · circa 32 dp (calcolo), senza ruolo `link`; la pagina locale ha 48 dp e ruolo · tocchi sbagliati · M/L/S · stesso schema di `_AlbumSubtitle`
- **F-1886** · dispositivi · riga della Jam attiva senza spazio con testo grande · `devices/devices_sheet.dart:338-385` · avatar, nome e due pulsanti in una `Row` · nome schiacciato al 200 % o in tedesco (stima) · M/L/S · pulsanti sotto, in un `Wrap`
- **F-1887** · Daylist · ora della fascia in 56 dp fissi · `settings/daylist_settings.dart:101` · circa 70 dp al 200 % (stima) · l'ora va a capo · M/L/S · larghezza minima
- **F-1888** · Daylist · il caricamento sembra «vuota» · `daylist/daylist_screen.dart:79` · con dati ancora assenti mostra `daylistEmpty` · messaggio falso all'apertura · M/L/S · mostrare caricamento ed errore
- **F-1889** · importa · dettaglio ricostruito a ogni avanzamento · `import/import_detail_screen.dart:70-96` · la pagina osserva passi, completamento e download · scatti con centinaia di brani (stima) · M/M/M · fasi in un provider, righe che osservano il proprio stato
- **F-1890** · tutte · titoli di fogli e sezioni non sono intestazioni · `devices/devices_sheet.dart:180,219,230,287`, `jam/jam_remote_sheets.dart:101,210`, `jam/jam_outputs_sheet.dart:56,78`, `online/artist_picker_sheet.dart:199,308` · `Text` semplice · niente salto per titoli · M/L/S · `SectionHeader`
- **F-1891** · dispositivi · «Jam», «Invia», «Associa» non dicono a chi · `devices/peer_card.dart:101-109` · etichette uguali per ogni scheda · ambiguo con due dispositivi · M/L/S · etichetta con il nome
- **F-1892** · Jam · volume senza nome · `jam/jam_outputs_sheet.dart:135` · si sente solo «N%» · comando non riconoscibile · L/L/S · etichetta «Volume»
- **F-1893** · importa · la ricerca a mano può girare per sempre · `import/import_manual_search_sheet.dart:67` · si gestisce solo `YtException` · nessun messaggio e nessun `AppLog` · M/L/S · gestire e registrare ogni errore
- **F-1894** · condivisione · «11 di 10» · `share/receive_tab.dart:271` · `_doneCount + 1` anche durante il salvataggio · conteggio falso · L/L/S · fermarsi al totale o fase «salvo»
- **F-1895** · Daylist · tutte le righe costruite insieme · `daylist/daylist_screen.dart:160` · `ListView(children:)` con circa 50 brani · lavoro inutile all'apertura (stima) · L/L/S · lista pigra
- **F-1896** · Daylist/importa · dati tagliati con testo grande · `daylist/daylist_card.dart:83`, `import/import_plan_screen.dart` · `maxLines: 1` · sparisce il dato che serve a decidere · L/L/S · due righe
- **F-1897** · pulizia · unione album rifiltrata a ogni lettera · `cleanup/album_merge_dialog.dart:100-150` · tutti gli album a ogni tasto · lentezza con librerie grandi (stima) · L/L/S · lista pigra, filtro in memoria
- **F-1898** · pulizia · etichetta «esatto» nel colore sbagliato · `cleanup/duplicate_group_card.dart:86` · `accent` invece di `accentText` · può scendere sotto 4,5:1 · L/L/S · `accentText`
- **F-1899** · importa · anteprima ferma su «controllo» dopo un errore · `import/import_preview_dialog.dart:209` · guarda solo `hasData` · errore mai visto né registrato · L/L/S · gestire `hasError`

Verificati nel codice il 28/12: F-1878, F-1879, F-1880, F-1882, F-1888, F-1893.
Non controllato: TalkBack vero, fuoco da tastiera su desktop, temi personalizzati, testo sopra sfondi animati, misure di velocità.

### Album, artista e Daylist (aspetto)
Percorsi da `lib/ui/`. Prove: foto in `mockup/before/`.
- **F-1900** · artista · «Tutti» non mostra tutti i brani · `screens/online/artist_page_screen.dart:327-336` → `screens/library/artist_screen.dart:65-67` · apre una pagina con i soli 5 più ascoltati; dice «7 brani», ne mostra 5 · gli altri brani non si raggiungono dalla pagina dell'artista · H/L/M · elenco completo
- **F-1901** · Daylist · righe del telefono copiate a mano da `TrackRow` · `screens/daylist/daylist_screen.dart:331-480` · niente cuore, durata, segno di libreria né brano in corso, che il PC mostra · stessa lista con meno informazioni · H/M/M · `LiveTrackRow`/`OnlineSongTile` ovunque
- **F-1902** · album · la spunta galleggia sotto il numero · `widgets/track_row/leading.dart:50-64` · foto `phone_album_*` · numero e segno disallineati; in un album locale sono tutti ✓ · H/M/M · solo il numero; segno solo su ciò che non è in libreria
- **F-1903** · album · la tabella su PC ripete copertina, album e artista a ogni riga · `screens/library/album_detail_screen.dart:129-136`, `widgets/track_table.dart:137` · metà larghezza non dice nulla; l'album online ha un altro schema · H/M/M · modo album: numero, titolo, artista solo se diverso, durata
- **F-1904** · artista · testate locale e online diverse · `screens/online/artist_page_sections.dart:61-140`, `screens/library/artist_screen.dart` (`_YtmButtons`) · campanella contro «Segui», icone contro pulsanti con testo; motivo di D-430 superato da D-676 · due abitudini per la stessa pagina · H/M/M · una sola testata
- **F-1905** · artista · pulsanti larghi circa 500 px su PC · `artist_page_sections.dart:105-135` · `desktop_artist_online` · contro D-721 · M/L/S · azioni accanto alla foto
- **F-1906** · album · dati della testata diversi · `album_detail_screen.dart:100,339`, `online_album_screen.dart:200-215` · «56 minuti» e «44 min»; link all'artista bianco in locale · il link sembra testo · M/L/S · un formato e uno stile
- **F-1907** · album/artista · titolo scritto due volte online · `screens/online/online_page_frame.dart:54-57` · «The Wall» ×2 · 56 dp persi · M/L/S · titolo che compare scorrendo, come in locale
- **F-1908** · artista · nome dell'artista su ogni sua riga · `artist_page_screen.dart:341-351` · «Daft Punk» ×4 · si perde l'album · M/L/S · album come sottotitolo
- **F-1909** · artista · discografia su PC in righe da 48 dp larghe 1000 px · `artist_page_sections.dart` (`ReleaseList`) · la pagina locale usa una griglia (D-33) · dischi non riconoscibili dalla copertina · M/M/M · griglia di `AlbumCard`
- **F-1910** · Daylist · testata fatta a mano · `daylist_screen.dart:274-329` · copertina 112 invece di 128/200, altro carattere, altri pulsanti · sembra un'altra app · M/L/M · `CollectionHeader`
- **F-1911** · Daylist · etichette dei generi che sembrano pulsanti · `daylist_screen.dart:94-115` · non fanno nulla e ripetono il titolo · M/L/S · toglierle
- **F-1912** · artista · possibile codice «UC…» visibile nei profili uniti · `screens/online/merged_profiles.dart:87` · `ref0?.name ?? id` · viola la trappola documentata (solo dal codice) · M/L/S · «Profilo sconosciuto»
- **F-1913** · Daylist · pagina vuota senza motivo né azione · `daylist_screen.dart:79-84` · non usa `EmptyState` · M/L/S · `EmptyState` con «Impostazioni Daylist»
- **F-1914** · Daylist · manca la durata totale · `daylist_screen.dart:307-321` · L/L/S · aggiungerla
- **F-1915** · album · generi assenti su telefono e online · `widgets/collection_header.dart:405` · L/L/S · mostrarli
- **F-1916** · Daylist · «cambia alle 00…» tagliato già a testo normale · `screens/daylist/daylist_card.dart:82-84` · si perde l'unica ora utile · M/L/S · due righe (con F-1896)
- **F-1917** · album · titoli lunghi più alti della copertina · `widgets/collection_header.dart:437-443` · testata più alta di circa un terzo · L/M/S · ridurre in base alle righe

Da tenere: `CollectionHeader` con la fila di icone; nome in Unbounded, foto tonda per l'artista e quadrata per il disco; «+» sulla copertina online; tabella allineata su PC per artista e Daylist; riga «Si aggiorna alle…»; orari e interruttori nelle impostazioni della Daylist.

### Importazione, pulizia, dispositivi, condivisione e Jam (aspetto)
Percorsi da `lib/ui/screens/`.
- **F-1930** · importa · «Sincronizza da Spotify» si apre senza nulla di scelto e senza pulsante · `import/exportify_sync_screen.dart:35,294` · le playlist nuove partono non scelte e la barra manca finché non se ne sceglie una · non si capisce il passo dopo · H/L/S · «Seleziona tutte» e pulsante sempre visibile
- **F-1931** · dispositivi · un elenco solo diviso in tre · `devices/devices_sheet.dart:216-225,271`, `devices/continue_ui.dart:69-70` · «Pc di Anna» compare 3 volte, il tablet spento solo sotto «Continua» · stato illeggibile, azioni sparse · H/M/M · una scheda per dispositivo, con stato e azioni
- **F-1932** · sincronizza · i brani tolti non risaltano · `share/sync_preview_dialog.dart:121,183` · conta solo le raccolte eliminate: con «1 brano rimosso» il pulsante dice «Applica» · brani che escono da una playlist senza accorgersene · H/L/S · contare anche i brani, `cc.danger`, nome del dispositivo
- **F-1933** · sincronizza · lista e tre pulsanti in una finestra · stesso file · la regola di `ui-e-design.md` è: foglio per le scelte, finestra per conferme · azione principale debole · M/L/M · `showCcSheet` con pulsante fisso
- **F-1934** · importa · esporta e scarica hanno la stessa icona · `import/import_review_screen.dart:53-56` · non usa `CatalogAction.export` · tocco sbagliato · M/L/S · icona del catalogo
- **F-1935** · importa · «Cercato: …» centrato tra testi a sinistra · `import/import_review_screen.dart:81,93,99` · `Column` senza allineamento · il brano cercato non si lega ai candidati · M/L/S · una scheda per brano cercato
- **F-1936** · importa · dai brani non trovati non si vede come rimediare · `import/import_detail_screen.dart` (`_SongRow`) · la riga si tocca ma non ha freccia; «Rivedi» sta in un'altra pagina · M/L/S · pulsante «Sistema (N)»
- **F-1937** · importa · «Rivedi» apre due schermate diverse · `import/import_banner.dart:54-72` · L/L/S · due verbi distinti
- **F-1938** · importa · dati interni in ogni riga · `import/import_plan_screen.dart:174`, `import_review_screen.dart` · «Negramaro - Topic, 3:00 (+0 s), 95%» · il rumore nasconde la riga dubbia · M/L/S · mostrare scarto e punteggio solo se non tornano
- **F-1939** · importa · filtri alti, «Da sistemare (1)» su 3 righe · `import_detail_screen.dart` (`_FilterBlocks`) · circa il doppio dei 40 dp di D-1141 · M/L/S · solo testo, compatti
- **F-1940** · importa · «1 non trovati», «1 file saltati»; avanzamento detto due volte · ARB `csvImportBanner`, `csvImportDone`, `exportifySyncSkipped` · l'avviso copre le righe · M/L/S · plurali veri, niente avviso in quella pagina
- **F-1941** · importa · «Senza cambiamenti» ripetuto, con una casella inutile · `exportify_sync_screen.dart:231,279` · L/L/S · solo il titolo
- **F-1942** · condivisione · la pagina a mano mescola tre compiti · `share/share_screen.dart`, `share/receive_tab.dart` · modulo, interruttore «Ricevi», «Fatti collegare», due pulsanti pieni uguali · non si sa quale metà serve · H/M/M · due blocchi: «Prendi da un altro», «Fatti prendere»
- **F-1943** · condivisione · titolo che riempie la barra, «IP:porta» · ARB `shareTitle`, `shareAddress`, `devicesMore` · pesante e tecnico · M/L/S · titolo corto, «Indirizzo»
- **F-1944** · dispositivi · sotto il nome c'è solo l'indirizzo IP · `devices/peer_card.dart:79` · non dice nulla sullo stato · M/L/S · stato; IP solo per distinguere gli omonimi (l'ultimo contatto non è salvato: D-910)
- **F-1945** · dispositivi · gerarchia piatta e due ingressi per la Jam · `devices/devices_sheet.dart:180,219,230,287` · titoli più deboli delle righe, «Altro» tagliato · M/L/M · `SectionHeader`, dispositivi per primi, un solo blocco Jam
- **F-1946** · dispositivi · non si sa se due dispositivi sono allineati · `devices/devices_sheet.dart` · l'ultima sincronizzazione non risulta salvata (da confermare) · M/M/M · riga sulla scheda, se si sceglie di salvarla
- **F-1947** · pulizia · titolo delle copie tagliato · `cleanup/tag_backups_screen.dart:88` · L/L/S · titolo più corto
- **F-1948** · PC · pagine da telefono allargate · `share_screen`, `import_review`, `exportify_sync` · icona a circa 550 px dal suo titolo, casella lontana dal nome · M/L/M · larghezza 600 o due colonne
- **F-1949** · pulizia · spiegazione centrata sopra righe a sinistra su PC · `cleanup/hidden_tracks_screen.dart:92` · L/L/S · allineare
- **F-1950** · controllo libreria · «Non trovati» rosso anche con 0 · `library/library_check/check_tile.dart:30,58` · falso allarme · L/L/S · rosso solo sopra 0
- **F-1951** · Jam · comandi tecnici senza spiegazione · `jam/jam_outputs_sheet.dart:105-128` · «Latenza di questa uscita: 0 ms» · L/L/S · «Ritardo audio» con una riga d'aiuto

Da tenere: pagina «Importa» e foglio «Esporta»; controllo libreria a due colonne su PC; Jam come player con «Non suona da qui»; invito con QR; righe di stato dell'importazione (icona e parola).
Verificati nel codice il 28/12: F-1900, F-1930, F-1932, F-1935, F-1938, F-1944.

## Scelte
Risposte dell'utente del 2026-12-28.
- **Diagnosi**: confermata. **Aree**: tutte e quattro.
- **Quanto a fondo**: ridisegno per parti, con colori, caratteri e componenti che l'app ha già.
- **Non si tocca**: dati salvati e backup; collegamento fra dispositivi (protocollo); player della Jam; pagina «Importa una playlist» e foglio «Esporta».
- **Scartato**: F-1946 (servirebbe salvare l'ultima sincronizzazione).
- **Comportamento** (in `docs/decisioni.md`): «Tutti» apre l'elenco dei brani dell'artista (F-1900); «Segui» scritto ovunque (F-1904); «Ripristina» sulla riga con «Annulla» (F-1880); Spotify: nuove non scelte e pulsante fisso (F-1930); una scheda per dispositivo (F-1931, F-1944, F-1945); rimozioni in rosso e nel pulsante (F-1932); ogni brano con la sua copertina piccola in tutti gli elenchi, spunta e «+» in basso a destra sulla copertina, mai nella riga (F-1902, corretto dall'utente dopo i mockup). Di F-1903 resta: su PC niente colonne album e artista ripetute; la copertina sulle righe resta.
- **Affrontati**: tutti gli altri F-1878..F-1951, tranne F-1946.

## Direzione
**A, le copertine guidano** per album, artista e Daylist; **C, l'azione guida** per importazione, pulizia, dispositivi e Jam. Colori, caratteri e misure sono quelli di `lib/ui/theme/tokens.dart`. Mockup in `mockup/`.

**Varianti approvate il 2026-12-28**
| Schermata | Mockup | Variante |
|---|---|---|
| Album (locale e online), artista, «Tutti i brani» | `ascolto.html` | copertina grande; righe A (numero e copertina da 40) negli album; su PC copertina di fianco e, per artista e Daylist, le colonne di oggi |
| Playlist, Preferiti, smart, podcast | `ascolto.html` («Playlist») | stessa testata (`CollectionHeader` è comune) |
| Daylist, pagina vuota, scheda in Home, impostazioni | `ascolto.html` | V1, senza striscia |
| Dispositivi | `lavori.html` | V1, tutte le azioni in vista |
| Da sistemare | `lavori.html` | V1, elenco di schede |
| Sincronizza, Collega a mano, Importazione, Abbinamenti, Spotify, Pulizia, fogli della Jam | `lavori.html` | unica |

Da tenere a mente: la riga della Jam attiva in Dispositivi (F-1886) non è disegnata; tema chiaro e contrasto non sono stati verificati sui mockup.

## Rete
Test di oggi che restano verdi: tutte le suite di queste schermate, salvo i casi elencati in «Da aggiornare». I test «prima» si scrivono e passano sul codice di oggi, come primo task di ogni fase.

| Area | Prima di toccare il codice | Da aggiornare | Nuovi |
|---|---|---|---|
| Raccolte | `collection_pages`: toccare un brano in Preferiti e smart parte da quell'indice; `artist_screen`: un brano di «Più ascoltati» parte da lui; `artist_page`: le righe di libreria suonano e hanno «⋮» | `collection_pages` (copertina a sinistra, 150 %), `collection_header` (misure), `artist_page` (foto a sinistra), `album_screen` (tabella) | «Tutti» elenca tutti i brani e suona da una riga; spunta e «+» sulla copertina in ogni elenco; «Separa» attivabile via semantica |
| Daylist | `daylist_ui`: il brano N parte da N su telefono e PC; la selezione agisce sulle righe scelte; «⋮» su un brano solo online tiene «Non mi piace» e «Playlist» | testi e tooltip di Riproduci e Casuale | caricamento diverso da vuota; la pagina vuota apre le impostazioni; umori attivabili via semantica |
| Importazione e pulizia | `import_review`: toccare un candidato scarica quello; «Riprova tutti» riprova i non trovati; `import_detail`: la riga con problema apre il rimedio | `hidden_tracks`, `import_review` («Cercato»), `import_detail` («Da sistemare (1)») | «Ripristina» e «Annulla»; dubbi in cima con ordine della playlist invariato; doppio tocco su «Scarica» parte una volta e chiude una pagina; pulsante Spotify visibile e spento a zero; errore qualunque nella ricerca a mano ferma la rotella |
| Dispositivi | `devices_sheet_actions` con due dispositivi: ogni azione arriva a quello giusto; la Jam attiva si apre, chiude, lascia; spenti e non associati offrono solo ciò che possono | `devices_sheet_actions`, `continue_ui`, `sync_preview_dialog` | un solo brano tolto conta nel pulsante ed è in rosso; chiudere non applica nulla |

**Immagini di confronto** (`test/goldens/screens_golden_test.dart`), 6 nuove: Daylist telefono e PC, artista online, Dispositivi, Da sistemare, Sincronizza. Si rigenerano solo quelle che cambiano per scelta. `test_shots/scope_shots_test.dart` serve al confronto prima/dopo: resta fuori da `test/`.

**Misure**
| Cosa | Oggi | Soglia | Comando | Dopo |
|---|---|---|---|---|
| Schermate di questo giro controllate per tocco, etichette e contrasto | 0 | 11, senza eccezioni | `flutter test test/ui/a11y_guidelines_test.dart` | 17, telefono e PC, scuro e chiaro, senza eccezioni |
| Testo al 200 % a 360 di larghezza | in parte | nessun taglio | `flutter test test/ui/text_scale_2x_test.dart test/ui/large_text_test.dart` | 17 su 17 senza sforamenti, con i caratteri veri; si accorciano solo titoli dei brani su due righe o una e la biografia chiusa |
| Guardie e analisi | verdi | verdi | `bash scripts/guardie.sh` · `flutter analyze` | verdi |
| Test toccati | — | solo quelli della tabella | `git diff --stat origin/master -- test` | 85 file in `test/` dall’apertura del refactor, di cui 17 immagini di confronto |

**«Comportamento invariato»**: stessi test verdi fuori dalla tabella; stessi dati salvati; stesso protocollo fra dispositivi; stesse azioni raggiungibili.

## Esito
Chiuso con le fasi 276-280. Fra parentesi la fase e le decisioni. Foto in `mockup/after/`.

- **F-1878** · umori dei generi con ruolo, stato scelto e tocco per TalkBack (277).
- **F-1879** · «Separa» attivabile con TalkBack (276).
- **F-1880** · pulsante «Ripristina» sulla riga con «Annulla»; la riga non ha più «⋮» (278, D-1487).
- **F-1881** · finestre con campi scorrevoli (278, 279).
- **F-1882** · stato occupato: il secondo tocco non fa nulla (278).
- **F-1883** · stati e avanzamento annunciati in artista, importazione e condivisione (276, 278, 279).
- **F-1884** · segno di attività nel pulsante mentre si collega (279).
- **F-1885** · link all’artista da 48 con ruolo di collegamento (276).
- **F-1886** · nella Jam attiva i pulsanti stanno sotto il nome (279).
- **F-1887** · colonna dell’ora larga quanto il testo; al testo grande l’ora va sopra il nome e il riassunto è intero (277, 280).
- **F-1888** · caricamento, errore e pagina vuota distinti (277).
- **F-1889** · ogni riga osserva solo il proprio stato (278).
- **F-1890** · titoli di fogli e sezioni come intestazioni (276, 279).
- **F-1891** · i pulsanti dicono il nome del dispositivo (279).
- **F-1892** · il cursore si chiama «Volume» (279).
- **F-1893** · ogni errore gestito e registrato (278).
- **F-1894** · conteggio fermo al totale (279).
- **F-1895** · lista pigra (277).
- **F-1896** · ora del cambio e dati di importazione su due righe; al testo grande anche lo stato di ogni brano in importazione (277, 278, 280).
- **F-1897** · lista pigra e filtro in memoria (278).
- **F-1898** · colore del testo d’accento (278).
- **F-1899** · l’errore dell’anteprima è mostrato e registrato (278).
- **F-1900** · «Tutti» apre tutti i brani dell’artista, ordinabili (276, D-1459).
- **F-1901** · righe comuni alle altre liste, con durata, cuore e segno (277, D-1482).
- **F-1902** · numero, poi copertina piccola con la spunta nell’angolo (276, D-1472).
- **F-1903** · su PC niente colonne artista e album nella pagina di un album (276, D-1473).
- **F-1904** · una testata sola con «Segui» / «Segui già» (276, D-1460, D-1478).
- **F-1905** · azioni accanto alla foto (276).
- **F-1906** · un formato dei dati e il link all’artista riconoscibile (276, D-1477).
- **F-1907** · titolo in alto solo scorrendo (276).
- **F-1908** · sotto il brano c’è l’album (276).
- **F-1909** · discografia a griglia (276, D-1474).
- **F-1910** · testata comune delle raccolte (277).
- **F-1911** · etichette dei generi tolte (277).
- **F-1912** · «Profilo sconosciuto», mai il codice (276).
- **F-1913** · pagina vuota con il motivo e «Impostazioni Daylist» (277).
- **F-1914** · durata totale in testata (277).
- **F-1915** · generi anche su telefono e online (276).
- **F-1916** · ora del cambio su una riga sua, mai tagliata (277).
- **F-1917** · il carattere si riduce con le righe del titolo (276).
- **F-1930** · «Seleziona tutte» e pulsante sempre visibile («Scegli le playlist» a zero) (278, D-1462, D-1471).
- **F-1931** · una scheda per dispositivo con stato e azioni (279, D-1463).
- **F-1932** · brani tolti in rosso, per nome, e contati nel pulsante (279, D-1464, D-1488).
- **F-1933** · foglio con pulsanti fissi (279).
- **F-1934** · icona di esportazione del catalogo (278).
- **F-1935** · una scheda per brano cercato (278).
- **F-1936** · «Sistema N» e freccia sulle righe da sistemare (278).
- **F-1937** · nomi distinti per le due pagine (278).
- **F-1938** · si scrive solo cosa non torna, senza percentuale (278, D-1484).
- **F-1939** · filtri compatti su una riga (278).
- **F-1940** · plurali veri nelle 6 lingue e niente avviso nella pagina in vista (278, D-1485).
- **F-1941** · «Senza cambiamenti» solo nel titolo, senza casella (278).
- **F-1942** · due blocchi, «Prendi da un altro dispositivo» e «Fatti prendere» (279).
- **F-1943** · titolo «Collega a mano» e campo «Indirizzo» (279).
- **F-1944** · sotto il nome c’è lo stato; l’indirizzo resta per i vicini non associati (279).
- **F-1945** · intestazioni, dispositivi per primi, un solo blocco Jam (279).
- **F-1946** · scartato: servirebbe salvare l’ultima sincronizzazione.
- **F-1947** · titolo «Copie dei file» (278).
- **F-1948** · su PC colonna stretta o due colonne (278, 279); in 280 allineato anche il pulsante degli Abbinamenti.
- **F-1949** · testo allineato alle righe (278).
- **F-1950** · rosso solo sopra zero (278).
- **F-1951** · «Ritardo audio» con una riga d’aiuto (279).

**Diverso dalle proposte o dai mockup**
- Dispositivi: su PC è una finestra centrata e non un pannello a destra; la scheda di un dispositivo spento ha il bordo continuo, non tratteggiato.
- I dispositivi vicini non associati tengono «Invia» e «Jam» (D-1489).
- Brani nascosti dice «brani», non «doppioni».
- Al 200 % un artista ospite dal nome lungo, in una riga d’album, può accorciare anche la durata che lo segue.

**Trovato provando l'app vera (280)**, due copie su Linux con dati finti:
- «Rifiuta» e «Conferma» di un'associazione potevano chiudere anche il foglio sotto, o l'app: corretto.
- Un brano con due copie uguali risultava sempre mancante nella sincronizzazione, e ogni richiesta aggiungeva altri file: corretto (D-1492).
- Importazione «prima cerca»: la pagina non diceva dei brani in attesa della scelta né portava ad Abbinamenti: corretto (D-1493).
- «Elimina anche i file» contava file che non eliminava; copie nascoste indistinguibili; «Nessun dispositivo trovato» sotto un dispositivo elencato: corretti.
- Resta aperto: le impronte mostrate dai due dispositivi durante l'associazione sono diverse (`docs/prossimi-lavori.md`).
