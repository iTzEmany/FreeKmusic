# Fase 225 — Testi: nativi in sei lingue, chiavi morte, stringhe fisse

## Obiettivo
Tutto ciò che l'utente legge è nelle sei lingue: azioni della notifica multimediale, nomi dei canali di notifica Android, stringhe di widget e tile (fr/pt mancanti), nome del tile; le 51 chiavi ARB morte sono tolte; i 4 testi fissi in Dart passano da ARB; traduzioni identiche all'italiano controllate; parole inglesi nelle stringhe italiane corrette. Un test impedisce il ritorno di chiavi inutilizzate e di testo fisso nella UI.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §3 «Copertura delle scelte già prese (copy)»; `../refactor/audit-completo/rete.md` §4 (stringhe fisse = 0, `test/ui/no_hardcoded_strings_test.dart`). Closes F-900, F-901, F-902, F-1402, F-903, F-905, F-910.
Decisioni: D-875 «Testi non tradotti (F-1402, F-901, F-902)» (notifica multimediale, canali e widget/tile nelle 6 lingue).
Codice: `lib/l10n/*.arb` (it/en/de/es/fr/pt), `scripts/arb_add.py`, `ImportService.kt:106`, `ShareNotifications.kt:25,29`, `android/app/src/main/res/values*/strings.xml`, `codecore_audio_handler.dart:1817-1818,2327` (`MediaControl.skipToPrevious/play/pause` con label di default inglesi), `media_session_publisher.dart` (dopo la 203). Area: `../architettura/ui-e-design.md`.
**Telefoni**: Mi A3, volume 0, per `dumpsys notification` in italiano e in un'altra lingua.

## Task
- [x] 225.1 Chiavi ARB morte (prima di rinominare altro) (F-900)
  - File: i 6 `lib/l10n/*.arb` (51 chiavi mai usate in `lib/`), nuovo `test/l10n/no_unused_keys_test.dart`, `flutter gen-l10n`.
  - Passi: 1) script che elenca le chiavi senza riferimenti; 2) rimozione dalle 6 lingue; 3) il test fallisce per una chiave senza uso (con eccezioni elencate se riflessione).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n` + `flutter gen-l10n` (nessun diff) + `flutter analyze`
  - Fatto quando: 2517 − 51 chiavi uguali nelle 6 lingue; test verde.
- [x] 225.2 Notifica multimediale tradotta (F-1402)
  - File: `codecore_audio_handler.dart`/`media_session_publisher.dart` (azioni `MediaControl` con etichette da ARB: Precedente, Riproduci, Pausa, Successivo, nelle 6 lingue, aggiornate al cambio lingua), test `test/services/audio/media_controls_l10n_test.dart`.
  - Passi: 1) le etichette passano da una porta `labels(locale)`; 2) prova adb: `dumpsys notification` mostra «Precedente», «Riproduci», «Successivo».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/media_controls_l10n_test.dart test/services/audio/publish_sequence_characterization_test.dart` + `flutter analyze`
  - Fatto quando: azioni in italiano sul telefono; sequenza pubblicata invariata a parte le etichette (flip documentato).
- [x] 225.3 Canali di notifica, widget e tile nelle sei lingue (F-901, F-902)
  - File: `ImportService.kt`, `ShareNotifications.kt` (nomi dei canali da risorse `strings.xml` per le 6 lingue, oppure nome passato da Dart), `values-fr`, `values-pt` per le 7 stringhe di widget/tile mancanti, etichetta del tile tradotta; test JVM che confronta le chiavi dei `strings.xml` fra lingue.
  - Passi: 1) test JVM di parità fra lingue; 2) i canali già creati si aggiornano (stesso id, nome nuovo).
  - Comando mirato: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH ./gradlew :app:testDebugUnitTest` (da `android/`) + `flutter build apk --debug`
  - Fatto quando: prova adb con lingua del telefono francese e portoghese: canali e widget tradotti.
- [x] 225.4 Testo fisso, traduzioni identiche, parole inglesi (F-903, F-905, F-910)
  - File: i 4 testi fissi residui in Dart (`Top 20` e simili) → ARB; controllo a mano di `homeShuffleAllSub` e `activityDownload` (e altre identiche all'italiano) in en/de/es/fr/pt; parole inglesi nelle stringhe italiane; nuovo `test/ui/no_hardcoded_strings_test.dart` (cerca `Text('…lettere…')`, `tooltip: '…'`, `semanticsLabel: '…'` in `lib/ui` e `lib/services/android`, con eccezioni che si accorciano).
  - Passi: 1) test; 2) correzioni; 3) `scripts/arb_add.py` per le chiavi nuove.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/no_hardcoded_strings_test.dart test/l10n/arb_test.dart test/ui/no_separator_literals_test.dart` + `flutter gen-l10n`
  - Fatto quando: stringhe fisse = 0 fuori dalle eccezioni motivate.
- [x] 225.5 Documento d'area (F-901, F-902, F-1402)
  - File: `../architettura/ui-e-design.md` (§ Testi: tutto nelle 6 lingue, anche nativo; test che lo garantiscono).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati e JVM verdi, APK compilato, CI verde.

## Tocca a te
Cambiare la lingua del telefono e guardare notifica, widget e tile.

## Note di deviazione
- Le chiavi ARB morte sono 55, non 51 (conteggio sul codice di oggi): restano 2531 chiavi uguali nelle 6 lingue.
- 225.4: i testi fissi indicati dall'audit erano già nell'ARB; il lavoro si riduce alla guardia `no_hardcoded_strings_test.dart` (traduzioni identiche e parole inglesi: nessuna modifica, vedi D-1036).
- Le stringhe native (canali, widget, tile) seguono la lingua del telefono; i pulsanti della notifica multimediale seguono la lingua scelta nell'app (le risorse Android non possono seguire l'impostazione interna).
