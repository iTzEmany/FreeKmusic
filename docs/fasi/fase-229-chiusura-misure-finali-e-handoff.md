# Fase 229 — Chiusura: misure finali, analisi chiusa, handoff

## Obiettivo
Confrontare le misure finali con la baseline di `misure.md` (stessi comandi), chiudere `analisi.md` con ogni F-ID e la sua fase, verificare la copertura, aggiornare `handoff.md`, portare i documenti del refactor nello storico. Nessun codice di prodotto cambia (salvo correzioni emerse dalle misure).

## Riferimenti
Piano: `../refactor/audit-completo/rete.md` §4 (tutte le metriche con soglie e comandi); `../refactor/audit-completo/analisi.md` (Scelte, Unificazioni, Controlli puliti). Closes F-1400 (build di release), F-1000, F-1001, F-1004 (note di chiusura «resta»), ogni F-ID rimasto in «chiusura note».
Decisioni: D-851 «Refactor «audit-completo»: quali problemi affrontare» (tutti risolti: ogni voce non fatta si dichiara con motivo e si chiede all'utente).
Codice: `docs/refactor/audit-completo/misure.md`, `docs/handoff.md`, `docs/storico/README.md`, `scripts/perf_device.py`, `scripts/check_docs_links.py`. **Telefoni**: Mi A3 `0d7ae9df206e`, volume 0, solo `device.sh`.

## Task
- [ ] 229.1 Misure finali su repo, CI, desktop (F-1400)
  - File: `docs/refactor/audit-completo/misure.md` (colonna «finale»).
  - Passi: stessi comandi di 181.11: `flutter analyze`; file > 600 e massimo (obiettivo 0 e ≤ 600); `build` > 150 (0); cicli `dart run tool/import_cycles.dart` (0); catch muti (0); i 10 test più lenti (≤ 5 s); durata CI di PR (`gh run list …`, `check` ≤ 30 min, totale ≤ 45); dimensione APK full/lite e AppImage (≤ +2%); RSS desktop (≤ +5%); `git diff --shortstat v1.9.0..HEAD -- lib` (righe tolte non negative); `flutter pub outdated`/advisory (0); chiavi ARB uguali nelle 6 lingue; stringhe fisse (0).
  - Comando mirato: i comandi di `misure.md`
  - Fatto quando: ogni riga ha «baseline → finale» e l'esito rispetto alla soglia.
- [ ] 229.2 Misure finali sul Mi A3 (F-1400)
  - File: `misure.md` (sezione Mi A3).
  - Passi: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 0d7ae9df206e --label finale --runs 5` (3 giri, mediana; volume 0): avvio a freddo, jank p95/p99, frame > 16,7 ms per scenario, PSS; facoltativo `--real --apk app-profile-real.apk --label vera-finale`; ripulire il telefono e `cleanup.sh ram --stop`.
  - Comando mirato: il comando sopra dentro `watch.sh --heavy 40m`
  - Fatto quando: avvio ≤ baseline, p99 ≤ +10%, PSS ≤ +5% (o nota con la causa).
- [ ] 229.3 `analisi.md` chiusa e copertura
  - File: `../refactor/audit-completo/analisi.md` (nuova sezione «Esito»: tabella F-ID → fase → commit/PR; i 15 unificati col loro ID; i «Controlli puliti» invariati), `/tmp/…/coverage.py` rieseguito sulle fasi.
  - Passi: 1) un'unica tabella con tutti i 288 F-ID e la fase che li chiude; 2) i rilievi che erano note e non hanno avuto codice: una riga «chiusura note» ciascuno con il motivo; 3) F-1000, F-1001, F-1004 «resta, nessun codice».
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun F-ID senza fase.
- [ ] 229.4 Handoff e storico (F-922)
  - File: `../handoff.md` (schema 29, stack 3.50, cosa è cambiato per l'utente, «Tocca a te» raccolti dalle fasi 181-228, limiti noti: ritorno alla 1.9.0 su PC, backup nuovi rifiutati dalla 1.9.0), `../storico/README.md` (righe 181-229), `git mv` di `docs/refactor/audit-completo/` → `docs/storico/refactor/audit-completo/` (con i mockup in `…/mockup/`) e di `docs/mockups/audit-completo/` accanto, aggiornamento dei link.
  - Passi: 1) spostamento dopo l'ultima PR di fase; 2) `check_docs_links.py`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: `docs/fasi/` contiene solo il README; handoff completo.
- [ ] 229.5 Pulizia (F-1400)
  - File: nessuno nel repo.
  - Passi: `~/.claude/scripts/cleanup.sh via` su `build/perf/*` già riportati in `misure.md`, `build/coverage`, `build/t*.json`, log in scratchpad; `cleanup.sh ram --stop`.
  - Comando mirato: `~/.claude/scripts/cleanup.sh ram --stop`
  - Fatto quando: nessun processo di prova acceso; disco ripulito dei soli file riportati.

## Criteri di fine fase
- Misure dentro le soglie o motivate; documenti allineati; CI verde.

## Tocca a te
Rileggere `misure.md` ed `analisi.md` («Esito»); decidere il rilascio e le note di versione (compresi i limiti di compatibilità con la 1.9.0).

## Note di deviazione
(vuoto)
