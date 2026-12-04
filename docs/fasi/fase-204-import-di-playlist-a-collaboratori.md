# Fase 204 — `PlaylistImportService` a collaboratori

## Obiettivo
`PlaylistImportService` (1315 righe, con `SharedPreferences` dentro) diventa una facciata con `ImportFlagsStore`, `ImportMatching`, `ImportDownloads`, `ImportRunner`; via il flag `streaming` sempre vero e il ramo morto; `_process` (114 righe) a passi. API pubblica invariata.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.2; `../refactor/audit-completo/rete.md` §2 D (31). Closes F-114, F-115, F-113.
Decisioni: D-853 «Sul dispositivo» (F-1000) (coordinare F-115), D-564/D-565 già in vigore (ripresa una sola volta, una riga di Registro).
Codice: `lib/services/import/playlist_import_service.dart`, `track_matcher`, `DownloadQueue`, `KeyValueStore` (fase 190). Test: `import_chain`, `import_outcome`, `import_row_phase`, `import_diff`, `import_recovery_characterization_test`. Area: `../architettura/libreria-e-dati.md`, `../architettura/online.md`.

## Task
- [ ] 204.1 `ImportFlagsStore` su `KeyValueStore` (F-114)
  - File: nuovo `import_flags_store.dart`, via le 3 `SharedPreferences.getInstance()`, iniezione.
  - Passi: 1) estrazione; 2) test con store in memoria.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/import` + `flutter analyze`
  - Fatto quando: nessun accesso diretto alle preferenze nel servizio.
- [ ] 204.2 Via il flag `streaming` (F-115)
  - File: `playlist_import_service.dart` (`streaming: () => true` e ramo morto), commit a parte dopo la fase 182.6.
  - Passi: 1) test che il ramo non è raggiungibile; 2) rimozione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/import test/providers/library_add_providers_test.dart` + `flutter analyze`
  - Fatto quando: nessun riferimento al flag.
- [ ] 204.3 `ImportMatching` e `ImportDownloads` (F-114)
  - File: nuovi `import_matching.dart` (abbinamento, `track_matcher`) e `import_downloads.dart` (accodamento a `DownloadQueue`, `_finishDownload`).
  - Passi: un'estrazione per commit; test d'import verdi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/import test/data/import_repository_test.dart` + `flutter analyze`
  - Fatto quando: test invariati.
- [ ] 204.4 `ImportRunner` e metodi lunghi (F-113)
  - File: nuovo `import_runner.dart` (`_process` a passi); la facciata conserva l'API pubblica di `libreria-e-dati.md`.
  - Passi: 1) `_process` in funzioni ≤ 60 righe; 2) `recoverAfterRestart`, pause/resume/cancel/retry/skip, sync con voci tolte: test 181.7 verdi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/import test/providers/import_notification_test.dart test/services/import/import_performance_test.dart` + `flutter analyze`
  - Fatto quando: servizio < 600 righe, collaboratori < 400; ratchet aggiornato.
- [ ] 204.5 Documento d'area (F-114, F-115, F-113)
  - File: `../architettura/libreria-e-dati.md` (API pubblica e collaboratori).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde.

## Tocca a te
Un import vero (Exportify o CSV) dopo la fusione.

## Note di deviazione
(vuoto)
