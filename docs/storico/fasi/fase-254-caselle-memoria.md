# Fase 254 — Caselle di testo e Memoria

## Obiettivo
Le caselle di testo (nome, titolo, anno, indirizzo…) hanno angoli da 12 e un bordo; solo le ricerche restano a pillola con la lente. In Memoria la dimensione finisce sempre sul bordo destro di ogni riga e le azioni («Svuota», «Apri») stanno sotto la dimensione. Resta fuori: la Libreria (rimandata), qualunque altra schermata. Da dove si apre Memoria cambia nella fase 256 («Barra in basso: Impostazioni al posto di Memoria (giro-natale)»): qui la schermata resta una scheda della barra.

## Riferimenti
Chiude F-1602, F-1603, F-1604, F-1605, F-1606, F-1607. (F-1608, inventario di Statistiche, è della fase 255.) Piano: `../refactor/giro-natale/analisi.md` (§15 Caselle di testo, §16 Memoria, «Rete» n. 8).
Decisioni: «Forma delle caselle di testo (giro-natale)» (12; «cerca o crea playlist» è un nome: 12), «Memoria: azioni sotto la dimensione (giro-natale)» (cambia il mockup `memoria.html` di D-1059), «Mockup approvati (giro-natale)» (solo parti b e c), «Vincoli di giro-natale».
Mockup: `docs/storico/refactor/giro-natale/mockup/libreria-memoria.html` — **solo** parte b «Caselle di testo» (normale, focus 2 dp accento, errore 2 dp con la correzione scritta, disattivato con il motivo; bordi a 3:1) e parte c «Memoria» (colonna destra: dimensione in alto, azione sotto, area da toccare 48 dp con pulsante alto 32; tedesco a 100 % e 200 %). La parte a (Libreria) **non si fa**.
Codice: `lib/ui/theme/app_theme.dart:173-199` (`inputDecorationTheme`, 3 raggi a 999), `tokens.dart:25` (`rCard = 12`) e `:60` (`rPill`), `lib/ui/widgets/cc_search_field.dart:144`; ricerche a mano: `lib/ui/screens/settings/daylist_settings.dart:229-233`, `lib/ui/screens/online/artist_picker_sheet.dart:209-216`, `lib/ui/screens/cleanup/album_merge_dialog.dart:131-137` (la terza casella; le prime due sono nomi), `lib/ui/screens/podcast/podcast_subscribe_sheet.dart:139-146` (la seconda; `:118` è un indirizzo), `lib/ui/widgets/playlist_sheet.dart:261-270` (nome: 12); override da togliere: `report_issue_screen.dart:148,165`, `lib/ui/screens/share/receive_tab.dart:228,240`, `lyrics_editor.dart:190-195`, `lyrics_romanization_editor.dart:165-170`; Memoria: `lib/ui/screens/memory/memory_widgets.dart` (`WeightRow`, `sizeColumnWidth :7`, `trailingSlotWidth :10`, slot `:108-118`), `memory_app_data.dart:70-90` (`_cacheRow`), `memory_screen.dart:277` (chevron formati), `:296-312` (icona «Apri»), `:430`. Area: `../../architettura/ui-e-design.md`.
Regole: contrasto del bordo ≥ 3:1 (`textFaint`, già provato da `theme_contrast_test`) e del testo ≥ 4,5:1 su ogni tema; bersagli ≥ 48 dp; testo al 200 %; file ≤ 600 righe, `build` ≤ 150; testi nelle 6 lingue con `scripts/arb_add.py`; nessuna chiave di preferenza toccata.

## Task
- [x] 254.1 Tema delle caselle e funzione delle ricerche (F-1602, F-1603)
  - File: `app_theme.dart`, nuovo `lib/ui/widgets/search_input_decoration.dart` (`searchInputDecoration(BuildContext, {String? hint, Widget? suffix})`), `cc_search_field.dart`, `test/ui/input_shape_characterization_test.dart` (da ribaltare), `test/ui/cc_search_field_test.dart`.
  - Passi: 1) nel tema: `filled: false`, `border`/`enabledBorder` 1 dp `textFaint`, `focusedBorder` 2 dp accento, `errorBorder`/`focusedErrorBorder` 2 dp `error` e testo d'aiuto in `error`, `disabledBorder` pieno 1 dp tenue con sfondo `surface1` (il tratteggio del mockup non esiste in Flutter: nessun painter su misura); raggio `CcDims.rCard` (12) su tutti; le etichette restano quelle di oggi; 2) `searchInputDecoration` = lo stile di oggi (pillola `rPill`, `filled` su `surface2`, nessun bordo, focus 1,5 dp accento, lente); 3) `CcSearchField` la usa (la variante `bare` non cambia); 4) le 4 ricerche a mano la usano (`daylist_settings`, `artist_picker_sheet`, `album_merge_dialog` solo la ricerca, `podcast_subscribe_sheet` solo la ricerca); `playlist_sheet` e gli altri campi restano sul tema.
  - Comando mirato: `flutter test test/ui/input_shape_characterization_test.dart test/ui/cc_search_field_test.dart test/ui/theme_contrast_test.dart` + `flutter analyze`
  - Fatto quando: il test legge dal tema raggio 12 su tutti gli stati e dalle 5 ricerche raggio 999; i 14 `CcSearchField` e le 4 ricerche a mano restano a pillola; bordo ≥ 3:1 su ogni tema.
- [x] 254.2 Override locali tolti (F-1604)
  - File: i 6 punti elencati sopra, nuovo `test/architecture/input_borders_test.dart`, `test/ui/lyrics_editor_test.dart`.
  - Passi: 1) togliere `OutlineInputBorder()` e i due `_border` (i campi dei testi seguono il tema: bordo visibile anche a riposo); 2) il test legge `lib/ui` e fallisce per ogni `OutlineInputBorder(` fuori da `app_theme.dart` e `search_input_decoration.dart`; 3) rigenerare solo i golden delle schermate con campi che cambiano (D-20), uno per volta: `flutter test --update-goldens test/goldens/<file>`.
  - Comando mirato: `flutter test test/architecture/input_borders_test.dart test/ui/lyrics_editor_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: zero override fuori dal tema; i due editor dei testi e «Segnala un problema» mostrano il nuovo stile.
- [x] 254.3 Colonna destra di Memoria (F-1605, F-1606)
  - File: `memory_widgets.dart`, `memory_app_data.dart` (`_cacheRow`), `memory_screen.dart` (chevron `:277`, icona `:296-312`, `:430`), `test/ui/memory_layout_test.dart`, `test/ui/memory_screen_test.dart` (pinna già `getTopRight`: da ribaltare).
  - Passi: 1) via lo slot finale e `trailingSlotWidth`; la riga è titolo (Expanded) + **una colonna destra** `Column(crossAxisAlignment: end)` = dimensione in alto, `trailing` sotto (se c'è); 2) larghezza della colonna = massimo fra la colonna dimensione (`sizeColumnWidth` × scala testo) e la larghezza del pulsante: la dimensione finisce sempre sul bordo destro, uguale in righe con e senza azione; 3) «Svuota», icona «Apri» e chevron stanno tutti sotto la dimensione; 4) pulsante con altezza visiva 32 dp e area da toccare 48 (`MaterialTapTargetSize.padded`); 5) «Svuota» a 0 byte è spento ma leggibile, come oggi; 6) l'etichetta di lettura dello schermo non cambia.
  - Comando mirato: `flutter test test/ui/memory_layout_test.dart test/ui/memory_screen_test.dart test/ui/memory_ring_test.dart` + `flutter analyze`
  - Fatto quando: in `memory_screen_test` `getTopRight` della dimensione è lo stesso per una riga cache, una riga «Dati dell'app» e una cartella; ogni azione ha area ≥ 48×48.
- [x] 254.4 Testo grande e lingue (F-1607)
  - File: `memory_widgets.dart`, `test/ui/anello_text_scale_test.dart` (`:136`), `test/ui/text_scale_2x_test.dart`.
  - Passi: 1) se lo spazio del titolo scende sotto 120 dp la colonna destra passa **sotto** il titolo, sempre allineata a destra (il titolo va a capo, nulla si taglia); 2) test per «Svuota» in 6 lingue a scala 2,0 su 360 dp, incluso «Esvaziar» (8 lettere): nessun overflow, dimensione sul bordo destro, titolo lungo («Sicherungskopie vor der Wiederherstellung») che va a capo; 3) unire i due casi a 2,0 in un solo file (`anello_text_scale_test`) e togliere il doppione da `text_scale_2x_test`.
  - Comando mirato: `flutter test test/ui/anello_text_scale_test.dart test/ui/text_scale_2x_test.dart test/ui/memory_layout_test.dart` + `flutter analyze`
  - Fatto quando: a 2,0 nessuna eccezione di layout in nessuna delle 6 lingue; i golden Memoria cambiati sono rigenerati e rivisti.

## Criteri di fine fase
`flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/ui/theme_contrast_test.dart test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart`; `flutter test test/ui/library_screen_test.dart test/ui/flows` senza modifiche (la Libreria non cambia); CI verde.

## Tocca a te
Guardare Memoria e un campo di testo sul Redmi, in italiano e con testo grande.

## Note di deviazione

- Fondo della casella disattivata, spazio fra caselle impilate, misure di testo della Memoria e quando la colonna scende: D-1184..D-1187 in [`decisioni.md`](../../decisioni.md).
- Un errore lungo sotto una casella stretta va a capo (fino a 6 righe), non si taglia: trovato con le foto sul Redmi.
- Scarti dal mockup lasciati: niente icone né linee nelle righe della cache; «Arricchimento» resta una nota senza dimensione a destra; la ricerca della Libreria a riposo si distingue poco dal fondo (la Libreria si rifà nelle fasi 259-271).
- La prova sul Redmi è stata fatta da Claude (foto confrontate col mockup); nessuna casella disattivata raggiungibile dal vivo.
