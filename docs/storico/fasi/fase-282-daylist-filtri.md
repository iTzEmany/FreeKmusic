# Fase 282 — Daylist: filtri al posto degli umori

## Obiettivo
L'editor di una fascia ha generi e cinque filtri con il numero di brani adatti; gli umori spariscono; i brani si estraggono a caso con regole di varietà. Fuori: correggere i dati (283).

## Riferimenti
Requisiti R-403…R-424, R-441 in [`../feature/feature-daylist-filtri.md`](../../feature/feature-daylist-filtri.md). Architettura: ultima sezione di [`../architettura/libreria-e-dati.md`](../../architettura/libreria-e-dati.md). Rischi R149, R153, R154. Decisioni: D-1496…D-1515; D-473 resta, D-439 e parte di D-440 e D-1050 sono superate.
Aspetto (specifica visiva): [`../mockups/daylist-filtri/a-pagina.html`](../../mockups/daylist-filtri/a-pagina.html) e [`../mockups/daylist-filtri/comune.html`](../../mockups/daylist-filtri/comune.html) (riquadri 1, 3, 5).
**Revisione**: Sonnet, effort high per 282.1 e 282.2.

## Task
- [x] 282.1 Filtri nella fascia, via gli umori
  - File: `lib/core/daylist/{daylist_slots,daylist_filters}.dart`, `mood_table.dart` (cancellato), `lib/services/daylist/daylist_taste.dart`, `pref_keys.dart` (`daylistMoodTable` fra le ritirate), `settings_store.dart`, `daylist_providers.dart` (chiave della cache), ARB, guida; `test/core/daylist/`.
  - Passi: 1) `DaylistFilters` con JSON tollerante come le fasce (un campo sbagliato torna vuoto); 2) `match` pura con passa, fuori, dato mancante; 3) lettura dei salvataggi vecchi, anche da backup; 4) valori di serie senza filtri; 5) via umori, impostazioni e stringhe.
  - Comando mirato: `flutter test test/core/daylist test/l10n/no_unused_keys_test.dart`
  - Fatto quando: R-403, R-404, R-405, R-411, R-416 verdi; un JSON della 1.11.0 salvato come fixture si apre.
- [x] 282.2 Estrazione a caso e varia
  - File: `lib/services/daylist/daylist_builder.dart`, `daylist_models.dart`, `daylist_store.dart` se serve l'età delle ultime 5, `test/services/daylist/`.
  - Passi: 1) togliere pesi, storia della fascia e riscoperte; 2) ordine dei posti scritto nel documento d'area; 3) artisti uguali mai vicini, contando anche i suggeriti; 4) semi a caso.
  - Comando mirato: `flutter test test/services/daylist`
  - Fatto quando: R-419…R-422 e R-424 verdi con seme fisso, su librerie di 20, 60, 300 e 2500 brani; una modifica alla libreria non rimescola la daylist in corso.
- [x] 282.3 Suggeriti che rispettano i filtri
  - File: `daylist_builder.dart` (controllo asincrono dopo `accept`), `daylist_providers.dart`, `test/services/daylist/daylist_suggestions_test.dart`.
  - Passi: 1) solo con ritmo o epoca accesi, ricerca su `DeezerClient` con il limitatore di oggi; 2) al massimo il doppio dei candidati richiesti e 20 s in tutto, poi valgono i brani già accettati; 3) errore o 429 → dentro senza controllo, registrato con `AppLog`.
  - Comando mirato: `flutter test test/services/daylist/daylist_suggestions_test.dart`
  - Fatto quando: R-423 verde; senza filtri nessuna richiesta in più.
- [x] 282.4 Conteggio
  - File: `lib/providers/daylist_count_providers.dart`, `test/providers/daylist_count_test.dart`, misura in `test/perf/` come quelle di oggi.
  - Passi: 1) righe leggere tenute mentre l'editor è aperto; 2) un passaggio: adatti, senza dato per filtro, adatti senza ciascun filtro; 3) stesso `match` del costruttore.
  - Comando mirato: `flutter test test/providers/daylist_count_test.dart`
  - Fatto quando: R-412 e R-413 (calcolo) verdi; il numero è uguale ai brani che il costruttore considera adatti, su 200 combinazioni di filtri a caso; sotto 300 ms con 2500 brani, e con 50 000 l'interfaccia non si blocca.
- [x] 282.5 Editor della fascia
  - File: `daylist_slot_editor.dart` diviso in widget piccoli in `daylist_settings/`, ARB in 6 lingue, `test/ui/daylist_ui_test.dart`, nuovo `test/ui/daylist_filters_ui_test.dart`.
  - Passi: 1) pagina del mockup A con barra fissa del numero, due colonne sul PC; 2) cursore, tasti, decenni e lingue presenti in libreria (una scelta non più presente resta visibile e si può togliere); 3) avviso sotto 15 con rimedio; 4) riga «Misurati N di M»; 5) «Copia da un'altra fascia».
  - Comando mirato: `flutter test test/ui/daylist_ui_test.dart test/ui/daylist_filters_ui_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart`
  - Fatto quando: R-406…R-411, R-413, R-415, R-417, R-441 verdi a 360 e 1440, scala 1.0 e 2.0, tema chiaro e scuro.
- [x] 282.6 Elenco dei brani adatti e testata
  - File: nuovo schermo in `lib/ui/screens/daylist/`, `daylist_screen.dart`, `daylist_labels.dart`, test UI.
  - Passi: 1) elenco pigro con le righe di oggi e i dati sotto; 2) filtri nella testata della Daylist.
  - Comando mirato: `flutter test test/ui/daylist_filters_ui_test.dart test/ui/daylist_ui_test.dart`
  - Fatto quando: R-414 e R-418 verdi; con 2500 brani lo scorrimento costruisce solo le righe visibili.

## Criteri di fine fase
Comandi mirati verdi, `flutter analyze` pulito, CI verde; `grep -rin "mood\|umor" lib` trova solo la chiave ritirata; documenti d'area e guida aggiornati.

## Tocca a te
Impostare due o tre fasce con la libreria vera, toccare il numero e dire se i brani hanno senso; premere «Rigenera» più volte e guardare la varietà.

## Note di deviazione
- Una Daylist fatta senza suggeriti (offline, YouTube fermo) non si salva (D-474): riavviando l'app nella stessa fascia può cambiare, anche per nuove misure (R-424 vale per quelle salvate).
- «Includi i N brani senza X» conta tutti i brani senza quel dato; chi ne manca due entra solo con tutti e due gli interruttori. Il numero in basso conta solo chi entra davvero.
- Il conteggio con 50 000 brani, 5 generi e i filtri accesi: 23–87 ms nei test (JIT).
