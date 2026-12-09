# Fase 208 — `SettingsStore`, `TrackRepository` e repository grandi

## Obiettivo
`SettingsStore` (1232 righe) diventa una facciata con codec per dominio e `PlaybackSessionStore`; `TrackRepository` (1552) si divide in letture/scansione, righe stream, testi, copertine, scritture; `podcast_repository`, `playlist_sync_repository`, `user_data.dart`, `tables.dart` sotto 600. Chiamanti invariati (facciata); poi provider dedicati e migrazione meccanica dei chiamanti.

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti: settings e repository di `tracks`).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.6 (passi 3-4), §1.7.7; `../refactor/audit-completo/rete.md` §2 D (34). Closes F-203, F-210.
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `lib/data/settings/settings_store.dart` (`readSettings` 103 righe, `writeSettings` 96), `lib/data/repositories/track_repository.dart`, `podcast_repository.dart` (644), `playlist_sync_repository.dart` (610), `lib/services/backup/user_data.dart` (618, già in `data/backup/` dopo la fase 200), `lib/data/db/tables.dart` (642). Test: `track_repository_test`, `stream_rows_hidden_test`, `podcast_stream_rows_test`, `performance_50k_test`, 181.7. Area: `../architettura/libreria-e-dati.md`.

## Task
- [x] 208.1 `AppSettings` nel suo file e codec per dominio (F-203)
  - File: `app_settings.dart`, `settings/codecs/{appearance,playback,library,enrich,online,offline,jam,window}_codec.dart`, `playback_session_store.dart`.
  - Passi: 1) estrazione dei codec da `readSettings`/`writeSettings` uno alla volta; 2) fixture 1.9.0 e giro completo verdi dopo ogni commit.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/settings_prefs_fixture_test.dart test/data/settings_roundtrip_test.dart test/data/settings_store_test.dart` + `flutter analyze`
  - Fatto quando: `settings_store.dart` ≤ 600.
- [ ] 208.2 `TrackRepository`: righe stream e testi (F-210)
  - File: nuovi `stream_row_repository.dart`, `lyrics_repository.dart` + provider dedicati.
  - Passi: per ogni gruppo: (a) Extract Class con delega dalla facciata; (b) chiamanti migrati; (c) via la delega; caratterizzazioni 181.7 (riga ombra, `restoreLyrics`).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data` + `flutter analyze`
  - Fatto quando: test invariati.
- [ ] 208.3 `TrackRepository`: copertine e scritture (F-210)
  - File: nuovi `cover_rows_repository.dart`, `track_write_repository.dart`.
  - Passi: come sopra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/library` + `flutter analyze`
  - Fatto quando: `track_repository.dart` ≤ 600.
- [ ] 208.4 Repository di podcast, sync, tabelle, dati utente (F-210)
  - File: `podcast_repository.dart` (letture / scritture / potatura in file separati), `playlist_sync_repository.dart`, `tables.dart` per area (`tables/*.dart` con barile), `user_data.dart`.
  - Passi: un file per commit; `build_runner` e diff generato = vuoto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/backup` + `flutter analyze`
  - Fatto quando: tutti ≤ 600; schema identico (test di uguaglianza).
- [ ] 208.5 Documento d'area (F-203, F-210)
  - File: `../architettura/libreria-e-dati.md` (mappa dei repository).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; `performance_50k_test` non peggiora.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
