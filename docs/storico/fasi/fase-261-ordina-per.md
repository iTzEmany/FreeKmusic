# Fase 261 — «Ordina per»: un tipo, un foglio, una scelta per schermata

## Obiettivo
Un solo tipo di ordinamento e un solo foglio «Ordina per» con il verso, con le opzioni giuste per ogni contenuto. Ogni schermata ricorda la sua scelta, che si sincronizza tra i dispositivi e parte da quella di oggi.

## Riferimenti
Chiude F-1690, F-1691, F-1692, F-1754, F-1757, F-1758. Prepara F-1755, F-1756, F-1796 (collegati dalla 264), l'ordine di Podcast (266) e Radio (267).
Piano: `../../refactor/libreria-e-ricerca/analisi.md` (tabella D delle opzioni, «Rete» n. 2).
Decisioni: «“Ordina per” unico (libreria-e-ricerca)» (sostituisce D-410, estende D-396), «Mockup: Libreria (libreria-e-ricerca)».
Mockup: `../mockups/libreria-e-ricerca/libreria.html`, foglio «Ordina per» e riga col conteggio (`.sortbar`).
Codice: `lib/data/repositories/library_entries.dart` (`LibrarySort`, `buildLibraryEntries`), `lib/ui/screens/playlists/playlist_order.dart` (`PlaylistSort`, `PlaylistOrder`), `lib/data/repositories/track_repository.dart` (`SortOption`, `_orderFor`, `_orderSql`), `lib/data/repositories/library_queries.dart` (`AlbumSort`), `lib/data/repositories/smart_playlist_repository.dart` (`SmartSort`), `lib/ui/widgets/sort_sheet.dart` (`showSortSheet`), `lib/data/settings/app_settings.dart`, `pref_keys.dart`, `lib/data/settings/codecs/library_codec.dart`, `lib/data/sync/settings_sync.dart`, `lib/ui/screens/share/sync_setting_labels.dart`. **Ricontrolla i numeri di riga.**
Regole: file ≤ 600 righe, `build` ≤ 150; errori con `AppLog`; testi nelle 6 lingue; bersagli ≥ 48 dp; testo al 200 %.
**Invariato**: a parità di dati e di scelta, l'ordine mostrato è lo stesso di oggi; album e artista aperti tengono il loro ordine; Android Auto non cambia; `playlistSorts` (una scelta per playlist, non sincronizzata) resta com'è.

**Opzioni per contenuto** (l'unica tabella: il codice la copia in una mappa e il test la confronta)

| Schermata (`ListScreen`) | Criteri, nell'ordine del foglio | Parte da |
|---|---|---|
| `playlists` | titolo, aggiunta, ascolto recente, più ascoltate, durata, numero di brani | `librarySort` |
| `albums` | titolo, artista, anno, aggiunta, ascolto recente, più ascoltati, durata, numero di brani | `librarySort` |
| `artists` | nome, aggiunta, ascolto recente, più ascoltati, durata, numero di album, numero di brani | `librarySort` |
| `tracks`, `downloaded`, `genre` | predefinito, titolo, artista, album, anno, aggiunta, ascolto recente, più ascoltati, durata | ordine di oggi |
| `favorites` | come i brani, più «aggiunti ai preferiti» | ordine di oggi |
| `followed` | nome, seguiti da poco | ordine di oggi |
| `genres` | nome, numero di brani | numero di brani |
| `podcasts` | nome, ultimo episodio | nome |
| `radios` | personale, nome, aggiunta | personale |

`genre` è una sola chiave per tutte le pagine di genere.

## Task
- [x] 261.1 Il tipo unico (F-1754, F-1757)
  - File: nuovo `lib/data/sort_spec.dart`, nuovo `test/data/sort_spec_test.dart`; `library_entries.dart`, `playlist_order.dart`, `library_queries.dart`, `lib/providers/library_providers.dart` (`AlbumSortNotifier`), `test/data/library_entries_test.dart`, `test/data/library_sort_characterization_test.dart`, `test/ui/playlist_sort_test.dart`.
  - Passi: 1) `enum SortKey {personal, title, artist, album, year, added, recent, plays, duration, trackCount, albumCount, favorited, followed, lastEpisode}` e `SortSpec(key, ascending)` con `encode()` «criterio:asc|desc», lo stesso formato di `PlaylistOrder`; 2) `SortSpec.parse` accetta anche `alpha` (= `title`) e torna nullo su un valore sconosciuto, senza eccezioni; `personal` vale «Ordine personale» per playlist e radio e «Predefinito» per i brani; 3) `ListScreen` con i suoi criteri (tabella sopra); 4) spariscono `LibrarySort`, `PlaylistSort`, `AlbumSort`; gli artisti si ordinano anche per numero di brani e di album; 5) `SmartSort` resta come **formato salvato** nella colonna `smart_playlists.sort`, con una sola funzione che lo traduce in `SortSpec`: cambiarne i nomi vorrebbe dire migrare dati e backup.
  - Comando mirato: `flutter test test/data/sort_spec_test.dart test/data/library_entries_test.dart test/data/library_sort_characterization_test.dart test/ui/playlist_sort_test.dart test/data/library_queries_test.dart`
  - Fatto quando: le attese dei test di oggi su ordine, pareggi e valori mancanti in fondo non sono cambiate.
- [x] 261.2 Brani: criteri nuovi e verso (F-1756)
  - File: `lib/data/repositories/track_repository.dart`, `lib/providers/library_providers.dart` (`TrackQuery`), `lib/ui/widgets/track_table.dart` (`sortOption`, `tableSortOf`), `lib/ui/screens/library/all_tracks_screen.dart`, `lib/ui/screens/playlists/export_dialog.dart`, `lib/services/audio/media_browse_tree.dart`, `lib/ui/screens/home/home_blocks.dart`, `test/data/track_repository_test.dart`.
  - Passi: 1) `SortOption` è sostituito da `SortSpec`; per i 7 criteri di oggi l'SQL **non cambia**; 2) si aggiungono `recent`, `plays` e `favorited` (`favoritedAt`), con i valori mancanti sempre in fondo nei due versi e il titolo a spareggio; 3) il verso passa nella query invece di rovesciare la lista; 4) chi usa un ordine fisso (Android Auto, esportazione, Home) lo passa come oggi. `track_repository.dart` è già vicino a 600 righe: l'SQL dell'ordine va in un nuovo `lib/data/repositories/track_order_sql.dart`.
  - Comando mirato: `flutter test test/data/track_repository_test.dart test/ui/all_tracks_screen_test.dart test/data/performance_stats_test.dart` + `flutter analyze`
  - Fatto quando: per ogni criterio di oggi la sequenza di id è identica a prima nei due versi, salvo i valori mancanti che ora restano in fondo anche al contrario (scritto nel test).
- [x] 261.3 La mappa per schermata e il passaggio dalla scelta vecchia (F-1690, F-1691, F-1758) — **revisione con modello forte** (preferenze, backup)
  - File: `app_settings.dart`, `pref_keys.dart`, `library_codec.dart`, nuovo `lib/providers/list_sort_providers.dart` (`listSortProvider(ListScreen)`), nuovo `test/data/sort_map_migration_test.dart`, `test/data/settings_keys_classification_test.dart`, `settings_roundtrip_test.dart`, `settings_defaults_test.dart`, `settings_prefs_fixture_test.dart`, `settings_write_count_test.dart`, `test/support/settings_fixture.dart`.
  - Passi: 1) chiave nuova `listSorts`: mappa `ListScreen.name` → «criterio:asc|desc», con le sole schermate cambiate; 2) **lettura**: se una schermata manca vale la colonna «Parte da»; per `playlists`, `albums` e `artists` è la coppia `librarySort`/`librarySortAscending` di oggi (un criterio che il contenuto non ha, per esempio artista per le playlist, ricade come oggi su nome A-Z); nessuna scrittura all'avvio; 3) **scrittura**: cambiare l'ordine di una di quelle tre scrive anche le due chiavi vecchie, tranne per `albumCount` che la 1.9.2 non conosce; così chi torna indietro o sincronizza con la 1.9.2 ritrova l'ultima scelta; la prima volta che si scrive una delle tre si fissano nella mappa anche le altre due, altrimenti cambierebbero con lei; 4) schermata o criterio sconosciuto: si scarta quella voce sola, con una riga `AppLog`; 5) la chiave entra in backup e sincronizzazione (`kSyncedKeys`).
  - Comando mirato: `flutter test test/data/sort_map_migration_test.dart test/data/settings_keys_classification_test.dart test/data/settings_roundtrip_test.dart test/data/settings_defaults_test.dart test/data/settings_prefs_fixture_test.dart test/data/settings_write_count_test.dart test/services/backup`
  - Fatto quando: dalle preferenze `1.9.0*.json` ogni schermata mostra l'ordine di prima; cambiare gli album non cambia le playlist (si ribalta la prova di 259.3); chiuso e riaperto, l'ordine resta; aprire una schermata non scrive nulla.
- [x] 261.4 Sincronizzazione della mappa (F-1692) — **revisione con modello forte** (formato di rete)
  - File: `lib/data/sync/settings_sync.dart`, `lib/ui/screens/share/sync_setting_labels.dart`, nuovo `test/data/sync/sort_map_sync_test.dart`, `test/data/sync/settings_sync_test.dart`.
  - Passi: 1) `listSorts` viaggia come **un solo testo** con le chiavi in ordine alfabetico, così due mappe uguali danno testi uguali; una riga sola nell'anteprima: «Ordine degli elenchi»; 2) applicando si uniscono per schermata: vale quella in arrivo, le schermate che l'altro non ha restano; 3) se l'altro dispositivo manda `listSorts`, la riga di `librarySort` non si mostra né si applica; 4) se non la manda (1.9.2 o prima), `librarySort` in arrivo vale per `playlists`, `albums` e `artists`, come oggi; 5) le impostazioni non hanno una data: **sceglie l'utente** nell'anteprima, come per ogni altra impostazione («vince l'ultimo» in «Rete» n. 2 non vale).
  - Comando mirato: `flutter test test/data/sync/sort_map_sync_test.dart test/data/sync/settings_sync_test.dart test/services/share`
  - Fatto quando: nuovo↔nuovo, nuovo↔1.9.2 nei due versi e un testo rovinato passano senza errore; dopo una sincronizzazione accettata la seconda anteprima è vuota.
- [x] 261.5 Il foglio unico e la riga col conteggio
  - File: `lib/ui/widgets/sort_sheet.dart`, nuovo `lib/ui/widgets/sort_bar.dart` (`SortBar`), `lib/ui/screens/library/library_screen.dart`, `library_toolbar.dart`, `library_list.dart`, `library_grid.dart`, `lib/ui/screens/playlists/playlist_detail_screen.dart`, `test/ui/sort_sheet_test.dart`, `test/ui/library_screen_test.dart`, `test/providers/library_entries_provider_test.dart`.
  - Passi: 1) il foglio prende `ListScreen` (o l'elenco dei criteri per una playlist aperta) e la scelta attuale; toccare il criterio scelto ne cambia il verso, come oggi; 2) il verso si legge a parole: «A-Z»/«Z-A», «Prima i più recenti»/«Prima i meno recenti», «Dal più alto»/«Dal più basso»; 3) `SortBar`: a sinistra «N album», a destra «Ordina per **Titolo A-Z**», bersaglio 48; al 200 % va su due righe; un solo nodo per lo screen reader con criterio e verso; 4) si collegano le tre schede della Libreria, ognuna con la sua scelta, e il dettaglio playlist; dove l'elenco è misto («Tutto») vale la scelta di `playlists`, finché la 263 lo toglie; 5) la voce «ordinamento» nella ricerca delle Impostazioni (257.5) continua ad aprire la Libreria: la frase che spiega dove si cambia la aggiunge 263.8.
  - Comando mirato: `flutter gen-l10n && flutter test test/ui/sort_sheet_test.dart test/ui/library_screen_test.dart test/providers/library_entries_provider_test.dart test/ui/playlist_sort_test.dart test/ui/text_scale_2x_test.dart test/l10n`
  - Fatto quando: stessi tocchi di oggi per cambiare ordine; nessun altro foglio di ordinamento per playlist, album e artisti. Preferiti, Tutti i brani, Scaricati, Genere, Generi e Seguiti li collega la 264; Podcast la 266; Radio la 267.

## Criteri di fine fase
- `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`.
- `grep -rnE "\b(LibrarySort|PlaylistSort|AlbumSort|SortOption)\b" lib test` vuoto.
- `flutter test test/data test/data/sync test/services/backup test/services/share`; `flutter test test/ui/flows` con gli stessi tocchi.
- `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `python3 scripts/arb_unused.py`.
- `flutter test test/ui/a11y_guidelines_test.dart test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart`.
- `docs/architettura/libreria-e-dati.md` e `sync-backup-jam.md` aggiornati (mappa, chiavi vecchie ancora scritte per una versione); `python3 scripts/check_docs_links.py`; CI verde.

## Tocca a te
Cambia l'ordine degli album sul telefono e controlla che quello delle playlist sia rimasto uguale.

## Note di deviazione
- 261.2: artista e album mancanti non sono «in fondo» in A-Z: SQLite li mette primi, come prima (in Z-A vanno in fondo). Vale oggi: restano in fondo al contrario solo anno, aggiunta e durata; i tre criteri nuovi li hanno in fondo nei due versi.
- 261.2: nella tabella dei brani (finestra larga) la freccia «crescente» di «Durata» indica ancora il verso di partenza (più lunghi prima), come prima.
- 261.1: il foglio della Libreria tiene i criteri di oggi (`libraryKeys`, senza «numero di album» né «numero di brani» per gli artisti); `ListScreen.keys` lo collega la 261.5.
- 261.1: in `menus_characterization_test` cambiano i valori interni del menu dei Preferiti (nomi del nuovo tipo), non voci né ordine.
- 261.3: nella mappa, accanto alle voci, `librarySort` segna la coppia vecchia con cui sono state scritte: se la coppia di oggi è diversa (cambiata da una 1.9.2, anche passando dal suo backup) le tre voci della Libreria si ignorano; senza segno valgono. Il segno non viaggia in sync. Schermate sconosciute restano salvate; una voce illeggibile di una delle tre si sostituisce al primo blocco. Un backup con la coppia senza verso toglie il verso locale; senza `listSorts` toglie le tre voci. «Unisci» unisce la mappa per schermata, vince il backup.
- 261.3: la Libreria legge e scrive già la scelta di ogni scheda (`listSortProvider`). Il foglio di oggi mostra solo i criteri che la schermata ha: «Playlist» e «Tutto» perdono «Artista» e «Anno»; «Tutto» segue `playlists` anche con una vecchia scelta «artista». Due test di `library_screen_test.dart` e quello di F-1758 sono ribaltati di conseguenza.
- 261.4: `listSorts` porta sempre le tre schede della Libreria: la sua presenza distingue un dispositivo nuovo da uno vecchio. La riga dell'anteprima elenca le schermate che cambierebbero. Accettando, la coppia vecchia prende la prima delle tre cambiata (playlist, album, artisti; mai «numero di album»). La coppia di una 1.9.x è una riga sola (criterio e verso; verso non mandato = quello del criterio) e toglie le tre voci. Dopo «Unisci» di Trasloco si rileggono le impostazioni (`reloadAfterMerge`).
- 261.5: il foglio segue il mockup (pallini a sinistra, verso in fondo), con il verso scritto a parole al posto di «Crescente»/«Decrescente»; il criterio scelto, toccato di nuovo, cambia verso e chiude (prima restava com'era). «Anno» si legge «Prima i più recenti»/«Prima i meno recenti», non «dal più vecchio» come nel mockup.
- 261.5: la riga della Libreria tiene il tasto elenco/griglia e la densità. Il verso si scrive sempre per A-Z/Z-A, per date e numeri solo se non è quello di partenza (lo screen reader lo dice sempre): la scelta di partenza sta su una riga a 360 dp. Quando non sta (verso lungo, testo al 150-200 %) conteggio e tasto vanno su due righe; l'isola ne misura l'altezza.
- 261.5: il dettaglio playlist apre il foglio dal menu come prima, senza riga col conteggio. `libraryKeys` resta: serve a leggere la vecchia `librarySort` (preferenze e sync).
- 261.5: a testo grande i due blocchi del verso si impilano se una parola non sta in metà foglio (`SegmentedBlocks`, vale per ogni coppia di blocchi).
- Prova sul Redmi (26/12, insieme alla 262): Playlist «Titolo A-Z», Album «Anno», Artisti «Numero di album» restano ognuno il suo anche dopo la chiusura forzata; testo provato fino a 1,84 (il telefono non permette 2,0). Confronto col mockup: maniglia, binario del verso e icona corretti nella 262.
