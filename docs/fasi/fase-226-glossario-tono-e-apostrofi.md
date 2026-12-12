# Fase 226 — Glossario, tono e apostrofi

## Obiettivo
Una parola per concetto in tutte e sei le lingue come da glossario approvato: «Rimuovi» (fuori da una lista), «Elimina» (sparisce per sempre, con conferma), «Svuota» (un contenitore intero: coda, cache, registro, cronologia), «Cancella» solo per un campo di testo; «Dettagli»/«Modifica dati», «Continua qui», «Collegamento manuale», «Ricevi dalla rete locale», «dati mobili», in inglese «track» ovunque; apostrofi tipografici; ogni errore con motivo o azione. Un test vieta le varianti sostituite.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §3 (tabella del glossario, 15 concetti), §3 «Copertura delle scelte già prese»; `../refactor/audit-completo/rete.md` §3 (`test/l10n/glossary_test.dart`). Closes F-906, F-907, F-908, F-909, F-604, F-605, F-723.
Decisioni: D-878 «Glossario: togliere e svuotare», D-879 «Nome della schermata di collegamento manuale» (Collegamento manuale), D-880 «Inglese: track o song» (track ovunque), D-881 «Riga «Cerca online» (F-712)».
Codice: `lib/l10n/*.arb`, `scripts/guardie.sh`, `scripts/arb_add.py`, ~15-19 stringhe «Togli», `logClearMenu`/`logClearTitle`/`historyClear`/`logClearBody`, `continueResume*`, «Centro Attività», `moveOfferBody` («PC»), `shareTitle`, errori `ytFailed`, `importStatusFailed`, `tokenError`, `offerFailed`, `backupFailed`, `restoreFailed`, `syncFailed`, `translateFailed`, `memoryClearFailed`, `promoteFailed`, `recogActionFailed`. Area: `../architettura/ui-e-design.md` § «Testi» (unica fonte del glossario).

## Task
- [x] 226.1 Test del glossario (F-906, F-907)
  - File: nuovo `test/l10n/glossary_test.dart` (elenco delle parole vietate in cima, per lingua: it `Togli`, `Cancell*` fuori da campi di testo, `Pulisci registro`, `Riprendi qui`, `Centro Attività`, `Rendi visibile`, `Speaker Jam`, `PC`; en `song` fuori da Shazam… secondo la decisione «track ovunque» senza eccezioni), `no_banned_terms_test.dart`.
  - Passi: 1) test che oggi fallisce con l'elenco delle violazioni; 2) le fasi successive lo portano a zero.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n/glossary_test.dart` + `flutter analyze`
  - Fatto quando: il test è rosso e lista tutte le violazioni (poi verde a fine fase).
- [x] 226.2 Italiano: Rimuovi / Elimina / Svuota / Cancella (F-906)
  - File: `app_it.arb` (e chiavi in `lib/l10n/` per le altre lingue): «Togli» → «Rimuovi», `podcastDeleteDownloads` «Cancella» → «Elimina», registro e cronologia → «Svuota» (`logClearMenu`, `logClearTitle`, `historyClear`, `logClearBody`), «Cancella» solo `clearSearch`.
  - Passi: un commit per verbo; `flutter gen-l10n`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n test/ui/no_separator_literals_test.dart` + `flutter gen-l10n`
  - Fatto quando: nessuna variante vietata in it.
- [x] 226.3 Altri concetti in italiano (F-907, F-723, F-604, F-605)
  - File: ARB: «Riprendi qui» → «Continua qui» (3 chiavi), «Centro Attività» → «Attività» (Registro resta), «Info sul brano»/«Modifica info» → «Dettagli»/«Modifica dati», `settingsAbout` → «Informazioni», «Rendi visibile questo dispositivo»/«LAN»/«Wi‑Fi» → «Ricevi dalla rete locale», «rete a consumo» → «dati mobili» (spiegazione fra parentesi dove serve), «PC» → «computer», «Segui già» → stato non comando («Già seguito»), formulazioni uniformi fra i menu libreria e online.
  - Passi: per concetto, con `scripts/arb_add.py` per le nuove.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n test/ui/no_separator_literals_test.dart test/ui/talkback_labels_test.dart` + `flutter gen-l10n`
  - Fatto quando: `glossary_test` verde per it.
- [x] 226.4 Le altre cinque lingue e inglese «track» (F-908, F-907)
  - File: `app_en/de/es/fr/pt.arb` allineate ai termini scelti; en: tutte le stringhe con «song» → «track» (194 su 285 già «track»), compreso Shazam; apostrofi tipografici `’` in it, en, fr, pt (it: 70 con `'` e 92 con `’`).
  - Passi: 1) un'allineamento per lingua; 2) controllo `guardie.sh` sugli apostrofi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n` + `bash scripts/guardie.sh`
  - Fatto quando: `glossary_test` verde per tutte le lingue; apostrofi uniformi.
- [x] 226.5 Errori con motivo o azione (F-909)
  - File: i ~11 errori senza azione (`ytFailed`, `offerFailed`, `importStatusFailed`, `tokenError`, `backupFailed`, `restoreFailed`, `syncFailed`, `translateFailed`, `memoryClearFailed`, `promoteFailed`, `recogActionFailed`) con causa o «Riprova»/«Apri il registro», nelle 6 lingue; test che ogni chiave `*Failed`/`*Error` abbia più di tre parole o un'azione.
  - Passi: un test di forma + le correzioni.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/l10n test/ui/talkback_labels_test.dart` + `flutter gen-l10n`
  - Fatto quando: nessun errore «Non riuscito» nudo.
- [x] 226.6 Documento d'area (F-906)
  - File: `../architettura/ui-e-design.md` § «Testi» (glossario in un posto solo; le altre pagine rimandano), `../features.md` (nomi).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: glossario in un solo documento.

## Criteri di fine fase
- Test del glossario e ARB verdi in tutte le lingue, `gen-l10n` senza diff, CI verde.

## Tocca a te
Rileggere le stringhe tedesche, spagnole, francesi e portoghesi se hai chi le può controllare (il test verifica la struttura, non la qualità).

## Note di deviazione
- 226.5: `offerFailed`, `importStatusFailed` e `tokenError` sono etichette di stato (chip, nome del token), non messaggi: lasciate com'erano e in lista di eccezioni del test con il motivo.
