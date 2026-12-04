# Fase 210 — Interfaccia: file e `build` grandi (2)

## Obiettivo
Finire il lavoro della 209 sui rimanenti file UI sopra soglia: Now Playing (`now_playing_cards`, `now_playing_screen`, `queue_sheet`), `podcast_detail_screen`, `online_results`, `onboarding_pages`, `jam_player`, `playlist_sheet` e ogni `build` > 150 righe rimasto; il cricchetto a fine fase ha lista di eccezioni **vuota** per la UI. Il restyling di Now Playing è della fase 221 (qui solo struttura).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.8; `../refactor/audit-completo/rete.md` §4 (file > 600 = 0 a fine W5, build > 150 = 0). Closes F-407 (resto), F-214 (resto), F-127 (smoke di `onboarding_pages`, `jam_player`, `playlist_sheet` già in 181.8).
Decisioni: D-873 «Regola sulla lunghezza dei file (F-915)».
Codice: `lib/ui/screens/now_playing/{now_playing_cards,now_playing_screen,queue_sheet}.dart`, `podcast/podcast_detail_screen.dart`, `youtube/online_results.dart`, `onboarding/onboarding_pages.dart`, `jam/jam_player.dart`, `widgets/playlist_sheet.dart`, elenco `build` > 150 nel cricchetto. Area: `../architettura/ui-e-design.md`.

## Task
- [ ] 210.1 Now Playing (struttura) (F-407)
  - File: `now_playing_cards/*`, `now_playing_screen/*`, `queue_sheet/*`.
  - Passi: Extract Widget uno per commit; `select`; goldens invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/now_playing_test.dart test/ui/queue_sheet_test.dart test/ui/architecture_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: tre file ≤ 600.
- [ ] 210.2 Podcast, risultati online, onboarding, Jam, playlist sheet (F-407, F-127)
  - File: i cinque file sopra, un gruppo per commit.
  - Passi: come sopra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/podcast_detail_test.dart test/ui/online_results_test.dart test/ui/onboarding_test.dart test/ui/untested_screens_smoke_test.dart test/ui/architecture_test.dart test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: file ≤ 600.
- [ ] 210.3 Ogni `build` > 150 (F-407, F-214)
  - File: l'elenco dei 15 metodi `build` in eccezione nel cricchetto (`ratchet_exceptions.txt`).
  - Passi: Extract Widget fino a 0; un commit per metodo.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/architecture/ratchet_test.dart test/ui` (per cartella) + `flutter analyze`
  - Fatto quando: nessun `build` > 150 nella UI.
- [ ] 210.4 Cricchetto della UI a zero e misura (F-407)
  - File: `ratchet_exceptions.txt`, `misure.md` (righe «dopo W5»).
  - Passi: eccezioni UI = 0; `find lib/ui … wc -l` ≤ 600.
  - Comando mirato: `bash scripts/ratchet.sh` + `flutter test test/architecture/ratchet_test.dart`
  - Fatto quando: nessun file UI sopra soglia.

## Criteri di fine fase
- Test mirati verdi (per cartella, non la suite completa in locale), goldens confrontati, CI verde.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
