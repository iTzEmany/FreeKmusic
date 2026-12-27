# Analisi — libreria-e-ricerca
ID: F-NN reperto del refactor · D-NN decisione · FE-NN funzione (`docs/features.md`)

**Tipi**: ui, features, flows, data, copy. **Ambito**: [`richiesta.md`](richiesta.md) (decisioni dell'utente del 2026-12-20, già prese).
**Base**: `master` a `4cab5b0e` (1.9.2), schema DB 31, 284 funzioni nell'inventario, 2611 testi in 6 lingue. Le fasi nuove partono da 259: dopo la 258 i numeri di riga vanno ricontrollati.
Formato: F-NN · area · titolo · dove · prova · danno · impatto/rischio/costo · proposta. `[chiedere]` = scelta portata all'utente, esito in «Scelte».

## Scelte
Decisioni del 2026-12-20, testo completo in `docs/decisioni.md` (righe «(libreria-e-ricerca)»).

- **Si affrontano**: tutti i reperti nell'ambito della richiesta, più F-1687 (Svuota cronologia), F-1742 (Cestino), F-1863 (messaggio del cuore sugli episodi), la causa dei download falliti con «Riprova», il singolo ascolto da togliere.
- **Cadono**: F-1667..F-1675 come scritti (tabelle eliminate, nessuna conversione; valgono F-1871..F-1873), idea 1 di Cerca (top 20 mondiale), idea 3 (nuove uscite), F-1711 (OPML) e F-1718 (lingue, registrazione, ascoltate di recente: fuori richiesta).
- **Senza lavoro** (informativi o già risolti da una decisione): F-1678 (le regole `tag:` spariscono), F-1688 (il Registro è già limitato a 30 giorni), F-1689 (griglia e densità restano sul dispositivo, D-739), F-1764 (sovrapposizioni con 254 e 256, già nelle fasi), F-1862 (i due pulsanti restano, vicini).
- **Rinviati**: F-1696; pt-PT o pt-BR (già in `handoff.md`, «Testi e lingue»).
- **Non si tocca**: risultati della ricerca musicale; mockup approvati di `giro-natale`; formato della sincronizzazione (1.8.0-1.9.2 devono continuare a funzionare); lettura dei backup vecchi; Android Auto; tag dei file audio e casa discografica; nessun pacchetto nuovo; nessun consumo in più in background (D-1108).
- **Da decidere sui mockup**: ordine dei pulsanti e «Nuova playlist», nome e aspetto del Registro, misure comuni (titolo, copertine, filtri, posto della ricerca, larghezza sul computer).

## Obiettivo
Un compito per ogni parte: **Cerca** trova ciò che non si ha ancora (Musica, Podcast, Radio), **Libreria** contiene solo ciò che è salvato, **Impostazioni** tiene gli strumenti (Registro, Memoria, Cestino).

| Oggi | Dopo | Mockup (`docs/mockups/libreria-e-ricerca/`) |
|---|---|---|
| Libreria: filtri, elenco e pulsanti | solo pulsanti, con Playlist, Album e Artisti grandi; lente su tutto il salvato | `libreria.html` (B) |
| Cerca: solo musica | tre sezioni, anche senza YouTube | `cerca.html` (A) |
| Podcast e Radio: scoperta e salvati insieme | scoperta in Cerca, salvati in Libreria | `podcast-radio.html` (A) |
| Cronologia: elenco di giorni | calendario, striscia della settimana, ricerca | `cronologia.html` (B) |
| Registro: giorni e categorie sbagliate | «Da guardare», poi i giorni; «Riprova» | `registro.html` (A) |
| 5 tipi di ordinamento, 3 comandi | un tipo, un foglio, una scelta per schermata | `libreria.html` |
| Etichette | tolte, schema 32 | nessuno |

Misure comuni: titolo 24, copertina negli elenchi 48, ricerca sotto il titolo, filtri rettangolari raggio 8, 1136 griglie e 960 elenchi (`base.css`). Le decisioni sono in `docs/decisioni.md`.

## Rete
**Regole valide per tutte le aree**: ogni prova nuova usa `test/support/temp_dir.dart` (cartella propria, DB e flussi chiusi prima di cancellare), orologio finto (`fakeAsync` o `now:` passato come parametro, mai `Future.delayed`) e rete finta (stile `FakeWeb` di `test/services/podcast/apple_podcasts_test.dart`). Le prove del calendario usano giorni fissi: fine mese, 29 febbraio, 1 gennaio, notte del cambio ora legale (Europa/Roma) e fuso diverso da UTC.

**1. Etichette via, schema 32, compatibilità**
- Protezioni oggi:
  - `data/backup_merge_tables_test.dart` fissa «Unisci» con etichette (righe 46-170, 297: nomi vuoti scartati).
  - `services/backup/restore_service_test.dart:854` fissa «Sostituisci».
  - `data/sync/tables_sync_test.dart` e `services/share/sync_two_devices_test.dart` fissano `tags`/`tagged` sul filo, con i limiti `kMaxTaggedPairs`.
  - `data/duplicate_merge_test.dart:94` fissa il passaggio delle etichette nella fusione.
  - `data/smart_preview_test.dart:48` e `data/rules/*` fissano la regola «etichetta» (`rule_sql`, `rule_corpus`, `rule_order_limit_characterization`).
  - `data/migration_test.dart:221` e `migration_chain_test`, `migration_schema_equality_test`, `migration_guard_test` fissano lo schema fino al 31.
  - `test/fixtures/wire/1.9.0/sync/collections.json` ha già `tags` e `tagged` pieni.
- Non coperto:
  - Lettura di un backup con etichette dopo la rimozione delle tabelle.
  - Passo 31→32 su un DB con etichette.
  - Una regola intelligente salvata con `tag:` (come si comporta: ignorata o regola scartata).
  - `tags: []` inviato a un 1.9.2 e `tags` pieni ricevuti da 1.9.2 (ignorati, nessun errore).
- Da scrivere prima (nel commit prima del codice):
  - `data/migration_v32_user_tags_test.dart`: parte da `schema_v31.sql` con etichette e brani etichettati, controlla che le due tabelle spariscano e il resto resti. Fixture: `schema_v31.sql` esiste, aggiungere `schema_v32.sql`.
  - `services/backup/restore_labels_compat_test.dart`: un backup `.db` con `user_tags`/`track_tags` popolate, importato in «Sostituisci» e in «Unisci», con brani e playlist uguali a prima. Fixture: da costruire con lo schema 31 (`v28_backup.zip` ha le tabelle solo se erano già create: da verificare). Mancano backup di 1.9.x con etichette piene.
  - `data/sync/labels_wire_compat_test.dart`: il pacchetto di `wire/1.9.0` con `tags`/`tagged` pieni si legge senza errore e senza scrivere nulla; quello inviato ha `tags` e `tagged` vuoti. Fixture: `wire/1.9.0/sync/collections.json` (esiste).
  - `data/rules/smart_rule_without_tag_test.dart`: regola salvata con etichetta, caricata dopo la rimozione.
  - Fusione dei doppioni (`duplicate_merge_test`) senza il ramo etichette: il resto resta uguale.
- Da cancellare o riscrivere (solo perché il comportamento sparisce): `ui/tags_test.dart` (250 righe), `data/tag_repository_test.dart`, `providers/tag_providers_test.dart`, i blocchi etichette di `backup_merge_tables_test` (46, 80-84, 150-170, 297-302), `restore_service_test.dart:854-880` (diventa «ignorate»), `duplicate_merge_test.dart:94-96`, `smart_preview_test.dart:48`, la parte `tagged` di `tables_sync_test` e `sync_two_devices_test` (righe 126-215: diventa «vuoto»), `migration_test.dart:221-229`. Restano: le prove dei tag audio (`tag_writer_test`, `safe_tag_writer_*`, `tag_write_options_test`) e `tag_backups_provider_test`: parlano dei tag nei file, non delle etichette.

**2. «Ordina per» unico**
- Protezioni: `data/library_sort_characterization_test.dart` (alpha, recent, added), `ui/sort_sheet_test.dart`, `ui/library_screen_test.dart:684-735`, `data/sync/settings_sync_test.dart` (righe 41, 114, 227, 268: chiavi sincronizzate), `data/settings_keys_classification_test.dart`, `data/settings_prefs_fixture_test.dart` con `fixtures/prefs/1.9.0*.json` (che hanno `librarySort`).
- Non coperto: mappa per schermata, migrazione dalla coppia vecchia, sincronizzazione con 1.9.2 che ignora la chiave nuova, artisti per numero di brani, genere ordinato.
- Da scrivere prima: `data/sort_map_migration_test.dart` (da `prefs/1.9.0.json`: la scelta di oggi diventa quella della Libreria e i vecchi `librarySort`/`librarySortAscending` restano scritti per 1.9.2); `data/sync/sort_map_sync_test.dart` (due dispositivi: si uniscono schermata per schermata, in conflitto sceglie l'utente nell'anteprima come per le altre impostazioni; JSON sconosciuto non rompe).
- Da riscrivere: `library_screen_test.dart:703-735` (regole per scheda).

**3. Libreria a pulsanti**
- Protezioni: `ui/library_screen_test.dart` (~1100 righe), `ui/library_results_test.dart`, `library_check_sections_test.dart`, `library_search_history_test.dart`, `library_playlist_menu_test.dart`, `all_tracks_screen_test.dart`, `flows/flow_01,03,04,06`, `text_scale_2x_test.dart` (library, all tracks), golden `desktop_100_library*.png`.
- Non coperto: lente su podcast e radio e playlist intelligenti, tre grandi con copertina, «+» (playlist, intelligente, CSV), primo avvio, scansione e errore dopo il cambio.
- Da scrivere prima: `ui/library_buttons_characterization_test.dart`, che oggi fissa primo avvio, scansione in corso ed errore (restano in pagina); poi `ui/library_lens_everything_test.dart` (nuova). Prima del codice fotografare i tocchi dei flussi.
- Da cancellare con il cambio (comportamento che sparisce): in `library_screen_test.dart` i test su filtri Tutto/Album/Playlist/Artisti (121-163, 482-507, 800, 878, 1120), scorciatoie (736-760, 818-892: i tre pulsanti 892), menu ⋮ e `playlist_search_big_test` se legato alle schede. Restano: ricerca con debounce, Esc, scorrimento, 2x, A–Z, barra a scorrimento.

**4. Cerca a tre sezioni**
- Protezioni: `ui/search_screen_test`, `search_sources_test`, `search_dock_test`, `search_operators_test`, `search_typing_characterization_test`, `data/search_history_characterization_test.dart`, `test/services/online/search/*`, `providers/podcast_discover_providers_test.dart`.
- Non coperto: scheda presente senza YouTube (`kEnableYoutube` falso) con Podcast e Radio e senza Musica; si apre su Musica con link condivisi e Shazam; ricerche recenti solo in Musica.
- Da scrivere prima: `ui/search_sections_test.dart` (tre pulsanti, si chiudono mentre si scrive, build senza YouTube) e un test di non regressione dei risultati musicali.
- Da riscrivere: i test che si aspettano la scheda nascosta senza YouTube (D-358) e quelli sulle sezioni D-403/D-370.

**5. Podcast e Radio**
- Protezioni: `ui/podcast_discover_test`, `podcast_screens_test`, `podcast_error_test`, `radio_screen_test`, `radio_home_library_test`, `radio_add_station_test`, `services/podcast/*`, `services/radio/*` (`near_you_test`, `radio_catalog_test`, `radio_browser_client_test`), `services/online/catalog/catalog_cache_test.dart` (classifica fresca a 23 h, scaduta a 25 h), `apple_podcasts_test.dart` (richieste contate con un client finto), `data/podcast_*`, `data/radio_repository_test`.
- Non coperto: raccolta da 10 paesi (massimo 10 richieste, 0 con copia valida, nessuna richiesta doppia con copia assente: F-1868), paese per sezione, schermata «Episodi che mi piacciono» (query nuova, compresi i cuori già messi), paginazione dei generi radio, «Vicino a me» senza posizione.
- Da scrivere prima: `services/podcast/world_chart_test.dart` (client finto che conta e restituisce errori; disco = cartella propria; orologio finto); `data/liked_episodes_test.dart`; `services/radio/genre_paging_test.dart`; `data/settings_chart_country_test.dart` (3 chiavi, migrazione dal paese unico).
- Da cancellare: i test sul limite fisso di 50 stazioni e sui link «Iscriviti».

**6. Cronologia**
- Protezioni: `ui/history_screen_test.dart` (giorni, orari, ordine, «Svuota» che chiede prima e tiene i conteggi, elenco vuoto, cronologia spenta), `data/play_history_test.dart` (blocchi con `before`, brano senza file escluso, ombra inclusa, flusso, `groupHistoryByDay`), `data/stats_queries_test`, `stats_snapshot_characterization_test`.
- Non coperto: calendario e intensità, ricerca, interrogazioni per periodo, tolta di un solo ascolto (e uscita dalle Statistiche), «Svuota» dopo una sincronizzazione (oggi `plays` si sincronizza: serve una prova che gli ascolti cancellati non tornano), solo musica, 50.000 ascolti.
- Da scrivere prima: `data/history_period_queries_test.dart` (fine mese, 29 febbraio, cambio ora, fuso, 50.000 ascolti con conteggio delle interrogazioni a ogni schermata), `data/history_remove_one_test.dart` (anche Statistiche), `services/share/history_clear_sync_test.dart` (due dispositivi: Svuota, sincronizza, resta vuoto; con 1.9.2 senza errore: pacchetto `wire/1.9.0` con `plays`).
- Da riscrivere: «clearing asks first…» e il test sull'elenco per giorni dopo il cambio in calendario; `groupHistoryByDay` se cambia la firma.

**7. Registro**
- Protezioni: `ui/activity_log_screen_test.dart` (38 test: gruppi per giorno, filtri con conteggi, «Svuota registro» con conferma, 2x, desktop a due pannelli, «Da confermare»), `second_opinion_log_screen_test`, `log_export_tile_test`, `data/activity_log_repository_test`, `providers/activity_log_test`.
- Non coperto: categorie nuove, causa del download fallito con «Riprova», «Da guardare» in cima, «Da confermare» separato.
- Da scrivere prima: `ui/activity_log_failed_download_test.dart`; non regressione: `Ieri` e `Oggi` con orologio finto a mezzanotte e 1 gennaio (esiste solo `:390`).
- Da riscrivere: i test sui filtri se cambiano le categorie.

**8. Cestino, misure comuni, testo a 200%, nomi**
- Protezioni: `services/library/app_trash_test`, `better_version_*`, `ui/better_version_sheet_test`, `text_scale_2x_test`, `anello_text_scale_test`, `a11y_guidelines_test`, `accessibility_characterization_test`, `tap_targets_test`, `button_tap_sweep_test`, `talkback_labels_test`, `l10n/*`, golden `goldens/ui_fluida_golden_test.dart` e `theme_preview_golden_test.dart`.
- Non coperto: Cestino raggiungibile da Impostazioni › Libreria, titolo 24, copertina 48, filtri con raggio 8, 1136/960 sul computer.
- Da scrivere: voce Cestino aperta da Impostazioni; aggiungere nuove schermate (Libreria, Cronologia, Podcast salvati, Episodi che mi piacciono, Registro, Cerca) all'elenco di `text_scale_2x_test.dart`.

**Metriche (soglia · comando)**
- Etichette nel codice = 0, salvo i punti ammessi: `grep -rnE "user_tags|track_tags|UserTags|TrackTags|TagRepository|TaggedTrack|limitTagged|smartFieldTag|syncTags|restoreMergeTags|TagsScreen" lib test | grep -vE "test/fixtures/db/|migration|backup_db_reader|restore_|tables_sync|sync_routes|wire/|DROP TABLE IF EXISTS|schema_v28_snapshot_test|labels_wire_compat_test"`. Ammessi: la migrazione 32 (i due `DROP TABLE IF EXISTS`), la lettura dei backup, il formato di sincronizzazione e le due prove che nominano le tabelle per dire che non ci sono più (`schema_v28_snapshot_test.dart`, `labels_wire_compat_test.dart`).
- Tocchi (flussi di 243: Libreria→brano, playlist, shuffle): `flutter test test/ui/flows` (`test/support/flow_taps.dart` asserisce il numero dichiarato): i conteggi di oggi, al massimo +1 per aprire un album, una playlist o un artista dalla Libreria.
- Richieste per la classifica mondiale ≤ 10, e 0 con copia valida: `flutter test test/services/podcast/world_chart_test.dart`.
- Interrogazioni per l'elenco della Cronologia con 50.000 ascolti: una per blocco (stesso test della sezione 6).
- Testi fissi nel codice = 0: `flutter test test/ui/no_hardcoded_strings_test.dart`. Chiavi ARB non usate = 0: `flutter gen-l10n && flutter test test/l10n && python3 scripts/arb_unused.py` (le 19 chiavi delle etichette sono già nell'elenco).
- Testo a 200% senza overflow: `flutter test test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart test/ui/a11y_guidelines_test.dart`.
- Immagini di riferimento: `flutter test test/goldens/ui_fluida_golden_test.dart` (da rigenerare solo a mano per le schermate cambiate).
- Compatibilità e schema: `flutter test test/services/share test/jam test/data/sync test/services/backup test/data/settings_prefs_fixture_test.dart && node --test test/site/fragment.test.mjs`; `flutter test test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart` (ora a 32); `flutter analyze`; `flutter test test/architecture/ratchet_test.dart`.

**«Comportamento invariato» qui vuol dire**
1. I risultati della ricerca musicale, l'ordine di brani, album e artisti, e i conteggi (ascolti, Statistiche) sono gli stessi, a parità di dati.
2. Un backup vecchio, con o senza etichette, si importa in «Sostituisci» e in «Unisci» con tutto il resto identico.
3. 1.8.0-1.9.2 si sincronizzano ancora: `tags` e `tagged` vuoti, chiavi vecchie dell'ordinamento ancora scritte.
4. La scelta di ordinamento che l'utente ha oggi resta.
5. Nessun consumo in più in background e nessun pacchetto nuovo.

**Telefono (Redmi, `device.sh`; non provabile in automatico)**
- Aggiornamento di un'app 1.9.2 con dati veri a schema 32 (apertura, nessuna perdita).
- Scorrimento della Cronologia con la libreria di prova (`scripts/perf_library.py`, `scripts/perf_device.py`) e calendario con tanti ascolti.
- Classifica mondiale con rete vera, cache su disco dopo un riavvio.
- Nome delle categorie e riordino radio con il dito (maniglia), gesti di Indietro, tastiera e lente.
- «Riprova» di un download fallito con rete spenta e riaccesa.
- Sincronizzazione con un secondo dispositivo (tablet `e1ee5232`) dopo «Svuota cronologia».
- Testo al 200% e tema chiaro/scuro sulle schermate nuove.

Non verificato: se `v14_backup.zip` e `v28_backup.zip` contengono etichette; i numeri di riga sono quelli di oggi.

## Correzioni ai reperti
Valgono più del testo dei reperti qui sotto, dove lo contraddicono.

1. **Etichette: `part-data.md` consiglia B** (tabelle ferme) e la conversione delle playlist. Superato dall'utente. F-1667..F-1675 non si fanno come scritti; di F-1673 e F-1675 resta la prova di F-1872. Restano validi F-1665, F-1666, F-1676, F-1677, F-1679, F-1680.
2. **Testi delle Etichette:** `part-copy.md` ne lascia 5 in sospeso (F-1833, F-1834). Ora `smartFieldTag`, `syncTags`, `restoreMergeTags` si eliminano: 19 chiavi, come in F-1679. Le frasi da correggere sono due, non una: F-1679 dimentica `restoreMergeDbUnreadable`.
3. **F-1706 sbaglia:** dice che Preferiti mescola episodi e brani. La query li esclude (`isLibraryRow`). Giusto F-1693; un filtro sui Preferiti non basta, serve una query propria. Anche «la decisione 2.1 li dà per esistenti» è sbagliato: la richiesta li chiede.
4. **F-1718 sbaglia:** «la richiesta li nomina». La richiesta non parla di paesi, lingue, ascoltate di recente né registrazione. Fuori ambito.
5. **F-1723 sbaglia:** «nessuna quick tile». Esiste `PlayTileService` (manifest :344, FE-243). La conclusione «nessuna modifica» resta giusta.
6. **F-1719 contro F-1715:** uno parla di due caricamenti in sequenza, l'altro di nessuna richiesta in più. Con la copia valida è giusto F-1715; con copia assente o scaduta partono due richieste uguali (F-1868).
7. **F-1714 contro F-1715:** «Le più ascoltate» del mondo in uno, del paese nell'altro. Oggi è del paese. La richiesta non lo dice [chiedere]; consiglio: del paese, niente richieste in più.
8. **F-1692 contro F-1758:** ordini per schermata solo nel backup, oppure anche sincronizzati. Consiglio F-1758: l'ordine della Libreria si sincronizza già, toglierlo sarebbe un passo indietro.
9. **F-1713 contro F-1837:** «Nella tua regione» oppure «Vicino a te»; la richiesta scrive «Vicino a me». Una sola domanda all'utente.
10. **Idea 5 di `part-cerca.md` (sezione E) sbaglia:** `genresProvider` conta i brani salvati per genere, non gli ascolti (`library_queries.dart:312-319`). Per gli ascolti serve una query nuova.
11. **F-1859 sbaglia il nome:** la tabella degli ascolti è `plays`, non `play_history`.
12. **`part-libreria.md`, sezione B:** «i 9 di base» è in contrasto con la tabella e il totale della stessa parte, 10 di base più Artisti seguiti.
13. **F-1704** non cita D-392, che risponde già alla domanda 4.
14. **F-1766, verificato nel codice:** ogni blocco crea un `historyProvider` nuovo che parte in caricamento e `AsyncBody` toglie l'elenco. Il ritorno in cima è quindi molto probabile, ma non eseguito.
15. **F-1726, idea 3** (nuove uscite in Cerca) ripete il blocco di Home: in contrasto con l'obiettivo «un compito solo». Sconsigliata.

## Reperti

### Etichette e dati salvati

Letto al commit `4cab5b0e`, schema 31. Nessuna modifica al repo. Verifiche fatte fuori dal repo: parser delle regole copiato ed eseguito senza il campo `tag`; query della Cronologia su SQLite 3.45.1 in memoria con lo schema `test/fixtures/db/schema_v31.sql` (5.000 brani, 100.000 ascolti inventati). Nessun test del progetto è stato eseguito.

#### Raccomandazioni
1. **Domanda 7, etichette già assegnate: opzione B**, tabelle ferme e invisibili, schema 31 invariato. Si eliminano in futuro, insieme alla prima migrazione che serve davvero per altro.
2. **Domanda 6, playlist intelligenti con etichetta: trasformarle in playlist normali** con i brani di oggi, ovunque compaia l'etichetta nella regola. Togliere solo la regola allarga la playlist, fino a tutta la libreria.
3. Per sempre nella risposta di sincronizzazione: `'tags': []` e `'tagged': []`.

#### Reperti

##### Etichette
- F-1665 · sync · Togliere le chiavi `tags`/`tagged` rompe la sincronizzazione con le versioni già uscite · `lib/services/share/sync_client.dart:71,119-120`; `sync_routes.dart:79,89-90` · `_list` lancia `SyncException` se la chiave manca; stesso codice in v1.8.0, v1.9.0, v1.9.1, v1.9.2 (`git show`). `excluded`/`trims` invece tollerano l'assenza · il dispositivo non aggiornato fallisce tutta la sincronizzazione, playlist comprese · H/H/S · Inviare sempre le due liste vuote, in entrambi i rami della rotta, con un test sul contratto 1.9.x
- F-1666 · sync · Le etichette possono tornare dal dispositivo non aggiornato · `playlist_sync_texts.dart:78-88,136`; `playlist_sync_repository.dart:405`; `backup_merge_tables.dart:101-126` · il piano tiene ogni etichetta che manca qui, e la fusione la crea; nessuna cancellazione di etichette viaggia (nessun tipo in `TombstoneKind`) · righe nascoste che ricrescono e riga «N tag» nell'anteprima · M/M/S · Il nuovo non legge più `tags`/`tagged` in arrivo; togliere `TagEntry`, `TaggedTrack`, `limitTagged` e la riga `syncTags`
- F-1667 · schema · [chiedere] Eliminare le tabelle (A) o lasciarle ferme (B) · `lib/data/db/app_database.dart:15,40-41,95`; `tables/library.dart:179-196` · A richiede schema 32: v1.9.1 e v1.9.2 rifiutano un database più nuovo (D-892). Confronto completo sotto · con A si perde il ritorno a una versione precedente e il passaggio dei backup nuovi verso le vecchie · H/M/S · B
- F-1668 · playlist intelligenti · Togliendo `tag` dal parser la regola diventa testo libero, senza avviso fuori dall'editor · `lib/data/rules/rule_parser.dart:205-211` · prova eseguita: `tag:live` → testo `"tag:live"`; `-tag:live` → `-"tag:live"` · nessun blocco, ma `tag:x` svuota la playlist e `genere:rock -tag:x` comprende tutto il rock · H/H/M · Convertire prima di togliere il campo; tenere un riconoscimento di `tag:` solo per i dati vecchi
- F-1669 · playlist intelligenti · Togliere l'unica regola fa comprendere tutta la libreria · `lib/data/rules/rule_sql.dart:57` · `RuleAnd` vuota produce `'1'`; salvarla dall'editor è permesso se era già vuota (`smart_playlist_editor.dart`, `_emptyOk`) · playlist piena di brani mai scelti, scaricati anche in Offline se segnata · H/H/S · Mai salvare una regola vuota come risultato della rimozione
- F-1670 · playlist intelligenti · [chiedere] Trasformare in playlist normale o togliere solo la regola · `smart_playlist_screen.dart:61-68`; `smart_playlist_repository.dart:104-114` · la conversione esiste già (`_convert` → `playlistOps.createWith`); confronto sotto · la conversione perde l'aggiornamento automatico, la rimozione cambia il contenuto · H/M/M · Conversione per tutte, con messaggio unico che le elenca
- F-1671 · playlist intelligenti · La conversione deve portarsi dietro le preferenze legate all'id · `lib/data/playlist_ref.dart:12-16`; `playlist_delete_providers.dart:20-22` · chiavi `smart:<id>` (casuale), `s:<id>` (Offline), `smartMixOff`; una playlist normale usa `<id>` e `p:<uuid>` · la playlist perde il segno Offline e i suoi file possono essere eliminati dalla pulizia (ipotesi sull'ultimo punto) · M/M/S · Spostare casuale e segno Offline, togliere `smartMixOff`, poi eliminare la playlist intelligente nella stessa operazione
- F-1672 · playlist intelligenti · Le playlist convertite iniziano a sincronizzarsi · `playlist_sync_repository.dart` (solo `playlists`); nessun riferimento a `smartPlaylists` in `lib/data/sync` e `lib/services/share` · due dispositivi aggiornati con la stessa playlist intelligente creano due uuid, quindi due copie ciascuno · doppioni da eliminare a mano · M/M/S · Dirlo nel messaggio; se serve, uuid ricavato da nome e regola
- F-1673 · backup · La fusione di un backup vecchio riporta regole `tag:` grezze · `backup_merge_tables.dart:128-147` · `rules` è copiato com'è, senza passare dal parser; il database vecchio porta anche `user_tags` e `track_tags` · playlist vuota o troppo larga dopo «Unisci» · H/M/M · Con B: lasciare `_tags` scrivere nelle tabelle nascoste e lanciare la stessa conversione subito dopo la fusione, così i brani sono quelli giusti
- F-1674 · backup · Una seconda fusione dello stesso backup creerebbe un doppione · `backup_merge_tables.dart:129-135` · il controllo confronta nome e regola solo con `smart_playlists`; dopo la conversione la riga non c'è più · copia «(ripristinata)» a ogni fusione · M/M/S · Saltare se esiste già una playlist normale con quel nome e gli stessi brani
- F-1675 · regole · Il ripristino completo salta ogni conversione fatta una volta sola · `restore_service.dart:301-316`; `app_database.dart:90-95` · il database vecchio sostituisce quello attuale; con schema 31 nessun passo di migrazione riparte · regole `tag:` di nuovo presenti dopo l'aggiornamento · H/M/S · Controllo ripetibile a ogni avvio (poche righe da leggere), non un segno «già fatto» nelle preferenze
- F-1676 · ricerca · Le etichette entrano anche nella ricerca della Libreria · `library_providers.dart:419-438`; `smart_search.dart:12-30,67,87` · `SearchIndex` riceve i nomi per brano; `tag:x` scritto a mano passa da `hasOperators` (`library_providers.dart:454`) · con le tabelle ferme un'etichetta invisibile farebbe ancora trovare brani · H/L/S · Togliere il secondo parametro dell'indice e il campo dalla ricerca
- F-1677 · duplicati · L'unione dei doppioni scrive su `track_tags` in SQL diretto · `duplicate_repository.dart:99-110` · due `customUpdate`; con le tabelle eliminate fallirebbe tutta l'unione, che è in una transazione · doppioni non più unibili se si sceglie A e si dimentica · H/M/S · Togliere i due comandi e il passo «tags» con A e con B
- F-1678 · regole · Rinominare un'etichetta non aggiorna le regole a elenco (difetto di oggi) · `lib/data/rules/rule_rewrite.dart:9-11` · `_mapTags` gestisce `RuleContains`, non `RuleIn`; l'editor scrive proprio `RuleIn` (`smart_filter_model.dart`, `toExpr`) · playlist già vuote per questo motivo verrebbero convertite vuote · L/L/S · Non correggere; non convertire in silenzio una playlist con 0 brani: segnalarla
- F-1679 · testi · 19 chiavi ARB da togliere in 6 lingue, una frase da correggere · `lib/l10n/app_*.arb` · 16 `tag*`/`tags*`, `smartFieldTag`, `syncTags`, `restoreMergeTags`; `backupContents` cita le etichette · testi orfani o falsi · M/L/S · Elenco sotto; attenzione alle chiavi simili che restano
- F-1680 · prove · Copertura da non perdere togliendo le etichette · elenco sotto · le fixture `wire/1.9.0` e i backup `v14`/`v28` sono il contratto con il passato · un test eliminato in blocco nasconderebbe F-1665 e F-1673 · M/M/M · Eliminare solo i test della funzione; convertire quelli di sync, backup e regole in test di compatibilità

##### Cronologia e Registro
- F-1681 · cronologia · Gli indici bastano per giorno, settimana e mese · `tables/library.dart:144-145` · `plays_at(played_at)` e `plays_track(track_id, played_at, ms_played)`; una settimana letta in 3-7 ms su 100.000 ascolti (PC) · nessuno · H/L/S · Nessun indice nuovo, quindi nessun cambio di schema
- F-1682 · cronologia · Mancano le query per periodo, conteggio e ricerca · `play_history_repository.dart:47`; `history_providers.dart:11-15` · c'è solo `watchHistory(limit, beforePlayedAt)`; lo schermo non usa mai `beforePlayedAt` · senza, si può cercare solo nei blocchi già caricati · H/M/M · Aggiungere intervallo da-a e conteggi per periodo; confini calcolati in Dart con `DateTime(y,m,d)` come in `yearAgo`, per l'ora legale
- F-1683 · cronologia · Lo scorrimento rilegge tutto a ogni blocco · `history_screen.dart:42,56-59` · il limite cresce di 200 e la query riparte da zero; 20.000 righe: 200-410 ms sul PC. Ogni ascolto o modifica ai brani la rilancia · lentezza e memoria crescenti sul telefono (ipotesi: non misurato) · M/L/M · Un periodo alla volta, o pagine con cursore `(played_at, id)`
- F-1684 · cronologia · La pagina più recente non usa l'indice per data · `play_history_repository.dart:47-66` · senza statistiche SQLite parte da `tracks_missing` e ordina tutto: 23 ms contro 1,3 ms partendo da `plays`. `ANALYZE` non è mai usato in `lib/`. SQL equivalente, non quello esatto di drift · costo che cresce con la cronologia · M/L/S · Partire da `plays` con `CROSS JOIN` nelle query nuove
- F-1685 · cronologia · La ricerca deve ignorare gli accenti come altrove · `lib/core/text_utils.dart` (`searchFold`); `track_repository.dart:64-71` · `LIKE` di SQLite non unisce «perché» e «perche»; `SearchIndex` non contiene i brani in streaming non salvati, che in Cronologia compaiono (`listenKinds`) · risultati mancanti · M/L/S · Filtrare in Dart i brani ascoltati, poi leggere gli ascolti per id (`plays_track`)
- F-1686 · cronologia · La tabella degli ascolti cresce senza limite · `tables/library.dart:144-167` · nessuna pulizia in `lib/`; si elimina solo con «Svuota», con il brano o con il database. Circa 18.000 righe l'anno con 50 ascolti al giorno · nessun danno a breve; sync e fusione però caricano in memoria tutta la tabella (`playlist_sync_texts.dart:72`, `backup_merge_tables.dart:75-77`) · L/L/M · Non limitare: Statistiche e «Un anno fa» usano i dati vecchi
- F-1687 · cronologia · [chiedere] «Svuota cronologia» torna indietro con la sincronizzazione (difetto di oggi) · `play_history_repository.dart` (`clear`); `playlist_sync_texts.dart:72-77` · `clear` elimina le righe senza lasciare traccia; la sync aggiunge ogni ascolto che manca qui, fino a 20.000 (`kMaxSyncItems`) · dati personali eliminati che ricompaiono · M/M/M · Salvare la data dell'ultimo «Svuota» e ignorare gli ascolti precedenti in arrivo
- F-1688 · registro · Il Registro è già limitato · `activity_log_repository.dart:10,103-105`; `tables/system_data.dart:47`; `lib/core/app_log.dart:14` · 30 giorni, pulizia all'avvio, indice `activity_log_at`, pagine con cursore `(at, id)`; file di log con soglia di 1 MiB · nessuno · H/L/S · Nuovo aspetto senza toccare i dati; la raccolta per giorno usa `at`

##### Ordinamento, podcast, radio, ricerche
- F-1689 · preferenze · Griglia e densità non sono sincronizzate né salvate nel backup · `pref_keys.dart:225-227`; `settings_sync.dart:63` · `libraryGrid`, `libraryGridChosen` e `libraryDensity` restano sul dispositivo (D-739); viaggiano solo `librarySort` e `librarySortAscending` (`:264-265`) · nessun dato dell'utente a rischio, solo la scelta della vista · M/L/S · Usare il valore attuale come partenza per le nuove schermate
- F-1690 · preferenze · Passare a un ordine per schermata: rischio basso se le chiavi vecchie restano · `settings_sync.dart:127-136,217-224`; `library_screen.dart:303-309` · chiave assente o valore sconosciuto = ignorato dalla sync; un nome sconosciuto letto dalle preferenze torna a «recenti» · un dispositivo vecchio può ancora cambiare il valore comune · M/L/S · Chiavi nuove per schermata, valore iniziale da `librarySort`; non metterla in `kRetiredSettingKeys`, così il ritorno alla versione precedente la ritrova
- F-1691 · preferenze · L'ordine della schermata Album oggi si perde alla chiusura · `library_providers.dart:346-355` · `AlbumSortNotifier` parte sempre da `title` e non scrive nelle preferenze; `playlistSorts` invece è per id e non si sincronizza · scelta da rifare a ogni avvio · M/L/S · Salvarlo con il nuovo «Ordina per»; lasciare invariato `playlistSorts`
- F-1692 · preferenze · Ogni chiave nuova va classificata · `test/data/settings_keys_classification_test.dart`; `test/data/sync/settings_sync_test.dart`; `pref_keys.dart` · i test elencano tutte le chiavi; `sync_setting_labels.dart:31-32,53,74` e la voce `settingsKwLibrarySort` (fase 257) citano l'ordine della Libreria · test rossi o voce di ricerca verso una schermata senza ordine · M/L/S · [chiedere] Consiglio: ordini per schermata solo nel backup, non nella sync
- F-1693 · podcast · Gli episodi che piacciono non hanno una lista · `track_repository.dart:51-62`; `track_kinds.dart:33-47` · il cuore è `tracks.is_favorite` con `kind = 1`; Preferiti usa `isLibraryRow`, che ammette solo 0 e 2 · la schermata richiesta non ha una query da usare · H/M/S · Query nuova `kind = 1 AND is_favorite = 1`; nessun cambio di schema
- F-1694 · podcast · Un episodio con il cuore resta senza podcast dopo l'annullamento dell'iscrizione · `podcast_repository.dart:199-207,221-262` · `_held` conserva la riga in `tracks`, ma `podcasts` e i suoi episodi sono eliminati · un elenco che parte da `podcast_episodes` perderebbe proprio quegli episodi · H/M/S · Partire da `tracks` e unire l'episodio solo se c'è (`LEFT JOIN`); mostrare anche quelli senza file né indirizzo (`missing`)
- F-1695 · podcast · «Unisci» non ritrova il cuore degli episodi · `playlist_sync_repository.dart:302-325` (`resolver`); `backup_queries.dart:30,47,262-274` · il backup esporta anche `kind 1`, ma il risolutore contiene solo `kMusicKind` · cuori degli episodi persi nella fusione; il ripristino completo li conserva. Letto nel codice, non eseguito · M/M/M · Ritrovare gli episodi per feed e guid durante la fusione
- F-1696 · podcast e radio · Iscrizioni e radio salvate non passano dalla sincronizzazione · `sync_routes.dart:82-93` · nessuna chiave per podcast o radio; viaggiano nei backup (`backup_merge_tables.dart:150`, `user_data.dart:539`) · nessun rischio da questa richiesta; i due dispositivi mostrano elenchi diversi · L/L/M · Fuori ambito: solo dirlo all'utente
- F-1697 · podcast e radio · Spostare la scoperta in Cerca non tocca i dati salvati · `podcast_repository.dart:320-345`; `radio_repository.dart:33-40` · `watchPodcasts` filtra già `followed = 1`; `watchAll` legge solo le stazioni salvate, nell'ordine scelto · nessuno · H/L/S · Riusare le due letture nelle schermate della Libreria
- F-1698 · ricerche recenti · Esistono due elenchi, entrambi con tetto di 10 · `search_screen.dart:95-107`; `library_recent_searches.dart:15`; `library_codec.dart:20-21` · `recentSearches` (Cerca) e `recentLibrarySearches` (Libreria), non sincronizzati · usare `recentSearches` per Podcast e Radio mescolerebbe ricerche diverse · M/L/S · [chiedere] Consiglio: un elenco per sezione, lasciando `recentSearches` a Musica

#### A o B: cosa succede

| Caso | A: eliminare le tabelle, schema 32 | B: tabelle ferme, schema 31 |
|---|---|---|
| Backup vecchio, ripristino completo nel nuovo | La migrazione riparte; deve convertire le playlist **prima** di eliminare | Si apre com'è; la conversione parte all'avvio (F-1675) |
| Backup vecchio, «Unisci» nel nuovo | Le etichette non hanno più una tabella: servono calcoli sul database del backup, o si perde la playlist | `_tags` riempie le tabelle nascoste, poi conversione (F-1673) |
| Backup nuovo in v1.9.2 | Rifiutato con «aggiorna l'app», anche per «Unisci» (`inspectBackup`, `restore_service.dart:222-224`) | Accettato; si rivedono le etichette rimaste ferme |
| Sync vecchio → nuovo | Identico: il nuovo ignora `tags`/`tagged`, le etichette non tornano | Identico |
| Sync nuovo → vecchio | Identico: liste vuote, il vecchio tiene le sue. Chiave assente = sync fallita, non un arresto dell'app | Identico |
| Ritorno alla versione precedente | v1.9.1/v1.9.2: schermata «reinstalla la versione nuova o ripristina un backup». v1.9.0 non rifiuta: apre e poi fallisce con `no such table: user_tags` nella Libreria (dedotto dal codice) | Funziona, etichette comprese; le playlist convertite restano normali |
| Trasloco verso un'app vecchia | Fermato per schema più nuovo | Permesso |
| Costo | Passo 32 ripetibile, fixture v31→v32, test di schema uguale e di catena | Due classi di tabella e il codice generato restano |

La sincronizzazione non dipende dallo schema, quindi non aiuta a scegliere. Pesano il ritorno alla versione precedente e la fusione dei backup vecchi: per questo B. Le fasi 244, 245, 246, 249 dichiarano schema 31; nessuna delle 243-258 prevede una migrazione a cui unire A. Con B le righe restano nel database e nei backup: se l'utente intende «cancellate davvero», serve A, oppure B con svuotamento delle righe dopo la conversione (che toglie però le etichette anche al ritorno indietro).

#### Regole: cosa fa ogni strada

La regola è **testo** nella colonna `smart_playlists.rules`, riletto dal parser a ogni apertura. Non c'è JSON e non ci sono parentesi: i gruppi sono solo E (spazio), O (`OR`, che lega solo i due termini vicini) e NO (`-`). Le playlist intelligenti **non** arrivano dalla sincronizzazione: solo da backup o trasloco.

| Regola | Parser senza `tag` | Togliere solo la regola | Trasformare in playlist normale |
|---|---|---|---|
| `tag:live` | Vuota* | **Tutta la libreria** se si salva la regola vuota | Brani di oggi |
| `-tag:live` | Tutta la libreria* | Tutta la libreria | Brani di oggi |
| `genere:rock tag:live` | Vuota* | Tutto il rock | Brani di oggi |
| `genere:rock -tag:live` | Tutto il rock* | Tutto il rock | Brani di oggi |
| `genere:rock OR tag:live` | Solo il rock* | Solo il rock | Brani di oggi |
| `tag:live OR genere:rock anno>2000` | Rock dopo il 2000* | Rock dopo il 2000 | Brani di oggi |

\* salvo brani che hanno davvero «tag:live» in titolo, artista o album. Nessun caso blocca l'app.

Conversione: stesso ordine e limite della playlist; con ordine casuale si fissa un ordine. Va fatta **prima** di togliere `RuleField.tag` dalle query, con un piccolo riconoscimento del campo vecchio usato solo da questa conversione (avvio e dopo «Unisci»). Riusa `watchByRules` e la creazione di playlist. Il numero di playlist coinvolte si conta con il parser (`fieldsOf(...).contains(RuleField.tag)`); il conteggio sul database dell'utente non è stato fatto.

#### File da cambiare per le etichette (con B)

**Eliminare**: `lib/data/repositories/tag_repository.dart`, `lib/providers/tag_ops.dart`, `lib/providers/tag_providers.dart`, `lib/ui/screens/tags/tags_screen.dart`, `lib/ui/screens/tags/tags_sheet.dart`, `lib/data/rules/rule_rewrite.dart`.

- **Schema**: `lib/data/db/tables/library.dart` (solo commento «ferme»); `app_database.dart` e `.g.dart` invariati. Con A anche questi, e l'indice delle tabelle.
- **Repository e provider**: `duplicate_repository.dart:99-110`, `smart_search.dart`, `track_repository.dart:235`, `database_providers.dart:43-45`, `library_providers.dart:419-438`, `selection_providers.dart:118` (`tagOf`).
- **Sync**: `tables_sync.dart` (`TagEntry`, `TaggedTrack`, `limitTagged`, due limiti, `toBackupData`), `playlist_sync_texts.dart:78-89,136`, `playlist_sync_repository.dart:212-229` e log finale, `sync_routes.dart:51,79,89-90` (liste vuote), `sync_client.dart:119-120`, `hub_routes.dart:36`, commento in `collection_sync.dart:88`.
- **Backup**: `backup_db_reader.dart` e `_tags` in `backup_merge_tables.dart` **restano** (servono a F-1673); cambia il resoconto (`tagsAdded`) in `merge_report_dialog.dart:38`.
- **Playlist intelligenti**: `rule_ast.dart:32,155`, `rule_parser.dart:28`, `rule_sql.dart:148,195`, `smart_filter_model.dart:63,112` e gruppo `FilterGroup.tags`, `smart_filter_widgets.dart:36,55`; più la conversione nuova.
- **Interfaccia**: `library_shortcuts_section.dart:29-31,90-94`, `bulk_actions.dart:241-246`, `track_actions/library_actions.dart:126-131`, import in `track_actions.dart:37`, `create_flows.dart:42-49`, `sync_preview_dialog.dart:62`.
- **Testi (6 ARB e file generati)**: `tagsTitle`, `tagsCount`, `tagsEllipsis`, `tagNew`, `tagRename`, `tagColor`, `tagNoColor`, `tagNameTaken`, `tagDeleteTitle`, `tagDeleteBody`, `tagsEmpty`, `tagAddToSelection`, `tagRemoveFromSelection`, `tagAssigned`, `tagUnassigned`, `tagNoneToRemove`, `smartFieldTag`, `syncTags`, `restoreMergeTags`; correggere `backupContents`.
- **Documenti**: `README.md:80,82`, `docs/features.md` (FE-001, FE-077, FE-206, FE-207), `docs/guida/ricerca.md:7,13`, `docs/architettura/libreria-e-dati.md:17,49`, `sync-backup-jam.md:28,110,116`, `ui-e-design.md:52`; `decisioni.md`: righe nuove, e D-696 cita le etichette nel menu.
- **Android Auto, widget, Kotlin**: niente. Nessun riferimento in `android/app/src`; `PlayContextKind` non ha una voce etichetta.

**Test da eliminare**: `test/data/tag_repository_test.dart`, `test/providers/tag_providers_test.dart`, `test/ui/tags_test.dart`, `test/data/rules/rule_rewrite_test.dart`.

**Test da adattare**: regole (`rule_parser`, `rule_sql`, `rule_fields`, `rule_corpus`, `rule_online`, `rule_order_limit_characterization`), `smart_preview`, `smart_search`, `filter_counts`, `duplicate_merge`, `chunked_repository`, `performance_stats`, `track_ops`, `create_flows`, `smart_playlists`, `library_screen`, `collection_pages_more`, `desktop_pages_157`, `lists_sheets_characterization`, `menus_characterization`, `anello_text_scale`, `cc_action_sheet`; sync (`tables_sync`, `sync_transport`, `sync_two_devices`, `sync_inventory`, `wire_lan_offer`); backup (`backup_merge_tables`, `restore_service`). `migration_test` e le fixture cambiano solo con A. I tre generatori `tool/fixture_generators/gen_181_*` restano: descrivono la 1.9.0.

**Sembrano etichette ma restano**: tag dei file (`SafeTagWriter`, `tag_write_ui.dart`, `tag_backups_screen.dart`, chiavi `tagsAlsoInFile`, `tagsNoWrite*`, `tagsFileWriteFailed`, `tagsLibraryOnly`, `tagReason*`, `tagBackup*`, `recogSrcTags`); casa discografica (`RuleField.recordLabel`, che nelle regole si scrive proprio `etichetta:`, e `creditsLabel`); `radio_stations.tags`; `CleanQuery.tagged` e `ChannelDetector`; `tag:` dei download (`addto:<id>`); `QualityTag`; `track_user_marks`; `toLanguageTag`; `mobileDataEnrichHint`.

#### Fasi 243-258 che toccano gli stessi file
- `tables_sync.dart` e `playlist_sync_texts.dart`: 243, 246 (la 246 aggiunge crediti a `TextEntry`; classi diverse dalle etichette). `sync_client.dart`: 246.
- `track_repository.dart`: 247. `library_screen.dart`: 254, 256, 257, 258. `library_island.dart` e Registro: 256.
- `settings_sync.dart`: 249, 253, 256. `pref_keys.dart`: 249, 256. `sync_setting_labels.dart`: 256, 257.
- Nessuna cita tabelle delle etichette, regole, unione dei doppioni, lettura dei backup, `plays`, repository di podcast o radio. Ricerca per nome di file: i numeri di riga qui sopra andranno ricontrollati dopo la 258.

#### Non verificato
- Tempi sul telefono, piano SQL esatto generato da drift, numero di etichette e playlist coinvolte nel database dell'utente.
- Apertura reale di uno schema 32 con la 1.9.0 (dedotta dal codice) e perdita del cuore degli episodi in «Unisci» (letta, non eseguita).

#### Riepilogo area
Le etichette si tolgono senza cambiare lo schema: tabelle ferme, liste vuote nella sync, playlist con etichetta trasformate in playlist normali.
I rischi veri sono tre: chiavi mancanti nella sync (F-1665), regole che si allargano (F-1668, F-1669), backup vecchi che riportano le regole (F-1673, F-1675).
Cronologia, Registro, podcast e radio non richiedono migrazioni: servono query nuove, e per l'ordinamento basta partire dal valore attuale.

### Cerca, Podcast e Radio

Base: richiesta.md (decisioni 1-2, domande 1-5 e 8, «Da verificare»). Percorsi relativi a `lib/`. Misure di rete fatte con 3 curl il 2026-12-20; il resto è lettura del codice. «ipotesi» = non verificato.

#### A. Cerca oggi (stato reale)
- **Prima di scrivere** (`ui/screens/search/search_screen.dart:193-301`, `_EmptyQuery`): «Ricerche recenti» (max 5 di 10 salvate, `recentSearches`) + griglia «Top 20» di 12 macro-generi (`chartGenres`, `services/online/catalog/chart_genres.dart:28-41`) → apre `OnlinePlaylistScreen` (classifica). Testata: titolo, «i» legale, `ActivityButton`. Nessun podcast, nessuna radio, nessun blocco per stato di rete.
- **Mentre si scrive** (`_TypingResults`, :190-225): brani della libreria a ogni tasto (250 ms) + riga «Cerca online: …»; la rete parte solo con Invio o tocco (D-866, D-881). **Risultati** (`OnlineResults`, `ui/screens/youtube/online_results.dart`): migliori/altri, righe Artisti/Album/Playlist (`playlistsRow = kEnableYoutube`, `smart_search.dart:50`). Non cambiano (decisione 1.2).
- **Senza rete**: `online_results.dart:395` mostra `OnlineErrorView` + «Riprova» e «Nella tua libreria»; cache di ricerca 10 min/30 voci (`smart_search.dart:22-24`). La schermata vuota NON ha stato offline: la griglia Top 20 si mostra comunque e l'errore compare solo dopo il tocco (classifica: copia scaduta con data, `online_collection_providers.dart:~190`).
- **Build senza YouTube (`kEnableYoutube` false)**: Cerca non esiste come scheda: `ui/shell/bottom_bar.dart:37,75` (`showSearch`) e `ui/shell/desktop_sidebar.dart:80` la nascondono (D-358: «la ricerca si fa con la lente in Libreria»). `SearchScreen` resta però montata nell'`IndexedStack` (`app_shell.dart:306`) e raggiungibile senza scheda evidenziata da `openSearchWith`/`ShellNav.showSearch` non protetti (link condiviso `app_shell.dart:448-471`, Shazam `shazam_share.dart:36`, `merge_report_dialog.dart:72`, Ctrl+Shift/«incolla link» `app_shell.dart:129-146`) — ipotesi sull'aspetto, ma il percorso del codice c'è.
- **Dove entrano stato, cronologia e precompilazione**: `searchControllerProvider` (testo unico, svuotato all'uscita dalla scheda `app_shell.dart:198`), `searchFocusProvider`, `searchPrefillProvider` (`providers/ui_providers.dart:41`; scrittori: `shazam_share.dart:15`, `radio_actions.dart:65`, `online_playlist_screen.dart:112`, `library_screen.dart:105`, `app_shell.dart:140`), `recentSearches` in `AppSettings` (`app_settings.dart:70,192`, sincronizzata, 10 voci, scritta da `_remember` :94). Tutti presuppongono UN campo = musica.

#### B. Podcast oggi (`ui/screens/podcast/`)
Un'unica schermata `PodcastsScreen` (aperta da Libreria `library_shortcuts_section.dart:70`):
- «I tuoi podcast» riga orizzontale + avviso `podcastsNotice` (`podcasts_screen.dart:~275-300`); stato vuoto con «Aggiungi» (:306).
- «Scopri»: chip generi Apple (`podcastGenresProvider`, :121,142) + **classifica Italia, 25 voci** (`podcastChartProvider`, :122) con «Iscriviti/Iscritto».
- Lente di ricerca (`podcast-lens` :236): Apple (**paese fisso `'it'`**, `podcast_discover_providers.dart:~150`) + YouTube Music solo se `kEnableYoutube`, uniti da `mergeListings`.
- «Aggiorna tutto» (`refresh-all` :252, `_refreshAll` :54), «+» (`add-podcast` :258 → `PodcastSubscribeSheet`: indirizzo del feed o ricerca).
- Manutenzione all'apertura (`podcastMaintenanceProvider`, :216): file orfani, episodi ascoltati oltre il limite (`providers/podcast_providers.dart:352`).
- Pagina show (`podcast_detail_screen.dart`): episodi con filtri/ordine, scarica, segna ascoltato, elimina auto, aggiorna, «Non seguire/Annulla iscrizione»; anteprima senza iscrizione (`podcast_preview_screen.dart:70`, ascolto in streaming + «Segui»).
- **Non esistono**: elenco «episodi che mi piacciono» (il cuore sull'episodio, `episode_actions.dart:115`, mette il brano nei Preferiti generali), OPML (nessun riscontro nel codice), «nuovi episodi» come elenco (solo il numero «da ascoltare» sulla tessera, `podcasts_screen.dart:~345`; Home li mostra solo via ruota «Riprendi», `home/resume_rows.dart:167`). Scarichi: dentro la pagina show; Android Auto elenca gli episodi scaricati (`services/audio/media_browse_tree.dart:271`).
- Altre fonti podcast nel codice: solo Apple (`services/podcast/apple_podcasts.dart`) e YouTube Music (`services/online/catalog/ytm_podcasts.dart`, show + `ytm_podcast_sync.dart`). Podcast Index / fyyd: **nessuna traccia** (grep su lib/).

#### C. Radio oggi (`ui/screens/radio/`)
`RadioScreen` (aperta da Libreria `library_shortcuts_section.dart:77` e da Home `home_blocks.dart:135`): ricerca per nome (≥2 caratteri, 400 ms), chip «solo il mio paese» (:137), «Le mie radio» riordinabili (`MineSection`, `radio_sections.dart:~110`), «Generi» 24 tag fissi (`radio_labels.dart:7-11`), «Vicino a te», «Le più ascoltate» del paese; «+ indirizzo» (`add_station_dialog.dart`, anche .pls/.m3u); foglio stazione: salva/rinomina/sito (`radio_station_sheet.dart:114-130`). Aggiornamento giornaliero delle salvate all'apertura (`radio_screen.dart:40`).
- **«Vicino a te» NON usa la posizione**: nessun permesso (nessun plugin di geolocalizzazione in pubspec; i permessi di posizione in `AndroidManifest.xml:27-31` sono solo per il BLE della Jam). È una scelta a mano di paese+regione (`radio_region_sheet.dart`, `settings.radioRegion`); le stazioni sono quelle del paese (una chiamata, `limit=3000`, cache su file 7 giorni, `radio_catalog.dart:39,~90`) filtrate in locale sul testo libero `state` (`near_you.dart:6-17`).
- **Chiamate Radio Browser** (`services/radio/radio_browser_client.dart`): `stations/search` con `order=clickcount&reverse=true&limit` e `name|countrycode|tag` (default 50; **nessun `offset`: niente paginazione**), `countries`, `states/<paese>`, `stations/byuuid`, `url/<id>` (click); `hidebroken=true`; ≥1 s tra due chiamate, mirror casuali con ripiego `de1`. «Più ascoltate» = lista del paese ordinata per click; «per genere» = `tag=<tag>` max 50 (:`byGenre`, cache 10 min/30 voci). **Non usati**: lingue (`/languages`), tag elenco (`/tags`), «più ascoltate nel mondo» (basta `search` senza `countrycode`, 1 chiamata).
- Paesi: solo nel foglio regione (`radio_region_sheet.dart:108`), non come elenco navigabile. Lingue: assenti. **Registrazione**: assente (nessun riscontro in `ui/screens/radio` né `radio_ops`). «Ascoltate di recente»: assente nella schermata (solo ruota Home).
- Primo accesso: `RadioRegionSheet` si apre da sola in `initState` (`radio_screen.dart:41-44`) → un foglio modale davanti a tutto.

#### D. Classifiche podcast nel mondo: costo
`apple_podcasts.dart:75-80`: `chart({country='it', genreId, limit=25})`, URL `https://itunes.apple.com/<cc>/rss/toppodcasts/limit=<n>[/genre=<id>]/json`; cache SOLO in memoria 4 h per (paese, genere, limite) (:34, perde tutto al riavvio); limitatore 1 richiesta/s (`podcast_service.dart:49-51`); ogni errore → `PodcastException`. Nessun paese/classifica mondiale; la UI chiama sempre `chart(genreId:)` col paese 'it'.
Misurato oggi: `/it/…/limit=25/json` = **54 KB, 0,64 s**; `/us/…/limit=200/json` = **408 KB, 0,9 s**; l'endpoint nuovo `rss.marketingtools.apple.com/api/v2/it/podcasts/top/25/podcasts.json` (stesso host già usato da `apple_rss_client.dart:19`) = **12,8 KB, 0,9 s** (non ha il genere nel nome file: da provare con i generi — ipotesi).
Costo «tutto il mondo»: 20 paesi (lista già in `ui/screens/settings/chart_country_tile.dart:10-13`) × 25 voci = 20 richieste ≈ 1,1 MB col feed vecchio (≈ 260 KB col nuovo), ≥ 33 s in sequenza per il limite di 1 s; con 175 vetrine (ipotesi) ≈ 9,5 MB e 5+ minuti; genere × paese (≈19×20) = 380 richieste: non praticabile. **Opzioni con fonti esistenti**: (a) scelta del paese (1 richiesta per tocco, riuso del selettore `chartCountry`); (b) «Mondo» = mix dei 10 paesi principali, 10 richieste caricate a pagina aperta con skeleton progressivo e cache su disco 4 h, dedup per `appleId`, ordinato per posizione media; (c) entrambe: selettore + riga «Nel mondo» in testa. Consiglio: (c), cache su disco, richieste solo con Cerca>Podcast aperto (D-1108).

#### E. Idee sopra le Top 20 (Cerca > Musica) con SOLI dati già nel codice
1. **«Top 20 mondiale»**: una nuova `ChartGenre('world', 0, [])` — Deezer `GET /chart/0/tracks?limit=20` (`deezer_client.dart:153`, stessa pipeline e cache di oggi, `_readChart` :~190). Costo: 1 richiesta + abbinamenti alla riapertura. Build: **full** (riprodurre richiede YouTube); in lite la scheda non c'è. (`id 0` = classifica generale Deezer: ipotesi, da provare.)
2. **«Top 100 del tuo paese» con scelta del paese**: `AppleRssClient.mostPlayed(country)` (`apple_rss_client.dart:23`, 100 brani, paesi in `chart_country_tile.dart:10`). Costo: 1 richiesta per paese scelto (già usata come ripiego). Build: full.
3. **«Nuove uscite dei tuoi artisti»**: `recentReleasesProvider` (`providers/releases_providers.dart:42`, dati già nel database, riempiti dal controllo uscite). Costo: **0 richieste**. Build: full (`followed` è dietro `kEnableYoutube`, `library_shortcuts_section.dart:~100`). **Doppione con il blocco «Nuove uscite» di Home** (FE-159) — se si mette in Cerca va tolto o ridotto in Home [chiedere].
4. **«Ricerche recenti» come chip a una riga** (oggi 5 righe alte, `search_screen.dart:~225-255`) + «Dai tuoi ascolti»: artisti più ascoltati da `topArtists` (Home `TopArtistsCard`, FE-160) che aprono la pagina artista. Costo: 0 richieste (dati locali). Build: ricerche = full; artisti locali = tutte.
5. **«Per genere del tuo ascolto»**: ordinare/evidenziare i 12 generi con quelli che l'utente ascolta di più (conteggi per genere già in `genresProvider`, usato da `library_shortcuts_section.dart:~45`). 0 richieste, tutte le build.

#### F. Flussi: tocchi oggi → dopo
| Flusso | Oggi | Dopo (proposta) | Note |
|---|---|---|---|
| Seguire un podcast nuovo (da classifica) | Libreria 1 → Podcast 2 → (scorri/chip genere) → «Iscriviti» 3 | Cerca 1 → Podcast 2 → «Segui» 3 (solo build full; in lite: Libreria→… vedi F-1701) | la tessera apre l'anteprima (+1 se si vuole ascoltare prima) |
| Ascoltare un episodio di un podcast seguito | Libreria 1 → Podcast 2 → show 3 → episodio 4 (Home: 1 se in «Riprendi») | uguale (4) | non migliora da solo: serve «Nuovi episodi» (F-1706) |
| Riprodurre una radio salvata | Libreria 1 → Radio 2 → riga 3; da Home: tessera Radio 1 → riga 2; Android Auto: cartella Radio | Home: 2 (alla pagina «salvate»); Libreria: 3 | stessa schermata ridotta |
| Trovare una radio di un genere | Libreria 1 → Radio 2 → genere 3 → stazione 4 (+1 per chiudere il foglio regione la prima volta) | Cerca 1 → Radio 2 → genere 3 → stazione 4 | genere = pagina con tutte (decisione 1.3) |
| Aprire la radio da Home | tessera «Radio» → `RadioScreen` completa (1) | vedi domanda 8: Cerca>Radio o salvate | F-1712 |
Vicoli ciechi/stati mancanti: ricerca podcast vuota senza «nessun risultato» tra sorgenti diverse (c'è `podcastSearchNone`, :190-205 ok); classifica podcast in errore = solo «Riprova» (nessuna copia vecchia, `retry: _noRetry`); Radio senza rete e senza copia = `radioLoadFailed`; Radio e Podcast non hanno la dicitura «sei offline» a parte l'elenco radio vecchio (`radioOfflineList`); classifica podcast **non ha cache su disco** → offline = vuoto.

#### G. Sovrapposizioni e doppioni (FE-NN di docs/features.md)
- Radio: Home ShortcutsRow (FE-159) + Libreria scorciatoie (FE-038) + ruota «Riprendi» (FE-158) + Android Auto (FE-244) → 4 ingressi.
- Podcast: Libreria (FE-148) + Riprendi (FE-158) + Android Auto «scaricati» (FE-244) + job in background (FE-277); Impostazioni «Online» ha l'interruttore (FE-278).
- Classifiche: Cerca Top 20 musica (FE-087/089) + Impostazioni «Paese delle classifiche» (FE-100, che non vale per i podcast) + classifica podcast Italia (FE-148).
- Ricerca: Cerca online (FE-087) / ricerca libreria (FE-009, FE-276) / lente podcast (FE-151) / ricerca radio (FE-141) = quattro campi con quattro comportamenti.
- «Cerca questo brano» dalla radio (FE-147) e link condivisi/Shazam (FE-090) scrivono in `searchPrefillProvider`: dopo la divisione devono forzare «Musica».

#### Sovrapposizioni con le fasi 243-258
- **244** (link condivisi): `shared_text.dart`, `shared_collection_import.dart` → toccano l'ingresso link→Cerca; 259+ deve rileggerli.
- **249** (barre) e **256** (Impostazioni scheda 4): `app_shell.dart:155-164,:286,:308`, `desktop_sidebar.dart:105-112`, `bottom_bar.dart` → la riga «Cerca nascosta senza YouTube» cambia nello stesso punto; toccare dopo la 256.
- **254** (caselle di testo): `cc_search_field.dart:144` → i tre campi di Cerca nascono già col nuovo stile.
- **255** (statistiche): `YtmCatalog.searchArtists` per immagini artista → idea 4 può riusare lo stesso accesso.
- **257** (ricerca Impostazioni): voci «ordinamento»/Radio/Podcast del registro devono puntare alla nuova posizione (richiesta «Da verificare», ultimo punto).

#### Reperti
- F-1700 · Cerca · Senza YouTube Cerca sparisce da dock e barra laterale, ma Podcast e Radio non dipendono da YouTube · `ui/shell/bottom_bar.dart:37,75`, `ui/shell/desktop_sidebar.dart:80`, `app_shell.dart:306` · Apple e Radio Browser sono HTTP puri; in lite l'utente ha solo la lente Libreria (D-358) → nessuna scoperta · scoperta podcast/radio impossibile in lite · H/M/M · mostrare la scheda Cerca sempre, con la sezione Musica nascosta (solo Podcast e Radio) quando `kEnableYoutube` è falso; supera D-358 [chiedere]
- F-1701 · Cerca · In lite la scheda Cerca ha una sola chiave nascosta (`showSearch`) e nessun fallback per sezioni · `bottom_bar.dart:75` (filtra per indice) · il cambio di D-358 tocca dock telefono, barra laterale, Ctrl+F (`ctrlFTargetsLibrary(youtube:)`, `app_shell.dart:72-74`) e test goldens · rischio di regressioni nelle scorciatoie · M/M/M · una sola condizione `searchAvailable` condivisa da dock, barra e Ctrl+F
- F-1702 · Cerca · Raggiungibile senza scheda in lite: link condiviso, Shazam, «incolla link» chiamano `showSearch` senza controllare `kEnableYoutube` · `app_shell.dart:129-146,448-471`, `shazam_share.dart:14-18` · `SearchScreen` è sempre nell'`IndexedStack` (`app_shell.dart:306`); nessuna scheda selezionata nel dock (ipotesi sull'aspetto) · schermata orfana in lite · M/M/S · con la scheda sempre presente il problema sparisce; altrimenti proteggere i tre ingressi
- F-1703 · Cerca · Stato unico per tre sezioni: un controller, un focus, un prefill, 10 ricerche recenti sincronizzate · `providers/ui_providers.dart:7-41`, `search_screen.dart:40-70`, `app_settings.dart:192` · il testo digitato in Musica comparirebbe in Podcast; il prefill (Shazam/link) deve scegliere la sezione · ricerche recenti miste, prefill nella sezione sbagliata · H/M/M · un controller per sezione, `searchPrefillProvider` con la sezione, `recentSearches` solo per Musica; Podcast e Radio senza cronologia (o chiavi separate) [chiedere]
- F-1704 · Cerca · «Ripristino» alla scheda: uscendo da Cerca il testo si svuota (`app_shell.dart:198`) ma non la sezione scelta · domanda aperta 4 · senza regola l'utente ritrova l'ultima sezione con campo vuoto · L/L/S · aprire sempre su Musica (coerente con la pulizia dell'uscita) oppure ricordare la sezione in memoria ma non su disco [chiedere]
- F-1705 · Cerca · Ricerca e risultati musica NON cambiano ma la testata ospita già «i» legale e ActivityButton · `search_screen.dart:151-162` · con i tre pulsanti sotto la testata, il titolo «Cerca» + 3 pulsanti + campo occupano ~4 righe sui telefoni piccoli e con testo al 200 % · rischio di toglierne spazio ai risultati · M/L/S · pulsanti nella stessa riga del campo o sotto il titolo con scorrimento; mockup con testo grande
- F-1706 · Podcast · Nessun elenco «nuovi episodi» né «episodi che mi piacciono»; la decisione 2.1 li dà per esistenti · `podcasts_screen.dart:~345` (solo numero «da ascoltare»), `episode_actions.dart:115` (cuore = Preferiti generali) · non c'è un punto d'accesso né dati separati: Preferiti mescola episodi e brani (`PodcastRepository` filtra `isFavorite`, `podcast_repository.dart:201`) · funzione nuova non prevista · H/M/M · definire «Episodi che mi piacciono» come filtro sui Preferiti con `podcast_id` ≠ null, schermata nuova in Libreria>Podcast; decidere se serve anche «Nuovi episodi» [chiedere]
- F-1707 · Podcast · Classifica e ricerca Apple fissate su Italia ('it'), ignorano `chartCountry` · `podcast_discover_providers.dart:~125,~150`, `apple_podcasts.dart:75` · `chart()` ha `country='it'` e il provider non lo passa; ricerca `country: 'it'` · utenti non italiani vedono sempre l'Italia · M/H/S · passare il paese scelto/dispositivo (riusa il selettore FE-100)
- F-1708 · Podcast · Classifica «tutto il mondo» non esiste e costa: 20 paesi = 20 richieste ≈ 1,1 MB (feed vecchio) o ≈ 260 KB (marketingtools), ≥ 33 s · vedi sez. D; `podcast_service.dart:49-51` limite 1/s · senza cache su disco ogni riapertura rifà tutto (cache solo in memoria 4 h, `apple_podcasts.dart:34`) · lento e pesante con dati mobili · H/M/M · selettore paese + riga «Nel mondo» da 10 paesi, cache su disco, richiesta solo a sezione aperta; `[chiedere]` (domanda 3)
- F-1709 · Podcast · Categorie in inglese e solo di primo livello · `apple_podcasts.dart:62-72` (`genres`, nomi come li dà Apple), `podcast_texts.dart` (`podcastGenreName`) · la griglia «categorie» della decisione 1.4 userebbe i ~19 generi Apple: i nomi sono tradotti localmente solo in parte (ipotesi: `podcastGenreName` copre i principali) · categorie senza traduzione nelle 6 lingue · M/M/S · tabella di traduzione per tutti gli id
- F-1710 · Podcast · Manutenzione e «Aggiorna tutto» sono legati alla schermata Podcast di Libreria · `podcasts_screen.dart:54,216,252` (`podcastMaintenanceProvider`, `refresh-all`) · se la schermata si divide, la pulizia (orfani, ascoltati) deve restare nella parte «iscritti» · pulizia saltata se la si sposta · M/M/S · tenere `podcastMaintenanceProvider` nella schermata iscritti; la Cerca non lo osserva
- F-1711 · Podcast · Nessun OPML, nessuna altra fonte (Podcast Index, fyyd) · grep su `lib/` = 0 riscontri; `ytm_podcast_sync.dart` solo YouTube Music · «Importa/esporta OPML» non ha casa e non c'è nel codice · funzione assente, non spostabile · L/L/M · fuori ambito; se serve, nuova fase con mockup (nessun pacchetto nuovo, il feed RSS già si legge)
- F-1712 · Home · «Radio» di Home apre la schermata completa di scoperta; con la divisione serve una destinazione sola · `home/home_blocks.dart:135`, `library_shortcuts_section.dart:77` · le due tessere puntano alla stessa `RadioScreen`; meta «Radio dal vivo» se 0 salvate (`homeRadioLive`) · dopo la divisione la tessera vuota (0 salvate) non ha nulla da mostrare in Libreria · M/M/S · Home→radio salvate se ≥1, altrimenti Cerca>Radio; Libreria→salvate sempre con stato vuoto che invia a Cerca [chiedere] (domanda 8)
- F-1713 · Radio · «Vicino a te» è una scelta a mano (paese+regione), non posizione: nessun permesso richiesto · `radio_region_sheet.dart:14`, `near_you.dart:6-17`, `radio_catalog.dart:~90` · la regione si legge dal testo libero `state` delle stazioni; non c'è GPS e il pulsante dice «Vicino a te» · il nome promette più di quel che fa; chi viaggia vede la regione vecchia · M/M/S · tenere il comportamento ma rinominare in «Nella tua regione»? [chiedere]; nessun permesso nuovo (vincolo)
- F-1714 · Radio · Nessuna paginazione né «più ascoltate nel mondo»: `byGenre` e ricerca max 50 stazioni, senza `offset` · `radio_browser_client.dart` (`search`, limit=50), `radio_catalog.dart` (`byGenre`) · la pagina «tutte le radio del genere» (decisione 1.3) ne mostrerebbe 50 · pagina incompleta, in silenzio · H/H/S · aggiungere `offset` e «Carica altre», oppure limit 200; «Le più ascoltate» = `search` senza paese (1 richiesta)
- F-1715 · Radio · Lista di tutto il paese: una chiamata da fino a 3000 stazioni, usata sia per «Vicino a te» sia per «Le più ascoltate» · `radio_catalog.dart:~60-90`, `radio_browser_client.dart` (`byCountry limit=3000`) · due righe in Cerca (vicino, più ascoltate) condividono la stessa cache su file 7 giorni: nessuna richiesta in più · ok per il consumo; peso su disco ignoto (ipotesi: ~1 MB) · L/L/S · riusare tale e quale
- F-1716 · Radio · Primo accesso: il foglio regione si apre da solo davanti a tutto · `radio_screen.dart:41-44` · in Libreria (solo salvate) non ha senso; in Cerca>Radio coprirebbe i generi · foglio modale inatteso · M/M/S · aprirlo solo toccando «Vicino a me»; senza regione, la riga «Vicino a me» mostra «Scegli la regione»
- F-1717 · Radio · Funzioni senza casa nel nuovo schema: «Aggiungi per indirizzo» (`radio_screen.dart:104`), «Ricerca per nome», interruttore «solo il mio paese» (:137), riordino delle salvate (`radio_sections.dart:~110`), aggiornamento giornaliero (:40) · sono in una sola schermata · «Aggiungi indirizzo» resta in Libreria (cosa si salva); ricerca e filtro paese in Cerca; riordino in Libreria · L/L/S · assegnare esplicitamente nel mockup
- F-1718 · Radio · Mancano paesi, lingue, ascoltate di recente e registrazione (la richiesta li nomina) · codice: nessun `languages`/`tags`/recenti/registrazione (grep `ui/screens/radio`, `radio_ops.dart`); `countries()` esiste ma solo nel foglio regione · le liste non esistono: sono funzioni nuove · scope più grande del previsto · M/L/M · decidere se «paesi» (1 richiesta, già c'è) e «lingue» (1 richiesta, nuova) entrano nella prima versione; registrazione: non c'è nulla da spostare
- F-1719 · Radio · Radio Browser: minimo 1 s tra due richieste, mirror casuali; «Vicino» e «Più ascoltate» partono insieme a Cerca>Radio · `radio_browser_client.dart` (`minGap`, `_get`), `radio_providers.dart:~50` · le due righe orizzontali caricano in sequenza; offline compare l'elenco vecchio con data (`radioOfflineList`) · aspetto lento al primo uso (≥ 2 s per due righe) · L/M/S · mostrare lo scheletro per riga, non per pagina
- F-1720 · Flussi · Stati vuoti/offline di Cerca non coprono Podcast e Radio · `search_screen.dart` (nessun ramo `offline`), `radio_sections.dart` (`radioLoadFailed`), `podcasts_screen.dart:150` (solo «Riprova») · senza rete: Musica mostra la griglia Top 20 e fallisce al tocco; Podcast vuoto; Radio vecchia lista · tre comportamenti diversi · M/M/M · una riga unica «Sei offline» in cima alla sezione con lo stesso componente
- F-1721 · Flussi · Seguire un podcast: 3 tocchi da classifica; l'«Iscriviti» sulla riga porta a «Iscritto» senza aprire nulla · `podcasts_screen.dart:~420-470` (`PodcastListingRow`), `_subscribe` :62 · la riga apre l'anteprima col tocco, «Iscriviti» è un tasto a parte (OutlinedButton 48 dp) · ok; con la griglia di copertine non c'è spazio per il tasto → serve un gesto o l'anteprima · M/M/M · in griglia: tocco = anteprima (con «Segui» in alto), niente tasto su ogni cella
- F-1722 · Flussi · Riprodurre un episodio di un podcast seguito resta a 4 tocchi (Libreria→Podcast→show→episodio) · `library_shortcuts_section.dart:70`, `podcast_detail_screen.dart` · non migliora con la divisione · nessun accesso rapido ai nuovi episodi (solo «Riprendi» in Home) · M/M/M · tessere «Nuovi episodi» in cima alla schermata iscritti (F-1706)
- F-1723 · Home · Android Auto, widget, scorciatoie: nessun legame con le schermate di scoperta · `services/audio/media_browse_tree.dart:234-272` (cartelle Radio salvate, Podcast scaricati), `AndroidManifest.xml:333-341` (solo widget «ora in riproduzione»); nessuna quick tile; link profondi solo `itzemany.github.io` (`:100-104`) · spostare la scoperta non rompe nulla qui · nessun danno; verificare che Radio salvate resti una cartella anche con 0 salvate (oggi nascosta) · L/L/S · nessuna modifica
- F-1724 · Cerca · Cronologia: le righe recenti (5 righe da ~48 dp) spingono la griglia Top 20 sotto la piega · `search_screen.dart:~225-255` (commento F-733) · con tre sezioni la parte «sopra le Top 20» (idee) cade ancora più in basso · griglia Top 20 non visibile senza scorrere · M/M/S · recenti come una riga di chip (idea 4)
- F-1725 · Cerca · Ricerca Musica: scheda e sezioni condividono `PageFrame` e `RiseIn`; i risultati («Nella tua libreria», `_TypingResults`) restano solo per Musica · `search_screen.dart:190-225` · in Podcast/Radio la ricerca libreria non ha senso (decisione 1.2 invariata) · ok se la barra di ogni sezione ha il suo hint (`ytHint`, `podcastSearchHint`, `radioSearchHint`) · L/L/S · tre testi di aiuto in 6 lingue
- F-1726 · Cerca · Idee per Musica: top mondiale, top paese, nuove uscite, chip recenti/ascolti, generi ordinati · sez. E · tutte senza endpoint nuovi; nuove uscite doppia Home · scegliere 2-3 [chiedere] (domanda 5) · M/L/S · consiglio: idea 1 + idea 4 + idea 2
- F-1727 · Doc · D-358 («senza YouTube: scheda Cerca sparisce») e D-1097 contrastano con questa richiesta; FE-087/088/141/148 cambiano posizione · `docs/decisioni.md:384`, `docs/features.md:119-121,196,203` · vanno sostituite in `decisioni.md` e riscritte in `features.md` a fine lavoro · documenti incoerenti · L/M/S · aggiornare nella fase di chiusura

#### Riepilogo area
1. Cerca in lite oggi non esiste (D-358) ma Podcast/Radio non hanno bisogno di YouTube: la scheda va resa sempre presente (Musica nascosta in lite); stato unico di campo/cronologia/prefill va diviso per sezione (F-1700..F-1704).
2. Podcast: serve un paese vero (oggi fisso 'it'), cache su disco e una riga «Nel mondo» di ~10 paesi (≈ 1 MB, ≥ 10 s); «episodi che mi piacciono» e «nuovi episodi» non esistono e vanno definiti (F-1706..F-1711).
3. Radio: «Vicino a te» è una scelta di regione a mano senza permessi; la pagina «tutte le radio del genere» è limitata a 50 senza paginazione (F-1713..F-1719); i tocchi non peggiorano, i quattro ingressi alla radio vanno ridotti (F-1712).

### Libreria, ordinamento e Cronologia

Prove: `file:riga` sono lette nel codice del commit 4cab5b0e. «ipotesi» = non provato con un'esecuzione.
Sigle: impatto/rischio/costo = H|M|L / H|M|L / S|M|L.

#### Reperti

##### A. Cosa esiste solo nella pagina principale e dove va
- F-1740 · inventario · La pagina principale tiene 15 cose che nessun'altra schermata ha (tabella A sotto) · `library_screen.dart`, `library_island.dart`, `library_toolbar.dart` · 1.150 righe (isola 487 + toolbar 161 + schermata 424 + elenco/griglia 230) fanno solo da guscio per tre elenchi · con «pagina = griglia di pulsanti» l'isola, le schede, il ritiro allo scorrimento (`_onScroll` :139, `LibraryIslandRows`) e il conteggio «N elementi» spariscono; l'elenco/griglia passano nelle 3 nuove schermate · H/M/M · un componente unico «schermata a elenco» (testata con conteggio, ordina, lista/griglia, densità, lente, A–Z) usato da Playlist, Album, Artisti (e riusabile da Preferiti/Generi/Seguiti).
- F-1741 · stati di primo avvio · Permesso negato, «nessuna cartella» (Aggiungi cartella / usa predefinita), errore con «Riprova» e caricamento stanno SOLO in `_body` (`library_screen.dart:204-237`), e lo stato della scansione (`ScanStatus`) sta solo nell'isola (`library_island.dart:210`) e in Tutti i brani (`all_tracks_screen.dart:221`) · una griglia di pulsanti con «0 brani» non dice perché è vuota: al primo avvio l'utente vede nove tessere vuote senza spiegazione e senza la barra di scansione · H/H/S · la pagina-griglia mantiene i 3 stati pagina (permesso, nessuna cartella, errore) sopra o al posto della griglia e tiene `ScanStatus`; test `library_screen_test` righe «permission»/«no folders» da portare.
- F-1742 · Cestino senza ingresso · `AppTrashTile` (`app_trash_tile.dart:13`) non è montato in nessuna schermata: `grep` in `lib/` trova solo la definizione; lo usa un solo test (`better_version_sheet_test.dart:222`); `docs/features.md:30` (FE-019) lo dà per funzione viva · i file sostituiti da «Versione migliore» finiscono in un cestino che l'utente non può aprire per ripristinare (la pulizia automatica invece gira, `better_version_providers.dart:50`) · H/M/S · [chiedere] metterlo nella pagina Libreria delle Impostazioni (la scheda «Libreria» di 256.3) o come pulsante «Cestino» nella griglia; non perderlo nel refactor. (Origine probabile: tolto con #292, ipotesi.)
- F-1743 · menu ⋮ · Le 5 voci (Cartelle, Aggiorna, Dispositivi, Esporta playlist, Controllo libreria; `library_island.dart:363-413`) hanno tutte un gemello altrove: cartelle/scansione `settings_pages/library_page.dart:37-55`, dispositivi `network_page.dart:35`, esporta `backup_section.dart:53`, controllo `memory_screen.dart:457` e `cleanup_tiles.dart:25` · nulla si perde togliendo il ⋮, ma da Libreria si scende di 1 tocco in più (da 2 a 3-4 passando dalle Impostazioni) · L/L/S · [chiedere] togliere il ⋮ (consigliato; la scansione resta nella barra di stato) o tenere un solo ⋮ nella testata della griglia con le 5 voci.
- F-1744 · «+» Nuova playlist · Sul telefono sta solo nell'isola (`library_island.dart:308`); sul computer anche nella barra laterale (`desktop_sidebar.dart:96`); apre il foglio con playlist, **intelligente** e **importa CSV** (`create_flows.dart:18-33`); il foglio «Aggiungi a playlist» permette anche di crearne una · se sparisce dalla griglia la creazione sul telefono passa da 3 a 4 tocchi (flow_04) · M/L/S · [chiedere] (domanda 9) «+» nella testata della griglia (3 tocchi, consigliato) E nello stato vuoto + testata della schermata Playlist; barra laterale invariata.
- F-1745 · lente e Ctrl+F · La lente apre il campo nella testata (`library_screen.dart:77-86`); Ctrl+F: nella versione senza YouTube (`kEnableYoutube` falso) apre SEMPRE la lente della Libreria (`app_shell.dart:70-73`, `:105-125`), con YouTube solo se si è già nella scheda Libreria · se la lente sparisce, nella versione senza YouTube Ctrl+F non ha più dove andare · H/M/S · [chiedere] (domanda 2): la lente resta nella testata della griglia e cerca in tutto il salvato (consigliato); Ctrl+F da una schermata figlia fa già `popUntil` alla radice (`app_shell.dart:108-110`).
- F-1746 · cosa trova la ricerca di oggi · Brani (con operatori `artista:x anno:1990..`, `library_search.dart:96`), crediti, artisti, album, playlist normali (`library_providers.dart:469-481`, 5 brani + 3 per sezione, «Mostra tutti» → `SearchSectionScreen`); NON trova playlist intelligenti (`playlistsProvider` solo normali), né podcast, radio salvate, generi, cartelle; la scheda scelta nell'isola (`library_results.dart:75-86`) nasconde i brani · senza schede `only`/`kind` di `LibraryResults` diventa codice morto · M/M/M · dopo: brani, album, artisti, playlist (anche intelligenti), podcast iscritti, radio salvate, generi (nome); `searchLibrary` prende due liste in più (`List<PodcastSummary>`, radio); i risultati rispettano «solo ciò che è salvato». Nota dati: l'indice di ricerca legge le etichette (`_indexTagsProvider`, `library_providers.dart:431-436`) → da pulire nel lavoro «Etichette».
- F-1747 · elenco vuoto senza messaggio · Nella pagina principale non c'è un ramo «0 voci»: con la scheda Playlist e nessuna playlist `_body` mostra la lista vuota (`library_screen.dart:238-271`, nessun `entries.isEmpty`); lo stato vuoto di playlist esiste solo nella copia Home (`playlists_screen.dart:119`, `noPlaylists`) · schermata bianca · M/H/S · ogni schermata a elenco ha vuoto (icona + frase + azione: «Crea playlist», «Aggiungi cartella»), caricamento a scheletro ed errore con «Riprova».
- F-1748 · filtro «Tutti / Sul dispositivo / In streaming» · `LibraryFilterBar` compare solo sulle schede Album e Artisti (`library_screen.dart:246-250`) e in Tutti i brani (`all_tracks_screen.dart:322`); il provider `libraryFilterProvider` è globale · va portato nelle schermate Album e Artisti, altrimenti si perde l'unico modo di vedere solo ciò che è sul dispositivo · M/M/S · la testata delle due schermate lo riusa (stesso widget).
- F-1749 · stato ripristinato · Uscendo dalla scheda Libreria la scheda torna alla radice (`app_shell.dart:196-206`): `_kind`, ricerca, scorrimento si perdono; sopravvivono solo ordine (`librarySort`, sincronizzato) e lista/griglia/densità (`libraryGrid*`, `libraryDensity`: legati al dispositivo, `pref_keys.dart:225-227`); nessuna `libraryKind` esiste → F-1599 non serve più (richiesta) · non c'è nulla da migrare; Android «indietro» da una schermata figlia torna alla griglia · L/L/S · nessuna azione; `LibraryKind?` perde il `null` e `ValueKey<LibraryKind?>` (`library_screen.dart:254,263`) sparisce.
- F-1750 · ricarica e «in cima» · Non esistono: nessun `RefreshIndicator` in `lib/ui/screens/library/` (la scansione si lancia dal ⋮, dalle Impostazioni o dalla barra di stato) e nessun «torna in cima» (il tocco sulla scheda già aperta fa `popUntil`, `shell_nav.dart:40-44`) · niente da perdere · L/L/S · opzionale: «tira per aggiornare» sulla griglia = scansione.
- F-1751 · link da altrove · NESSUN collegamento apre la Libreria con un «tipo»: `LibraryScreen()` è costruita solo da `app_shell.dart:307` e non ha parametri. Verificati: Home blocchi (`home_blocks.dart:120` Preferiti, `:121-130` Playlist, `:135` Radio, `:161` «Aggiunti da poco» → Tutti i brani), barra laterale (`desktop_sidebar.dart:89-96` voce Libreria + «+», `:165` Preferiti, `:178` playlist), `ShellNav.openInLibrary` (azioni brano, artista, creazione playlist: spinge pagine nella scheda, non la scheda), modalità auto (`car_mode_screen.dart`: nessun rimando), Android Auto (albero proprio in `media_browse_tree.dart`, non apre schermate), ricerca nelle Impostazioni (257: «ordinamento» apre la scheda Libreria **delle Impostazioni**, `fase-257:36`) · quindi il cambio non rompe link, ma le Impostazioni «ordinamento» devono smettere di puntare a un posto che non ha più «Ordina per» · M/L/S · 257 già prevede «la schermata dove sta Ordina per»: con un ordine per schermata, farla aprire la Libreria-griglia con un avviso, o togliere la voce [chiedere].
- F-1752 · Home «Playlist» = copia nuda · Il pulsante Playlist della Home apre `PlaylistsScreen` dentro uno Scaffold (`home_blocks.dart:121-130`): elenco a righe fisse 64 dp, senza ordine, senza ricerca, senza griglia, senza copertine grandi · due schermate Playlist diverse · M/M/S · la nuova schermata Playlist sostituisce `PlaylistsScreen` (stessa per Home e Libreria). Controllare `test/ui/settings_and_playlists_test.dart:130`, `playlist_delete_undo_test.dart:47,103,136`.
- F-1753 · pulsanti, aspetto · `LibraryShortcuts` (`library_shortcuts.dart:130-280`) è già la griglia: senza icona, fino a 3 per riga, altrimenti 2 colonne (odd ultima a tutta riga), da 720 dp «chip» larghi quanto il testo; Home la usa con 3 pulsanti · con 11 pulsanti il telefono fa 6 righe da 56 dp (≈ 400 dp) e 200 % di testo: ogni blocco cresce (`minHeight: 56`), con l'etichetta a 2 righe regge ma va provato · M/L/S · tenere il componente; mockup nuovo per ordine e gruppi (domanda 9).

##### B. Pulsanti dopo il cambio (etichette già tolte)
Tabella B sotto. Condizionali: «Artisti seguiti» solo con YouTube e (seguiti > 0 o opzione top artisti) (`library_shortcuts_section.dart:79`); Podcast e Radio sempre (non dipendono da YouTube: fonti Apple/radio-browser); «Scaricati senza playlist» sempre. Consiglio: i 9 di base sempre visibili anche a 0 (spiegano da sé nello stato vuoto), solo «Artisti seguiti» condizionale.

##### C. Ordinamento
- F-1754 · cinque tipi · `LibrarySort` (8 criteri, `library_entries.dart:10`), `PlaylistSort` (9, `playlist_order.dart:7`), `SortOption` (7, `track_repository.dart:17`), `SmartSort` (9, `smart_playlist_repository.dart:9`), `AlbumSort` (3, `library_queries.dart:11`), più il foglio `showSortSheet` usato da 2 sole schermate (`library_toolbar.dart:65`, `playlist_detail_screen.dart:165`) · 3 controlli diversi per «Ordina per»: foglio con verso (Libreria, Playlist), `showCcActionSheet` senza verso (Preferiti, `favorites_screen.dart:190-215`), `SegmentedBlocks` a 4 voci o intestazioni di tabella (Tutti i brani, `all_tracks_screen.dart:308,171`) · H/M/M · un solo modello (tabella D).
- F-1755 · ordine dei brani non ricordato e condiviso per errore · Preferiti e Tutti i brani tengono l'ordine solo in memoria (`trackQueryProvider`, famiglia bool, `library_providers.dart:120`), azzerato uscendo dalla scheda solo per `false` (`app_shell.dart:205`); «Scaricati senza playlist» e Home «Aggiunti da poco» (`home_blocks.dart:161`, `initialSort: addedAt`, applicato in `all_tracks_screen.dart:149-153`) usano LO STESSO `trackQueryProvider(false)`: entrando da Home, «Tutti i brani» resta ordinato «per data» finché non si lascia la Libreria (ipotesi: dal codice, non provato) · ordine che cambia da solo, e al riavvio si perde · M/M/S · stato dell'ordine per schermata, salvato (tabella D).
- F-1756 · opzioni mancanti per tipo · Rispetto alla Libreria completa (recente, aggiunti, titolo, artista, anno, più ascoltati, durata, n. brani) mancano: Preferiti/Tutti i brani → «ascoltati di recente», «più ascoltati», «aggiunti ai preferiti» (la colonna `favoritedAt` esiste, `tables/library.dart:75`), verso; Artisti seguiti, Generi, Cronologia → tutto; Podcast salvati → nome, ultimo episodio; Radio → nome (oggi ordine manuale `position`, `radio_repository.dart:34`). I dati ci sono già per: playlist/album/artisti (`*Summary`: addedAt, lastPlayedAt, playCount, durationMs, trackCount), artisti anche `albumCount` (`library_queries.dart:68`), brani (`Track.playCount`, `lastPlayedAt`, `addedAt`, `favoritedAt`, ordinamento già in `PlaylistOrder.apply`) · H/M/M · tabella D.
- F-1757 · conflitto con D-410 · «Numero di brani» è escluso per gli artisti (`library_entries.dart:27-30`, D-410 in `decisioni.md:436`); la richiesta (5.2) vuole l'ordine «completo»: per gli artisti sensato «n. album» (dato presente) e «n. brani» · L/L/S · [chiedere] riammettere «n. brani» per artisti e aggiungere «n. album»; D-410 si sostituisce in `decisioni.md`.
- F-1758 · come si ricorda · `librarySort`+`librarySortAscending` sono SINCRONIZZATI (`pref_keys.dart:264-265`), `libraryGrid/Density` no; `playlistSorts` (per playlist, mappa id→«criterio:asc|desc») legato alla libreria, non sincronizzato (`settings_sync.dart:64`); una sola preferenza vale per Playlist+Album+Artisti, con ripiego «A–Z» e `_fallbackAscending` nello stato del widget (`library_screen.dart:303-312`) · cambiare l'ordine degli album cambia anche quello delle playlist · M/M/M · una mappa `listSorts{chiave schermata → «criterio:asc|desc»}` (stesso formato di `PlaylistOrder.encode`), sincronizzata; i vecchi `librarySort/Ascending` si leggono ancora e riempiono playlist/album/artisti la prima volta; scritti ancora per un rilascio (dispositivi non aggiornati, fixture `test/fixtures/prefs/1.9.0*.json`, `kSyncedKeys`). [chiedere] se sincronizzare gli ordini per schermata (consigliato sì, come oggi).
- F-1759 · Artisti seguiti · Nessun ordine (fisso per nome senza maiuscole, `followed_artists_screen.dart` ← repository `:118`), nessuna ricerca, nessun errore (`!followed.hasValue` → barra lineare per sempre se il flusso fallisce, `:51`), solo l'ordine «da confermare» in testa · L/M/S · ordine: nome, seguito da poco, silenziati in fondo; ricerca con `filterByText`; stato errore.
- F-1760 · Generi · `LibraryGenresScreen` legge `genresProvider.value ?? const []` (`library_genres_screen.dart:21`): durante il caricamento o in caso di errore mostra «Nessun risultato» (stato vuoto sbagliato) e l'errore non va in `AppLog`; ordine fisso «più brani prima» (`library_queries.dart:315`), nessuna ricerca · M/M/S · `AsyncBody`; ordine nome / n. brani; ricerca per nome.
- F-1761 · schermate di dettaglio · Album (`album_detail_screen.dart`), Artista (`artist_screen.dart`: primi 5 per ascolti + album + brani), Genere (`genre_screen.dart`): nessun ordine e nessuna ricerca; Playlist ha ordine (9) e ricerca (`playlist_search_header.dart`), Playlist intelligente ordine `SmartSort` nell'editor + ricerca · ordine/ricerca fuori dalla richiesta 5.2 («schermate della Libreria: playlist, album, artisti, scaricati e le altre») → [chiedere] se «le altre» include i dettagli; consiglio: Genere sì (può avere migliaia di brani: stesso foglio dei brani + ricerca), Album no (ordine disco/traccia), Artista no · M/L/M.

##### D. Ricerca
- F-1762 · barre di ricerca oggi · Presenti: Libreria (lente), Tutti i brani, Scaricati senza playlist, Playlist (`playlist_search_header.dart`), Playlist intelligente, Podcast (lente sul catalogo ONLINE + iscritti uniti), Radio (campo sul catalogo online, `radio_screen.dart:125`), Cerca. Assenti: **Preferiti**, **Cronologia**, **Artisti seguiti**, Generi, Genere, Album, Artista · la richiesta 5.1 elenca già Seguiti, Cronologia, Preferiti · M/M/S · aggiungerle con lo stesso campo `CcSearchField` e il filtro locale `filterByText` (`text_utils.dart:89`, accenti ignorati, D-500; fase 257 lo conferma esistente).
- F-1763 · cosa offre il campo condiviso · `CcSearchField` (`cc_search_field.dart:12-169`): lente, ✕ che cancella / chiude, attesa `CcTiming.debounce`, trim e dedupe, `userActivity.touch`; NON normalizza gli accenti (lo fa chi lo usa: `normalize`/`searchFold`), NON ha cronologia (solo la Libreria ha le sue 10 ricerche recenti, `library_recent_searches.dart:6-30`, chiave `recentLibrarySearches` non sincronizzata) · le ricerche locali nuove non hanno cronologia: coerente? · L/L/S · [chiedere] cronologia delle ricerche solo nella lente globale (consigliato), non nei campi di schermata.
- F-1764 · sovrapposizione fasi · 254.1 rifà lo stile di `cc_search_field.dart` (`searchInputDecoration`, pillola) e 256.8 toglie l'icona Registro da `library_island.dart:295-302` (e cambia `app_shell`, `desktop_sidebar`, `library_screen_test`); 257 toglie/aggiunge solo voci di ricerca impostazioni · il lavoro nuovo (fase ≥ 259) parte dopo e deve ricostruire sopra `searchInputDecoration` e senza più Registro in testata · L/L/S · nessun conflitto se si rispetta l'ordine; la nuova testata parte da zero.

##### E. Cronologia
- F-1765 · la richiesta è in parte inesatta · La Cronologia oggi è GIÀ divisa per giorni con intestazioni «Oggi», «Ieri», data lunga (`history_screen.dart:63-73,134,153`, `groupHistoryByDay`) e ora del brano (`subtitleSuffix`, :160); manca settimana/mese, il totale per giorno, la ricerca, il salto a una data · «lungo elenco senza organizzazione» vale solo oltre pochi giorni: dopo 3 mesi sono centinaia di intestazioni uguali · M/M/M · giorni raggruppati in settimane e mesi con intestazioni che portano numero di ascolti e tempo ascoltato; salto per mese.
- F-1766 · pagine da 200 che rileggono tutto · `_more()` alza `_limit` di 200 (`history_screen.dart:27,58-61`) e `historyProvider(_limit)` è una famiglia: ogni blocco è un provider nuovo che rilegge dall'inizio (`play_history_repository.dart:47-66`, `LIMIT n`) ; `AsyncBody` mostra lo scheletro mentre il nuovo flusso carica (`async_body.dart:40`, senza `keepWhileLoading` che Preferiti usa, `library_providers.dart:559`) · con 50.000 ascolti scorrere fino in fondo = 250 riletture da 200…50.000 righe (≈ 6 milioni di righe lette), fino a 50.000 `Track` in memoria, `groupHistoryByDay` e le liste `tracks`/`trackIndex` rifatte a ogni `build`; probabile salto in cima/lampeggio a ogni blocco (ipotesi, nessun test di scorrimento: `history_screen_test.dart` non lo prova) · il paging «prima di» (`beforePlayedAt`) esiste ed è provato (`play_history_test.dart:82`, budget 80 ms in `performance_stats_test.dart:127`) ma la schermata non lo usa · H/M/M · pagine «prima di» accumulate in una lista locale, `keepWhileLoading`, raggruppamento incrementale; indice `plays_at` già presente.
- F-1767 · azioni · Oggi: cancella tutto (`clearHistory`, conferma, `history_screen.dart:75-88`), tocco = riascolta da lì (la coda è TUTTE le righe caricate, doppioni compresi, `:161-165`), menu del brano; non c'è «togli questo ascolto», né ricerca, né filtro per tipo; podcast e radio non compaiono (`listenKinds = [musica, stream]`, `track_kinds.dart:16`), gli esclusi dalle statistiche sì · «cosa ho ascoltato martedì» non trova un podcast · M/M/M · [chiedere] «Togli dalla cronologia» (riga a scorrimento o menu: cancella una riga di `plays` ma toglie anche il conteggio nelle statistiche → dirlo) e se includere gli episodi.
- F-1768 · dati per raggruppare · `plays(track_id, played_at, ms_played, context, context_name)` con indici `plays_at` e `plays_track` (`app_database.g.dart:15848-15854`): conteggio e tempo per giorno/settimana/mese sono una `GROUP BY` su indice, senza leggere i brani; `PeriodStats.msPerBucket` dà già tempo per giorno del mese ma insieme alle classifiche (`period()` più pesante) · nessuna migrazione · L/L/S · nuova query leggera `historyBuckets(grain)`; per la riga di mese un tocco apre `StatsScreen` (`memory_screen.dart:451`, ora Impostazioni › Memoria).
- F-1769 · rapporto con Statistiche e Highlights · Statistiche (255, «Il podio») = classifiche e tempo totale per mese/anno, esclude i brani «fuori dalle statistiche» (`statsIncludedSql`, `stats_queries.dart:176`); Highlights (Home) = il mese; Cronologia = diario cronologico. Se la Cronologia mostrasse tempo e conteggi per mese, i numeri differirebbero da Statistiche quando ci sono brani esclusi · confusione di cifre · M/M/S · la Cronologia mostra per gruppo solo «N ascolti» e tempo di ciò che elenca; niente classifiche (restano a Statistiche); la riga di mese ha il rimando «Vedi statistiche». [chiedere] se i brani esclusi dalle statistiche restano visibili in Cronologia (oggi sì).

##### F. Flussi (tocchi)
Tabella F sotto. Nessun flusso cresce di più di 1 tocco. Test: `flow_01` (3, invariato se «Tutti i brani» resta un pulsante), `flow_03` (5, invariato), `flow_04` (3 → 4 se «+» va solo nella schermata Playlist; resta 3 con «+» nella griglia), `flow_06`. I flussi per album, playlist, artista non hanno un test di flusso (assenti: aggiungerne 3, uno per percorso).
- F-1770 · test e golden da toccare · `library_screen_test.dart` (righe 123,130,258,414,457,544,736 «tessere solo in Tutto»,804,985,1064,1089 da F-1600), `goldens/screens_golden_test.dart:319`, `desktop_widths_golden_test.dart:67`, `library_counts_test.dart:39,50`, `test/ui/widgets_test.dart:242,317`; l'analisi di giro-natale dice che devono restare verdi «senza modifiche» perché la Libreria è fuori giro — vale solo finché il lavoro nuovo non parte · M/M/M · riscrivere in 3 test (griglia, schermata a elenco, ricerca) nello stesso PR; golden rigenerati (D-20).

##### G. Stati vuoti / caricamento / errore mancanti (riassunto)
Griglia: vedi F-1741. Playlist/Album/Artisti: vuoto assente (F-1747). Generi: caricamento = vuoto, errore muto (F-1760). Seguiti: errore assente (F-1759). Cronologia: nessun indicatore «carico altri» (F-1766). Ricerca: durante la costruzione dell'indice `searchTracksProvider` è `AsyncLoading` e `LibraryResults` lo legge come lista vuota (`library_results.dart:74`, `libraryResultsProvider` usa `.value ?? []`) → per un attimo compare «nessun risultato» (ipotesi; l'indice si scalda all'apertura, `library_screen.dart:83`). Preferiti: ricerca in assenza di brani non distingue «nessun preferito» da «nessun risultato».

#### Tabelle

##### A. Pagina principale → dove va
| Cosa (oggi) | Dove sta oggi | Dopo |
|---|---|---|
| Titolo «Libreria» + indicatore lavori (`ActivityButton`) | `library_island.dart:287-294` | testata della griglia (resta; 256.8 lascia il pulsante dei lavori) |
| Registro | `library_island.dart:295-302` | già tolto da 256.8 (Impostazioni › Registro) |
| Lente | `:303-307` | testata della griglia, cerca in tutto il salvato (F-1745) |
| «+» nuova playlist (playlist / intelligente / CSV) | `:308-313` | testata della griglia + Playlist (F-1744) |
| ⋮ Cartelle / Aggiorna / Dispositivi / Esporta / Controllo | `:314-317`, `:363-413` | tutte hanno gemello in Impostazioni/Memoria (F-1743) |
| Schede Tutto/Playlist/Album/Artisti | `_KindTabs :418` | pulsanti (Tutto sparisce, domanda 1) |
| Elenco misto playlist+album+artisti | `library_entries.dart:174-229` | tre schermate; l'elenco misto sparisce |
| Conteggio «N elementi» | `library_screen.dart:240-245` | sul pulsante e nella testata di ogni schermata |
| Ordina per + verso | `library_toolbar.dart:65-125` | per schermata (modello D) |
| Lista/griglia + densità S/M/L (solo largo) | `:126-156` | per schermata (preferenze `libraryGrid`, `libraryDensity` già legate al dispositivo) |
| Lettere A–Z e barra di scorrimento | `library_list.dart:29-39,104`, `PositionScroller` | nelle tre schermate (con ordine alfabetico) |
| Menu playlist (tocco lungo / ⋮ / tasto destro) | `library_list.dart:46,84`, `_menu :167` | schermata Playlist |
| Filtro dispositivo/streaming (solo Album, Artisti) | `LibraryFilterBar` | testata di Album e Artisti (F-1748) |
| Selezione/azioni in blocco | SOLO sui risultati di ricerca (`SelectionKey.search`, `library_results.dart:84-96,189-199`); la pagina non ha selezione | restano sui risultati della lente |
| Cronologia di ricerca (10) | `library_recent_searches.dart` | resta nella lente |
| Cartelle | Impostazioni › Libreria (già) | invariato |
| Cestino | orfano (F-1742) | da decidere |
| Controllo libreria | ⋮ + Memoria + Impostazioni | invariato |
| Stato scansione | `ScanStatus` nell'isola | resta in pagina (F-1741) |
| Stati permesso / nessuna cartella / errore | `_body` | resta in pagina (F-1741) |
| Ripristino stato, ricarica, «in cima» | non esistono / si azzerano (F-1749, F-1750) | nulla |
| Tessere: Preferiti, Tutti i brani, Cronologia, Podcast, Radio, Seguiti, Generi, Tag, Scaricati | `library_shortcuts_section.dart:52-99` | pulsanti; «Tag» via col lavoro Etichette |

##### B. Pulsanti dopo il cambio e conteggio a basso costo
| Pulsante | Conteggio | Provider (già carico?) | Condizione |
|---|---|---|---|
| Preferiti | N brani | `favoriteCountProvider` (COUNT) | sempre |
| Tutti i brani | N brani (+ nascosti) | `libraryCountsProvider` | sempre |
| Playlist | N (normali + intelligenti) | `playlistsProvider` + `smartPlaylistsProvider` `.length` (già in memoria: Home li usa) | sempre |
| Album | N | `albumsProvider.length` (in memoria; serve l'indice di ricerca) | sempre |
| Artisti | N (meno l'artista sconosciuto `key == ''`, ipotesi: oggi l'elenco lo include) | `artistsProvider.length` | sempre |
| Generi | N | `genresProvider.length` (una GROUP BY, `library_queries.dart:315`) | sempre |
| Cronologia | oggi testo fisso `libraryHistorySub`; proposta «N ascolti questo mese» | `monthPlaysProvider` (COUNT su indice) esiste; un totale richiede `PlayHistoryRepository.count()` (nessun provider) | sempre |
| Podcast | N iscritti | `podcastsProvider.length` | sempre; dopo il refactor solo iscritti e «mi piace» |
| Radio | N stazioni salvate | `savedRadiosProvider.length` | sempre |
| Artisti seguiti | N | `followedArtistsProvider.length` | `kEnableYoutube` e (seguiti > 0 o `topArtists`) |
| Scaricati senza playlist | N brani | `downloadedNoPlaylistCountProvider` | sempre |
| (Cestino) | N file | `appTrashEntriesProvider` (legge la cartella: più pesante) | solo se ≥ 1, ipotesi |

Totale: 10 di base + Seguiti = 11 (oggi 9 con le etichette).

##### D. Ordinamento: oggi e modello proposto
| Schermata | Tipo oggi | Opzioni oggi | Controllo | Ricordato | Mancano rispetto alla Libreria |
|---|---|---|---|---|---|
| Playlist / Album / Artisti (pagina) | `LibrarySort` | recente, aggiunti, titolo, artista, anno, più ascoltati, durata, n. brani (non per artisti) + verso | `showSortSheet` | `librarySort` + `librarySortAscending`, **sincronizzati** | — (è il riferimento) |
| Playlist (Home, `PlaylistsScreen`) | nessuno | ordine del DB | — | — | tutto |
| Artisti seguiti | nessuno | nome | — | — | tutto |
| Preferiti | `SortOption` | predefinito, titolo, artista, album, anno, aggiunti, durata | `showCcActionSheet`, senza verso | memoria (sessione) | recente, più ascoltati, «aggiunti ai preferiti», verso |
| Tutti i brani / Scaricati senza playlist | `SortOption` | stesse 7; telefono solo 4 (predefinito, titolo, artista, aggiunti); largo: intestazioni di tabella | `SegmentedBlocks` / tabella | memoria, azzerato uscendo (condiviso con Home) | album, anno, durata sul telefono; recente, più ascoltati; verso sul telefono |
| Generi | nessuno | n. brani decrescente | — | — | nome |
| Dettaglio genere | nessuno | ordine di `genreTracksProvider` | — | — | tutto |
| Dettaglio album | nessuno | disco/traccia | — | — | (non serve) |
| Dettaglio artista | nessuno | primi 5 per ascolti + elenchi | — | — | (non serve) |
| Dettaglio playlist | `PlaylistSort` | personale, titolo, artista, album, anno, aggiunta, recente, più ascoltati, durata + verso | `showSortSheet` | `playlistSorts[id]` (per playlist, non sincronizzato) | — |
| Playlist intelligente | `SmartSort` | 9 (compreso casuale) | editor | nella regola | uniformare etichette |
| Podcast salvati | nessuno | per id | — | — | nome, ultimo episodio, da ascoltare |
| Episodi che mi piacciono | non verificato (ipotesi: ordine per data episodio) | — | — | — | — |
| Radio salvate | manuale (`position`, `reorder`) | personale | trascinamento | DB | nome, aggiunta |
| Cronologia | nessuno | cronologico | — | — | (solo filtri) |

**Modello proposto.** Un tipo `SortKey { personal, title, artist, album, year, added, recentlyPlayed, mostPlayed, duration, trackCount, albumCount, favoritedAt, followedAt, lastEpisode }` + `SortSpec(key, ascending)` (sostituisce `LibrarySort`, `PlaylistSort`, `SortOption`; `SmartSort` ne è un sottoinsieme e resta per la regola salvata). Un solo foglio: `showSortSheet` (già generico) con le opzioni **per schermata** da una tabella `sortOptionsFor(ScreenKind)`:
- Playlist: titolo, aggiunta, ascoltata di recente, più ascoltata, durata, n. brani (intelligenti: solo titolo e aggiunta, come oggi `value == null` in coda).
- Album: titolo, artista, anno, aggiunta, recente, più ascoltato, durata, n. brani.
- Artisti: nome, aggiunta, recente, più ascoltato, durata, n. album, n. brani (D-410 da sostituire).
- Brani (Preferiti, Tutti, Scaricati, Genere): predefinito/personale se esiste, titolo, artista, album, anno, aggiunta, recente, più ascoltato, durata (+ «ai preferiti» solo in Preferiti).
- Seguiti: nome, seguito da poco. Generi: nome, n. brani. Podcast: nome, ultimo episodio. Radio: personale, nome, aggiunta.
Ricordo: una mappa `listSorts` (chiave stabile della schermata → «criterio:asc|desc», stesso formato di `PlaylistOrder.encode`), sincronizzata; migrazione dai vecchi `librarySort/Ascending` (F-1758). Il filtro ordinamento sui brani passa da SQL fisso al criterio + verso (`TrackQuery.descending` esiste già).

##### F. Flussi: tocchi oggi e dopo (telefono)
| Flusso | Oggi | Dopo | Variazione |
|---|---|---|---|
| Suonare un brano da Tutti i brani | Libreria › Tutti i brani › brano = 3 (`flow_01`) | uguale | 0 |
| Suonare un album | Libreria › album (nell'elenco «Tutto», ordinato per recenti) › ▶ = 3; dalla scheda Album 4 | Libreria › Album › album › ▶ = 4 | +1 |
| Suonare una playlist | Libreria › playlist (in «Tutto») › ▶ = 3 | Libreria › Playlist › playlist › ▶ = 4 | +1 |
| Aprire un artista | Libreria › artista (in «Tutto») = 2 | Libreria › Artisti › artista = 3 | +1 |
| Creare una playlist | Libreria › «+» › Crea = 3 (`flow_04`) | con «+» in griglia 3; solo nella schermata Playlist 4 | 0 / +1 |
| Aggiungere un brano a una playlist | 5 (`flow_03`) | 5 | 0 |
| Trovare un brano salvato | Libreria › lente › digita › brano = 3 tocchi + testo; oppure Tutti i brani › campo › brano = 3 | uguale (lente nella testata della griglia) | 0 |
| Cosa ho ascoltato martedì scorso | Libreria › Cronologia › scorrere (blocchi da 200, intestazioni giorno) › brano = 3 tocchi + molte scorse | Libreria › Cronologia › salto a mese/settimana › brano = 3 tocchi + 1 salto | 0 (meno scorrimento) |
Nessun flusso supera +1. Se «Tutto» porta ancora «Aggiunti da poco» ecc.: la Home resta com'è.

#### Riepilogo area
1. La pagina-griglia si può fare senza perdere nulla, ma tre cose rischiano di cadere in silenzio: gli stati di primo avvio con la scansione (F-1741), il Cestino già oggi senza ingresso (F-1742) e Ctrl+F nella versione senza YouTube (F-1745); nessun link esterno apre la Libreria con un tipo (F-1751).
2. Ordinamento: oggi 5 tipi, 3 controlli, 1 solo ricordato e sincronizzato; un modello unico con opzioni per schermata e una mappa `listSorts` copre tutto, i dati per le opzioni nuove ci sono già (F-1754..F-1758), la Home «Playlist» è una copia da unificare (F-1752).
3. Cronologia: già a giorni ma con paging che rilegge tutto (a 50.000 ascolti pesante, F-1766) e senza settimane/mesi, ricerca o rimozione; i dati bastano (indice `plays_at`); le cifre devono restare diverse da Statistiche (F-1769). Domande per l'utente: [chiedere] F-1742, F-1743, F-1744, F-1745, F-1751, F-1757, F-1758, F-1761, F-1767, F-1769 (+ le aperte 1, 2, 9 della richiesta).

### Coerenza grafica e accessibilità

Sola lettura. Skill lette: `design-taste-frontend/SKILL.md` (percorso «schermata di app»: bordi quiet, niente effetti, stati chiari) e `accessibility/SKILL.md` (applicate a Flutter: bersagli ≥ 48 dp, contrasto ≥ 4,5:1, testo al 200 %, tastiera). Nessuna delle due mancava. Nessun download, nessun browser.
Letto: `richiesta.md` (dec. 7, Vincoli), `docs/architettura/ui-e-design.md`, `lib/ui/theme/`, `lib/core/theme/`, i 6 mockup approvati (solo CSS di testata, riga, sezione, chip, scheda), le fasi 243-258 (solo Obiettivo), 8 golden (`phone_100_{library,search,podcast,radio,activity_log,all_tracks,settings}`, `desktop_100_library`).
«già in fase NNN» = non è un reperto. Cosa NON ho verificato: nessun test eseguito, nessuna app avviata; i valori di contrasto sono calcolati a mano (ipotesi).

#### 1. Schema comune (quello che il codice già impone)

1. **Testata di pagina (sottopagine)**: `CcAppBar` (`widgets/cc_app_bar.dart:6`), alta `kToolbarHeight` 56, titolo a sinistra Figtree 18/700 `titleMedium` (`app_theme.dart:136-143`), sfondo `c.bg`, nessuna ombra; azioni a destra come `IconButton` 48 dp; ricerca nel corpo, non nella barra. Pagine di collezione: `CollectionScaffold` (`widgets/collection_header.dart:25`, barra fissa con titolo che appare scorrendo, copertina + nome + azioni).
2. **Testata di scheda (Home, Cerca, Libreria, Memoria)**: riga fatta a mano, titolo Unbounded 20/600 `headlineSmall` (`tokens.dart:162`), 48 dp, margine 16, icone a destra (`home_screen.dart:48-80`, `search_screen.dart:144-163`, `memory_screen.dart:71-91`, `library_island.dart:270-300`). Non c'è un widget unico.
3. **Testata di sezione**: `SectionHeader` (`widgets/section_header.dart:6`), alta fissa `CcDims.sectionHeaderHeight` 48 (`tokens.dart:57`), `titleMedium` 18/700, conteggio `labelSmall` a destra, azione «Tutti» `TextButton`.
4. **Riga lista**: `TrackRow` (`widgets/track_row.dart:61`), altezza 64 (52 compatta) × scala testo (`app_theme.dart:303-309`), copertina 48 (40 compatta, `track_row.dart:288`) raggio `rList` 4, titolo `bodyLarge` 15/600, sotto `bodyMedium` 13 `textMuted`, coda: cuore + ⋮ da 48 dp (`track_row/tail.dart:104`), filetto 1 dp. Altre righe: `RadioStationRow` 64 × scala (`radio_station_row.dart:15`), `ListTile` (`listTileTheme`, `app_theme.dart:265-270`).
5. **Tessera in griglia**: `AlbumCard` (`widgets/album_card.dart:64`, raggio `rGrid` 8), `LibraryGrid` (`library_grid.dart:78`, `maxCrossAxisExtent` S/M/L), `GenreGrid` (`widgets/genre_grid.dart`, gap 8, 3-4 colonne, 6 su largo).
6. **Schede**: `CcTile` (`widgets/cc_tile.dart:33`) `surface1`, raggio `rCard` 12, un nodo per lo screen reader.
7. **Chip / scelte**: chip a pillola dal tema (`app_theme.dart:228`, scelto = pieno `c.text`); `SegmentedBlocks` (`widgets/segmented_blocks.dart:18`, raggio 16, 48 dp o 36 dentro 48); `SegmentedButton` (`app_theme.dart:244`).
8. **Pulsanti**: primario `FilledButton` a pillola accento (`app_theme.dart:201`); secondario `OutlinedButton` bordo `surface3` (`:212`); terziario `TextButton` `accentSoft` (`:221`); azioni piene d'icona `PlayCircleButton`.
9. **Foglio**: solo `showCcSheet` / `showCcActionSheet` (`widgets/cc_sheet.dart:17`); `surface1`, maniglia, angolo 16, larghezza max 560 (`app_theme.dart:154-162`, `tokens.dart:77`); su desktop largo diventa dialogo centrato (`cc_sheet.dart:12`). Dialoghi solo per il testo (`showConfirm`, `promptName`).
10. **Campo di ricerca**: `CcSearchField` (`widgets/cc_search_field.dart:10`), pillola `surface2` 999, minimo 48 dp (`app_theme.dart:173-197`), ✕ che cancella, attesa `CcTiming.debounce`. Le caselle di testo cambiano in fase 254 (raggio 12, bordo visibile; le ricerche restano a pillola).
11. **Margini e spazi**: margine pagina 16 (`CcDims.margin`, `tokens.dart:27`); scala 4/8/12/16/24/32 (`:31-36`); fuori scala 2/6/10/14/18/20/48; blocco 24 telefono, 32 desktop (`blockGap`, `:53`); fondo lista = `context.dockInset` (`tokens.dart:10`, `withDock`).
12. **Raggi**: copertina in lista 4, griglia/tessere 8, scheda 12, foglio/dialogo 16, pillola 999 (`tokens.dart:23-26,60`).
13. **Vuoto**: `EmptyState` (`widgets/empty_state.dart:6`) icona 32 `textMuted`, messaggio `titleSmall`, aiuto, azione `FilledButton`, tutto in alto a sinistra, padding 16/24.
14. **Caricamento**: `AsyncBody` / `RowsLoading` / `Skeleton` (`widgets/async_body.dart:88`, `skeleton.dart:9`), scheletro dopo 150 ms (`CcMotion.skeletonDelay`, `tokens.dart:93`).
15. **Errore**: `ErrorState` / `LoadError` (`widgets/error_state.dart:8,43`), testo che dice cosa fare + «Riprova», l'eccezione va in `AppLog`.
16. **Desktop**: `PageFrame` (`widgets/page_frame.dart:11`) larghezza max 1136 centrata da 840 (`wideBreakpoint`, `tokens.dart:74`); sidebar 240 / 72 compatta (`tokens.dart:71-72`); pannello destro 320/360; da 1200 griglie più larghe; tabella brani `TrackTable`; scaffali con `ShelfScroller` (`widgets/shelf_scroller.dart:9`).
17. **Focus tastiera**: `FocusRing` / `FocusRingButton` (`widgets/focus_ring_button.dart:7,40`), anello 2 dp accento solo in modalità tradizionale.
18. **Testo e movimento**: sizes solo da `buildTextTheme` (`tokens.dart:160-172`); durate da `CcMotion`; «Riduci animazioni» azzera (`ccDuration`).

#### 2. Tabella delle schermate

Legenda schema: sì / in parte / no. «ipotesi» = letto solo con grep sulla struttura, non guardato a schermo. Le righe «già in fase» non sono reperti.

| Schermata | File (`lib/ui/screens/…`) | Testata | Righe / griglia | Spazi | Vuoto / carica / errore | Schema | Scostamento |
|---|---|---|---|---|---|---|---|
| Cerca (vuota) | `search/search_screen.dart` | riga fatta a mano `headlineSmall` + ⓘ + attività (`:144-163`) | recenti `ListTile dense`; `GenreGrid` 3/6 colonne (`:250,277`) | margine 16, in alto 12 | niente vuoto/errore propri; `PageFrame` sì | in parte | testata di scheda diversa dalle altre per spazio in alto (12 qui, 16 in Home) e per l'icona ⓘ (F-1781) |
| Cerca (risultati) | `youtube/online_results*.dart`, `online_results_rows.dart` | — (sotto la barra di Cerca) | scaffali con `ShelfScroller` (`:176`), righe | in genere 16/8 | `Empty` / notices / errori propri | sì | la dec. 1.2 dice «non cambia»: non toccare |
| Podcast (principale) | `podcast/podcasts_screen.dart` | `CcAppBar` con lente, aggiorna, + e ricerca nel titolo (`:222-231`) | `ListView(` non pigra con classifica intera (`:273`); strisce orizzontali (`:136,281`); righe 56 raggio 8 (`:414-417`) | 16/8; strip 176 fissa (`:279`) | `Skeleton.bigRow`, `ErrorState`, `EmptyState` sì | in parte | F-1782, F-1783, F-1785, F-1788, F-1789 — sarà sostituita (dec. 1.4, 2.1) |
| Podcast: dettaglio / anteprima / episodi | `podcast/podcast_detail_screen.dart`, `podcast_preview_screen.dart`, `podcast_episode_*.dart`, `episode_*.dart`, `podcast_subscribe_sheet.dart` | `CollectionScaffold` / `CcAppBar` | `SliverFixedExtentList` 84 fisso (`podcast_detail_screen.dart:277`) | ok | Empty/Err sì | in parte | F-1785 (84 non scala) |
| Radio | `radio/radio_screen.dart`, `radio_sections.dart`, `radio_station_row.dart`, `radio_*sheet/dialog` | `CcAppBar` + 1 azione; campo di ricerca nel corpo (`radio_screen.dart:106-124`) | `SliverFixedExtentList` pigra, riga 64 × scala, copertina 44 (`radio_station_row.dart:59`); `GenreGrid` 4 colonne | 16/8 | `Skeleton.list`, `ErrorState` per sezione (`radio_sections.dart:94,107`) sì; salvate: la sezione sparisce se vuota (`:125`) | sì | copertina 44 (F-1783); ricerca nel corpo vs Podcast nella barra (F-1782) |
| Libreria (scheda) | `library/library_screen.dart`, `library_island.dart`, `library_toolbar.dart`, `library_shortcuts*.dart`, `library_list.dart`, `library_grid.dart`, `library_results.dart`, `library_recent_searches.dart` | «isola» sfocata fatta a mano (`library_island.dart`), titolo `headlineSmall` in `FittedBox` | lista `SliverVariedExtentList` (`library_list.dart:106`), griglia `SliverGrid.builder` (`library_grid.dart:78`); copertine 48 r4 / griglia r8; scorciatoie r16 | topInset calcolato; 12/8 | Empty/Err/`RowsLoading` sì (`library_screen.dart:204-237`) | in parte | scorciatoie raggio 16 (F-1795); risultati non pigri (F-1792); sarà rifatta (dec. 3, 5) |
| Tutti i brani / Scaricati senza playlist | `library/all_tracks_screen.dart` | `ShrinkingHeader` + titolo `displaySmall` su largo (`:85`), `SelectableAppBar` | `TrackRow` pigra; ordina = 4 `SegmentedBlocks` 2×2 + `ChoiceChip` + `FilterChip` (`:308,400,406`) | 16/8/12 | Empty/Async sì | in parte | F-1794, F-1796 |
| Preferiti | `library/favorites_screen.dart` | `CollectionScaffold` | `TrackRow` pigra | ok | Empty/Async sì | sì | senza ricerca (dec. 5.1) |
| Album / Artista (locali) | `library/album_detail_screen.dart`, `artist_screen.dart` | `CollectionScaffold` | `TrackRow`; album a sezioni | ok | Async/Err sì (artista: solo Err) | sì | — |
| Playlist (elenco) | `playlists/playlists_screen.dart` | nessuna testata propria: `Scaffold` avvolto da `home_blocks.dart:128`; niente `PageFrame` | `ListView.builder` `itemExtent: 64` fisso, `ListTile` + copertina 48 (`:144-160`) | default `ListTile` | `AsyncBody` + `EmptyState` sì | in parte | F-1785, F-1799 |
| Playlist (dettaglio), intelligenti | `playlists/playlist_detail_screen.dart`, `smart/smart_playlist_screen.dart`, `smart/smart_playlist_editor.dart`, `smart_filter_*`, `smart_preview.dart` | `CollectionScaffold` / `CcAppBar` | `TrackRow` pigra | ok | Empty sì | sì | editor: 960 a mano (`smart_playlist_editor.dart:233,426`) → F-1793 |
| Generi / Genere | `library/library_genres_screen.dart`, `search/genre_screen.dart` | `CcAppBar` / `CollectionScaffold` | `GenreGrid` 3/6 colonne (`:37-52`) | 16/24 | genere: Empty; **elenco generi: nessun caricamento né errore** (`:25-33`) | in parte | F-1791 |
| Artisti seguiti / Novità | `releases/followed_artists_screen.dart`, `new_releases_screen.dart`, `top_artists_card.dart`, `follow_button.dart` | `CcAppBar` | seguiti: `lazy`; novità: `ListView(` non pigra (`new_releases_screen.dart:181-215`), cover 56 senza raggio esplicito | 16/8; max 960 (`:180`) | Empty sì; `.value ?? const` senza errore (`:38-39,163`) | in parte | F-1791, F-1793, F-1783 |
| Cronologia | `history/history_screen.dart` | `CcAppBar` + azione «cancella» | `ListView.builder` pigra, `itemExtentBuilder`, testate giorno `_headerExtent` 56 (`:15,150-152`) | `PageFrame` sì | `AsyncBody` + `EmptyState` sì | in parte | F-1797; nessuna ricerca (dec. 5.1) |
| Registro | `activity/activity_log_screen.dart`, `activity_log_entry.dart`, `activity_sheet.dart`, `enrich_round_screen.dart`, `proposals_screen.dart`, `offline_section.dart` | `CcAppBar` + ⋮; chip filtro in scroll orizzontale (`:413`); testata giorno fissa | schede (`LogEntryCard`) `SliverList.separated` pigra, gap 8, su largo lista + dettaglio 400 (`:197`) | 16/8 | `EmptyState` sì; nessun caricamento/errore proprio | in parte | F-1788, F-1798; sarà ridisegnato (dec. 6.2) |
| Etichette | `tags/tags_screen.dart`, `tags_sheet.dart` | `CollectionScaffold` | `ListView` + `lazy` | — | Empty sì | sì | da togliere (dec. 4): fuori analisi |
| Ricerca nella libreria (sezioni) | `library/search_section_screen.dart`, `library/library_results.dart` | `CcAppBar` / `SelectableAppBar` | pigra in sezione; i risultati a pagina intera `ListView(` | — | Empty sì | in parte | F-1792; nessun `PageFrame` (ipotesi: pieno schermo su 1920 px) |
| Controllo libreria | `library/library_check_screen.dart`, `library_check/*` (10 file), `second_opinion_log_screen.dart`, `better_version_sheet.dart`, `folders_sheet.dart`, `app_trash_tile.dart` | `CcAppBar` | colonne su largo (doc) | — | Async/Err/Empty sì | sì | `second_opinion_log` 84 fisso e 960 (`:58,66`) → F-1785, F-1793 (ipotesi sul resto: letti solo con grep) |
| Home | `home/*` (10 file) | riga fatta a mano `headlineSmall` + attività + Registro + Impostazioni (`home_screen.dart:48-80`) | scaffali con `ShelfScroller`, righe | top 16 | `EmptyState` sì | in parte | Registro lascia la testata (fase 256); resto: spazio in alto 16 (F-1781). Home non è in ambito |
| Memoria, Impostazioni (tutto `settings/*`, `memory/*`) | `memory/*`, `settings/*` (≈55 file) | Memoria: riga a mano; Impostazioni: `CcAppBar` + `PageFrame` 760/640 | `ListTile` in gruppi | — | — | — | **già in fasi 254, 256, 257**; non analizzate (resto di `settings/*`: ipotesi) |
| Statistiche | `stats/*` | `CcAppBar` | `ListView(` | — | `AsyncBody` | — | **già in fase 255** |
| Player, coda, testi, karaoke, modalità auto | `now_playing/*`, `lyrics/*`, `car/*` | `Scaffold` proprio / `CcAppBar` | — | — | — | — | player e pannelli **già in fasi 248-250**; testi, auto: struttura sì (ipotesi, non guardati) |
| Jam | `jam/*` (14 file) | `CcAppBar` + fogli | — | — | `EmptyState` | — | **già in fasi 250-252** |
| Online (artista, album, playlist, brani) | `online/*` (16 file) | `SliverAppBar` fissa (`online_page_frame.dart:46-55`), non `CollectionScaffold` | righe 48, schede 56 r8 | — | `catalog_error_view` propria | in parte | altra testata di collezione; per il resto in parte ok. Fuori ambito diretto: segnalo solo (F-1783) |
| Condivisione, dispositivi, importazione, pulizia, spostamento, onboarding, aggiornamenti, tema, fogli di modifica | `share/*`, `devices/*`, `import/*`, `cleanup/*`, `move/*`, `onboarding/*`, `releases/*`, `daylist/*`, `track_edit_dialog.dart`, `enrich_preview_dialog.dart`, `database_error_app.dart` | `CcAppBar` quasi ovunque; `daylist_screen.dart:69` e `update_page.dart:88,97` usano `AppBar`/`SelectableAppBar` a mano | pigre, 960 a mano in 13 | — | Empty quasi ovunque | in parte | F-1793; resto: **ipotesi** (letto solo per grep, non a schermo) |
| Shell: dock, sidebar, mini player, barra desktop, pannello | `shell/*`, `widgets/mini_player.dart` | — | — | — | — | — | già descritti in `ui-e-design.md`; barra del player desktop 36 dp (`desktop_player_bar.dart:207`) è scelta D-15 (mouse) |

#### 3. Reperti

##### Visibili all'utente (aspetto)
- F-1780 · Intestazioni · il titolo della pagina e quello delle sezioni hanno la stessa taglia · `app_theme.dart:143` (titolo barra `titleMedium` 18/700) e `widgets/section_header.dart` (`titleMedium`) · nel golden `phone_100_radio.png` «Radio» (barra), «Le mie radio» e «Generi» sono identici; `titleLarge` 22/700 esiste (`tokens.dart:163`) e non si usa per le barre · gerarchia piatta, il titolo non si distingue dalla sezione (cade tutta la gerarchia in Cerca/Podcast/Radio nuove) · impatto/rischio/costo M/L/S · titolo di barra `titleLarge` (i mockup impostazioni/libreria usano già 22-26 px, vedi §5) `[chiedere]`
- F-1781 · Intestazioni · le quattro testate di scheda sono quattro implementazioni diverse · `home_screen.dart:48-53` (alto 16, destra 4), `memory_screen.dart:73-78` (alto 12), `search_screen.dart:144-150` (alto 12, ⓘ accanto al titolo), `library_island.dart:270-300` · cambiando scheda il titolo salta di 4 dp e Cerca ha un'icona che le altre non hanno · il titolo «balla» tra schede; ogni modifica va fatta 4 volte · M/L/S · un solo widget `TabHeader` (48 dp, alto 12, azioni a destra), usato da Cerca, Libreria, Memoria/Impostazioni e Home
- F-1782 · Ricerca · tre posti diversi per il campo di ricerca · Podcast nel titolo della barra con lente (`podcasts_screen.dart:222-231`); Radio, Cerca, Tutti i brani nel corpo sotto la barra (`radio_screen.dart:106-124`, `search_screen.dart:164-176`); Libreria nell'isola (`library_screen.dart:377-387`) · in Podcast per cercare serve toccare la lente, in Radio il campo c'è già; le dec. 1 e 5 aggiungono la ricerca ad altre 3 schermate: va scelto il posto una volta · M/M/S · un solo schema: campo sotto la barra, fisso in Cerca (una per sezione) e in cima alle liste lunghe; lente solo dove il campo scorre via `[chiedere]`
- F-1783 · Righe · quattro misure di copertina per lo stesso ruolo di riga · 48 (`TrackRow`, `track_row.dart:288`; playlist `playlists_screen.dart:150`), 44 (radio `radio_station_row.dart:59`; Memoria `memory_screen.dart:254`; scelta brani `track_picker_screen.dart:90`), 56 (Podcast `podcasts_screen.dart:414`, novità `new_releases_screen.dart:247`, scheda album online `artist_page_sections.dart:274`), 40 (cerca in libreria `search_section_screen.dart:116`, statistiche `stats_screen.dart:366`) · la stessa «riga» cambia di 16 dp di copertina e di raggio (4 o 8) da una pagina all'altra · M/L/S · una costante `CcDims.rowCover` 48 (40 compatta) e raggio 4; il 56 solo per righe a tre linee `[chiedere]` (il mockup libreria-memoria parte a usava 56, ma è superata)
- F-1784 · Righe · tre famiglie di riga (`TrackRow` custom, righe fatte a mano, `ListTile`) senza regola · `ListTile` in `playlists_screen.dart:117`, `followed_artists_screen.dart:94`, `new_releases_screen.dart:243`, `library_recent_searches.dart:38` (Cerca usa `dense: true`, Libreria no: `search_screen.dart:251`) · spazio verticale e testi leggermente diversi nei recenti di Cerca e di Libreria · L/L/S · una `CcRow` (titolo `bodyLarge`, sotto `bodyMedium`, 48 dp di copertina, coda 48) per elenchi di cose non-brano `[chiedere]` se conviene farla ora o dopo la fase 259
- F-1794 · Scelte · quattro stili di chip/segmenti, anche nella stessa schermata · `all_tracks_screen.dart:308` (`SegmentedBlocks` raggio 16 per «ordina») sopra `:400-406` (`ChoiceChip`/`FilterChip` a pillola per «sorgente»); `library_toolbar.dart:129` (`SegmentedButton`); `activity_log_screen.dart:423` (`ChoiceChip`) · nel golden `phone_100_all_tracks.png` le due file hanno forma e fondo diversi (blocco con fondo / pillola senza fondo) · M/L/M · regola: scelta esclusiva = `SegmentedBlocks`, filtro a più valori = chip a pillola; documentarla in `ui-e-design.md` `[chiedere]`
- F-1795 · Tessere · raggio 16 per le tessere di Libreria, 12 per le altre schede · `library_shortcuts.dart:33` e `segmented_blocks.dart:40` usano `rSheet` 16; `CcTile` (`cc_tile.dart:33`) e le tessere dei generi in Cerca e Radio sono 12; `tokens.dart:26` dice che 16 è «bordo alto di fogli e dialoghi» · dec. 3 mette i pulsanti di Libreria accanto/sopra alle tessere genere di Cerca: due raggi sullo stesso tipo di tessera · L/L/S · `CcTile` (12) anche per le scorciatoie e `SegmentedBlocks`
- F-1796 · Elenchi · in «Tutti i brani» la prima riga di brani parte a metà schermo · `all_tracks_screen.dart:300-410` (titolo, ricerca, 4 blocchi «ordina» 2×2, 3 chip) · nel golden `phone_100_all_tracks.png` il primo brano è a y≈720 di 1600 (45 %) · si scorre prima di vedere la musica; la dec. 5.2 vuole un solo «Ordina per» (esiste `widgets/sort_sheet.dart`) · M/L/S · «Ordina per» come una riga/pulsante che apre `sort_sheet.dart` (stesso in tutte le schermate), via i 4 blocchi
- F-1797 · Cronologia · testate di giorno alte 56 contro le 48 dello schema e a data intera · `history_screen.dart:15,150-152` (`_headerExtent = 56` mentre `SectionHeader` è 48, `tokens.dart:57`); il titolo è `DateFormat.yMMMMEEEEd` (`:60-64`) · spazio vuoto sopra/sotto ogni giorno; nessuna scorciatoia per settimane o mesi (dec. 6.1); nessun testo scalato per `_headerExtent` · M/L/M · usare `sectionHeaderHeight` × scala; il layout giorni/settimane/mesi è da mockup (§4)
- F-1798 · Registro · una scheda a tutta larghezza per ogni evento · `activity_log_screen.dart:300-325` (`LogEntryCard`, gap 8) · nel golden `phone_100_activity_log.png` entrano 3 voci e mezzo in uno schermo; l'azione («Mostra i brani», «Ripristina») va a capo e occupa una riga propria · lista lunga da scorrere, fatica a trovare un evento · M/L/M · mockup nuovo del Registro (dec. 6.2); candidato: riga di 64 con azione nel ⋮ e scheda solo per «Da confermare» `[chiedere]`
- F-1799 · Playlist · la schermata «Playlist» di Home non segue lo schema delle altre liste · `playlists_screen.dart:100-172` (niente `PageFrame`, `ListTile` + `itemExtent: 64`, nessuna ricerca né «ordina») e `home_blocks.dart:128` (testata messa da fuori) · su desktop largo si stira a tutta larghezza, e non ha la ricerca/ordinamento della dec. 5 · L/L/S · diventerà la schermata «Playlist» di Libreria (dec. 3.2): costruirla con lo scheletro condiviso (barra, campo, «Ordina per», `PageFrame`)
- F-1793 · Desktop · una seconda larghezza di pagina (960) accanto al `PageFrame` 1136 · `page_frame.dart:11` (1136) contro `ConstrainedBox(maxWidth: 960)` a mano in 14 schermate: `new_releases_screen.dart:180`, `second_opinion_log_screen.dart:58`, `hidden_tracks_screen.dart:76`, `never_played_screen.dart:50`, `format_tracks_screen.dart:78`, `add_tracks_screen.dart:72`, `import_*_screen.dart`, `smart_playlist_editor.dart:233,426`, `share_screen.dart:59`, `proposals_screen.dart:63`, `enrich_round_screen.dart:81`, `tag_backups_screen.dart:81`; poi 760/640/880 in impostazioni, tema, spostamento · a 1920 px il contenuto cambia colonna da una pagina all'altra (1136 → 960) · M/L/S · `PageFrame(maxWidth:)` con due valori (1136 liste, 760 moduli) al posto dei `ConstrainedBox` sparsi `[chiedere]`

##### Accessibilità
- F-1785 · Testo al 200 % · altezze fisse che non crescono col testo · `playlists_screen.dart:144` (64), `podcast_detail_screen.dart:277` (84, titolo su 2 righe + meta), `second_opinion_log_screen.dart:66` (84), `artist_songs_screen.dart:57` (72), `import_detail_screen.dart:146` (64), `podcasts_screen.dart:279` (strip 176: copertina 96 + titolo 2 righe `labelLarge` + riga «da ascoltare», ≈ 160 a 100 %), `history_screen.dart:15` (56) · `TrackRow` e radio scalano (`trackRowExtentOf`, `radioRowHeight`); queste no: a 2,0 il testo si taglia o dà overflow (calcolo a mano, non provato: ipotesi) · H/M/S · `trackRowExtentOf` / `kXxx * scala` come già fa la radio; test `text_scale_2x_test` esteso
- F-1786 · TalkBack · `SectionHeader` non è un'intestazione per lo screen reader · `widgets/section_header.dart:36-76` (nessun `Semantics(header: true)`; `grep header: true` lo trova in 20 altri punti ma non qui) · in Cerca, Podcast, Radio, Cronologia, Home non si può saltare di sezione in sezione con «Navigazione per intestazioni» (ipotesi: non provato su dispositivo) · M/L/S · avvolgere il titolo in `Semantics(header: true)` una volta; vale per ~25 schermate
- F-1787 · Tastiera (desktop) · il focus sulle tessere è quasi invisibile · `app_theme.dart:123` (`focusColor` = accento al 40 %), `InkWell` senza `FocusRing` in `album_card.dart:81`, `library_shortcuts.dart:47`, `library_grid.dart:36`, `podcasts_screen.dart:327-330`, `radio_station_row.dart:51`; `FocusRing` è usato solo in 6 file · accento notte `#A06BFF` al 40 % su `bg` `#07050C` ≈ 1,6:1 (calcolo a mano: ipotesi), sotto il 3:1 per gli indicatori; i mockup disegnano un anello da 3 dp bianco + 5 dp accento · con Tab non si vede dove si è su Libreria, Podcast, Radio · M/M/S · avvolgere le tessere in `FocusRing` (esiste) o portare `focusColor` a ≥ 3:1
- F-1788 · Mouse/desktop · strisce orizzontali senza frecce né rotella · `podcasts_screen.dart:136` (chip generi), `:281` («I tuoi podcast»), `activity_log_screen.dart:413` (filtri) senza `ShelfScroller` (usato in 3 punti: `online_results_rows.dart:176`, `home_blocks.dart:220,292`) · nei golden le chip sono tagliate a metà («Società e cu…», «Arri…»); con il mouse si scorre solo con Maiusc+rotella · M/M/S · `ShelfScroller`; la dec. 1.3 (Radio a file che scorrono di lato) lo richiede già

##### Prestazioni nelle liste
- F-1789 · Podcast · la classifica è costruita tutta in una volta · `podcasts_screen.dart:273` (`ListView(` con `for … in items.indexed`, `:150`) con una `NetThumbnail` per riga · le immagini sono decodificate a misura (`net_thumbnail.dart:53`, bene), ma righe e richieste partono per tutta la classifica (50-200 voci: ipotesi, non letto il provider) · M/M/S · slivers pigri (`SliverList`) o la griglia nuova di Cerca
- F-1790 · Novità · `ListView(` non pigra con tutte le uscite di 90 giorni · `new_releases_screen.dart:181-215` · cresce con gli artisti seguiti · L/L/S · `ListView.builder`/sliver
- F-1792 · Ricerca in Libreria · i risultati filtrati per tipo sono una `ListView(` con `for` su tutto · `library_results.dart:103-160`, `sectionLimit: 1 << 30` quando `only != null` (`:100`) · cercando una lettera in 1 000 artisti/album si costruiscono 1 000 righe insieme (ipotesi: dipende dal conteggio reale) · M/M/S · sliver pigro per le sezioni a pagina intera
- F-1800 · Cronologia · ogni blocco da 200 rifà la query con limite più grande · `history_screen.dart:55-58` (`historyProvider(_limit)` cresce 200, 400, …) e ricalcola `groupHistoryByDay` a ogni build (`:131`) · a 5 000 ascolti si rilegge e si riraggruppa tutto a ogni scorrimento (ipotesi: non misurato) · L/M/M · paginare per `before` (cursore) e raggruppare dentro il provider; tocca la dec. 6.1

##### Stati vuoto / caricamento / errore
- F-1791 · Stati · alcune liste mostrano «vuoto» durante il caricamento e con un errore · `library_genres_screen.dart:25-33` (`.value ?? const []` poi `EmptyState` «nessun risultato»), `followed_artists_screen.dart:38-39`, `new_releases_screen.dart:163`, `hidden_tracks_screen.dart:42`, `tag_backups_screen.dart:73`, `never_played_screen.dart:33` · un errore del DB si vede come «non c'è niente» e non finisce in `AppLog` (regola d'oro del progetto); il lampo di vuoto in apertura (locale, breve) · M/L/S · `AsyncBody` (c'è già) con `onRetry`
- F-1801 · Verifica · i golden di Cerca e Impostazioni non provano il contrasto · `search_screen.dart:141` e le Impostazioni usano `Scaffold` trasparente: in `phone_100_search.png` e `phone_100_settings.png` i titoli sono bianco su bianco · è un artefatto del banco di prova (in app c'è `AppBackground` dietro), ma così il golden non intercetta un titolo illeggibile su sfondi nuovi (fase 253) · L/L/S · il banco dei golden dipinge `AppBackground` sotto le schermate trasparenti (ipotesi: non ho aperto `screens_golden_test.dart`)

#### 4. Mockup nuovi e solo widget condiviso

**Meritano un mockup nuovo** (la forma non esiste nel codice o non è decisa):
1. **Scheda comune (riferimento unico)**: testata di scheda e di sottopagina, sezione, riga, tessera, chip/segmenti, stato vuoto/errore, campo di ricerca, telefono e computer, scuro/chiaro, testo 200 %. Motivo: i mockup approvati si contraddicono (§5) e il codice ha 4 testate, 4 copertine, 4 chip (F-1780…F-1784, F-1794): senza questo foglio ogni mockup successivo sceglie da sé.
2. **Cerca con tre sezioni** (Musica, Podcast, Radio): selettore a tre voci, una barra per sezione (F-1782), scaffali Radio, griglia classifiche + categorie Podcast. Motivo: dec. 1, forme nuove.
3. **Libreria a griglia di pulsanti**: tessere dei pulsanti (raggio, icona, conteggio), «Nuova playlist». Motivo: dec. 3, F-1795.
4. **Podcast salvati e Radio salvate**: Motivo: dec. 2, contenuto nuovo (iscritti + episodi piaciuti).
5. **Cronologia** a giorni/settimane/mesi: Motivo: dec. 6.1, navigazione nuova (F-1797).
6. **Registro**: Motivo: dec. 6.2 (F-1798).

**Basta il widget condiviso, nessun mockup**: pagina «tutte le radio di un genere» (`CcAppBar` + `RadioStationRow`), pagina categoria Podcast, Artisti seguiti / Preferiti / Cronologia con ricerca (campo di `CcSearchField` secondo la scheda comune), «Ordina per» unico (`sort_sheet.dart`, F-1796), Playlist/Album/Artisti (scheletro lista condiviso, F-1799), Generi (F-1791), Novità, Nascosti, Mai ascoltati, Formati, Controllo libreria, importazione, pulizia, condivisione, editor playlist intelligenti, fogli e dialoghi (già su `showCcSheet`).

#### 5. Mockup approvati che stonano con lo schema (solo segnalati, non cambiati)
- **Titolo di pagina a tre taglie**: `impostazioni.html` `.bar .ttl` Figtree 800 22 px; `libreria-memoria.html:51` `.hd .ttl` 800 26 px; `sfondi.html:157` `.ed .bar h4` 600 18 px. Il codice: barra Figtree 18/700 (`app_theme.dart:143`), scheda Unbounded 20/600 (`tokens.dart:162`). I mockup non usano mai Unbounded.
- **Testi di riga 16/14 px** (`impostazioni.html` `.row .tx b` 16, `small` 14) contro `bodyLarge` 15 / `bodyMedium` 13 (`tokens.dart:166-167`).
- **Testata di sezione**: `statistiche.html:30` e `libreria-memoria.html:90` 15/700 con filetto; `sfondi.html:108` 18/600; codice `SectionHeader` 18/700 in 48 dp (`section_header.dart`). `statistiche.html:61` `.sh` min 48 coincide col codice.
- **Raggi**: `sfondi.html:61` scheda 16 e chip 12 (`:48`), `statistiche.html:59` scheda 12, `.seg` 12 (`:53`, `sfondi.html:30`); codice: scheda 12, segmenti 16 (`segmented_blocks.dart:40`), chip a pillola.
- **Focus**: i mockup mostrano anello 3 dp bianco + 5 dp accento (`impostazioni.html` `:focus-visible`), il codice 2 dp accento (`focus_ring_button.dart:29`, solo con tastiera).
- **Riga 56 px min** (`impostazioni.html` `.row`, `libreria-memoria.html:85` copertina 56) contro riga 64 / copertina 48 del codice; la parte a di `libreria-memoria` è comunque superata.

#### Riepilogo area
1. Lo schema esiste nei token e nei widget (`CcAppBar`, `SectionHeader`, `TrackRow`, `CcTile`, `PageFrame`, `EmptyState`/`AsyncBody`), ma ha buchi: nessun widget di testata di scheda, 4 misure di copertina, 4 stili di chip, due larghezze desktop, e i mockup approvati non concordano su titoli, righe e raggi (§5).
2. Reperti: 22 (F-1780…F-1801): visibili 12, accessibilità 4 (altezze fisse al 200 %, intestazioni TalkBack, focus tastiera, strisce senza rotella), prestazioni 4 (Podcast, Novità, risultati in Libreria, Cronologia), più stati d'errore nascosti (F-1791) e un limite dei golden (F-1801).
3. Servono 6 mockup (scheda comune, Cerca, Libreria, Podcast/Radio salvati, Cronologia, Registro); tutto il resto si risolve con i widget condivisi. Da chiedere all'utente: taglia del titolo di barra, posto della ricerca, copertina 48 o 56, `PageFrame` a due larghezze, regola dei chip.

### Testi e Registro

Verificato leggendo: `lib/l10n/app_{it,en,de,es,fr,pt}.arb`, schermate di Cerca/Libreria/Podcast/Radio/Cronologia/Registro, `scripts/arb_unused.py`, `test/l10n/*`. Nessun file del repo toccato.
Stato di partenza: 2611 chiavi, **identiche nelle 6 lingue** (nessuna chiave mancante o in più); `arb_unused.py` → **0 chiavi inutilizzate**; **nessuna stringa fissa** nelle sei cartelle (l'unica voce ammessa è `https://` in `add_station_dialog.dart:134`). Quindi i problemi sono di nomi e di struttura, non di parità.

#### PARTE 1 — Testi

##### Reperti (formato: ID · area · titolo · dove · prova · danno · impatto/rischio/costo · proposta)

- F-1830 · copy/registro · «Registro» ha 4 significati · `app_it.arb` `activityLog`, `memoryLog` (Memoria: file di log tecnico), `suggestionsClear` («Svuota registro» = Suggeriti di recente, `suggestions_screen.dart:55`), «log» in `exportLog`, `reportNoLog`, `logImportsActionFailed`, `ytDlpUpdateErrOther` · tutte e quattro dicono «Registro»/«registro»/«log» · l'utente non sa quale svuota o esporta · H/L/S · Registro = solo l'elenco di ciò che l'app ha fatto (nuovo nome in F-1832); `memoryLog` → «File di diagnostica» (+ «Esporta diagnostica»); `suggestionsClear` → «Svuota suggeriti»; «log» sparisce dai testi. [chiedere] (nome)
- F-1831 · copy/registro · il pulsante «Registro» di Controllo libreria apre un'altra schermata · `lib/ui/screens/library/library_check_screen.dart:110` (`Text(l.activityLog)` → `SecondOpinionLogScreen`, titolo «Secondo parere») · l'etichetta non corrisponde alla destinazione · utente cerca il Registro e trova i controlli di YouTube Music · M/L/S · rinominare in «Secondo parere» (chiave `secondOpinionLogTitle` già esiste).
- F-1832 · copy/glossario · Attività / Registro / Cronologia + «eventi» / «voci» · `activityTitle` (foglio dei lavori in corso), `activityLog`, `historyTitle`; `activityLogCount` dice «N eventi», `logDayCount` «N voci» · tre parole vicine per cose diverse e due unità per lo stesso conto · confusione (e F-1830) · M/L/S · fissare: **Attività** = ciò che gira ora; **Registro** (o «Storico lavori», [chiedere]) = ciò che è finito; **Cronologia** = brani ascoltati; unità unica «voci».
- F-1833 · copy/etichette · chiavi da eliminare con la funzione Etichette (utente) · usi verificati con grep (vedi «Elenco chiavi Etichette») · restano testi morti e il test `no_unused_keys_test` va in rosso · H/M/S · cancellare le 16 chiavi sicure con `arb_unused.py --remove` dopo aver tolto il codice; altre 5 dipendono da Q7 (dati già salvati).
- F-1834 · copy/etichette · testi che nominano le etichette senza essere «di» etichette · `backupContents` («…ascolti, etichette, testi…»), `restoreMergeDbUnreadable` («storico, tag, playlist smart…»), `restoreMergeTags`, `syncTags`, `smartFieldTag` · dal codice: `merge_report_dialog.dart:38`, `sync_preview_dialog.dart:62`, `smart_filter_widgets.dart:36,55` · se restano stringhe vecchie l'utente legge «etichette» dopo che la funzione non c'è più · M/M/S · togliere la parola da `backupContents` e `restoreMergeDbUnreadable` (6 lingue); le altre 3 seguono la risposta a Q7 (se i backup vecchi portano ancora le etichette si unisce in silenzio, niente testo). [chiedere]
- F-1835 · copy/radio · la stessa cosa con 4 nomi · `radioMine` «Le mie radio», `radioLibrarySubtitle` «stazioni salvate»/«Stazioni in diretta», `radioTitle` «Radio», `radioSite` «Sito della stazione» · «radio» e «stazione» usate come sinonimi; con la Libreria «solo salvate» il sottotitolo «Stazioni in diretta» (quando 0 salvate, `library_shortcuts_section.dart:74-76`) diventa falso · M/L/S · glossario: **radio** (singola) sempre; «Radio salvate» come nome della sezione in Libreria; `homeRadioLive` non più usato nel bottone.
- F-1836 · copy/radio · grammatica rotta nei nomi con articolo · `radioSave` «Salva in Le mie radio», `radioUnsave` «Rimuovi da Le mie radio», `radioRemovedDone`; pt «Guardar em As minhas rádios», de «Aus Meine Sender entfernen» · maiuscola e articolo non si fondono (it «in Le», de dativo sbagliato, pt «em As») · L/L/S · riscrivere senza nome tra virgolette: «Salva tra le radio salvate» / «Rimuovi dalle radio salvate» e traduzioni corrette.
- F-1837 · copy/radio · «Vicino a te» vs richiesta «Vicino a me» · `radioNearYou` («Vicino a te»), `radioNearYou` en «Near you» · l'app parla sempre in seconda persona («le tue», «Segui») · nessuno: coerente già · L/L/S · tenere «Vicino a te»; la richiesta usa «me» solo come parlante. [chiedere] solo se l'utente lo vuole davvero.
- F-1838 · copy/podcast · tre verbi per lo stesso gesto · `podcastSubscribe/Subscribed/SubscribeTo` «Iscriviti/Iscritto» (usati in `podcasts_screen.dart`, `podcast_subscribe_sheet.dart`) vs `podcastFollow/Following/FollowLabel` «Segui/Già seguito» (`podcast_preview_screen.dart`) vs `podcastUnsubscribe` «Elimina podcast» (`podcast_detail_screen.dart`); per gli artisti `followStop` «Non seguire più» ma per i podcast `podcastUnfollowLabel` «Smetti di seguire» · stesso gesto, parole diverse; l'inglese dice «Subscribed» e «Following» · M/L/S · una sola famiglia: «Segui / Già seguito / Smetti di seguire» ovunque (podcast e artisti), «Elimina podcast» solo per la cancellazione dei dati. (Glossario ha già «Già seguito».) 
- F-1839 · copy/podcast · «puntate» e genere dei participi · `podcastActionFailed` («alcune puntate»; unico uso di «puntata»); stati `podcastStateDownloaded` «Scaricato», `podcastStateNotDownloaded` «Non scaricata», `podcastStateStarted` «Iniziata», `podcastStateHeard` «Ascoltato»; filtri `podcastFilterDownloaded/Started/Unplayed` «Scaricate/Iniziate/Non ascoltate» · «episodio» (maschile) ovunque tranne qui; accordi misti · L/L/S · «episodi» sempre; participi al maschile («Scaricato», «Non scaricato», «Iniziato», «Non ascoltati»). Anche `podcastMarkNotHeard` «da ascoltare» vs filtro «Non ascoltate»: unificare in «Non ascoltato».
- F-1840 · copy/podcast · classifica fissata sull'Italia · `podcastChartTitle` «Classifica italiana di Apple Podcasts» (`podcasts_screen.dart:128`); en «…top chart, Italy» · con la classifica mondiale (punto 1.4) il titolo è falso; `chartSourceApple` ha già `{country}` · M/L/S · titolo con segnaposto `{country}` o titolo per raccolta («Più ascoltati nel mondo»); nuove chiavi per paese/«Mondo». [chiedere] con Q3.
- F-1841 · copy/stati vuoti · testi che rimandano a posti che cambiano · `podcastsEmpty` «Non sei iscritto a nessun podcast.» + azione «Aggiungi podcast» (`podcasts_screen.dart:304-308`: oggi sotto c'è anche la scoperta); `radioMine` vuoto; `homeRadioLive`; `followedEmpty`/`releasesEmpty` «Apri la pagina di un artista e tocca «Segui»» (resta vero); `csvImportStarted`/`exportifySyncDone` «la segui in Attività» (vero, il foglio resta); `searchEmptyLibrary` «Nessun risultato in libreria» (dipende da Q2) · quando Libreria ha solo il salvato, lo stato vuoto deve mandare a **Cerca › Podcast / Cerca › Radio** e non offrire la scoperta lì · H/M/M · riscrivere i due vuoti con pulsante «Cerca podcast» / «Cerca radio» che apre la sezione di Cerca; `podcastsEmpty` → «Non segui nessun podcast. Trovali in Cerca.»; `historyEmpty`/`historyOff` restano.
- F-1842 · copy/libreria · chiavi che diventano morte dopo il ridisegno (da togliere in quel passo, altrimenti `no_unused_keys_test` rosso) · `libraryAll` «Tutto», `libraryFilterLabel`, (con Q2: `librarySearchHint`, `searchEmptyLibrary`, `recentSearches` se la lente sparisce), `homeRadioLive` (meta del bottone), `podcastDiscover`, `podcastChartTitle`, `radioGenres`, `radioTopListened`, `radioNearYou`, i `podcastGenre*` e `radioGenre*` se spostati vanno rinominati o riusati · il test blocca la CI · M/L/S · elenco da passare ai task di codice.
- F-1843 · copy/ordina · stesse etichette doppie e varianti · `sortAdded` = `sortAddedRecently` (stesso testo «Aggiunti di recente», due chiavi), `sortRecent` «Ascoltati di recente» vs `sortRecentShort` «Recenti», `sortAdded` vs `sortAddedShort` «Aggiunti», `sortMostPlayed` vs `sortMostPlayedShort` vs `smartSortMostPlayed`, `sortTrackCount` vs `sortTrackCountShort`, `sortTitle` «Titolo» vs `sortTitleAToZ` «Titolo A–Z» (usati: `library_toolbar.dart:46-63`, `playlist_detail_screen.dart:156-160`, `favorites_screen.dart:55-59`, `sync_setting_labels.dart:76`) · i fogli diversi dicono la stessa cosa con parole diverse; con un solo «Ordina per» (decisione 5.2) restano 2 testi per voce · M/L/S · un solo set di etichette (lunga nel foglio, breve solo se serve nel pulsante) e una chiave per significato; `sortBy` «Ordina per» come unico titolo.
- F-1844 · copy/tutto · «Tutto / Tutti / Tutti i brani» · `libraryAll` «Tutto» (pt «Tudo»), `showAll` «Tutti», `logFilterAll` «Tutto», `podcastGenreAll` «Tutti», `allTracks` «Tutti i brani»; fr: `libraryAll`, `showAll`, `logFilterAll` tutte «Tout» (anche dove it è plurale) · stessa parola con genere/numero diversi; fr perde la distinzione · L/L/S · regola: «Tutti» per elenchi di cose (maschile plurale), «Tutto» solo per il filtro che non filtra; fr «Tous» per `showAll`/`podcastGenreAll`.
- F-1845 · copy/cerca · tre barre di ricerca con tre frasi · `ytHint` «Cerca o incolla un link» (Musica), `podcastSearchHint` «Cerca un podcast per nome», `radioSearchHint` «Cerca una radio»; tooltip `podcastSearchLens` · con le tre sezioni di Cerca (decisione 1.1) servono gli stessi tre ganci e i nomi delle sezioni non esistono come chiavi di Cerca (`memoryMusicLabel`/`podcastsTitle`/`radioTitle` sono altro) · M/L/S · nuove chiavi `searchSectionMusic/Podcast/Radio` («Musica», «Podcast», «Radio») e hint parallelli: «Cerca brani, album, artisti», «Cerca podcast», «Cerca radio» (il link resta in Musica).
- F-1846 · copy/oggi-ieri · stesse parole in due famiglie, date in due formati · `historyToday/historyYesterday` = `logToday/logYesterday`; `history_screen.dart:72` usa `yMMMMEEEEd` («domenica 20 dicembre 2026»), `activity_log_entry.dart:~213` usa `MMMEd` («dom 20 dic») · stesso ruolo, aspetto diverso · L/L/S · una chiave `today/yesterday` e una funzione `dayLabel` condivisa; con settimane e mesi nuove chiavi («Questa settimana», «Questo mese», mese+anno).
- F-1847 · copy/errori · messaggi senza dire cosa fare (≥ 4 parole: il test `error_shape_test` non li vede) · `loadFailed` «Non riesco a caricare i dati.», `podcastErrNetwork` «Non riesco a raggiungere il server.», `exportFailed` «Impossibile esportare la playlist», `radioReorderFailed` «Non riesco a salvare il nuovo ordine», `radioLinkFetchFailed`, `logRevertFailed` · senza «Riprova»/«Controlla…» l'utente non sa se è la rete o il file · M/L/S · aggiungere una mezza frase d'azione («Controlla la connessione e riprova») dove la schermata offre il pulsante; estendere il test a messaggi >3 parole che finiscono con «non riuscito/Impossibile». Nota: `radioLoadFailed` e `podcastChartError` stanno in `ErrorState` con «Riprova» (verificato `radio_sections.dart:108,204`, `podcasts_screen.dart:152`): ok.
- F-1848 · copy/lingue · coerenza interna di pt/es/fr · `activityLog` pt «Registo» (PT-PT) ma `memoryLog` pt «Registro de log» (BR); es «Registro» vs «Archivo de registro»; `downloadedNoPlaylist` pt «Transferidas» (vs «Descargadas» es) ; `radioNearYou` pt «Perto de si» (formale) ma altrove «teus»; es «canciones» per «brani» mentre il glossario en vieta «song» · il glossario vieta varianti solo per it/en (`glossary_test.dart`: de/es/fr/pt `[]`) · M/L/S · decidere variante pt (PT o BR) e farla rispettare; aggiungere divieti per le 4 lingue ai nuovi termini. [chiedere] (pt-PT o pt-BR)
- F-1849 · copy/registro · voce in prima persona e femminile · `logWhyFailing` «Troppi errori di fila: l'ho messa in pausa.» · le altre righe sono impersonali («Si è fermato per un errore») · L/L/S · «Troppi errori di fila: è stata messa in pausa.» (e verificare le altre 5 lingue).
- F-1850 · copy/glossario · «Novità» ha tre sensi · `updateNews`/`whatsNewTile` «Novità (della versione)» vs `releasesFollowedTitle`/`logReleasesSub` «novità degli artisti» vs «Nuove uscite» (`logReleases`, `releasesEmpty`) · «Artisti seguiti ↔ Novità» nella richiesta: nell'app gli artisti seguiti sono «Artisti seguiti», le uscite «Nuove uscite» · L/L/S · «Novità» solo per la versione dell'app; «Nuove uscite» per i dischi; correggere `logReleasesSub`.
- F-1851 · copy/offline · «Offline» e «Scaricati» · `offlineSection` «Offline» (area automatica dei brani in streaming), `downloadedNoPlaylist` «Scaricati senza playlist», `smartFlagOffline` «Disponibile offline», `smartFlagDownloadedHere` «Scaricato qui»; `lcheckBarLabel` ecc. · due concetti diversi (file scaricato dall'utente vs copia automatica) con parole vicine · M/M/S · [chiedere] se unificarli: proposta «Scaricati» = file tuo, «Offline» = copia temporanea automatica, con riga di spiegazione nel pulsante di Libreria.
- F-1852 · copy/glossario test · le regole nuove non sono applicate · `test/l10n/glossary_test.dart` vieta solo varianti it/en (`_banned`) · senza divieti i nomi del glossario ritornano al primo ritocco · M/L/S · aggiungere: it `Le mie radio` (come nome), `puntat`, `\bstazion` nelle UI, `Iscriviti`; en `Following`→ solo per «Già seguito»; pt/es/fr/de lo stesso.

##### Elenco chiavi Etichette (utente) — da eliminare in tutte e 6 le lingue (con i relativi `@…`)
Sicure (uso solo nella funzione, verificato con grep; 16):
`tagsTitle`, `tagsCount`, `tagsEllipsis`, `tagNew`, `tagRename`, `tagColor`, `tagNoColor`, `tagNameTaken`, `tagDeleteTitle`, `tagDeleteBody`, `tagsEmpty`, `tagAddToSelection`, `tagRemoveFromSelection`, `tagAssigned`, `tagUnassigned`, `tagNoneToRemove`.
Dipendono dalla risposta a Q7 / dalla scelta sui backup (5): `smartFieldTag` (regola e gruppo filtri delle playlist intelligenti, `smart_filter_widgets.dart:36,55`), `syncTags` e `restoreMergeTags` (anteprima sincronizzazione e riepilogo unione backup), e i **testi da modificare** `backupContents` («etichette») e `restoreMergeDbUnreadable` («tag»).
Restano (somiglianti ma non sono la funzione): tutte le `tag…`/`writeTags…`/`tagBackup…`/`tagReason…`/`tagsNoWrite…`/`tagsFileWriteFailed`/`tagsAlsoInFile`/`tagsLibraryOnly` (tag dei file audio); `memoryTagBackups`, `memoryTagCopies`, `memoryClearTagCopies*` (copie dei file); `creditsLabel` «Etichetta» (casa discografica); `syncTagNew`/`syncTagUpdated` («Nuova/Aggiornata» = stato di una playlist, nome fuorviante: rinominare in `syncStateNew…` a margine); `recogSrcTags` «tag» (fonte di riconoscimento); `lcheckMissingTags*` (mancano dati nei tag del file); `restoreFromFile`/`confirmRestoreTitle` («dai tag del file»); `logGenresSub`, `mobileDataEnrichHint`; `jamHostTag`, `genreMixTag`, `queueSimilarTag` (nomi di «chip», non etichette).
Nota: `duplicatesKeepLabel`, `smartFieldTag` NON sono parenti di `tagsTitle`; `library_shortcuts_section.dart:91-92` e `create_flows.dart:42-48` (`createTagFlow`) sono i punti di codice che li usano.

##### Glossario proposto
| Concetto | Nome italiano scelto | Nomi da abbandonare | Inglese |
|---|---|---|---|
| Ciò che l'app ha fatto e finito | Registro (o «Storico lavori» [chiedere]) | «log» nei testi, Attività per le cose finite, «eventi» | Activity log |
| Lavori in corso | Attività | Centro Attività (già vietato) | Activity |
| Brani ascoltati | Cronologia | Registro, «Ultimi ascolti» come nome | History |
| File tecnico di diagnostica | File di diagnostica | Registro (Memoria), «log» | Diagnostics file |
| Brani che ho scaricato come file | Scaricati | Transferidas (pt), «Offline» per i file | Downloaded |
| Copia automatica per ascoltare senza rete | Offline | Scaricati | Offline |
| Artisti che seguo | Artisti seguiti | Novità (per gli artisti) | Followed artists |
| Dischi nuovi degli artisti | Nuove uscite | Novità | New releases |
| Novità dell'app | Novità della versione | — | What's new |
| Radio singola | Radio | Stazione (nei testi), «Le mie radio» come nome proprio | Station → «radio»/Radio |
| Radio che ho messo da parte | Radio salvate | Le mie radio | Saved radios |
| Radio per zona | Vicino a te | Vicino a me | Near you |
| Podcast che seguo | Podcast seguiti («Segui / Già seguito / Smetti di seguire») | Iscriviti / Iscritto, Non seguire più | Followed podcasts |
| Un episodio | Episodio | Puntata | Episode |
| Episodio non ascoltato | Non ascoltato | Da ascoltare, Non ascoltate | Not heard |
| Ordinamento | Ordina per (un solo foglio) | Ordine, Ordinamento nei titoli | Sort by |
| Tutti gli elementi | Tutti (elenchi); Tutto solo per il filtro neutro | mescolare i due | All |
| Cerca → sezioni | Musica · Podcast · Radio | — | Music · Podcasts · Radio |
| Eliminare per sempre | Elimina (con conferma) | Cancella, Togli, Rimuovi (già in glossario) | Delete |

##### Riepilogo area (copy)
1. Parità e chiavi morte oggi perfette (2611×6, 0 inutilizzate, 0 stringhe fisse): i problemi sono di **nomi** (Registro ×4, Radio/Stazione, Iscriviti/Segui, Ordina per ripetuti) e di **testi legati alla struttura** vecchia (stati vuoti di Podcast e Radio, classifica «italiana», `homeRadioLive`).
2. Etichette: 16 chiavi da cancellare con certezza, 5 dipendono da Q7; i falsi amici (tag dei file, casa discografica) restano.
3. Il test dei glossari vale solo per it/en: finché non si estende, i nomi scelti qui non sono protetti.

#### PARTE 2 — Schermata Registro

##### Cosa si registra oggi
Tabella `activity_log` (`lib/data/db/tables/system_data.dart:48`): `id`, `at` (ms), `kind`, `name` (titolo/nome), `done`, `total`, `failed` (0/1), `detail` (JSON libero). Scritto da `ActivityLogNotifier` (`lib/providers/activity_log_providers.dart`), tenuto **30 giorni** (`ActivityLogRepository.keep`, `prune` all'avvio e all'apertura), pagine da 50.
Tipi (`ActivityKind` + correzioni): download, trasferimento, importazione (una riga che si aggiorna N/M e poi diventa l'esito, con 7 esiti: completed/planned/rateLimited/network/toolMissing/toolOutdated/failing), scansione, arricchimento, completamento in background, secondo parere, doppioni, uscite, podcast, radio, generi riletti, paesi artisti, yt-dlp, backup automatico, brano sparito/sostituito, riproduzione non riuscita, offline; più le **correzioni** titolo/artista (con vecchio/nuovo e «Ripristina»).
Campi per riga: titolo e dettaglio **costruiti in lettura** da `logText()` (`activity_log_entry.dart:39`), chip numeriche, esito (non riuscito/fermato), eventuali istruzioni «Come risolvere» e «Dettaglio tecnico».
Volume al giorno: non ricavabile dal codice (dipende dall'uso; ipotesi). Si sa che i download finiti dello stesso giorno sono già accorpati in una riga (`groupLog`), che i lavori di fondo (podcast, radio, uscite, backup) scrivono una riga per giro e che la riproduzione non riuscita scrive una riga per brano (non ripete lo stesso consecutivo). Massimo teorico: 30 giorni × tutti i tipi, in pagine da 50.

##### Filtri e azioni oggi
- Barra: 6 chip con conteggio — Tutto, Download, Libreria, Arricchimento, Correzioni, Errori (`LogFilter`). Conteggi calcolati sul database, non solo sulle pagine caricate.
- Elenco per giorno con testata fissa («Oggi/Ieri/data» + «N voci»), riga = icona, titolo, dettaglio, chip, ora.
- Tocco: telefono = foglio di dettaglio o schermata dedicata (solo **secondo parere** e **completamento** hanno `_opener`); computer = pannello a destra (400 px) con «Come risolvere», «Dettaglio tecnico» (selezionabile), «Vedi i brani», «Segnala un problema» (con testo redatto).
- Azioni: «Ripristina» (correzioni), «Mostra/Nascondi i brani» (gruppo download), «Come risolvere», menu ⋮ → «Svuota registro» (svuota anche i download finiti del foglio), in cima «Ferma tutto» / «Annulla tutto» (sulle importazioni non finite), scheda «Da confermare (N)» (proposte di correzione) che apre `ProposalsScreen`, nota «Il registro tiene gli ultimi 30 giorni».
- Dove si entra oggi: icona nella testata di Home (`home_screen.dart:64`) e di Libreria (`library_island.dart:295`), voce del foglio Attività (`activity_sheet.dart:80`), «Registro» in Controllo libreria (F-1831). Dopo 256.8: dalle Impostazioni, più il foglio Attività e Controllo libreria.

##### Chi lo usa e a cosa serve
1. **Chi ha visto un download o un'importazione fallire**: vuole sapere *quale* brano, *perché*, e *cosa fare/riprovare*. Oggi: per le importazioni c'è causa + passi + «Dettaglio tecnico» (ma il «riprendi» è un'istruzione scritta, non un pulsante); per i **download singoli** c'è solo «Download non riuscito» + il titolo, senza causa né azione (`logText`, `ActivityKind.download`).
2. **Chi vuole sapere se il lavoro di fondo è avvenuto** (backup automatico, scansione, aggiornamento podcast/radio, arricchimento): oggi righe senza numeri («Podcast aggiornati», «Radio controllate» senza dettaglio, `plain(…, '')`).
3. **Chi corregge i metadati**: «Ripristina» delle correzioni (30 giorni) e proposte da confermare.
4. **Diagnostica tecnica**: sta altrove (`memoryLog`, «Esporta log», «Segnala un problema»); il Registro la richiama con «Dettaglio tecnico».

##### Cosa lo rende difficile da leggere (verificato)
- F-1853 · registro/filtri · le categorie non corrispondono ai lavori · `activity_log_providers.dart` `categoryOfKind`: `_ => library` (poi `logIcon` `_ =>` libreria) · trasferimento, importazione, podcast, radio, uscite, backup, riproduzione non riuscita, offline, yt-dlp finiscono tutti sotto «Libreria» con la stessa icona · chi cerca «cosa è andato storto» non trova per tipo · M/L/S · filtri per **esito** (Errori / Da fare / Tutto) e per **area** (Brani, Sistema, Online) con icona per tipo.
- F-1854 · registro/dati · un download fallito non ha causa, id del brano né azione · `ActivityLogRepository.add` salva solo `name`, `done/total`, `failed`; `logText` per `download` · non si può riprovare né aprire il brano; `ActivityItem` ha `DownloadRef` ma non viene scritto nel log · H/M/M · aggiungere nel JSON `detail` (nessuna migrazione dello schema: la colonna c'è) `trackId`/`ref`, `reason`, e un pulsante «Riprova»/«Apri brano»; righe vecchie senza campo restano come oggi (ipotesi: il servizio dei download espone la causa dell'errore, non verificato).
- F-1855 · registro/azioni · comandi di lavori in corso dentro un elenco di cose finite · `activity_log_screen.dart` (barra «Ferma tutto/Annulla tutto» solo se ci sono importazioni non finite) · stesso comando esiste nel foglio Attività; il Registro diventa metà storico metà pannello di controllo · M/L/S · spostare in Attività; nel Registro solo un rimando «N importazioni in corso».
- F-1856 · registro/proposte · «Da confermare» in cima mischia lavoro pendente e storico · `_Pending` (`activity_log_screen.dart`), `ProposalsScreen` · appare solo con filtro Tutto/Correzioni, sparisce con gli altri; non è una voce del registro · M/L/S · tenerlo come banner «da fare» sopra l'elenco (stato dedicato) o portarlo in Libreria › Controllo libreria.
- F-1857 · registro/righe · informazione sparsa e doppia · `LogEntryCard`: titolo + dettaglio + chip + ora in alto + stato in chip; l'etichetta di accessibilità ripete tutto; righe di fondo senza numeri · scansione lenta, 3 livelli di testo per riga · M/L/M · una riga = **esito + oggetto + causa breve + azione**; il resto nel dettaglio.
- F-1858 · registro/raggruppamento · si raggruppa per giorno e solo i download riusciti · `groupLog` (`activity_log_providers.dart`) · gli errori restano sparsi nel giorno; nessun raggruppamento per lavoro (es. «Importazione X: 3 errori») né per esito · M/M/M · i dati lo permettono già (kind, failed, `detail.key` degli import): sezioni «Da guardare» (errori e fermati, non risolti) / «Andato bene» per giorno; gruppo per lavoro dove esiste una chiave.
- F-1859 · registro/sovrapposizioni · sovrapposto a Cronologia, Attività, Controllo libreria · titoli vicini (F-1832); lavori «Doppioni cercati», «Secondo parere», «Generi riletti» sono anche in Controllo libreria; «Cronologia» (ascolti, tabella `play_history`) non c'entra con i lavori ma ha lo stesso aspetto a giorni · l'utente non sa dove guardare · M/L/S · una frase in testata («Cosa ha fatto l'app, finito negli ultimi 30 giorni»), nessun brano ascoltato nel Registro, Controllo libreria rimanda al Registro solo per l'esito del lavoro.

##### Cosa permettono i dati oggi (senza cambiare schema)
- Per giorno: sì (già). Per esito: sì (`failed`, `stopped`, `noAnswer` nel JSON). Per lavoro: solo per le importazioni (`detail.key`) e i download (per `kind`); gli altri lavori hanno una riga per esecuzione.
- Riprovare: oggi solo «Riprendi» di un'importazione in pausa (azione dal foglio Attività, non dal Registro) e «Ripristina» di una correzione. Per i download servirebbe aggiungere l'identificatore nel `detail` (F-1854). Aprire l'elemento: solo secondo parere e completamento; per correzioni/download il `trackId` non è salvato (la correzione ha vecchio/nuovo titolo ma non l'id del brano: ipotesi, `oldIdent/newIdent` sono nel `detail`).
- Ritenzione: 30 giorni fissi, nessuna impostazione; `clear()` toglie anche i download finiti dal foglio Attività.

##### Stati che il nuovo disegno deve coprire
1. Vuoto (primo avvio / appena svuotato) con spiegazione di cosa compare.
2. Caricamento della prima pagina e caricamento delle pagine successive (50 per volta); la lettura di una pagina dopo un filtro vuoto.
3. Errore di lettura del database (oggi nessuna gestione visibile: ipotesi, il notifier registra solo un `AppLog.w`).
4. Elenco con solo cose riuscite / con errori / tutto fermato.
5. Importazione in corso (riga che si aggiorna N/M), in pausa, annullata (riga rimossa).
6. Download singolo riuscito, accorpato (≥ 2 al giorno), fallito (causa + azione), fallito senza causa nota (righe vecchie).
7. Esito parziale: fermato, «nessuna fonte risponde», rallentato da YouTube.
8. Correzione riuscita (con «Ripristina»), con file non aggiornato (+ istruzioni), già ripristinata/ripristino fallito.
9. Proposte «Da confermare» presenti / assenti.
10. Filtro attivo senza risultati (`logNoMatch`) e filtro con risultati solo nelle pagine successive.
11. Dettaglio: telefono (foglio) e computer (pannello a destra, nessuna riga scelta = `logPickEntry`); azioni «Come risolvere», «Dettaglio tecnico», «Vedi i brani», «Segnala un problema».
12. Righe di tipo sconosciuto (scritte da una versione più nuova: mostrate come «scansione», `_kindOf`).
13. Svuota (conferma distruttiva, perde anche «Ripristina» delle correzioni) e nota sui 30 giorni.
14. Testo grande al 200 %, bersagli ≥ 48 dp, scuro/chiaro, con sfondo a immagine (testata trasparente con sfocatura: `_DayHeader`), TalkBack (una frase per riga).
15. Rotazione/larghezza: telefono / finestra larga (≥ `CcDims.wideBreakpoint`).

##### Riepilogo area (Registro)
1. Il Registro è già a giorni con filtri e pannello dettaglio; i problemi veri sono **nomi confusi** (F-1830/1831/1832), **categorie sbagliate** (F-1853) e **download senza causa né azione** (F-1854).
2. I dati permettono già raggruppare per esito e giorno e, aggiungendo campi nel JSON `detail` (nessuna migrazione), riprovare/aprire per i download.
3. Prima di fare i mockup: scegliere nome ([chiedere]) e se «Da confermare» e i comandi sulle importazioni escono dal Registro.

#### Da chiedere all'utente (riassunto)
Nome del Registro (e rinomina di `memoryLog` e `suggestionsClear`); pt-PT o pt-BR; «Vicino a te» o «Vicino a me»; unificare Offline/Scaricati; sorte di `smartFieldTag`/`syncTags`/`restoreMergeTags` (Q6/Q7); titolo della classifica mondiale (Q3); lente della Libreria (Q2).

Non verificato / ipotesi: volume di righe al giorno; se i download espongono già la causa dell'errore; testi delle traduzioni non italiane oltre ai campioni citati (confronto fatto su ~30 chiavi); uso reale di alcune chiavi `sync*` (letto da riga di codice, non eseguito).

### Funzioni a confronto

Base: commit 4cab5b0e, schema 31. Prove lette nel codice; «ipotesi» = non eseguito. Nessuna app avviata, nessun test lanciato.
Decisione dell'utente successiva alla richiesta: **Etichette tolte del tutto, tabelle eliminate (schema 32), nessuna conversione delle playlist intelligenti, i backup vecchi si importano senza problemi.** Chiude le domande 6 e 7.

#### Reperti (solo ciò che le parti non dicono già)

- F-1860 · Libreria · «Solo ciò che ho salvato» è falso in tre pagine: genere, playlist intelligente e album mostrano brani online · `lib/ui/screens/search/genre_screen.dart:97-111`, `lib/ui/screens/smart/smart_playlist_screen.dart:115-119`, `lib/ui/screens/library/album_detail_screen.dart:237-241` · `GenreScreen` è aperta solo da `library_genres_screen.dart:44`, non da Cerca, e mescola suggeriti (D-356, D-359); le altre due seguono D-756/D-757 e D-706 · il confine Cerca/Libreria si rompe dentro la Libreria · M/M/S · conflitto [chiedere] consiglio: genere = solo brani salvati; le altre due restano (una ha il suo interruttore, l'altra completa un album che si ha già)
- F-1861 · Playlist · Sul computer la barra laterale elenca solo le playlist normali · `lib/ui/shell/desktop_sidebar.dart:126,171` · legge solo `playlistsProvider`; Home conta normali + intelligenti (`home_blocks.dart:123`). Terzo elenco di playlist dopo quelli di F-1752 · tolto l'elenco di «Tutto», le intelligenti stanno solo dentro Libreria › Playlist; i due conteggi non coincidono · M/L/S · frammentazione: stessa fonte dati per barra laterale, Home e schermata Playlist
- F-1862 · Artisti · Due pulsanti vicini, «Artisti» e «Artisti seguiti», e le nuove uscite nascoste sotto il secondo · `library_shortcuts_section.dart:79-84`, `followed_artists_screen.dart:50-56`, `home_blocks.dart:186-194` · il pulsante dei seguiti sparisce con 0 seguiti; il blocco «Nuove uscite» di Home c'è solo se ci sono uscite · con «Artisti» nella griglia i due nomi si confondono · L/L/S · sovrapposizione [chiedere] consiglio: restano due (un seguito può non avere brani salvati), messi uno accanto all'altro
- F-1863 · Podcast · Il cuore su un episodio dice «1 brano nei preferiti», ma Preferiti non lo mostra · `episode_actions.dart:115-128`, `track_repository.dart:51-62`, `track_kinds.dart:56-62` · `favoritesAdded` è il testo dei brani; `isLibraryRow` ammette solo tipo 0 e tipo 2 salvato · oggi il cuore di un episodio non porta da nessuna parte: promessa falsa · M/L/S · conflitto: messaggio proprio («Episodio tra quelli che ti piacciono») che apre la nuova schermata; dati in F-1693 e F-1694
- F-1864 · Registro · Quattro storici di lavori separati: Registro, Secondo parere, Giro di arricchimento, Suggeriti di recente · `activity_log_screen.dart:83-92`, `library_check_screen.dart:102-110`, `suggestions_screen.dart:140` · Secondo parere e Giro si aprono già da una riga del Registro; Suggeriti solo dal player · ogni storico ha aspetto proprio: il nuovo Registro stonerebbe con le sue pagine figlie · M/L/M · frammentazione: Secondo parere e Giro diventano il dettaglio di una riga del Registro, stesso stile; Suggeriti resta nel player con il nome di F-1830
- F-1865 · Registro · D-1117 e il task 256.8 contano su un collegamento al Registro che non esiste · `library_check_screen.dart:102-110`, `docs/fasi/fase-256-impostazioni-pagine.md` (256.8, passo 5) · «restano i collegamenti […] dal Controllo libreria»: quel pulsante si chiama «Registro» ma apre Secondo parere (F-1831) · tolte le icone di Home e Libreria, dal Controllo non si arriva al Registro · M/L/S · conflitto: nella 256.8 il pulsante apra davvero il Registro, oppure si chiami «Secondo parere» e si corregga la frase di D-1117
- F-1866 · Cerca · Artisti seguiti vuoto apre una seconda schermata Cerca dentro la Libreria · `followed_artists_screen.dart:67` · `ShellNav.open(SearchScreen())` invece di `ShellNav.showSearch`; le due copie usano lo stesso controller e lo stesso `searchFocusProvider` (`search_screen.dart:41,168`). Il testo si svuota solo lasciando la scheda Cerca (`app_shell.dart:197`) · scheda sbagliata accesa, testo che passa da una copia all'altra; con tre sezioni peggiora. Vale anche per la lite (F-1702) · M/L/S · doppione: usare `ShellNav.showSearch` con la sezione Musica; nessun'altra copia di `SearchScreen`
- F-1867 · Cerca · Tre regole diverse per il paese · `chart_country_tile.dart:20-30` (`chartCountry`), `radio_providers.dart:40-45` (`radioCountry`), `podcast_discover_providers.dart:119-124,144` (podcast fissi sull'Italia) · Musica e Radio: automatico o scelto, in due posti diversi; Podcast: nessuna scelta · tre sezioni affiancate possono mostrare tre paesi senza dirlo · M/M/S · frammentazione [chiedere] consiglio: un paese unico per le classifiche di Musica e Podcast (`chartCountry`), la Radio tiene il suo perché va con la regione; il nome del paese sempre scritto nel titolo
- F-1868 · Radio · «Vicino a me» e «Le più ascoltate» possono scaricare due volte lo stesso elenco · `radio_providers.dart:48-63`, `radio_catalog.dart:61-88` · entrambe chiamano `catalog.country(paese)`; nessuna condivisione della richiesta in corso, quindi con copia assente o scaduta (7 giorni) partono due richieste da 3.000 stazioni, ad almeno 1 s l'una dall'altra · dati mobili e attesa doppi, solo con la regione già scelta (ipotesi: non misurato) · L/L/S · peso morto: tenere la richiesta in corso per paese nel catalogo
- F-1869 · Libreria · Il filtro «Tutti / Sul dispositivo / In streaming» è uno solo per tre schermate · `library_providers.dart:365-376`, `all_tracks_screen.dart:193,404` · `libraryFilterProvider` è globale e non si azzera lasciando la scheda (`app_shell.dart:193-204` azzera solo `trackQueryProvider`), contro D-392 · con Album e Artisti separate, il filtro messo in una nasconde voci nell'altra; l'ordine invece diventa per schermata (F-1758) · M/L/S · conflitto: filtro per schermata, azzerato uscendo come dice D-392
- F-1870 · Home · La riga Preferiti, Playlist, Radio ripete tre pulsanti della nuova griglia, con lo stesso componente · `home_blocks.dart:104-141`, `library_shortcuts.dart:130` · stesse tessere, stessi conteggi, stesse destinazioni · due porte uguali a un tocco di distanza; la scelta su «Radio» (domanda 8) va ripetuta in due posti · L/L/S · sovrapposizione [chiedere] consiglio: la riga resta (Home è la scorciatoia), ma apre le stesse schermate della Libreria; per Radio vale F-1712
- F-1871 · Etichette · Cosa serve per eliminare le tabelle senza rompere gli aggiornamenti e i backup · `app_database.dart:115-124` (passo `from < 7`), `duplicate_repository.dart:98-110`, `backup_db_reader.dart:47-48,78-79`, `backup_merge_tables.dart:69,101-126` · il passo 7 crea le due tabelle dalle classi che spariscono: quelle due righe vanno tolte e il passo 32 deve usare `DROP TABLE IF EXISTS` in SQL, prima `track_tags` poi `user_tags`. L'unione dei doppioni e «Unisci» scrivono nelle tabelle: senza modifica falliscono · aggiornamento, unione dei doppioni o ripristino bloccati · H/H/S · peso morto: prove di migrazione verso v32 da ogni schema che ha già una fixture (da v19 a v31) e da uno precedente al 7, più un backup vecchio con etichette in «Sostituisci» e in «Unisci»
- F-1872 · Etichette · Una regola `tag:` in un backup vecchio resta come testo libero · `rule_parser.dart:204-211`, `backup_merge_tables.dart:128-147` · campo sconosciuto → `RuleText` più avviso `unknownField`: nessun blocco, ma `-tag:x` prende tutta la libreria · rischio accettato dall'utente («mai usate»), da sapere · L/L/S · nessuna conversione; una prova che il backup entra e la playlist si apre, e una riga in `AppLog` se la regola contiene `tag:`
- F-1873 · Etichette · Con lo schema 32 non si torna indietro e cambia una regola delle fasi aperte · `app_database.dart:95` (blocco D-892), `docs/fasi/fase-256-impostazioni-pagine.md` («Criteri di fine fase», schema 31) · un database o un backup a schema 32 è rifiutato da 1.9.1 e 1.9.2 (tabella A di `part-data.md`); le fasi 243-258 controllano lo schema 31 · anticipare il lavoro prima della 258 fa fallire i loro criteri; il trasloco verso un'app vecchia si ferma · M/M/S · conflitto: passo 32 in una fase ≥ 259 e una riga nelle note di rilascio, come per la 1.9.2
- F-1874 · Documenti · Quattro righe dell'inventario non descrivono l'app · `docs/features.md` FE-019, FE-089, FE-128, § Copertura · FE-019: nessuna schermata monta `AppTrashTile` (F-1742) ma Copertura dice «tutte raggiungibili»; FE-089: descrive insieme la classifica (`OnlinePlaylistScreen`) e `GenreScreen`, che da Cerca non si apre; FE-128: la sezione Offline è nel foglio Attività (`activity_sheet.dart:67`), non nel Registro · piani fatti su righe sbagliate · L/L/S · correggerle nella fase di chiusura (qui ho aggiornato solo ciò che viene dal diff)

#### Prima → dopo: righe FE in ambito

| FE | Funzione oggi | Verdetto | Nota |
|---|---|---|---|
| FE-001 | Libreria a lenti con elenco | si ripensa | solo griglia di pulsanti + lente, stati di primo avvio e scansione (F-1741) |
| FE-002 | Ordina, griglia/lista, densità | si sposta in Playlist, Album, Artisti e le altre | un solo modello (F-1754); griglia e densità solo dove ci sono copertine |
| FE-003 | Isola della Libreria e menu ⋮ | si toglie | titolo, lavori in corso, lente e «+» nella testata; voci del ⋮: F-1743 [chiedere] |
| FE-004 | Tutti i brani | resta | ordine completo anche sul telefono; copre anche «Scaricati senza playlist» |
| FE-005 | Preferiti | resta | + ricerca e ordine completo; solo musica (F-1863) |
| FE-006 | Pagina album | resta | F-1860 |
| FE-007 | Pagina artista | resta | |
| FE-008 | Generi della libreria | si ripensa | + ricerca, ordine, stati giusti (F-1760); pagina del genere: F-1860 |
| FE-009 | Risultati di ricerca in Libreria | resta | aggiunge intelligenti, podcast, radio, generi (F-1746); domanda 2 |
| FE-010 | Sezione dei risultati | resta | |
| FE-011 | Cartelle musicali | si sposta in Impostazioni › Libreria | c'è già; resta «Aggiungi cartella» nello stato vuoto |
| FE-012 | Scansione e stato | resta | visibile nella griglia |
| FE-016 | Controllo libreria | si sposta in Impostazioni e Memoria | già lì; via l'ingresso dal ⋮ (F-1743) |
| FE-018 | Secondo parere | si unisce a FE-170 | come dettaglio di una riga (F-1864) |
| FE-019 | Cestino dell'app | si ripensa | oggi irraggiungibile (F-1742) [chiedere dove] |
| FE-026 | Cronologia ascolti | si ripensa | giorni, settimane, mesi, ricerca (F-1765..F-1769) |
| FE-035, FE-036 | Azioni di gruppo e menu del brano | resta | senza la voce Etichette |
| FE-038 | Scorciatoie della Libreria | si unisce a FE-001 | diventa la pagina |
| FE-044 | Brani suggeriti | resta | cambia solo «Svuota registro» (F-1830) |
| FE-072 | Playlist (da Home) | si ripensa | una sola schermata per Home e Libreria (F-1752) |
| FE-073, FE-074, FE-075, FE-078 | Dettaglio, aggiunta, playlist intelligente | resta | foglio «Ordina per» comune |
| FE-077, FE-288 | Regole e anteprima | resta | senza il filtro Etichette |
| FE-087 | Cerca | si ripensa | Musica · Podcast · Radio; risultati della musica invariati |
| FE-088 | Ricerche recenti | resta | solo Musica (F-1698) |
| FE-284 | Cronologia della ricerca in Libreria | resta | se resta la lente |
| FE-287, FE-091, FE-092, FE-276 | Risultati e ricerca intelligente | resta | «i risultati non cambiano» |
| FE-089 | Pagina di un genere | resta | la classifica resta in Cerca › Musica; la pagina mista è di FE-008 |
| FE-165 | Mix del genere | si ripensa | segue F-1860: si toglie se il genere mostra solo i salvati |
| FE-090 | Incolla un link | resta | apre sempre Musica |
| FE-100 | Paese delle classifiche | si ripensa | vale anche per i podcast (F-1867) |
| FE-112 | Nuove uscite | resta | stesso ingresso; in Cerca solo se scelto alla domanda 5 |
| FE-113 | Artisti seguiti | resta | + ricerca e ordine (F-1759, F-1862) |
| FE-125, FE-128 | Offline e la sua sezione | resta | la sezione è già in Attività |
| FE-141 | Radio | si ripensa | scoperta e ricerca in Cerca › Radio; salvate e riordino in Libreria › Radio |
| FE-142 | Paese e regione | si sposta in Cerca › Radio | si apre solo al tocco (F-1716) |
| FE-143 | Aggiungi stazione a mano | si sposta in Libreria › Radio | |
| FE-144, FE-145, FE-147 | Foglio, avviso dati, brano in onda | resta | «Cerca questo brano» apre Musica |
| FE-146 | Aggiornamento delle salvate | si sposta in Libreria › Radio | |
| FE-148 | Podcast | si ripensa | scoperta in Cerca › Podcast; seguiti ed episodi che piacciono in Libreria › Podcast |
| FE-149, FE-150, FE-152, FE-153 | Pagina, anteprima, azioni, eliminazione | resta | messaggio del cuore (F-1863) |
| FE-151 | Iscriviti | si ripensa | ricerca in Cerca › Podcast, indirizzo del feed in Libreria › Podcast |
| FE-154, FE-155, FE-156, FE-277, FE-278 | Pulizia, aggiornamento, YTM, background | resta | manutenzione con i seguiti (F-1710) |
| FE-157, FE-158, FE-159 | Home, Riprendi, blocchi | resta | Playlist e Radio cambiano destinazione (F-1870, domanda 8) |
| FE-160, FE-166 | Highlights e Statistiche | resta | Cronologia senza classifiche (F-1769) |
| FE-169 | Attività (foglio) | resta | prende i comandi delle importazioni (F-1855) |
| FE-170 | Registro | si ripensa | ingresso in Impostazioni già deciso (256.8) |
| FE-171 | Giro di arricchimento e proposte | si unisce a FE-170 | giro = dettaglio di riga; proposte = riquadro «Da confermare» (F-1856) |
| FE-206 | Tag dell'utente | si toglie | schema 32 |
| FE-207 | Brani di un tag | si toglie | |
| FE-208 | Assegna tag | si toglie | |
| FE-199, FE-200, FE-180, FE-203 | Backup, ripristino, sincronizzazione, trasloco | resta | backup vecchi leggibili; due liste vuote nella sync (F-1665) |
| FE-239 | Scorciatoie (computer) | resta | Ctrl+F e F5 da definire per Podcast e Radio |
| FE-244 | Android Auto | resta | nessuna modifica (F-1723) |
| FE-209, FE-210, FE-211, FE-129 | Tag dei file audio | resta | non sono le Etichette |

#### Decisioni esistenti superate o toccate

##### Superate del tutto
- D-1097 (Libreria rimandata) · è questo lavoro
- D-1005 (Libreria e Home senza cambi d'aspetto, fase 219) · per la Libreria: spariscono i filtri «Tutto, Playlist, Album, Artisti» fissi; per la Home vale ancora
- D-391, D-407, D-409 (isola della Libreria: forma, scorrimento, dettagli) · non c'è più un elenco né le schede; la riga Registro di D-409 era già caduta con D-1116
- D-358 (Cerca sparisce nella versione senza YouTube) · Podcast e Radio si scoprono solo in Cerca (F-1700) [chiedere conferma]
- D-370 (Radio: ordine delle sezioni) · la pagina si divide in due
- D-403 (Pagina Podcast unica) · iscritti in Libreria, classifiche e ricerca in Cerca; cade anche «classifica italiana»

##### Superate in parte
- D-26, D-28, D-53 (filtri e scorciatoie a blocchi, 9 blocchi) · resta la griglia a blocchi, cadono i filtri e il numero 9
- D-51 (Podcast, Radio e Tag sempre visibili) · cade solo Tag
- D-355 (Cerca solo online, ricerca della Libreria nella lente) · Cerca comprende ora Podcast e Radio; la parte sulla lente dipende dalla domanda 2
- D-382 (animazione della lente della Libreria) · la lente cambia posto
- D-396 (criteri di «Ordina per») · estesi a tutte le schermate della Libreria
- D-410 (niente «Numero di brani» per gli artisti) · contrasta con «completo» (F-1757) [chiedere]
- D-415 (Podcast si apre dalla Libreria, «Iscriviti/Iscritto») · la scoperta passa a Cerca; il verbo dipende da F-1838
- D-593 (Cerca senza testo: recenti sopra la griglia) · vale solo per Musica, dove si aggiunge altro
- D-365 (Registro: giorni, filtri, «Da confermare») · nuovo aspetto; filtri e riquadro da riconfermare nei mockup
- D-416, D-498 (mockup superfici-e-ricerca e coda-e-libreria) · non sono più specifica per Libreria, Podcast, Cerca vuota
- D-793, D-832, D-861 (Controllo libreria nel ⋮ della Libreria, un solo ingresso) · se il ⋮ sparisce (F-1743)
- D-356, D-359 (genere con suggeriti online) · solo se si accetta F-1860
- D-1117 (schede Memoria e Registro) · premessa errata sul collegamento dal Controllo (F-1865)

##### Superate dalla scelta sulle Etichette
- D-39 (limite dei nomi) · cade il limite 40 dei tag
- D-696 (menu dei brani in streaming) · via «etichette» dal menu
- D-137 (Casuale+ ovunque) · via le liste «tag»
- D-913 (Offline: pagine senza segno) · via la pagina «tag»
- D-554 (tabelle lette dal database del backup) · i tag non si leggono più; ascolti, playlist intelligenti e podcast sì
- D-397 (playlist intelligenti esistenti con gli stessi brani) · eccezione per le regole `tag:` (F-1872)
- D-393 (playlist esistenti aperte nell'editor senza migrazione) · stessa eccezione

##### Da rispettare: limitano le scelte aperte
- D-392 (lasciando una sezione si azzera tutto) · risponde alla domanda 4: riaprendo Cerca si riparte da Musica; «ultima sezione usata» la contraddirebbe
- D-1048 (cronologia della ricerca in Libreria) · cade solo se la lente sparisce
- D-596 (filtro Tutti / Sul dispositivo / In streaming) · va portato in Album e Artisti
- D-485 (Scaricati senza playlist) · resta, con «Ordina per» completo
- D-688 (scorrimento laterale oltre 100 voci) · vale anche per le schermate nuove e la Cronologia
- D-395, D-424 (ordine per playlist) · invariato
- D-739 (layout del computer fuori dal backup) · densità e griglia per schermata restano sul dispositivo
- D-738 (F5 ricarica Cerca) · da definire per Podcast e Radio
- D-387 (podcast da Apple e YouTube Music) · resta; nella lite solo Apple
- D-591, D-592, D-614 (top 20, fonti, paese delle classifiche) · restano; D-614 si estende ai podcast se si accetta F-1867
- D-892, D-1106 (blocco dei database più nuovi; backup vecchi leggibili) · D-892 scatta con lo schema 32; D-1106 è confermata dall'utente
- D-1103 (ricerca nelle Impostazioni trova «ordinamento») · destinazione da cambiare (F-1751)
- D-1108 (consumo in background) · classifiche podcast solo a sezione aperta

#### Non verificato
- Nessuna prova eseguita: F-1866, F-1868 e il salto della Cronologia sono dedotti dal codice.
- `decisioni.md` cercato per argomento, non letto tutto: una decisione con parole insolite può mancare.
- F-1695 (cuore degli episodi perso in «Unisci»): coerente con il codice letto, non eseguito.

## Esito

Stato reale per ogni reperto, scritto dalla fase 271 (fasi 259-269 in `../../storico/fasi/`, note di deviazione nel file di ciascuna). La fase 270 è in `../../storico/fasi/`: le sue righe sono state ricontrollate nel codice.

| F-NN | Fase | Stato | Note |
|---|---|---|---|
| Rete (test di caratterizzazione) | 259 | fatto | base misurata in `misure.md` |
| F-1598 | 263 | fatto | ripreso da giro-natale: ciò che stava solo in «Tutto» è nei pulsanti (263.2) |
| F-1599 | — | caduto | non serve più: con «Tutto» tolto non c’è una scheda da ricordare (F-1749) |
| F-1600 | 263 | fatto | ripreso da giro-natale: via `libraryAll` e i riferimenti a «Tutto» (263.7) |
| F-1601 | 263 | fatto | ripreso da giro-natale: la lente cerca in tutto il salvato, brani compresi (263.6) |
| F-1665 | 260 | fatto | liste `tags`/`tagged` vuote in uscita, ignorate in entrata (260.3) |
| F-1666 | 260 | fatto | liste `tags`/`tagged` vuote in uscita, ignorate in entrata (260.3) |
| F-1667 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1668 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1669 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1670 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1671 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1672 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1673 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1674 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1675 | — | caduto | come scritto: tabelle eliminate, nessuna conversione; valgono F-1871..F-1873 e le loro prove |
| F-1676 | 260 | fatto |  |
| F-1677 | 260 | fatto |  |
| F-1678 | — | caduto | senza lavoro: le regole `tag:` spariscono |
| F-1679 | 260 | fatto |  |
| F-1680 | 260 | fatto |  |
| F-1681 | 268 | fatto |  |
| F-1682 | 268 | fatto |  |
| F-1683 | 268 | fatto |  |
| F-1684 | 268 | fatto |  |
| F-1685 | 268 | fatto |  |
| F-1686 | 268 | verificato senza modifiche | la tabella degli ascolti non si limita (Statistiche usa i dati vecchi); la Cronologia legge a blocchi |
| F-1687 | 268 | fatto | «Svuota» e «Rimuovi» valgono su questo dispositivo e non tornano con la sincronizzazione (268.2) |
| F-1688 | — | verificato senza modifiche | il Registro è già limitato a 30 giorni |
| F-1689 | — | verificato senza modifiche | griglia e densità restano sul dispositivo (D-739) |
| F-1690 | 261 | fatto |  |
| F-1691 | 261 | fatto |  |
| F-1692 | 261 | fatto |  |
| F-1693 | 266 | fatto |  |
| F-1694 | 266 | fatto |  |
| F-1695 | 266 | fatto |  |
| F-1696 | — | rinviato | iscrizioni e radio salvate non si sincronizzano: fuori ambito, viaggiano nei backup |
| F-1697 | 266, 267 | verificato senza modifiche | le due letture dei salvati sono riusate, nessun dato cambia |
| F-1698 | 265 | fatto | ricerche recenti solo in Musica (265.2) |
| F-1700 | 265 | fatto | Cerca c’è anche senza YouTube, con Podcast e Radio |
| F-1701 | 265 | fatto | Cerca c’è anche senza YouTube, con Podcast e Radio |
| F-1702 | 265 | fatto | Cerca c’è anche senza YouTube, con Podcast e Radio |
| F-1703 | 265 | fatto |  |
| F-1704 | 265 | fatto |  |
| F-1705 | 265 | fatto |  |
| F-1706 | 266 | fatto |  |
| F-1707 | 266 | fatto |  |
| F-1708 | 266 | fatto |  |
| F-1709 | 266 | fatto |  |
| F-1710 | 266 | fatto |  |
| F-1711 | — | caduto | OPML: fuori richiesta |
| F-1712 | 267 | fatto |  |
| F-1713 | 267 | fatto | il nome; la regione resta una scelta a mano |
| F-1714 | 267 | fatto |  |
| F-1715 | 267 | fatto |  |
| F-1716 | 267 | fatto |  |
| F-1717 | 267 | fatto |  |
| F-1718 | — | caduto | lingue, registrazione, ascoltate di recente: fuori richiesta |
| F-1719 | 267 | fatto |  |
| F-1720 | 265 | fatto | riga «Sei offline» comune; la rete si legge solo su Android |
| F-1721 | 266 | fatto |  |
| F-1722 | 266 | fatto |  |
| F-1723 | 267 | verificato senza modifiche | Android Auto, widget e scorciatoie non toccati |
| F-1724 | 265 | fatto |  |
| F-1725 | 265 | fatto |  |
| F-1726 | 265 | fatto | idee 2 e 4; la 1 (top mondiale) e la 3 (nuove uscite) cadute |
| F-1727 | 265, 271 | fatto | codice (265.4) e righe FE (271.4); le decisioni superate le segna il task 271.5 |
| F-1740 | 263 | fatto |  |
| F-1741 | 263 | fatto |  |
| F-1742 | 264 | fatto | Cestino in Impostazioni › Libreria (264.7) |
| F-1743 | 263 | fatto |  |
| F-1744 | 263 | fatto |  |
| F-1745 | 263 | fatto |  |
| F-1746 | 263 | fatto |  |
| F-1747 | 263 | fatto |  |
| F-1748 | 263 | fatto |  |
| F-1749 | 263 | verificato senza modifiche | nessun ripristino della scheda, né ricarica o «in cima»: nulla da perdere |
| F-1750 | 263 | verificato senza modifiche | nessun ripristino della scheda, né ricarica o «in cima»: nulla da perdere |
| F-1751 | 263 | fatto |  |
| F-1752 | 263 | fatto |  |
| F-1753 | 263 | fatto |  |
| F-1754 | 261 | fatto |  |
| F-1755 | 261, 264 | fatto |  |
| F-1756 | 261, 264 | fatto |  |
| F-1757 | 261 | fatto |  |
| F-1758 | 261 | fatto |  |
| F-1759 | 264 | fatto |  |
| F-1760 | 264 | fatto |  |
| F-1761 | 264 | fatto | solo la pagina del genere; album e artista restano senza ordine né ricerca, per scelta |
| F-1762 | 263, 264 | fatto |  |
| F-1763 | 264 | fatto | gli accenti li ignora chi filtra; cronologia delle ricerche solo nella lente |
| F-1764 | — | verificato senza modifiche | informativo: le fasi 254 e 256 sono venute prima |
| F-1765 | 268 | fatto |  |
| F-1766 | 268 | fatto |  |
| F-1767 | 268 | fatto |  |
| F-1768 | 268 | fatto |  |
| F-1769 | 268 | fatto | la Cronologia non ha classifiche: restano a Statistiche |
| F-1770 | 263 | fatto |  |
| F-1780 | 262 | fatto |  |
| F-1781 | 262 | fatto |  |
| F-1782 | 262–268 | fatto | campo comune sotto il titolo (`PageSearchBar`) |
| F-1783 | 262 | fatto | guardia: 270.3 |
| F-1784 | — | caduto | una riga comune per gli elenchi non-brano non si fa |
| F-1785 | 262, 270 | fatto | altezze con `rowExtentOf`/`trackRowExtentOf`, nessun `itemExtent` numerico; l’ora della Cronologia al 200 % non si taglia più (270.18) |
| F-1786 | 262 | fatto | ricontrollo: 270.6 |
| F-1787 | 262 | fatto | ricontrollo: 270.6 |
| F-1788 | 262 | fatto | ricontrollo: 270.6 |
| F-1789 | 266 | fatto | griglia a sliver, 10 voci per volta |
| F-1790 | 270 | fatto | «Nuove uscite» a sliver pigri (270.2) |
| F-1791 | 262, 270 | fatto | `AsyncBody`/`SliverAsyncBody` con «Riprova» sulle schermate-elenco; fogli, tessere e Statistiche non sono elenchi e restano com’erano |
| F-1792 | 263, 270 | fatto | la lente mostra anteprime, la pagina intera di un tipo è pigra |
| F-1793 | 262 | fatto |  |
| F-1794 | 262 | fatto |  |
| F-1795 | 262 | fatto |  |
| F-1796 | 261, 264 | fatto | un solo «Ordina per» su una riga |
| F-1797 | 268 | fatto |  |
| F-1798 | 269 | fatto |  |
| F-1799 | 263 | fatto | è la schermata «Playlist» comune, aperta anche dalla Home |
| F-1800 | 268 | fatto |  |
| F-1801 | 262 | fatto |  |
| F-1830 | 269 | fatto |  |
| F-1831 | 256 | fatto | task 256.8, prima di questo refactor |
| F-1832 | 269, 270 | fatto | Attività, Registro, Cronologia; un’unità sola, «voci» |
| F-1833 | 260 | fatto |  |
| F-1834 | 260 | fatto |  |
| F-1835 | 270 | fatto | «radio» e «Radio salvate» nelle 6 lingue (270.8) |
| F-1836 | 270 | fatto | frasi riscritte senza il nome della sezione dentro |
| F-1837 | 267, 270 | fatto | «Vicino a me», diverso dal consiglio del piano, per scelta dell’utente; stesso senso nelle altre lingue |
| F-1838 | 266, 270 | fatto | «Segui» ovunque per i podcast (i nomi delle chiavi `podcastSubscribe*` restano); «Elimina podcast» solo per la cancellazione |
| F-1839 | 270 | fatto | «episodi», participi al maschile; «puntate» resta solo fra le parole di ricerca delle Impostazioni |
| F-1840 | 265–267 | fatto |  |
| F-1841 | 265–267 | fatto |  |
| F-1842 | 263, 270 | fatto | `arb_unused.py`: 0 chiavi inutilizzate |
| F-1843 | 261 | parziale | un solo foglio «Ordina per», ma `sortAdded` e `sortAddedRecently` restano due chiavi con lo stesso testo (in `prossimi-lavori.md`) |
| F-1844 | 270 | fatto | «Tutti» per gli elenchi, fr «Tous»; `libraryAll`, `logFilterAll`, `podcastGenreAll` non ci sono più |
| F-1845 | 265 | parziale | le tre sezioni hanno il loro campo; i suggerimenti sono quelli di prima (in `prossimi-lavori.md`) |
| F-1846 | 270 | fatto | `dayLabel` comune a Registro e Cronologia; niente «Questa settimana»: si raggruppa per giorno |
| F-1847 | 270 | parziale | i sei messaggi dicono cosa fare; `error_shape_test` guarda ancora solo i messaggi fino a 3 parole (in `prossimi-lavori.md`) |
| F-1848 | 270 | parziale | divieti per lingua in `glossary_test`; scelta pt-PT o pt-BR rinviata |
| F-1849 | 269 | fatto |  |
| F-1850 | 270 | parziale | `logReleasesSub` corretto; sulla riga di un artista seguito `followedNoNews` dice ancora «Nessuna novità» (in `prossimi-lavori.md`) |
| F-1851 | 270 | verificato senza modifiche | nessun cambio di nome; «Offline» e «Scaricati» restano due cose, la regola va nel glossario |
| F-1852 | 267, 270 | fatto | divieti in `glossary_test` per tutte e 6 le lingue (la parte Radio è di 267.7) |
| F-1853 | 269 | fatto |  |
| F-1854 | 269 | fatto |  |
| F-1855 | 269 | fatto |  |
| F-1856 | 269 | fatto |  |
| F-1857 | 269 | fatto |  |
| F-1858 | 269 | fatto |  |
| F-1859 | 269 | fatto |  |
| F-1860 | 264 | fatto | il genere mostra solo i salvati; playlist intelligente e album restano come sono (D-756, D-757, D-706) |
| F-1861 | 263 | fatto |  |
| F-1862 | — | verificato senza modifiche | i due pulsanti «Artisti» e «Artisti seguiti» restano, vicini |
| F-1863 | 266 | fatto |  |
| F-1864 | 269 | fatto |  |
| F-1865 | 256 | fatto | task 256.8 |
| F-1866 | 265 | fatto |  |
| F-1867 | 265–267 | fatto |  |
| F-1868 | 267 | fatto |  |
| F-1869 | 263 | fatto |  |
| F-1870 | 263, 267 | fatto | la riga della Home resta e apre le stesse schermate della Libreria |
| F-1871 | 260 | fatto |  |
| F-1872 | 260 | fatto |  |
| F-1873 | 260 | fatto |  |
| F-1874 | 270 | fatto | FE-019, FE-089, FE-128 e «Copertura» (270.10) |

**Dati salvati toccati** (stato finale): schema 32 (tabelle `user_tags` e `track_tags` eliminate); preferenze nuove `listSorts` (261) e `podcastChartCountry` (266), `chartCountry` e `radioCountry` esistevano già; `detail` del Registro con campi nuovi, senza schema nuovo.
