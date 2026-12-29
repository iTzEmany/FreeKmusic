# Fase 280 — Controllo finale e chiusura del refactor

## Obiettivo
Misurare il risultato contro l'inizio e chiudere i documenti. Dopo 276–279.

## Task
- [x] 280.1 Aggiungere le 11 schermate a `test/ui/a11y_guidelines_test.dart` (telefono e PC, senza eccezioni) e i casi al 200 %; correggere ciò che esce, tema chiaro compreso.
  - Comando mirato: `flutter test test/ui/a11y_guidelines_test.dart test/ui/text_scale_2x_test.dart test/ui/large_text_test.dart`
- [x] 280.2 Foto dopo con `test_shots/scope_shots_test.dart`, confronto con mockup e `before/`; «Esito» in `analisi.md` con la tabella «Misure» compilata.
- [x] 280.3 `docs/architettura/ui-e-design.md`, `docs/features.md`, note di rilascio, `handoff.md`; refactor e mockup spostati in `docs/storico/`.
  - Fatto quando: `bash scripts/guardie.sh` e `flutter analyze` verdi, `docs/fasi/` senza fasi aperte.

## Note di deviazione
- 280.1: le schermate sono 17, più il foglio Dispositivi con una Jam attiva; il testo al 200 % ha un file suo, `test/ui/text_scale_refactor_test.dart`, con i caratteri veri. Ogni prova aspetta il contenuto della schermata: una pagina vuota la fa fallire.
- Aggiunte le correzioni dei difetti trovati provando l'app su Linux (elenco nell'«Esito» dell'[analisi](../refactor/album-daylist-importa-dispositivi/analisi.md)).
- Non provato: telefono vero, TalkBack a mano, selettore dei file, «Collega a mano» fra due dispositivi.
