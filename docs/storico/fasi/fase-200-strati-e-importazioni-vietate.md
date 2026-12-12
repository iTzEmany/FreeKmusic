# Fase 200 — Strati: nessuna importazione nel verso sbagliato

## Obiettivo
`data/` non importa più da `services/` (29 import da 13 cartelle), i servizi e i provider non importano `ui/` (F-110, F-207), i tipi di valore scendono allo strato più basso che li usa (`core/<area>/`), i tipi di `youtube_service` stanno in `core/online/yt_types.dart`. Solo spostamenti con `export` temporaneo, un gruppo per commit; il cricchetto perde le eccezioni corrispondenti.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.1 (strati), §1.2, §1.3 a) e c) (tabella degli spostamenti). Closes F-110, F-207, F-129 (resto).
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `lib/services/stream/stream_key.dart`, `services/backup/{user_data,track_resolver,backup_db_reader}.dart`, `services/online/youtube_service.dart` (tipi), `recognition/track_identity.dart`, `library/rules/*`, `library/duplicate_finder.dart`, `audio/{audio_backend,equalizer,play_queue}`, `daylist/*`, `CustomTheme`/`Palette`, `share_card_renderer.dart`, `theme_providers.dart`. Area: `../architettura/00-panoramica.md`.

## Task
- [x] 200.1 `data/` senza `services/` (parte 1: stream_key, backup, rules, duplicate_finder) (F-110)
  - File: `stream_key.dart` → `data/repositories/`; `user_data`, `track_resolver`, `backup_db_reader` → `data/backup/` (`TrackRef` già in `core/share/`); `services/library/rules/*` → `data/rules/`; `duplicate_finder.dart` → `data/library/`.
  - Passi: 1) `git mv` + `export` nel vecchio posto; 2) aggiornare gli importatori (meccanico); 3) togliere l'`export`; 4) togliere le eccezioni dal cricchetto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/backup test/services/library test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: nessun import `data/ → services/` fra questi.
- [x] 200.2 `data/` senza `services/` (parte 2: tipi di valore in `core/`) (F-110)
  - File: tipi yt (`MediaSource`, `YtResult`, `DownloadFormat`, `AudioQuality`, `DownloadOptions`, `DownloadProgress`, `YtErrorKind`, `YtException`, `PlaylistListing`, `downloadIndexKey`, miniature) → `core/online/yt_types.dart` (84 importatori in `services/`); `track_identity` → `core/library/`; costanti di `enrich_parts` → `core/online/`; enum e valori salvati di audio (`PlayRepeat`, tipo di backend, bande EQ) → `core/audio/audio_prefs.dart`; `daylist_slots`, `mood_table` → `core/daylist/`; modelli puri di releases/radio/podcast/tags (`release_diff`, `radio_station`, `podcast_models`, `TagInfo`) → `core/<area>/`; payload di `collection_sync`/`playlist_sync`/`tables_sync` → `core/share/sync_payloads.dart`.
  - Passi: 1) un gruppo per commit con `export` temporaneo; 2) `uniquePath` già in `core/files/` (fase 198).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services test/architecture/ratchet_test.dart` + `flutter analyze`
  - Fatto quando: `grep -rn "import.*services/" lib/data` vuoto.
- [x] 200.3 Servizi e provider senza `ui/` (F-110, F-207)
  - File: `CustomTheme`/`Palette` (dati) → `core/theme/` (sblocca `app_icon.dart` e `restore_service.dart`); `share_card_renderer.dart` → `ui/share/`; `theme_providers.dart` → `ui/theme/`; `format_utils.dart` e `import_labels.dart` → `core/text/`; `external_share_actions` riceve un `ShareCardPainter` (porta definita in `providers/`, implementata in `ui/`).
  - Passi: 1) un gruppo per commit; 2) goldens confrontati, non rigenerati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/architecture_test.dart test/architecture/ratchet_test.dart test/ui/theme_test.dart test/providers` + `flutter analyze`
  - Fatto quando: le due eccezioni di `architecture_test` sono tolte; nessun `services/` o `providers/` importa `ui/`.
- [x] 200.4 Documento d'area (F-110, F-207)
  - File: `../architettura/00-panoramica.md` (tabella strati e «dove va un tipo»).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; eccezioni del cricchetto per strati = 0.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
