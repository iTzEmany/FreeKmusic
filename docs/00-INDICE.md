# FreeKmusic Flutter — Indice della documentazione

> Dal 10/11/2026 l'app si chiama FreeKmusic (D-539); i documenti storici usano ancora Codecore.

App musicale **standalone** (nessun backend) in un'unica codebase Flutter per Android, Windows, Linux (e Mac in Release). Uso personale.

## Da leggere per primo
1. [`01-regole-di-lavoro.md`](01-regole-di-lavoro.md): regole obbligatorie (stile, test, verifiche).
2. [`architettura/00-panoramica.md`](architettura/00-panoramica.md): struttura, livelli, flusso dei dati, come si aggiunge una funzione.
3. Il documento dell'area che tocchi (sotto) e, se c'è, il file della fase in corso in [`fasi/`](fasi/README.md) (refactor aperto: «album-daylist-importa-dispositivi», fasi 276–280, [`refactor/album-daylist-importa-dispositivi/`](refactor/album-daylist-importa-dispositivi/analisi.md); ultima fase chiusa la 275; l'ultimo chiuso, «libreria-e-ricerca», è in [`storico/refactor/libreria-e-ricerca/`](storico/refactor/libreria-e-ricerca/analisi.md)).

## Architettura ufficiale (per macroarea)
| File | Contenuto |
|---|---|
| [`architettura/00-panoramica.md`](architettura/00-panoramica.md) | Stack, struttura delle cartelle, livelli, flusso dei dati, checklist per le funzioni nuove |
| [`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md) | Database drift, schema e migrazioni, scansione, tag, copertine, playlist, chiavi |
| [`architettura/riproduzione-e-coda.md`](architettura/riproduzione-e-coda.md) | Motore audio, coda, shuffle e Shuffle+, gapless e crossfade, notifica |
| [`architettura/online.md`](architettura/online.md) | Ricerca e streaming, download, arricchimento, testi, riconoscimento, link e Shazam, podcast, radio |
| [`architettura/sync-backup-jam.md`](architettura/sync-backup-jam.md) | Condivisione LAN, dispositivi fidati, backup e ripristino, Jam (LAN, cassa, a distanza) |
| [`architettura/piattaforme.md`](architettura/piattaforme.md) | Android, Linux, Windows, Mac: canali nativi, permessi, differenze |
| [`architettura/ui-e-design.md`](architettura/ui-e-design.md) | Token, componenti, schermate, accessibilità, movimento, lingue |
| [`architettura/qualita-e-rilascio.md`](architettura/qualita-e-rilascio.md) | Test, CI, guardie, misure di prestazioni, script, rilascio |
| [`flaky.md`](flaky.md) | Test instabili sotto carico: causa e rimedio |
| [`patches/`](patches/) | Patch per i pacchetti di terzi |
| [`site/`](site/) | Pagina pubblica (GitHub Pages) per i link di condivisione |

Le **trappole** (cose che hanno già fatto perdere tempo) stanno nella sezione «Trappole» di ogni documento d'area; il vecchio elenco unico è archiviato in [`storico/gotchas.md`](storico/gotchas.md).

## Registri
| File | Contenuto |
|---|---|
| [`decisioni.md`](decisioni.md) | Un solo registro di tutte le scelte (D-xxx), con indice per area in cima e decisioni superate segnate |
| [`features.md`](features.md) | Inventario delle funzioni (FE-NN), una riga per funzione: da aggiornare con ogni funzione nuova |
| [`prossimi-lavori.md`](prossimi-lavori.md) | Backlog aperto, per area |
| [`ideas.md`](ideas.md) | Idee nuove con ID (I-xx) e stato; le vecchie sono in [`storico/13-idee-future.md`](storico/13-idee-future.md) |
| [`handoff.md`](handoff.md) | Passaggio di consegne: stato, prossima sessione, «Tocca a te» |
| [`99-rischi-e-fallback.md`](99-rischi-e-fallback.md) | Cosa può andare storto e il piano B |
| [`guida/`](guida/README.md) | Guida utente (Markdown; i link e le immagini li controlla `scripts/check_docs_links.py`) |

## Come si pianifica il lavoro nuovo
- Una fase nuova si scrive in [`fasi/fase-N-<nome>.md`](fasi/README.md) (modello nel README della cartella: obiettivo, task, comando mirato, fatto quando).
- L'avanzamento si spunta **nel file della fase** (niente più PROGRESS globale). A fase chiusa il file si sposta in `storico/fasi/` (`git mv`) e si aggiunge la riga alla tabella di [`storico/README.md`](storico/README.md).
- Ogni scelta nuova è una riga in `decisioni.md`; il documento d'area si aggiorna nello stesso passo.
- Modalità autonoma: `/pilot` (profilo in `.claude/pilot.md`), una PR per fase, un commit per task; la suite completa la esegue la CI.

## Storico
Tutte le fasi 0–116, le feature, i refactor, il vecchio PROGRESS e le vecchie architetture: [`storico/README.md`](storico/README.md). Non si aggiorna più.

Il refactor «desktop-e-coerenza» (fasi 150-161) è concluso e archiviato in [`storico/refactor/desktop-e-coerenza/`](storico/refactor/desktop-e-coerenza/analisi.md) (D-748).

Il refactor «libreria-e-ricerca» (fasi 259-272, D-1118..D-1149 e D-1294..D-1414) è concluso e archiviato in [`storico/refactor/libreria-e-ricerca/`](storico/refactor/libreria-e-ricerca/analisi.md) (misure in `misure.md`, «Esito» in `analisi.md`, mockup in `mockup/`). Il refactor «giro-natale» (fasi 243-258, da D-1081) è concluso e archiviato in [`storico/refactor/giro-natale/`](storico/refactor/giro-natale/analisi.md) (misure finali in `misure.md`, «Esito» in `analisi.md`, mockup in `mockup/`). Il refactor «giro-dicembre» (fasi 230-239, D-1046..D-1061, D-1076..D-1078) è concluso e archiviato in [`storico/refactor/giro-dicembre/`](storico/refactor/giro-dicembre/analisi.md) (misure finali ed «Esito» in `analisi.md`, mockup in `mockup/`). Il refactor «audit-completo» (fasi 181-229, D-851..D-898) è concluso e archiviato in [`storico/refactor/audit-completo/`](storico/refactor/audit-completo/analisi.md), con i mockup approvati in `mockup/` (misure finali in `misure.md`); il passaggio di consegne è in [`handoff.md`](handoff.md).
