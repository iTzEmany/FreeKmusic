# Fase 234 — Riprendi a ruota

## Obiettivo
Riprendi diventa una ruota: tessere rotonde con anello spezzato dal pallino, si gira trascinando (solo in orizzontale), con frecce ‹ ›, tasti freccia e tocco su una tessera laterale; il titolo dell'elemento al centro è grande sotto la ruota; il centro gira solo se è la coda in riproduzione e `spinCover` è acceso. Gli elementi, il loro ordine e le etichette restano quelli di oggi. Nessun pacchetto nuovo.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1501, F-1502, F-1503, F-1504). Closes F-1501, F-1502, F-1503, F-1504.
Decisioni: «Riprendi, rotazione del centro (giro-dicembre)», «Mockup approvati (giro-dicembre)» (variante A), «Vincoli di giro-dicembre» (ruota scritta a mano), D-725 (Riprendi ad anello aperto: la forma cambia, serve la riga nuova del task 234.7), D-541 (anello della snackbar), D-486 (niente marquee in Home), D-11/FE-069 (`spinCover`).
Codice: `lib/ui/screens/home/resume_rows.dart:31, 51, 221-380` (`_ringBlock`, `_ringItem`, `_core`, `_SlotButton`; costanti :297-298), `lib/ui/widgets/show_msg.dart:87-131` (`_RingPainter`), `lib/ui/widgets/motion.dart:252-330` (`SpinWhilePlaying`), `lib/ui/widgets/ring_progress.dart:414`, `lib/providers/resume_providers.dart:16`, `home_sections.dart:83`, `tokens.dart` (`ccDuration`, `CcTiming`). Area: `../architettura/ui-e-design.md:136-137`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/riprendi.html`, variante A (telefono e desktop con elenco completo a destra).
Rete: `resume_semantics_characterization_test.dart` (230.1), `ring_progress_test.dart`, `resume_rows_test.dart`.

## Task
- [x] 234.1 Painter pubblico dell'anello (F-1502)
  - File: nuovo `lib/ui/widgets/broken_ring_painter.dart` (varco fisso e pallino staccato); `show_msg.dart:131` lo usa al posto di `_RingPainter`; test `test/ui/ring_progress_test.dart`, nuovo `test/ui/broken_ring_painter_test.dart`.
  - Passi: 1) estrarre il disegno (arco spesso 2, cappa tonda, pallino r2.5, varco 2 come D-541) in una classe con parametri `progress`, `gapAngle`, `color`; 2) la snackbar lo riusa senza cambiare aspetto (golden esistenti uguali); 3) con animazioni ridotte anello pieno statico.
  - Comando mirato: `flutter test test/ui/ring_progress_test.dart test/ui/broken_ring_painter_test.dart test/ui/show_msg_test.dart` + `flutter analyze`
  - Fatto quando: i test e i golden della snackbar sono verdi senza modifiche ai valori attesi.
- [x] 234.2 Tessere rotonde con anello (F-1502)
  - File: `resume_rows.dart:230-243` (forma e anello del centro), `lib/ui/widgets/resume_tile.dart` nuovo se serve per stare sotto 600 righe; test `test/ui/resume_rows_test.dart`.
  - Passi: 1) copertina tonda (variante A) dentro l'anello spezzato; 2) l'anello del centro mostra l'avanzamento che oggi dà il cerchio da 3dp (stessa fonte dati); 3) il pallino è `ExcludeSemantics`, l'avanzamento resta nel sottotitolo; 4) raggio e colori dai token (`cc_colors.dart`), nessun gradiente.
  - Comando mirato: `flutter test test/ui/resume_rows_test.dart test/ui/resume_semantics_characterization_test.dart` + `flutter analyze`
  - Fatto quando: tessere e centro tondi come nel mockup; il test di avanzamento verde; etichette Semantics identiche a 230.1.
- [x] 234.3 Ruota a mano: trascinamento e inerzia (F-1503)
  - File: nuovo `lib/ui/screens/home/resume_wheel.dart` (stato: angolo, indice al centro; `HorizontalDragGestureRecognizer`, simulazione di fling con durata da `ccDuration`), `resume_rows.dart` (usa la ruota); test nuovo `test/ui/resume_wheel_test.dart`.
  - Passi: 1) la ruota prende solo i trascinamenti orizzontali, la Home scorre ancora in verticale e il gesto indietro di Android non è disturbato (bordi); 2) dopo il rilascio scatta sull'elemento più vicino; 3) con animazioni ridotte lo scatto è immediato; 4) l'elemento al centro è quello della coda in riproduzione all'avvio (stesso ordine di oggi); 5) elementi 1 o 2: nessuna rotazione.
  - Comando mirato: `flutter test test/ui/resume_wheel_test.dart test/ui/home_screen_test.dart` + `flutter analyze`
  - Fatto quando: trascinare di una tessera porta quell'elemento al centro; un trascinamento verticale non lo muove.
- [x] 234.4 Alternative al trascinamento (F-1503)
  - File: `resume_wheel.dart`, ARB (etichette delle frecce e dell'annuncio) via `scripts/arb_add.py`; test `test/ui/resume_wheel_test.dart`, `test/ui/a11y_guidelines_test.dart`.
  - Passi: 1) pulsanti ‹ › da 48dp con tooltip; 2) tasti freccia sinistra/destra con la ruota a fuoco; 3) tocco su una tessera laterale la porta al centro, tocco sul centro riprende; 4) azioni Semantics `scrollLeft`/`scrollRight` sulla ruota; 5) ogni tessera resta un pulsante a sé con ordine di lettura stabile; 6) al cambio di centro si annuncia il titolo (regione live o `SemanticsService.announce`).
  - Comando mirato: `flutter test test/ui/resume_wheel_test.dart test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart` + `flutter analyze`
  - Fatto quando: il test ruota solo con frecce, tasti, tocco e azioni Semantics; i bersagli sono ≥ 48dp.
- [x] 234.5 Titolo grande sotto la ruota (F-1501)
  - File: `resume_rows.dart:361-380` (`_SlotButton`: niente titolo nella tessera, niente `MarqueeText`), `resume_wheel.dart`; test `test/ui/resume_wheel_test.dart`.
  - Passi: 1) titolo e sottotitolo dell'elemento centrale sotto la ruota, `textScaler` del sistema, ≥ 12sp, fino a 2 righe con puntini; 2) si aggiorna a ogni rotazione; 3) con animazioni ridotte nessuna dissolvenza.
  - Comando mirato: `flutter test test/ui/resume_wheel_test.dart test/ui/resume_rows_test.dart` + `flutter analyze`
  - Fatto quando: a 360dp con font 1,3 il titolo si legge per intero in 2 righe nel test; nessun `MarqueeText` nella Home di Riprendi.
- [x] 234.6 Il centro gira solo se è la coda e `spinCover` è acceso (F-1504)
  - File: `motion.dart:252-330` (parametro o guardia per `SpinWhilePlaying`), `resume_rows.dart`/`resume_wheel.dart`; test `test/ui/resume_spin_test.dart`.
  - Passi: 1) avvolgere solo la copertina del centro quando il suo `queueIndex != null`; 2) `spinCover` spento di serie: fermo; 3) animazioni ridotte, tab nascosta e app in background già gestiti da `SpinWhilePlaying`; 4) le tessere laterali non girano mai.
  - Comando mirato: `flutter test test/ui/resume_spin_test.dart test/ui/resume_settings_test.dart` + `flutter analyze`
  - Fatto quando: il test mostra rotazione con coda in riproduzione e `spinCover` acceso, fermo negli altri casi.
- [x] 234.7 Desktop, elenco a destra, decisione e documento d'area (F-1501..F-1504)
  - File: `home_screen.dart:113` (colonna destra), `resume_rows.dart`, `docs/decisioni.md` (riga nuova «Riprendi a ruota», cita D-725 e il rollback `lastPerArea`), `../architettura/ui-e-design.md:136-137`.
  - Passi: 1) su desktop la ruota a sinistra e l'elenco completo degli elementi a destra, come nel mockup; 2) la riga di decisione dice che D-725 resta valido per elementi e ordine, cambia la forma; 3) aggiornare la spec di Riprendi nel documento d'area.
  - Comando mirato: `flutter test test/ui/home_screen_test.dart test/architecture/ratchet_test.dart` + `python3 scripts/check_docs_links.py` + `flutter analyze`
  - Fatto quando: desktop e telefono corrispondono al mockup A; ratchet verde; riga di decisione presente.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Guardie di 230 verdi (in particolare `a11y_guidelines_test` e ratchet sui file nuovi); `resume_semantics_characterization_test` verde senza modifiche; CI verde.

## Tocca a te
Sul Redmi (volume 0, `.claude/pilot.md` § Telefoni): la sensazione del trascinamento (inerzia, scatto, scorrere la Home in verticale senza muovere la ruota) e, con `spinCover` acceso, il centro che gira; TalkBack: solo controlli automatici.

## Note di deviazione
- Su desktop stretto (colonna sotto ~548 dp, es. finestra da 1000) l'elenco completo va sotto la ruota invece che a destra: la ruota resta 332 dp perché le tessere stiano ≥ 48 dp.
- Centro 108 dp e tessere 60 dp come nel mockup A (non 96/56 di D-725).
- Con un numero di voci diverso la ruota tiene la posizione, non l'elemento.
- Il tocco su una tessera laterale la porta al centro, il secondo tocco la apre.
- Inerzia: la velocità del rilascio porta la ruota fino a 3 voci oltre (test `resume_wheel_test`).
- Desktop: elenco completo come righe nella stessa `ResumeWheel` (parametro `list`), voce toccata = al centro; riga di decisione D-1078.
