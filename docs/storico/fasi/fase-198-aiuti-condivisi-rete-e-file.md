# Fase 198 — Aiuti condivisi: rete e file

## Obiettivo
Creare una volta l'infrastruttura comune e sostituire le copie una per commit: fabbrica `Dio` (17 costruzioni), `RetryPolicy` (5 implementazioni), risposta a intervalli (Range in 5 posti), scrittura atomica (~10 copie di tmp+rename), `PartFile` (9 sequenze `.part`+rename, due scritture dello stesso nome che condividono un `.part`), `sha256OfFile` (6 copie), `uniquePath` fuori da `youtube_service`. Nessun byte sul filo cambia (fixture 1.9.0). Strangler con `export`: un tipo che cambia casa lascia un `export` per un passo.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.4 (tabella aiuti), §1.1 (strati), §1.2; `../refactor/audit-completo/rete.md` §2 A. Regola: «mai struttura e comportamento nello stesso commit» (la correzione F-102 è in un commit suo, con il test che la riproduce). Closes F-120, F-105, F-121, F-111, F-119, F-102 (F-1320, F-1326 uniti), F-118, F-130, F-106.
Decisioni: D-859 «Refactor «audit-completo»: quanto osare» (piccoli passi, sempre verdi), D-860 «Refactor «audit-completo»: cosa non si tocca».
Codice: `lib/services/online/{innertube,deezer_gw,http_client}.dart`, `share/{update_installer,lan_client,lan_server,jam_host,continue_routes,move_routes,offers,episode_downloader}`, `core/files/atomic_file.dart` (fase 191), `youtube_service.dart:240`. Area: `../architettura/00-panoramica.md`.

## Task
- [x] 198.1 `services/net/`: `newDio` e `RetryPolicy` (F-120, F-105, F-121)
  - File: nuovi `lib/services/net/http_factory.dart` (`newDio({connect, receive, userAgent, validateStatus})`, default 8 s/15 s, `apiUserAgent`), `retry_policy.dart` (tabella ritardi + jitter), `DioWebClient`/`WebClient` spostati qui; test `test/services/net/http_factory_test.dart`, `retry_policy_test.dart`.
  - Passi: 1) aiuti con i loro test; 2) una copia per commit: i 17 `Dio(` e le 5 implementazioni di retry (offline_runner, similar_queue, jam_guest, playlist_import_service, http_client); 3) il client TLS per peer (`lan_client._secureDio`) si chiude in `finally` o si riusa per peer; 4) il test di ogni copia resta verde o la differenza si registra in nota.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/net test/services/online test/services/share test/services/offline test/jam` + `flutter analyze`
  - Fatto quando: `grep -rn "Dio(" lib` trova solo la fabbrica; un solo tipo di retry.
- [x] 198.2 `rangedFileResponse` (F-111)
  - File: nuovo `lib/services/net/ranged_file_response.dart` (con la guardia sui numeri grandi di `lan_server`), `lan_server`, `jam_host` ×2, `continue_routes`, `move_routes` ×3, `offers`, test `ranged_file_response_test.dart`.
  - Passi: 1) test: 200 senza Range, 206, 416, intervallo aperto, numero > 2^53, file cambiato durante la lettura; 2) byte di risposta identici a oggi; 3) una rotta per commit.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/net test/services/share test/jam` + `flutter analyze`
  - Fatto quando: fixture di filo 1.9.0 verdi; Range in un solo posto.
- [x] 198.3 `writeAtomic` ovunque, `PartFile`, sha256 (F-119, F-118, F-130)
  - File: `lib/core/files/{atomic_file,part_file,file_hash}.dart` (`PartFile.reserve(dir, base, ext, {jobId})` con segnaposto a creazione esclusiva, `commit`, `abort`, `sweep`; `sha256OfFile` a flusso, in isolate per `move_*`), `uniquePath` da `youtube_service.dart:240` a `core/files/`; le ~10 copie di tmp+rename (daylist_store, dislike_store, download_index, move_journal, radio_catalog, cover_store, cedict, background_image, restore dislikes, `FileJamSecretStore`) e le 9 sequenze `.part` (lan_client, episode_downloader, jam_cache, separation_service ×3, karaoke_video_cache, stream_preparer, offline_runner, backup_service, better_version, move_copy ×2); 6 copie di sha256.
  - Passi: 1) aiuti con test; 2) una copia per commit; 3) test di sweep dei residui.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/files test/services/share test/services/offline test/services/karaoke test/services/stream test/services/backup` + `flutter analyze`
  - Fatto quando: `grep -rn "\.part'" lib` solo in `part_file.dart`; sha256 in un posto.
- [x] 198.4 Un `.part` per lavoro (correzione F-102)
  - File: `lan_client.dart`, `share_hub.dart`/`offers.dart` (riserva del nome finale prima di scaricare), test `test/services/share/concurrent_same_name_test.dart`.
  - Passi: 1) test che riproduce due ricezioni dello stesso nome con un solo `.part` (rosso); 2) `PartFile.reserve` risolve; 3) commit separato dalle sostituzioni.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/concurrent_same_name_test.dart test/providers/share_hub_accept_characterization_test.dart` + `flutter analyze`
  - Fatto quando: due scritture dello stesso nome non si corrompono; flip della caratterizzazione di `accept` documentato.
- [x] 198.5 Flusso ricevuto con limite (F-106)
  - File: `lan_client.dart`/ricezione offerta (tetto sulla dimensione dichiarata e su quella ricevuta), test.
  - Passi: 1) `sink.add` con tetto; 2) errore tipizzato oltre il tetto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/lan_test.dart` + `flutter analyze`
  - Fatto quando: un flusso oltre il tetto viene interrotto e il `.part` ripulito.
- [x] 198.6 Documento d'area (F-120, F-119, F-111)
  - File: `../architettura/00-panoramica.md` (§ aiuti condivisi: dove vive cosa).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documento allineato.

## Criteri di fine fase
- Test mirati e fixture di filo verdi, analyze pulito, CI verde; cricchetto: eccezioni non cresciute.

## Tocca a te
Niente.

## Note di deviazione
- 198.2: il documento contava due o tre route con Range per tipo; nel codice ce n'era una sola per ciascuna, ora tutte su `rangedFileResponse`.
- 198.4: la prima versione prenotava il nome con un file vuoto; dopo revisione e breaker il nome si prenota in memoria (D-973), e la cartella `Ricevuti` si crea solo per offerte con file da salvare.
- 198.5: annullare o interrompere l'ascolto a metà ora toglie il `.part` (try/finally in `LanClient._fetch`).
