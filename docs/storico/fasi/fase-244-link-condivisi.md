# Fase 244 — Link condivisi: pagina ascoltabile, brano, FK3

## Obiettivo
Un link di playlist, album o brano apre subito una pagina dove si ascolta (titolo, artista e durata arrivano dal link); «Salva» è un tasto della pagina. `music.youtube.com/watch` è riconosciuto. Il link nuovo (FK3) porta titolo, artista e durata; FK1 e FK2 si leggono per sempre. La pagina web resta un elenco e impara FK3. Fuori: il file .m3u8 (fase 245), il QR (resta di soli id).

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` (F-1524, F-1525, F-1526, F-1527, F-1528, F-1529, F-1540, F-1542). Chiude F-1524..F-1529, F-1540, F-1542.
Decisioni: «Condivisione: link di playlist (giro-natale)», «Condivisione: brano singolo (giro-natale)», «Condivisione: formato FK3 del link (giro-natale)», «Vincoli di giro-natale», «Mockup approvati (giro-natale)»; D-702 e D-713 (link e pagina), D-524.
Specifica visiva: `docs/storico/refactor/giro-natale/mockup/jam-condivisione.html` sezioni c («Playlist e brano condivisi») e d («La pagina web»); le scritte sono bozze: entrano negli ARB.
Codice: `lib/services/online/ytdlp/youtube_urls.dart:58-64`, `lib/services/online/search/shared_text.dart:61,86-97`, `lib/ui/shell/shared_collection_import.dart:25-80,82-113`, `lib/core/share/share_fragment.dart:6,36-58,67-125`, `lib/services/share/external_share_text.dart:11-47`, `lib/providers/online_collection_providers.dart:26-36,136,311`, `lib/ui/screens/online/online_playlist_screen.dart:43`, `docs/site/index.html`, `docs/site/fragment.js`, `test/site/fragment.test.mjs`, `test/services/share/fragment_vectors.json`. Area: `../architettura/online.md` («Il frammento del link di condivisione»).
Rete: 243.1; fixture `test/fixtures/share/fk_old.txt`.
Regole che proteggono i dati: il decoder non lancia mai (solo `ShareFragmentError`); limiti 64 KB di gzip, 50 righe, titolo 120, artista 60, titolo-riga 80; un link non salva nulla finché non si tocca «Salva»; errori con `AppLog`; testi nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`; bersagli ≥ 48 dp.

## Task
- [x] 244.1 `music.youtube.com/watch` è un video (F-1526)
  - File: `youtube_urls.dart`, `shared_text.dart`, `test/services/online/ytdlp/youtube_urls_test.dart`, `test/services/online/search/shared_text_test.dart`, il test di 243.1.
  - Passi: 1) in `classifyYoutubeUrl` l'host `music.youtube.com` con path `/watch` e `v` di 11 caratteri valido va nello stesso ramo di `youtube.com`; gli altri path restano come oggi; 2) `_isKnownLink` lo riconosce, quindi un testo con solo quel link è `SharedLink`; 3) ribalta le righe di 243.1.
  - Comando mirato: `flutter test test/services/online/ytdlp/youtube_urls_test.dart test/services/online/search`
  - Fatto quando: 10 URL classificati come atteso, host ostile (`music.youtube.com.evil.net`) = `other`.
- [x] 244.2 FK3 in Dart (F-1528, F-1529, F-1542) — revisione con modello forte (input di rete)
  - File: `share_fragment.dart`, `external_share_text.dart`, `test/services/share/share_fragment_test.dart`, `fragment_vectors.json` (solo aggiunte).
  - Passi: 1) riga FK3 `<id o ~>\t<secondi>\t<artista>\t<titolo>`, intestazione `FK3\n<kind>\n<titolo>`; secondi interi 0–86400 o vuoto; tab e a capo nei campi diventano spazio; `SharedRow` guadagna `artist`, `title` e `seconds` opzionali per le righe-id (uguaglianza e `hashCode` inclusi); 2) il decoder legge FK1/FK2/FK3 e solleva `ShareFragmentError` per campi in più o in meno, durata negativa, enorme o non numerica, 51 righe, 64 KB±1, bomba gzip, id malformato; 3) l'encoder scrive FK3 solo se almeno un campo di metadati sopravvive, altrimenti FK1/FK2 come oggi (così le app vecchie aprono i link senza metadati); 4) se il link supera 2000 caratteri si tolgono, dall'ultima riga alla prima, prima i titoli, poi gli artisti, poi le durate, fermandosi appena ci sta; se ancora troppo, `exceedsShareLimit` manda il file come oggi; 5) il QR usa ancora solo gli id (`shareCardLink` invariato nel risultato); 6) in `external_share_text.dart` e nel foglio di condivisione una riga di testo (`shareNoQrNote`) dice perché la scheda non ha il QR.
  - Comando mirato: `flutter test test/services/share && flutter analyze`
  - Fatto quando: `fk_old.txt` decodifica come prima; round trip FK3 con metadati vuoti, unicode ed emoji sul taglio; i casi ostili danno tutti `ShareFragmentError`; link sopra 2000 con 50 righe lunghe scende sotto o passa al file.
- [x] 244.3 Pagina web per FK3 (F-1525, F-1529) — revisione con modello forte (input di rete)
  - File: `docs/site/fragment.js`, `docs/site/index.html`, `test/site/fragment.test.mjs`.
  - Passi: 1) `decodeFragment` legge FK3 con gli stessi limiti e lo stesso vettore ostile di Dart (campi extra, durata, 51 righe, 64 KB); 2) l'elenco mostra numero, titolo, artista, durata; ogni titolo porta a YouTube Music; il link vecchio mostra «Questo link è di una versione precedente: mostra solo i brani, senza titolo e durata.»; 3) su Android il tasto principale è «Apri in FreeKmusic» (`openAppUrl`), altrove «Scarica l'app» verso `RELEASE_URL`; 4) chiaro e scuro con `prefers-color-scheme`, carattere di sistema, nessuna risorsa esterna, CSP `default-src 'none'` invariata; testi come nel mockup sezione d.
  - Comando mirato: `node --test test/site && python3 scripts/check_docs_links.py`
  - Fatto quando: la pagina decodifica FK1, FK2, FK3 e il vettore ostile di Dart (`fragment_vectors.json`) con lo stesso esito.
- [x] 244.4 Pagina della playlist condivisa (F-1524, F-1540)
  - File: `online_collection_providers.dart` (`OnlineCollectionRef.shared(SharedFragment)` con la sua classe), `online_playlist_screen.dart`, `shared_collection_import.dart`, 3 chiavi ARB, `test/ui/shared_collection_import_test.dart`.
  - Passi: 1) `onlineCollectionProvider` costruisce subito la `CollectionPage` dal frammento (titolo, artista, durata); i collegamenti alle righe si risolvono con `_lookUp` (spostato in un provider) mentre si scorre; 2) righe-id → `TrackReadyOnline`, righe-ricerca → matcher; 3) «Riproduci» e «Casuale» funzionano subito, «Salva» chiama `saveToLibrary` solo al tocco; 4) stati del mockup c: caricamento («Collego i brani a YouTube Music…»), riga non trovata grigia con «Cerca» (non si scarta), offline («Sei offline», Riproduci e Salva spenti con il motivo, «Riprova»), lite (`kEnableYoutube` falso: elenco e «Copia link», messaggio «Per ascoltare serve la versione completa»), link non valido con la pagina web aperta dal pulsante; 5) `handleSharedPage` apre la pagina e non chiede più conferma.
  - Comando mirato: `flutter test test/ui/shared_collection_import_test.dart test/providers && flutter analyze`
  - Fatto quando: link → primo ascolto in 1 tocco, salvataggio solo dal pulsante, offline senza salvataggi, riga non trovata resta con «Cerca».
- [x] 244.5 Pagina del brano condiviso (F-1527)
  - File: `lib/ui/screens/online/shared_track_screen.dart` (nuovo), `shared_collection_import.dart`, ARB, `test/ui/shared_track_screen_test.dart`.
  - Passi: 1) titolo, artista, durata dal link, copertina da YouTube Music se c'è rete; nessun album o anno inventato; 2) azioni: Riproduci (nessun avvio automatico), Salva (nei Preferiti come brano in streaming, `saveStream`), Aggiungi alla coda, «Altri brani di <artista>» (ricerca), Condividi, «Apri su YouTube Music»; 3) stati: salvato, non più disponibile, senza rete, versione lite (messaggio `shareImportNeedsYoutube` aggiornato per brano e lista); 4) `handleSharedPage` per `SharedKind.track` apre questa pagina al posto di `openSearchWith`.
  - Comando mirato: `flutter test test/ui/shared_track_screen_test.dart test/ui/shared_collection_import_test.dart`
  - Fatto quando: i 6 stati del mockup c hanno un test widget (testo 200 %, bersagli ≥ 48 dp, `Semantics`), offline restano titolo e artista.
- [x] 244.6 Documenti e chiusura
  - File: `../architettura/online.md` (frammento FK3, pagina), `../features.md` (FE-185, FE-101, FE-186), `../decisioni.md` (se serve una riga).
  - Comando mirato: `python3 scripts/arb_unused.py && flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`
  - Fatto quando: nessuna chiave ARB inutilizzata, 6 lingue in parità.

## Criteri di fine fase
`flutter analyze` pulito; `flutter test test/services/share test/services/online test/ui/shared_collection_import_test.dart test/ui/shared_track_screen_test.dart test/l10n`; `node --test test/site`; `flutter test test/data/migration_chain_test.dart` (schema 31); `bash scripts/guardie.sh`; sul Redmi, link vero della playlist di prova → pagina → Riproduci (volume 0).

## Tocca a te
Dopo la PR, controllare la pagina web pubblicata da un computer e da un telefono Android, e provare un link ricevuto da un'altra persona.

## Note di deviazione
- Nei testi nuovi i separatori sono virgole, non il punto mediano del mockup (`no_separator_literals_test`, D-1151).
- «Riproduci» della pagina del brano apre il player a tutto schermo; il quarto riquadro del mosaico, se mancano copertine, resta vuoto.
- La versione lite su Linux non raggiunge le pagine (nessun ascolto possibile).
- Pagina del brano: finché la ricerca non decide c'è un cerchio che gira al posto dei tasti; «Riproduci» e «Salva» compaiono dopo.
- Il testo attenuato di ogni livello è portato a 4.5:1 (`mutedOnLayer`); pagine centrate e larghe al massimo 960.
- Un errore passeggero della ricerca non si salva in cache: la riga si ricerca a ogni apertura; offline solo con la sonda o 3 errori di rete veri in fila, mai per timeout o annullamento (D-1152).
- Il tasto «Ho già l'app: aprila» copia il link su computer e iPhone; incollare un link di condivisione nella ricerca apre la pagina (D-1153).
