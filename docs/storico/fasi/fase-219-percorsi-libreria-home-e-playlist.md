# Fase 219 — Percorsi: Libreria, Home e playlist

## Obiettivo
Meno tocchi e meno vicoli ciechi nei percorsi 1, 3, 4, 6 (suonare dalla libreria, aggiungere a playlist, creare una playlist, casuale su tutto): testata e filtri della Libreria che si ritirano allo scorrimento, griglia senza colonna vuota, conteggi coerenti con la nota «esclusi N nascosti», un solo gruppo «Riproduci / Casuale», Home con «Riprendi» visibile, nome playlist mai vuoto, foglio di creazione senza elenco playlist, ultima playlist come prima riga. Test di flusso che contano i tocchi.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §2 (percorsi 1, 3, 4, 6); `../refactor/audit-completo/rete.md` §3 (flussi `test/ui/flows/flow_NN_*_test.dart` con tocchi dichiarati). Closes F-714, F-715, F-716, F-717, F-718, F-727, F-728, F-1405, F-732, F-1409.
Decisioni: D-852 «Refactor «audit-completo»: percorsi più usati (flows)», D-877 «Refactor «audit-completo»: direzione estetica».
Codice: `lib/ui/screens/library/`, `home_screen.dart`, `PlayActions` (nuovo), foglio «Nuova playlist», menu ⋮ della Libreria (`library_island.dart`), `album_detail_screen.dart`, `test/support/app_harness.dart`. Specifica visiva: nessun mockup dedicato; si seguono le foto di oggi in `../mockups/audit-completo/prima/` e lo stile attuale (mockup solo delle schermate che cambiano). Area: `../architettura/ui-e-design.md`.

## Task
- [x] 219.1 Test di flusso con conteggio dei tocchi (F-732)
  - File: nuovi `test/ui/flows/flow_01_play_from_library_test.dart`, `flow_03_add_to_playlist_test.dart`, `flow_04_create_playlist_test.dart`, `flow_06_shuffle_all_test.dart` (harness `app_harness.dart`, DB in memoria, `fake_backend`).
  - Passi: 1) asserire i tocchi dichiarati oggi (3/6/3/1); 2) dopo ogni task della fase aggiornare il numero voluto (3/4-5/3/1).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/flows` + `flutter analyze`
  - Fatto quando: i quattro flussi verdi con i tocchi di oggi.
- [x] 219.2 Libreria: testata che si ritira, griglia, righe sotto la barra (F-716, F-727, F-1409)
  - File: `library_screen`, `album_detail_screen` (colonna iniziale vuota), foglio «Altre azioni» con margine inferiore e scorrimento.
  - Passi: 1) testata e filtri che si ritirano allo scorrimento (prima riga entro 389 dp → molto meno); 2) niente colonna vuota; 3) ultima riga del foglio sopra la barra di navigazione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/library_screen_test.dart test/ui/album_screen_test.dart test/ui/flows/flow_01_play_from_library_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test sulla posizione della prima riga e del foglio; goldens confrontati.
- [x] 219.3 Numeri coerenti (F-728, F-1405)
  - File: provider dei conteggi (Home, Libreria, hub, Controllo, Impostazioni) con una sola definizione e la nota «esclusi N nascosti».
  - Passi: 1) un provider unico; 2) test che i sei luoghi danno lo stesso numero a parità di dati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/library_counts_test.dart test/ui/home_screen_test.dart` + `flutter analyze`
  - Fatto quando: nessun numero diverso fra le schermate.
- [x] 219.4 Playlist: nome mai vuoto, foglio di creazione, ultima playlist (F-714, F-715, F-732)
  - File: creazione/rinomina (nome vuoto o solo spazi rifiutato, «Senza nome» di riserva), foglio «Nuova playlist» (solo creazione, «Nuova playlist intelligente» e «Importa da Exportify»), menu del brano con «Aggiungi a <ultima>» come prima riga e selezione singola con un tocco.
  - Passi: 1) test; 2) flussi 03 e 04 aggiornati (4-5 e 3 tocchi).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/flows test/ui/playlist_sheet_test.dart test/ui/name_dialogs_characterization_test.dart` + `flutter analyze`
  - Fatto quando: flussi con i nuovi tocchi.
- [x] 219.5 Home «Riprendi» e un solo gruppo Riproduci/Casuale (F-717, F-718)
  - File: `home_screen.dart` (azione principale «Riprendi» nel primo schermo), widget `PlayActions` unico al posto dei quattro layout.
  - Passi: 1) widget unico; 2) Home senza spreco di spazio.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/home_screen_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: un solo `PlayActions` in `lib/`.
- [ ] 219.6 Prova sul telefono e documenti (F-732)
  - File: `../architettura/ui-e-design.md`, `../guida/libreria.md`.
  - Passi: Mi A3: tocchi dei quattro percorsi (uiautomator con output corto, `telefono.py`), volume 0.
  - Comando mirato: prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: tocchi misurati ≤ dichiarati.

## Criteri di fine fase
- Test mirati verdi, goldens confrontati, CI verde.

## Tocca a te
Provare i quattro percorsi con la libreria vera.

## Note di deviazione
- **219.2 e 219.5 chiusi senza modifiche (11/12, decisione dell'utente: niente cambi d'aspetto a Libreria e Home).** Verifica sul codice di oggi: F-716 già risolto (la testata si ritira con lo scorrimento, `library_screen.dart` `_onScroll`; i filtri restano fissi per scelta; liste e griglie finiscono con `context.dockInset`); F-727 non presente sul telefono (la variante album di `track_row.dart` non ha colonna del numero; resta solo la colonna da 40 px vuota su desktop per album senza numero di traccia, lasciata così); F-1409 già risolto (`showCcActionSheet` scorre, `SafeArea`, altezza massima 0,85, sopra dock e mini player); F-717 «Riprendi» è a uno scorrimento e un tocco sul telefono, e a un tocco dal mini player: non toccato per non cambiare la disposizione; F-718 i quattro gruppi Riproduci/Casuale condividono la stessa logica (`shuffle_button.dart`, `play_buttons.dart`) e differiscono solo nell'aspetto: nessun widget unico.
