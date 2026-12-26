# Fase 262 — Pezzi comuni: titoli, righe, filtri, ricerca, larghezze, errori

## Obiettivo
Le misure uguali per tutta l'app stanno in pochi componenti, usati subito dalle schermate che esistono: titolo di pagina 24, copertina 48 negli elenchi, filtri rettangolari, ricerca sotto il titolo, 1136 per le griglie e 960 per gli elenchi. Un errore del database si vede come errore, non come «non c'è niente».

## Riferimenti
Chiude F-1780, F-1781, F-1783, F-1785, F-1786, F-1787, F-1788, F-1791, F-1793, F-1794, F-1795, F-1801. Prepara F-1782 (il campo comune; lo collegano 263-268) e F-1797 (268).
F-1784 (una riga comune per ciò che non è un brano) non si fa: con copertina e altezza comuni la differenza residua non si vede.
Piano: `../../refactor/libreria-e-ricerca/analisi.md` (§5 sui mockup, «Rete» n. 8).
Decisioni: «Misure comuni (libreria-e-ricerca)», «Mockup: Libreria (libreria-e-ricerca)», «Mockup approvati (giro-natale)».
Mockup: `../mockups/libreria-e-ricerca/libreria.html` (`#misure`) e `base.css` nella stessa cartella.
Codice: `lib/ui/theme/tokens.dart` (`CcDims`, `buildTextTheme`), `lib/ui/theme/app_theme.dart`, `lib/ui/theme/theme_background.dart` (`AppBackground`), in `lib/ui/widgets/`: `cc_app_bar.dart`, `page_frame.dart`, `section_header.dart`, `segmented_blocks.dart`, `cc_search_field.dart`, `shelf_scroller.dart`, `async_body.dart`, `error_state.dart`, `focus_ring_button.dart`. **Ricontrolla i numeri di riga e le schermate rifatte da 255-257.**
Area: `../../architettura/ui-e-design.md`.
Regole: file ≤ 600 righe, `build` ≤ 150; errori con `AppLog`; testi nelle 6 lingue; contrasto ≥ 4,5:1 per i testi e 3:1 per i bordi; bersagli ≥ 48 dp; testo al 200 %; nessun pacchetto nuovo. Immagini di riferimento: si rigenerano solo quelle delle schermate cambiate, guardandole una per una (D-20).

**Se un mockup approvato di giro-natale dà un'altra misura, vince lui e la schermata non si tocca.** Scontri trovati:

| Cosa | giro-natale | Qui | Schermate che restano come sono |
|---|---|---|---|
| Titolo di pagina | 22 (`impostazioni.html`), 26 (`libreria-memoria.html`), 18 (`sfondi.html`) | 24 | Impostazioni e sue pagine, Memoria, Temi e sfondi |
| Titolo di sezione | 15/700 (`statistiche.html`, `libreria-memoria.html`), 18/600 (`sfondi.html`) | 18/700 | Statistiche, Memoria, Temi e sfondi |
| Raggio di filtri e selettori | 12 (`statistiche.html`, `sfondi.html`) | 8 | Statistiche (Mese/Anno), Temi e sfondi |
| Anello del fuoco | 3 px bianco e 5 px accento | 2 dp accento (`FocusRing` di oggi) | dove giro-natale ha già messo il suo |
| Testi di riga | 16/14 (`impostazioni.html`) | 15/13 | Impostazioni |

## Task
- [x] 262.1 Misure, titolo di pagina e testata di scheda (F-1780, F-1781)
  - File: `tokens.dart`, `app_theme.dart`, `cc_app_bar.dart`, nuovo `lib/ui/widgets/tab_header.dart` (`TabHeader`), `lib/ui/screens/home/home_screen.dart`, `lib/ui/screens/search/search_screen.dart`, `lib/ui/screens/library/library_island.dart`, `lib/ui/screens/memory/memory_screen.dart`, `test/ui/cc_app_bar_test.dart`, nuovo `test/ui/tab_header_test.dart`.
  - Passi: 1) in `CcDims`: `pageTitle` 24, `rowCover` 48, `rowCoverRadius` 4, `chipRadius` 8, `shelfCard` 128, `listWidth` 960; 2) stile «titolo di pagina» 24 in uno stile proprio: `titleMedium` (18) **non si cambia**, lo usano dialoghi e sezioni; 3) `CcAppBar` usa 24, con un parametro facoltativo per le schermate della tabella; il titolo lungo va su due righe al 200 % invece di tagliarsi; 4) `TabHeader`: titolo 24, spazio sopra 12, altezza minima 48, azioni a destra, `Semantics(header: true)`; lo usano Home, Cerca e Libreria; la testata delle Impostazioni resta quella di 256.
  - Comando mirato: `flutter test test/ui/cc_app_bar_test.dart test/ui/tab_header_test.dart test/ui/home_screen_test.dart test/ui/search_screen_test.dart test/ui/library_screen_test.dart test/ui/memory_screen_test.dart`
  - Fatto quando: cambiando scheda il titolo non si sposta (stessa posizione nel test per Home, Cerca e Libreria).
- [x] 262.2 Copertina 48 e altezze che crescono col testo (F-1783, F-1785)
  - File: `lib/ui/screens/radio/radio_station_row.dart`, `lib/ui/screens/podcast/podcasts_screen.dart`, `podcast_detail_screen.dart`, `lib/ui/screens/releases/new_releases_screen.dart`, `lib/ui/screens/online/artist_page_sections.dart`, `artist_songs_screen.dart`, `lib/ui/screens/library/search_section_screen.dart`, `second_opinion_log_screen.dart`, `lib/ui/screens/playlists/playlists_screen.dart`, `lib/ui/screens/import/import_detail_screen.dart`, `lib/ui/widgets/playlist_sheet.dart`, `lib/ui/widgets/track_row.dart` (`trackRowExtentOf`), `test/ui/text_scale_2x_test.dart`.
  - Passi: 1) copertina 48 raggio 4 nelle righe di elenco oggi a 40, 44 o 56 (Memoria e Statistiche escluse, vedi tabella); 2) una funzione `rowExtentOf(context, base)` accanto a `trackRowExtentOf`, stessa formula, al posto delle altezze fisse 64, 72 e 84 e della striscia podcast da 176; 3) le schermate toccate entrano nella mappa di `text_scale_2x_test.dart`. L'intestazione dei giorni della Cronologia la rifà la 268.
  - Comando mirato: `flutter test test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart test/ui/radio_screen_test.dart test/ui/podcast_screens_test.dart test/ui/new_releases_screen_test.dart`
  - Fatto quando: nessun taglio né «overflow» al 200 % a 360 di larghezza; `grep -rnE "itemExtent: [0-9]" lib/ui` vuoto, o con un commento che dice perché.
- [x] 262.3 Filtri e selettori: un solo stile (F-1794, F-1795)
  - File: `app_theme.dart` (`chipTheme`, `segmentedButtonTheme`), `segmented_blocks.dart`, `lib/ui/screens/library/library_toolbar.dart`, `library_shortcuts.dart`, `lib/ui/widgets/library_filter_bar.dart`, `lib/ui/screens/activity/activity_log_screen.dart`, `test/ui/source_chips_test.dart`, `test/ui/theme_contrast_test.dart`.
  - Passi: 1) nel tema: rettangolo raggio 8, altezza 40 dentro un bersaglio di 48, fondo `surface2`, scelto = colore del testo come fondo e fondo della pagina come testo; così cambiano insieme tutti i filtri già fatti con i componenti di Flutter; 2) `SegmentedBlocks` passa da 16 a 8, le tessere delle scorciatoie a 12 come `CcTile`; 3) la scelta si capisce anche senza colore: spunta o peso 700, e stato «selezionato» per lo screen reader; 4) regola scritta in `ui-e-design.md`: filtri = rettangolo raggio 8 ovunque; 5) Statistiche e Temi tengono il raggio 12 con un parametro locale.
  - Comando mirato: `flutter test test/ui/source_chips_test.dart test/ui/theme_contrast_test.dart test/ui/tap_targets_test.dart test/ui/all_tracks_screen_test.dart test/ui/activity_log_screen_test.dart`
  - Fatto quando: `grep -rn "StadiumBorder" lib/ui` non trova filtri; contrasto verde in tutti i temi.
- [x] 262.4 Campo di ricerca e larghezze (F-1782, F-1793)
  - File: `cc_search_field.dart`, `page_frame.dart`, le 15 schermate con `maxWidth: 960` scritto a mano (`grep -rln "maxWidth: 960" lib`), `test/ui/cc_search_field_test.dart`, `test/ui/page_frame_test.dart`.
  - Passi: 1) `PageFrame` resta a 1136; nuovo costruttore `PageFrame.list` a 960, centrato, che sostituisce i 15 `ConstrainedBox`; i 760, 640 e 880 di Impostazioni, tema e spostamento restano; 2) un solo modo di mettere il campo: sotto il titolo, sempre visibile, margini 16, altezza minima 48, pulsante «cancella» e Esc, suggerimento «Cerca in <nome>»; nuovo widget `PageSearchBar` nello stesso file di `CcSearchField`; 3) lo adotta subito solo Tutti i brani, che ha già il campo lì; le altre schermate nelle loro fasi.
  - Comando mirato: `flutter test test/ui/cc_search_field_test.dart test/ui/page_frame_test.dart test/ui/all_tracks_screen_test.dart`
  - Fatto quando: `grep -rn "maxWidth: 960" lib` vuoto; a 1920 griglie 1136 ed elenchi 960, a 1000 tutta la larghezza.
- [x] 262.5 Sezioni, strisce orizzontali e fuoco da tastiera (F-1786, F-1787, F-1788)
  - File: `section_header.dart`, `shelf_scroller.dart`, nuovo `lib/ui/widgets/card_shelf.dart` (`CardShelf`), `lib/ui/widgets/album_card.dart`, `library_shortcuts.dart`, `lib/ui/screens/library/library_grid.dart`, `podcasts_screen.dart`, `radio_station_row.dart`, `activity_log_screen.dart`, `test/ui/section_header_test.dart`, `test/ui/shelf_scroller_test.dart`, `test/ui/focus_test.dart`.
  - Passi: 1) `SectionHeader`: `Semantics(header: true)` sul solo titolo e altezza minima 48 che cresce col testo; «Vedi tutti» resta un pulsante separato; 2) `CardShelf`: titolo con `SectionHeader`, schede da 128 costruite solo quando servono, dentro `ShelfScroller` (frecce e rotella sul computer), altezza calcolata dal testo; la usano 265-267; qui passa solo «I tuoi podcast»; 3) `ShelfScroller` anche attorno ai filtri di Podcast e Registro; 4) `FocusRing` attorno alle tessere e alle righe elencate; solo in navigazione da tastiera, come oggi.
  - Comando mirato: `flutter test test/ui/section_header_test.dart test/ui/shelf_scroller_test.dart test/ui/focus_test.dart test/ui/podcast_screens_test.dart test/ui/accessibility_characterization_test.dart`
  - Fatto quando: con Tab l'anello si vede su ogni tessera di Libreria, Podcast e Radio con contrasto ≥ 3:1; ogni sezione risulta intestazione.
- [x] 262.6 Errore al posto del vuoto (F-1791)
  - File: `lib/ui/screens/library/library_genres_screen.dart`, `lib/ui/screens/releases/followed_artists_screen.dart`, `new_releases_screen.dart`, `lib/ui/screens/cleanup/hidden_tracks_screen.dart`, `tag_backups_screen.dart`, `lib/ui/screens/memory/never_played_screen.dart`, `test/ui/list_error_as_empty_characterization_test.dart` (da ribaltare), `test/ui/async_body_test.dart`.
  - Passi: 1) le sei schermate usano `AsyncBody` con `onRetry` che invalida il provider: scheletro mentre carica, `LoadError` con «Riprova» in errore, vuoto solo con dati davvero vuoti; 2) l'errore finisce in `AppLog` una volta sola (lo fa già `LoadError`), non a ogni ricostruzione; 3) se i dati c'erano già e l'aggiornamento fallisce, i dati restano visibili. La 264 aggiunge a Generi e Seguiti ricerca e ordine, non lo stato d'errore.
  - Comando mirato: `flutter test test/ui/list_error_as_empty_characterization_test.dart test/ui/async_body_test.dart test/ui/new_releases_screen_test.dart test/ui/hidden_tracks_test.dart`
  - Fatto quando: per ognuna delle sei: errore, «Riprova» che riesce, vuoto vero; una sola riga nel registro tecnico.
- [x] 262.7 Immagini di riferimento con lo sfondo vero (F-1801)
  - File: `test/goldens/screens_golden_test.dart`, `test_shots/support/shot_harness.dart`, immagini in `test/goldens/`, `docs/architettura/ui-e-design.md`.
  - Passi: 1) il banco dipinge `AppBackground` sotto le schermate trasparenti, come l'app; **per primo, con un commit a parte**, così le immagini cambiate dallo sfondo non si confondono con quelle cambiate dai componenti; 2) poi si rigenerano, un file di test alla volta, solo le immagini delle schermate toccate da 262.1-262.5; ogni immagine si guarda prima di salvarla; 3) titolo leggibile su Cerca e Impostazioni in tema chiaro e scuro; 4) `ui-e-design.md`: tabella delle misure comuni e tabella degli scontri.
  - Comando mirato: `flutter test --update-goldens test/goldens/screens_golden_test.dart` (poi `test/goldens/desktop_widths_golden_test.dart` e `test/goldens/ui_fluida_golden_test.dart` solo se falliscono), quindi `flutter test test/goldens`
  - Fatto quando: elenco delle immagini cambiate nella PR, ognuna con il motivo; le schermate della tabella degli scontri cambiano solo per lo sfondo.

## Criteri di fine fase
- `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`.
- `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/ui/theme_contrast_test.dart test/ui/tap_targets_test.dart test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart`.
- `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`.
- `flutter test test/ui/flows` con gli stessi tocchi; `flutter test test/goldens`.
- CI verde; `python3 scripts/check_docs_links.py`.

## Tocca a te
Passa tra Home, Cerca e Libreria sul telefono: il titolo deve restare fermo. Guarda i filtri rettangolari in Tutti i brani e in Registro.

## Note di deviazione

- 262.7 passo 1: il banco dipinge il colore di fondo del guscio e `AppBackground` (che col tema di serie non aggiunge nulla); sono cambiate solo le immagini di Cerca e Impostazioni (17).
- 262.1: titolo di pagina `ccPageTitle` (Figtree 800, 24, come `base.css`); `compactTitle: true` per Impostazioni e sue pagine, Memoria e sue pagine, editor del tema. La barra cresce (fino a 76) solo se il titolo non sta su una riga. Un titolo di scheda di una sola parola si rimpicciolisce invece di spezzarsi. Nell'isola della Libreria lo spazio interno passa tutto sotto, per avere il titolo alla stessa altezza di Home e Cerca.
- 262.4: `PageFrame.list` non dipende dalla soglia degli 840; dove prima c'era `Center`, il contenuto più basso della pagina ora parte dall'alto. Le barre in basso passano `heightFactor: 1`. I `maxWidth: 960` scritti a mano erano 17 in 16 file.
- 262.6: `AsyncBody` tiene i dati a schermo se l’aggiornamento fallisce (vale per tutti i suoi usi) e registra quell’errore una volta. I provider delle sei schermate (con `pendingArtistsProvider` e `tagBackupStoreProvider`) usano `shortRetry` (3 tentativi): errore entro 2 s.
- 262.2: `rowExtentOf` sta in `app_theme.dart`, accanto a `trackRowExtentOf`; vale anche per la riga di riordino delle playlist, le righe dell'artista online (`trackRowExtentOf`) e la scelta brani (copertina 48). Anche la copertina di `AlbumRow` passa da 52 a 48.
- 262.3: la scelta senza colore è la spunta per i chip (tema) e il peso 700 per `SegmentedBlocks`; il conteggio dell'isola della Libreria parte dallo stesso bordo di titolo e schede (`SortBar.start`).
- 262.5: l'anello è anche sulle righe in elenco della Libreria; il `GestureDetector` del ventaglio della Home è fuori dalla semantica (con l'intestazione separata restava un bersaglio senza nome).
- 262.7: con lo sfondo vero e i componenti nuovi le immagini di riferimento sono aggiornate; i ritocchi dopo la revisione non ne hanno cambiata nessuna. I blocchi compatti sono alti 40 invece di 36.
- Prova sul Redmi (26/12, dopo le ultime correzioni solo golden e test): titoli alla stessa posizione in Home, Cerca e Libreria, copertine 48, filtri rettangolari con spunta, selezione che non sposta la lista, tema chiaro, testo fino a 1,84 (il telefono non permette 2,0). Corretti rispetto al mockup: fondo dei blocchi non scelti, riga «Ordina per» su due righe, foglio, vuoto sotto «I tuoi podcast». Le righe «Scopri» dei podcast tagliate a testo grande passano alla 266.
