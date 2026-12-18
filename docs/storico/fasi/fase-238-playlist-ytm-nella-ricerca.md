# Fase 238 — Playlist YTM nella ricerca

## Obiettivo
Fra i risultati della ricerca online compare una riga orizzontale «Playlist» (playlist pubblicate dagli utenti di YouTube Music); il tocco apre la pagina della playlist online esistente. Solo flavor `full`. Se il filtro di InnerTube non funziona dal vivo la fase si ferma e si riporta.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1522). Closes F-1522.
Decisioni: «Playlist YTM nella ricerca (giro-dicembre)», D-401 (righe orizzontali), D-510 (pagina playlist online), D-866 (online solo con Invio), RNF-02 (budget richieste).
Codice: `lib/services/online/catalog/innertube_client.dart:33, 99` (`searchMusic`, filtri), `ytm_catalog.dart:48-118` (`artistsFilter`, `albumsFilter` con il commento :50-52 sulla prova dal vivo, `searchAlbums`, `searchArtists`), `ytm_album_parser.dart` (modello), `smart_search.dart:288-330` (`_openRows`, `rowsLimiter`), `smart_search_state.dart:42, 75`, `direct_search_service.dart:30`, `online_results.dart:109-115, 243-275`, `OnlineCollectionRef.youtubeListing`, `yt_dlp_process_service.dart:324`. Area: `../architettura/online.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/liste.html` (riga «Playlist» fra i risultati).

## Task
- [x] 238.1 Prova dal vivo del filtro InnerTube (F-1522)
  - File: nessuno di prodotto; si registra qui sotto l'esito. Il candidato è `EgeKAQQoA` + `EABqChAEEAMQCRAFEAo%3D` (ytmusicapi, «community playlists»), **non verificato**.
  - Passi: 1) con il client InnerTube del progetto (stessa richiesta di `searchAlbums`) provare il filtro con 2-3 query (un artista, un genere, «lofi»); 2) salvare una risposta reale ridotta in `test/fixtures/innertube/ytm_playlists.json`; 3) **annotare qui comando, uscita (poche righe) e data**; 4) se non arrivano playlist di utenti: **fermarsi e riportare all'utente**, non inventare un valore.
  - Comando mirato: lo script o il comando usato per la prova (da scrivere qui) + `flutter analyze`
  - Fatto quando: in «Note di deviazione» ci sono comando, uscita e data della prova, e l'esito (funziona / non funziona).
- [x] 238.2 Parser e fixture (F-1522)
  - File: nuovo `lib/services/online/catalog/ytm_playlist_parser.dart` (modello `ytm_album_parser.dart`: `browseId` `VL<id>` → `https://www.youtube.com/playlist?list=<id>`), `ytm_catalog.dart` (`playlistsFilter` con il commento di prova dal vivo, `searchPlaylists`), test nuovo `test/services/online/ytm_playlist_parser_test.dart`.
  - Passi: 1) risultato con titolo, autore, numero di brani se presente, miniatura, URL; 2) risposta vuota o con forma diversa: lista vuota e `AppLog.w`, mai eccezione verso la UI; 3) test con la fixture di 238.1.
  - Comando mirato: `flutter test test/services/online/ytm_playlist_parser_test.dart` + `flutter analyze`
  - Fatto quando: il parser estrae gli elementi della fixture e dà lista vuota su input vuoto o danneggiato.
- [x] 238.3 Riga «Playlist» e budget (F-1522)
  - File: `smart_search.dart:288-330`, `smart_search_state.dart:42, 75` (`playlists`), `online_results.dart` (riga orizzontale, solo se `kEnableYoutube`), ARB («Playlist» nelle 6 lingue); test `test/services/online/search/smart_search_test.dart`, `test/ui/online_results_test.dart`.
  - Passi: 1) la richiesta si aggiunge alle altre solo nel flavor `full`; 2) +1 richiesta nel budget (`rowsLimiter` costo 3 invece di 2: aggiornare il test del budget); 3) riga orizzontale come quelle di artisti e album, scheda con titolo e autore, bersaglio ≥ 48dp; 4) nel flavor `lite` la riga non c'è e non parte nessuna richiesta.
  - Comando mirato: `flutter test test/services/online/search/smart_search_test.dart test/ui/online_results_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: i test mostrano la riga con i risultati finti, il budget a +1 richiesta e l'assenza nel `lite`.
- [x] 238.4 Tocco e pagina della playlist (F-1522)
  - File: la scheda della riga, `OnlineCollectionRef.youtubeListing(url)` già esistente; test `test/ui/online_results_test.dart`.
  - Passi: 1) il tocco apre `OnlinePlaylistScreen` con l'URL; 2) errore del caricamento: messaggio che dice cosa fare (riprovare), come per le altre playlist online (elenco via yt-dlp, 500 brani in ~25 s: nessuna promessa di velocità nel testo).
  - Comando mirato: `flutter test test/ui/online_results_test.dart test/ui/online_playlist_screen_test.dart` + `flutter analyze`
  - Fatto quando: il test verifica che il tocco naviga con il riferimento atteso.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Prova dal vivo registrata; guardie di 230 verdi; CI verde (flavor `full` e `lite`).

## Tocca a te
Facoltativo sul Redmi (flavor `full`): cercare un genere o un artista e aprire una playlist trovata.

## Note di deviazione
- **238.1, prova dal vivo (2026-12-18, esito: funziona con un valore diverso).** Richiesta: `POST https://music.youtube.com/youtubei/v1/search?prettyPrint=false`, client `WEB_REMIX` versione `1.20250101.01.00`, `hl=en`, corpo `{query, params}` come `searchAlbums`, con e senza `X-Goog-FieldMask` di `artistsMask`.
  - Il candidato del piano `EgeKAQQoAEABqChAEEAMQCRAFEAo%3D` **non funziona**: risposta 200 ma lista mista (brani e video, 31 righe, nessun `VL…`) per «lofi».
  - Funziona `EgeKAQQoAEABagwQDhAKEAMQBRAJEAQ%3D` (`playlistsFilter`): «lofi», «jazz», «daft punk» danno ciascuno 20 righe, tutte `MUSIC_PAGE_TYPE_PLAYLIST` con `browseId` `VLPL…` (es. «Japanese Lofi for Coding…», autore «Sorameji Lofi», «56K views»); sono playlist di utenti. Mancano il numero di brani (solo le visualizzazioni): la scheda mostra titolo e autore.
  - Fixture: `test/fixtures/innertube/ytm_playlists.json` (6 righe, risposta mascherata, miniature ridotte a 2).
  - Comando: `curl`/`urllib` con il corpo sopra (script nello scratchpad, non nel repo).
- **238.3:** nessuna chiave ARB nuova: il titolo della riga è `kindPlaylist` («Playlist», già nelle 6 lingue; in spagnolo «Lista»). La riga è in `online_results_rows.dart` (`PlaylistsRow`); il costo del budget passa da 2 a 3 solo con `kEnableYoutube` (`_rowsCost`).
- **238.4:** `OnlinePlaylistScreen` ha già la vista d'errore con «Riprova» (`CatalogErrorView`); il test verifica il riferimento `youtubeListing(url)` e il pulsante.
