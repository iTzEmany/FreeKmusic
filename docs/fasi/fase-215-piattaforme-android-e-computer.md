# Fase 215 — Piattaforme: Android e computer

## Obiettivo
Android: cleartext solo per rete locale, Wi-Fi lock con timeout, `!!` tolti dai canali, permessi e `requestLegacyExternalStorage` motivati, canali con un solo tipo d'errore, audio focus/ducking provati. Computer: sospensione/ripresa e cambio dispositivo audio, tray che si rivaluta, licenza GPLv3 nel metainfo Flatpak.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (area piattaforma); `../refactor/audit-completo/rete.md` §7 (prove da dispositivo). Closes F-800, F-801, F-802, F-804, F-806, F-807, F-808, F-1328, F-1329, F-810, F-1330, F-811.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (licenza GPLv3 nel Flatpak), D-860 «Refactor «audit-completo»: cosa non si tocca».
Codice: `AndroidManifest.xml` (`usesCleartextTraffic`, permessi, FileProvider dell'updater), `ReceiveService.kt`, `ImportService.kt`, `*Channel.kt` (UpdateChannel, MediaPublisher, YtDlpChannel), `linux/` metainfo Flatpak, `lib/services/window/`, `tray`. Area: `../architettura/piattaforme.md`.
**Telefoni**: Mi A3 `0d7ae9df206e` e Redmi `8bbad1cd` (solo l'app), volume 0, solo `device.sh`.

## Task
- [x] 215.1 Rete in chiaro solo locale (F-804) — prova sul telefono da fare
  - File: nuovo `res/xml/network_security_config.xml` (cleartext solo per RFC1918 e `.local`), `AndroidManifest.xml`, verifica che ogni URL Internet è https (grep e test), test JVM.
  - Passi: 1) config; 2) LAN, Jam e Continua provati sul telefono; 3) i feed RSS http noti: dichiararli o forzare https.
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug` + prova adb
  - Fatto quando: invio LAN funziona; una richiesta http a un host pubblico fallisce.
- [x] 215.2 Lock Wi-Fi con timeout e canali senza `!!` (F-800, F-801, F-802, F-1328)
  - File: `ReceiveService.kt`, `ImportService.kt` (timeout coerente col WakeLock di 6 h), `MethodChannel` (argomenti controllati, `result.error` tipizzato), un solo tipo d'errore Dart per i tre canali, test JVM e `test/services/android/channel_errors_test.dart`.
  - Passi: 1) test con argomento mancante (oggi crash); 2) correzione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/android` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH ./gradlew :app:testDebugUnitTest` (da `android/`)
  - Fatto quando: nessun `!!` sugli argomenti; lock rilasciato al timeout.
- [x] 215.3 Permessi e manifest (F-806, F-807, F-808)
  - File: `AndroidManifest.xml` (`REQUEST_INSTALL_PACKAGES` e FileProvider solo dove serve nelle varianti lite/F-D; permessi più larghi della motivazione ridotti; `requestLegacyExternalStorage` tolto), test JVM che legge il manifest.
  - Passi: 1) test per sorgente di ogni permesso; 2) APK compilato per i due flavor.
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug` (full) e `--flavor lite` se esiste
  - Fatto quando: ogni permesso ha una motivazione scritta nel manifest.
- [ ] 215.4 Audio focus, ducking, becoming-noisy (F-1329)
  - File: nuovo `test/services/audio/audio_focus_test.dart` (comportamento dichiarato dalle librerie `just_audio`/`audio_service`), eventuale gestione esplicita se la prova mostra un buco.
  - Passi: 1) prova adb: chiamata/notifica che abbassa; cuffie staccate → pausa; 2) se i default bastano, scriverlo in `piattaforme.md`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/audio_focus_test.dart` + prova adb (volume 0)
  - Fatto quando: comportamento provato e documentato.
- [x] 215.5 Computer: sospensione/ripresa, dispositivo audio, tray, Flatpak (F-810, F-1330, F-811)
  - File: `lib/services/window/` e audio desktop (ripresa dopo sospensione: riaprire il backend e riprendere se stava suonando; cambio dispositivo audio), `tray` (il controllo «tray disponibile» si rivaluta; chiudere non nasconde la finestra se il tray non c'è), metainfo Flatpak (`GPL-3.0-or-later` invece di `LicenseRef-proprietary`), test.
  - Passi: 1) test con eventi finti; 2) prova Linux sotto Xvfb con `FREEKMUSIC_NON_UNIQUE=1`; 3) Windows: nota di prova a mano.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/window test/services/tray` + `flutter analyze`
  - Fatto quando: metainfo valido (`appstreamcli validate` se disponibile) e licenza giusta.
- [ ] 215.6 Documento d'area
  - File: `../architettura/piattaforme.md` (rete in chiaro, canali, permessi, audio focus, desktop), `../99-rischi-e-fallback.md` (riga 200 Companion «non verificabile», F-807).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati e JVM verdi, APK compilato per i flavor, CI verde.

## Tocca a te
Android Auto e una chiamata vera con la musica in riproduzione; sospensione/ripresa su un computer vero.

## Note di deviazione
(vuoto)
