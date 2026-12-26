# Fase 257 — Impostazioni: ricerca e salto alla voce

## Obiettivo
Un campo «Cerca nelle impostazioni» in cima all'indice trova le voci per nome, per sinonimo (nelle 6 lingue), per pagina e sezione. Un tocco su un risultato apre la pagina (e la schermata «Altre opzioni» se serve), scorre alla voce e la illumina. La ricerca trova anche le impostazioni che si cambiano solo altrove (velocità, ordinamento, traslitterazione). Restano fuori: la struttura delle pagine (fase 256) e la ricerca nel resto dell'app.

## Riferimenti
Chiude F-1620, F-1621, F-1623, F-1624. Piano: `../refactor/giro-natale/analisi.md` (Impostazioni e testi, «Rete» n. 10); sinonimi di partenza: colonna «Sinonimi (ricerca)» di `../refactor/giro-natale/impostazioni.md`.
Decisioni: «Impostazioni: ricerca (giro-natale)» (sinonimi in ARB, registro unico con test, trova anche velocità, ordinamento e traslitterazione), «Impostazioni: albero (giro-natale)», «Mockup approvati (giro-natale)» (B «Schede»), «Vincoli di giro-natale».
Mockup: `docs/storico/refactor/giro-natale/mockup/impostazioni.html` **variante B**: campo in cima all'indice, risultati raggruppati per pagina con «Pagina › Sezione», stato «Niente trovato» con 3 parole proposte, tocco = apri, scorri, illumina (2,7 s; con Animazioni ridotte senza scorrimento animato), computer con indice sempre a sinistra. Le funzioni `search` e `highlight` del file mostrano punteggi e confronto dei termini.
Codice: `lib/core/text_utils.dart:51` (`searchFold`) e `:89` (`filterByText`, con `Expando` dei campi già normalizzati, D-500); registro e pagine della fase 256 (`lib/ui/screens/settings/registry/`, `settings_screen.dart`, `settings_pages.dart`); `lib/ui/screens/share/sync_setting_labels.dart:15` (le chiavi sincronizzate: senza voce in Impostazioni sono `romanization`, `librarySort`, `librarySortAscending`, `playbackSpeed`); `lib/ui/screens/lyrics/lyrics_menu.dart` (traslitterazione), `lib/ui/screens/library/library_screen.dart` (ordinamento), `lib/ui/screens/now_playing/now_playing_controls.dart` (velocità); `lib/ui/widgets/eq_preset_chips.dart:82` (esempio di `Scrollable.ensureVisible`); `test/l10n/glossary_test.dart:7-19` (vieta «PC», «LAN»); `scripts/arb_add.py`; `lib/core/platform.dart:19` (`debugIsDesktopOverride`). Area: `../../architettura/ui-e-design.md`.
Regole: errori con `AppLog`; testi nelle 6 lingue con `scripts/arb_add.py`; file ≤ 600 righe e `build` ≤ 150; contrasto ≥ 4,5:1 (anche del testo evidenziato); bersagli ≥ 48 dp; testo al 200 %; nessun timer vero nei test (`fake_async`); nessuna impostazione cambia valore: la ricerca non scrive nulla.

## Task
- [x] 257.1 Sinonimi nei file di lingua (F-1623)
  - File: `lib/l10n/app_*.arb` (6 file) con `scripts/arb_add.py`, `test/l10n/glossary_test.dart`, `test/l10n/arb_test.dart`.
  - Passi: 1) una chiave `settingsKw<Id>` per ogni voce del registro (id come in `impostazioni.md`, es. `settingsKwA1`) più `settingsKwMemory` (spazio, giga, pulizia, svuota), `settingsKwLog` (errori, attività, storico), `settingsKwRomanization`, `settingsKwLibrarySort`, `settingsKwPlaybackSpeed`: valore = parole separate da spazio, almeno una, **solo parole che l'utente scrive davvero** (in italiano si parte dalla colonna «Sinonimi» del documento; nelle altre 5 lingue si traducono con le parole d'uso, non alla lettera); 2) il glossario resta com'è per tutti i testi tranne le chiavi `settingsKw*`, dove «PC», «LAN», «computer», «song» sono ammessi: l'eccezione è scritta nel test con un commento; 3) 3 parole proposte per «Niente trovato» (`settingsSearchTry1..3`: «tema», «cuffie», «dati mobili» e le equivalenti); 4) testi del campo e degli stati: «Cerca nelle impostazioni», «Niente trovato per «{q}»», «{n} risultati» (plurale), «Si cambia da: {dove}».
  - Comando mirato: `flutter gen-l10n && flutter test test/l10n` + `python3 scripts/arb_unused.py`
  - Fatto quando: 6 lingue in parità, nessuna chiave inutilizzata, glossario verde, ogni voce del registro ha una chiave `settingsKw`.
- [x] 257.2 Motore di ricerca (F-1620)
  - File: nuovo `lib/ui/screens/settings/registry/settings_search.dart` (puro, nessun widget), `test/ui/settings_search_test.dart`.
  - Passi: 1) `searchSettings(String q, List<SettingsEntry> entries, AppLocalizations l, SettingsContext ctx)`: termini separati da spazio, tutti devono trovare qualcosa; ogni campo si confronta con `searchFold` (maiuscole, accenti e simboli ignorati); 2) punteggio per termine: parola del titolo che inizia con il termine 4; termine dentro il titolo (≥ 3 lettere) 3; sinonimo 2; pagina, sezione, schermata «Altre opzioni» e sottotitolo 1; i termini di 1-2 lettere valgono solo come inizio di parola; 3) si cercano solo voci visibili per piattaforma e flavor del contesto; 4) ordine: punteggio, poi ordine del registro; 5) i campi normalizzati si calcolano una volta per lingua (come `_haystacks`), non a ogni tasto; 6) lettere evidenziate nel titolo solo se la normalizzazione non cambia la lunghezza; altrimenti titolo intero.
  - Comando mirato: `flutter test test/ui/settings_search_test.dart` + `flutter analyze`
  - Fatto quando: per ogni voce e per ogni sinonimo ARB nelle 6 lingue la ricerca di quel sinonimo restituisce quella voce; «cuffie», «pc», «caratteri», «giga» danno i risultati del mockup (con `debugIsDesktopOverride` per «pc»); «televisore» non dà nulla; 0 risultati con piattaforma sbagliata.
- [x] 257.3 Campo e risultati nell'indice (F-1620)
  - File: nuovi `settings_search_field.dart` e `settings_search_results.dart`, `settings_screen.dart`, `test/ui/settings_search_ui_test.dart`.
  - Passi: 1) il campo è lo stile «ricerca a pillola» (`searchInputDecoration` della fase 254) in cima all'indice; con testo vuoto si vede l'indice a schede, con testo i risultati; 2) risultati raggruppati per pagina: titolo, riga «Pagina › Sezione» (e la schermata «Altre opzioni» se c'è), righe ≥ 48 dp, un solo nodo Semantics per riga, «N risultati» annunciato ai lettori di schermo; 3) niente trovato: messaggio e 3 parole proposte (chip che riempiono il campo); 4) computer: il campo sta sopra l'elenco di sinistra e un risultato cambia solo la pagina a destra; 5) il testo digitato non si salva.
  - Comando mirato: `flutter test test/ui/settings_search_ui_test.dart test/ui/settings_index_test.dart test/ui/text_scale_2x_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: stati vuoto, risultati, niente trovato e chiaro/scuro provati; a scala 2,0 nessun overflow.
- [x] 257.4 Salto alla voce e lampo (F-1621)
  - File: `settings_pages.dart` (`SettingsPageView`), nuovo `settings_jump.dart` (provider del salto + involucro `HighlightOnJump`), `test/ui/settings_jump_test.dart`.
  - Passi: 1) il corpo di pagina passa da `ListView` a `SingleChildScrollView` con `Column` (poche decine di righe: così ogni voce ha un contesto da far scorrere); ogni voce porta la sua `GlobalKey` e la chiave `setting-<id>`; 2) un tocco sul risultato imposta il salto, apre la pagina e la schermata AV se serve, a fine primo fotogramma `Scrollable.ensureVisible(alignment: 0,4)` in 300 ms; con Animazioni ridotte o `disableAnimations` senza scorrimento animato; 3) la voce prende per 2,7 s un fondo in accento al 18 %, senza dissolvenza con Animazioni ridotte; il timer si annulla in `dispose`; 4) se la voce non è costruita (AV5 con dati mobili acceso) si illumina la nota in cima; 5) tornare indietro e riaprire la pagina non ripete il salto.
  - Comando mirato: `flutter test test/ui/settings_jump_test.dart test/ui/settings_search_ui_test.dart` + `flutter analyze`
  - Fatto quando: da un risultato in AV9 o in una pagina lunga la voce è visibile e illuminata dopo il primo fotogramma, per 2,7 s (orologio finto); con Animazioni ridotte nessuna animazione.
- [x] 257.5 Impostazioni che si cambiano altrove (F-1624)
  - File: `settings_registry.dart` (voci «scorciatoia»), `settings_search_results.dart`, ARB (`settingsShortcutRomanization`…), `test/ui/settings_search_ui_test.dart`.
  - Passi: 1) quattro voci in sola ricerca: traslitterazione (apre i Testi del brano in corso), velocità di riproduzione (apre il player), ordinamento e verso della libreria (apre la scheda Libreria; se il refactor della Libreria è già fatto, la schermata dove sta «Ordina per»); in più «Memoria» e «Registro» si trovano per nome e sinonimo e aprono la loro schermata; 2) il risultato mostra «Si cambia da: …» invece di «Pagina › Sezione»; se non c'è un brano in corso per i Testi o il player, compare un avviso breve («Apri un brano per cambiarla») e non si naviga; 3) nessuna di queste voci compare nelle pagine né negli id `setting-*`; `sync_setting_labels.dart` resta invariato.
  - Comando mirato: `flutter test test/ui/settings_search_ui_test.dart test/ui/settings_registry_test.dart` + `flutter analyze`
  - Fatto quando: «traslitterazione», «velocità» e «ordine» portano al punto d'uso; «memoria» e «registro» aprono la loro schermata; senza brano compare l'avviso.

## Criteri di fine fase
`flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/ui/theme_contrast_test.dart test/ui/text_scale_2x_test.dart`; `flutter test test/ui/settings_registry_test.dart test/ui/settings_pages_snapshot_test.dart test/data/settings_roundtrip_test.dart`; CI verde.

## Tocca a te
Provare sul Redmi tre ricerche vere («cuffie», «giga», «velocità») e dire se manca una parola che useresti.

## Note di deviazione

- 257.2: i sottotitoli non sono nel modello delle voci, quindi non si cercano (li coprono i sinonimi). I titoli di pagina, pannello e «Altre opzioni» sono ora in `registry/settings_titles.dart`.
- 257.1: le 3 parole proposte non trovano tutte qualcosa su ogni piattaforma («cuffie» e «dati mobili» sono voci solo Android): l'interfaccia mostra solo quelle con risultati.
- 257.3: le voci «fuori dalle pagine» stanno in fondo ai risultati, in un pannello senza titolo. Il testo cercato si perde lasciando la scheda Impostazioni (come le pagine aperte dentro), quindi anche dopo il risultato «Ordina per», che apre la Libreria.
- 257.4: niente provider né `GlobalKey`: il salto è un parametro (`SettingsPageView.jump`) e scorre il contesto dell'involucro. Il corpo era già uno `SingleChildScrollView` (256). La dissolvenza dura `CcMotion.page` (320 ms), come lo scorrimento.
- 257.4: sul computer un risultato in «Altre opzioni» si apre nella colonna di destra, con la freccia; la riga «Altre opzioni» della pagina apre ancora sopra tutto, come prima.
- 257.5: le voci erano già in `settingsSearchExtras` (257.2), non in `settings_registry.dart`. La traslitterazione apre il foglio dei pannelli sui Testi anche sul computer (la colonna laterale salverebbe una preferenza). `_openPlayer` è diventata `openPlayer`.
- 257.2: un risultato trovato per sinonimo lo dice su una riga sua («Trovato come «giga»»), come nel mockup.
- Il fondo del lampo è al 14 %, non al 18 %: con il 18 % il testo in accento scendeva sotto 4,5:1.

## Misure e scostamenti
- Prova sul Redmi (0 brani, italiano): 9 ricerche sensate, salto e lampo in una pagina lunga, in «Altre opzioni» e a fine pagina, ritorno con il testo ancora scritto, tastiera, testo «Grande», tema chiaro e sfondo a colori. Risultati a ogni lettera.
- Da un risultato in «Altre opzioni» servono due «Indietro» per tornare ai risultati: la pagina resta sotto, come aprendola a mano.
- Non provati su un dispositivo: computer, le altre 5 lingue, TalkBack, «Rimuovi animazioni» di Android (provato l'interruttore dell'app).
