# Fase 197 — Flutter 3.50 e pacchetti sbloccati

## Obiettivo
Passaggio da Flutter 3.47 a 3.50 (stabile 3.50.1): un PR per l'SDK con suite completa e prova sui dispositivi, poi in un solo PR `window_manager ^0.7.2` + `tray_manager ^0.9.2` + `nativeapi ^0.6.3`, poi `sodium ^4.1.5` e `xml ^7.2.0`; `desktop_drop` 0.9 solo quando `pub outdated` lo mostra risolvibile. Dimensioni dei binari e prestazioni non peggiorano oltre le soglie di `misure.md`.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §3.1-3.2 (D4, `desktop_drop`) e domanda aperta 1; `../refactor/audit-completo/rete.md` §4 (soglie: avvio +5%, APK +2%) e §7 (avvio dell'APK perf e dell'AppImage). Closes F-850 (resto).
Decisioni: D-890 «Flutter 3.50» (cambio dello stack, ultima fase delle dipendenze).
Codice: `pubspec.yaml` (`sdk`), `.github/workflows/*.yml` (versione Flutter in un solo posto dopo la fase 217; qui si modifica con Edit nel worktree principale), `window_host.dart:4`, `drop_overlay.dart`, `rss_parser.dart`, `jam_crypto`. Area: `../architettura/qualita-e-rilascio.md`, `../architettura/piattaforme.md`.

## Task
- [x] 197.1 SDK 3.50 (F-850)
  - File: `pubspec.yaml` (`sdk`), workflow CI, `.claude/pilot.md`/`CLAUDE.md` (versione dello stack, dopo la fase 228), `.flutter-version` se esiste.
  - Passi: 1) `flutter upgrade` alla 3.50.1 (verificata con `git ls-remote --tags`); 2) `flutter pub get`, analyze, correzioni di deprecazioni; 3) suite completa una volta in locale (`watch.sh --heavy`); 4) goldens: confrontati, rigenerati solo se la differenza è del motore.
  - Comando mirato: `flutter analyze` + `~/.claude/scripts/watch.sh --heavy 25m build/t350.log -- flutter test`
  - Fatto quando: analyze pulito e suite completa verde su 3.50.
- [x] 197.2 `window_manager`, `tray_manager`, `nativeapi` insieme (F-850)
  - File: `pubspec.yaml`, `window_host.dart`, `tray_service`, ogni `switch` su eventi nativeapi (esaustivi: casi nuovi in `ApplicationEvent`/`ViewEvent`/`WindowEvent`).
  - Passi: 1) grep degli `switch` prima; 2) i tre pacchetti nello stesso PR; 3) `VirtualWindowFrame` e import `material_ui` se usati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/window test/services/tray` + `flutter analyze`
  - Fatto quando: `flutter build linux` compila e l'app parte sotto Xvfb con `FREEKMUSIC_NON_UNIQUE=1`.
- [x] 197.3 `sodium ^4.1.5` e `xml ^7.2.0` (F-850)
  - File: `pubspec.yaml`, `rss_parser.dart` (deprecazioni di `DtdExternalId`/`XmlName`), test Jam e podcast.
  - Passi: 1) fixture di filo Jam verdi (ABI); 2) feed RSS di test.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam test/services/podcast test/services/online/rss_parser_test.dart` + `flutter analyze`
  - Fatto quando: fixture 1.9.0 della Jam verdi senza modifiche.
- [x] 197.4 Prova sui dispositivi e misure (F-850)
  - File: `docs/refactor/audit-completo/misure.md` (righe «dopo 3.50»).
  - Passi: 1) APK perf sul Mi A3 con `scripts/perf_device.py 0d7ae9df206e --label f350 --runs 5` (volume 0): avvio, jank, PSS contro la base; 2) dimensione APK e AppImage (`scripts/package-appimage.sh`); 3) AppImage avviata su Linux sotto Xvfb; 4) job `integration-linux`.
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 0d7ae9df206e --label f350 --runs 5`
  - Fatto quando: avvio ≤ base +5%, APK ≤ base +2%; altrimenti nota di deviazione con la causa.
- [x] 197.5 `desktop_drop` 0.9 (solo se risolvibile) (F-850)
  - File: `ui/shell/drop_overlay.dart` (`onDragDone(DropDoneDetails)` → `onDrop(DropDetails)`, `files` → `items`, `enable` → `enabled`).
  - Passi: 1) `flutter pub outdated` mostra `cross_file` 0.4 risolvibile? se no, il task resta aperto con una riga nelle note; 2) se sì, riscrittura e test.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/drop_overlay_test.dart` + `flutter analyze`
  - Fatto quando: aggiornato, oppure nota «in attesa di `cross_file` 0.4».
- [x] 197.6 Documenti (F-850)
  - File: `../architettura/00-panoramica.md`, `qualita-e-rilascio.md`, `piattaforme.md` (stack 3.50).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: stack aggiornato ovunque.

## Criteri di fine fase
- Suite completa verde su 3.50 (CI Linux e Windows), analyze pulito; misure dentro le soglie.

## Tocca a te
Avviare a mano AppImage su Linux e l'installer su Windows; confermare l'uso della 3.50 nei documenti.

## Note di deviazione
- 197.1: con la 3.50 `package:flutter/material.dart` è deprecato: 580 import spostati su `material_ui` (D-969). Suite completa locale lanciata una volta su 3.47→3.50 prima di nativeapi (non compilava); dopo, la suite completa l'ha eseguita la CI. Golden «track actions sheet» rigenerato: era vecchio dal cambio d'etichetta di 5e93abb4 e il confronto della 3.50 non lo tollera più (layout identico).
- 197.2: oltre ai tre pacchetti, la build Android voleva AGP 9.1.1 e il cargokit di `metadata_god` non leggeva `compileSdk` «android-37.0» (D-972). Nessun test di finestra o tray esiste: verificato con build Linux e avvio sotto Xvfb.
- 197.3: nessuna deprecazione in `rss_parser.dart`; il test è in `test/services/podcast/`.
- 197.4: misure contro una base 3.47 presa lo stesso giorno (`misure.md`, «Dopo Flutter 3.50»): avvio −3,5 %, APK −0,02 %, AppImage +0,23 %. Il raster peggiora nelle viste della Libreria (p90 ~17 ms): in `prossimi-lavori.md`. APK costruiti con la chiave di debug (il `key.properties` locale punta a un keystore che non c'è). Lo scenario «Apri album» di `perf_device.py` parte ora dalla scheda Album.
- 197.5: non fatto: `desktop_drop` 0.9.2 vuole `cross_file` 0.4, `share_plus` 13.3.1 è a 0.3 (D-970).
- CI: 25 test rossi su 3.50 per due cambi del framework: `IgnorePointer` ora blocca le azioni di semantica (regressione vera dell'anello di avanzamento con TalkBack, corretta) e `find.byTooltip` non vede i `Tooltip` con `excludeFromSemantics` (D-971).
