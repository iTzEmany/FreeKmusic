# Fase 236 — Artisti uniti, cronologia Libreria, anteprima smart

## Obiettivo
Tre ritocchi di liste: Artisti uniti mostra immagine, nome, numero di profili, data dell'unione e «Già seguito» (mai l'id `UC…`); la ricerca in Libreria ha la sua cronologia (10 voci rimovibili); l'editor delle playlist intelligenti mostra l'anteprima dei primi 30 brani, con i filtri soddisfatti quando c'è «Almeno una».

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1512, F-1513, F-1514). Closes F-1512, F-1513, F-1514.
Decisioni: «Artisti uniti (giro-dicembre)», «Cronologia ricerca in Libreria (giro-dicembre)», «Anteprima playlist intelligente (giro-dicembre)», D-397 (playlist intelligenti esistenti invariate), D-393/D-394, D-756, D-873, D-566 (immagine artista a mano), D-355.
Codice: `lib/ui/screens/settings/merged_artists_screen.dart`, `follow_repository.dart:123` (`watchNames`), `artist_alias_repository.dart:18, 97, 121` (+ `ArtistAliases.createdAt`, `artists.dart:26, 85, 110`), `providers/artist_merge_providers.dart:28, 42`, `ui/widgets/artist_avatar.dart`, `net_thumbnail.dart`, `artist_page_sections.dart:16` (`thumbAt`); `library_screen.dart:~345-376`, `cc_search_field.dart:18`, `search/search_screen.dart:92-108, 236-275`, `app_settings.dart:70, 191, 330`, `pref_keys.dart:113`, `library_codec.dart:20, 41`, `settings_sync.dart:65`, `test/support/settings_fixture.dart:47`; `smart/smart_playlist_editor.dart:219-262` (496 righe), `filter_counts_providers.dart:30`, `smart_filter_model.dart:179, 188-193`, `data/rules/rule_sql.dart:28`, `track_repository.dart:238, 342, 353`, `smart_filter_widgets.dart:20-59`. Area: `../architettura/libreria-e-dati.md`, `ui-e-design.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/liste.html` (a Artisti uniti, b ricerca Libreria, c anteprima smart).
Rete: 230.6 (mappa dei gruppi, chiavi dei test, `recentSearches` separata).

## Task
- [x] 236.1 Profili con immagine e dati (F-1512)
  - File: `follow_repository.dart:123` (`watchNames` → profili con nome e `thumbUrl` da `FollowedArtists`/`ArtistLookups`), `artist_alias_repository.dart` (data di unione `createdAt`, conteggio profili), `artist_merge_providers.dart`; test `test/data/follow_repository_test.dart` o nuovo `test/data/merged_profiles_test.dart`.
  - Passi: 1) nessuna richiesta di rete; 2) i gruppi tengono ordine e contenuto verificati da 230.6; 3) il provider espone `{id: (nome, thumbUrl)}`, numero di profili e data.
  - Comando mirato: `flutter test test/data/merged_profiles_test.dart test/ui/merged_artists_screen_test.dart` + `flutter analyze`
  - Fatto quando: la mappa di 230.6 è ancora vera e contiene anche `thumbUrl`.
- [x] 236.2 Riga con avatar, conteggio, data e «Già seguito» (F-1512)
  - File: `merged_artists_screen.dart` (restare sotto 600 righe: estrarre `merged_artist_tile.dart`), ARB («Già seguito» del glossario, «N profili», «Uniti il …»); test `test/ui/merged_artists_screen_test.dart`.
  - Passi: 1) avatar con `NetThumbnail` e ripiego sul monogramma di `ArtistAvatar`; 2) nome, «N profili», data dell'unione, «Già seguito» se seguito (il glossario vince sul «Seguito» del mockup); 3) un profilo mai visto mostra «Altro profilo di X» o un'etichetta, **mai** l'id `UC…` grezzo; 4) tenere le chiavi `group-row-*`, `separate-*`, `split-all-*`, `pair-*`, `unmark-*`; 5) Semantics per riga; bersagli ≥ 48dp.
  - Comando mirato: `flutter test test/ui/merged_artists_screen_test.dart test/ui/no_hardcoded_strings_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: nessun testo `UC…` visibile nel test; le chiavi esistenti funzionano.
- [x] 236.3 Chiave e impostazione della cronologia Libreria (F-1513)
  - File: `pref_keys.dart:113` (chiave nuova, es. `recentLibrarySearches`), `app_settings.dart` (campo, `copyWith`, :70/:191/:330), `library_codec.dart:20, 41`, `settings_sync.dart:65` (per-installazione, come `recentSearches`), `test/support/settings_fixture.dart:47`; test `test/data/search_history_characterization_test.dart`.
  - Passi: 1) lista di stringhe, massimo 10, più recente prima, doppioni senza maiuscole; 2) fissare la chiave nel fixture e nel codec; 3) `recentSearches` non cambia.
  - Comando mirato: `flutter test test/data/search_history_characterization_test.dart test/data/settings_roundtrip_test.dart test/data/settings_prefs_fixture_test.dart test/data/sync/settings_sync_test.dart` + `flutter analyze`
  - Fatto quando: andata e ritorno nel codec; salvare in Libreria non tocca `recentSearches` e viceversa.
- [x] 236.4 Elenco «recenti» nella ricerca Libreria (F-1513)
  - File: `library_screen.dart:~345-376` (query vuota → elenco), nuovo `lib/ui/screens/library/library_recent_searches.dart`, `cc_search_field.dart:18` (`onSubmitted`); riuso di `recentSearches`/`removeRecentSearch` ARB; test `test/ui/library_search_history_test.dart`.
  - Passi: 1) con campo vuoto l'elenco al posto dello spazio bianco; 2) salvataggio solo su Invio o tocco di un risultato, mai a ogni tasto; 3) ogni voce con ✕ da 48dp e tooltip; 4) toccare una voce riempie il campo; 5) campo vuoto e nessuna voce: nessuna intestazione.
  - Comando mirato: `flutter test test/ui/library_search_history_test.dart test/ui/search_screen_test.dart test/ui/a11y_guidelines_test.dart` + `flutter analyze`
  - Fatto quando: scrivere «ab» senza Invio non salva nulla; Invio sì; la lista ha al massimo 10 voci.
- [x] 236.5 Anteprima delle playlist intelligenti: dati (F-1514)
  - File: `track_repository.dart` (metodo `previewByRules(expr, sort, limit:30)` con stessi ordinamento e limite della playlist e, per «Almeno una» con ≥ 2 schede, un `CASE WHEN (<sql scheda>) THEN 1 ELSE 0 END` per scheda con le variabili in ordine; mappa dei paesi come `countryArtistsOf`), nuovo `lib/providers/smart_preview_providers.dart` (con debounce e controllo del risultato scaduto come `liveRuleCountProvider`); test nuovo `test/data/smart_preview_test.dart`.
  - Passi: 1) stessi id dell'elenco reale della playlist per la stessa regola (la fase 230.4 è la rete); 2) le schede soddisfatte per brano; 3) niente etichette se la regola è «Avanzate» (`_raw != null`) o se ci sono meno di 2 schede o è «Tutte»; 4) ordinamento casuale con `sessionSeed`.
  - Comando mirato: `flutter test test/data/smart_preview_test.dart test/data/rules` + `flutter analyze`
  - Fatto quando: gli id dell'anteprima coincidono con quelli di `watchByRules` limitati a 30 e le schede soddisfatte sono giuste su 3 casi.
- [x] 236.6 Anteprima: interfaccia (F-1514)
  - File: nuovo `lib/ui/screens/smart/smart_preview.dart` (l'editor è a 496/600 righe: dentro l'editor solo una chiamata), `smart_playlist_editor.dart:219-262`, ARB («Anteprima», «Corrisponde a: …», 6 lingue); test `test/ui/smart_preview_test.dart`.
  - Passi: 1) sezione espandibile o foglio aperto dal numero dei brani, righe compatte senza selezione; 2) chip dei soli filtri soddisfatti (12sp, contrasto ≥ 4,5:1) con Semantics «Corrisponde a: …»; 3) stato di caricamento e vuoto; 4) le playlist intelligenti esistenti restano identiche (D-397).
  - Comando mirato: `flutter test test/ui/smart_preview_test.dart test/architecture/ratchet_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: con «Almeno una» e 2 schede le righe portano le chip giuste; con «Avanzate» nessuna chip; ratchet verde.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Guardie di 230 verdi; `flutter test test/data/rules` verde; CI verde.

## Tocca a te
Niente di necessario.

## Note di deviazione
- (A) 236.1-236.2: un profilo senza nome si legge «Profilo sconosciuto» o «Altro profilo di X» (mai l'id `UC…`); la data di unione è per riga di alias; «Già seguito» solo per i profili seguiti e non esclusi.
- (B) 236.4: il salvataggio al tocco di un risultato è un `Listener` sui risultati (non `onTap` delle righe); scegliere una voce recente la porta in cima.
- 236.5: `previewByRules` riusa `_byRules` (stessa compilazione, ordine e limite di `watchByRules`; `_byRules` ha il parametro `cards` per le colonne `CASE WHEN`); per restare sotto 600 righe in `track_repository.dart` il codice è stato compattato. Il limite dell'anteprima è `min(30, limite della playlist)`: così sono le prime righe della playlist vera.
- 236.5: l'ordine casuale usa `sessionSeed`; l'anteprima è una lettura unica (non un flusso), rifatta quando cambiano regole, ordine o limite.
- 236.6: la sezione «Anteprima» è aperta di serie (come il mockup) e tiene le righe precedenti mentre ricalcola; le chip portano campo e valore o operatore (es. «Genere: jazz», «Anno ≥ 2010», il nome del dispositivo, mai l’id), testo normale su `surface2` per il contrasto; con «Avanzate» o meno di 2 schede complete nessuna chip; compare solo se la regola non è vuota (o la playlist salvata è vuota di proposito).
