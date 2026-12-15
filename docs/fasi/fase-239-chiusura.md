# Fase 239 — Chiusura

## Obiettivo
Rimisurare tutto ciò che la rete di `analisi.md` promette, confrontarlo con la base, scrivere l'«Esito» (ogni F-NN con la sua fase), allineare `features.md` e i documenti d'area, spostare il refactor nello storico e preparare il passaggio di consegne.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` § «Rete» (metriche e comandi). Modello di chiusura: fase 229 in `../storico/fasi/fase-229-chiusura-misure-finali-e-handoff.md` e `../storico/refactor/audit-completo/`.
Decisioni: «Piano di giro-dicembre», «Vincoli di giro-dicembre».
Documenti: `../features.md`, `../architettura/ui-e-design.md`, `libreria-e-dati.md`, `online.md`, `riproduzione.md`, `../decisioni.md`, `../storico/README.md`, `../handoff.md`, `../00-INDICE.md`.

## Task
- [ ] 239.1 Rimisurare e confrontare con la base
  - File: `../refactor/giro-dicembre/analisi.md` (nuova sezione «Misure finali» accanto alla base), eventuale `misure.md` del refactor.
  - Passi: 1) eseguire una alla volta (`~/.claude/scripts/watch.sh --heavy`) i comandi della tabella «Metriche e comandi» di `analisi.md`: `flutter analyze`; ratchet; `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`; `flutter test test/services/daylist`; `flutter test test/data/rules`; `flutter test test/data/stats_queries_test.dart test/data/stats_snapshot_characterization_test.dart`; i quattro test di schema (`kSchemaVersion` = 30); 2) per la Daylist riportare i tre valori misurati (sovrapposizione, unione su 10 semi, insiemi di semi); 3) tabella soglia / base / finale.
  - Comando mirato: i comandi sopra
  - Fatto quando: ogni riga della tabella ha il valore finale e nessuna è fuori soglia (o la deviazione è motivata).
- [ ] 239.2 «Esito»: ogni F-NN con la sua fase
  - File: `../refactor/giro-dicembre/analisi.md`.
  - Passi: sezione «Esito» con F-1501..F-1504 → 234; F-1505 → 233; F-1506, F-1507 → 232; F-1508..F-1511 → 235; F-1512..F-1514 → 236; F-1515..F-1519 → 231; F-1520, F-1521, F-1523 → 237; F-1522 → 238; rete → 230. Per ogni voce lo stato reale (fatto, parziale, rinviato, con motivo). Elencare i debiti nuovi in `../prossimi-lavori.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun F-NN senza fase né esito.
- [ ] 239.3 `features.md`
  - File: `../features.md` (intestazione: commit e data; righe FE nuove; ID mai riusati).
  - Passi: righe nuove per: «Salva come playlist» della Daylist, esclusione dalle statistiche, brani per formato, cronologia della ricerca in Libreria, anteprima delle playlist intelligenti, riga «Playlist» nella ricerca online, preset per genere, nota «Da Shazam», rotazione di Riprendi; righe esistenti aggiornate: Riprendi, Highlights, Memoria (FE-167, FE-168), Artisti uniti (FE-099), Daylist, Equalizzatore, Controllo libreria (FE-016). Prendere il prossimo FE libero leggendo l'ultimo ID in file.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: ogni cambio visibile per l'utente del piano ha una riga FE; l'intestazione porta commit e data.
- [ ] 239.4 Documenti d'area e registro
  - File: `../architettura/ui-e-design.md` (Riprendi a ruota, Highlights, Memoria, anteprima, painter pubblico), `libreria-e-dati.md` (schema 30, colonna `exclude_from_stats`, query per formato, cronologia Libreria), `online.md` (playlist YTM, filtro provato dal vivo con la data), `riproduzione.md` (preset, Daylist più varia, nota sul computer), `../decisioni.md` (le righe «giro-dicembre» con `D-?` ricevono i numeri D-NN successivi all'ultimo in uso; aggiornare i rimandi nei file delle fasi e in `analisi.md`; D-725 e D-433 annotati come modificati).
  - Passi: per ogni documento: stato di oggi, «Trappole» nuove (nomi permanenti di `EqPreset`; `watchPeriod` ascolta `tracks`; il frammento SQL unico delle statistiche; nessun `UC…` visibile).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: i collegamenti sono verdi e nessun `D-?` resta in `decisioni.md`.
- [ ] 239.5 Storico e handoff
  - File: `git mv` delle fasi 230-239 in `../storico/fasi/` e della cartella `../refactor/giro-dicembre/` in `../storico/refactor/giro-dicembre/` (con `docs/mockups/giro-dicembre/` se la pratica del refactor precedente li tiene accanto: verificare in `../storico/refactor/audit-completo/`), `../storico/README.md` (righe della tabella), `README.md` e `../00-INDICE.md` («nessun piano aperto» + percorso dello storico), `../handoff.md`.
  - Passi: 1) spostamenti; 2) tabella dello storico; 3) handoff: stato, «Cosa cambia per l'utente», «Tocca a te» (prove su Redmi di 232, 234, 237; rilascio), limiti noti (backup v30 rifiutati dalla 1.9.0), «Prossima sessione»; 4) correggere i collegamenti.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: link verdi; `docs/fasi/` contiene solo `README.md`.

## Criteri di fine fase
- Tutte le metriche di `analisi.md` rimisurate; CI verde; collegamenti dei documenti verdi.

## Tocca a te
Decidere il rilascio e le note di versione; le prove sul Redmi elencate nell'handoff.

## Note di deviazione
(vuoto)
