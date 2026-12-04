# Fase 201 — Cicli fra servizi e divisione di `online/`

## Obiettivo
Zero cicli fra le cartelle di `services/` (sei oggi: audio↔online, import↔online, karaoke_video↔online, online↔recognition, online↔share, online↔stream) e `online/` (89 file, 14,9k righe) divisa in `catalog/`, `ytdlp/`, `enrich/`, `search/`; `lrc_parser` e `lyrics_translator*` in `services/lyrics/`, `media_publisher` in `services/files/`. Solo spostamenti.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.3 b), §1.2 (divisione di `online/`). Closes F-108, F-109.
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `audio/` (usa tipi yt, `google_thumb`, `vanished_tracks`), `online/artist_link_resolver`, `online/{vanished_tracks,merge_results,deezer_match}` → `import/track_matcher`, `karaoke_video_source`, `online/enrich_*`, `shared_text`. Dipende dalle fasi 198-200. Area: `../architettura/online.md`.

## Task
- [ ] 201.1 audio↔online, import↔online, online↔stream (F-108)
  - File: `google_thumb` in `core/online/`; `vanished_tracks` passa al handler come callback (come `onStreamGone`); `artist_link_resolver` riceve `register(YtResult) → QueueId` come funzione; chiave «stessa canzone» e `MatchThresholds` in `core/text/song_key.dart` e `core/library/match_thresholds.dart`; `stream_key` già in `data/`.
  - Passi: 1) un ciclo per commit; 2) `tool/import_cycles.dart` dopo ciascuno.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/services/online test/services/import test/services/stream test/architecture/ratchet_test.dart` + `dart run tool/import_cycles.dart` + `flutter analyze`
  - Fatto quando: i tre cicli spariti dal conteggio.
- [ ] 201.2 karaoke_video↔online, online↔recognition, online↔share (F-108)
  - File: `KaraokeVideoStream` in `online/ytdlp/`; `channel_detector` in `online/enrich/`, `track_identity` già in `core/`; `share_fragment` (codec puro del frammento) in `core/share/`; `lrc_parser` in `services/lyrics/`.
  - Passi: 1) un ciclo per commit.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/karaoke_video test/services/recognition test/services/online test/services/lyrics test/architecture/ratchet_test.dart` + `dart run tool/import_cycles.dart` + `flutter analyze`
  - Fatto quando: cicli fra cartelle di `services/` = 0.
- [ ] 201.3 Divisione di `online/` (parte 1: catalog e ytdlp) (F-109)
  - File: `online/catalog/` (Deezer, iTunes, MusicBrainz, Wikipedia, AcoustID, InnerTube, `ytm_*`), `online/ytdlp/` (servizi yt-dlp, `YoutubeService` interfaccia, `DownloadQueue`, `DownloadIndex`); `media_publisher` in `services/files/`.
  - Passi: 1) `git mv` a gruppi con `export`; 2) importatori; 3) via gli `export`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/online test/services/share test/providers/download_*` + `flutter analyze`
  - Fatto quando: test verdi senza modifiche ai test (solo import).
- [ ] 201.4 Divisione di `online/` (parte 2: enrich e search) (F-109)
  - File: `online/enrich/` (`enrich_*`, crediti, `second_opinion`, `channel_detector`), `online/search/` (`smart_search`, `query_cleaner`, `query_match`, `merge_results`); `lyrics_translator*` in `services/lyrics/`.
  - Passi: come sopra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/online test/services/lyrics test/providers` + `flutter analyze`
  - Fatto quando: nessun file direttamente in `online/` oltre ai barili; cricchetto: cicli = 0.
- [ ] 201.5 Documento d'area (F-108, F-109)
  - File: `../architettura/online.md` (nuova struttura), `../architettura/00-panoramica.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; `dart run tool/import_cycles.dart` stampa 0.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
