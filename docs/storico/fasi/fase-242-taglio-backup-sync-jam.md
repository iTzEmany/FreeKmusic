# Fase 242 — Taglio: backup, sync e Jam

## Obiettivo
I tagli viaggiano con il backup, la sincronizzazione tra dispositivi e la Jam; i backup e i messaggi senza i campi continuano a funzionare.

## Riferimenti
Requisiti: `../feature/feature-taglio.md` R-396, R-397, R-398. Area: `../architettura/sync-backup-jam.md` e § «Taglio inizio e fine» in `../architettura/riproduzione-e-coda.md` («Dove viaggia»). Rischio R141.
Codice: `lib/data/backup/user_data.dart:78,136,158` (`TrackUserData`), `lib/data/repositories/backup_queries.dart:57`, `backup_merge.dart:87-200`, `lib/services/backup/restore_service.dart:216,379`, `lib/data/repositories/playlist_sync_repository.dart:424` (regola dei cuori), `lib/services/jam/jam_models.dart:22`, `lib/providers/jam_media.dart` (resolve).
**Revisione**: dati salvati e formati scambiati: `reviewer` su Opus.

## Task
- [x] 242.1 Backup e ripristino
  - File: `user_data.dart`, `backup_queries.dart`, `backup_merge.dart`; fixture JSON di un backup senza `trim`; test `test/data/backup_merge_test.dart`, `test/data/backup_queries_test.dart`, `test/data/backup/`.
  - Passi: 1) campo `trim` `{startMs, endMs, updatedAt}` omesso se assente; 2) unione: vince `updatedAt` più recente, rimozione compresa; 3) chiave assente → nulla; voce malformata scartata con `AppLog` (come `_trackOrLog`); 4) `kBackupFormat` invariato.
  - Comando mirato: `flutter test test/data/backup_merge_test.dart test/data/backup_queries_test.dart test/data/backup` + `flutter analyze`
  - Fatto quando: andata e ritorno conserva i punti; backup senza il campo → brani interi, nessun errore; unione nei due versi per data.
- [x] 242.2 Sync tra dispositivi
  - File: il codice della sync per brano accanto a `playlist_sync_repository.dart` (stesso schema di `favoritedAt`); test `test/data/playlist_sync_repository_test.dart` o `test/data/sync/`.
  - Passi: 1) il taglio (anche la rimozione) viaggia con `trimUpdatedAt`; 2) vince il più recente; 3) un pacchetto di un'app senza i campi non tocca i tagli locali.
  - Comando mirato: `flutter test test/data/playlist_sync_repository_test.dart test/data/sync test/data/sync_tombstone_test.dart` + `flutter analyze`
  - Fatto quando: il criterio di R-397 è verde, rimozione compresa.
- [x] 242.3 Jam
  - File: `jam_models.dart` (`trimStartMs`, `trimEndMs` omessi se assenti), `jam_media.dart` (clip anche per `JamSource.remote`); test in `test/services/jam/`.
  - Passi: 1) serializzazione e lettura tollerante; 2) l'ospite carica la sorgente con il clip; 3) messaggio senza i campi → brano intero.
  - Comando mirato: `flutter test test/services/jam` + `flutter analyze`
  - Fatto quando: il criterio di R-398 è verde.

## Criteri di fine fase
Comandi mirati verdi, CI verde, reviewer Opus senza difetti aperti; aggiornare `../architettura/sync-backup-jam.md` («da costruire» → fatto) e chiudere la feature in `../features.md`.

## Tocca a te
Fare un backup con un brano tagliato e ripristinarlo su un'installazione pulita; Jam con due dispositivi (Redmi + Linux) su un brano tagliato.

## Note di deviazione
- 242.3: i test stanno in `test/jam/` (la cartella esistente), non in `test/services/jam/`. Il clip si applica in `JamOutput` (`item.clip` a `backend.load`/`loadUri`), non in `jam_media.dart`: vale per ogni sorgente (locale, cache, LAN, remota). `jamItemOfTrack` mette in `durationMs` la lunghezza della parte; `JamLocalQueue.save` confronta la posizione con quella lunghezza.
- 242.1/242.2 (giro di correzioni): la sync non porta i tagli delle righe in streaming salvate (la sync le abbina per chiave, non per riferimento): esclusione documentata. Il riferimento del pacchetto porta già `durationMs` del mittente: un taglio di un file di durata diversa oltre 2 s si ignora (sync e backup). La rimozione automatica per file sostituito conserva la vecchia `trimUpdatedAt`. L'anteprima della sync elenca i tagli e li conta in «fatto».
