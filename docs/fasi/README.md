# Fasi aperte

**Refactor «giro-natale» aperto** (fasi 243–258, una PR per fase, in ordine): piano in [`../refactor/giro-natale/analisi.md`](../refactor/giro-natale/analisi.md), mockup approvati in [`../mockups/giro-natale/`](../mockups/giro-natale/).

| Fase | Contenuto |
|---|---|
| 243 | Test di sicurezza e misure «prima» sul Redmi |
| 244 | Link: playlist e brano ascoltabili, formato nuovo, pagina web |
| 245 | File .m3u8 con tutti i dati, aperto e importato con un tocco |
| 246 | Crediti sincronizzati, traduzioni salvate, copertine dei brani in streaming |
| 247 | Anello di «Riprendi», meno lavoro in background |
| 248 | Player: bordo del testo e quattro pannelli nuovi |
| 249 | Barre di frequenza |
| 250 | Jam: stesso player di quello normale |
| 251 | Jam: casuale, ripeti, cuore, cronologia, equalizzatore, traduzione, timer |
| 252 | Jam: richieste d'ingresso |
| 253 | Sfondi a colori ed editor del tema |
| 254 | Caselle di testo e Memoria |
| 255 | Statistiche, foto degli artisti, Highlights |
| 256 | Impostazioni: nella barra in basso con Memoria e Registro dentro, pagine, nomi, scelta unica per i download |
| 257 | Impostazioni: ricerca con salto alla voce |
| 258 | Misure «dopo», documenti, chiusura |

**Refactor «libreria-e-ricerca» pianificato** (fasi 259–271, una PR per fase, in ordine, **dopo la 258**): richiesta in [`../refactor/libreria-e-ricerca/richiesta.md`](../refactor/libreria-e-ricerca/richiesta.md), piano in [`../refactor/libreria-e-ricerca/analisi.md`](../refactor/libreria-e-ricerca/analisi.md), mockup scelti in [`../mockups/libreria-e-ricerca/`](../mockups/libreria-e-ricerca/) (`libreria.html` B, `cerca.html` A, `podcast-radio.html` A, `cronologia.html` B, `registro.html` A). Cambia lo schema dei dati (32: le Etichette spariscono): la 259 fissa le prove e le misure «prima».

| Fase | Contenuto |
|---|---|
| 259 | Test di sicurezza e misure «prima» |
| 260 | Etichette via, schema 32 |
| 261 | «Ordina per» unico |
| 262 | Pezzi grafici comuni |
| 263 | Libreria a pulsanti e lente |
| 264 | Schermate della Libreria |
| 265 | Cerca con tre sezioni |
| 266 | Podcast |
| 267 | Radio |
| 268 | Cronologia con calendario |
| 269 | Registro |
| 270 | Coerenza e nomi |
| 271 | Chiusura |

Il refactor «giro-dicembre» (fasi 230–239) è chiuso in [`../storico/refactor/giro-dicembre/`](../storico/refactor/giro-dicembre/analisi.md) (analisi, misure finali, «Esito», mockup); «audit-completo» (fasi 181–229) in [`../storico/refactor/audit-completo/`](../storico/refactor/audit-completo/analisi.md), con le fasi in [`../storico/fasi/`](../storico/fasi/). La feature «Taglio inizio e fine» (fasi 240–242) è chiusa: [`../feature/feature-taglio.md`](../feature/feature-taglio.md), fasi in [`../storico/fasi/`](../storico/fasi/). Il passaggio di consegne è in [`../handoff.md`](../handoff.md).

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
