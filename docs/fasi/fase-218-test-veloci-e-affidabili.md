# Fase 218 — Test veloci e affidabili

## Obiettivo
La suite completa scende dai ~18-25 min attuali: i `Future.delayed` reali diventano `fakeAsync` (604 in 91+ file, si parte dai 10 peggiori), i test instabili si correggono o si etichettano con un tag, il test saltato da 3 minuti gira in millisecondi, i test di caratterizzazione della vecchia UI vengono tolti quando il comportamento è sostituito, filesystem/tempo/rete reali isolati e misurati, i punti a rischio con test debole o assente ricevono il loro. Esiste un comando di copertura documentato. Obiettivo: i 10 test più lenti ≤ 5 s ciascuno.

## Riferimenti
Piano: `../refactor/audit-completo/rete.md` §4 (test lenti), §6 (da cancellare o riscrivere; `fakeAsync` per i 10 con più `.delayed`); `../refactor/audit-completo/analisi.md` (area test). Closes F-502, F-503, F-504, F-505, F-506, F-509, F-510, F-1332 (F-127 già in 181.7).
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (test con `fakeAsync` e comando di copertura).
Codice: `test/services/share/move_routes_test.dart:447` (`skip`), `test/providers/continue_controller_test.dart`, `services/audio/resume_on_connect_test.dart`, `providers/karaoke_auto_test.dart`, `providers/enrich_completer_providers_test.dart`, `ui/online_playlist_screen_test.dart`, `services/online/download_test.dart`, `ui/track_actions_test.dart`, `ui/app_shell_test.dart`, `.claude/obiettivo.md`/`pilot.md` (riga coverage). Area: `../architettura/qualita-e-rilascio.md`.

## Task
- [ ] 218.1 Il test saltato e i dieci con più `Future.delayed` (F-505, F-503)
  - File: `move_routes_test.dart:447` (timeout di conferma iniettato o `fakeAsync`: il rifiuto di default allo scadere gira in ms), i 10 file elencati in `rete.md` §6.
  - Passi: 1) per ognuno prima verificare quanti `.delayed` sono orologio reale e non futuro finto; 2) un file per commit; 3) `flutter test <file>` 3 volte.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_routes_test.dart test/providers/continue_controller_test.dart test/services/audio/resume_on_connect_test.dart test/providers/karaoke_auto_test.dart test/providers/enrich_completer_providers_test.dart test/ui/online_playlist_screen_test.dart test/services/online/download_test.dart` + `flutter analyze`
  - Fatto quando: nessun `skip:`; i dieci file senza attese reali; 3 giri verdi.
- [ ] 218.2 Instabili e duplicati (F-504, F-506)
  - File: `download_tagger_test`, `shuffle_plus_test`, `online_playback_test`, `smart_playlists_test`, `daylist_provider_test`, `seek_characterization`, `now_playing_loading`, `performance_backup` (corretti o taggati `@Tags(['flaky'])` con motivo e ritentativo in CI), duplicati sospetti di `rete.md` §6 (selection, activity, shuffle_plus), test di caratterizzazione della vecchia UI sostituiti dai refactor.
  - Passi: 1) lista con esito; 2) niente test cancellato senza che il comportamento sia sostituito.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/selection_test.dart test/ui/selection_characterization_test.dart test/providers/selection_test.dart` + `flutter analyze`
  - Fatto quando: nessun test «tollerato» senza tag e motivo.
- [ ] 218.3 Test lenti e shard (F-502)
  - File: `ui/track_actions_test.dart` (58 s), `ui/app_shell_test.dart` (47 s) con setup condiviso, `ci.yml` (suddividere `flutter test` in 2 shard per cartella), nuova misura dei 10 più lenti in `misure.md`.
  - Passi: 1) `flutter test --reporter json > build/t.json` e durata per file; 2) ridurre i primi.
  - Comando mirato: `flutter test --reporter json test/ui/track_actions_test.dart test/ui/app_shell_test.dart > build/t.json`
  - Fatto quando: i 10 più lenti ≤ 5 s ciascuno e CI `check` ≤ 30 min.
- [ ] 218.4 Comando di copertura (F-509)
  - File: `.claude/pilot.md` (riga coverage), `scripts/coverage.sh` (nuovo), `../architettura/qualita-e-rilascio.md`.
  - Passi: 1) `flutter test --coverage --coverage-path build/coverage/lcov.info <file…>`; 2) rapporto per cartella.
  - Comando mirato: `bash scripts/coverage.sh test/data/chunked_test.dart`
  - Fatto quando: il comando produce `build/coverage/lcov.info` e il rapporto.
- [ ] 218.5 Isolamento di filesystem/tempo/rete e test dei punti a rischio (F-510, F-1332)
  - File: test che toccano disco/tempo/rete reali (elenco con script che cerca `Directory.systemTemp`, `DateTime.now()`, `HttpClient`), `FakeClock` dove manca; nuovi test per i punti di F-1332 senza copertura per la loro classe di bug (elenco in `analisi.md`: gestori con `unawaited`, restore, tetti dei parser).
  - Passi: 1) elenco misurato; 2) isolare i peggiori; 3) un test per ogni punto di F-1332.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services test/data` (per cartella) + `flutter analyze`
  - Fatto quando: ogni punto di F-1332 ha un test che fallisce sulla classe di bug.
- [ ] 218.6 Documento d'area (F-503, F-509)
  - File: `../architettura/qualita-e-rilascio.md` (regole sui test: fakeAsync, tag flaky, coverage).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Suite completa verde 2 volte di fila in CI; durata annotata in `misure.md`.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
