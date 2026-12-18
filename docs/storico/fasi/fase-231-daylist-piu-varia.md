# Fase 231 — Daylist più varia e «Salva come playlist»

## Obiettivo
La Daylist smette di proporre sempre gli stessi ~35 brani propri: estrazione pesata da un bacino più largo, penalità sulle ultime daylist, quota «riscoperta», semi della radio estratti fra i primi 20. Poi la voce «Salva come playlist» nel menu ⋮. Restano la fascia oraria e la quota online (D-474) e gli invarianti (50 voci, nessun doppione, generi evitati, minimo 15).

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1515, F-1516, F-1517, F-1518, F-1519). Closes F-1515, F-1516, F-1517, F-1518, F-1519.
Decisioni: «Daylist più varia (giro-dicembre)», «Soglia di varietà della Daylist (giro-dicembre)» (sovrapposizione ≤ 30%), «Salva Daylist come playlist (giro-dicembre)» (sostituisce l'alternativa scartata in D-433), D-474 (una daylist per fascia), D-761 (righe ombra nelle playlist).
Codice: `lib/services/daylist/daylist_builder.dart` (`plan` ~230-270, `_pickOwn` ~395, `take(_seedCount)`), `daylist_store.dart`, `lib/providers/daylist_providers.dart:107, 206, 265, 271, 359`, `lib/ui/screens/daylist/daylist_screen.dart:39`, `playlist_repository.dart:382` (`createWithStreams`), `StreamRowRepository.ensureStreamRow`, `daylist_labels.dart` (`daylistName`). Area: `../architettura/riproduzione.md` o l'area che descrive la Daylist.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/liste.html` (parte d: menu ⋮ della Daylist).
Rete: test di caratterizzazione di 230.3 (da ribaltare qui).

## Task
- [x] 231.1 Estrazione pesata dal bacino largo (F-1515, F-1517)
  - File: `lib/services/daylist/daylist_builder.dart`; test `test/services/daylist/daylist_builder_test.dart`, `daylist_selection_characterization_test.dart`.
  - Passi: 1) bacino = primi ~3N per ascolti nella fascia; 2) estrazione senza reinserimento con peso attenuato (radice quadrata o logaritmo degli ascolti, scegliere e scrivere nel commento «perché»), usando il `Random` già iniettato; 3) quota «riscoperta» (~15% dei brani propri) di brani non ascoltati da N giorni (costante con nome), presi a caso; 4) invarianti invariati; 5) ribaltare il test di 230.3: la parte propria non è più la top-N.
  - Comando mirato: `flutter test test/services/daylist` + `flutter analyze`
  - Fatto quando: con seme fisso il risultato è identico a ogni esecuzione; con semi diversi cambia; 50 voci, quota, niente doppioni, generi evitati, minimo 15 verdi.
- [x] 231.2 Penalità ai brani delle ultime daylist (F-1518)
  - File: `lib/services/daylist/daylist_store.dart`, `daylist_builder.dart`, `lib/providers/daylist_providers.dart:206`; test `test/services/daylist/daylist_store_test.dart`.
  - Passi: 1) `daylist_store` conserva gli id propri delle ultime K daylist (K con nome, ~5), vecchi file senza il campo si leggono come vuoto; 2) il builder riceve gli id recenti e ne moltiplica il peso per un fattore < 1; 3) `regenerate()` e il cambio di fascia salvano la daylist nuova nello storico; la daylist della fascia resta la stessa finché la fascia non cambia (D-474).
  - Comando mirato: `flutter test test/services/daylist/daylist_store_test.dart test/services/daylist/daylist_builder_test.dart` + `flutter analyze`
  - Fatto quando: leggere un `daylist.json` vecchio non fallisce; dopo due build l'elenco ha al massimo K insiemi.
- [x] 231.3 Semi della radio fra i primi 20 (F-1516)
  - File: `daylist_builder.dart` (`take(_seedCount)`), `daylist_providers.dart:271`.
  - Passi: 1) i 5 semi si estraggono a caso fra i primi 20 per ascolti (stesso `Random`); 2) meno di 20 brani: tutti quelli disponibili.
  - Comando mirato: `flutter test test/services/daylist` + `flutter analyze`
  - Fatto quando: su 10 semi casuali compaiono ≥ 2 insiemi di semi diversi.
- [x] 231.4 Test della metrica di varietà (decisione «Soglia di varietà della Daylist»)
  - File: nuovo `test/services/daylist/daylist_variety_test.dart`.
  - Passi: 1) stessi dati della caratterizzazione (≥ 80 brani, conteggi graduati), `now` fisso; 2) due daylist consecutive (la seconda con gli id della prima come penalità): sovrapposizione dei brani propri ≤ 30%; 3) su 10 semi l'unione dei brani propri ≥ 2× una daylist; ≥ 2 insiemi di semi diversi; 4) il feedback: dopo aver «ascoltato» la prima daylist (conteggi +1) la seconda resta sotto la soglia.
  - Comando mirato: `flutter test test/services/daylist` + `flutter analyze`
  - Fatto quando: le tre soglie sono asserzioni verdi e stabili (nessun orologio vero).
- [x] 231.5 «Salva come playlist» (F-1519)
  - File: `lib/providers/daylist_providers.dart` (azione, accanto a `DaylistActions.play` ~359), `daylist_screen.dart` (voce nel menu ⋮), `lib/l10n/*.arb` via `scripts/arb_add.py`; test nuovo `test/providers/daylist_save_playlist_test.dart` e `test/ui/daylist_ui_test.dart` (se esiste, estendere).
  - Passi: 1) per ogni voce propria l'id, per ogni suggerita `ensureStreamRow(result)`; 2) togliere i brani bloccati (`withoutBlocked`, come `play`); 3) `createWithStreams` con nome da `daylistName` (fascia e data); 4) messaggio di conferma con «Apri»; 5) testi nelle 6 lingue col glossario, poi `flutter gen-l10n`; 6) aggiornare `decisioni.md` solo se serve una nota su D-433 (la riga nuova c'è già).
  - Comando mirato: `flutter test test/providers/daylist_save_playlist_test.dart test/ui/daylist_ui_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: la playlist contiene gli id propri e le righe ombra dei suggeriti, senza i bloccati; nessun cambio di schema.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- `flutter test test/services/daylist` verde con le tre soglie di varietà; guardie di 230 (ratchet, l10n, a11y) verdi; CI verde.

## Tocca a te
Facoltativo sul Redmi (`.claude/pilot.md` § Telefoni, volume 0): aprire la Daylist due volte in fasce diverse e salvarla come playlist.

## Note di deviazione
- 231.1: bacino = primi 150 brani (3 × 50); peso = radice quadrata di (ascolti + 1); riscoperta = brani ascoltati almeno una volta e fermi da più di 60 giorni.
- 231.2: la penalità dipende da quanto è recente la daylist (0,002 · 0,1 · 0,3 · 0,55 · 0,8 sulle ultime 5): un fattore unico si satura quando ogni brano del bacino è in una delle 5. `DaylistStore.clear()` cancella tutto (lo usa Memoria); `clear(keepRecent: true)` lascia lo storico per `regenerate()`, che però nessuna schermata chiama (già prima di questa fase).
- 231.2, in più: una daylist non salvata (senza rete) usa un seme ricavato dalla fine della fascia, così resta la stessa a ogni avvio (D-1076).
- 231.4, misure su 10 semi (massimo): due daylist di fila 0%, anche dopo un ascolto in più di ogni brano; catena di 8 daylist 6%; catena con 90 brani e tutti i 50 posti propri 22% (il minimo possibile è 20%; sul Redmi, prima di rafforzare la penalità sull'ultima daylist, 32-46%). Soglia 30%.
- 231.5: l'azione sta in `lib/providers/daylist_save_provider.dart` e non in `DaylistActions`; il nome è fascia e data come nel mockup, senza i generi di `daylistName`; i brani eliminati nel frattempo si saltano.
