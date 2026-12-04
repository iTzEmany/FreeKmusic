# Fase 222 — Accessibilità e colori

## Obiettivo
Contrasto ≥ 4,5:1 nelle coppie di token che non lo raggiungono (testo) e ≥ 3:1 per i componenti, bersagli di tocco ≥ 48 dp, campi di testo con nome per le tecnologie assistive, slider che espongono il valore (non la percentuale normalizzata), colore delle azioni pericolose distinto dall'accento anche quando l'accento è rosso. Un test automatico per ogni famiglia.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (F-404 con F-707 unito, F-704, F-705, F-1425, F-1406, F-708); `../refactor/audit-completo/rete.md` §3. Closes F-404, F-704, F-705, F-1425, F-1406, F-708.
Decisioni: D-887 «Colore delle azioni pericolose (F-708)» (rosso scuro distinto dall'accento, con icona, contrasto ≥ 4,5:1 nei temi chiaro e scuro), D-876 «Refactor «audit-completo»: scelte senza alternative vere» (contrasti, tocchi, etichette, cursori).
Codice: `lib/ui/theme/` (token e palette), `test/ui/no_stray_colors_test.dart`, campioni di colore 40×40, Karaoke, chip velocità `1×`, righe del testo, Includi/Escludi della playlist intelligente, «Scegli file», «Inizia» di Novità, campi nome 47 dp, slider di Impostazioni > Avanzate, `Semantics`. Specifica visiva: stile attuale (nessun mockup); la parte del player è nella 221. Area: `../architettura/ui-e-design.md`.
**Telefoni**: Mi A3, volume 0, `uiautomator` con output corto.

## Task
- [ ] 222.1 Contrasto dei token (F-404)
  - File: `lib/ui/theme/` (coppie sotto 4,5:1 nei temi, incluso il testo secondario del player 4,46:1), test nuovo `test/ui/theme_contrast_test.dart` (tutte le coppie testo/sfondo e componente/sfondo di ogni tema e accento).
  - Passi: 1) il test elenca le coppie sotto soglia (rosso); 2) correzioni minime ai token (stile invariato); 3) due punti visti sul telefono.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/theme_contrast_test.dart test/ui/no_stray_colors_test.dart` + `flutter analyze`
  - Fatto quando: nessuna coppia sotto soglia in nessun tema.
- [ ] 222.2 Colore «pericolo» (F-708)
  - File: token `danger` distinto da `accent` (rosso scuro con icona), usato dai dialoghi e dalle azioni distruttive, test `test/ui/danger_color_test.dart` (accento rosso ≠ pericolo, contrasto ≥ 4,5:1 chiaro e scuro).
  - Passi: 1) token; 2) sostituzione dei punti; 3) goldens confrontati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/danger_color_test.dart test/ui/theme_contrast_test.dart test/ui/no_stray_colors_test.dart` + `flutter analyze`
  - Fatto quando: con accento rosso selezionato e distruttivo non coincidono.
- [ ] 222.3 Bersagli ≥ 48 dp (F-704, F-1425)
  - File: campioni colore, Karaoke, chip velocità, righe del testo (tocco per cercare), Includi/Escludi, editor temi «Semplice/Avanzata», «Scegli file» Exportify, «Inizia» di Novità, campi nome (`kMinInteractiveDimension` o padding), test nuovo `test/ui/tap_targets_test.dart` (percorre le schermate con l'harness e controlla le dimensioni dei bersagli).
  - Passi: 1) test con elenco dei bersagli; 2) correzione schermata per schermata.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/tap_targets_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: nessun bersaglio sotto 48 dp (salvo eccezioni elencate nel test con motivo).
- [ ] 222.4 Campi con nome e slider con valore (F-705, F-1406)
  - File: tutti i `TextField` senza etichetta (campo codice della Jam, ricerca, nome, «Artista album»), slider personalizzati di Impostazioni > Avanzate (`semanticFormatterCallback`/`Semantics(value: …)` con il valore reale: «80%», «1,0 GB»), test `test/ui/talkback_labels_test.dart` esteso.
  - Passi: 1) controllo automatico: nessun `TextField` senza `labelText`/`Semantics`; 2) slider: etichetta e valore coincidono.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/ui/advanced_settings_test.dart` + `flutter analyze`
  - Fatto quando: etichetta dice 80% e lo slider dice 80%.
- [ ] 222.5 Prova sul telefono e documento d'area (F-404)
  - File: `../architettura/ui-e-design.md` (token `danger`, soglie 4,5/3/48).
  - Passi: Mi A3 (volume 0): `uiautomator` sugli elementi toccati; nessuna prova TalkBack a mano (memoria): solo verifiche automatiche.
  - Comando mirato: prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: controlli automatici verdi.

## Criteri di fine fase
- Test mirati verdi, goldens confrontati, CI verde.

## Tocca a te
Niente (TalkBack: solo controlli automatici).

## Note di deviazione
(vuoto)
