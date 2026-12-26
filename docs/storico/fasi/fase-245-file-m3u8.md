# Fase 245 — File .m3u8 arricchito: esporta, ricevi, apri con un tocco

## Obiettivo
Il file che si condivide da una playlist è un solo `.m3u8` che porta tutti i metadati e i testi (righe di commento in più, ignorate dagli altri lettori). Un `.m3u8` ricevuto, anche di un altro programma, si apre con un tocco su Android e con «Apri con» sul computer, nella stessa pagina dei link, con «Importa». Fuori: il link FK3 (244), l'import da Impostazioni (`readM3u`, resta com'è).

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` (F-1530, F-1531, F-1532, F-1533, F-1541). Chiude F-1530..F-1533, F-1541.
Decisioni: «Condivisione: file .m3u8 arricchito (giro-natale)», «Condivisione: link di playlist (giro-natale)», «Sincronizzazione: crediti (giro-natale)» (stesse regole `saveIfNone`), «Vincoli di giro-natale», «Mockup approvati (giro-natale)».
Specifica visiva: `docs/storico/refactor/giro-natale/mockup/jam-condivisione.html` sezione c, schede «File .m3u8 ricevuto» e «Dopo “Importa”» (testi: «Importa», «Playlist importata: 11 brani su 12», «Il file porta anche i testi di 9 brani: restano con la playlist»).
Codice: `lib/services/share/share_m3u8.dart:11-29`, `lib/providers/external_share_actions.dart:55-75`, `lib/data/sync/track_meta.dart:12-90` (`fromTrack`, `toJson`, `tryParse`), `lib/services/share/received_meta.dart:20-75`, `received_playlist.dart:14-60`, `lib/services/import/m3u_reader.dart:5` (`readM3u`, non toccare), `lib/data/library/playlist_paths.dart:25`, `android/app/src/main/AndroidManifest.xml:70-97`, `android/app/src/main/kotlin/com/codecore/player/IncomingBridge.kt:65-144,164`, `lib/ui/shell/app_shell.dart:431-447`, `lib/services/platform/open_files.dart:14-103`, `packaging/linux/freekmusic.desktop:8`, `packaging/flatpak/com.freekmusic.player.desktop`, `packaging/windows/freekmusic.iss`. Area: `../architettura/sync-backup-jam.md`, `online.md`.
Rete: 243.1 (`share_m3u8_characterization_test.dart`); pagina e stati di 244.4.
Regole che proteggono i dati: il file è input ostile; il lettore non apre mai un percorso locale; scritture del file con temporaneo + rinomina; testi ricevuti solo nei campi vuoti (mai sopra un testo `lyricsByUser`); errori con `AppLog`; testi in 6 lingue con `scripts/arb_add.py`.

## Formato (scelta, reversibile: togliere le righe in più)
Per ogni brano, nell'ordine: `#EXTINF:<sec>,<artista - titolo>`, `#EXTALB:<album>` (se c'è), `#FK-META:<base64url senza a capo del JSON di TrackMeta>` (una sola riga: un testo con `\n` o `#` non esce dal commento), poi la riga URL come oggi (`https://music.youtube.com/watch?v=<id>` o `search?q=`). Testata `#EXTM3U`, `#PLAYLIST:`. Si scrivono al massimo 6 MB di righe `#FK-META` (oltre, i brani restano senza). Copiare negli appunti usa il corpo senza `#FK-META`.

## Task
- [x] 245.1 Scrittore arricchito (F-1530) — revisione con modello forte (dati persistiti e file di uscita)
  - File: `share_m3u8.dart`, `external_share_actions.dart`, `test/services/share/share_m3u8_test.dart`.
  - Passi: 1) `shareM3u8Body(name, tracks, {metas, withMeta})` con i `TrackMeta` caricati con `TrackMeta.fromTrack` + `CreditsRepository.portableOfMany`; 2) `writeShareM3u8` scrive su file temporaneo e rinomina; 3) il file esce solo dove oggi (sopra 50 brani o 2000 caratteri).
  - Comando mirato: `flutter test test/services/share/share_m3u8_test.dart test/services/share/share_m3u8_characterization_test.dart`
  - Fatto quando: la parte `#EXTINF`+URL è identica a prima (ribalta solo le righe in più di 243.1); testo con `\n`, `#` ed emoji resta in una riga; un lettore esterno (test con `readM3u`) legge lo stesso numero di brani.
- [x] 245.2 Lettore sicuro (F-1533) — revisione con modello forte (input ostile)
  - File: `lib/services/share/shared_m3u8_reader.dart` (nuovo), `test/services/share/shared_m3u8_reader_test.dart`.
  - Passi: 1) `readSharedM3u8(name, text)` → righe `{titolo, artista, secondi, videoId?, meta?}`; file letto solo se ≤ 8 MB (controllo prima di leggere); riga > 128 KB saltata; al massimo 5000 righe; BOM e CRLF; 2) URL accettati solo `youtubeVideoId(url)` e `music.youtube.com/search?q=`; ogni altra riga (percorso `../`, `file://`, URL di altri siti, percorso nudo) diventa riga-ricerca dal testo di `#EXTINF` se c'è, altrimenti è saltata; nessun accesso al disco; 3) `#FK-META` decodificato con tetto 128 KB e `TrackMeta.tryParse`, errore = riga senza meta; `#EXTINF` senza URL ignorato; 4) il nome viene da `#PLAYLIST:` poi dal nome del file; il file d'un altro lettore (senza estensioni) funziona.
  - Comando mirato: `flutter test test/services/share/shared_m3u8_reader_test.dart`
  - Fatto quando: round trip `shareM3u8Body` → lettore dà le stesse righe; 50.000 righe, riga da 1 MB, BOM+CRLF, `file://` e `../` non producono eccezioni né accessi ai file.
- [x] 245.3 Android: un tocco apre il file (F-1532)
  - File: `AndroidManifest.xml`, `IncomingBridge.kt`, `incoming_files.dart`, `app_shell.dart`, `test/services/android/incoming_files_test.dart`.
  - Passi: 1) filtri VIEW e SEND per `audio/x-mpegurl`, `audio/mpegurl`, `application/x-mpegurl`, `application/vnd.apple.mpegurl` e, per i file manager che danno `*/*`, `pathPattern` `.*\\.m3u` e `.*\\.m3u8` (il `?` non è un operatore) con schema `content` e `file`; 2) in `handleIntent` il controllo `isM3u` (MIME o nome `.m3u`/`.m3u8`) viene PRIMA del ramo `audio/*`; il file è copiato in cache come gli zip, con tetto 8 MB; 3) il percorso arriva a Dart; `app_shell.dart:432` manda `.m3u`/`.m3u8` alla pagina di 245.5 e il resto a `openImportFile`.
  - Comando mirato: `flutter test test/services/android/incoming_files_test.dart test/ui/app_shell_incoming_test.dart` (crea il secondo file se manca) e `cd android && ./gradlew :app:compileDebugKotlin`
  - Fatto quando: un `.m3u8` con MIME `audio/x-mpegurl` non finisce più in «audio»; prova sul Redmi (`adb shell am start -a android.intent.action.VIEW -d content://… -t audio/x-mpegurl` su un file di prova copiato da te e poi rimosso).
- [x] 245.4 Computer: «Apri con» (F-1532)
  - File: `open_files.dart`, `freekmusic.desktop`, `com.freekmusic.player.desktop`, `freekmusic.iss`, `test/services/platform/open_files_test.dart`.
  - Passi: 1) `OpenFiles.playlistPaths` accetta `.m3u`/`.m3u8` (come `audioPaths`, con `file://` e flag) e li passa alla pagina di 245.5; `audioPaths` resta com'è; 2) `MimeType=` aggiunge `audio/x-mpegurl;application/vnd.apple.mpegurl;` in `.desktop` e Flatpak; 3) l'installer di Windows associa `.m3u8` come per i file audio.
  - Comando mirato: `flutter test test/services/platform/open_files_test.dart`
  - Fatto quando: `OpenFiles` separa audio e playlist in un solo elenco di argomenti.
- [x] 245.5 Pagina del file e «Importa» (F-1532, F-1531, F-1541)
  - File: `lib/ui/screens/online/shared_file_screen.dart` (nuovo), `online_collection_providers.dart`, ARB, `test/ui/shared_file_screen_test.dart`.
  - Passi: 1) riuso della pagina di 244.4 con righe dal lettore e tasto «Importa» al posto di «Salva»; le righe già in libreria dicono «In libreria» (stessa ricerca di `received_playlist.dart`); 2) «Importa» crea la playlist con le righe trovate (id → riga streaming salvata, ricerca → matcher) e scrive, solo nei campi vuoti, anno, genere, album, testi (`lyricsPlain/Synced`), curiosità e `credits.saveIfNone`; una riga non trovata resta grigia con «Cerca»; 3) dopo: «11 brani su 12», nota sui testi ricevuti, «Apri» alla playlist; 4) offline: elenco leggibile, Importa spento col motivo; lite: come 244.4.
  - Comando mirato: `flutter test test/ui/shared_file_screen_test.dart test/services/share`
  - Fatto quando: file → pagina → «Importa» in 2 tocchi dal tocco sul file; i testi del file sono nelle righe, un testo scritto a mano non cambia.
- [x] 245.6 Documenti
  - File: `../features.md` (FE-076, FE-079, FE-185), `../architettura/online.md`, `sync-backup-jam.md`; `python3 scripts/arb_unused.py`.
  - Fatto quando: la riga «tre vie per mandare una playlist» (F-1541) è descritta in una sola regola: i percorsi locali restano solo in FE-076.

## Criteri di fine fase
`flutter analyze`; `flutter test test/services/share test/services/android test/services/platform test/ui/shared_file_screen_test.dart test/l10n`; `flutter test test/services/backup test/data/migration_chain_test.dart` (backup vecchi e schema 31); `bash scripts/guardie.sh`; Gradle `compileDebugKotlin`.

## Tocca a te
Mandare un `.m3u8` vero da un altro telefono o da un file manager e toccarlo; provare un `.m3u8` fatto da un altro programma.

## Note di deviazione
- Avviso dopo «Importa»: resta lo stile dell'app (D-541, anello col conto alla rovescia), non la barra inversa del mockup.
- Il chip del file su Android non ha la cartella d'origine (il file `content://` è copiato in cache): la seconda riga si nasconde; sul computer c'è la cartella.
- Testata della pagina (comune a 244 e 245): con testo al 150 % o più su schermo stretto il mosaico va sopra il titolo; il mockup non dice nulla per il testo grande.
- Testi importati: quelli semplici restano; se il file non ha testi sincronizzati l'arricchimento online può aggiungerne, e la vista mostra prima i sincronizzati. Non sono segnati `lyricsByUser` (vorrebbe dire scritti a mano).
- Dopo «Importa» la pagina tiene la testata «File ricevuto» e il chip del file; la scheda del mockup «Dopo “Importa”» mostra «Playlist condivisa» / «Condivisa con un link» (copiata dalla scheda link della 244). La pagina del file resta con la sua origine.
- Con testo grande la pillola «In libreria» va sotto l'artista (a capo, mai troncata); al 100 % resta accanto.
- Il budget di `#FK-META` (6 MB) fa stare il file sotto il tetto di 8 MB del lettore; lo scrittore non limita il numero di righe, il lettore mostra il totale vero del file.
- `pathPattern`: il glob di Android non ha `?`, due pattern separati; da riprovare sul Redmi con `cmd package query-activities` (`.m3u8` con MIME octet-stream).
