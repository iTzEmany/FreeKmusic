# Fasi aperte

Refactor «album-daylist-importa-dispositivi» ([analisi](../refactor/album-daylist-importa-dispositivi/analisi.md), [mockup](../mockups/album-daylist-importa-dispositivi/ascolto.html)):

| Fase | Titolo | Dipende da |
|---|---|---|
| [276](fase-276-raccolte-album-artista.md) | Album, artista e raccolte | — |
| [277](fase-277-daylist.md) | Daylist | 276 |
| [278](fase-278-importazione-pulizia.md) | Importazione e pulizia | — |
| [279](fase-279-dispositivi-condivisione.md) | Dispositivi, condivisione, fogli della Jam | — |
| [280](fase-280-chiusura-album-dispositivi.md) | Controllo finale e chiusura | 276–279 |

L'ultima chiusa è la 275 «Riprendi, Nuove uscite, playlist» ([`../storico/fasi/`](../storico/fasi/)).

Il refactor «libreria-e-ricerca» (fasi 259–272) è chiuso in [`../storico/refactor/libreria-e-ricerca/`](../storico/refactor/libreria-e-ricerca/analisi.md) (richiesta, analisi con «Esito», misure, mockup), con le fasi in [`../storico/fasi/`](../storico/fasi/). Il refactor «giro-natale» (fasi 243–258) è chiuso in [`../storico/refactor/giro-natale/`](../storico/refactor/giro-natale/analisi.md) (analisi, misure finali, «Esito», mockup). Il refactor «giro-dicembre» (fasi 230–239) è chiuso in [`../storico/refactor/giro-dicembre/`](../storico/refactor/giro-dicembre/analisi.md) (analisi, misure finali, «Esito», mockup); «audit-completo» (fasi 181–229) in [`../storico/refactor/audit-completo/`](../storico/refactor/audit-completo/analisi.md), con le fasi in [`../storico/fasi/`](../storico/fasi/). La feature «Taglio inizio e fine» (fasi 240–242) è chiusa: [`../feature/feature-taglio.md`](../feature/feature-taglio.md), fasi in [`../storico/fasi/`](../storico/fasi/). Il passaggio di consegne è in [`../handoff.md`](../handoff.md).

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
