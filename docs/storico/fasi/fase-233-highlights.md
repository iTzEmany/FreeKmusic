# Fase 233 — Highlights

## Obiettivo
Le statistiche della Home («Highlights») passano da blocchi tutti uguali a una gerarchia chiara: mese in evidenza con numero grande e barre giornaliere, classifica numerata con ascolti, artisti in fila. Solo impaginazione: i dati e le query non cambiano (l'esclusione è della 232).

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1505). Closes F-1505.
Decisioni: «Mockup approvati (giro-dicembre)» (Highlights variante A, scartata la B col podio), D-687 (blocchi con intestazione dentro), `ui-e-design.md:136` (superfici piatte, niente gradienti né ombre).
Codice: `lib/ui/screens/home/home_bottom_rows.dart:44-62, 97-137` (`_MonthBlock`, top brani), `home_row.dart:16`, `lib/providers/history_providers.dart:21, 28`, `stats_queries.dart` (`msPerBucket`), `stats_screen.dart:~225` (numero grande), `home_screen.dart` (colonne desktop). Area: `../architettura/ui-e-design.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/highlights.html`, variante A (telefono e desktop a 12 colonne).
Rete: `resume_semantics_characterization_test.dart` e `a11y_guidelines_test.dart` (la Home non perde bersagli).

## Task
- [x] 233.1 Mese in evidenza (F-1505)
  - File: nuovo `lib/ui/screens/home/highlights_month.dart` (estratto da `_MonthBlock`; `home_bottom_rows.dart` resta sotto 600 righe), ARB via `scripts/arb_add.py`; test nuovo `test/ui/highlights_month_test.dart`.
  - Passi: 1) numero di ore/minuti ascoltati in `displaySmall` come `StatsScreen`; 2) mini barre giornaliere da `msPerBucket` (barre disegnate con `CustomPainter` semplice, colore `accent`, nessun gradiente); 3) scarto rispetto al mese prima, solo testo; 4) Semantics: una frase («Questo mese hai ascoltato 12 ore, 2 più del mese scorso»), barre escluse; 5) serve ancora ≥ 10 ascolti; tocco apre `StatsScreen`.
  - Comando mirato: `flutter test test/ui/highlights_month_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: il test mostra numero, barre e scarto con dati fissi; sotto 10 ascolti il blocco non c'è.
- [x] 233.2 Classifica numerata (F-1505)
  - File: `home_bottom_rows.dart:46-62` (top brani), nuovo `lib/ui/screens/home/highlights_top.dart`; test `test/ui/highlights_top_test.dart`.
  - Passi: 1) posizione (1, 2, 3) e conteggio degli ascolti accanto al titolo (dato già in `topTracksProvider`/`play_count`); 2) riga 48dp con Semantics «1, titolo, artista, 14 ascolti»; 3) tocco riproduce come oggi.
  - Comando mirato: `flutter test test/ui/highlights_top_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: posizione e ascolti sono nel testo e nella etichetta; il tocco avvia lo stesso brano di prima.
- [x] 233.3 Artisti in fila e impaginazione desktop (F-1505)
  - File: `home_bottom_rows.dart:84-92, 143` (anno fa, riscoperta, `TopArtistsCard`), `home_screen.dart` (pagina a 12 colonne su desktop, vedi il mockup).
  - Passi: 1) artisti in una fila orizzontale di avatar (riuso `ArtistAvatar`); 2) su desktop mese in evidenza e classifica affiancati, il resto sotto: non più tre elenchi identici; 3) blocchi «anno fa» e «riscoperta» invariati nei contenuti; 4) nessun marquee (D-486).
  - Comando mirato: `flutter test test/ui/home_screen_test.dart test/ui/a11y_guidelines_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: telefono e desktop corrispondono al mockup A (confronto a vista con screenshot a 360dp e a 1200dp); file sotto 600 righe.
- [x] 233.4 Testi nelle 6 lingue e guardie (F-1505)
  - File: `lib/l10n/*.arb` (via `scripts/arb_add.py`).
  - Passi: 1) verificare che ogni testo nuovo sia in it/en/de/es/fr/pt col glossario; 2) `flutter gen-l10n`.
  - Comando mirato: `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: 0 chiavi inutilizzate, 0 testi fissi.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Guardie di 230 verdi; screenshot telefono e desktop allegati al messaggio della PR; CI verde.

## Tocca a te
Sul Redmi: guardare la Home chiara e scura, con font grande; deve restare leggibile.

## Note di deviazione
- Lo scarto è rispetto a tutto il mese precedente (non allo stesso periodo); sotto 1 minuto di differenza la riga non c'è. Mentre il mese prima carica, la riga tiene il suo spazio.
- L'azione dell'intestazione del mese è «Tutti» (`showAll` esistente), senza il nome del mese.
- Gli artisti in fila sono i primi 4 del mese.
- Su desktop, se il mese è nascosto (< 10 ascolti) la classifica prende tutta la larghezza.
- Barre e volti usano `CcDims.highlightBars` / `highlightFace`; il mese usa l'orologio dell'app (`nowMs`).
