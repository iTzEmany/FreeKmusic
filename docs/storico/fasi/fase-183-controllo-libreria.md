# Fase 183 — Controllo libreria

## Obiettivo
Una sola schermata «Controllo libreria» a sezioni al posto di Revisione, Brani mancanti, Duplicati e Salute: una sola regola per problema (che rispetta «Non sono duplicati»), un solo ingresso (menu ⋮ della Libreria), Memoria e Impostazioni che saltano alla sezione giusta. Fino alla fase 190 il cercatore unico legge ancora le chiavi in preferenze, così nulla di «scartato» ricompare. Restano fuori: tabelle nuove (fase 189), conteggi coerenti fra schermate (fase 219).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-015/016/017/021/023) e §2 percorso «Controllo libreria»; `../refactor/audit-completo/rete.md` §3 (`library_check_sections_test`) e §6. Closes F-1006 (F-1010 unito).
Decisioni: D-861 «Controlli della libreria (F-1006, F-1010)», D-878 «Glossario: togliere e svuotare».
**Specifica visiva**: `../mockups/audit-completo/controllo-libreria.html` (sezioni; variante desktop ~1000 px) e foto di oggi in `../mockups/audit-completo/prima/`. Stile attuale invariato (D-877 «Refactor «audit-completo»: direzione estetica»).
Codice: `lib/data/repositories/review_queries.dart:7-17`, `library_health_repository.dart:51-55,85-88,126-129`, `settings_pages.dart:379-386`, `memory_screen.dart:465-473`, `cleanup_tiles.dart:22`, `duplicate_provider`. Area: `../architettura/libreria-e-dati.md`, `../architettura/ui-e-design.md`.

## Task
- [x] 183.1 Cercatore unico e test di uguaglianza vecchio↔nuovo (F-1006, F-1010)
  - File: nuovo `lib/data/repositories/library_check_repository.dart` (sezioni: nessun dato trovato, senza copertina, senza testo, tag mancanti, mancanti, duplicati, illeggibili, bassa qualità, non disponibili), nuovo `test/data/library_check_repository_test.dart`.
  - Passi: 1) un solo metodo per problema; 2) «Duplicati» rispetta `notDuplicates` e le impronte (conflitto F-1010 risolto); 3) i brani «staccati» da «Rimuovi cartella» (fase 188) non contano come mancanti: filtro già previsto; 4) test: stessi risultati degli ex cercatori sugli stessi dati e nessun «scartato» che ricompare.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/library_check_repository_test.dart test/data/library_health_repository_test.dart test/data/duplicate_merge_test.dart` + `flutter analyze`
  - Fatto quando: uguaglianza provata prima di togliere i vecchi cercatori.
- [x] 183.2 Schermata a sezioni (mockup) (F-1006)
  - File: `lib/ui/screens/library/` (schermata `library_check_screen.dart` e widget di sezione), provider dedicato, test nuovo `test/ui/library_check_sections_test.dart`.
  - Passi: 1) sezioni e righe come nel mockup, ogni problema con l'azione; 2) stati vuoti con una frase e l'azione (F-1411); 3) layout desktop a due colonne come nel mockup; 4) etichette TalkBack e bersagli ≥ 48 dp.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/library_check_sections_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test verdi per ogni sezione e per lo stato vuoto.
- [x] 183.3 Un solo ingresso e via le vecchie schermate (F-1006)
  - File: menu ⋮ della Libreria (`library_island.dart`), `memory_screen.dart`, `settings_pages.dart`, `cleanup_tiles.dart`, rotte; cancellare `review_screen`, `duplicates_screen`, schermata Salute e i loro test (`ui/review_screen_test`, `duplicates_screen_test`, library_health) con il commit.
  - Passi: 1) Libreria > ⋮ > «Controllo libreria»; 2) Memoria e Impostazioni > Libreria aprono la sezione giusta; 3) nessun'altra via; 4) `whatsNew` e guida `../guida/libreria.md`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/library_check_sections_test.dart test/ui/memory_screen_test.dart test/ui/settings_and_playlists_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: `grep -rn "ReviewScreen\|DuplicatesScreen"` vuoto; goldens `*_review` rigenerati solo dove il mockup lo prevede (confrontati, non rigenerati alla cieca).
- [x] 183.4 Prova sul telefono e documenti (F-1006)
  - File: `../architettura/libreria-e-dati.md` e `ui-e-design.md` (Controllo libreria), `../features.md` (FE-015/017/021/023 unite in FE-016), `../guida/libreria.md`.
  - Passi: 1) Mi A3 via `device.sh` (volume 0): aprire il Controllo, una sezione per tipo, «Non sono duplicati» persistente al riavvio; 2) documenti.
  - Comando mirato: `python3 scripts/check_docs_links.py`; prova adb
  - Fatto quando: la prova passa e ogni problema ha un solo contatore.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; `scripts/guardie.sh` verde.

## Tocca a te
Aprire il Controllo sulla libreria vera e confermare che i numeri tornano.

## Note di deviazione
- 183.1: l'uguaglianza col vecchio cercatore è stata provata prima di togliere i vecchi file; dopo la rimozione i test fissano elenchi attesi per ogni sezione (un test fallisce se le righe ombra, nascoste o episodio entrano nei conteggi).
- 183.2: nona sezione «Niente trovato online» (la regola della vecchia Revisione), visibile solo se ha brani; niente «Unisci tutti gli identici»; il «Registro» compare solo se il secondo parere ha scritto qualcosa; colori dello stile attuale (D-877), non quelli del mockup (D-907, D-908).
- 183.3: tolta anche la scorciatoia «Revisione» in Libreria; `revealInFolder` spostata in `services/files/` e anteprima dell'arricchimento passata con `CheckHooks` per non allargare i cicli di import (398 archi, prima 399). Goldens `*_review` sostituiti da `*_check`.
- Revisione: ripristinati impronte dei file della stessa dimensione e secondo parere all'apertura, «Elimina anche i file» dopo «Unisci»; riepilogo «N di M» contato in SQL sulla stessa base delle sezioni.
- 183.4 sul Mi A3 (2026-12-05): ⋮ > «Controllo libreria» apre le sezioni con i conteggi (93 brani, 43 con problemi; Duplicati 6 → 5 dopo «Non sono duplicati», che resta dopo l'arresto forzato); Memoria apre Duplicati e Non trovati; nessun crash. L'etichetta TalkBack del riepilogo aveva totale e brani in ordine scambiati: corretta con un test.
- `watchMissing()` (Memoria, Impostazioni) non usa ancora il filtro dei brani staccati: lo farà la fase 188.

