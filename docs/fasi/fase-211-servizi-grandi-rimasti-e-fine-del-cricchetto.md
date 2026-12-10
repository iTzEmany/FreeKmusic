# Fase 211 — Servizi grandi rimasti e fine del cricchetto

## Obiettivo
Ultimi file sopra 600 righe nei servizi (`musicbrainz_client`, `smart_search`, `track_recognizer`, `stream_preparer`, `shuffle_plus_controller`, `separation_service`) con Extract Function sui metodi > 60 righe (`_run`, `_gather` 232, `_fill` 125), parser di risposta separati dai client; catena delle miniature, corsa su «elimina modelli» e fine del cricchetto: eccezioni = 0 in tutto `lib/`.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.6 (riga servizi grandi), §1.7; `../refactor/audit-completo/rete.md` §4 (file > 600 = 0). Closes F-132, F-123, F-131, F-129 (resto).
Decisioni: D-873 «Regola sulla lunghezza dei file (F-915)».
Codice: `lib/services/online/catalog/musicbrainz_client.dart` (746), `online/search/smart_search.dart` (694), `recognition/track_recognizer.dart` (675), `stream/stream_preparer.dart` (667), `shuffle_plus/shuffle_plus_controller.dart` (667), `karaoke/separation_service.dart` (640), `covers` (`_thumbs = _thumbs.then(ensureThumb)`). Area: `../architettura/online.md`.

## Task
- [x] 211.1 Client e ricerca online (F-132)
  - File: `musicbrainz_client` e `smart_search`: parser di risposta separati, `_run`/`_gather`/`_fill` a passi, un'estrazione per fonte.
  - Passi: un commit per metodo; test `musicbrainz_*`, `smart_search_test` invariati (JSON di prova registrati, mai rete).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/online test/data/smart_search_test.dart` + `flutter analyze`
  - Fatto quando: file ≤ 600.
- [x] 211.2 Riconoscimento, stream, shuffle+, separazione
  - File: `track_recognizer`, `stream_preparer`, `shuffle_plus_controller`, `separation_service` (con corsa «elimina modelli» chiusa: F-123).
  - Passi: Extract Function/Class; per F-123 un test che riproduce la corsa (elimina mentre scarica) e la correzione in commit proprio.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/recognition test/services/stream test/services/shuffle_plus test/services/karaoke` + `flutter analyze`
  - Fatto quando: file ≤ 600; nessuna corsa nel test.
- [ ] 211.3 Miniature (F-131) e simboli morti
  - File: `covers` (catena `_thumbs.then` e controller statico → coda con gestore degli errori), simboli pubblici inutilizzati rimasti (F-129).
  - Passi: test sull'errore di una miniatura che non blocca le successive.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/covers test/ui` (miniature) + `flutter analyze`
  - Fatto quando: un errore non ferma la catena.
- [ ] 211.4 Cricchetto a zero (F-915)
  - File: `test/architecture/ratchet_exceptions.txt`, `misure.md`, `../01-regole-di-lavoro.md` (la regola 600/150 vale senza eccezioni: testo in fase 228).
  - Passi: eccezioni = 0; il test fallisce se si aggiunge una riga.
  - Comando mirato: `bash scripts/ratchet.sh` + `flutter test test/architecture/ratchet_test.dart`
  - Fatto quando: 0 file > 600 non generati, 0 `build` > 150, 0 cicli.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
