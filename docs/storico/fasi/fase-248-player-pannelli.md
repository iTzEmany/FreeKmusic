# Fase 248 — Player: bordo del testo e pannelli a foglio

## Obiettivo
Nel player del telefono si vede solo il bordo della scheda «Testo» (26 dp; sotto 560 dp di altezza nessun bordo) e testo, curiosità, crediti e coda stanno in un solo involucro `PanelShell`: un foglio che sale dal basso con le quattro schede in basso (sul desktop, pannello a destra largo 520/400). Restano fuori le barre «Corona» (fase 249) e il player della Jam (fase 250).

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` (§ 10, 11, «Contenuto dei pannelli», «Rete» punto 4). Chiude F-1573, F-1574, F-1575, F-1576, F-1577, F-1578, F-1579, F-1580, F-1581, F-1582, F-1583, F-1584.
Decisioni: «Player: testo, pannelli (giro-natale)», «Mockup approvati (giro-natale)», «Vincoli di giro-natale (giro-natale)», «Limite di consumo (giro-natale)»; D-20 (golden desktop da rigenerare), D-873 (file ≤ 600 righe, `build` ≤ 150).
Specifica visiva: `docs/storico/refactor/giro-natale/mockup/player-scelto.html` (§ 1 Player, § 3 I quattro pannelli, «Stati dei pannelli», § 4 Desktop). Il bordo vale 26 dp (l'analisi diceva 20-24: vale il mockup).
Codice: `lib/ui/screens/now_playing/now_playing_screen.dart` (`_lyricsPeek:372`, `_minPlayerHeight:375`, ramo `wide:289-326`, `_cards:225`), `now_playing_player.dart:218` (tetto copertina `min(460, h·0,36)`), `now_playing_cards.dart` (`NpCard:35`, InkWell `:54`, `LyricsCard:78`, `UpNextCard:324`), `credits_card.dart:60-94`, `now_playing_curiosity.dart:96-100`, `queue_sheet.dart` (`QueueSheet:50`, 452 righe), `queue_headers.dart` (`_BlockHeader:25`, `_SimilarHeader:74`, `_QueueTitleRow:126`), `widgets/track_row/tail.dart:125-135`, `widgets/section_header.dart`, `screens/lyrics/lyrics_view.dart:300`, `lyrics_screen.dart`, `proposal_card.dart`, `stream_cards_wait.dart`. Area: `../../architettura/ui-e-design.md`, `riproduzione-e-coda.md`.
Rete: la fase 243 ha scritto `now_playing_layout_characterization_test.dart`; qui si ribaltano le righe elencate nei task (non si riscrive il test).
Regole di fase: nessun cambio di dati salvati né schema; nessuna dipendenza nuova; testi solo via `python3 scripts/arb_add.py` nelle 6 lingue + `flutter gen-l10n`; errori con `AppLog`; bersagli ≥ 48 dp, prova a testo 200 % e con «Riduci animazioni» (`MediaQuery.disableAnimationsOf`: niente rimbalzo né animazioni del foglio oltre il necessario); nessun timer periodico nuovo; file ≤ 600 righe, `build` ≤ 150.

## Task
- [x] 248.1 Involucro `PanelShell` e stati
  - File: crea `lib/ui/widgets/panel_shell.dart`, `test/ui/panel_shell_test.dart`; ARB.
  - Passi: 1. Widget con maniglia, testata (titolo + riga di sotto + «Chiudi», `Semantics(header: true)`), barra azioni, corpo che scorre, schede in basso (icona sopra, etichetta sotto 12 sp con «…», 4 dp d'aria a 360 dp). 2. Due livelli di titolo (sezione, sotto-sezione) e `PanelState` (caricamento, vuoto, errore con «Riprova»; `role=status/alert` come nel mockup). 3. Il vuoto tra elementi lo mette solo il contenitore (`Column(spacing:)`, F-1578). 4. Variante `docked` (desktop: niente maniglia).
  - Comando mirato: `flutter test test/ui/panel_shell_test.dart test/ui/architecture_test.dart && flutter analyze`
  - Fatto quando: il test verifica testata con `header: true`, 4 schede ≥ 48 dp, stati, testo 200 % senza overflow a 360 dp.
- [x] 248.2 Foglio con le quattro schede (telefono) e pannello laterale (desktop)
  - File: crea `lib/ui/screens/now_playing/player_panels.dart`; modifica `now_playing_screen.dart`, `now_playing_cards.dart`.
  - Passi: 1. Foglio a bottom sheet (`showCcSheet`) che lascia 36 dp di player sopra; cambiare scheda non chiude il foglio. 2. Si chiude con maniglia o testata trascinata, tocco fuori, «Chiudi», Indietro. 3. Dal bordo del testo o da «Coda» si apre sulla scheda giusta. 4. Desktop (`wide`): il `ListView` di `_cards` diventa `PanelShell(docked)` largo 520 (≥ 1100 dp) o 400, stesse schede. 5. `ProposalCard` (senza posto nel mockup) va in cima alla scheda Curiosità, solo se c'è una proposta aperta; `StreamCardsWait` resta come stato di caricamento dentro il pannello. 6. `UpNextCard` esce dal player (la coda è nel foglio).
  - Comando mirato: `flutter test test/ui/now_playing_test.dart test/ui/now_playing_stream_cards_test.dart test/ui/now_playing_reduce_motion_test.dart`
  - Fatto quando: i test passano aggiornati e un test nuovo apre il foglio, cambia scheda e lo chiude nei 4 modi.
- [x] 248.3 Bordo del testo e tetto della copertina (F-1573, F-1574, F-1575)
  - File: `now_playing_screen.dart`, `now_playing_player.dart`, `now_playing_cards.dart`.
  - Passi: 1. `_lyricsPeek` = costante 26 dp se l'altezza ≥ 560 dp, 0 sotto (si scorre; `_minPlayerHeight` invariato); desktop invariato. 2. Bersaglio del bordo 48 dp: 26 visibili in basso più 22 trasparenti sopra, nello spazio che il layout riserva sotto i controlli. 3. Tetto copertina da `h·0,36` a `h·0,42`, poi misura a 640 e 800 dp e correggi la quota. 4. Maniglia 32×4 sul bordo, `Semantics(hint)` che dice di toccare o trascinare in su; tocco e trascinamento in su aprono il foglio sul Testo.
  - Comando mirato: `flutter test test/ui/now_playing_test.dart test/ui/now_playing_contrast_test.dart` (ribalta le righe «peek ≈105/≈32/0» e «tetto 0,36» del test di caratterizzazione)
  - Fatto quando: a 360×640, 411×800 e desktop l'altezza del bordo è 26/26/— (0 sotto 560) e il test lo afferma.
- [x] 248.4 Scheda Testo con «Cerca testo» a un tocco (F-1582)
  - File: `lyrics_view.dart`, `lyrics_screen.dart`, `now_playing_cards.dart`; `test/ui/lyrics_view_test.dart`, `lyrics_screen_test.dart`, `lyrics_card_test.dart`.
  - Passi: 1. Il corpo del pannello riusa `LyricsView` (riga attuale, traslitterazione e traduzione sotto, menu «Altro», traduci solo Android, karaoke). 2. Stati vuoto / ricerca in corso (con «Annulla») / errore («Riprova») / strumentale / senza sincronia nel pannello, non più snackbar `serviceUnavailable`. 3. «Cerca testo» parte dal pannello. 4. `lyrics_screen.dart` si toglie se resta senza chiamanti (`rg LyricsScreen`).
  - Comando mirato: `flutter test test/ui/lyrics_view_test.dart test/ui/lyrics_screen_test.dart test/ui/lyrics_card_test.dart test/ui/lyrics_translate_test.dart`
  - Fatto quando: un solo tocco avvia la ricerca e il test vede spinner, errore e risultato nel pannello.
- [x] 248.5 Curiosità e Crediti (F-1577, F-1579, F-1580, F-1584)
  - File: `now_playing_curiosity.dart`, `credits_card.dart` (diventa corpo di pannello), `test/ui/credits_card_test.dart`, `text_scale_2x_test.dart`.
  - Passi: 1. `TextPainter` con `MediaQuery.textScalerOf(context)`: «Mostra tutto» compare anche a 200 %. 2. «Mostra tutto», «Copia link», «Riprova», «Traduci» con `minimumSize` 48 dp (anche con `visualDensity` compatto del desktop). 3. Crediti: righe dettaglio, persone per ruolo (8, poi «Mostra tutti»), stato di caricamento esplicito (scheletri) e «Aggiornamento non riuscito» che lascia i dati salvati; «Aggiorna» solo con l'impostazione. 4. Intestazioni sulle due scale dell'involucro.
  - Comando mirato: `flutter test test/ui/credits_card_test.dart test/ui/text_scale_2x_test.dart test/ui/now_playing_stream_cards_test.dart`
  - Fatto quando: a scala 2,0 «Mostra tutto» c'è e ogni bottone misura ≥ 48×48.
- [x] 248.6 Coda nel foglio (F-1576, F-1577, F-1580, F-1581, F-1583)
  - File: `queue_sheet.dart`, `queue_headers.dart`, `widgets/track_row/tail.dart`; `test/ui/queue_*_test.dart`, `queue_reorder_test.dart`.
  - Passi: 1. Testata della scheda: titolo, conteggio e durata come riga di sotto; «Svuota» (con annulla) e «Suggeriti recenti» come azioni dell'involucro. 2. Sezioni «In riproduzione», «Prossimi in coda» (1-2-3), «Seguono» (con «Casuale»), «Simili a…» con un solo stile di testata (`_BlockHeader`/`_SimilarHeader` diventano uno). 3. Maniglia di riordino 48×48 (il listener copre l'area), esclusa dalla semantica come oggi. 4. Tocco su una riga = `jumpToQueueIndex`. 5. Banner senza rete, coda vuota, scheletri come nel mockup. `queue_sheet.dart` resta ≤ 600 righe (estrai se serve).
  - Comando mirato: `flutter test test/ui/queue_reorder_test.dart test/ui/queue_clear_characterization_test.dart test/ui/queue_incoming_test.dart test/ui/online_queue_row_test.dart test/ui/jam_queue_sheet_test.dart`
  - Fatto quando: maniglia ≥ 48×48 e tap che salta verificati; la coda della Jam non cambia (fase 250).
- [x] 248.7 Golden, documenti, chiusura
  - File: golden `desktop_*_now_playing*` (D-20), `../../architettura/ui-e-design.md`, `riproduzione-e-coda.md`; ARB.
  - Passi: 1. Rigenera i golden con il comando documentato in D-20. 2. Aggiorna i due documenti d'area (involucro, bordo 26 dp, tetto copertina) e le «Trappole». 3. Controlla ARB inutilizzate. 4. Spunta i task.
  - Comando mirato: `flutter analyze && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/architecture/ratchet_test.dart && python3 scripts/arb_unused.py`
  - Fatto quando: tutti verdi e `bash scripts/guardie.sh` pulito.

## Criteri di fine fase
`flutter analyze` 0 problemi; i comandi mirati sopra verdi; `flutter test test/data/performance_stats_test.dart` invariato; nessuna chiave di `AppSettings` toccata; F-1573..F-1584 con «Esito» nell'analisi.

## Tocca a te
Guardare il player sul Redmi (360×800 e a testo grande) e confermare che il bordo e il foglio si leggono bene.

## Note di deviazione

- Foglio unico: `lyrics_screen.dart` (diventa `lyrics_panel.dart`), `showQueueSheet`, `LyricsCard`, `UpNextCard` e `CreditsCard` tolti (D-1167).
- Il bordo si vede intero o non si vede; niente animazione d'invito del mockup (D-1168).
- Aggiunta la forma compatta dei pannelli sotto 420 dp di altezza (D-1169).
- Ricerca del testo, curiosità e aggiornamento dei crediti stanno in provider per brano (D-1170).
- Scarti dal mockup su brano strumentale, coda vuota, conteggi e titoli delle sezioni (D-1171). Le decisioni sono in [`decisioni.md`](../../decisioni.md).
- Foto sul Redmi il 25/12 confrontate con il mockup; corretti tinta dei pannelli, testo e stati centrati, righe dei crediti e della coda, curiosità senza rete.
- Tenuti diversi dal mockup: riga del brano ferma sopra il testo, ⋮ sulla riga in riproduzione della coda (quel brano non si sposta), persone raggruppate per ruolo, barra lineare e riga della qualità nel player, pulsante play con l'accento, «In riproduzione da», margine di 16 dp, avviso «Annulla» comune a tutta l'app (D-541), nessuna lingua nella riga di sotto del Testo.
- Non provati sul telefono: rotazione (l'app lì resta in verticale) e testo al 200 % (il Redmi non lo accetta); coperti dai test. L'ultima occhiata sul Redmi («Tocca a te») resta all'utente.
