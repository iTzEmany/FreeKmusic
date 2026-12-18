# Fase 241 — Taglio: editor e azioni in blocco

## Obiettivo
L'editor del mockup A (foglio con maniglie, ±1 s, anteprima) si apre dal menu del brano e da «Modifica brano»; dalla selezione multipla si applica «Salta inizio/fine…» o «Togli taglio». Fuori: backup, sync, Jam (242).

## Riferimenti
Requisiti: `../feature/feature-taglio.md` R-381, R-382, R-385 (nell'editor), R-394, R-400. Decisioni: D-1071 (aspetto dell'editor) e D-1062…D-1073.
Area: `../architettura/riproduzione-e-coda.md` § «Taglio inizio e fine» (UI, anteprima su backend separato), `../architettura/ui-e-design.md` (token, bersagli ≥ 48 dp, contrasto, nessun numero letterale). Rischio R145.
Codice: `lib/ui/widgets/track_actions/menu.dart:157`, `lib/ui/widgets/bulk_actions.dart:41`, `lib/ui/screens/track_edit_dialog.dart`, `lib/ui/widgets/seek_bar.dart` (stile della barra), repository di 240.1.
**Specifica visiva**: `../mockups/taglio/a-foglio.html` (editor, stato d'errore, desktop come finestra centrata da 560 px, selezione multipla).

## Task
- [x] 241.1 `TrimSheet` e maniglie accessibili
  - File: nuovo `lib/ui/widgets/trim_sheet.dart` (+ `trim_handles.dart` se il build supera ~120 righe), voce «Taglia inizio/fine» in `menu.dart` (non sugli episodi), tasto «Apri editor» in `track_edit_dialog.dart`, ARB; test `test/ui/trim_sheet_test.dart`, `test/ui/tap_targets_test.dart`, `test/ui/a11y_guidelines_test.dart`.
  - Passi: 1) barra intera, maniglie, tempi, «Durata», ±1 s, «Ripristina intero», «Annulla», «Salva» spento con errore (mockup); 2) azioni semantiche ±1 s e valore letto come tempo; frecce 1 s, Maiusc+frecce 10 s su desktop; 3) foglio su telefono, finestra centrata su desktop.
  - Comando mirato: `flutter test test/ui/trim_sheet_test.dart test/ui/tap_targets_test.dart test/ui/a11y_guidelines_test.dart test/ui/track_actions_test.dart` + `flutter analyze`
  - Fatto quando: i criteri di R-381 e R-400 sono verdi.
- [x] 241.2 Anteprima su backend separato
  - File: `trim_sheet.dart` (o `trim_preview.dart`), fabbrica di un `AudioBackend` non registrato in `audio_service`; test `test/ui/trim_preview_test.dart` con backend finti.
  - Passi: 1) «Ascolta dall'inizio» = [inizio, inizio + 5 s], «Ascolta la fine» = [fine − 5 s, fine]; 2) il lettore principale va in pausa e resta dov'era; 3) backend chiuso alla chiusura del foglio; nessuna voce di cronologia, coda invariata.
  - Comando mirato: `flutter test test/ui/trim_preview_test.dart` + `flutter analyze`
  - Fatto quando: il criterio di R-382 è verde e coda/cronologia restano invariate nel test (R145).
- [x] 241.3 «Salta inizio/fine…» e «Togli taglio» in blocco
  - File: `bulk_actions.dart`, dialogo nuovo (mockup), repository di 240.1 (operazione in blocco fuori dal thread UI), ARB; test `test/ui/bulk_trim_test.dart`.
  - Passi: 1) N e M secondi uguali per tutti; 2) brani sotto i 5 s ed episodi saltati; 3) messaggio «X tagliati, Y saltati» con `showMsg`.
  - Comando mirato: `flutter test test/ui/bulk_trim_test.dart test/ui/track_row_selection_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: il criterio di R-394 è verde.

## Criteri di fine fase
Comandi mirati verdi, `flutter analyze` pulito, CI verde, editor uguale al mockup A nei punti elencati.

## Tocca a te
Sul Redmi: aprire l'editor da un brano, trascinare le maniglie, provare le anteprime e le frecce su Linux.

## Note di deviazione
- 241.1/241.2: foglio in `trim_sheet.dart`, barra e maniglie in `trim_handles.dart`, anteprima in `trim_preview.dart` (backend da `previewBackendFactoryProvider`, non registrato in audio_service). Il foglio usa `showCcSheet` (dialogo centrato ≤ 560 px su desktop largo). La barra lascia mezza maniglia (24 dp) a ogni estremo per tenere il bersaglio da 48 dp dentro il suo riquadro. Trascinamento arrotondato al secondo.
- Anteprima solo per brani con file (non per le righe `kStreamKind`): i pulsanti «Ascolta…» non compaiono per quelli in streaming.
- Voce di menu solo con id > 0 e durata nota (> 0). Il pulsante «Apri editor» in «Modifica brano» salva da solo e poi ricarica i campi Inizio/Fine.
- Le verifiche di tap target e etichette (R-400) stanno in `trim_sheet_test.dart` (guideline sul foglio aperto), non in `tap_targets_test.dart` / `a11y_guidelines_test.dart`, che coprono le schermate principali.
- 241.3: dialogo in `bulk_trim_dialog.dart` (due campi in secondi, semplice AlertDialog: il mockup copre solo il foglio). Operazione `TrackWriteRepository.trimMany` (una transazione, il DB di drift gira già fuori dal thread UI); sostituisce un taglio esistente; episodi, durata ignota e risultati < 5 s contano come «saltati». «Togli taglio» compare solo se almeno un brano selezionato è tagliato; riusa `clearTrim`.
