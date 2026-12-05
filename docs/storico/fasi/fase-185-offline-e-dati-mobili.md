# Fase 185 — Un solo «Offline» e un solo «Usa i dati mobili»

## Obiettivo
Per playlist e album un solo «Offline» con due scelte: «Per sempre» (download veri, D-578) e «Gestiti da soli» (area gestita, D-790), con avviso se «Offline automatico» è spento e nessun brano tenuto due volte (preferiti). In Impostazioni > Rete un solo «Usa i dati mobili» con le eccezioni per funzione; i quattro interruttori attuali migrano senza cambiare cosa usa i dati oggi. Restano fuori: la pulizia dei segni orfani `offlinePlaylists` (fase 190).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-125/126, F-1017: mappa delle chiavi `mobileData.*`), §2 percorso 7b; `../refactor/audit-completo/rete.md` §3 (`offline_choice_test`, `mobile_data_migration_test`, `settings_network_test`). Closes F-1011, F-1012, F-1013, F-1017.
Decisioni: D-862 «Offline della playlist (F-1011, F-1012)», D-863 «Dati mobili (F-1017)», D-888 «Eccezioni dei dati mobili (F-1017)», D-878 «Glossario: togliere e svuotare».
**Specifica visiva**: `../mockups/audit-completo/offline-e-rete.html` (A: Offline della playlist; B: Impostazioni > Rete e dati mobili); foto di oggi `../mockups/audit-completo/prima/{playlist-menu,playlist,impostazioni-rete}.png`.
Codice: `lib/services/offline/`, `offline_providers`, pagina playlist (intestazione «Scarica»/«Tieni offline» e voce di menu «Offline»), chiavi `shufflePlusUnmeteredOnly`, `prefetchOnMobile`, `enrichOnMetered`, `releasesUnmeteredOnly`. Area: `../architettura/online.md`, `../architettura/riproduzione-e-coda.md`.

## Task
- [x] 185.1 Migrazione dei quattro consensi (senza cambiare il comportamento) (F-1017)
  - File: `lib/data/settings/settings_store.dart` (chiavi `mobileData`, `mobileData.prefetch`, `.enrich`, `.suggestions`, `.releases`), `kRetiredSettingKeys` (le quattro vecchie), `lib/services/share/settings_sync.dart` (le nuove non sono sincronizzate), nuovo `test/providers/mobile_data_migration_test.dart`.
  - Passi: 1) mappa: `prefetch ← prefetchOnMobile`; `enrich ← enrichOnMetered`; `suggestions ← !shufflePlusUnmeteredOnly`; `releases ← !releasesUnmeteredOnly`; `mobileData` = vero se almeno una eccezione consente i dati; 2) migrazione idempotente all'avvio e dopo un ripristino; 3) «generale spento» ignora le eccezioni; 4) `mobile_data_keys_test` (181.5) resta verde.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/mobile_data_migration_test.dart test/providers/mobile_data_keys_test.dart test/data/settings_keys_classification_test.dart` + `flutter analyze`
  - Fatto quando: con i default, cosa usa i dati mobili prima e dopo è identico (tabella del test).
- [x] 185.2 Interruttori in Impostazioni > Rete (mockup B) (F-1017)
  - File: `lib/ui/screens/settings/` (pagina Rete), pagina Riproduzione (via «Solo su Wi‑Fi» di Casuale+), pagine Release/Online, ARB (6 lingue), test nuovo `test/ui/settings_network_test.dart`, e `shuffle_plus_tiles_test`, `release_settings_tiles_test` (parte cancellata).
  - Passi: 1) «Usa i dati mobili» con sotto «Anche con i dati mobili» per pre-carica, arricchimento, suggeriti/Casuale+/Daylist, nuove uscite, attivi solo con il principale spento; 2) i consumatori leggono le chiavi nuove; 3) un testo che spiega perché un lavoro non parte; 4) le domande per azione (`updateMeteredAsk`, `keepOfflineMeteredAsk`) restano.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/settings_network_test.dart test/ui/release_settings_tiles_test.dart test/ui/shuffle_plus_tiles_test.dart test/l10n/arb_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: un solo «Usa i dati mobili» in tutta l'app; «Solo su Wi‑Fi» di Casuale+ sparito.
- [x] 185.3 Un solo «Offline» per playlist e album (mockup A) (F-1011, F-1012)
  - File: pagina playlist e album, `lib/services/offline/` (nessun brano due volte; `keepLonger` dei preferiti), ARB, nuovo `test/ui/offline_choice_test.dart`, `offline_ui_test` (parte cancellata).
  - Passi: 1) intestazione e menu fusi in «Offline» → «Per sempre» / «Gestiti da soli» (playlist aperta + 2 tocchi); 2) «Per sempre» toglie il segno gestito; 3) con `offlineAuto` spento «Gestiti da soli» chiede «Accendere Offline automatico?» (+1 tocco); 4) i preferiti non si tengono due volte (F-1013); 5) il vecchio «Tieni offline» non compare più; nessuna chiave nuova.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/offline_choice_test.dart test/ui/offline_ui_test.dart test/services/offline test/providers/keep_offline_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: flip dei test sulle regole opposte nello stesso commit; nessun brano due volte su disco (test).
- [x] 185.4 Prova sul telefono e documenti (F-1011, F-1012, F-1017)
  - File: `../architettura/online.md`, `../architettura/riproduzione-e-coda.md`, `../features.md` (FE-126 in FE-125), `../guida/download.md`, `../guida/casuale-plus.md`.
  - Passi: 1) Mi A3 (volume 0): playlist piccola «Per sempre» e «Gestiti da soli», avviso con automatico spento, dati mobili spenti → il lavoro non parte e lo dice; 2) documenti.
  - Comando mirato: `python3 scripts/check_docs_links.py`; prova adb
  - Fatto quando: prova passata; documenti allineati.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; backup 1.9.0 con le quattro chiavi vecchie ripristinabile.

## Tocca a te
Provare «Gestiti da soli» in un giorno vero col telefono in tasca (batteria e spazio).

## Note di deviazione
- 185.1: la lettura segue D-863 e D-888, non la riga del task: una funzione usa i dati mobili se il principale è acceso o se la sua eccezione lo consente; il principale si accende solo se tutti e quattro i consensi vecchi lo consentivano (D-912). Migrazione con segno `mobileData.migrated` (solo backup), chiavi vecchie potate solo a migrazione riuscita, ripristino parziale che tocca solo le chiavi portate dal backup (D-914). La funzione sta in `mobile_data_migration.dart` per non allargare `settings_store.dart`.
- 185.2: la frase «perché non parte» compare solo con tutte le eccezioni spente; il gruppo non c'è sul desktop.
- 185.3: foglio a tocco singolo senza «Applica» né righe di dettaglio (dimensioni, «3 di 3 pronti»); l'avviso con l'automatico spento è una domanda, non un interruttore nel foglio; terza riga «Non tenere offline» quando la playlist è segnata. Album segnati `a:` + chiave canonica, che segue le correzioni dei tag (D-913, D-915). Nessun test `CHAR-DEFECT` da invertire: le due voci di menu «Offline» sono uscite dalla caratterizzazione dei menu.
- 185.4 sul Mi A3 (2026-12-05): valori migrati (principale spento; Pre-carica e Nuove uscite accese), «Offline» → «Gestiti da soli» con la domanda sull'automatico (Annulla non cambia nulla), «Per sempre» scarica e toglie il segno; con Wi‑Fi spento e tutte le eccezioni spente Rete dice perché i lavori aspettano; Casuale+ ripiega sui brani locali. Nessun crash.

