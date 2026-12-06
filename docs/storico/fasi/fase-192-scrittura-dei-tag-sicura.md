# Fase 192 — Scrittura dei tag sicura (Android) e lettura che conserva i dati

## Obiettivo
Su Android la scrittura dei tag non può più troncare il file dell'utente: copia dell'originale sempre, giornale, installazione MediaStore con `replace`, verifica per sha256, ripristino dell'originale in caso di errore e pulizia dei residui all'avvio; il ripristino di un backup dei tag passa dallo stesso percorso; una lettura tag fallita non sovrascrive più una riga buona con una «sconosciuta». I backup dei tag hanno un tetto più basso su Android e si possono eliminare da Memoria.

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §2.7 (flusso 1-8, rollback), §2.9 (F-1104, F-311); `../refactor/audit-completo/rete.md` §2 C (25) e §7 (prove con `am force-stop`). Closes F-301 (F-803 unito), F-302, F-310, F-311, F-1104.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (tag Android scritti su copia e verificati; lettura dei tag fallita che conserva i dati).
Codice: `android/app/src/main/kotlin/com/codecore/player/MediaPublishBridge.kt:101`, `SaveFileBridge.kt:87`, `lib/services/online/media_publisher.dart:85-104`, `lib/services/tags/safe_tag_writer.dart:12-13,83`, `tags/tag_backups.dart:149-151`, `library/download_tagger.dart:183`, `audio_metadata_tag_reader.dart:81-83`, `library_scanner.dart:121,206-231`, `track_repository.dart:88-104`. Area: `../architettura/libreria-e-dati.md`, `../architettura/piattaforme.md`.
**Telefoni**: Mi A3 `0d7ae9df206e` e Redmi `8bbad1cd` (solo l'app, D-502), volume 0, solo `device.sh`, copiando solo file di prova; a fine prova togliere tutto.

## Task
- [x] 192.1 Kotlin: niente `!!` e niente troncamento
  - File: `MediaPublishBridge.kt` (`openOutputStream` nullo → `result.error("no_output")` e cancellazione della riga pendente), `SaveFileBridge.kt:87`, `android/app/src/test/.../MediaPublishBridgeTest.kt` (ribaltato).
  - Passi: 1) via i `!!`; 2) l'installazione usa `replace` e non `"wt"` su un file già pubblicato; 3) errore tipizzato verso Dart.
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH ./gradlew :app:testDebugUnitTest` (da `android/`) + `flutter analyze`
  - Fatto quando: flip del CHAR-DEFECT F-301 nello stesso commit; test JVM verdi.
- [x] 192.2 Giornale `tagwork/` e flusso su copia verificata
  - File: `safe_tag_writer.dart`, `media_publisher.dart`, `download_tagger.dart:183` (`backup: false` crea comunque `tagwork/<uuid>.orig`), nuovo `lib/services/tags/tag_work_journal.dart`, test nuovo `test/services/tags/safe_tag_writer_journal_test.dart` con un MediaStore finto che fallisce a ogni passo.
  - Passi: 1) controllo spazio libero ≥ 2 × dimensione + margine prima di toccare; 2) copia originale sempre; 3) giornale con destinazione, copia, file nuovo, sha256 e dimensione (scrittura atomica con `AtomicJsonFile`); 4) `installTagged`, rilettura, confronto con il giornale; 5) riuscita → cancella giornale e `.orig`; fallimento → reinstalla l'originale con lo stesso `replace`, verifica sha256, errore all'utente; 6) all'avvio, per ogni giornale: destinazione = nuovo → pulizia, = originale → pulizia, altro (troncato) → reinstalla l'originale; poi via i `tagwork/*` senza giornale e i `.bak` senza `.json` (F-310).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/tags test/services/tag_writer_test.dart test/services/online/download_tagger_test.dart` + `flutter analyze`
  - Fatto quando: per ogni passo di fallimento il file dell'utente è identico all'originale (test); il commento di `safe_tag_writer.dart` torna vero.
- [x] 192.3 Ripristino dei backup dei tag (F-302) e tetto (F-311)
  - File: `tags/tag_backups.dart` (`installFile` → `installTagged` sui file MediaStore), tetto più basso su Android, «Elimina copie dei tag» in `memory_screen.dart`, ARB, test `test/providers/tag_backups_provider_test.dart`.
  - Passi: 1) niente rename semplice su file dell'app in Music; 2) tetto Android ridotto (valore in `libreria-e-dati.md`); 3) pulsante che svuota le copie con conferma.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/tag_backups_provider_test.dart test/services/tags test/ui/memory_screen_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: ripristino riuscito nel test con MediaStore finto che rifiuta il rename.
- [x] 192.4 Lettura tag fallita: la riga non si sovrascrive (F-1104)
  - File: `audio_metadata_tag_reader.dart` (`TagInfo.failed`), `library_scanner.dart`, `track_repository.dart:88-104`, test `test/services/library/library_scanner_test.dart`.
  - Passi: 1) se entrambi i lettori falliscono lo scanner non scrive la riga e non aggiorna size/mtime; 2) la scansione successiva riprova; 3) riga nuova (mai vista) → creata come oggi con titolo dal nome file.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library test/data/track_repository_test.dart` + `flutter analyze`
  - Fatto quando: un file bloccato durante la scansione non cancella titolo, artista e durata già salvati.
- [x] 192.5 Prova sul telefono (scrittura interrotta) (F-301, F-302)
  - File: nessun codice se passa; esito nelle note.
  - Passi: 1) Mi A3: scrivere i tag su un file di prova e fare `am force-stop` a metà copia; riavvio → il giornale riporta l'originale e il file si riproduce; 2) scrittura riuscita e verifica sha256; 3) ripristino di un backup dei tag; 4) ripulire il telefono e `cleanup.sh ram --stop`.
  - Comando mirato: `~/.claude/scripts/device.sh` (come nel profilo) + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: file di prova identico (sha256) dopo l'interruzione.
- [x] 192.6 Documenti d'area (F-301, F-310, F-311)
  - File: `../architettura/libreria-e-dati.md` (flusso e `tagwork/`), `../architettura/piattaforme.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documenti allineati.

## Criteri di fine fase
- Test mirati e JVM verdi, APK debug compilato, CI verde; prova adb riuscita.

## Tocca a te
Scrivere i tag su qualche brano vero dopo aver fatto un backup completo.

## Note di deviazione
- `replace` del ponte Android resta in modalità `"wt"` sullo stesso uri (come la copia in Music già registrata: FUSE rifiuta rinomine e file di appoggio in `Music/`): un'uccisione dell'app durante la copia lascia il file troncato. Lo coprono il giornale, l'originale verificato (`.bak` o `tagwork/<uuid>.orig`) e il ripristino all'avvio; fino ad allora il file può essere visto o scansionato troncato.
- F-1104 per i file nuovi: la riga si crea comunque (titolo dal nome file) ma con `size`/`mtime` a 0, così la scansione successiva rilegge il file; per i file già noti la riga resta com'è. «Ripristina dai tag del file» (`TrackEditor.restoreFromFile`) con lettura fallita non cambia nulla (solo log).
- In Memoria la riga si chiama «Copie dei tag» e il pulsante di conferma «Svuota»; passa dalla coda di `SafeTagWriter` (come il ripristino di un backup), mai in parallelo a una scrittura.
- Verifica dell'originale prima dell'installazione (compare-and-swap), niente scritture su un percorso con un giornale in sospeso («recovery pending»), una coda per cartella `tagwork/` condivisa dalle istanze, giornali vincolanti per i `.bak` (`TagBackupStore.workDir`), recupero con cartella mancante o file cambiato dall'utente: vedi `docs/architettura/libreria-e-dati.md`.
- 192.5 (Mi A3, Android 11, 6 dic): file di prova da 112 MB, voce MediaStore dell'app (`owner_package_name` impostato con `content update`, perché l'app pubblica solo download e ricezioni). `am force-stop` con la destinazione a 0 byte (troncata da `"wt"`): al riavvio il recupero ha reinstallato l'originale (sha256 identico) e il brano si riproduce; il giornale sparisce dopo 30–50 s (il recupero parte dopo l'avvio assestato). Scrittura riuscita (sha256 nuovo, titolo riletto, `tagwork/` vuota) e ripristino dal backup dei tag (sha256 di nuovo l'originale). Una scrittura su 112 MB dura circa 35 s: da guardare nelle fasi delle prestazioni.
