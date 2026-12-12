# Fase 228 — Istruzioni agli agenti e regole di lavoro

## Obiettivo
`CLAUDE.md` accorciato (~49 → ~30 righe, secondo `writing-for-agents`: puntatori con condizione, una sola fonte, frasi positive); `docs/01-regole-di-lavoro.md` senza rimandi a file che non esistono e con le regole vere (600/150, server in ascolto, rete, pacchetti, parallelismo di `/pilot`); `.claude/obiettivo.md` diventa `.claude/pilot.md` potato (65 → ~30 righe) e `/obiettivo` sostituito da `/pilot` ovunque.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §4 «File di istruzioni per gli agenti», «Testo nuovo per `01-regole-di-lavoro.md`», «Bozza di `CLAUDE.md`». Closes F-913, F-914, F-915, F-916, F-918, F-919.
Decisioni: D-873 «Regola sulla lunghezza dei file (F-915)», D-885 «Documenti del refactor» (CLAUDE.md si accorcia), D-876 «Refactor «audit-completo»: scelte senza alternative vere» (passaggio da `/obiettivo` a `/pilot`, profilo `.claude/pilot.md`), D-890 «Flutter 3.50».
Codice: `CLAUDE.md`, `docs/01-regole-di-lavoro.md`, `.claude/obiettivo.md`, `docs/00-INDICE.md` (riga «Modalità autonoma»), `scripts/guardie.sh` (soglia). Nota: le guardie leggono `.claude/`; `git mv` e modifiche con Edit dal worktree principale.

## Task
- [x] 228.1 `01-regole-di-lavoro.md` (F-914, F-915, F-916)
  - File: `../01-regole-di-lavoro.md`: via `lib/ui/strings_it.dart`, «dalla fase 4», `04-specifiche-da-python.md`, «Fase 21/fase 0»; §4 (stile: file ≤ 600, `build` ≤ 150, generati esclusi, `guardie.sh`); §9 (sicurezza: richieste web da un'azione o da un lavoro di fondo con interruttore; elenco dei server in ascolto dalla verifica dell'elenco reale delle porte: ricezione e «Continua qui» con HTTPS e HTTP solo per la 1.9.0, Jam locale solo a sessione aperta, Jam a distanza client MQTT); §1 («Un task per volta»: il parallelismo lo regola `/pilot`, ≤ 3 task a file disgiunti); §3 (`pubspec.yaml` è l'elenco, un pacchetto nuovo richiede una riga D-NN e il via dell'utente); §8 (debounce della ricerca); §10 (pulizia duplicati → Controllo libreria).
  - Passi: verificare la lista delle porte con `codegraph explore` prima di scriverla.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun rimando a file inesistenti.
- [x] 228.2 `CLAUDE.md` (F-913, F-918)
  - File: `../../CLAUDE.md` (secondo la bozza: «Leggi prima di toccare codice», «Stack» come puntatore a `pubspec.yaml` e alle cose non ovvie, «Comandi» solo ciò che l'ambiente non dice, «Lingua», «Regole d'oro», «Lavoro autonomo» con `/pilot`, `/refactor`, `/kickoff`; via «Mai modificare la vecchia app Python» e `../codecore/`; Flutter 3.50).
  - Passi: 1) riscrivere; 2) controllo: ogni riga ha una fonte.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: ~30 righe; nessun rimando a skill o file inesistenti.
- [x] 228.3 `.claude/pilot.md` (F-919, F-918)
  - File: `git mv .claude/obiettivo.md .claude/pilot.md`; tenere documenti da leggere, tabella di verifica (comando di copertura di 218.4 incluso), pulizia, regole dei telefoni (unica fonte), aree a rischio, trucchi (guardie, `watch.sh`, Xvfb); togliere «Nessun pacchetto nuovo (fasi 45-54)…», «Schema DB: v15…v17» (ora v29), «Motorola … fasi 50-54», «disco 19%», «Implementer insieme: 3» (parallelismo di `/pilot`), «Risparmio di token (dalla fase 51)» e «Stime misurate» di fasi vecchie (→ `../storico/`); `docs/00-INDICE.md` riga «Modalità autonoma».
  - Passi: 1) `git mv`; 2) potare; 3) `grep -rn "obiettivo" CLAUDE.md docs .claude` per i rimandi residui (la memoria dell'utente resta com'è).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: ~30 righe; nessun rimando a `/obiettivo`.
- [x] 228.4 Guardia sulla soglia (F-915)
  - File: `scripts/guardie.sh` (rifiuta un file nuovo oltre 600 righe e un file esistente che cresce; il cricchetto è già a zero), `test/architecture/ratchet_test.dart`.
  - Passi: verificare con un file di 601 righe di prova (non committato).
  - Comando mirato: `bash scripts/guardie.sh`
  - Fatto quando: la guardia fallisce sul file di prova.

## Criteri di fine fase
- Link verdi, `guardie.sh` verde, CI verde.

## Tocca a te
Rileggere `CLAUDE.md` e `.claude/pilot.md`: sono le istruzioni dei prossimi agenti.

## Note di deviazione
- 228.4: nessuna modifica a `guardie.sh` né al cricchetto (già corretti). Prova con `lib/core/zz_probe_601.dart` (601 righe, poi cancellato): `bash scripts/guardie.sh` esce 1, `Actual: ['size lib/core/zz_probe_601.dart 0 -> 601']` in `test/architecture/ratchet_test.dart`.
