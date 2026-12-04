# Fase 199 — Aiuti condivisi: dati, testo e tipi

## Obiettivo
`chunked`/`inChunks` per le liste IN (17 copie di `i += 500` e i `isIn(` non divisi), N+1 della salute della libreria e di `tracksOfAlbums`, SQL della copertina automatica unico, una sola chiave «stessa canzone» (`songKey`), un solo parser di `TrackRef`, `enum TrackKind` al posto dei 28 literal, costruttori che rispettano le invarianti nei tipi di risultato Jam/Continua. Formati salvati e di filo invariati.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.4 (`chunked`, `songKey`, `TrackRef.tryParse`), §1.5 (F-1201, F-1210, F-1211); `../refactor/audit-completo/rete.md` §2 A (3, 4). Closes F-212, F-213, F-201, F-220, F-122, F-1210, F-1201, F-1211, F-129.
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `lib/data/repositories/*` (17 `i += 500`, ~50 `isIn(`), `library_health_repository.dart`, `track_repository.dart` (`tracksOfAlbums`, `spellingsOf`), `matchTitleKey`/`libraryTitleKey`, `TrackRef.fromJson`/`parseTrackRef`/`RemoteTrack.fromJson`, `track_kinds.dart`, `continue_leases.dart`/`continue_snapshot.dart`. Area: `../architettura/libreria-e-dati.md`.

## Task
- [ ] 199.1 `chunked` e liste IN divise (F-212, F-213, F-201, F-220)
  - File: nuovo `lib/data/db/chunked.dart` (`chunked<T>(list, [500])`, `inChunks(ids, (chunk) => query)`), 17 copie e i `isIn(` non divisi (prima `getByIds`), `library_health_repository.dart` (niente N+1), `tracksOfAlbums` (una query), SQL copertina automatica unico, `spellingsOf` senza `SELECT DISTINCT artist` su tutta la tabella; test `test/data/chunked_test.dart` con 33 000 id.
  - Passi: 1) aiuto + test; 2) una copia per commit; 3) piano di query di `getByIds` confrontato.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data` + `flutter analyze`
  - Fatto quando: `grep -rn "i += 500" lib` vuoto; il test con 33 000 id verde.
- [ ] 199.2 `songKey` (F-122)
  - File: nuovo `lib/core/text/song_key.dart`, `matchTitleKey`/`libraryTitleKey` (restano come wrapper un passo), test di caratterizzazione con 30+ titoli.
  - Passi: 1) **prima** un test che registra l'uscita di entrambe le funzioni; 2) `songKey(title, {edition})` che le riproduce; 3) grep: nessuna delle due chiavi è salvata (altrimenti formato stabile); 4) togliere i wrapper.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/text test/services/import test/services/online` + `flutter analyze`
  - Fatto quando: uscita identica sui 30 titoli per entrambe le modalità.
- [ ] 199.3 `TrackRef.tryParse` unico (F-1210)
  - File: nuovo `lib/core/share/track_ref.dart` (tipi, tetti di lunghezza; JSON prodotto identico), `sync_routes:139` (`/want`: corpo errato → 400, non 500), Continue, `playlist_sync`, `RemoteTrack.fromJson`; test.
  - Passi: 1) parser unico; 2) i vecchi chiamano il nuovo; 3) fixture 1.9.0 verdi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share` + `flutter analyze`
  - Fatto quando: `/want` con corpo non valido risponde 400.
- [ ] 199.4 `enum TrackKind` (F-1201)
  - File: `track_kinds.dart` (`enum TrackKind { music, episode, stream }` con `intEnum` in drift, colonna INTEGER, nessuna migrazione), i 28 punti con literal 0/1/2 (SQL interpolato con `TrackKind.x.index`), test `track_kind_values_test.dart` (`values.map((k) => k.index) == [0,1,2]`).
  - Passi: 1) gruppi per cartella, un commit ciascuno; 2) `build_runner` e diff del generato vuoto in sostanza.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/audio` + `flutter analyze`
  - Fatto quando: nessun literal `kind = 0/1/2` in `lib/` fuori dall'enum.
- [ ] 199.5 Tipi di risultato Jam/Continua e simboli morti (F-1211, F-129)
  - File: `JamResult.ok(JamState)` non nullable, `kLeaseHexLength`/`kSecretHexLength` condivise (16/48), `assert(index < tracks.length)`, elenco dei simboli pubblici inutilizzati (`dart analyze`/grep) con rimozione.
  - Passi: 1) valori delle costanti uguali a oggi; 2) tolti i simboli morti con test verdi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam test/services/share` + `flutter analyze`
  - Fatto quando: fixture di filo invariati; analyze pulito.
- [ ] 199.6 Documento d'area (F-212, F-122, F-1201)
  - File: `../architettura/libreria-e-dati.md`, `../architettura/00-panoramica.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde.

## Tocca a te
Niente.

## Note di deviazione
(vuoto)
