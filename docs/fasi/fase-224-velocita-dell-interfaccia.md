# Fase 224 — Velocità dell'interfaccia

## Obiettivo
Meno memoria e meno lavoro inutile: tetto della `imageCache` anche sul desktop, decodifica con `cacheWidth/Height`, liste di revisione e piano d'import con costruzione pigra, nessun `setState` d'intero widget su timer da 1-3 s, un solo `BackdropFilter` che rispetta l'impostazione, Home che va a riposo, stalli nello scorrimento della griglia, provider family che si eliminano, `watch(settingsProvider)` con `select`. Misura sul Mi A3 con build di release perf: jank e PSS non peggiorano, gli scenari migliorano.

## Riferimenti
Piano: `../refactor/audit-completo/rete.md` §4 (jank p95/p99 non peggiore di +10%, PSS ≤ baseline +5%, 3 giri e mediana); `../refactor/audit-completo/analisi.md` (area interfaccia perf, provider). Closes F-200, F-214 (resto), F-400, F-401, F-406, F-408, F-409, F-702, F-703.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (misure su build di release), D-877 «Refactor «audit-completo»: direzione estetica» (nessun cambio visivo).
Codice: `lib/main.dart`/app (`imageCache`), liste di revisione e piano d'import, widget con timer, `BlurredChrome`, Home (animazioni sempre accese), griglia della Libreria, family stream (`.family` senza `autoDispose`), `scripts/perf_device.py`, `scripts/check_perf_labels.py`. Area: `../architettura/ui-e-design.md`, `../architettura/qualita-e-rilascio.md` (Perf).
**Telefoni**: Mi A3 `0d7ae9df206e` con build di release perf, volume 0, solo `device.sh`.

## Task
- [ ] 224.1 Immagini: cache e decodifica (F-400, F-409)
  - File: applicazione del tetto `imageCache` su tutte le piattaforme (desktop incluso), `cacheWidth/cacheHeight` sui widget immagine a dimensione fissa, test `test/ui/image_cache_cap_test.dart`.
  - Passi: 1) tetto per piattaforma in un solo punto; 2) elenco delle immagini senza dimensione di decodifica e correzione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/image_cache_cap_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: RSS desktop con la griglia a 3000 brani ≤ baseline (misura in 224.5).
- [ ] 224.2 Liste pigre e timer (F-401, F-406)
  - File: schermate di revisione/piano d'import (`ListView.builder`), widget che fanno `setState` dell'intero widget su un timer da 1-3 s (sostituiti da `ValueListenableBuilder`/`select` sul solo pezzo che cambia).
  - Passi: test con 5000 righe (`tester.pump` conta i widget costruiti).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/import_plan_screen_test.dart test/ui/library_check_sections_test.dart` + `flutter analyze`
  - Fatto quando: costruite solo le righe visibili.
- [ ] 224.3 Sfocatura, Home a riposo, scorrimento della griglia (F-408, F-702, F-703)
  - File: secondo `BackdropFilter` dentro `BlurredChrome` (rispetta `blurredChrome` e l'esclusione), Home (le animazioni si fermano a riposo, niente 60 fps da ferma), griglia della Libreria (stalli da 550 ms: miniature con priorità, decodifica fuori dallo scorrimento).
  - Passi: 1) test su `blurredChrome` spento → nessun `BackdropFilter`; 2) misura con `perf_device.py` (scenario griglia).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/blurred_chrome_test.dart test/ui/home_screen_test.dart` + `flutter analyze`
  - Fatto quando: Home ferma senza frame continui (`dumpsys gfxinfo`/log di `PerfProbe`).
- [ ] 224.4 Provider family e `select` (F-200, F-214)
  - File: provider `family` stream a `autoDispose` (uno stream drift vivo per chiave oggi), i 36 `watch(settingsProvider)` senza `select` rimasti.
  - Passi: 1) elenco con script; 2) un gruppo per commit; 3) test sul dispose.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: nessun family stream senza `autoDispose` dove la chiave varia; `watch(settingsProvider)` senza `select` = 0 fuori dalle eccezioni.
- [ ] 224.5 Misura sul Mi A3 e sul computer (F-702, F-703)
  - File: `docs/refactor/audit-completo/misure.md` (righe «dopo UI»).
  - Passi: 1) `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 0d7ae9df206e --label ui --no-push` (stessa libreria), 3 giri e mediana; 2) confronto con `base` (jank p95/p99, frame > 16,7 ms, PSS); 3) RSS desktop con `integration_test/perf_test.dart` sotto `xvfb-run`; 4) ripulire e `cleanup.sh ram --stop`.
  - Comando mirato: il comando sopra dentro `watch.sh --heavy 40m`; `python3 scripts/check_perf_labels.py`
  - Fatto quando: p99 non peggiore di +10%, PSS ≤ +5%, RSS ≤ +5%, nessuno scenario sopra il proprio budget.
- [ ] 224.6 Documento d'area (F-400)
  - File: `../architettura/qualita-e-rilascio.md` (Perf: regole su immagini, timer, `select`).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, misure riportate, CI verde.

## Tocca a te
Un uso normale per un giorno e dire se la fluidità è migliorata.

## Note di deviazione
(vuoto)
