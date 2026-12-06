# Fase 191 — File delle impostazioni sul computer e ripresa della sessione

## Obiettivo
Su Linux e Windows le impostazioni stanno in un file nostro (`settings.json`), scritto con file temporaneo + rinomina, con copia di riserva letta se il file è rotto e scritture raggruppate; i valori attuali migrano al primo avvio dal file di `shared_preferences`. La sessione di riproduzione sta in una chiave sola, una coda senza id di libreria non sovrascrive l'ultima coda reale, la posizione di un brano online non finisce sul brano di libreria successivo, e la persistenza parte subito e salva in pausa/uscita. Restano fuori: lo spezzamento del handler (fasi 202-203).

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §2.6 (forma, scrittura, copia di riserva, lettura in ordine, migrazione, rollback), §2.9 (sessione in una chiave), §1.4 (`AtomicJsonFile`); `../refactor/audit-completo/rete.md` §3 (`json_file_store_test`) e §7. Closes F-300 (F-1302 unito), F-1300, F-1301, F-1303.
Decisioni: D-870 «Impostazioni su desktop (F-300)», D-876 «Refactor «audit-completo»: scelte senza alternative vere» (ripresa corretta).
Codice: `~/.pub-cache/.../shared_preferences_linux-2.4.1/lib/shared_preferences_linux.dart:393` (e windows:394), `settings_store.dart:1148-1168` (`writePlayback`), `playback_persistence.dart:23,57-91,126`, `main.dart:228`, `codecore_audio_handler.dart` `restore()`. Area: `../architettura/libreria-e-dati.md`, `../architettura/riproduzione-e-coda.md`.

## Task
- [x] 191.1 `AtomicJsonFile` e `writeAtomic` (F-300)
  - File: nuovo `lib/core/files/atomic_file.dart` (tmp nella stessa cartella + `flush(flushToDisk: true)` + `rename`; `AtomicJsonFile` con cache in memoria, una scrittura alla volta, `.bak`), test nuovo `test/core/files/atomic_file_test.dart`.
  - Passi: 1) una sola scrittura per volta; 2) kill simulato fra tmp e rename lascia il file vecchio; 3) non gira mai sincrono sul thread UI; 4) le altre copie di tmp+rename passano all'aiuto nella fase 198.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/files/atomic_file_test.dart` + `flutter analyze`
  - Fatto quando: test con file troncato, `.tmp` rimasto e scritture concorrenti verdi.
- [x] 191.2 `JsonFileStore` per Linux e Windows
  - File: nuovo `lib/data/settings/json_file_store.dart` (implementa `KeyValueStore`; `<appSupport>/settings.json` con `format`, `savedAt`, `migratedFrom`, `values`), `lib/main.dart` (`SettingsStore.open()` protetto), test nuovo `test/services/desktop/json_file_store_test.dart` e `settings_file_desktop_characterization_test.dart` (ribaltato).
  - Passi: 1) lettura in ordine: `settings.json` → se illeggibile `settings.json.corrupt-<ms>` e `.bak` → file del plugin → vuoto con avviso una volta; mai crash; 2) migrazione al primo avvio leggendo `shared_preferences.json` come testo (solo chiavi con prefisso `flutter.`, prefisso tolto) senza toccare il file del plugin; 3) scritture raggruppate: 500 ms dopo l'ultima modifica, al massimo ogni 2 s in riproduzione, subito su `paused/hidden/detached`, chiusura finestra, riavvio, aggiornamento (`flush()`); 4) copia `.bak` dopo un avvio riuscito (`startupSettledProvider`); 5) il backup genera `settings.json` da `KeyValueStore` (formato invariato); 6) Android resta `SharedPreferences`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/desktop/json_file_store_test.dart test/data/settings_file_desktop_characterization_test.dart test/data/settings_prefs_fixture_test.dart test/data/settings_roundtrip_test.dart` + `flutter analyze`
  - Fatto quando: troncato, vuoto, tipo sbagliato, `.tmp`, `.bak` rotto, tutti i tipi, chiavi senza prefisso, scritture concorrenti, giro `AppSettings` tutti verdi; flip del CHAR-DEFECT F-300.
- [x] 191.3 Prova sul computer (Linux sotto Xvfb) e Windows (F-300)
  - File: `integration_test/desktop_flow_test.dart` (riavvio con `settings.json` rotto), job Windows della CI.
  - Passi: 1) sotto `HOME=<scratch>/home env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a ...` e `FREEKMUSIC_NON_UNIQUE=1`: avvio con il file del plugin, poi con `settings.json` troncato → riparte dalla copia; 2) `rename` su Windows lo prova il job Windows della CI.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test integration_test/desktop_flow_test.dart -d linux` (dentro `xvfb-run`)
  - Fatto quando: l'app riparte con avviso e impostazioni dalla copia; CI Windows verde.
- [x] 191.4 Sessione di riproduzione in una chiave (F-1302 dentro F-300, F-1301)
  - File: `settings_store.dart` (`playbackSession` JSON `{ids, index, positionMs, context…}` con una sola `set`; lettura: chiave nuova, se manca le 10 vecchie), `playback_persistence.dart:23` (una coda senza id di libreria **non scrive**), `test/providers/playback_session_keys_test.dart` (ribaltato).
  - Passi: 1) scrittura in una `set`; 2) la coda di sole voci online/radio non sovrascrive l'ultima coda reale; 3) nella versione successiva si rimuovono le 10 chiavi vecchie (`kRetiredSettingKeys`); 4) ritorno alla 1.9.0: trova l'ultima coda salvata (innocuo).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/playback_session_keys_test.dart test/services/audio/playback_persistence_test.dart test/services/audio/restore_characterization_test.dart` + `flutter analyze`
  - Fatto quando: flip dei CHAR-DEFECT F-1301; lettura di entrambe le forme provata.
- [x] 191.5 Posizione ripristinata sul brano giusto e salvataggio in pausa/uscita (F-1300, F-1303)
  - File: `codecore_audio_handler.dart` `restore()` (la posizione salvata di un brano online non si applica al brano di libreria successivo), `playback_persistence.dart` (`start()` subito, `flush()` in pausa e all'uscita), commit separati dallo spostamento di codice.
  - Passi: 1) test che riproduce F-1300 (restore con corrente online), poi la correzione; 2) salvataggio alla pausa e all'uscita; 3) `restore_characterization_test` ribaltato per i soli casi voluti, sequenza pubblicata invariata.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio test/providers/quit_app_test.dart` + `flutter analyze`
  - Fatto quando: coda mista ripristinata con la posizione del brano giusto; uscita forzata dopo una pausa → posizione salvata.
- [x] 191.6 Documenti d'area (F-300, F-1300, F-1301, F-1303)
  - File: `../architettura/libreria-e-dati.md` (file desktop, ordine di lettura, rollback), `../architettura/riproduzione-e-coda.md` (sessione), `../architettura/piattaforme.md`.
  - Passi: allineare; rollback: la 1.9.0 su PC rilegge il vecchio `shared_preferences.json` fermo al giorno dell'aggiornamento (accettato, domanda aperta 7) nelle note di versione.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documenti allineati.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde (Linux e Windows).

## Tocca a te
Una macchina Windows vera: avvio, riavvio con il file danneggiato a mano.

## Note di deviazione
- Rollback (domanda aperta 7, accettato): la 1.9.0 su PC rilegge il vecchio `shared_preferences.json`, fermo al giorno dell'aggiornamento. Va scritto nelle note di versione al rilascio.
- 191.5: `persistence.start()` parte dopo il `restore`, non prima: gli stati intermedi del ripristino sovrascriverebbero la sessione.
- F-1300 corretto anche dal lato del salvataggio (posizione di una voce online salvata 0): una posizione sbagliata già salvata si ripristina male una volta.
- Una coda di sole voci online tiene gli id e la posizione dell'ultima coda vera, ma salva volume, casuale e ripetizione; una coda vuota si salva vuota.
- Accettati: alla chiusura forzata (SIGTERM, uscita dal sistema) si possono perdere fino a 5 s di impostazioni; una sessione con un campo sbagliato si scarta intera e valgono le chiavi vecchie.
- Il collegamento dei `flush` in `main.dart` (osservatore del ciclo di vita, uscita, riavvio, aggiornamento) non ha test automatico oltre a 191.3.
- 191.3: il test d'integrazione (`desktop_flow_test.dart`, secondo `testWidgets`) prova il file reale con `JsonFileStore` + `SettingsStore`, non l'interfaccia; passa sotto Xvfb. Il job Windows della CI esegue `flutter test` su `test/` (atomic_file_test, json_file_store_test); Windows vera resta in «Tocca a te».
