# Fase 193 — Backup, ripristino e trasloco senza residui né perdite

## Obiettivo
Il backup di sistema di Android copre solo database e impostazioni (regole a inclusione) e un telefono ripristinato non clona `deviceId` e dispositivi fidati; il backup settimanale dell'app parte acceso per le installazioni nuove in `Music/FreeKmusic/Backup`; «Sostituisci» toglie tutte le chiavi legate agli id; `applyPendingRestore` non perde lo staging al primo errore; `codecore.sqlite.before-restore`, `downloads.json` e `device_inventories` non lasciano residui; il restore estrae a flusso; i podcast si potano; un giornale del trasloco perso non duplica i file. Messaggio distinto per un backup di versione più nuova.

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §2.5 (formato e messaggi), §2.8 (backup di sistema), §2.9 (F-317); `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-199/201, ambiguità A4); `../refactor/audit-completo/rete.md` §2 B (19, 20) e §7 (`bmgr`). Closes F-303, F-307, F-308, F-314, F-315, F-316, F-133, F-317, F-1105.
Decisioni: D-871 «Backup su Android (F-303)», D-883 «Cartella del backup settimanale su Android (F-303)», D-893 «Copertine scelte a mano e backup di sistema Android», D-876 «Refactor «audit-completo»: scelte senza alternative vere» (pulizie di ripristino/trasloco).
Codice: `AndroidManifest.xml:28-29`, `res/xml/backup_rules.xml`, `data_extraction_rules.xml`, `lib/services/backup/{backup_service,restore_service}.dart`, `DeviceIdentity`, `restore_service.dart:183-190`, `backup_section.dart:123-126`, `share/move_journal.dart:90-92,124-125`, `move_copy.dart:20,441-451`, `podcast_repository`. Area: `../architettura/sync-backup-jam.md`, `../architettura/piattaforme.md`.
**Telefoni**: Mi A3 `0d7ae9df206e` (e Redmi solo l'app), volume 0, solo `device.sh`; `bmgr` per il backup di sistema.

## Task
- [x] 193.1 Regole del backup di sistema a inclusione (F-303)
  - File: `AndroidManifest.xml`, `res/xml/backup_rules.xml`, `res/xml/data_extraction_rules.xml` (`<include>` di `app_flutter/codecore.sqlite` (+ `-wal` se il DB è in WAL: verificare `PRAGMA journal_mode`) e `FlutterSharedPreferences.xml`, uguale in `<cloud-backup>` e `<device-transfer>`), `android/app/src/test/.../BackupRulesTest.kt` (ribaltato).
  - Passi: 1) tutto il resto escluso da sé (`stream_cache`, `offline`, `tag_backups`, `tagwork`, `trash`, `better`, `backups`, `identity/`, copertine, DataStore dei segreti Jam); 2) il test JVM legge i due XML.
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH ./gradlew :app:testDebugUnitTest` (da `android/`)
  - Fatto quando: flip del CHAR-DEFECT F-303; test JVM verdi.
- [x] 193.2 Identità nuova su un telefono ripristinato e backup settimanale di serie (F-303)
  - File: `DeviceIdentity` e avvio (`main.dart`): se `identity/` è stata appena creata e le preferenze hanno già un `deviceId` → nuovo `deviceId`, `trustedDevices` vuoto, abbinamenti azzerati, log; le altre chiavi legate al dispositivo arrivate da un altro telefono si ripuliscono; `autoBackup`: prima esecuzione (nessun `deviceId`) → `true`, installazione esistente con chiave assente → `false` scritto esplicitamente; cartella predefinita `Music/FreeKmusic/Backup` (MediaStore) cambiabile dalla pagina Backup; finché la cartella non è scelta non scrive e la pagina dice «Scegli dove salvarlo»; test `test/services/backup/restored_device_test.dart`, `auto_backup_default_test.dart`.
  - Passi: 1) regola dell'identità; 2) default `autoBackup`; 3) desktop: cartella predefinita dell'app; 4) `whatsNew` (6 lingue).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/backup test/ui/backup_section_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: aggiornamento di un'installazione esistente non cambia `autoBackup`; installazione nuova lo accende.
- [x] 193.3 Restore: chiavi, staging, messaggi, residui, flusso (F-307, F-308, F-314, F-316, F-133)
  - File: `restore_service.dart` («Sostituisci» toglie tutto `kIdKeyedKeys` prima di `applySettingsJson`; `applyPendingRestore` tiene lo staging finché ogni passo è riuscito e riprova i rimanenti al prossimo avvio con un avviso; `device_inventories`/`device_tracks` svuotati nello staging prima del marker `ready`; `codecore.sqlite.before-restore` cancellato dopo 3 avvii riusciti e visibile in Memoria; estrazione a flusso `writeContent(OutputFileStream)`), `RestoreException` con motivo tipizzato (backup di versione più nuova → «aggiorna l'app», zip estraneo → «non è un backup»), ARB, `test/services/backup/restore_stale_keys_test.dart` (ribaltato).
  - Passi: 1) ogni punto con il suo commit e test; 2) `v14` e `v28` ripristinati con entrambe le modalità.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/backup test/ui/restore_dialog_test.dart test/ui/backup_section_test.dart` + `flutter analyze`
  - Fatto quando: flip dei CHAR-DEFECT F-307/F-308; un backup più nuovo dà il messaggio giusto.
- [x] 193.4 Trasloco: `downloads.json` e giornale perso (F-315, F-1105)
  - File: `move_apply.dart` (`downloads.json` rimappato con il `fileMap`; nei backup non si scrive più se nessun restore lo legge), `share/move_journal.dart:90-92,124-125`, `move_copy.dart:20,441-451` (caso `MoveSkip` «già lì»; giornale illeggibile o non salvato → i file già presenti con stessa dimensione e sha256 si riconoscono invece di diventare «(2)»; l'utente è avvisato), test `test/services/share/move_journal_test.dart`.
  - Passi: 1) test che riproduce il doppione; 2) correzione; 3) avviso nel riepilogo.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_journal_test.dart test/services/share/move_copy_test.dart test/services/share/move_apply_test.dart test/services/share/move_end_to_end_test.dart` + `flutter analyze`
  - Fatto quando: giornale corrotto → nessuna copia «(2)»; limite noto della fase 180 chiuso.
- [x] 193.5 Potatura degli episodi podcast (F-317)
  - File: `podcast_repository.dart`, avvio/aggiornamento feed, test `test/data/podcast_prune_test.dart`.
  - Passi: 1) potatura a runtime (non in migrazione) degli episodi non ascoltati e non scaricati usciti dal feed da oltre N giorni; 2) descrizione nuova limitata a ~4 KB; righe esistenti non toccate; 3) N documentato.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/podcast_prune_test.dart test/data/podcast_stream_rows_test.dart` + `flutter analyze`
  - Fatto quando: episodi ascoltati, scaricati o in coda mai potati.
- [x] 193.6 Prova sul telefono e documenti (F-303)
  - File: `../architettura/sync-backup-jam.md`, `../architettura/piattaforme.md`, `../features.md` (FE-199/201), `../guida/backup.md`.
  - Passi: 1) Mi A3: `adb shell bmgr backupnow com.freekmusic.player` e `bmgr restore`: DB e preferenze dentro, niente identità TLS e nuovo `deviceId`; 2) a fine prova ripulire; 3) note di versione: i backup nuovi (v29) sono rifiutati dalla 1.9.0 con «non è un backup» (domanda aperta 3: accettato).
  - Comando mirato: `python3 scripts/check_docs_links.py`; prova adb
  - Fatto quando: prova riportata; documenti allineati.

## Criteri di fine fase
- Test mirati e JVM verdi, CI verde; `v14_backup.zip` e `v28_backup.zip` ripristinabili.

## Tocca a te
Un backup completo e un ripristino su un telefono vero (e la cartella del backup settimanale).

## Note di deviazione
- D-883 prevedeva `Music/FreeKmusic/Backup`: non è possibile (MediaStore rifiuta lo zip in `Music/`, `Primary directory Music not allowed`, Mi A3 Android 11, 6 dic 2026); i backup restano in `Documents/FreeKmusic`.
- Prova 193.6 sul Mi A3 (Android 11, 6 dic 2026): `app_flutter/codecore.sqlite` e `shared_prefs/FlutterSharedPreferences.xml` esistono, nessun WAL. `bmgr backupnow` / `restore` col trasporto locale: DB e impostazioni tornano (tema ripristinato), `files/` (identità) no; al primo avvio il Registro dice «preferences from another device» e il `deviceId` è stato rigenerato. Lo zip settimanale è finito in `Documents/FreeKmusic` (MediaStore ha rifiutato `Music/`).
- `whatsNew` è il file delle note di versione in italiano della prossima versione: al rilascio ci vanno una riga sul backup settimanale acceso di serie e una sui backup v29 rifiutati dalla 1.9.0 con «non è un backup».
- L'avviso di un ripristino applicato a metà sta nel Registro (AppLog), non in un dialogo.
