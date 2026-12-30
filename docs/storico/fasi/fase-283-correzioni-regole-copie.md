# Fase 283 — Correzioni a mano, playlist intelligenti, backup e sincronizzazione

## Obiettivo
Ritmo, intensità, voce e lingua si correggono su uno o più brani, si usano nelle playlist intelligenti e non si perdono con backup, sincronizzazione, unioni e download. Chiude la feature.

## Riferimenti
Requisiti R-434…R-439 in [`../feature/feature-daylist-filtri.md`](../../feature/feature-daylist-filtri.md). Architettura: ultima sezione di [`../architettura/libreria-e-dati.md`](../../architettura/libreria-e-dati.md), «Dove viaggia». Rischi R148, R150, R153. Decisioni: D-1496…D-1515.
Aspetto: [`../mockups/daylist-filtri/comune.html`](../../mockups/daylist-filtri/comune.html), riquadri 2a e 2b.
**Revisione**: 283.3 e 283.4 con `reviewer` su Opus (dati salvati e ripristino); il resto Sonnet.

## Task
- [x] 283.1 Foglio «Correggi ritmo, voce e lingua»
  - File: nuovo foglio in `lib/ui/widgets/track_actions/`, `menu.dart`, `bulk_actions.dart`, `selection_bar.dart`, `track_traits_repository.dart` (scritture a mano), ARB in 6 lingue, `test/ui/traits_edit_test.dart`.
  - Passi: 1) un brano: valori di oggi, ×2, ÷2, «Torna automatico» per dato; 2) più brani: si scrive solo ciò che si tocca, in una transazione; 3) presente sui brani di libreria, anche in streaming salvati; assente sugli episodi.
  - Comando mirato: `flutter test test/ui/traits_edit_test.dart test/ui/track_actions_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart`
  - Fatto quando: R-434 e R-435 verdi; il numero dell'editor della fascia cambia dopo una correzione.
- [x] 283.2 Regole delle playlist intelligenti
  - File: `lib/data/rules/{rule_ast,rule_parser,rule_sql}.dart`, `lib/ui/screens/smart/{smart_filter_model,smart_filter_widgets}.dart`, ARB, test delle regole.
  - Passi: 1) campi intensità, voce, lingua; 2) BPM con la precedenza R-433; 3) una regola nuova letta da un'app vecchia non fa danni (come i campi aggiunti in passato).
  - Comando mirato: `flutter test test/data/rules` e i test UI delle playlist intelligenti
  - Fatto quando: R-436 verde; livelli uguali fra SQL e Dart sugli stessi 100 brani.
- [x] 283.3 La riga segue il brano
  - File: `duplicate_repository.dart`, `stream_row_repository.dart`, `lib/services/library/{better_version,app_trash}.dart`, `test/data/traits_follow_test.dart`.
  - Passi: prima i test dei quattro casi, poi il codice; fra due righe con correzioni vince la più recente; la misura resta quella del file che rimane.
  - Comando mirato: `flutter test test/data/traits_follow_test.dart` e i test esistenti dei quattro file
  - Fatto quando: R-439 verde, compreso l'annullamento di «versione migliore».
- [x] 283.4 Backup e sincronizzazione
  - File: `lib/data/backup/user_data.dart` e lettori, `backup_queries.dart`, `backup_merge.dart`, `lib/data/sync/tables_sync.dart`, `playlist_sync_repository.dart`, test di backup e sync, fixture di backup senza il campo.
  - Passi: 1) campo facoltativo nel backup, `kBackupFormat` invariato; 2) lista `traits` nel pacchetto, letta con controlli su ogni valore (BPM 30–300, livello 0–2, lingua dell'elenco, data non futura); 3) solo fra dispositivi propri.
  - Comando mirato: `flutter test test/data/backup test/data/sync test/data/backup_merge_test.dart test/data/backup_queries_test.dart test/data/playlist_sync_repository_test.dart`
  - Fatto quando: R-437 e R-438 verdi; un pacchetto con valori assurdi non scrive nulla e non interrompe il resto.
- [x] 283.5 Chiusura
  - Passi: 1) guida, `features.md`, note in `release-notes/1.12.0.md`, indice delle decisioni superate; 2) prova sul Redmi con un database schema 33 di prova: aggiornamento, misura, Daylist, correzione, backup e ripristino; 3) sincronizzazione Redmi e tablet con una correzione e un «Torna automatico»; 4) `docs/ideas.md` e `prossimi-lavori.md`: righe risolte tolte, R-442…R-444 aggiunte.
  - Fatto quando: ogni prova ha l'esito nelle note; i dispositivi sono ripuliti.

## Criteri di fine fase
Comandi mirati verdi, `flutter analyze` pulito, CI verde, nessun requisito I senza prova.

## Tocca a te
Fare un backup prima di aggiornare; correggere due o tre brani sul telefono, sincronizzare col PC e guardare che arrivino.

## Note di deviazione
- Prova del 30/12 su Redmi e tablet, app di prova del commit `ef885058` (le correzioni della revisione finale sono arrivate dopo e hanno solo i test):
  - aggiornamento da schema 33 a 34: riuscito (brani e playlist; i cuori non provati per un errore nei dati di prova);
  - misura: 30 brani su 30, ritmo entro 1–2 BPM; Daylist: conteggi uguali al database, avviso sotto 15, «Includi», filtri rispettati;
  - correzioni: ×2, intensità, tre brani insieme, «Torna automatico», lista intelligente aggiornata: riuscite;
  - sincronizzazione: 4 correzioni nominate nell'anteprima e arrivate; «Torna automatico» dal tablet al Redmi; poi «già allineate»;
  - backup creato sul Redmi; **ripristino non provato sul telefono**: il selettore file di Android non rispondeva ai tocchi di adb. Lo stesso file, ripristinato in un test con i due modi: 30 misure e 4 correzioni tornate;
  - testo al 200 %: riuscito sul tablet; il Redmi (Android 10) non accetta quella scala.
