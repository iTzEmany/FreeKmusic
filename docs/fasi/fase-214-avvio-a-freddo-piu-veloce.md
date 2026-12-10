# Fase 214 — Avvio a freddo più veloce

## Obiettivo
Il primo frame arriva molto prima: gli ~17 `await` sequenziali prima di `runApp` (restore pendente, cartella copertine, `AudioService.init`, `SettingsStore.open`, migrazione D-665, ponte widget, nome/modello dispositivo, posizione, cache streaming, finestra, tray) passano in parallelo o dopo il primo frame, con splash al posto della finestra nera. Obiettivo: mediana d'avvio sul Mi A3 (release perf) ≤ baseline di `misure.md`, con riduzione misurata e riportata.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (F-215, F-700 unito, F-1400); `../refactor/audit-completo/rete.md` §4 (avvio non peggiora oltre +5%; obiettivo ≤ baseline). Closes F-215 (F-700 unito).
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (misure su build di release).
Codice: `lib/main.dart:~100-330` (`runApp` a :334), `PerfProbe`, `startupSettledProvider`, `scripts/perf_device.py`. Dipende dalle fasi 190-191 (store) e 194 (gestore errori). Area: `../architettura/qualita-e-rilascio.md` (Perf).
**Telefoni**: Mi A3 `0d7ae9df206e`, volume 0, solo `device.sh`.

## Task
- [x] 214.1 Mappa delle dipendenze dell'avvio e test di ordine (F-215)
  - File: `lib/main.dart`, nuovo `lib/core/startup.dart` (fasi: critica → primo frame → differita), test `test/core/startup_test.dart`.
  - Passi: 1) elenco di cosa serve davvero prima del primo frame (impostazioni, tema, DB); 2) il resto in `Future.wait` o dopo il frame con `startupSettledProvider`; 3) `applyPendingRestore` resta prima di aprire il DB.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/startup_test.dart test/providers/startup_test.dart` + `flutter analyze`
  - Fatto quando: ordine documentato e provato; nessun passo differito fa crashare l'uso immediato.
- [x] 214.2 Parallelismo e splash (F-215)
  - File: `main.dart` (`deviceName` + `deviceModel` + `effectiveLocation` + `StreamCache.openWithFallback` + `WindowState.start` + tray in parallelo), splash nativo Android (`launch_background`/`SplashScreen` API) con colori del tema.
  - Passi: 1) un'operazione per commit; 2) schermata nera sostituita da splash.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/core` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: APK compilato; nessun rosso nei test d'avvio.
- [ ] 214.3 Misura sul Mi A3 (release perf) (F-215)
  - File: `docs/refactor/audit-completo/misure.md` (riga «dopo avvio»).
  - Passi: 1) `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 0d7ae9df206e --label avvio --runs 5` (volume 0), mediana degli avvii; 2) confronto con `base`; 3) ripulire il telefono e `cleanup.sh ram --stop`.
  - Comando mirato: il comando sopra, dentro `watch.sh --heavy 40m`
  - Fatto quando: mediana ≤ baseline (obiettivo: –30%); altrimenti nota con la causa.
- [x] 214.4 Documento d'area (F-215)
  - File: `../architettura/qualita-e-rilascio.md` (§ Perf: avvio a fasi).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, APK compilato, CI verde, misura riportata in `misure.md`.

## Tocca a te
Avviare l'app dopo un riavvio del telefono e dire se la differenza si sente.

## Note di deviazione
(vuoto)
