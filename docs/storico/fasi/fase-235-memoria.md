# Fase 235 — Memoria

## Obiettivo
In Memoria: cartelle con la sola icona «Apri» in uno slot fisso, «Svuota» compatto a filo destro, una sola voce «Controllo libreria» al posto di «Duplicati» e «Brani non trovati» (anche in Impostazioni), e toccando un formato si apre l'elenco dei suoi brani con ricerca, selezione e riproduzione.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1508, F-1509, F-1510, F-1511). Closes F-1508, F-1509, F-1510, F-1511.
Decisioni: «Ingressi al Controllo libreria (giro-dicembre)», «Brani per formato (giro-dicembre)», «Mockup approvati (giro-dicembre)» («Svuota» testo compatto a filo destro), D-861 (Controllo libreria), D-889 (Strumenti e Statistiche in Memoria), D-873.
Codice: `lib/ui/screens/memory/memory_screen.dart:207-262, 455-480`, `memory_widgets.dart:9-130` (`WeightRow`), `memory_app_data.dart:62-76` (`_cacheRow`), `memory/never_played_screen.dart` (modello), `memory_queries.dart:143-153` (`watchNeverPlayed`, `byFormat`), `providers/selection_providers.dart:100` (`SelectionKey`), `settings/cleanup_tiles.dart:21`, `settings_pages/library_page.dart:65`, `cleanup/hidden_tracks_screen.dart:82`, `library_island.dart:391`, `library_check_providers.dart:53, 71`, `library_check_screen.dart:22-53`. Area: `../architettura/libreria-e-dati.md`, `ui-e-design.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/memoria.html`.
Rete: 230.5 (`memory_screen_test.dart`, `memory_layout_test.dart`).

## Task
- [x] 235.1 Slot finale fisso in `WeightRow` (F-1508, F-1509)
  - File: `memory_widgets.dart:9-130`, `memory_screen.dart:232-262`, `memory_app_data.dart:62-76`, `lib/l10n/*.arb` (togliere `memoryOpenFolder`; `memoryOpenFolderLabel` resta come tooltip); test `test/ui/memory_screen_test.dart`, `memory_layout_test.dart`.
  - Passi: 1) `WeightRow` riserva un slot finale da 48dp uguale per tutte le righe (vuoto se non c'è azione); 2) cartelle: solo l'icona cartella con tooltip `memoryOpenFolderLabel`, Semantics della riga invariata; 3) cache: «Svuota» come testo compatto a filo destro nello stesso slot, disattivato a 0 byte; 4) la colonna delle dimensioni è allineata in tutte le righe; 5) rimuovere `memoryOpenFolder` dai 6 ARB e rigenerare.
  - Comando mirato: `flutter test test/ui/memory_screen_test.dart test/ui/memory_layout_test.dart test/l10n/no_unused_keys_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: i casi di 230.5 sono verdi con le sole differenze approvate (tooltip, nessun testo «apri»); nome e percorso hanno più larghezza nel test di layout.
- [x] 235.2 Una sola voce «Controllo libreria» (F-1510)
  - File: `memory_screen.dart:451-480` (`_tools`), `settings/cleanup_tiles.dart:21`, `settings_pages/library_page.dart:65`, `cleanup/hidden_tracks_screen.dart:82`, `library_island.dart:391`; ARB (`memoryDuplicateGroups` diventa inutilizzata: toglierla; `duplicatesTitle` resta se usata altrove).
  - Passi: 1) in Memoria sostituire le due scorciatoie con una voce `lcheckTitle` (icona fact_check) che apre `LibraryCheckScreen.open()`; 2) il dato accanto compare solo se esiste già un riepilogo (`libraryCheckSummaryProvider`): aprire Memoria non avvia mai un controllo; 3) lo stesso in Impostazioni › Pulizia e Impostazioni › Libreria (una voce); 4) `hidden_tracks_screen` e `library_island` verificati: tenere i punti che non sono scorciatoie duplicate, motivarlo nella riga di deviazione; 5) controllare che nessun altro consumatore contasse sui provider che Memoria smette di guardare.
  - Comando mirato: `flutter test test/ui/memory_screen_test.dart test/ui/library_check_sections_test.dart test/l10n/no_unused_keys_test.dart` + `flutter analyze`
  - Fatto quando: una sola voce «Controllo libreria» in Memoria e in Impostazioni; nessun testo inutilizzato.
- [x] 235.3 Query per formato e provider (F-1511)
  - File: `lib/data/repositories/memory_queries.dart` (query `watchTracksOfFormat(format)` per `lower(format)` con lo stesso filtro `_music` di `byFormat`), `providers/selection_providers.dart:100` (`SelectionKey.formatOf`); test `test/data/memory_queries_test.dart`.
  - Passi: 1) la query ordina per dimensione decrescente; 2) include i brani nascosti come la riga di Memoria; 3) un test confronta il conteggio della query con quello della riga di Memoria sulla stessa libreria (ogni formato); 4) non usare il motore delle regole.
  - Comando mirato: `flutter test test/data/memory_queries_test.dart` + `flutter analyze`
  - Fatto quando: per ogni formato della fixture, `count(query) == riga di Memoria`.
- [x] 235.4 Schermata «brani per formato» (F-1511)
  - File: nuovo `lib/ui/screens/memory/format_tracks_screen.dart` (modello `never_played_screen.dart`: `SelectionScope`, `SelectableAppBar`, `LiveTrackRow`, `playFromList`), `memory_screen.dart:207-213` (onTap della riga formato con chevron e Semantics), ARB; test nuovo `test/ui/format_tracks_screen_test.dart`.
  - Passi: 1) campo di ricerca (`CcSearchField`, `filterByText` come `smart_playlist_screen.dart`); 2) selezione multipla e riproduzione dall'elenco; 3) titolo = formato e numero; 4) stato vuoto per ricerca senza risultati; 5) testi nelle 6 lingue.
  - Comando mirato: `flutter test test/ui/format_tracks_screen_test.dart test/ui/memory_screen_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: toccare «mp3» apre l'elenco con lo stesso numero della riga; cercare filtra; il tocco su un brano lo riproduce.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Guardie di 230 verdi; casi di 230.5 aggiornati dove cambia il comportamento approvato; CI verde.

## Tocca a te
Facoltativo sul Redmi: guardare Memoria e aprire un formato.

## Note di deviazione
- 235.1: lo slot finale è `minWidth` 48dp (non fisso): «Svuota» testo compatto a filo destro può essere più largo; le righe cartella hanno sempre 48dp.
- 235.2: nuova chiave `lcheckEntryMeta` («N brani da controllare») per il dato accanto alla voce: `lcheckSummary` è troppo lunga. Rimosse `memoryOpenFolder`, `memoryDuplicateGroups`, `missingTracksCount`, `missingTracksTitle`, `duplicatesTileHint`.
- 235.2: in `hidden_tracks_screen` resta l'azione «Duplicati» dello stato vuoto (azione di contesto, non una scorciatoia doppia; `duplicatesTitle` resta); `library_island` aveva già una sola voce `lcheckTitle`.
- 235.4: titolo `memoryFormatTitle` «MP3 (6 brani)» (il punto separatore è vietato dalla guardia); stato vuoto con `noResults`, ricerca con `searchHint`.
