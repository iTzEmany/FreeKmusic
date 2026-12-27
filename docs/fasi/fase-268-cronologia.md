# Fase 268 — Cronologia: calendario, ricerca, togliere un ascolto

## Obiettivo
La Cronologia è un calendario del mese con i giorni più o meno pieni e, sotto, gli ascolti giorno per giorno; si cerca e si salta a un mese. Si può togliere un ascolto, che esce anche dalle Statistiche. «Svuota» e «Togli» valgono solo sul dispositivo dove si fanno, e lì quegli ascolti non tornano con la sincronizzazione.

## Riferimenti
Chiude F-1681, F-1682, F-1683, F-1684, F-1685, F-1686, F-1687, F-1765, F-1766, F-1767, F-1768, F-1769, F-1797, F-1800.
Piano: `../refactor/libreria-e-ricerca/analisi.md` («Rete» n. 6).
Decisioni: «Cronologia: regole (libreria-e-ricerca)», «Mockup: Cronologia (libreria-e-ricerca)» (variante B), «Misure comuni (libreria-e-ricerca)».
Mockup: `../mockups/libreria-e-ricerca/cronologia.html`, **solo variante B** e gli stati in fondo. Nel dialogo di «Svuota» vale il testo di 268.2.
Codice: `lib/ui/screens/history/history_screen.dart`, `lib/providers/history_providers.dart`, `lib/data/repositories/play_history_repository.dart`, `lib/providers/track_ops.dart` (`clearHistory`), `lib/data/repositories/playlist_sync_texts.dart` (`newTables`), `lib/data/repositories/sync_tombstone_repository.dart`, `lib/data/db/tables/system_data.dart` (`kTombstoneKinds`), `lib/data/db/app_database.dart` (`pruneSyncTombstones`), `lib/ui/screens/stats/stats_screen.dart`. **Ricontrolla i numeri di riga**: la 255 ha rifatto le Statistiche.
Pezzi comuni da 262: `PageSearchBar`, `PageFrame.list`, `AsyncBody`, titolo 24, copertina 48.
Regole: file ≤ 600 righe, `build` ≤ 150; errori con `AppLog`; testi nelle 6 lingue; contrasto ≥ 4,5:1 sui numeri dei giorni; bersagli ≥ 48 dp; testo al 200 %; nessun pacchetto nuovo (il calendario è nostro); nessun lavoro in background.

**Cosa contiene**: come oggi, musica dal dispositivo e in streaming (`listenKinds`), senza brani mancanti o nascosti. Per mese e giorno mostra solo numero di ascolti e tempo di ciò che elenca; le classifiche restano nelle Statistiche. I brani «fuori dalle statistiche» qui si vedono, quindi i due totali possono differire (F-1769).

**Dove si ricorda ciò che è stato tolto: nessun passo di schema.** La tabella `sync_tombstones` (dalla versione 24) ha già tipo, chiave e data. Si aggiungono due tipi **locali**, fuori da `kTombstoneKinds`, quindi mai inviati:

| Tipo | Chiave | Data | Quando |
|---|---|---|---|
| `play` | istante dell'ascolto in millisecondi | adesso | «Togli» |
| `playsCleared` | `all`, una sola riga | adesso | «Svuota» |

In arrivo dalla sincronizzazione si scarta un ascolto con un segno `play` uguale, o non successivo a `playsCleared`. Un ascolto con una data futura (orologio sbagliato) al momento di «Svuota» riceve il suo segno `play`: così la data di `playsCleared` non blocca mai gli ascolti veri che verranno. Due ascolti nello stesso millisecondo sono tanto improbabili che basta l'istante e non serve il brano, che cambia numero da un dispositivo all'altro.
- **Limite di crescita**: una riga di poche decine di byte per ogni ascolto tolto a mano; «Svuota» cancella i segni `play` fino ad adesso, perché la data li copre. Nessun tetto: mille ascolti tolti sono meno di 100 KB.
- **Segni e pulizia**: `pruneSyncTombstones` elimina dopo 180 giorni; questi due tipi si escludono, altrimenti gli ascolti tornerebbero dopo sei mesi.
- **Backup**: «Sostituisci» e Trasloco portano la cronologia e i segni del backup così come sono. «Unisci» è una richiesta esplicita di riavere i dati: gli ascolti del backup rientrano anche se tolti, e il loro segno `play` si cancella.
- **Versioni vecchie**: in rete non passa niente di nuovo. Tornando alla 1.10 i segni `play` durano 180 giorni e non filtrano nulla: nessun errore.

## Task
- [x] 268.1 Interrogazioni per periodo, a blocchi (F-1682, F-1683, F-1684, F-1685, F-1766, F-1768, F-1800)
  - File: nuovo `lib/data/repositories/history_queries.dart`, `play_history_repository.dart`, `history_providers.dart`, nuovo `test/data/history_period_queries_test.dart`, `test/data/history_scroll_baseline_test.dart` (da ribaltare), `test/data/play_history_test.dart`.
  - Passi: 1) `page(before: (playedAt, id)?, limit: 200)`: blocco successivo con cursore, dal più recente, partendo da `plays` con `CROSS JOIN tracks` così usa l'indice `plays_at`; nessun indice nuovo; 2) `bucketsOf(mese)`: legge istante e durata del mese e li divide **in Dart** con `DateTime(anno, mese, giorno)`: ascolti e tempo per giorno; `monthsOf(anno)`: ascolti per i 12 mesi; mai divisioni per 86.400.000; 3) un notifier accumula i blocchi: scorrere ne legge **uno**, l'elenco non sparisce e non torna in cima; 4) un ascolto nuovo si aggiunge in testa leggendo solo ciò che è più recente della prima riga; una modifica a un brano rilegge i brani caricati per id, non gli ascolti; 5) saltare a un giorno o a un mese riparte dalla fine di quel periodo e va verso il passato; per tornare avanti si usano calendario e frecce; 6) ricerca: si filtrano in Dart i brani ascoltati (titolo, artista, album, senza accenti, `filterByText`) e poi si leggono i loro ascolti per id, a blocchi; attesa di 250 ms mentre si scrive, la risposta di una ricerca superata si scarta.
  - Prove, con giorni fissi: 31 gennaio → 1 febbraio, 29 febbraio 2028, 31 dicembre → 1 gennaio, un ascolto alle 23:59:59.999 e uno alle 00:00, le notti del cambio ora in Europa/Roma (29 marzo e 25 ottobre 2026: giorni di 23 e 25 ore, con un ascolto in entrambe le 2:30 di ottobre). Le attese si calcolano con `DateTime` locale, quindi valgono in ogni fuso; con `TZ=Europe/Rome` provano davvero il cambio ora. 50.000 ascolti: ogni blocco è una interrogazione e ≤ 200 righe, sia il primo sia il duecentesimo; i blocchi uniti danno tutti gli ascolti una volta sola, anche con istanti uguali.
  - Comando mirato: `flutter test test/data/history_period_queries_test.dart test/data/history_scroll_baseline_test.dart test/data/play_history_test.dart` e `TZ=Europe/Rome flutter test test/data/history_period_queries_test.dart`
  - Fatto quando: verdi in entrambi i fusi; `EXPLAIN QUERY PLAN` del blocco usa `plays_at` e non ordina in memoria.
- [x] 268.2 Togliere e svuotare, solo qui (F-1687, F-1767) — **revisione con modello forte** (dati salvati, sincronizzazione)
  - File: `play_history_repository.dart`, `system_data.dart`, `app_database.dart` (`pruneSyncTombstones`), `playlist_sync_texts.dart`, `lib/data/repositories/backup_merge_tables.dart`, `track_ops.dart`, nuovo `test/data/history_remove_one_test.dart`, `test/services/share/history_clear_sync_test.dart` (da ribaltare), `test/data/migration_test.dart` (casi di `pruneSyncTombstones`), `test/services/backup/restore_service_test.dart`.
  - Passi: 1) `remove(List<int> playIds)`: elimina le righe e scrive i segni nella **stessa transazione**; torna le righe tolte; 2) `restore(righe)` per «Annulla»: le reinserisce con lo stesso id e cancella i segni; 3) `clear()`: elimina tutto, scrive `playsCleared`, cancella i segni `play` coperti e ne scrive uno per ogni ascolto con data futura; 4) il filtro sta solo in `newTables`, prima dell'anteprima, che così non conta ascolti che non entrerebbero; 5) `play_count` e `last_played_at` non cambiano, come oggi con «Svuota»: contano per «più ascoltati» e Casuale+; 6) testo del dialogo: «Svuotare la cronologia di questo dispositivo?» e «Si tolgono tutti gli ascolti, anche dalle statistiche. Preferiti, playlist e conteggi dei brani restano. Gli altri tuoi dispositivi tengono la loro cronologia.» «Svuota» non ha «Annulla»: ha la conferma, come oggi.
  - Prove: tolto un ascolto, spariscono riga, numero del giorno e voce delle Statistiche del mese; «Annulla» riporta tutto uguale. Due dispositivi: tolto o svuotato su A, sincronizza nei due versi e due volte → su A non torna, su B c'è ancora; un ascolto fatto su B **dopo** lo svuotamento arriva su A. Pacchetto `wire/1.9.0` con ascolti: nessun errore. La raccolta inviata non contiene i due tipi nuovi. Orologio indietro: svuotando con un ascolto datato domani, non torna neanche quello e un ascolto vero di dopodomani entra. Pulizia dopo 181 giorni: i segni restano.
  - Comando mirato: `flutter test test/data/history_remove_one_test.dart test/services/share/history_clear_sync_test.dart test/services/share/sync_two_devices_test.dart test/data/migration_test.dart test/services/backup test/data/stats_queries_test.dart`
  - Fatto quando: verdi; `kSchemaVersion` resta 32.
- [ ] 268.3 Il calendario (F-1765, F-1797)
  - File: nuovi `lib/ui/screens/history/history_calendar.dart`, `history_month_sheet.dart`, `test/ui/history_calendar_test.dart`; `lib/ui/theme/tokens.dart` (colori dei livelli), `test/ui/theme_contrast_test.dart`.
  - Passi: 1) titolo del mese (apre «Vai a un mese»), frecce mese prima e dopo, 7 colonne, celle ≥ 48; il primo giorno della settimana viene dalla lingua (`MaterialLocalizations.firstDayOfWeekIndex`); 2) livelli 0, 1-8, 9-14, 15-20, oltre 20 con 1-4 puntini oltre al colore; scuro `#2A2140`, `#44307A`, `#7A4BD0`, `#A06BFF`; chiaro `#E1D3FA`, `#C7ADF5`, `#9B73EA`, `#6A35D8`; con un tema scelto dall'utente valgono chiaro o scuro a seconda del fondo; legenda «Meno … Più ascolti»; 3) oggi sottolineato, scelto con contorno, giorni futuri spenti; niente mese dopo quello di oggi né prima del primo ascolto; 4) foglio «Vai a un mese»: frecce dell'anno, griglia 3 colonne con il numero di ascolti, mesi vuoti spenti; 5) screen reader: ogni giorno si legge «martedì 3 marzo, 12 ascolti, scelto»; da tastiera frecce, Invio, PagSu e PagGiù per il mese; 6) al 200 % i numeri crescono e i puntini restano: celle più alte, mai testo tagliato.
  - Prove: mesi da 28, 29, 30 e 31 giorni, mese che inizia il primo e l'ultimo giorno della settimana, lunedì per it e domenica per en-US, limiti dei livelli (8/9, 14/15, 20/21).
  - Comando mirato: `flutter gen-l10n && flutter test test/ui/history_calendar_test.dart test/ui/theme_contrast_test.dart test/l10n`
  - Fatto quando: uguale al mockup B in chiaro e scuro; una sola interrogazione per cambio di mese.
- [ ] 268.4 L'elenco, la striscia della settimana, la ricerca (F-1765, F-1767)
  - File: `history_screen.dart` (riscritto), nuovi `lib/ui/screens/history/history_list.dart`, `history_week_strip.dart`; `test/ui/history_screen_test.dart`, `test/ui/text_scale_2x_test.dart`, `test/ui/a11y_guidelines_test.dart`.
  - Passi: 1) campo di ricerca sotto il titolo, poi calendario, riga «Vedi statistiche di <mese>», elenco; 2) intestazione del giorno «Oggi», «Ieri» o la data, con «N ascolti · tempo» presi dai totali del mese, così sono giusti anche se il blocco taglia il giorno; altezza che cresce col testo, intestazione per lo screen reader; 3) ascolti **di fila** dello stesso brano nello stesso giorno = una riga con «× 3» e l'ora del più recente; il gruppo si unisce anche a cavallo di due blocchi; 4) scorrendo il calendario si riduce alla striscia della settimana del giorno in cima, con «Apri il calendario»; 5) toccare un giorno porta il suo titolo in cima (260 ms) e lo evidenzia; un giorno senza ascolti lo dice; 6) tocco su un brano: suona da lì, coda = ciò che è caricato, come oggi; 7) cercando, il calendario si nasconde e i giorni mostrano «N trovati»; 8) animazioni 150-300 ms, immediate con «Riduci animazioni».
  - Stati, tutti nel mockup: vuota, spenta nelle Impostazioni (frase di oggi), scheletro, altro in caricamento, «Questi sono tutti gli ascolti», nessun risultato, errore con «Riprova» e «Apri il Registro».
  - Comando mirato: `flutter test test/ui/history_screen_test.dart test/ui/text_scale_2x_test.dart test/ui/a11y_guidelines_test.dart`
  - Fatto quando: caricando blocchi la posizione non salta; l'ultimo blocco fallito lascia visibile ciò che c'era, con «Riprova» in fondo.
- [ ] 268.5 Togli, Annulla, Statistiche e computer
  - File: `history_list.dart`, `history_screen.dart`, `lib/ui/widgets/track_actions/menu.dart` e `lib/ui/widgets/track_actions.dart` (voce in più passata da chi apre il menu), `stats_screen.dart` (periodo iniziale facoltativo), `test/ui/history_screen_test.dart`, `test/ui/stats_screen_test.dart`, `test/goldens/screens_golden_test.dart`, `test/goldens/desktop_widths_golden_test.dart`.
  - Passi: 1) nel menu del brano «Togli dalla cronologia» con sotto «Esce anche dalle statistiche»; per «× N»: «Togli un ascolto» (il più recente del gruppo) e «Togli tutti e N gli ascolti»; 2) avviso «Ascolto tolto dalla cronologia» con «Annulla» (`showUndoSnack`); la riga torna al suo posto, e «Annulla» funziona anche dopo aver cambiato schermata; 3) togliere l'ultimo ascolto di un giorno toglie anche l'intestazione e aggiorna il calendario senza ricaricare l'elenco; 4) «Vedi statistiche» apre `StatsScreen` su quel mese; 5) computer: riquadro 1136, a sinistra 340 fissi con ricerca e calendario sempre aperto, a destra l'elenco; clic destro = stesso menu; sotto la soglia `CcDims.wideBreakpoint` la versione telefono; 6) immagini di riferimento nuove: telefono e computer, chiaro e scuro, con orologio fisso.
  - Comando mirato: `flutter test test/ui/history_screen_test.dart test/ui/stats_screen_test.dart test/ui/no_hardcoded_strings_test.dart` e `flutter test --update-goldens test/goldens/screens_golden_test.dart`, poi `flutter test test/goldens`
  - Fatto quando: togliere, annullare e sincronizzare funziona da telefono e da computer; le immagini delle altre schermate non cambiano.
- [ ] 268.6 Misure «dopo» e documenti
  - File: `docs/refactor/libreria-e-ricerca/misure.md`, `docs/features.md`, `docs/guida/libreria.md`, `docs/architettura/libreria-e-dati.md`, `docs/architettura/sync-backup-jam.md`.
  - Passi: 1) colonna «Dopo» per le righe della Cronologia, con gli stessi comandi e lo stesso backup di 259.6; 2) guida: calendario, cercare, togliere, e cosa succede sugli altri dispositivi; 3) architettura: i due segni locali, perché non si inviano e non scadono, cosa fanno «Sostituisci» e «Unisci».
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: righe lette per 10 blocchi ≤ 2.000 (oggi crescono a ogni blocco); frame lenti non peggiori di prima.

## Criteri di fine fase
- `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`.
- `flutter test test/data test/data/sync test/services/share test/services/backup`; `TZ=Europe/Rome flutter test test/data/history_period_queries_test.dart test/ui/history_calendar_test.dart`.
- `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `python3 scripts/arb_unused.py`.
- `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/ui/theme_contrast_test.dart test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart test/goldens`.
- Redmi e tablet con app e dati di prova: «Svuota» sul telefono, sincronizza due volte, il telefono resta vuoto e il tablet no; poi si toglie tutto.
- CI verde; `python3 scripts/check_docs_links.py`.

## Tocca a te
Togli un ascolto e controlla che sparisca dalle Statistiche del mese. Svuota la cronologia su un dispositivo, sincronizza e guarda che sull'altro ci sia ancora.

## Note di deviazione

- 268.1: `historyProvider(limit)` e `watchHistory` non ci sono più: blocchi in `history_blocks.dart` (`historyBlocksProvider`), letture in `history_queries.dart`; i totali per mese e anno sono `historyMonthProvider`, `historyYearProvider`, `historyFirstProvider`. A ogni cambio di `plays` o `tracks` il notifier rilegge i soli **id** del tratto caricato (e per intero solo gli ascolti nuovi): così un ascolto tolto, rimesso o arrivato da un backup va al suo posto senza ricaricare l'elenco. Se ne arrivano più di un blocco, riparte dal primo.
- 268.1: i totali del mese non filtrano per la ricerca: «N trovati» (268.4) va contato dalle righe caricate o con un filtro in più su `bucketsOf`.
- 268.2: nel testo del dialogo «Si rimuovono» invece di «Si tolgono»: il glossario (`test/l10n/glossary_test.dart`) vieta «togli/tolto» nei testi. Lo stesso vale per le voci «Togli…» di 268.5.
- 268.2: «Annulla» rimette un ascolto solo se il suo segno `play` c'è ancora (dopo «Svuota» o dopo «Unisci» non fa nulla). `kSchemaVersion` resta 32.
