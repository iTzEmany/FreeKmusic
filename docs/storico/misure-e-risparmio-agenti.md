# Stime misurate e risparmio di token (profilo dell'agente, fasi 45-161)

Spostato da `.claude/obiettivo.md` (ora `.claude/pilot.md`) nella fase 228: sola lettura.

## Risparmio di token (dalla fase 51: 27,7M, metà nella chat principale)
- Chat principale: fuori dalle aree a rischio solo `git diff --stat` e l'esito del reviewer; niente log lunghi; controlli in una sola chiamata Bash; a fine fase aggiornare il documento d'area.
- Task sotto la mezz'ora accorpati al vicino della stessa ondata; al massimo 3-4 task per fase.
- Scheggia: effort `medium`, `high` solo nelle aree a rischio; per una fase di sola UI saltata.
- Review di architettura di fine fase: Sonnet high se la fase non tocca schema, backup o protocollo Jam; Opus negli altri casi.
- Prompt degli implementer: simboli esatti da codegraph (file, nome, riga) e test da scrivere.

## Stime misurate
- 54.8 (36 file di test mirati, 773 test) ~ 2m20 (2026-10-26); `flutter test test/services/audio/ test/providers/` ~ 1m30 (2026-10-25).
- `watch.sh` vuole l'unità (`6m`); `pr-wait.sh` accetta `15m` o `15` (2026-11-09).
- Fase 149 (4 task di codice + prova sul Mi A3, una PR): ~4h; scheggia fase sul telefono ~13 min (2026-11-25).
- Refactor 150-161 (una notte, 25/11): fasi UI in worktree impilati, un integratore rimette in fila la pila; dopo ogni squash `git rebase --onto origin/master <punta vecchia della fase precedente> <ramo>`. CI ~30-35 min (suite ~18-21 min più i test JVM Android). Misura del 5/12 (fase 181): mediana delle CI di PR 56 min, suite locale 31m37s. Scheggia fase su Mi A3 + Xvfb per 6 fasi UI: ~50 min.
- Il monkey sul Mi A3 (3000 eventi) ha bloccato Android in un ciclo di crash del servizio fotocamera: sotto 1500 eventi o senza la Jam (scanner QR).
