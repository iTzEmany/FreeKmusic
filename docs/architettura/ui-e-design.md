# Interfaccia e design

## Scopo
Come è fatta la UI (`lib/ui/`): la shell con le schede e il dock, i token di design, i mattoni da riusare, gli avvisi, l'accessibilità, la localizzazione e i test che fanno rispettare tutto questo. Chi aggiunge una schermata parte da qui.

## Mappa del codice

### Shell e navigazione (`lib/ui/shell/`, `lib/providers/nav_providers.dart`)
| File | Simbolo | Ruolo |
|---|---|---|
| `app_shell.dart` | `AppShell`, `_WideShell` | Radice dopo l'onboarding. Quattro schede in un `IndexedStack`, ognuna in `TickerMode(enabled: i == index)` e con un proprio `Navigator`. Scorciatoie da tastiera (`ShellKeys`). |
| `bottom_bar.dart` | `ShellDock`, `DockLayers`, `_Tabs`, `_TabDot` | Dock del telefono: mini player, schede con etichetta e il pallino (il campo di Cerca sta nella pagina, fase 124). |
| `shell_nav.dart` | `ShellNav.open`, `openOnTop`, `popToRoot`, `openInLibrary`, `openInHome`, `showSearch` | Apre le pagine dentro il navigator della scheda, così dock e mini player restano. |
| `desktop_sidebar.dart`, `desktop_player_bar.dart`, `side_panel.dart` | `DesktopSidebar`, `SidePanelView` | Layout largo: colonna a sinistra, barra del player, pannello a destra (coda, testo, info). |
| `shell_keys.dart` | `ShellKeys` | Scorciatoie che reggono il cambio di focus e non rubano lo spazio ai campi di testo. |
| `lib/providers/nav_providers.dart` | `NavTab { home, search, library, settings }`, `navIndexProvider`, `tabNavigatorKeysProvider`, `SidePanel` | Stato della navigazione. |
| `lib/providers/ui_providers.dart` | `searchFocusProvider`, `searchControllerProvider` | Fuoco e testo dei campi di Cerca, uno per `SearchSection`; il tasto Cerca del dock chiede il fuoco, `_UnfocusOnPush` lo toglie quando da Cerca si apre una pagina. |

### Tema e token (`lib/ui/theme/`)
| File | Simbolo | Ruolo |
|---|---|---|
| `tokens.dart` | `CcColors` (`notte`, `oled`, `chiaro`), `context.cc`, `CcDims`, `CcMotion`, `CcTiming`, `ccDuration`, `ccStyle`, `buildTextTheme` | Unica fonte di colori, misure, durate e stili di testo. Nessun esadecimale fuori da qui. |
| `palette.dart` | `AppThemeId`, `CcAccent` (8 accenti), `contrastRatio`, `kSystemTheme`, `resolveThemeId` | Combinazioni tema × accento, con contrasto verificato. Il tema «Sistema» (`theme = 'system'`) si risolve in Chiaro o Notte viola secondo la luminosità di sistema, in tempo reale. |
| `custom_theme.dart` | `CustomTheme`, `CustomThemes`, `ThemeBackground`, `hasLowContrastText` | Temi dell'utente: i colori cambiati e quelli che li seguono. L'avviso di contrasto non cambia mai i colori. |
| `app_theme.dart` | `CcPageTransitionsBuilder`, `ccIconDensity` | `ThemeData`, transizioni di pagina, densità compatta su desktop. |
| `theme_background.dart`, `colored_background.dart`, `background_painters.dart`, `cover_tint.dart` | `AppBackground`, `ColoredBackground`, `CoversBackground`, `coverPaletteProvider` | Sfondo scelto, disegno e animazione, tinta e colori presi dalla copertina. |
| `lib/app.dart` | `AppTextScaler` | Scala del testo di sistema × scala dell'app. Ha `==` e `hashCode`. |

### Mattoni condivisi (`lib/ui/widgets/`)
| Mattone | File | Quando usarlo |
|---|---|---|
| `showMsg`, `showMsgOn`, `showQueued`, `CcSnackContent` | `show_msg.dart` | Ogni avviso. |
| `showCcSheet`, `showCcActionSheet`, `CcAction` | `cc_sheet.dart` | Ogni foglio e ogni menu. |
| `showConfirm`, `promptName` | `confirm.dart`, `prompt_name.dart` | Dialoghi di conferma e «scegli un nome». |
| `DownloadBar` | `download_bar.dart` | L'unica barra di avanzamento di un download (`entryKey` = `<source>:<id>`): avanzamento, poi «Scaricato» per qualche secondo (D-697), poi il pulsante `idle`. Nelle righe la percentuale sta nel segno. |
| `CcAppBar` | `cc_app_bar.dart` | Barra della pagina (l'unico `AppBar(`). |
| `AsyncBody<T>`, `RowsLoading`, `LoadError` | `async_body.dart`, `error_state.dart` | Caricamento, vuoto, errore, dati. |
| `Skeleton`, `EmptyState`, `ErrorState` | `skeleton.dart`, `empty_state.dart`, `error_state.dart` | Segnaposto e stati. `EmptyState` ha sempre icona (`icon`, 32 dp, `textMuted`), testo (`message`, `help`) e, se serve, un'azione (`actionLabel`/`onAction`, anche una seconda), tutto in alto a sinistra. |
| `CatalogAction` | `action_catalog.dart` | La tabella azione → icona → testo (vedi «Catalogo azioni»). |
| `CcTile`, `CcSearchField`, `GenreGrid` | `cc_tile.dart`, `cc_search_field.dart`, `genre_grid.dart` | Riquadri e campo di ricerca con attesa breve. `GenreGrid` è l'unica griglia dei generi: il segno di ogni genere (`genre_sign.dart`, disegni in `genre_sign_paths.dart`) si sceglie dal `tag`, in `accentSoft`; sopra il nome con tre colonne, di fianco con due (270.19). |
| `TrackRow`, `TrackArt`, `CoverImage`, `AlbumCard`, `SectionHeader` | file omonimi | Righe, copertine, schede, intestazioni. `SectionHeader` è alto almeno `CcDims.sectionHeaderHeight` (48 dp), cresce col testo ed è un’intestazione per lo screen reader: il pulsante «Tutti» (`actionLabel`) sta sempre nell'intestazione e non la fa crescere. |
| `MarqueeText` | `marquee_text.dart` | Solo titoli lunghi dei player, mai nelle liste. |
| `RingProgress`, `ProgressFrame`, `ActivityButton`, `SeekBar` | file omonimi | L'anello di avanzamento e i controlli del player. |
| `FocusRingButton`, `ActionButton`, `PressScale` | `focus_ring_button.dart`, `action_button.dart`, `motion.dart` | Pulsanti con anello di focus e feedback al tocco. |
| `EntranceScope`, `EnterOnce`, `RiseIn`, `TabFade` | `motion.dart` | Animazioni d'ingresso dalla scala dei token. |
| `growRoute` | `grow_route.dart` | Il player che cresce dal mini player. |
| `ShrinkingHeader`, `CollectionHeader`, `AlphaScroller`, `SelectionBar` | file omonimi | Intestazioni che scorrono, indice alfabetico, barra di selezione. |
| `ReleaseNotesView`, `ShareCard`, `shareCardMaker` | `release_notes_view.dart`, `share_card.dart`, `share_card_maker.dart` | Le novità di una versione (evidenza, novità, «Correzioni» chiuso, link a GitHub), condivise da `UpdatePage` («Aggiornamento disponibile», foglio a tutto schermo o dialogo a due colonne da `wideBreakpoint`) e `WhatsNewPage` («Aggiornata alla X», una volta dopo l'aggiornamento); la scheda di condivisione (D-712), sempre scura. |
| `createPlaylistFlow` | `create_flows.dart` | L'unico «crea playlist» (nuova, intelligente, CSV). |
| `TabHeader`, `PageSearchBar` | `tab_header.dart`, `cc_search_field.dart` | Testata di scheda con titolo e azioni; campo di ricerca sotto il titolo. |
| `LibraryMark`, `TrackMark` | `library_mark.dart`, `library_mark_actions.dart` | Il segno «+»/spunta di un brano (270.11): un solo widget, stato letto in blocco per la lista; durante lo scaricamento mostra la percentuale. Cuore = preferito. Niente pulsanti «Salva»/«Scarica» sulle righe: stanno nei tre puntini. Lo stato viene da `markSourcesProvider` (`providers/library_mark_providers.dart`); sulla copertina di una riga lo disegna `CoverBadgePainter` (un solo painter, nessun widget in più per riga, usato anche dal cuore delle radio), sulle copertine grandi sta in `HeaderBadge` (`cover_badge.dart`); nel mini player è di sola lettura. |
| `PageFrame`, `PageFrame.list` | `page_frame.dart` | Larghezza massima: griglie 1136, elenchi 960. |
| `KaraokeVideoView`, `karaokeVideoBuilderProvider`, `KaraokeVideoFullscreen` | `widgets/karaoke_video_view.dart`, `widgets/karaoke_video_surface.dart`, `screens/now_playing/karaoke_video_fullscreen.dart` | Riquadro 16:9 del brano karaoke al posto di copertina e anello (`_PlayerCover`) e schermo intero. |

La scrittura passa dagli Ops (`lib/providers/*_ops.dart`: `TrackOps`, `PlaylistOps`, `FolderOps`, `FollowOps`, `RadioOps`, `PodcastOps`, `RomanizationOps`, `BackupOps`, `CoverOps`); la selezione da `selectionProvider` e `SelectionKey` (`lib/providers/selection_providers.dart`).

### Localizzazione
| Percorso | Ruolo |
|---|---|
| `l10n.yaml` | `arb-dir: lib/l10n`, modello `app_it.arb`, `nullable-getter: false`. |
| `lib/l10n/app_{it,en,de,es,fr,pt}.arb` | Sei lingue. L'italiano è il modello. |
| `lib/l10n/app_localizations*.dart` | Generati da `flutter gen-l10n` e tracciati. La CI rifiuta un diff. |
| `lib/l10n/l10n_ext.dart` | `context.l10n`. |
| `scripts/arb_add.py` | Aggiunge stringhe a tutti gli ARB in un colpo. |

### Test che fanno rispettare le regole
| Test | Regola |
|---|---|
| `test/ui/architecture_test.dart` | `lib/ui` non usa `databaseProvider`, `*RepositoryProvider`, `*QueriesProvider` (D-24); niente `PopupMenuButton` né `showMenu(`: i menu sono fogli; `lib/services` non importa `lib/ui` (eccezioni scritte nel test: `app_icon.dart`, `restore_service.dart`). |
| `test/ui/no_stray_colors_test.dart` | Niente `Color(0x…)` né `Colors.<nome>` fuori da `lib/ui/theme/` (eccezioni: QR in `manual_share.dart` e `jam_remote_sheets.dart`, `color_picker.dart`, `karaoke_video_fullscreen.dart` con lo sfondo nero in ogni tema, `share_card.dart` e `share_card_maker.dart`: la scheda di condivisione è sempre scura, D-712). Il secondo test dice se un'eccezione non serve più. |
| `test/ui/no_separator_literals_test.dart` | Niente ` · `, `•`, `→`, `▾` nei letterali di `lib/` (fuori da `lib/l10n/` e dai parser di YouTube Music). |
| `test/ui/widgets_test.dart` | Niente `showModalBottomSheet` fuori da `cc_sheet.dart` e `car_playlists_sheet.dart`. |
| `test/l10n/arb_test.dart` | Stesse chiavi e segnaposto in tutte le lingue, niente stringhe vuote, niente separatori, plurali con «other». |
| `test/l10n/typography_test.dart` | Apostrofo `’` (mai `'`, salvo il quoting ICU accanto a `{}`) in tutte le lingue; spazio unificatore del francese. |
| `test/l10n/glossary_test.dart`, `error_shape_test.dart` | Glossario dei termini; i messaggi `*Failed`/`*Error` dicono la causa o cosa fare (le eccezioni sono elencate nel test, e il test dice se una non serve più). |
| `test/l10n/no_unused_keys_test.dart` | Ogni chiave ARB è usata in `lib/` (le eccezioni per riflessione sono elencate nel test). |
| `test/ui/no_hardcoded_strings_test.dart` | Niente `Text('…')`, `tooltip:`, `semanticsLabel:`, `hintText:` o `labelText:` con testo fisso in `lib/ui` e nei servizi che parlano all'utente (`lib/services/android`, `window`, `audio`, `platform`, `notifications`); marchi, unità e formati di input stanno in una mappa `percorso\|letterale → motivo` che può solo restringersi. |
| `StringsParityTest.kt` (`android/app/src/test`) | Le stringhe nativo (`strings.xml`) hanno le stesse chiavi nelle sei lingue. |
| `test/ui/a11y_guidelines_test.dart` | Linee guida di accessibilità di Flutter sulle schermate principali, con una mappa di eccezioni che può solo restringersi. |
| `test/ui/talkback_labels_test.dart`, `accessibility_characterization_test.dart`, `button_tap_sweep_test.dart` | Un nodo per controllo, ognuno col suo nome; ogni pulsante risponde al tocco. |
| `test/theme/contrast_test.dart`, `tokens_test.dart` | Contrasto delle combinazioni e valori dei token. |
| `test/goldens/` | Aspetto delle schermate (solo Linux). |
| `scripts/guardie.sh` | Lancia in pochi secondi arb, tipografia, glossario, errori, chiavi inutilizzate, testi fissi, separatori, architettura, colori, misure (e i golden se il ramo tocca `lib/ui`); è l'hook `pre-push`. |

## Pagina Modelli e dizionari (D-673)

`lib/ui/screens/settings/models_screen.dart`. In Impostazioni → Online e download → Altre opzioni (Dati dei brani online) c'è una sola voce, `ModelsTile`, con il riepilogo («3 installati, 120 MB») che apre `ModelsScreen`. La pagina legge solo `modelCatalogProvider` (D-24): tre sezioni (Traduzione, Dizionario, Karaoke; quelle senza voci non compaiono, quindi fuori da Android restano solo il dizionario), una casella per voce con nome, dimensione e stato, il totale occupato in cima. «Scarica selezionati» agisce sulle voci non installate e chiede conferma con la dimensione totale (su rete a consumo il testo lo dice, D-656, via `networkProbeProvider`); senza rete dice «Serve la connessione» e non parte; la coda è in `modelQueueProvider` (una voce alla volta, un errore per voce con uno snackbar, «Annulla» toglie le voci non partite: quella in corso non si ferma). «Elimina selezionati» e il cestino per voce chiedono conferma. Ogni riga è un `ListTile` con casella (esclusa dalla semantica, un solo stop per riga con stato «selezionato») e cestino come pulsante a sé per TalkBack; il sottotitolo di stato è una live region. Nella coda di «Scarica selezionati» solo la voce corrente dice «In scaricamento…», le altre «In coda»; l'errore del dizionario compare in riga. Un download in corso (anche del dizionario avviato dal testo del brano), una sonda di rete o una cancellazione tengono fermi pulsanti e cestini. La selezione si toglie solo se l'operazione riesce. Se la pagina si chiude la coda va avanti, e riaprendola le righe dicono ancora «In scaricamento…» / «In coda». Se il catalogo non si legge: messaggio con «Riprova» (e nel sottotitolo della voce nelle Impostazioni). Il download dal testo del brano non passa di qui. Test: `test/ui/models_screen_test.dart`.

## Come funziona

### Schede e dock
Cerca ha tre sezioni (`SearchSection`: Musica, Podcast, Radio) in un `IndexedStack`: ogni sezione ha il suo campo, il suo scorrimento e il suo fuoco; all'avvio è Musica, e nella lite (`kEnableYoutube` falso) Musica non c'è e si parte da Podcast; la scelta sta in `searchSectionProvider` (solo in memoria, uscendo dalla scheda torna Musica) e la rete di Podcast e Radio parte solo con la sezione a schermo. Senza YouTube (`searchHasMusicProvider` falso) restano Podcast e Radio. «I tuoi artisti più ascoltati» si rilegge a ogni visita della scheda, non a ogni ascolto.

Le schede sono quattro: Home, Cerca, Libreria, Impostazioni (`NavTab`). Memoria e Registro non hanno una scheda: si aprono dalle due schede dell’indice delle Impostazioni (il Registro anche dal foglio Attività). Ognuna ha il suo `Navigator`, quindi una pagina aperta dentro una scheda lascia visibili dock e mini player. Si aprono pagine con `ShellNav.open`, non con un `Navigator.push` sul navigator di radice; dal contesto del `TrackMenuHost` (un solo `ConsumerStatefulWidget` in `home`, vivo quanto l'app, da cui il menu ⋮ prende `context` e `ref`: niente `OverlayEntry` per menu; il `Rect` della riga, catturato all'apertura, arriva a `trackActions(anchor:)` per l'ancora del foglio di condivisione su iPad/desktop) `ShellNav.openOnTop` apre nella scheda attiva, o sulla radice solo se sopra la shell c'è già una route di radice (Now Playing). Toccare di nuovo la scheda attiva torna alla sua radice, ma una pagina che protegge l'uscita (modifiche non salvate, job in corso) chiede prima (`popToRoot`).
- **Icona «Condividi» (145.4)**: `CollectionScaffold(onShare: (Rect?) => …)` mostra l'icona (48 dp, tooltip «Condividi») tra «Scarica» e il menu ⋮; nascosta se `onShare` è null (collezione vuota). Oggi la usano album, playlist e preferiti. Nel menu ⋮ del brano «Condividi» sta nel gruppo «Altro» con `anchor` della riga.

Sul telefono il dock è un blocco unico in fondo: il mini player (se suona qualcosa) e le schede sempre con etichetta. Il corpo gira sotto il dock (`extendBody`): il dock dà alla pagina la sua altezza come `MediaQuery.padding.bottom`, e ogni lista la legge con `context.dockInset` (o `EdgeInsets.withDock(context)`). In Cerca, con la tastiera aperta, il dock si nasconde e il campo resta in cima alla pagina.

**Il pallino**: il punto d'accento in alto a destra dell'icona della scheda attiva (`_TabDot`). Salta alla nuova scheda lungo un piccolo arco; con «Riduci animazioni» la durata è zero e salta e basta. Lo stesso motivo (un punto che segue un anello) compare nel conto alla rovescia degli avvisi (`CcSnackContent`).

**Barra di stato (F-701)**: `ThemedStatusBar` (`ui/theme/status_bar.dart`) avvolge l'app in `MaterialApp.builder` con un `AnnotatedRegion<SystemUiOverlayStyle>` ricavato dal tema (icone scure sui temi chiari, chiare sugli scuri), e `appBarTheme.systemOverlayStyle` dà lo stesso stile a ogni `AppBar`: un'AppBar trasparente (schermata Testo) altrimenti lo ricava dal colore e lascia dopo di sé il contrario. Nessuna schermata imposta uno stile proprio.

**Player (fase 221)**: il player e i pannelli sono descritti in «Player e pannelli (fase 248)». L'anello attorno alla copertina è solo decorazione, senza semantica né trascinamento (fase 270, «Filo e perla»: `RingPainter` traccia una linea fine sul resto, l'arco di 2 dp (3 nel player) sul percorso fatto e una perla staccata da entrambi di uno spessore, come `BrokenRingPainter`; vuota in pausa; radio e Jam: arco pieno senza perla. L'arco usa `ringArcColor`, ≥ 3:1 sulla tinta; vale anche per mini player e barra desktop): l'unico indicatore operativo è `SeekBar` (nodo di semantica solo sulla barra, «Posizione nel brano», valore «1:57 / 4:01»). Traccia non riprodotta `CcColors.npTrack` (testo al 60 %, ≥ 3:1) e testo secondario `npSecondary` (≥ 4,5:1), provati in `test/ui/now_playing_contrast_test.dart`. Il pulsante Ripeti annuncia lo stato («Ripeti: spenta / tutto / brano»).

Sul desktop e sulle finestre larghe (`CcDims.wideBreakpoint`, 840) la shell diventa `_WideShell`: sidebar a sinistra (compatta sotto 1000 px), barra del player in basso, pannello a destra con coda, testo o info (`SidePanel`); sopra `xlBreakpoint` (1200) il pannello della coda si apre da solo e griglie e scaffali tengono più elementi.

### Player e pannelli (fase 248, D-1167..D-1171)
- **Un solo involucro** (`widgets/panel_shell.dart`): `PanelShell` è la cornice (maniglia, pagina, schede in basso con icona sopra ed etichetta; `docked` = colonna senza maniglia), `PanelPage` un pannello (testata con `header: true` e «Chiudi», barra azioni con `PanelAction` ≥ 48 dp, corpo che scorre; senza `title` niente testata, come nel pannello laterale della shell), `PanelSection` e `PanelSubhead` i due livelli di titolo, `PanelState` caricamento, vuoto ed errore con «Riprova» (regione live per caricamento ed errore).
- **Compatto**: sotto `kCompactPanelHeight` (420 dp di altezza del pannello) restano una riga sola con titolo, azioni e «Chiudi» e schede con l'icona accanto all'etichetta, senza maniglia (D-1169).
- **I pannelli** (`screens/now_playing/player_panels.dart`, `PlayerPanel`, elenco per tipo in `panel_ids.dart`): brano e Jam hanno Testo (`LyricsPanel`), Curiosità (`CuriosityPanel`, con in cima la `ProposalCard` aperta), Crediti (`CreditsPanel`) e Coda (`QueueSheet`); episodio e radio le schede descritte sotto. Se cambia il tipo di ciò che suona, un pannello che non esiste più diventa il primo della nuova serie. `showPlayerPanels(context, pannello)` è l'unico modo di aprirli dal player e da «Vedi coda»: foglio che lascia 36 dp di player sotto la barra di stato; maniglia o testata trascinata, tocco fuori, «Chiudi» e Indietro lo chiudono; cambiare scheda no. Sul desktop largo (`ccSheetIsDialog`) è un dialogo.
- **Player della radio (272.4)** (`radio_player.dart`, `radio_panels.dart`): disco con anello pieno e fermo e lo stato sotto (`radioLinkProvider`: in diretta, collegamento, persa con i secondi veri e «Riprova»), stazione con sito e cuore, riquadro «In onda ora»; pannelli «Appena passati», «Radio salvate», «Simili» (`similarRadiosProvider`, chiesto solo all'apertura), Coda. Il «+» di un brano in onda è `RadioSongMark` (`widgets/radio_song.dart`, anche in mini player e barra del computer): cerca con `CollectionMatcher.candidates` solo al tocco, salva con `saveToLibraryMark`, sotto `kRadioSureScore` o con titolo dubbio fa scegliere; nella lite non c'è.
- **Player dell’episodio (272.2)** (`episode_player.dart`, `episode_panels.dart`, `episode_menu.dart`): salti di 15 e 30 s attorno a pausa (`NpCap.skip`, Shift+frecce), velocità in vista, titolo su tre righe, chip del capitolo e tacche sulla barra (`ChapterTrackShape`) solo con i capitoli; pannelli «Episodio» (descrizione con link e orari; l’orario salta con «Annulla»), «Capitoli», «Altri episodi», «Coda». I capitoli si chiedono solo dal player aperto (`watchChapters`): mini player e pannello laterale della shell non li chiedono. Si aprono, copiano e toccano solo indirizzi http e https.
- **Mini player e barra del computer**: radio con brano e stazione, «+» (al posto del cuore nel mini player, accanto nella barra); episodio con «Avanti 30» (barra: i due salti).
- **Finestra larga** (player da 900 px): gli stessi pannelli stanno in colonna a destra, 520 px sul desktop da 1100 px, altrimenti 400; «Coda» sceglie la scheda.
- **Bordo del testo** (`LyricsEdge`, `np_layout.dart`, anche nella Jam; D-1168): 26 dp visibili in basso, con un bersaglio di 48 dp (i 22 sopra sono trasparenti) e una maniglia; tocco o trascinamento in su aprono il Testo (episodio: «Episodio»; radio: «Appena passati»). Si vede intero quando l'altezza utile basta al player (560 dp a scala 1), altrimenti sta sotto e si raggiunge scorrendo; La copertina del telefono è al massimo il 42 % dell'altezza (e 460 px).
- **Ricerche fuori dal widget** (D-1170): `lyricsSearchProvider`, `curiosityProvider` e `creditsRefreshProvider`, uno per brano; cambiare scheda o chiudere il foglio non le perde né le ripete, e un testo scritto nel frattempo vince sul risultato.

### Barre di frequenza «Corona» (fase 249)
- `SpectrumBars` (`screens/now_playing/spectrum_bars.dart`) avvolge la copertina del player; `SpectrumBarsPainter` (`widgets/spectrum_bars_painter.dart`) disegna in un `RepaintBoundary`, fuori dalla semantica e senza tocco. Analisi, cache e interruttore «Barre»: [riproduzione e coda](riproduzione-e-coda.md).
- Nella Jam (fase 250) `SpectrumBars` riceve posizione, riproduzione e velocità dal chiamante e il brano da `jamLocalRowProvider` (`providers/jam_media.dart`): solo se ha una riga su questo dispositivo, altrimenti le tacche restano spente.
- **Forme**: 60 raggi attorno alla copertina tonda, 48 sui quattro lati di quella quadrata (12 per lato, barra lineare); lunghezza massima 44 dp (30 sui telefoni bassi, sotto 700 dp di altezza). Bassi e acuti si specchiano: sul tondo bassi in basso, sul quadrato bassi nell'angolo in basso a destra e acuti in alto a sinistra (come il mockup).
- **Posto fisso**: con l'interruttore acceso la copertina lascia spazio ai raggi anche se il brano non li ha, così nulla si sposta quando l'analisi arriva. Il video karaoke prende il posto di copertina e barre.
- **Movimento**: un solo `Ticker` a 30 fps, interpolato fra i quadri, indice calcolato dalla posizione più l'inizio del taglio. In pausa i raggi scendono e il ticker si ferma; con «Riduci animazioni» (dell'app o del sistema) restano fermi nel disegno a media altezza del mockup.
- **Sempre presenti (fase 270)**: con «Barre» acceso le tacche si disegnano anche senza analisi, spente (colore del testo al 38 %, lunghe quanto il silenzio). Lo stato viene da `spectrumStatusProvider` (in corso, pronta, non riuscita, non prevista, in attesa): solo «in corso», dopo 300 ms, fa salire l'onda dal basso. Ogni cambio d'aspetto passa in 900 ms, dai bassi agli acuti, partendo da come le tacche appaiono in quel momento (`RayLooks`). Con «Riduci animazioni» tutto fermo, e «Analisi in corso» nella riga del formato (non nella Jam, che non ha quella riga). Fotogrammi chiesti solo mentre qualcosa si muove e il player si vede.

### Sfondi (fase 253)
- **Sette tipi** (`ThemeBackgroundKind`, modello in `core/theme/theme_background_model.dart`): tinta unita, sfumatura, immagine, 3-4 colori (`mesh`), macchie (`blobs`), onde (`waves`), dalla copertina (`cover`). Gli ultimi quattro hanno due versioni: A/B = Morbido/A fasce, Nuvole/Gocce, Strati/Linee di livello, Colori sfumati/Copertina sfocata.
- **Formato v2** (`theme.background`): alle chiavi di prima (`kind`, `gradientEnd`, `angle`, `imagePath`, `dim`, `blur`, `coverBackdrop`) si aggiungono `colors` (2-4 interi ARGB opachi), `variant` (0/1), `animated`, `intensity` (0,3-1, di base 0,9) e `clamped`, scritte solo se non di base: un tema v1 si ricodifica identico. `v` vale 2 solo con un tipo nuovo. Un `kind` sconosciuto si dipinge a tinta unita e si riscrive com'era (`rawKind`) finché l'utente non sceglie un tipo.
- **Leggibilità** (`background_contrast.dart`): i pittori usano solo `safeBackgroundColors`, cioè i colori scelti portati entro il limite di luminanza del testo (≥ 4,6:1 per testo principale e secondario), poi avvicinati a `bg` con l'intensità. I colori salvati restano quelli scelti. Sui tipi a colori `textFaint` = `textMuted` più forte, e accento, accento chiaro ed errore si adattano in `resolve()`: l'accento (riempimenti, anello, interruttori, icone) solo fino a 3:1 sul punto peggiore, così resta della sua tinta; come testo si usa `CcColors.accentText` (≥ 4,6:1; negli altri temi è l'accento stesso, e non si salva nel tema). L'editor mostra il valore scelto, scrive che è stato adattato e, sotto l'intensità, mette i colori scelti accanto a quelli dipinti.
- **Immagini**: quelle scelte dalla fase 253 (`clamped: true`) e la «Copertina sfocata» hanno ogni canale entro il limite (le prime tagliate, la seconda compressa); le immagini dei temi precedenti non cambiano: l'editor le misura (copia piccola, dopo l'oscuramento) e avvisa sull'anteprima sotto 4,5:1.
- **Animazione** (spenta di serie): due immagini disegnate una volta, mosse e dissolte 12 volte al secondo da un solo timer (ciclo di 18 s; un `AnimationController` in moto chiederebbe ogni fotogramma: 43 % di un core sul Redmi). Si ferma con «Riduci animazioni», con l'app in secondo piano, dietro una pagina opaca (`CoversBackground`: player con la tinta, pagine condivise, modalità auto, video karaoke, trasferimento) e, nel player, sotto un foglio. Una pagina opaca conta solo con `TickerMode` acceso: non se è in una scheda nascosta o sotto un'altra pagina, anche trasparente. Con uno sfondo proprio e la tinta spenta il player, mentre si apre e si chiude, dipinge sotto di sé lo stesso sfondo dell’app (`ThemeBackdrop`), così le pagine sotto non si vedono. La copia è **una sola immagine ferma** (le due fuse nella fase del momento) e finché è montata il movimento aspetta, anche sotto: al passaggio non salta nulla e la transizione non ricompone due immagini a schermo intero (271.1b). Sugli sfondi l’opacità va sul `RawImage`, non in un `FadeTransition` (un `saveLayer` a schermo intero). Il risparmio energetico di Android non viene letto.
- **Editor** (`theme_background_editor.dart`, `background_kind_grid.dart`, `background_colors_editor.dart`, `theme_preview.dart`): griglia di sette miniature ferme, campioni e suggerimenti, versione, interruttore, intensità; sui tipi a colori l’anteprima dà il contrasto del testo secondario («5,2:1, leggibile»); cambiare tipo non perde colori né immagine.
- **Immagini dei temi**: scegliere un'immagine non cancella quella vecchia; alla chiusura dell'editor si tolgono solo quelle che nessun tema salvato usa (`deleteBackgroundPictures`); la pulizia di `ThemeTiles` non gira se sopra c’è un’altra pagina (l’immagine scelta nell’editor non è ancora in nessun tema).
- **Colori di copertina** (`paletteFromPixels`): ogni pixel pesa per quanto è colorato; i grigi (anche quasi neri e quasi bianchi) restano solo se la copertina non ha altro (meno del 4 % colorato).
- **Tinta copertina dei player**: `coverTintProvider` e `coverPaletteProvider` sono `autoDispose` ma tengono le ultime `kKeptCovers` (64) copertine usate, senza scadenza: scaduti, al ritorno nel player lampeggiava il colore di base.

### Righe dei brani, swipe e sfocatura (fase 119)
- **Swipe per la coda** (`SwipeToQueue` in `track_row.dart`): in ogni lista di brani, compresi quelli online, la daylist e i Suggeriti; restano senza le varianti coda e scelta. È un `GestureDetector` orizzontale, non un `Dismissible`. Lo spostamento si ferma al 60 % della riga e mette in coda oltre il 30 %. Un trascinamento che parte dal bordo dello schermo resta al gesto «indietro». Per TalkBack c'è l'azione «Aggiungi alla coda».
- **Selezione**: la `SelectionBox` sta sopra la copertina, con un velo `cc.bg` al 45 %, sia in `TrackRow` sia in `OnlineSongRow`.
- **Sfocatura**: `BlurredChrome` (`lib/ui/widgets/blurred_chrome.dart`) è l'unico effetto vetro, usato dal dock. Segue «Barre sfocate» (Aspetto, Altre opzioni): sfocatura 20, con `surface2` all'alfa del tema × 0,78.
- **Superfici trasparenti**: nell'editor del tema solo Superficie 1, 2 e 3 hanno l'alfa, con minimo 20 % (`hasAlphaToken`, `_fit` in `custom_theme.dart`). Il contrasto si calcola sul colore composto sopra lo sfondo (`Color.alphaBlend`).
- **Registro**: con un tema con immagine o gradiente l'intestazione fissa dei giorni non dipinge `cc.bg` ma sfoca la pagina sotto. Gli errori di riproduzione sono una voce `playbackFailed`, una sola se lo stesso brano fallisce di fila. Il testo del motivo viene da `playbackReasonText`.
- **Registro (fase 269)**: il `detail` di una voce ha campi in più (`reason`, `yt`, `retried`) dentro il JSON, senza passo di schema; una voce senza campi si legge lo stesso («causa non registrata»).
- **Cronologia (fase 268)**: il calendario è costruito in casa (`history/history_calendar.dart`, nessun pacchetto). «Svuota cronologia» e «Rimuovi» valgono solo su questo dispositivo ([libreria e dati](libreria-e-dati.md)).
- **Registro, importazioni**: in cima alla lista «Ferma tutto» e «Annulla tutto» (D-698) compaiono solo se c'è almeno un'importazione in corso («Ferma tutto» solo se una è `running`; `unfinishedImportsProvider`); agiscono su ogni catena con `pauseAll`/`cancelAll` del servizio, «Annulla tutto» chiede conferma.

### Tabella dei brani, scaffali e schede della Libreria (fase 156)
- **`TrackTable`** (`widgets/track_table.dart`) è l'unica lista di brani per la finestra larga (`trackRowWide`: `wideBreakpoint` e pannello da 520 px): sliver con testata fissa a colonne ordinabili (`TableColumn`, `TableSort`) sopra `LiveTrackRow`; sotto la soglia è la lista del telefono. `onPlay(track, index)` riceve il posto nella lista mostrata: la coda è quella lista. La usano Tutti i brani, la playlist, l'album (un album a più dischi tiene la lista con `DiscHeader`) e «Più ascoltati» dell'artista, solo sul desktop largo (D-721).
- **`ShelfScroller`** avvolge uno scaffale orizzontale per il mouse: frecce ai bordi che spariscono alle estremità, rotella in orizzontale, trascinamento.
- **`CardShelf`** (`card_shelf.dart`, fase 262): titolo con `SectionHeader`, schede da 128 costruite solo quando servono dentro `ShelfScroller`, altezza calcolata dal testo. La usano «I tuoi podcast» e la lente della Libreria (con conteggio e «Tutti» in testata).
- **Filtri e selettori (fase 262)**: un rettangolo di raggio 8 ovunque (`chipTheme`, `segmentedButtonTheme`, `SegmentedBlocks`), alto 40 in un bersaglio di 48; scelto = colore del testo come fondo, più la spunta (chip) o il peso 700 (`SegmentedBlocks`). Statistiche e Temi e sfondi passano raggio 12 in locale. Non fare filtri a pillola.
- **Altezze di riga (fase 262)**: mai un `itemExtent` scritto a numero: `rowExtentOf(context, base)` (`app_theme.dart`) cresce col testo. Copertina di riga `CcDims.rowCover` (48), raggio 4.
- **Anello del fuoco**: tessere e righe elencate stanno in un `FocusRing` (2 dp accento, solo da tastiera).
- **Libreria (fase 263)**: la scheda (`library_screen.dart`, stati in `library_body.dart`) è una pagina di pulsanti con il conteggio: Playlist, Album e Artisti grandi con copertina (`library_big_shortcuts.dart`), gli altri compatti (`LibraryShortcuts(library: true)`). In testata lente, «Esporta playlist», «+»; niente menu ⋮ e nessuno stato ricordato (D-392).
- **Schermata a elenco (fase 263)**: `LibraryListScreen` (`library_list_screen.dart`, per `ListScreen.playlists`, `albums`, `artists`): `CcAppBar`, campo di ricerca, filtri propri della schermata, conteggio con «Ordina per», elenco o griglia, A–Z solo in ordine alfabetico; selettore Lista/Griglia e densità S/M/L (solo griglia, finestra larga, segmenti da 48 px) legati al dispositivo. Mai scelto: griglia sul desktop, lista sul telefono.
- **Lente (fase 263)**: `library_results.dart` e `search_section_screen.dart`: Brani, Album, Artisti, Playlist (anche intelligenti), Generi (chip), Podcast, Radio (righe), ognuno con conteggio e «Tutti»; scheletro finché l'indice si costruisce. Il calcolo è `libraryResultsProvider` (`whole` per «Tutti»).
- **Controllo libreria (fase 183, F-1006)**: una sola schermata `LibraryCheckScreen` (`library_check_screen.dart`), aperta da Memoria e Impostazioni > Libreria su `initialSection` (il pulsante «Secondo parere» in alto apre `SecondOpinionLogScreen`). Sezioni con conteggio; sul desktop da 840 px la lista a sinistra e la sezione scelta a destra (`controllo-libreria.html` nei mockup). Stato vuoto: una frase con l'azione. Etichette TalkBack e bersagli da 48 dp come nelle altre schede.
- **Testata orizzontale** (`CollectionHeader`): sul desktop largo la copertina sta a sinistra, a destra nome, sottotitolo, meta, riga `extra` (generi dell'album) e le azioni sotto il testo, accanto alla copertina; sotto 840 px e sul telefono resta com'era (azioni sotto). Locale e online usano la stessa testata. L'etichetta discografica non c'è nel DB: non si mostra.
- **Testo e attività** (F-117, F-118): sul desktop sottotitoli e chip a 13 px minimi; le tessere dei generi sono su `surface1` con il segno nel colore d'accento (≥ 3:1), senza colori propri (270.19). `ActivityButton` tiene il suo posto (64 px) nella barra in alto anche a riposo sulla finestra larga, con tooltip.

### Fogli, dialoghi, menu
- **Desktop (fase 155, D-717)**: il clic destro e il ⋮ aprono `showContextMenu` (`widgets/context_menu.dart`, unico file ammesso per `showMenu`) ancorato al punto del clic, con le stesse voci del foglio; tastiera: frecce, Invio, Esc, tasto Menu e Maiusc+F10. `showCcSheet` da 840 px sul desktop è un dialogo centrato alto quanto il contenuto, stesso valore restituito; sul telefono resta il foglio (D-721).
Regola dei dialoghi: **dialogo per il testo** (un nome, una conferma), **foglio per le scelte** (elenchi, azioni, selettori). Ogni foglio si apre con `showCcSheet` (sempre sul navigator di radice, così copre dock e sidebar, 250 ms, zero con «Riduci animazioni»). I menu sono `showCcActionSheet` con `CcAction`. Dalla fase 138 un foglio senza `constraints` propri occupa `min(560, larghezza)` (`minWidth` in `showCcSheet`, un solo punto): un foglio con poco contenuto non resta stretto al centro. I campi di ricerca e il nome di una playlist non prendono il focus da soli (D-667): la tastiera si apre solo al tocco; Ctrl+F resta su desktop.

### Foglio «Aggiungi alla playlist» a scelta multipla (fasi 163-164, D-751..D-755)
- `showPlaylistSheet` (`widgets/playlist_sheet.dart`) con `tracks`: il tocco di una riga spunta o toglie la spunta (casella a destra), un pulsante a tutta larghezza fisso in fondo («Aggiungi a N playlist», a destra sul desktop, disattivato con 0 scelte) conferma e chiude; `pickPlaylist` restituisce una lista di `PickedPlaylist` e ogni chiamante scrive in ognuna. Senza `tracks` (selettore semplice) un tocco sceglie subito e resta il «Crea».
- Righe bloccate: una playlist che contiene già tutti i brani scelti è spuntata, grigia, con sottotitolo «Già presente» e non si può togliere (mai rimozioni da qui); se ne contiene solo alcuni, si aggiungono quelli che mancano.
- Il campo in alto («Cerca o crea una playlist») filtra le playlist (maiuscole e accenti ignorati); finché nessuna ha esattamente quel nome compare in cima la riga «Crea «testo»»: crea la playlist, la mette in cima già spuntata, svuota il campo e lascia il foglio aperto. Una playlist creata qui e poi annullata resta vuota. Il foglio «Nuova playlist» (+ della Libreria, Smart, CSV) resta campo nome + «Crea».
- Messaggi: «Aggiunto a N playlist» (con una sola, quello col nome); conteggio e testo partono dalle playlist davvero scritte; con più playlist e nulla di aggiunto «Erano già tutti in…»; un errore di scrittura non blocca le altre e mostra `playlistAddFailed`. Righe e risultati online in modalità dispositivo: un solo download con etichetta `addto:<id>,<id>` (D-753). TalkBack: riga unita (`MergeSemantics`) con stato spuntata/bloccata.

### Token
- **Colori**: `context.cc` (`CcColors`: `bg`, `surface1..3`, `accent`, `accentSoft`, `onAccent`, `text`, `textMuted`, `textFaint`, `heroBase`, `error`, `separator`; nel tema Notte `textMuted` è #B3AAC2, più chiaro di prima per il contrasto del testo secondario). Un tema dell'utente può avere qualsiasi colore, quindi nessun widget ne tiene uno proprio.
- **Misure**: `CcDims` (raggi `rList` 4, `rGrid` 8, `rCard` 12, `rSheet` 16; scala `gap4`…`gap32` più i gap fuori scala `gap2`, `gap6`, `gap10`, `gap14`, `gap18`, `gap20`, `gap48` e il raggio `rChip` 6 (aggiunti solo perché ricorrono almeno 3 volte); altezze di dock, barra, sidebar; `blockGap` 24 (32 su desktop) tra i blocchi, `blockPad` = metà di `blockGap` dentro il blocco, `sectionHeaderHeight` 48).
- **Filtri (262)**: rettangolo raggio 8 ovunque (`CcDims.chipRadius`), alto 40 in un bersaglio di 48, fondo `surface2`, scelto = `text` su `bg`; il segno senza colore è la spunta (chip) o il peso 700 (`SegmentedBlocks`, `SegmentedButton`).
- **Catalogo azioni (fase 152)**: `CatalogAction` (`action_catalog.dart`) è l'unica tabella azione → icona → testo; menu, barre e intestazioni prendono icona (`.icon`) ed etichetta (`.label(l10n)`) da lì. Coda `add_to_queue`, libreria `bookmark_add`, playlist `playlist_add`, scarica `download`, condividi `share`, esporta `save_alt` (esportare un file non è condividere), ⋮ = `more` (`moreActions`, «Altre azioni»). `queue_music` è solo di `queuePanel` (la coda come luogo: pannello, coda vuota), mai dell'azione «aggiungi alla coda».
- **Stati vuoti**: `EmptyState` richiede un'icona; per «coda» usa `CatalogAction.queuePanel.icon`.
- **Movimento**: `CcMotion` con una sola scala, 120 (`press`), 180 (`enter`), 250 (`sheet`), 320 (`page`) ms, `easeOutCubic` in entrata e `easeInCubic` in uscita. Le durate passano sempre da `ccDuration(context, d)`, che dà zero con «Riduci animazioni». Si animano trasformazioni e opacità.
- **Attese che non sono movimento**: `CcTiming` (`debounce`, `poll`, `msg` 4 s, `msgAction` 3 s, `msgLong` 5 s, `tick` 1 s, `slowTick` 3 s…). Non seguono la scala del movimento.
- **Testo**: `buildTextTheme` e `ccStyle` (Figtree e Unbounded, entrambi variabili: il peso va in `fontWeight` e in `fontVariations`). Una dimensione fuori dal tema solo con `.sized()`.
- **Aspetto**: l'anello è l'unico segno grafico che porta lo stato; schede, liste e controlli sono piatti e senza ombre. Gradienti, macchie e onde stanno solo nello sfondo scelto dal tema (vedi [Sfondi](#sfondi-fase-253)) e nelle tinte di copertina.
- **Riprendi a ruota (D-1078, fase 234)**: la forma di D-725 sotto è sostituita da `ResumeWheel` (`home/resume_wheel.dart`, scritta a mano): il centro (108 dp, anello spezzato `BrokenRingPainter` col progresso) e le altre tessere rotonde (60 dp) su un arco; si gira trascinando in orizzontale (con inerzia, poi scatta sull'elemento più vicino), con i pulsanti ‹ ›, i tasti freccia, il tocco su una tessera laterale (la porta al centro; il secondo tocco la apre) o le azioni `scrollLeft`/`scrollRight`; con animazioni ridotte lo scatto è immediato. Titolo e sottotitolo del centro sono grandi sotto la ruota (regione live). Con 1-2 voci non gira; se il numero delle voci cambia la ruota tiene la posizione. Solo la copertina del centro gira (`SpinWhilePlaying`), solo se è la coda in riproduzione e `spinCover` è acceso; le tessere laterali mai. Desktop (`ResumeList(wide: true)`): ruota a sinistra, elenco completo delle voci a destra. Elementi, ordine ed etichette restano quelli di D-725.
- **Riprendi ad anello (D-725, fase 153; la forma è superata da D-1078, restano elementi e ordine)**: `ResumeList` (`home/resume_rows.dart`) mostra fino a 8 ascolti **distinti e misti** (brani, podcast, album, playlist, radio, daylist) da `resumeItemsProvider` → `recentResumeItems` (`data/repositories/home_sections.dart`, funzione pura sui provider di cronologia; ha sostituito `lastPerArea`), il più recente primo; la coda che suona è sempre la prima voce; niente voce Daylist quando c'è la sua card (F-17). Il più recente sta grande al centro (96 dp, anello di avanzamento per brani ed episodi, pulsante «Riprendi»), gli altri su un arco aperto (56 dp, `CoverImage`/`PlaylistCover`/`RadioArt`); con 1 voce solo il centro, con 0 il blocco sparisce. Ogni voce è un nodo semantico con ruolo pulsante, bersagli ≥ 48 dp; tocco come prima (brano/podcast/radio suonano, album e playlist aprono la pagina, daylist col suo contesto, ciò che suona va in pausa/riprende). Limite: dei brani entrano solo l'ultimo per tipo di contesto e quelli da riprendere (`watchLastPlayPerContext` dà una riga per tipo). Stesso provider per il desktop. «Nuove uscite» (`NewReleasesBlock` in `home_blocks.dart`) è uno scaffale di al massimo 8 uscite di `recentReleasesProvider(30)` con `SectionHeader(actionLabel: showAll)`; senza uscite il blocco non compare.
- **Scorciatoie uguali (F-15, F-16, fase 153)**: Home e Libreria usano lo stesso `LibraryShortcuts` (`library/library_shortcuts.dart`): riquadri con titolo e sottotitolo (conteggio con l'unità); in Home senza icona come nel mockup `telefono-home.html`, fino a 3 voci su una riga anche a 360 dp; in Libreria (fase 263) Playlist, Album e Artisti sono i pulsanti grandi e gli altri hanno l'icona (`library: true`). La pagina Playlist non ha più i FAB: «Nuova playlist» e «Importa da Exportify» stanno nel «+» della Libreria e della barra laterale.
- **Superfici della home (D-687)**: ogni sezione è un `HomeBlock(header:)` con l'intestazione dentro la superficie, anche «Aggiunti da poco». Le testate (`ShrinkingHeader`, `CollectionScaffold`/`SliverAppBar`) non hanno un colore proprio: dietro si vede `AppBackground` (immagine del tema compresa). `ShrinkingHeader` ricresce solo in cima alla lista (D-705). L'anteprima dell'editor dei temi usa lo stesso `AppBackground`.
- **Pagine senza `cc.bg` proprio (fase 142)**: `OnlinePageFrame`, testi e editor dei testi, onboarding e barra laterale desktop lasciano il colore al tema (`scaffoldBackgroundColor`, trasparente con l'immagine); restano opachi `ActivityLogScreen` senza backdrop (l'intestazione sticky copre le righe) e la modalità auto. I `SectionHeader` delle pagine a lista restano senza sfondo. Il clic su «Cerca» nella barra laterale (solo desktop) dà focus al campo; il tasto della shell su telefono no (D-667).
- **Testata a icone e barra di scorrimento (D-676, D-694)**: `CollectionScaffold` mette sotto il nome una riga di icone: Riproduci 56 dp tondo in accento (`PlayCircleButton`), Casuale (`ShufflePill(iconOnly: true)`, stessa logica della pillola), Scarica (`downloadTracks`: l'icona c'è solo se tra i brani c'è almeno uno stream, quindi non su una pagina di soli file; il tocco chiama `keepOfflineFlow`) e lo slot `menu` (⋮), con tooltip e nome per il lettore di schermo; «Condividi» arriva con la 145. `scrollerCount` avvolge la pagina in `AlphaScroller` (modalità «per posizione»: la frazione del trascinamento va su `maxScrollExtent`, fumetto «120 / 850», alto quanto il suo testo (min 56 dp), non quanto la lista); con `letters` + `itemExtent` resta la modalità alfabetica. La barra è assente sotto `alphaScrollerMinItems` (100), sottile e quasi invisibile da ferma, visibile mentre si scorre (dissolvenza senza timer, spenta con «Riduci animazioni») e larga con maniglia da 48 dp finché la si tocca. Su desktop, dove la striscia è attiva, la `Scrollbar` Material di `AppScrollBehavior` è spenta sul figlio (`scrollbars: false`): niente doppia barra. La soglia vale anche in modalità alfabetica (141.7: A–Z su una lista corta non serve). La striscia finisce sopra il dock (`bottomInset`, di default `dockInset`) ed è esclusa dalla semantica (TalkBack scorre la lista da sé); l'area di tocco larga sul bordo destro è accettata. `scrollerCount` null o numero non cambia l'albero (niente rimontaggio dello scroll). Il ⋮ della testata è portato ad almeno 48 dp. Deviazione motivata: il tooltip di «Casuale» è `manual` (solo hover) perché il long press è del ciclo Shuffle+.

### Misure comuni (fase 262, D-1141)
| Cosa | Misura | Dove sta |
|---|---|---|
| Titolo di pagina e di scheda | 24, Figtree 800, fino a due righe | `ccPageTitle`, `CcAppBar`, `TabHeader` |
| Titolo di sezione | 18/700, intestazione alta almeno 48 | `SectionHeader` |
| Copertina in elenco | 48, raggio 4 | `CcDims.rowCover`, `rowCoverRadius` |
| Altezza delle righe | cresce col testo | `rowExtentOf`, `trackRowExtentOf` |
| Filtri e selettori | raggio 8, alti 40 in 48 | `CcDims.chipRadius`, tema, `SegmentedBlocks` |
| Scheda di una striscia | 128 | `CcDims.shelfCard`, `CardShelf` |
| Larghezza massima | griglie 1136, elenchi 960 | `PageFrame`, `PageFrame.list` |
| Campo di ricerca | sotto il titolo, margini 16, alto almeno 48 | `PageSearchBar` |
| Anello del fuoco | 2 dp `accent`, solo da tastiera | `FocusRing` |

Dove un mockup approvato di giro-natale dà un'altra misura vince lui:

| Cosa | giro-natale | Comune | Schermate che restano così |
|---|---|---|---|
| Titolo di pagina | 22, 26, 18 | 24 | Impostazioni e sue pagine (anche Brani nascosti e Backup dei tag), Memoria e sue pagine, Temi e sfondi (`compactTitle`) |
| Titolo di sezione | 15/700, 18/600 | 18/700 | Statistiche, Memoria, Temi e sfondi |
| Raggio di filtri e selettori | 12 | 8 | Statistiche (Mese/Anno), Temi e sfondi (`radius`) |
| Peso dei blocchi non scelti | 700 | 500 | Statistiche (Mese/Anno), Temi e sfondi (`idleWeight`) |
| Anello del fuoco | 3 px bianco, 5 px accento | 2 dp accento | dove giro-natale ha già messo il suo |
| Testi di riga | 16/14 | 15/13 | Impostazioni |

`SelectableAppBar` tiene la barra normale impaginata sotto quella di selezione: l'altezza è la stessa e l'elenco non si sposta.

### Radio (fase 267)

Cerca › Radio è la scoperta (una richiesta per paese, pagine di 50 nei generi); Libreria › Radio (`radio/radio_screen.dart`, `radio_saved_list.dart`) mostra solo le salvate: nessuna richiesta di scoperta, nessuna connessione a stazioni non in riproduzione (il titolo «In onda» è solo su quella che suona, D-1108), maniglie solo con «Il mio ordine» e campo vuoto. In Home il pulsante «Radio» porta a Cerca › Radio se non ce n'è nessuna salvata.

### Avvisi (D-541)
`showMsg(context, testo, {action, persist})` mostra un solo avviso alla volta (cancella quello corrente e la coda) ed è sicuro dopo un `await`. Con `showMsgOn(messenger, …)` si usa un messenger catturato prima, per avvisi dopo la chiusura di un foglio. Ogni avviso si chiude da solo: 4 s semplice, 3 s con azione, 5 s con azione e `persist: true`. Ha un conto alla rovescia, un anello sottile d'accento che si svuota in senso orario (`CcSnackContent`), escluso da TalkBack e fermo con «Riduci animazioni».

### Segnalazione (`ReportIssueScreen`, fase 143)

- **Anteprima del sync (146.7)**: `SyncPreviewDialog` è uno `StatefulWidget` che restituisce `SyncChoice` (decisione + chiavi delle impostazioni spuntate). Righe di riepilogo una per tipo, `CheckboxListTile` con etichetta e «qui: x, lì: y» (leggibile da TalkBack), il pulsante che cancella lo dice nel testo.

Larghezza massima 600 dp, scelta Bug/Idea senza icone, descrizione da 4 a 6 righe, anteprima delle informazioni tecniche alta al massimo 132 dp con scorrimento (nascosta finché non sono lette). Pulsanti in `Wrap` («Invia» solo con `kReportEndpoint` non vuoto, «Copia testo», «Apri su GitHub»); a campi incompleti una riga spiega perché sono spenti. Si apre vuota dalle Impostazioni o precompilata (`title:`, `details:`) dal tasto «Segnala un problema» di `LogDetail` (voci fallite o fermate, dettagli redatti con `redactLog`). Titolo e dettagli precompilati sono redatti con nome del dispositivo. «Invia» attende le informazioni tecniche se ancora in caricamento; se il log è stato accorciato lo dice (`reportLogShortened`). Dopo l'invio riuscito mostra il link della issue.

### Accessibilità e TalkBack
- Ogni controllo è un solo nodo con il suo nome (`label` o `tooltip`). Le copertine stanno fuori dalla semantica salvo `semanticLabel` (`coverSemantics` in `cover_image.dart`).
- Un `Semantics` con `excludeSemantics: true` (come le schede del dock) **deve avere lo stesso `onTap`** (e `onLongPress`) del figlio, altrimenti il nome c'è ma il doppio tocco non fa nulla.
- Un `GestureDetector` col solo `onSecondaryTapDown` aggiunge un tocco semantico vuoto: `excludeFromSemantics: true`.
- Bersagli a 48 dp sul telefono; densità compatta solo su desktop (`ccIconDensity`).
- Testo: scala di sistema × scala dell'app, tetto 2,0, su ogni piattaforma (non più solo sul telefono). Il `TextScaler` su misura (`AppTextScaler`) ha `==` e `hashCode`.
- Le animazioni si riducono con «Riduci animazioni» dell'app e con il flag di sistema.
- Il contrasto delle combinazioni tema × accento è verificato da test; nell'editor dei temi `hasLowContrastText` avvisa, senza cambiare i colori.
- **Soglie (fase 222)**: testo e icone-testo ≥ 4,5:1 sullo sfondo e sulle superfici, componenti (anelli, interruttori, contorni, tracce) ≥ 3:1, bersagli di tocco ≥ 48 dp (area di tocco, non la grafica: la dimensione visiva resta). `test/ui/theme_contrast_test.dart` elenca ogni coppia in ogni tema × accento (testo / componente); `test/ui/tap_targets_test.dart` misura i bersagli; `test/ui/now_playing_contrast_test.dart` il player.
- **`danger`** (`DangerColor` in `tokens.dart`): colore delle azioni distruttive (`showConfirm(destructive)`, `CcAction`/`MenuAction` distruttivi, «Termina» del Jam, «Ripristina tutto»). Rosso scuro sui temi chiari, rosso chiaro sugli scuri, ≥ 4,5:1 su sfondo e superfici e distinto dall'accento rosso (`test/ui/danger_color_test.dart`); i dialoghi distruttivi hanno anche l'icona di avviso. `error` resta per i messaggi d'errore. L'editor dei temi avvisa se una superficie dell'utente lo rende illeggibile (`contrastChecks`).
- Nei test: `tester.semantics.tap(find.semantics.byLabel(...))` e controlla l'effetto.
- Il microfono del karaoke è un solo nodo «Karaoke» con lo stato acceso/spento (`toggled`); il cursore si legge «Voce» e il valore in percentuale.
- Il riquadro del video karaoke è un nodo «Video karaoke», `button` solo quando il video è pronto (tocco: schermo intero; un altro tocco o Indietro: esce).
- Il supporto TalkBack sta sempre nel codice; le verifiche sono automatiche (test e `uiautomator`), non prove a mano.

### Testi
**Qui sta il glossario**: le altre pagine rimandano a questa sezione. Lo fanno rispettare `test/l10n/glossary_test.dart` (varianti vietate), `typography_test.dart` (apostrofi, francese, inglese) e `error_shape_test.dart` (errori).

| Regola | Dettaglio |
|---|---|
| Rimuovi | Fuori da una lista; l'oggetto resta altrove (D-878) |
| Elimina | Sparisce per sempre, con conferma (D-878) |
| Svuota | Un contenitore intero: coda, cache, registro, cronologia (D-878) |
| Cancella | Solo per un campo di testo (D-878). Mai «Togli», «Pulisci registro» |
| Continua qui | La ripresa su un altro dispositivo; mai «Riprendi qui» |
| Informazioni | Titolo delle pagine e dei fogli di dettaglio |
| computer | Mai «PC» né «LAN» nei testi (si dice «rete locale»); «dati mobili», non «rete a consumo» |
| Già seguito | Stato di chi è già nei seguiti |
| Casuale+ | Resta il nome della funzione in tutte le lingue; il comando è «Casuale» |
| Apostrofo | Sempre `’` tipografico, mai `'` (quello dritto è solo escape ICU accanto a `{` `}`) |
| Francese | Spazio unificato (NBSP) prima di `;` `:` `!` `?` e dentro `« »` |
| Inglese | «track», mai «song» (D-880) |
| Errori | Ogni `*Failed`/`*Error` dà una causa o un'azione («Riprova», «Controlla la connessione»), solo se la schermata la offre; le etichette di stato sono in lista di eccezioni con motivo |
| Segui, Già seguito | Per podcast e artisti; mai «Iscriviti» |
| radio | «Radio salvate», mai «Le mie radio»; una radio non è una «stazione» (station, estação) |
| Vicino a me | Le radio della propria zona, mai «Vicino a te» |
| Registro, Cronologia, Attività | Registro = ciò che ha fatto l'app; Cronologia = ciò che hai ascoltato; Attività = i lavori in corso. «File di diagnostica» per ciò che si esporta |
| voci, episodi | Le righe del Registro sono «voci»; un podcast ha «episodi», mai «puntate» |
| Tutti | Per gli elenchi |
| Nuove uscite, Novità | «Nuove uscite» per i dischi, «Novità» per la versione dell'app |
| Offline, Scaricati | Offline = copia tenuta dall'app; Scaricati = file tuoi. Due cose diverse |
| Svuota suggeriti | Il comando dei suggeriti di Casuale+ |

### Localizzazione
**Tutto ciò che l'utente legge è nelle sei lingue, anche il nativo**: notifica multimediale, canali di notifica, widget e tile Android stanno in `strings.xml` (`values`, `values-en/de/es/fr/pt`) o arrivano da Dart già tradotti. Le stringhe native (canali, widget, tile) seguono la lingua del telefono, i pulsanti della notifica multimediale quella scelta nell'app (le risorse Android non seguono l'impostazione interna). I test qui sopra (chiavi morte, testo fisso, parità dei `strings.xml`) ne impediscono il ritorno. Parole inglesi nel testo italiano solo se sono termini dell'app (file, playlist, podcast, Jam, download, online, backup, log): per il resto si usa la parola italiana già usata altrove (es. «Casuale», non «shuffle»).

Ogni testo visibile viene da un ARB (`context.l10n.<chiave>`). Italiano è il modello, poi en, de, es, fr, pt. Per aggiungere stringhe: `scripts/arb_add.py` (un file JSON, tutte le lingue insieme), poi `flutter gen-l10n`. Per unire parti di testo non si scrivono separatori nei letterali: si usa `', '`, come `track_row.dart`, o una stringa ARB.

## Invarianti da non rompere
- **La UI non parla con il database.** Solo provider e Ops. Le letture restano live (`StreamProvider`), le scritture passano da un Ops.
- **Nessun colore, `fontSize` o `BorderRadius` letterale** fuori dal tema: `context.cc`, `CcDims`, `buildTextTheme`.
- **Nessun numero letterale di spaziatura, raggio o durata in `lib/ui`** (`EdgeInsets`, `SizedBox` di spaziatura, `spacing`/`runSpacing`, `Radius.circular`, `Duration(seconds/milliseconds: N)`): si usano `CcDims`, `CcMotion`, `CcTiming`. Un valore nuovo diventa token solo se ricorre almeno 3 volte; altrimenti resta letterale nell'elenco delle eccezioni di `test/ui/no_stray_dims_test.dart` (percorso|codice → motivo), che può solo accorciarsi. Il test gira anche in `scripts/guardie.sh`.
- **Una sola scala di movimento**, sempre con `ccDuration`. Eccezione dichiarata: la dissolvenza fra pagine (`CcPageTransitionsBuilder`); il player sale dal basso.
- **Un solo `showModalBottomSheet`** (in `cc_sheet.dart`; `car_playlists_sheet.dart` è solo esentato da `widgets_test`), **un solo `AppBar(`** (`CcAppBar`, con le varianti `SliverAppBar` e `SelectableAppBar`), **nessun `PopupMenuButton`**.
- **Avvisi sempre da `showMsg`/`showMsgOn`.** Oggi ci sono due eccezioni che costruiscono un `SnackBar` da sé: `lib/ui/widgets/shuffle_button.dart` (spiegazione una tantum del Shuffle+, con `CcSnackContent`) e i tre avvisi globali di `lib/app.dart` (messenger di radice). Non aggiungerne altre.
- **Ogni scheda della shell sta in `TickerMode(enabled: i == index)`.** Nessuna animazione continua deve girare fuori schermo.
- **Il microfono del karaoke compare solo dove c'è il motore** (`karaokeButtonVisibleProvider`: Android, impostazione attiva, mai in una Jam, mai con un video karaoke) ed è spento su episodi, radio e video karaoke.
- **La UI non crea mai un player video**: legge `karaokeVideoProvider` e costruisce la superficie con `karaokeVideoBuilderProvider` (i test lo sostituiscono: nei test non c'è libmpv).
- **Ogni stringa visibile in tutti e sei gli ARB**, senza separatori nei letterali.
- **Selezione solo da `selectionProvider`**, con chiavi `SelectionKey` (le chiavi con parametro sono `'<tipo>:<id>'`).
- **Nessun valore instabile in `MediaQuery`, `Theme` o `InheritedWidget`**: ogni oggetto su misura ha `==` e `hashCode`.
- **Le liste lunghe usano `ListView.builder`/`SliverList`** con altezza fissa; le copertine `cacheWidth`; nessun `setState` globale per la posizione di riproduzione.
- **Dopo ogni `await` in un `State`**: controlla `mounted`; annulla timer, controller e sottoscrizioni in `dispose`.

## Come si estende
1. **Nuova schermata**: un file in `lib/ui/screens/<area>/`; si apre con `ShellNav.open(context, page)`; barra con `CcAppBar`; corpo con `AsyncBody` (o `RowsLoading`/`Skeleton`, `EmptyState`, `LoadError`); in fondo alle liste il margine del dock (`.withDock(context)` o `context.dockInset`).
2. **Nuova azione di scrittura**: un metodo nell'Ops del dominio (con undo e «solo quelli che cambiano» se serve), mai nel widget. La UI la chiama dal provider.
3. **Nuovo menu o scelta**: `showCcActionSheet` con `CcAction`; un testo libero va in un dialogo (`promptName`, `showConfirm`).
4. **Nuovo avviso**: `showMsg(context, l.chiave)`. Con un'azione «Annulla»/«Riprova» e `persist: true` se deve durare 5 s.
5. **Nuovo colore**: se manca un ruolo, si aggiunge a `CcColors` e a `CcToken`/`palette.dart` (con le combinazioni verificate), non nel widget.
6. **Nuova durata di animazione**: dalla scala `CcMotion` o, se è un'attesa, da `CcTiming`; sempre `ccDuration` per il movimento.
7. **Nuova stringa**: scrivila in un JSON e lancia `scripts/arb_add.py`, poi `flutter gen-l10n`; lancia `test/l10n/arb_test.dart`.
8. **Nuovo controllo toccabile**: `tooltip` o `label`, un solo nodo semantico; se usi `excludeSemantics` ripeti `onTap`; aggiungi un caso a `talkback_labels_test.dart` se il nome conta.
9. **Nuovo widget riusabile**: in `lib/ui/widgets/`, piccolo (build ≤ circa 120 righe; `scripts/build_len.py` le misura), con la sua durata dai token.
10. **Cambio d'aspetto voluto**: rigenera solo i golden che cambiano (vedi `qualita-e-rilascio.md`).
11. Prima del push lancia `scripts/guardie.sh`.

- **Highlights (D-1061, fase 233)**: `home_bottom_rows.dart` con `highlights_month.dart` (numero del mese grande, mini barre `CcDims.highlightBars`, scarto dal mese precedente: sotto 1 minuto la riga non c'è) e `highlights_top.dart` («I più ascoltati» è la classifica del mese in corso, dai `topTracks` di `monthStats`, con il nome del mese come sottotitolo; il tocco suona i primi 10 in ordine di classifica, saltando i brani non più caricabili; artisti in fila, primi 4); sotto 10 ascolti nel mese, classifica e artisti spariscono insieme. Il mese usa l'orologio dell'app (`nowMs`). Superfici piatte, niente gradienti.
- **Memoria (fase 235, D-1049, D-1052)**: `WeightRow` ha a destra la dimensione con l'azione sotto («Apri» sulle cartelle, «Svuota», disattivato a 0 byte); la colonna scende sotto il titolo quando a questo restano meno di 120 dp (fase 254); una sola voce «Controllo libreria» sotto Strumenti (la riga porta `lcheckEntryMeta`); un tocco su un formato apre `format_tracks_screen.dart` (titolo «MP3 (6 brani)», ricerca e selezione).
- **Caselle di testo (fase 254)**: la forma viene dal tema (riquadro con bordo); una casella di ricerca usa `CcSearchField` o `searchInputDecoration` (pillola piena con la lente). Nessuna schermata scrive bordi suoi: lo controlla `test/architecture/input_borders_test.dart`.
- **Artisti uniti, ricerca in Libreria, anteprima (fase 236, D-1048, D-1053, D-1056)**: `merged_artists_screen.dart` mostra avatar (o monogramma), numero di profili, data dell'unione, «Già seguito»; `library_recent_searches.dart` mostra le ricerche recenti, salvate su Invio o al tocco di un risultato; `smart/smart_preview.dart` è la sezione «Anteprima» dell'editor delle playlist intelligenti (aperta di serie, limite `min(30, limite della playlist)`, chip della scheda soddisfatta solo con «Almeno una» e almeno 2 schede complete).
- **Anello spezzato pubblico**: `BrokenRingPainter` (`widgets/broken_ring_painter.dart`), estratto dal `_RingPainter` di `show_msg.dart` (D-541), con varco fisso e pallino; lo usa `ResumeWheel` per il progresso.

## Trappole
- **Sfondi animati**: con `animated` falso non deve esistere nessun controller (`transientCallbackCount == 0`). `TickerMode` e `IndexedStack` non bastano per ciò che sta dietro l'app: una pagina opaca nuova a schermo intero va avvolta in `CoversBackground`, altrimenti lo sfondo continua a muoversi sotto. Nei test uno sfondo animato non finisce mai: niente `pumpAndSettle`.
- **Miniature dello sfondo**: non ricevono intensità, oscuramento, sfocatura né animazione, e durante il trascinamento di un colore tengono i colori di prima; non collegarle allo stato vivo (`safeBackgroundColors` può costare 8 ms).
- **Nessun `UC…` visibile** (fase 236): un profilo YouTube senza nome si legge «Profilo sconosciuto» o «Altro profilo di X»; mai l'id grezzo, né nelle chip dell'anteprima (campo e valore o operatore, mai l'id del dispositivo).
- **Le chip dell'anteprima stanno su `surface2` con testo normale** (contrasto); il frammento `CASE WHEN` per scheda viene da `toSql()`, non dalla regola «Avanzate».
- **Testate con `color: cc.bg`** coprono l'immagine di sfondo del tema (F-26): una testata non dipinge un colore opaco e non è flottante: ricresce solo quando la lista torna in cima (D-705), così nessuna riga le passa sotto. Un `Colors.transparent` fisso su `Scaffold`/`SliverAppBar` invece toglie lo sfondo nei temi senza immagine: si lascia il colore del tema.
- **Intestazioni fisse sopra lo sfondo (D-1445)**: restano trasparenti, e ogni sliver che le segue passa da `clipUnderPinned` (o `SliverClipRect`), che lo ritaglia al bordo basso dell'intestazione: una schermata nuova con `PageSearchSliver`, `SliverAppBar` fisso o `PinnedHeaderSliver` lo deve fare. Mai su un'intestazione che si restringe (calendario di Cronologia): le taglierebbe la cima. La riga fissa che compare senza spostare la lista (stili di un genere) è `PinnedOverlaySliver`, primo sliver.
- **Un `TextScaler` su misura deve avere `==` e `hashCode`.** Senza, ogni rebuild passa a `MediaQuery` un valore «diverso» e ogni `Text` rifà il layout (Pallino schede dal 3 % al 12 % sul Mi A3, fase 40). Vale per ogni valore in `MediaQuery`, `Theme` o `InheritedWidget`.
- **`IndexedStack`/`Offstage` non fermano i ticker** delle schede nascoste: la rotella dell'`ActivityButton` girava fuori schermo (~100 frame/s a schermo fermo). Per questo `TickerMode` e un `RepaintBoundary` sulla rotella. Effetto: le animazioni d'ingresso di una scheda partono quando la si apre (nei test servono un paio di `pump` dopo il tocco).
- **Le notifiche di scroll dei fogli e delle route sopra la shell non arrivano a un listener in `AppShell`**: ciò che deve vedere ogni scroll sta in `MaterialApp.builder`, sopra il Navigator.
- **`Semantics(excludeSemantics: true)` toglie anche il tocco del figlio**: dai al `Semantics` lo stesso `onTap` e `onLongPress` (`uiautomator dump` lo mostra `clickable="false"`).
- **`SemanticsData.hasFlag` è deprecato**: `flutter analyze` dà un info che fa fallire il check; usa `getSemanticsData().flagsCollection.<flag>`.
- **`MarqueeText` e `pumpAndSettle`**: un titolo lungo scorre in un ciclo infinito, quindi un test con un brano dal titolo lungo in riproduzione va in timeout. Usa `pump(durata)`.
- **Snackbar e `pumpAndSettle` (D-541)**: l'anello si anima per tutta la durata, quindi `pumpAndSettle` dopo un avviso aspetta 3–8 s e un `expect` sul testo fallisce. Dopo un avviso: `await tester.pump(); await tester.pump(const Duration(milliseconds: 600));`.
- **Il riquadro del video karaoke in `loading` ha un `CircularProgressIndicator`**: `pumpAndSettle` va in timeout, usa `pump(durata)`.
- **Lo schermo intero del video cambia orientamento e barre solo su Android** e li ripristina in `dispose` (verticale, barre visibili, senza forzare edge-to-edge); si chiude da solo se il video va a `none` o `failed`.
- **Il filtro di Cerca ha quattro blocchi** (`SourceFilter`): i primi tre guardano le righe presenti, il quarto fa una richiesta nuova; la riga dei blocchi resta anche senza risultati dopo una scelta (`_filterTouched`).
- **Un `StreamProvider<void>` non notifica oltre il primo evento**: emetti un contatore `int`.
- **Un `ref.listen` su uno stato che emette due valori di fila** vede solo l'ultimo; e un provider derivato letto dentro il listener può avere ancora il valore vecchio: leggi la fonte diretta.
- **Un `FutureProvider` di Riverpod 3 ritenta da solo fino a 10 volte** (backoff 200 ms…6,4 s) su ogni eccezione che non sia `Error`: un provider che spende budget prima della richiesta lo consuma a ogni tentativo. I provider di rete del catalogo hanno `retry: (_, _) => null`.
- **Un debounce che si riavvia a ogni evento non scatta mai** se le scritture continuano: per «al più ogni N ms» il timer non si riavvia (`debounce ??= Timer(...)`).
- **Toccando gli ARB**, `test/l10n` va nei test mirati: francese e portoghese vogliono l'apostrofo `’` (quello dritto è un escape ICU) e una stringa uguale all'italiano (per esempio «No») va in `_sameAsItalian` di `arb_test.dart`. `flutter test -d linux` rigenera `app_localizations*.dart`: non committarli a metà.
- **Niente ` · `, `•`, `→`, `▾` nei letterali di `lib/`** (lo vieta `no_separator_literals_test.dart`, che i test mirati di solito non includono): usa `', '`.
- **Mai `dart format` su una cartella o su file che non hai toccato**: il progetto non è tutto formattato (un `dart format lib` ha toccato 481 file). Solo sui file del proprio diff, a larghezza 80 (non 120); se il formatter spezza un `if` senza graffe, aggiungi le graffe (`curly_braces_in_flow_control_structures`).
- **I test con `implements PlayerController` e `noSuchMethod`** rispondono `null` anche ai campi nuovi: un `ValueNotifier` aggiunto al controller rompe i test UI che aprono il foglio della coda. Aggiungi il campo agli spy.
- **Prima di correggere un «bug» trovato a mano, cerca in `docs/decisioni.md`**: «✕ di Ricerca chiude la tastiera» era D-155.

- **Pannelli del player (fase 248)**: `StreamCardsWait` e `QueueSheet` restano montati in un posto fisso anche al cambio di scheda (`player_panels.dart`): rimontata, l'attesa dello stream riparte da capo (20 s) e la coda perde scorrimento e trascinamento.
- **I controlli del player non importano `player_panels.dart`** (ciclo di import): ricevono la callback, l'enum sta in `panel_ids.dart`.
- **Il player non importa le pagine dei podcast né `track_actions` dai file `episode_*`** (stesso ciclo): menu ⋮, azioni di un episodio e «Vai al podcast» passano da `episodeLinksProvider` (`episode_links.dart`), riempito in `main.dart` e da `EpisodeFixture` nei test.
- **`showCcSheet` sul desktop largo è un dialogo**: ciò che presume il foglio (maniglia, altezza) va provato anche lì.
- **I pannelli vanno provati a 800×360** (orizzontale, barra di stato 24): con l'involucro intero al testo non resta spazio.
- **Barre, frame sotto un foglio (fase 249)**: `SpectrumBars` non usa un `Ticker` (chiederebbe un frame a ogni vsync): un `Timer` singolo chiede il frame successivo, circa 30 al secondo. Un foglio o un dialogo sopra il player lascia `TickerMode` acceso, quindi si ferma guardando `ModalRoute.isCurrentOf`; `TickerMode` spento va letto in `build`. Si ferma anche con l'app `hidden`, `paused` o `detached`; `inactive` no.
- **Tema con sfondo nuovo** (formato v2, [Sfondi](#sfondi-fase-253)): un `kind` sconosciuto si dipinge a tinta unita ma si riscrive com’era (`rawKind`). Non normalizzarlo al salvataggio: chi ha una versione più vecchia perderebbe lo sfondo.
- **Voce delle Impostazioni fuori dal registro**: non si trova con la ricerca e non conta in «Altre opzioni». Ogni riga passa da `settings/registry/`.


## Statistiche «Il podio» (fase 255)
- **Pagina**: `screens/stats/stats_screen.dart` (periodo, stati) e `stats_podium.dart` (corpo): artista del periodo, tempo, confronto, barre, fatti, artisti, brani, album, ore, «Esclusi». Sotto `kStatsMinPlays` (10) solo tempo, barre e «Brani ascoltati». Due colonne da `CcDims.statsTwoColumns` (720, per la scala del testo) di larghezza del corpo; la colonna sinistra è il 40 %, fra 272 e 400, e la foto grande vi sta quadrata. Durante il cambio periodo il corpo precedente è al 50 % e inerte.
- **Componenti** (`widgets/ranking/`, usati anche da Highlights): `RankingRow` (taglie `m` e `s`, un solo nodo), `ArtistHero` (272, 132 in Home, velo chiaro 0,60), `AlbumGrid`, `BigTime`.
- **Tocchi** (`stats_actions.dart`): artista e album aprono la loro pagina, un brano suona la classifica da lì saltando i brani non più caricabili; ciò che non è più in libreria non è toccabile; `openOnce` apre una pagina sola al doppio tocco. «Mostra tutti» (`stats_full_list_screen.dart`, 10 righe) compare solo se la pagina ne lascia fuori.
- **Barre**: dietro, al massimo tre linee di scala con etichetta (`statsScale`); tocco, trascinamento o i due pulsanti; la riga sotto dice giorno («(oggi)» per oggi) e tempo; «Vedi i dati come tabella» è l’alternativa accessibile.

## File e `build` grandi (fase 209, D-873)
- Un file in `lib/ui` sta sotto le 600 righe e un `build` sotto le 150 (rule `size`/`build` di `test/architecture/ratchet_test.dart`; le eccezioni restano in `ratchet_exceptions.txt` e possono solo calare).
- I pezzi di un `build` diventano widget in file fratelli o in una cartella con lo stesso nome del file (`daylist_settings/`, `track_actions/`, `track_row/`, `playlist_detail/`). Il file originale resta il **barrel**: ri-esporta (`export`) ciò che i chiamanti già importano, così nessun chiamante cambia.
- Nessun cambio di comportamento o di aspetto: i golden si confrontano, non si rigenerano.
- `ref.watch(settingsProvider.select(...))` solo sui campi usati (un record con nome per più campi: `select((c) => (a: c.a, b: c.b))`), non l'intero `settingsProvider`.
- Le Impostazioni si costruiscono dal registro (`settings/registry/`, una `SettingsEntry` per riga: pagina, schermata avanzata, sezione, piattaforma, flavor, `shown` quando la riga può non avere nulla da mostrare). Una voce nuova = una riga in `entries_<pagina>.dart` con il suo id: `SettingsPageView(page, advanced:)` fa il resto, e «Altre opzioni» conta e nomina solo le righe visibili. Le schermate non importano il registro (ciclo di import, ratchet): leggono `settingsEntriesProvider`, riempito in `main.dart` e nell'`Harness` dei test; `settingsContextProvider` dice piattaforma e flavor. I tile condivisi importano `settings_group.dart`, non `settings_pages.dart`. Una riga spenta dice perché (F-1630, F-1636). L'albero è fissato da `test/ui/settings_pages_snapshot_test.dart`.
- Look «Schede» (fase 256.6, `impostazioni.html` variante B): indice a schede (`settings_index_cards.dart`, 2 colonne; 1 con testo grande o colonna stretta; sul computer largo 440 da 1000 px, altrimenti 280), Memoria e Registro comprese, riepiloghi in `settings_summaries.dart` (l'indice non avvia mai il conto di Memoria: legge solo ciò che esiste già). Nella pagina ogni sezione è un pannello con titolo (`SettingsGroup`), con le sezioni in cima per saltare (`settings_section_chips.dart`); «Altre opzioni» è il riquadro tratteggiato (`settings_more_box.dart`); le scelte uniche passano da `showSettingsChoice` (`settings_choice_sheet.dart`). Le righe delle Impostazioni non hanno icone.
- Ricerca nelle impostazioni (fase 257): motore puro in `registry/settings_search.dart` (sinonimi `settingsKw*`; le voci cambiate altrove e le schede Memoria e Registro stanno in `settingsSearchExtras`, mai nelle pagine), campo sopra l'indice (testo mai salvato; Esc e Indietro prima lo svuotano), salto con `SettingsPageView(jump:)`: un `SettingsJump` vale una volta sola, `HighlightOnJump` scorre e illumina per 2,7 s.

## Percorsi, conteggi e nomi delle playlist (fase 219)
- **Test di flusso**: `test/ui/flows/flow_NN_*_test.dart` (harness `app_harness.dart`, contatore `test/support/flow_taps.dart`) contano i tocchi e asseriscono il numero dichiarato (suonare dalla libreria 3, aggiungere a playlist 5, creare playlist 3, casuale su tutto 2). Un percorso che cambia aggiorna il numero nello stesso PR.
- **Una sola definizione dei brani**: `libraryCountsProvider` (`TrackRepository.watchCounts`) = righe di libreria con il file presente, divise in elencati e nascosti. `trackCountProvider`, Home e Libreria ne derivano; dove ci sono nascosti il testo dice «(esclusi N nascosti)» (`AppLocalizations.withHiddenNote`). Memoria (spazio su disco) e Controllo libreria (conta anche i file mancanti) tengono il proprio conteggio.
- **Nome playlist mai vuoto**: creazione, rinomina, sincronizzazione e ripristino passano da `playlistNameOrDefault`/`kUnnamedPlaylist` («Senza nome»); una rinomina o un aggiornamento remoto vuoti non cambiano il nome. La UI usa il testo localizzato (`unnamedPlaylist`). Il foglio «Nuova playlist» solo crea; «Aggiungi a playlist» con un brano e nessuna casella spuntata aggiunge con un tocco.

## Decisioni chiave
| ID | Significato |
|---|---|
| [D-20](../decisioni.md) | I golden si rigenerano solo quando un cambio d'aspetto è voluto e scritto nel passo. |
| [D-23](../decisioni.md) | Token di arrivo: colori, `textFaint`, scala di movimento. |
| [D-24](../decisioni.md) | La UI passa solo dai provider; test di architettura. |
| [D-48](../decisioni.md) | Densità compatta solo su desktop. |
| [D-381](../decisioni.md) | Etichette TalkBack dopo il giro sul telefono della fase 83. |
| [D-382](../decisioni.md) | Dissolvenza fra pagine; scheletri solo dopo 150 ms. |
| [D-541](../decisioni.md) | Ogni avviso si chiude da solo e mostra un conto alla rovescia. |

## Telaio delle pagine desktop (fase 157, D-720)
`PageFrame` (`widgets/page_frame.dart`) dà a ogni pagina desktop lo stesso bordo sinistro: contenuto al massimo 1136 px centrato, margine reale 32 px da 1168 px; sotto 840 px non fa nulla. La home desktop è a 5 + 7 colonne con scaffali (`ShelfScroller`); il player desktop ha la barra lineare e Testo/Coda a tutta altezza a destra; il pannello destro dello shell è chiuso di default e ricordato (`sidePanel`, fuori dal backup). Anello di focus: `FocusRing` solo in modalità tastiera; bersagli desktop 36 px (guideline di `a11y_guidelines_test`), telefono 48 dp.

## Schermate della Libreria (fase 264)
Preferiti, Artisti seguiti, Generi, pagina di un genere, Scaricati senza playlist e Tutti i brani: titolo, `PageSearchBar`, `SortBar` (conteggio e «Ordina per»), contenuto; caricamento, errore e vuoto da `AsyncBody`/`EmptyState`, ricerca senza risultati da `NoResultsState` («Cancella ricerca»). La pagina di un genere osserva `genreMixProvider` solo con Casuale+ acceso (chiave: `GenreShuffleKey`, il nome del genere; il player vi scrive i cambi fatti mentre la coda suona): spento, nessuna richiesta di rete (D-1130). La ricerca resta fissa sotto il titolo (`PageSearchSliver`); sotto `CcDims.shortViewport` (per la scala del testo) scorre con la pagina.

## Azioni complete (I-01, I-07, I-06, I-05)
Requisiti R-298…R-314 in [`storico/feature/feature-azioni-complete.md`](../storico/feature/feature-azioni-complete.md). **Nessuna migrazione del DB**, nessuna chiave di impostazioni nuova, nessuna rotta nuova.

**Dove sta il codice.**
- Menu dei risultati online (I-01): `onlineResultActions` (`widgets/track_actions/online_result_actions.dart`) aggiunge a quello che `onlineTrackActions` già mostra «Preferito», «Vai all'album» (solo con `YtResult.albumId`, pagina online di D-70) e «Dettagli» (stesso foglio dei brani in streaming: `widgets/track_details_sheet.dart` mostra le righe secondo il tipo, brano su disco / streaming salvato / risultato non salvato / episodio podcast, e nasconde percorso e dimensione quando non esistono); «Condividi» usa `_shareAction`. Il cuore passa da `TrackOps.favoriteOnline(YtResult)` (`providers/track_ops.dart`): salva la riga `kind` 2 con `LibraryAdd.saveStreamNow` (D-65) e poi mette il cuore; se il file è già su disco (`downloadIndex.containsOnDisk`) il cuore va alla riga del file. `toggleFavorite` non va mai chiamato con id online (R77).
- Selezione mista (I-07): `bulkActions` (`widgets/bulk_actions.dart`) dà a ogni selezione preferiti (`setFavoriteMany`, «Rimuovi» se tutti hanno già il cuore), condividi (`shareTracks`), aggiungi a playlist (`TrackOps.addToPlaylists`, `pickPlaylist`) e coda. «Scarica» filtra i soli brani `kind` 2. `selection_bar.dart` mostra il cuore perché `bulkActions` lo emette. I casi dei brani locali non cambiano (R-314).
- Menu dell'elenco playlist (I-06): `showPlaylistMenu` e `showSmartPlaylistMenu` (`screens/playlists/playlists_screen.dart`) sono un foglio sul telefono (pressione lunga o ⋮) e un menu al puntatore sul desktop; «Elimina» è in rosso (D-157). `renamePlaylistDialog` (`playlist_dialogs.dart`) è il dialogo condiviso con la pagina della playlist.
- Taglio (fase 241, R-381, R-394): la voce «Taglia inizio/fine» del menu ⋮ del brano locale (`track_actions/library_actions.dart`; non per episodi, brani non salvati o con durata ignota) apre `showTrimSheet` (`widgets/trim_sheet.dart`, `showCcSheet`: foglio sul telefono, finestra da 560 px sul desktop): barra `TrimBar` con due maniglie da 48 dp (`trim_handles.dart`; trascinamento al secondo, frecce 1 s, Maiusc 10 s, valori letti dal lettore di schermo; due maniglie sovrapposte si dividono il bersaglio, la sinistra prende l'inizio), passi ±1 s, «Ripristina intero», anteprime di 5 s su un backend a parte (`trim_preview.dart`: il player principale è messo in pausa e restituito alla chiusura o se l'app va in secondo piano). «Salva» rifiuta i punti non validi (`checkTrim`) e mostra l'errore senza chiudere. Dalla modifica brano (`track_edit_dialog.dart`) «Apri editor» (nascosto con durata ignota) parte dai tempi scritti nei campi Inizio/Fine anche se non salvati. Selezione: `bulkActions` aggiunge «Salta inizio/fine…» (`bulk_trim_dialog.dart`; «Applica» attivo solo se un valore è > 0; `trimMany`: una parte a 0 conserva il punto già presente) e «Togli taglio» (`clearTrim`) quando almeno un brano è tagliato.
- Annulla dell'eliminazione (I-05): `providers/playlist_delete_providers.dart` contiene `PlaylistRef`, `PlaylistKind` (normal | smart), `pendingPlaylistDeletesProvider` (`Notifier` in memoria, non autoDispose) e `playlistDeleteDelayProvider` (10 s, iniettabile nei test). `deletePlaylistWithUndo` (`playlist_dialogs.dart`) mostra l'avviso con `showUndoSnack(duration: 10 s)`.

**Flusso dell'eliminazione.** `request` mette la playlist fra le «in attesa» e avvia un `Timer`; **non scrive nulla nel DB**. `playlistsProvider` (`providers/database_providers.dart`) e `smartPlaylistsProvider` (`providers/smart_playlist_providers.dart`) nascondono le playlist in attesa: elenco, foglio «Aggiungi», Libreria e Home la vedono sparire insieme. «Annulla» toglie la voce dalla mappa e ferma il timer: la playlist ricompare identica, perché nessuno l'ha toccata (R-311). Allo scadere `PlaylistOps.delete` / `deleteSmart` scrivono il tombstone come prima. Container chiuso prima dei 10 s → la playlist resta (R-310).

**Invarianti.** Il tombstone di sync nasce solo allo scadere (R-312), mai come cancellazione provvisoria. Il timer non dipende dalla vita dell'avviso: un'altra navigazione o un altro avviso non annullano l'eliminazione. Gli id online (negativi) non arrivano mai a `toggleFavorite` / `setFavorite` (R77).

**Punti di prova.** `test/providers/playlist_delete_providers_test.dart` con timer finto: scadenza → riga e tombstone; «Annulla» → nessun tombstone; container chiuso prima dei 10 s → riga presente. `favoriteOnline` in `test/providers/track_ops_test.dart`; test widget di menu e di selezione mista (2 locali + 2 in streaming).
