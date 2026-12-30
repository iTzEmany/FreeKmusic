# Fasi aperte

Feature «Daylist: filtri al posto degli umori» ([`../feature/feature-daylist-filtri.md`](../feature/feature-daylist-filtri.md)), in quest'ordine:
- [281](../storico/fasi/fase-281-misura-ritmo-intensita.md) (chiusa): misura di ritmo e intensità, voce e lingua.
- [282](../storico/fasi/fase-282-daylist-filtri.md) (chiusa): filtri, numero di brani adatti, estrazione a caso.
- [283](../storico/fasi/fase-283-correzioni-regole-copie.md) (chiusa): correzioni a mano, playlist intelligenti, backup e sincronizzazione.

L'ultima chiusa è la 280 «Controllo finale e chiusura del refactor» ([`../storico/fasi/`](../storico/fasi/)).

Il refactor «album-daylist-importa-dispositivi» (fasi 276–280) è chiuso in [`../storico/refactor/album-daylist-importa-dispositivi/`](../storico/refactor/album-daylist-importa-dispositivi/analisi.md) (analisi con «Esito» e misure, mockup, foto prima e dopo). Il refactor «libreria-e-ricerca» (fasi 259–272) è chiuso in [`../storico/refactor/libreria-e-ricerca/`](../storico/refactor/libreria-e-ricerca/analisi.md) (richiesta, analisi con «Esito», misure, mockup), con le fasi in [`../storico/fasi/`](../storico/fasi/). Il refactor «giro-natale» (fasi 243–258) è chiuso in [`../storico/refactor/giro-natale/`](../storico/refactor/giro-natale/analisi.md) (analisi, misure finali, «Esito», mockup). Il refactor «giro-dicembre» (fasi 230–239) è chiuso in [`../storico/refactor/giro-dicembre/`](../storico/refactor/giro-dicembre/analisi.md) (analisi, misure finali, «Esito», mockup); «audit-completo» (fasi 181–229) in [`../storico/refactor/audit-completo/`](../storico/refactor/audit-completo/analisi.md), con le fasi in [`../storico/fasi/`](../storico/fasi/). La feature «Taglio inizio e fine» (fasi 240–242) è chiusa: [`../feature/feature-taglio.md`](../feature/feature-taglio.md), fasi in [`../storico/fasi/`](../storico/fasi/). Il passaggio di consegne è in [`../handoff.md`](../handoff.md).

Qui vivono le fasi **non ancora chiuse**, una per file: `fase-N-<nome>.md` (N = numero successivo all'ultima in [`../storico/README.md`](../storico/README.md); lettera finale per le sotto-fasi, come `69a`). Quando una fase è chiusa (PR fusa) si sposta con `git mv` in `../storico/fasi/` e si aggiunge la riga alla tabella dello storico.

L'avanzamento si spunta **nel file della fase**: niente registro globale.

## Modello
```markdown
# Fase N — <titolo>

## Obiettivo
Una o due frasi: cosa cambia per l'utente o per il codice, e cosa resta fuori.

## Riferimenti
Decisioni (D-xxx), documento d'area in `../architettura/`, specifiche in `../storico/feature/` se servono.

## Task
- [ ] N.1 <titolo breve>
  - File: da creare/modificare
  - Passi: numerati
  - Comando mirato: `flutter test <file…>` (più `flutter analyze`)
  - Fatto quando: criterio verificabile (comando o comportamento osservabile)
- [ ] N.2 …

## Tocca a te
Ciò che solo l'utente può fare (sudo, telefono, ascolto).

## Note di deviazione
Una riga per ogni scarto dal piano.
```

Regole: un task sta in una sessione breve (altrimenti spezzalo); la suite completa la esegue la CI; a fine fase aggiorna il documento d'area in `../architettura/` e, se serve, il registro `../decisioni.md`.
