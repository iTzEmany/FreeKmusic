# Fase 180 — Trasloco: ripresa, avanzamento e riepilogo

## Obiettivo
Il trasloco regge le interruzioni e si segue: rete caduta o schermo spento → riprende da dove era saltando i file già copiati e verificati; su Android un servizio in primo piano tiene vivi entrambi i dispositivi;
avanzamento su entrambi (fase, N di M file, GB, tempo stimato, «Annulla»), avviso per il nuovo in versione lite, riepilogo finale con i file saltati e il motivo, testi in sei lingue. Restano fuori: ciò che è già nella 179. Idea I-15.

## Riferimenti
Requisiti R-374…R-376, R-378, R-380 in `../feature/feature-trasloco.md`. Dipende dalla fase 179. Decisioni del kickoff del 30/11: D-799 (Trasloco (I-15)), D-801 (Aspetto del trasloco (I-15)), D-802 (Architettura dei pacchetti A-E).
Architettura: `../architettura/sync-backup-jam.md` § «Trasloco (I-15) — progetto» (parti giornale e ripresa) e `../architettura/piattaforme.md` § «Rimandi dal kickoff del 30/11 (Android)» (servizio in primo piano e `WifiLock`). Rischi R133, R134, R135 in `../99-rischi-e-fallback.md`.
**Specifica visiva**: `../mockups/trasloco/a-procedura/index.html` (schermata di avanzamento e riepilogo). Nessuna migrazione. File di lavoro `<appSupportDir>/move/journal.json` sul nuovo, fuori dal backup.
Codice: `lib/services/share/move_*.dart` e `lib/providers/move_providers.dart` e `lib/ui/screens/move/` (fase 179), `ReceiveService.kt` (servizio `specialUse`, già in primo piano per la ricezione), `WifiManager.WifiLock` (`WIFI_MODE_FULL_HIGH_PERF`, permesso `WAKE_LOCK` già presente), `SemanticsService.announce` (D-541), flavor lite/full.
**Verifica sul telefono**: due telefoni di prova (Mi A3 `0d7ae9df206e` e Redmi `8bbad1cd`, solo l'app sul Redmi, D-502), volume 0, via `~/.claude/scripts/device.sh`; mai PIN nei comandi; a fine prova ripulire tutto.

## Task
- [x] 180.1 Giornale di ripresa
  - File: nuovo `lib/services/share/move_journal.dart` (`journal.json`: passaggio, impronta del manifest, voce per file con esito `done|skipped(motivo)` e dimensione; scritto dopo ogni file con rename atomico), uso in `move_client.dart` (alla ripartenza si saltano le voci il cui file c'è con la stessa dimensione e `sha256` verificato; gettone nuovo o rinnovato dal vecchio con `/move/start` ripetuto),
    test nuovo `test/services/share/move_journal_test.dart` con trasporto che cade a metà.
  - Passi: 1) interruzione dopo 2 di 5 file → la ripresa copia solo 3; 2) file `.part` incompleto ricominciato da capo; 3) manifest cambiato (libreria modificata sul vecchio) → ricalcolo solo dei file nuovi o cambiati; 4) spazio che finisce a metà → stop pulito con il giornale salvato e il numero mancante (R134); 5) «Annulla» ferma e lascia il vecchio invariato.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/move_journal_test.dart test/services/share/move_copy_test.dart test/services/share/move_end_to_end_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: interruzione dopo 2 di 5 → ripresa copia solo 3 e gli `sha256` finali sono tutti uguali (R-376); giornale corrotto → si riparte dal controllo dei file senza errori; vecchio identico prima e dopo (R-377 ancora vero).
- [x] 180.2 Servizio in primo piano e `WifiLock` su Android
  - File: `ReceiveService.kt` (testo «Trasloco in corso» e avvio/arresto da Dart su entrambi i lati, canale esistente), `WifiLock` `WIFI_MODE_FULL_HIGH_PERF` preso a inizio trasloco e rilasciato in ogni uscita (fine, errore, «Annulla»), `lib/providers/move_providers.dart` (chiamate al canale, no-op su desktop), test Dart con canale finto `test/providers/move_service_test.dart`.
  - Passi: 1) servizio acceso all'inizio e spento a fine o errore, anche se l'app è in background; 2) il `WifiLock` non resta mai preso dopo l'uscita; 3) nessun cambiamento al comportamento di ricezione di «Invia» (R130); 4) la prova a schermo spento è in 180.5.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/move_service_test.dart test/providers` + `flutter analyze` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: test del canale finto verdi (avvio, arresto in ogni uscita, no-op su desktop) e APK debug compilato senza errori (R-376, parte servizio, R133).
- [x] 180.3 Avanzamento, «Annulla» e avviso lite
  - File: `lib/ui/screens/move/` (schermata di avanzamento come il mockup A: fase «dati» / «file», N di M, GB copiati, tempo stimato, «Annulla»; su entrambi i dispositivi; avviso «I brani in streaming non suoneranno su questa versione» prima di iniziare se il nuovo è lite, `flavor` letto da `/move/start`),
    stato di avanzamento in `move_providers.dart` e rotta di stato sul vecchio per mostrare l'avanzamento anche lì (sotto `/move`), annuncio a tappe ogni 25% (`SemanticsService.announce`), test nuovo `test/ui/move_progress_test.dart` con trasporto finto.
  - Passi: 1) stima del tempo da velocità recente, non dal totale; 2) «Annulla» → trasferimento fermo, giornale conservato, vecchio invariato, gettone scaduto; 3) avviso lite solo nel flavor lite e prima di copiare.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/move_progress_test.dart test/ui/move_ui_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: valori aggiornati col trasporto finto, «Annulla» → fermo e vecchio invariato (R-375); flavor lite finto → avviso, full → niente (R-374); annuncio a tappe ogni 25% (R-380, parte annuncio).
- [x] 180.4 Riepilogo finale e testi in sei lingue
  - File: nuova schermata di riepilogo in `lib/ui/screens/move/` (brani, playlist, file copiati, file saltati con il motivo: illeggibile sul vecchio, hash diverso, nome rifiutato, spazio), tutti i testi del trasloco (anche quelli della 179) in `lib/l10n/` (it/en/de/es/fr/pt), semantiche di proposta, ruoli, avanzamento e riepilogo,
    test nuovo `test/ui/move_summary_test.dart` e `test/ui/talkback_labels_test.dart`.
  - Passi: 1) il riepilogo legge il giornale; 2) elenco dei saltati con il motivo (R135); 3) chiavi in sei lingue, `flutter gen-l10n` senza diff; 4) etichette TalkBack su tutte le schermate del trasloco.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/move_summary_test.dart test/ui/talkback_labels_test.dart test/ui/move_ui_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: riepilogo con i conteggi e un file illeggibile sul vecchio elencato fra i saltati col motivo (R-378); chiavi in sei lingue e semantiche verificate (R-380).
- [x] 180.5 Prova a due telefoni e documento d'area
  - File: nessun codice se la prova passa; `../architettura/sync-backup-jam.md` (sezione «Trasloco … — progetto» → «Trasloco» costruito, giornale e ripresa inclusi), `../architettura/piattaforme.md` (servizio e `WifiLock` costruiti, esito della prova), `../feature/feature-trasloco.md` (colonna «Fase» = 180 per R-374…R-376, R-378, R-380), `../99-rischi-e-fallback.md` solo se un rischio è cambiato.
  - Passi: 1) via adb e `device.sh` con Mi A3 e Redmi (volume 0, solo l'app): trasloco di una libreria di prova; 2) a metà, schermo spento 5 minuti (R133) e, in un secondo giro, rete spenta e riaccesa: la ripresa deve saltare i file già verificati; 3) controllo del riepilogo e del vecchio invariato (`sha256`); 4) a fine prova togliere tutto ciò che si è messo sul Redmi (D-502) e non lasciare processi accesi;
    5) esito nelle «Note di deviazione», spunte e documenti.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/ui/move_ui_test.dart test/ui/move_progress_test.dart test/ui/move_summary_test.dart` + `flutter analyze` + prova adb come sopra
  - Fatto quando: prova a due telefoni riuscita con schermo spento 5 minuti a metà e ripresa dopo interruzione che copia solo i file mancanti (R-376, R133); vecchio identico (R-377); documenti aggiornati senza «progetto» residuo.

## Criteri di fine fase
- Test mirati verdi e CI verde (suite completa).
- Prova adb a due telefoni riuscita e riportata; nessun file dell'utente toccato sui telefoni di prova.

## Tocca a te
Un trasloco vero fra i tuoi dispositivi (libreria vera) e un ascolto di controllo: solo tu puoi dire se tutto è tornato come prima; scegliere cosa fare del vecchio dopo (il trasloco non lo svuota mai).

## Note di deviazione

- La prova a due telefoni è stata fatta con il Mi A3 più istanze Linux (sotto `isolate.sh`): il Redmi era riservato a un'altra sessione.
- Non provati: «Sostituisci» sul telefono come nuovo (cancellerebbe la libreria vera), timeout del servizio in primo piano di Android 14+, risparmio batteria, Windows e macOS.
- Trovati dal breaker e corretti: «Annulla» sul vecchio o rete caduta a metà copia segnava i file restanti come saltati e mostrava «non abbinati» (ora `MoveFailure.stopped` / «non risponde», i file restano da copiare); servizio tenuto durante la scelta Sostituisci/Unisci (ora rilasciato); cartelle vuote dopo «Ricomincia da capo»; riepilogo che contava i brani del vecchio e non quelli arrivati; «Riprendi» prima del «Manda da qui» sul vecchio (ora attende fino a 2 min con un suggerimento); `.part` rimasti in `download-work` dopo un arresto forzato.
- Limite noto: giornale corrotto → le copie già fatte non si riconoscono e arrivano come doppioni «(2)». Il giornale si salva sul thread UI (a gruppi, al massimo ogni 2 s o 50 voci).
- Impronta di abbinamento diversa fra le due schermate (osservata dal breaker): non è nelle schermate del trasloco (non mostrano l'impronta); vedi la fase 179.

