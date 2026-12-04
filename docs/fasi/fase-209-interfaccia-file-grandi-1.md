# Fase 209 — Interfaccia: file e `build` grandi (1)

## Obiettivo
Portare sotto le soglie (file ≤ 600, `build` ≤ 150) i file di interfaccia più grandi: `library_screen`, `playlist_detail_screen`, `daylist_settings`, `track_actions`, `track_row`, `settings_pages`, con un widget per commit e `ref.watch(select)` al posto dell'intero `settingsProvider`. Goldens confrontati, non rigenerati. Nessun cambio visivo (i cambi dei mockup sono nelle fasi 219-224).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.8 (ordine: library_screen, playlist_detail_screen, daylist_settings, poi gli altri); `../refactor/audit-completo/rete.md` §2 D (35). Closes F-407 (parte), F-214 (parte).
Decisioni: D-873 «Regola sulla lunghezza dei file (F-915)».
Codice: `lib/ui/screens/library/library_screen.dart` (790), `playlist_detail_screen.dart`, `settings/daylist_settings.dart`, `ui/widgets/track_actions.dart` (997), `track_row.dart` (878), `settings/settings_pages.dart` (792); i fumi di 181.8. Test lenti: `track_actions_test` (58 s). Area: `../architettura/ui-e-design.md`.

## Task
- [ ] 209.1 `library_screen` e `playlist_detail_screen` (F-407, F-214)
  - File: `library_screen/library_grid.dart`, testata, filtri; `playlist_detail/` (testata, elenco, azioni).
  - Passi: Extract Widget del ramo più grande in un file fratello, un widget per commit; `select` sui provider.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/library_screen_test.dart test/ui/playlist_detail_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: i due file ≤ 600 e `build` ≤ 150; goldens invariati.
- [ ] 209.2 `daylist_settings` e `settings_pages` (F-407, F-214)
  - File: `daylist_settings/*`, `settings_pages/*` (una pagina per file con barile).
  - Passi: come sopra; il fumo `untested_screens_smoke_test` verde.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/untested_screens_smoke_test.dart test/ui/settings_index_test.dart test/ui/architecture_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: file ≤ 600.
- [ ] 209.3 `track_actions` e `track_row` (F-407)
  - File: `track_actions/*` (gruppi di azioni), `track_row/*` (copertina, titoli, accessori).
  - Passi: come sopra; ridurre `track_actions_test` con setup condiviso (`setUpAll`), non cancellarlo.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/track_actions_test.dart test/ui/track_row_test.dart test/ui/architecture_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: file ≤ 600; test lenti più veloci.
- [ ] 209.4 Documento d'area (F-407)
  - File: `../architettura/ui-e-design.md` (convenzione: widget in file fratelli, `select`).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati e goldens (confrontati) verdi, analyze pulito, CI verde; eccezioni del cricchetto accorciate.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
