# Libreria e dati

## Scopo

Tutto ciò che sta su disco: database drift/SQLite, scansione delle cartelle, tag, import di playlist, playlist e smart playlist, impostazioni, backup/ripristino, cache e pulizia. Il DB è la fonte di verità.

## Mappa del codice

| Cosa | Dove |
|---|---|
| Tabelle (31) | `lib/data/db/tables.dart` |
| DB, `kSchemaVersion`, `onUpgrade` | `lib/data/db/app_database.dart` |
| Tipi di brano | `lib/data/repositories/track_kinds.dart` (`kMusicKind`, `kEpisodeKind`, `kStreamKind`, `listenKinds`, `isRemoteEpisodePath`, `isHttpAddress`) |
| Brani | `lib/data/repositories/track_repository.dart` (`upsertBatch`, `fileIndexForFolder`, `markMissing`, `settleMovedCover`, `watchByRules`, `upsertStreamRow`, `mergeStreamRow`, `deleteUnplayedStreamRows`) |
| Playlist | `playlist_repository.dart` (`watchAll`, `watchTracks`, `addTracks`, `addStreamTracks`, `idByUuid`, `uuidOf`, `nameTaken`), `playlist_sync_repository.dart`, `hidden_playlists.dart` |
| Smart playlist | `smart_playlist_repository`, regole in `lib/services/library/rules/` (`rule_ast`, `rule_parser`, `rule_sql`, `rule_rewrite`, `rule_country`) |
| Altri repository | `data/repositories/`: `folder_`, `import_`, `podcast_`, `radio_`, `release_`, `follow_`, `credits_`, `track_genre_`, `play_history_`, `activity_log_`, `duplicate_`, `artist_*`, `tag_`, e le query (`library_queries`, `library_search`, `smart_search`, `stats_queries`, `home_sections`, `filter_counts_`, `review_queries`, `memory_queries`) |
| Scanner | `lib/services/scanner/library_scanner.dart` |
| Tag | `lib/services/tags/`: `TagReader` (`audio_metadata_tag_reader`), `TagWriter` (`metadata_god_tag_writer`), `SafeTagWriter`, `TagBackupStore`, `fingerprinter`, `mp3_length(_fix)`, `genre_reread` |
| Import playlist | `lib/services/import/` (`playlist_import_service`, `exportify_reader`, `exportify_zip`, `csv_parser`, `csv_profiles`, `m3u_reader`, `xspf_reader`, `playlist_reader`, `row_search`, `track_matcher`, `import_chain`, `import_diff`) |
| Daylist | `lib/services/daylist/` (`daylist_builder`, `daylist_slots`, `daylist_store`, `mood_table`) |
| Impostazioni | `lib/data/settings/settings_store.dart`, `lib/providers/settings_providers.dart`, `jam_secret_store.dart` |
| Backup | `lib/services/backup/` (`backup_service`, `restore_service`, `track_resolver`), `data/repositories/backup_merge`, `backup_queries` |
| Cache | `lib/services/memory/app_data.dart`, `lib/services/stream/stream_cache.dart`, `lib/providers/stream_providers.dart`, `lib/services/podcast/podcast_cleanup.dart` |
| Percorsi | `lib/core/paths.dart` (`databaseFile()` = `<appSupport>/codecore.sqlite` su desktop, `<documenti>/…` su telefono) |
| Provider | `lib/providers/library_providers.dart` (`tagReaderProvider`, `libraryScannerProvider`, `scanStateProvider`, `ScanNotifier`, `tracksProvider`, ...), `database_providers.dart` |

## Come funziona

### «Ultimo per macroarea» (home Riprendi, D-671)

- `LibraryQueries.watchLastPlayPerContext()` dà l'ultimo `Plays` per valore di `context` (con il brano), con il suo `context_name`, solo degli ultimi 90 giorni (usa l'indice `plays_at`, nessuna migrazione: la query è `lastPlayPerContextSql`, con `CROSS JOIN tracks` perché `plays` resti la tabella esterna, come `listensSinceSql`; con un `JOIN` semplice SQLite parte da `tracks`) e con i brani `missing`/`ignored`/righe ombra (`libraryRowSql`) esclusi dentro la query prima del raggruppamento: un contesto ricade sull'ultimo ascolto valido. `lastPerArea` (`home_sections.dart`, pura) sceglie al massimo un elemento per `ResumeArea` (brano, podcast, album, playlist, radio, daylist): la coda in riproduzione vince la sua macroarea solo se è brano, podcast o daylist (la radio prende il suo elemento da `radios`), poi i `Plays` (contesto sconosciuto o nullo = libreria; un ascolto con contesto album o playlist cerca la sua voce in `entries`: album per `albumKey` del brano, playlist per `context_uuid` (v29, F-313: i nuovi ascolti da una playlist lo scrivono, nessun riempimento retroattivo) e, per gli ascolti vecchi, per `context_name`; così una rinomina non rompe «Riprendi». Se non la trova non fa riquadro. L'uuid non è nello stato salvato con la coda: dopo un riavvio i nuovi ascolti riportano solo il nome), i brani/episodi da riprendere, `RadioStations.lastPlayedAt` per le radio. Solo se nessun ascolto ha dato un album (o una playlist) si ripiega su `LibraryEntry.lastPlayedAt` (il massimo dei brani, quindi l'album dell'ultimo brano in qualunque contesto). Il brano in riproduzione non è mai riproposto dai `Plays` o dai brani da riprendere. Il provider è `resumeItemsProvider` (`lib/providers/resume_providers.dart`); l'ordine è dal più recente.

### Colonne solo scritte (F-312)

Nessuna colonna si toglie (sarebbe una ricostruzione di tabella): si smette di scriverle, il valore già presente resta.

| Colonna | Decisione |
|---|---|
| `podcasts.language` | non più scritta da `PodcastRepository.subscribe` (`RssFeed.language` resta nel parser) |
| `radio_stations.last_ok_at` | non più scritta da `RadioRepository` (salvataggio e `applyRefresh`); `unreachable` dice già se risponde |
| `followed_artists.last_error` | non più scritta da `FollowRepository.markChecked`/`retry`; l'errore guida solo `checks_failed` |

### Schema e migrazioni

- `AppDatabase.production()` apre `driftDatabase(name: 'codecore')`. `beforeOpen` imposta `PRAGMA foreign_keys = ON`.
- Tabelle registrate (31): `Tracks` (con `hidden_by_folder`, v29), `Folders`, `Playlists`, `PlaylistTracks`, `PlaylistImports`, `PlaylistImportItems` (indice `playlist_import_items_track`, v29), `Plays` (con `context_uuid`, v29), `SmartPlaylists`, `UserTags`, `TrackTags`, `Podcasts`, `PodcastEpisodes` (con `link`, v26; indice `podcast_episodes_track`, v29), `ArtistInfos`, `RadioStations`, `FollowedArtists`, `ArtistReleases`, `ArtistLookups`, `TrackCredits`, `TrackEnrich`, `ActivityLogRows`, `TrackGenres`, `ArtistCountries`, `ArtistAliases`, `ArtistNotSame`, `FavoriteCollections`, `SyncTombstones`, `OfflineFiles` (v27), `DeviceInventories` e `DeviceTracks` (v28), `TrackUserMarks` e `NotDuplicatePairs` (v29, fase 189).
- `kSchemaVersion = 29` (v29: vedi la tabella; v25: colonna nullabile `tracks.video_id`, nessuna riga riempita; v24: tabella `SyncTombstones` con i tipi `playlist`, `favoriteAlbum`, `favoritePlaylist`, `savedStream`, `favoriteStream`, e colonna nullabile `tracks.favorited_at`, nessuna riga esistente riempita). `onUpgrade` ha un `if (from < N)` per ogni salto:

| v | Cambio |
|---|---|
| 2 | `playlists.coverKey` |
| 3 | `replayGainDb` |
| 4-5 | tabelle import, `sourceKind`, `folderPath` |
| 6 | `resumePositionMs` |
| 7 | `plays`, `smartPlaylists`, `userTags`, `trackTags` |
| 8 | `ignored` |
| 9 | `kind` + podcast |
| 10 | playlist `uuid`, `updatedAt` |
| 11 | `artistInfos` |
| 12 | `radioStations` |
| 13 | tabelle uscite (`followedArtists`, `artistReleases`) |
| 14 | `isrc`, `year` negli item d'import |
| 15 | crediti, `trackEnrich`, registro, `coverSource` |
| 16 | `trackGenres`, `artistCountries` |
| 17 | `artistAliases`, `artistNotSame` |
| 18 | `podcasts.source`, `sourceId` |
| 19 | `podcasts.followed` |
| 20 | `tracks.saved` (D-607) |
| 21 | `track_enrich.instrumental` nullabile (D-675, D-684; non entra nel backup) |
| 22 | `tracks.albumBrowseId` (pagina dell'album online di un brano in streaming; entra nel backup dei brani salvati, validato in lettura; D-675) |
| 23 | `FavoriteCollections` (`kind` album o playlist, `key`, `addedAt`; chiave primaria `(kind, key)`): preferiti di album e playlist (fase 141). Chiave dell'album = `albumKey` senza il prefisso `stream|` (`favoriteAlbumKey`, normalizzata dal repository in add/remove/toggle/lettura e dal merge del backup: promuovere o declassare un brano riscrive la chiave e il preferito resta), della playlist = `Playlists.uuid` (non l'id). Il passo crea solo la tabella, nessuna riga cambia |
| 24 | `SyncTombstones` (`kind`, `key`, `deletedAt`; chiave primaria `(kind, key)`): cancellazioni da portare agli altri dispositivi miei (fase 146, D-668). `kind` (`TombstoneKind`): `playlist` (`Playlists.uuid`), `favoriteAlbum` (`albumKey`), `favoritePlaylist` (uuid), `savedStream` (brano in streaming tolto dalla libreria) e `favoriteStream` (cuore tolto), entrambi con chiave `<fonte>:<id>` (D-708); stesso passo: `tracks.favorited_at` nullabile (ms), nessuna riga riempita. `pruneSyncTombstones` li toglie dopo 180 giorni (`kTombstoneKeep`, dopo il primo frame). I tombstone non stanno nel backup: viaggiano solo nel sync (`TombstoneData` e `latestTombstones` in `services/share/collection_sync.dart`). Il passo crea solo la tabella |
| 25 | `tracks.video_id` nullabile (D-713, fase 149): l'id YouTube tenuto al download (`TrackRepository.setVideoId`, dal download normale in `_mergeShadowRow` e dalla promozione di `StreamPromoter`; una riga in streaming che diventa locale lo conserva perché è la stessa riga). Serve al link di condivisione dei brani locali; le righe scaricate prima della v25 restano senza id nella colonna, ma `ExternalShareActions` lo recupera dall'indice dei download (`idForPath`). L'id di una riga ha tre fonti, in quest'ordine: l'indirizzo dello streaming (`shareRowOf`), `tracks.video_id`, l'indice dei download; senza nessuna delle tre il link ha «artista + titolo». **Fuori dal sync fra dispositivi** in questa fase. Il passo usa `addColumn` con la stessa guardia della v24 |
| 26 | `podcast_episodes.link` nullabile, riempita al prossimo aggiornamento del feed (fase 174); stessa guardia della v24 (`PRAGMA table_info`) |
| 27 | tabella `offline_files` (fase 175, D-802): creata vuota, nessuna riga |
| 28 | tabelle `device_inventories` e `device_tracks` (fase 178, D-796), indice `device_tracks_track` (`CREATE INDEX IF NOT EXISTS`): vuote, si riempiono al prossimo sync |
| 29 | Fase 188 (F-304, F-305, F-309, F-313). **Indici** `playlist_import_items_track` e `podcast_episodes_track` su `track_id`: il `ON DELETE SET NULL` da `tracks` cercava senza indice. **Colonne**: `tracks.hidden_by_folder` (booleano, default falso, D-882) e `plays.context_uuid` (nullabile, F-313; i vecchi ascolti restano nulli, nessun riempimento). **Passo dati** (`adoptOrHideOrphanTracks`, D-923): ogni brano musicale (`kind` 0) senza cartella, o con l'id di una cartella tolta, va alla cartella registrata più lunga che ne contiene il percorso (segmenti interi); senza nessuna si nasconde (`hidden_by_folder = 1`, `missing = 1`, `folder_id = NULL`). Nessuna riga si cancella. Prima si tolgono i segni di nascosto rimasti su righe che una 1.9.0 ha rimesso in una cartella registrata. **Ripetibile**: `_stepV29` controlla ogni colonna prima di aggiungerla e usa `CREATE INDEX IF NOT EXISTS`; una 1.9.0 che riporta `user_version` a 28 e lascia lo schema nuovo rifa il passo senza errori. Una tabella assente (fixture vecchie) si salta: il `createTable` successivo la crea. **Fase 189 (F-306)**: tabelle `track_user_marks` (una riga per brano: `track_id` chiave primaria con `ON DELETE CASCADE`; `romanization`, `lyrics_hand_written`, `lyrics_unsynced`, `review_dismissed`, `review_checked`, questi ultimi quattro booleani a falso) e `not_duplicate_pairs` (`track_a` < `track_b`, entrambi con cascata; indice `not_duplicate_pairs_b` su `track_b`), create vuote dal passo e riempite dalla copia delle preferenze (vedi la sezione sotto) |

- `onUpgrade` gira in **un'unica transazione**, e `PRAGMA user_version = N` sta dentro la stessa: un'interruzione lascia schema e versione vecchi (F-309, D-924). Un database con `user_version` più alta di `kSchemaVersion` lancia `NewerSchemaException` prima di ogni passo e non si tocca, nemmeno la versione (D-892). `main` apre il DB prima di `AudioService.init` (D-925): con quell'eccezione mostra `DatabaseErrorApp` (`lib/ui/screens/database_error_app.dart`) con «reinstalla la versione nuova o ripristina un backup»; il ripristino prepara quello completo per il prossimo avvio e lascia il DB attuale come `*.before-restore`. Ogni altro errore di apertura mostra la stessa schermata con il testo dell'errore (D-929).

- Repository: `favorite_collections_repository.dart`. Cancellare una playlist toglie il suo preferito (stessa transazione); un album che sparisce si filtra in lettura, la riga resta; il preferito segue la rinomina dell'album (`followAlbumKey`, nella transazione di `TrackEditor.save`/`saveMany` e di `demoteToStream`) solo se nessun brano *visibile* (non mancante, non ignorato, riga di libreria: non una riga ombra non salvata) ha più la chiave vecchia; l'«Annulla» di Unisci/Sposta (`restoreMany`), «Ripristina dai tag» e `restoreRow` lo rimettono con la stessa regola (se l'album di arrivo ha altri brani suoi, il preferito resta lì: limite accettato); `demoteToStream` di un brano modificato a mano tiene la chiave scelta col prefisso `stream|` (l'album non si spezza); scan e arricchimento che cambiano `albumKey` non lo spostano (limite accettato). Una chiave vuota (`stream|`) non è un preferito. `watchAlbumTracks` cerca i brani sotto entrambe le forme della chiave (`k` e `stream|k`): la pagina di un album resta valida dopo Scarica o «Libera spazio».
- I passi 18 e 19 sono ripetibili: controllano `PRAGMA table_info('podcasts')` prima di `addColumn`; i passi 20 e 22 fanno lo stesso con `PRAGMA table_info('tracks')` (D-607).
- Dopo ogni modifica alle tabelle: `dart run build_runner build --delete-conflicting-outputs`.

### Dati per brano: dalle preferenze al database (fase 189)

Le sei preferenze per id (`manualRomanizations`, `handWrittenLyrics`, `unsyncedLyrics`, `reviewDismissed`, `reviewChecked`, `notDuplicates`) non seguivano fusioni, download né cancellazioni (F-306). La fonte ora è il DB (`track_user_marks`, `not_duplicate_pairs`, sopra); dalla 189.4 le sei chiavi non esistono più nelle preferenze (non si scrivono e non si esportano: sono in `kRetiredSettingKeys`).

- **Copia verificata** (`LegacyIdPrefsImport`, `lib/data/settings/legacy_id_prefs_import.dart`): legge le sei chiavi in sola lettura, tiene solo gli id che sono ancora righe di `tracks` (il resto si scarta e si logga), scrive tutto in **una transazione**, rilegge i conteggi e li confronta. Se coincidono scrive `idPrefsImported = 29` (legato al dispositivo) e non riparte più; altrimenti logga e riprova al prossimo avvio. Un errore di lettura di una chiave (tipo sbagliato) fa fallire la copia intera (D-931). Il segno è forzato (`force`) quando il passo v29 è appena girato (`AppDatabase.v29StepRan`, D-930), anche dopo un giro su 1.9.0 che riporta la versione a 28.
- **Pulizia (189.4)**: a ogni avvio, con `idPrefsImported = 29` e almeno una delle sei chiavi ancora presente, `LegacyIdPrefsImport` verifica che il DB contenga tutti gli id validi delle chiavi (può contenerne di più) e solo allora le toglie dalle preferenze; se la verifica fallisce le tiene, logga e riprova all'avvio dopo. Da una 1.9.0 (nessun segno) copia, verifica e pulisce nello stesso avvio. La copia è una **fusione**, non una sostituzione: unione per segni e coppie, la romanizzazione delle preferenze sovrascrive quella del DB per lo stesso brano; non cancella mai righe (le chiavi possono essere un insieme parziale: potate, poi una 1.9.0 ne scrive una; o un backup 1.9.1 le porta insieme a un DB più ricco). Un segno tolto in una 1.9.0 dopo un giro può tornare: perdere un dato è peggio che riavere un segno. Se la verifica della pulizia fallisce con il segno già messo, la pulizia fa una fusione e ricontrolla (nessuno stato bloccato). Una chiave illeggibile (tipo sbagliato, JSON rotto) si logga, vale vuota e si pota con le altre; un `idPrefsImported` di tipo sbagliato vale «non messo». Senza nessuna chiave presente (backup che non le porta, o già pulito) mette il segno e non tocca il DB. La **doppia scrittura è finita**: repository e notifier scrivono solo nel DB (tolti `TrackMarksPrefs`/`NotDuplicatePrefs` e i metodi `write*` di `SettingsStore`; restano i `read*` per il convertitore). Un ritorno a una 1.9.0 dopo la pulizia non trova più questi dati.
- **Convertitore di ingresso**: un backup con impostazioni v ≤ 28 o un trasloco da una 1.9.0 mettono le sei chiavi nelle preferenze durante il ripristino; all'avvio (stesso avvio del ripristino) `LegacyIdPrefsImport` le copia nel DB e le pota (`pruneRetiredSettings` all'avvio le lascia a lui, per non perderle prima della copia). I backup nuovi non le esportano.
- **Ripristino**: al riavvio il ripristino toglie tutte e sei le chiavi per brano del DB sostituito (D-935).
- **Fusioni** (D-933): romanizzazione, «scritto a mano» e «non sincronizzato» seguono il testo, cioè si spostano dalla riga da cui il brano tenuto prende il testo. I segni di «Da rivedere» (`review_dismissed`, `review_checked`) si uniscono con OR. Le coppie «Non sono duplicati» passano alla riga tenuta (solo nel DB).
- **Gruppi «Non sono duplicati»** (D-934): un gruppo è scartato quando tutte le sue coppie sono in `not_duplicate_pairs`. Sopra 200 membri si salvano solo le coppie col membro di id più piccolo: cancellando quel membro il gruppo ricompare.
- **Caricamento**: ogni notifier dei segni ha un `loaded`; chi scrive lo aspetta, così il caricamento iniziale imposta l'insieme dal DB senza fondersi con le scritture in corso (D-932). Il secondo parere aspetta i segni «controllato» prima di scegliere cosa chiedere.

### Tipi di brano (`tracks.kind`)

| kind | Costante | Significato |
|---|---|---|
| 0 | `kMusicKind` | Brano in libreria |
| 1 | `kEpisodeKind` | Episodio podcast (`path` = indirizzo http, forse con `#cc-ep=<id>`, o `stream:youtube:<guid>`) |
| 2 | `kStreamKind` | Riga ombra di un brano ascoltato in streaming |

- Ogni vista della libreria filtra `libraryRowSql` / `isLibraryRow` (`kind = 0`, oppure `kind = 2 AND saved = 1`); le righe ombra non salvate restano invisibili. Le viste che lavorano sui file (duplicati, controllo libreria, memoria, eliminazione, generi, sincronizzazione playlist) restano `kind = 0`.
- La riga ombra ha `path = 'stream:<key>'`, `folderId = null`, `sizeBytes = 0`, `mtimeMs = 0`.
- Storico e statistiche usano `listenKinds = [0, 2]`.
- Aiuti dati (fase 199): `chunked`/`inChunks` (`lib/data/db/chunked.dart`) spezzano le liste di id oltre 500 per le query `IN (...)` (ids e chiavi si deduplicano prima); `albumCoverSql` (`library_queries.dart`) sceglie la copertina di un album.
- Le playlist accettano 0 e 2 (D-524): `addStreamTracks` e `watchTracks` (`kind IN (0,2)` solo per le playlist).
- Ciclo di vita della riga ombra: `upsertStreamRow` la crea; dopo il download `mergeStreamRow` la fonde nella riga reale; «Libera spazio» la fa tornare ombra con `demoteToStream` (stesso id, quindi playlist, ascolti, preferito e testi restano) e `restoreRow` la rimette com'era se il file non si cancella; `rekeyStream` rinomina la chiave quando il video è sostituito; `saveStream` la crea o la segna `saved = 1` con chiave album `stream|…`; `deleteUnplayedStreamRows` toglie quelle mai ascoltate e non salvate (le salvate restano); `promoteStreamRow` rimette `saved = 0`; «Rimuovi dalla libreria» = `setSaved(false)`.

### Album e copertine

- `albumKey` = `normalize(albumArtist ?? artist) + '|' + normalize(album)`; se l'album è vuoto o sconosciuto, `'unknown|' + normalize(dir)`.
- `coverKey` = SHA-1 di `albumKey`. Le copertine stanno in `<appSupportDir>/covers`. `CoverStore.saveFromBytes` salva sotto `sha1(key)`, quindi una copertina manuale non ha un prefisso `manual:` nel DB.
- `cover_source`: 0 automatica, 1 album a mano, 2 brano a mano.
- Immagine dell'artista scelta a mano: `CoverOps.setArtistCover`, riga di `artist_infos` con chiave `image:<artistKey>` (esclusa da biografie e Memoria); nel backup come `artistImages` di `user_data.json` (D-566).
- Ogni scrittura che cambia `album_key` passa da `settleMovedCover`.

### Scansione

`LibraryScanner(tags, tracks, covers, useIsolate: true)`:

- `scan(Folder)`: elenco ricorsivo, file nascosti saltati, solo `audioExtensions`.
- `scanFiles(folder, paths)`: scansione di file singoli, non marca mai `missing`.
- `_process` è incrementale: se `(path, size, mtime)` non cambia, non rilegge.
- Legge a gruppi di `_group = 50` con `Isolate.run`, scrive ogni `_flushAt = 100`.
- Marca `missing` solo se la radice è raggiungibile.

### Tag

- Lettura: `TagReader`. Scrittura: `TagWriter` dietro `SafeTagWriter`: copia, scrive, rilegge, confronta, salva il backup in `TagBackupStore`, rinomina in modo atomico. Le scritture sono in coda.
- **Scrittura dei tag su copia verificata (fase 192, F-301, F-302, F-310, F-311).** Su Android i file in `Music/` non si rinominano e si riscrivono solo via MediaStore. Ordine: (1) controllo dello spazio libero (≥ 2 × la dimensione + margine); (2) copia dell'originale: nel `tag_backups/<id>.bak` con `backup: true`, in `tagwork/<uuid>.orig` con `backup: false` (file appena creati); (3) giornale `tagwork/<uuid>.json` (`AtomicJsonFile`: destinazione, copia, file nuovo, sha256 e dimensione); (3b) prima dell'installazione si rilegge la destinazione: se non è più l'originale (sha256 e dimensione) si annulla senza scrivere nulla; (4) installazione del file nuovo con `installTagged` (`replace` del ponte), rilettura e confronto sha256 col giornale; (5) riuscita → via giornale e `.orig`; fallimento → si cancella prima la copia nuova (serve spazio), l'originale si reinstalla con lo stesso `replace`, si verifica lo sha256 e l'utente riceve l'errore. **Ripristino all'avvio** (da `trashSweepStartProvider`, dopo che l'avvio si è assestato): per ogni giornale, destinazione = file nuovo o = originale → solo pulizia; altro (troncato) → si reinstalla l'originale. Cartella della destinazione assente (scheda non montata) → giornale e originale restano per il prossimo avvio; file sparito ma cartella presente → l'utente l'ha cancellato, si chiude; file modificato dall'utente oltre `kNewerUserFileMargin` (10 min) dopo il giornale → non si sovrascrive, l'originale diventa un backup normale. Un giornale in sospeso blocca nuove scritture sullo stesso percorso («recovery pending»). Con un giornale illeggibile si cancellano solo gli orfani più vecchi di `kTagWorkOrphanAge` (30 giorni). Un `.bak` citato da un giornale non si cancella mai (`TagBackupStore.workDir`; né prune né «Svuota», che toglie ogni altro file della cartella). Scritture, recupero, «Svuota» e ripristino dei backup stanno in una sola coda per cartella `tagwork/` (condivisa dalle istanze di `SafeTagWriter`). Poi i `tagwork/*` senza giornale e i `.bak` di `tag_backups/` senza `.json` (orfani, F-310) si cancellano. Il ripristino di un backup dei tag passa dalla stessa installazione e dallo stesso controllo sha256. **Tetti dei backup dei tag (F-311)**: Android 50 copie / 512 MiB (`kAndroidTagBackupMaxCount`, `kAndroidTagBackupMaxBytes`), computer 200 / 2 GiB; «Copie dei tag» in Memoria li svuota con conferma (`TagBackupStore.clearAll`).
- **Lettura tag fallita (F-1104)**: se entrambi i lettori falliscono lo scanner non scrive la riga e non aggiorna `size`/`mtime`, quindi titolo, artista e durata già salvati restano e la scansione successiva riprova; un file mai visto crea la riga col titolo dal nome file ma con `size`/`mtime` a 0, così la scansione dopo lo rilegge.
- Si scrive nei file solo se `fileWritesEnabled` = `writeTagsToFiles && tagsAlsoInFile` (`library_providers.dart`), via `TrackEditor.writeToFiles`.

### Import di playlist

- Sorgenti (`sourceKind`): exportify, tunemymusic, soundiiz, lastfm, csv, m3u, xspf. `PlaylistImportService`: `start`, `startFromResults`, `sync`, `pause`, `resume`, `cancel`, `retry`, `skip`, `download`, `startPlanned`.
- `track_matcher` decide il collegamento (`decide`, `scoreCandidate`, `MatchThresholds`, `LibraryIndex`, `songKey` di `text_utils`).
- Stato dell'import in `playlist_imports`: 0 in corso, 1 in pausa, 2 finito, 3 annullato. Stato degli item: 0 da cercare, 1 in coda, 2 scaricato, 3 collegato, 4 da verificare, 5 non trovato, 6 fallito, 7 saltato dall'utente, 8 pianificato, 9 tolto dalla fonte.
- All'avvio (`recoverAfterRestart`) gli import «in corso» diventano «in pausa» e gli item in coda tornano «da cercare»; `PlaylistImportService` riprende da solo quelli interrotti dalla chiusura dell'app (una sola volta), non quelli messi in pausa dall'utente (D-564).
- Avanzamento: nelle attività «Importazione <playlist>: N di M»; nel Registro una sola riga che si aggiorna (D-565). I download dell'importazione sono visibili nelle attività.
- «Scarica album» crea una playlist nascosta (`visiblePlaylistSql`). `DownloadIndex` (`downloads.json`) mappa `<source>:<id>` al percorso; accanto, `downloads.sig.json` tiene `[dimensione, mtime]` del file com'è stato scaricato (firma). `pruneGone` toglie le voci il cui file non c'è più (solo se la cartella esiste: una scheda estratta non svuota l'indice). Chi riscrive un file scaricato (il tagger, `installTagged`) chiama `refreshSignature`/`refreshSignatureByPath`. Una voce senza firma (download precedenti alla fase 126, backup ripristinato) non è mai un candidato di «Libera spazio» (D-598): i nostri download non portano l'id nei tag, quindi non c'è modo di provare che il file sia ancora quello scaricato.

### Playlist

- L'identità tra dispositivi è `uuid` (`idByUuid`, `uuidOf`). Il nome è unico (`nameTaken`).
- Smart playlist: `rules` salvate in forma canonica, `sort`, `limitCount`. La lista si calcola al volo con `watchByRules`. Il linguaggio delle regole è lo stesso della casella di ricerca.
- «Da Shazam»: `kShazamPlaylistName` in `providers/shazam_providers.dart`; `ShazamInbox.add(ShazamShare)` restituisce `ShazamAdded/Duplicate/NotFound/Retry`; impostazioni `shazamAutoDownload`, `shazamPlaylistUuid`.
- Daylist: `daylist_builder` compone per fasce (`daylist_slots`) e salva in `daylist.json` (`daylist_store`).

### Impostazioni

- **`PrefKeys`** (`lib/data/settings/pref_keys.dart`, fase 190.1): un `static const` per ogni nome di chiave, e accanto le **classi di chiavi**, definite una sola volta: `kDeviceBoundKeys` + `kDeviceBoundPrefixes` (le famiglie `importDownloadToo.`, `savedOnlinePlaylist.`, `speakerJam.`, `widget.`; si chiede con `isDeviceBound(k)`), `kIdKeyedKeys` (le sei chiavi per brano), `kSyncedKeys` (quelle che viaggiano in «Sincronizza») e `kRetiredSettingKeys`. Backup (`settingsToJson`/`applySettingsJson`) e sync leggono gli stessi elenchi; `kMergeSkippedKeys` resta in `restore_service.dart`. Una chiave nuova si aggiunge a `PrefKeys` e va in **una** classe di `test/data/settings_keys_classification_test.dart`, che fallisce altrimenti. Legate al dispositivo dalla 190.1 (prima viaggiavano in un backup): `downloadLocation`, `receiveFromLan`, `speakerJam.*`, `widget.*`, `scan_needs_permission`, `radioRefreshedAt`; il ripristino non le applica, quindi `MoveApply` non toglie più `downloadLocation` a mano. Formati salvati invariati.
- `SettingsStore` (`lib/data/settings/`) lavora su un `KeyValueStore` (`key_value_store.dart`: `SharedPreferencesStore` per l'app, `MemoryKeyValueStore` per i test); `SharedPreferences` si apre solo lì (`openSharedPreferences`) e in `jam_secret_store` (D-269). Il resto del codice passa da `SettingsStore`. `AppSettings` è immutabile con `copyWith`, che porta ogni valore dentro il suo intervallo (`_normalized`, F-1205: densità, parallelismo, cache, tetto Offline, velocità, livello karaoke, dissolvenza, ogni N, `MatchThresholds.clamped`). `settingsProvider` scrive con debounce di 400 ms; `karaokeOn` si scrive subito (D-664).
- **File delle impostazioni sul computer (fase 191, F-300, D-870)**: su Linux e Windows `main.dart` apre `JsonFileStore` (`lib/data/settings/json_file_store.dart`) su `<appSupport>/settings.json` (`format`, `savedAt`, `migratedFrom`, `values`) e lo installa dietro `SharedPreferencesStorePlatform` (`installDesktopSettingsFile`): **ogni** lettore di `SharedPreferences` (`SettingsStore` e i servizi che lo aprono ancora) passa da lì, non resta nessun secondo file. Android resta `SharedPreferences`. Ordine di lettura: `settings.json` → se illeggibile viene rinominato `settings.json.corrupt-<ms>` e si legge `settings.json.bak` → il `shared_preferences.json` del plugin (letto come testo, solo chiavi `flutter.`, mai toccato) → vuoto; il `notice` (`settings_restored_from_backup`, `_from_plugin`, `settings_reset`) va nel log. Valori in memoria, scritti raggruppati: 500 ms dopo l'ultima modifica, al massimo ogni 2 s in riproduzione, al massimo 5 s di ritardo, subito su pausa/uscita/riavvio/aggiornamento (`flushDesktopSettings`); scrittura atomica (`AtomicJsonFile`, `lib/core/files/atomic_file.dart`: tmp + rename; un `.tmp` rimasto si scarta). Il `.bak` è la copia di un avvio riuscito. **Rollback**: una 1.9.0 su PC rilegge il vecchio `shared_preferences.json`, fermo al giorno dell'aggiornamento (accettato, domanda aperta 7; nelle note di versione). Prova: `test/core/files/atomic_file_test.dart`, `test/services/desktop/json_file_store_test.dart`, `integration_test/desktop_flow_test.dart` (migrazione, poi file troncato → copia).
- Le modalità salvate sono enum con il nome uguale alla stringa salvata (`StorageMode`, `AudioQuality`, `DownloadFormat`, `TransitionMode`, `IconFollow`, `ShuffleMode`, `EpisodeOrder`, `OfflineList`); un valore sconosciuto (scritto da una versione più nuova) si legge come assente e si segnala una volta nel log, ma al salvataggio il valore grezzo salvato si riporta (`_keepUnknown`). Un valore salvato con il tipo sbagliato si legge come il predefinito (log una volta) e il salvataggio successivo lo ripara.
- **Scrittura (190.3)**: `writeSettings` scrive una chiave solo se il suo valore è cambiato rispetto a quanto è salvato **oppure la chiave manca o ha il tipo sbagliato**. Il primo salvataggio quindi scrive tutte le impostazioni (come la 1.9.0: `settingsToJson` esporta le chiavi presenti, e un backup deve portarle tutte), i successivi solo i cambi veri. `writeAllSettings` scrive tutto (fixture dei test). Una chiave con valore assente (`deviceName` vuoto, scelta della griglia, direzione dell'ordine) si toglie.
- **`PlaylistRef`** (`lib/data/playlist_ref.dart`, 190.4): genere (`normal`/`smart`) più id, e l'unico posto che scrive le stringhe salvate: `'<id>'` / `'smart:<id>'` in `playlistSorts` e `playlistShuffles`, `'p:<uuid>'`, `'s:<id>'`, `'a:<chiave>'` in `offlinePlaylists`. `parse` accetta solo id decimali canonici (niente `+`, zeri iniziali, `0x`, spazi), così `settingsKey` rifà la stessa chiave. Cancellare una playlist (`forgetPlaylist`) toglie ordine, mescolamento, segno Offline e mix spento; all'avvio `pruneOrphanOfflineMarks` toglie i segni Offline di playlist e album che non ci sono più (con la libreria vuota i segni degli album restano; un album c'è finché esiste una riga con la sua chiave, anche `stream|`, mancante o ignorata; un segno vuoto o di un tipo sconosciuto resta).
- **Soglie dell'import** (`MatchThresholds`): `sure` 0,35–0,98 e `review` al più `sure` meno 0,05, arrotondati a 6 decimali (0,6 meno 0,05 non diventa 0,5499…). La sincronizzazione delle impostazioni applica la coppia ricevuta solo se è già legale (`isLegal`): altrimenti la scarta intera, nel piano e nell'applicazione.
- Chiavi di sessione (`PlaybackPersistence`): `lastQueueIds`, `lastContextKind`, `lastContextName`, `lastQueueUser`, `lastIndex`, `lastPositionMs`. Altre: `volume`, `shuffle`, `repeat`, `transition`, `crossfadeSeconds`, `playbackSpeed`, `streamCacheMb`, `playlistSorts`, `playlistShuffles`, `smartMixOff` (id delle playlist intelligenti col mix di brani simili spento; fuori da «Unisci» e dalla sync), `trustedDevices`, `recordHistory`, ...
- Di partenza `autoEnrich`, `autoLyrics`, `autoCuriosities`, `creditsDetails` sono veri (D-561); le preferenze già salvate non cambiano. L'onboarding non si salta; all'avvio, se la tabella `folders` è vuota, `ensureDefaultFolder` aggiunge la cartella predefinita (`resolveDefaultFolders`) e la scansiona (D-562).
- Libreria (fase 156): `libraryGrid` è nullabile (null = mai scelto: griglia sul desktop largo, lista sul telefono) e `libraryDensity` è 0, 1 o 2 (S, M, L). Entrambe stanno in `kDeviceBoundKeys`: restano su questo dispositivo, fuori da backup e sync (D-739).
- Fuori da `AppSettings`: `releases*`, `radioDataNoticeSeen`, `radioRefreshedAt`, `genreRereadAfter/Done`.
- Segreti Jam: `PrefsJamSecretStore` (Android), `FileJamSecretStore` (desktop, `jam_secrets.json`), `MemoryJamSecretStore` (test).

### Backup e ripristino

`BackupService.createBackup` scrive `freekmusic-backup-YYYY-MM-DD.zip`:

| File | Contenuto |
|---|---|
| `manifest.json` | `backupFormat` (= `kBackupFormat` = 1), `schemaVersion`, `appVersion`, `createdAt`, `platform`, `deviceId`, `folders`, `trackCount` (senza kind 2), `playlistCount` |
| `settings.json` | voci tipate `{"t","v"}`, senza `kDeviceBoundKeys` |
| `user_data.json` | `UserData` (`collectUserData`): dati portabili, compresi generi, `artistCountries`, `artistAliases`, `artistNotSame`, romanizzazioni a mano, testi scritti a mano |
| `codecore.sqlite` | copia con `VACUUM INTO` |
| `downloads.json`, `dislikes.json`, `covers/*` | indici e copertine (`downloads.sig.json` non c'è: dopo il ripristino i download non hanno firma) |

- Lo zip si crea in `Isolate.run`.
- `inspectBackup` rifiuta un `backupFormat` sconosciuto o un DB più nuovo.
- `stageFullRestore` estrae in `<appSupport>/restore` solo db, settings, dislikes, copertine; il marcatore `ready` è l'ultimo; protetto dal path traversal.
- `applyPendingRestore` gira all'avvio **prima** di aprire il DB: rinomina il DB attuale in `*.before-restore`, applica le impostazioni, fonde le copertine (i file esistenti vincono). Se fallisce, l'originale resta.
- `mergeBackup` («Unisci»): solo dati utente (`mergeUserData`). `TrackResolver` ritrova i brani per percorso relativo, poi metadati, poi sha256; se resta ambiguo dà null.
- «Sostituisci tutto» solo se `sameDevice`. I vecchi backup restano ripristinabili: i campi mancanti valgono vuoto. Il ripristino azzera `playlistSorts`, `playlistShuffles` e `smartMixOff`.
- Legate al dispositivo (mai nel backup): `deviceId`, `deviceName`, `trustedDevices`, chiavi Jam, `enrichMarkKey`, `recogPassAfter/Done`, `genreRereadAfter/Done`.

### Cache e pulizia

- `AppDataKind`: covers, database, imageMemory, jamCache, searchCache, catalogCache, suggestions, blurCopies, tagBackups, log, podcasts, radio.
- `clearableKinds` = `imageMemory, jamCache, searchCache, catalogCache, suggestions, blurCopies, radio`. Copertine e DB non si cancellano mai; i backup dei tag solo dal pulsante «Copie dei tag» (conferma).
- `CacheCleaner.clear()` salta la cache Jam se un Jam è attivo; le radio salvate restano.
- `StreamCache`: cartella `<appSupportDir>/stream_cache`, o `<volume>/stream_cache` sul volume scelto per i download (SD, `effectiveLocation`); cambia al riavvio, e `main` cancella quella vecchia al avvio successivo, dopo aver aperto la nuova (`dropLeftBehind`, volume salvato in `streamCacheVolume`, mai la cartella in uso), LRU per mtime. Il costruttore ha 500 MB di default, ma l'impostazione `streamCacheMb` parte da 1024 (256-8192); margine libero 500 MB. `open()` toglie i `.part` e le cartelle `.dl-*`. `setQueue` fissa le pin su `items.take(3)`: corrente e 2 successivi.
- `clearStreamCache` = `cache.clear(keep)` + `tracks.deleteUnplayedStreamRows(keepKeys)`: le righe con ascolti restano.
- Podcast: `podcast_cleanup.dart` (`autoDeleteDays`).
- Cache e cartella stream non si scansionano e non finiscono nel backup.

## Invarianti da non rompere

- Il DB è la fonte di verità; i file si toccano solo col doppio consenso dei tag.
- Mai cancellare righe utente in automatico: `missing = true`.
- Migrazioni mai distruttive; `kSchemaVersion` e `onUpgrade` si cambiano insieme; rigenerare con build_runner.
- Ogni vista della libreria filtra `libraryRowSql` (D-607); storico e statistiche usano `listenKinds`.
- Ogni scrittura che cambia `album_key` passa da `settleMovedCover`.
- `artistKey` è un formato salvato (`artist_infos`, `artist_lookups`, `artist_countries`, `dislikes.json`, backup). Lo protegge `test/services/online/artist_key_test.dart`: cambiarlo richiede una migrazione.
- I valori di `PlayContextKind` sono solo in aggiunta (l'indice è salvato).
- La scansione non marca `missing` se la radice non è raggiungibile.
- Il ripristino si applica prima di aprire il DB. Un errore lascia l'originale.
- Lavoro pesante (tag, zip, miniature) in `Isolate.run`.
- «Libera spazio» cancella solo file con firma intatta in `downloads.sig.json`, e solo dopo aver cambiato la riga (D-581, D-598): un file che l'app non ha scaricato non si tocca.

## Come si estende

- **Nuova colonna o tabella**: `tables.dart`, registrare in `@DriftDatabase`, alzare `kSchemaVersion`, aggiungere `if (from < N)` (controllare l'esistenza della colonna se il passo può ripetersi), build_runner, test di migrazione in `test/data`.
- **Nuovo dato nel backup**: aggiungerlo a `UserData` (`collectUserData`, `mergeUserData`), trattare l'assenza come vuoto, e se è legato al dispositivo aggiungere la chiave a `kDeviceBoundKeys`.
- **Nuova impostazione**: campo in `AppSettings` (`copyWith`), lettura/scrittura in `SettingsStore`, stringhe ARB nelle 6 lingue.
- **Nuovo campo di regola smart**: `RuleField` in `rule_ast.dart`, `rule_parser.dart`, `rule_sql.dart`; la ricerca lo eredita.
- **Nuova sorgente d'import**: reader in `services/import/` che produce righe `ImportRow`, profilo in `csv_profiles` se è CSV.
- **Nuovo tipo di dato ripulibile**: valore in `AppDataKind`, poi decidere se entra in `clearableKinds`.

## Trappole
- **Dove nascono i tombstone** (146.4, `SyncTombstoneRepository`; sempre nella transazione della cancellazione): `PlaylistRepository.delete` (playlist + favoritePlaylist), `FavoriteCollectionsRepository.remove`/`toggle` (favoriteAlbum/favoritePlaylist), `TrackRepository.setSaved(false)`/`deleteTrack(s)` su righe in streaming salvate (savedStream), `rekeyStream` (la chiave vecchia di una riga salvata o con il cuore), `setFavorite(Many)(false)` su righe in streaming (favoriteStream). Rimettere l'elemento (`add`, `saveStream`, `setSaved(true)`, cuore, apply del sync di una playlist) toglie il tombstone; il cuore scrive `favorited_at`. **Mai** per file sul disco né per righe locali (kind 0), mai per chiavi `unknown|…`, mai in `followAlbumKey` (che anzi toglie la riga orfana). Una cancellazione fuori dai repository (SQL diretto) non lascia tombstone: passare sempre di qui.
- **Orologio e tombstone** (fase 146): un tombstone con data futura (orologio sbagliato) non si legge dai backup (oltre `kTombstoneMaxFuture`), ma uno scritto qui con l'orologio avanti resterebbe fino a 180 giorni dopo; la potatura (`kTombstoneKeep`) tocca solo `deleted_at` > 0 e più vecchi di 180 giorni, quindi un orologio locale avanti di mesi può potarne di recenti.
- **Nessuna colonna futura `NOT NULL` senza default** (fase 188, F-309): un'app più vecchia che scrive righe su un DB riaperto dopo un ritorno (1.9.0 su v29) non conosce la colonna e l'inserimento fallirebbe. Ogni colonna nuova è nullable o ha un default; ogni passo di `onUpgrade` è ripetibile (`PRAGMA table_info` prima di un ALTER, `IF NOT EXISTS`) e gira nell'unica transazione di `onUpgrade`, che scrive anche `user_version`. Un DB con `user_version` più alta di `kSchemaVersion` non si apre e non si tocca (D-892, D-925, D-929, `NewerSchemaException`, schermata `DatabaseErrorApp`, che mostra anche ogni altro errore di apertura e da cui si prepara il ripristino di un backup per il prossimo avvio).
- **Id dopo il download** (fase 139): con il flusso in cache la riga ombra viene promossa (stesso id, kind 2 → 0); senza cache nasce una riga nuova e `_mergeShadowRow` lega coda (`replaceQueueId`) e voce online (`bindRow`) al nuovo id. La voce che sta suonando tiene il suo id negativo.

Dalle vecchie trappole (archivio `../storico/gotchas.md`):

- `lower()` di SQLite è solo ASCII, quello di Dart no: confrontare con `lower(trim(?))` su entrambi i lati.
- Gli artisti della libreria sono raggruppati per credito completo (`creditedArtists`, D-95).
- `CoverStore.saveFromBytes` salva sotto `sha1(key)`: non aspettarsi `manual:` nel DB.
- Mai passare file grandi come `Uint8List` su un MethodChannel: usare `saveFileAt` (canale `codecore/save`).
- I segreti Jam stanno in `jam_secrets.json` su desktop.
- Test su Windows: `deleteSync` di un file aperto lancia.

## Decisioni chiave

Link a `../decisioni.md`:

- D-24: la UI non tocca il DB.
- D-79 / D-83: lo streaming conta nello storico ma non nei blocchi Home.
- D-81: cache degli stream e righe ombra.
- D-95: artisti raggruppati per credito completo.
- D-435 / D-470: `followed` dei podcast.
- D-524: le playlist accettano righe ombra (kind 2).
- D-539: rinomina; i nomi interni `codecore` restano.
- D-923: quali brani sono orfani alla v29 (`kind` 0 senza cartella valida) e dove vanno.
- D-924, D-925, D-929: `user_version` nella transazione, database più nuovo, schermate d'errore all'avvio.
- D-926, D-928: brani nascosti da «Rimuovi cartella» e cartelle annidate (vedi «Controllo libreria»).

## Rimandi dal kickoff del 30/11 (schema)
Migrazioni previste, nell'ordine dei pacchetti (il numero vero è quello successivo a `kSchemaVersion` quando la fase parte; 26-28 sono fatte, vedi la tabella sopra): **26** `podcast_episodes.link` (Podcast, [`online.md`](online.md); **fatta** nella fase 174); **27** tabella `offline_files` (Offline e ripresa, [`riproduzione-e-coda.md`](riproduzione-e-coda.md); **fatta** nella fase 175); **28** tabelle `device_inventories` e `device_tracks` («Libreria e regole», sezione sotto). «Azioni complete» e «Trasloco» non toccano lo schema. Tutte additive: un backup fatto prima si ripristina (passo `onUpgrade`), uno fatto dopo su un'app più vecchia è rifiutato come oggi («backup from a newer app»).

## «Libreria e regole» (I-12, I-13, I-14, I-16) — «Controllo libreria» e «Versione migliore» costruiti (fase 177), regole su dispositivo, inventario e «Un anno fa oggi» costruiti (fase 178)
Requisiti R-346…R-366 in [`feature/feature-libreria-e-regole.md`](../feature/feature-libreria-e-regole.md). **Una migrazione, la 28 (fatta nella 178)**: tabelle `device_inventories(device_id TEXT PK, name TEXT, updated_at INT, total INT)` e `device_tracks(device_id TEXT, track_id INT REFERENCES tracks ON DELETE CASCADE, PRIMARY KEY(device_id, track_id))`. Il cestino dell'app **non** usa il DB (file e `meta.json` in una cartella dell'app). Controllo della libreria e «Un anno fa oggi»: nessuna migrazione.

**Controllo libreria (I-12, D-861, F-1006) — costruito in fase 177, a sezioni dalla fase 183.** `data/repositories/library_check_repository.dart` è l'unico cercatore della schermata `LibraryCheckScreen` (`ui/screens/library/library_check_screen.dart`, con `initialSection` per aprire una sezione): una regola per problema, `counts()` per il conteggio di ogni sezione, `rows(section)` per le sue righe, `duplicates()` per i gruppi e `markNotDuplicates` per «Non sono duplicati». Sezioni (`LibraryCheckSection`): niente trovato online (solo se > 0), senza dati (tag mancanti: artista, album, anno o genere vuoti; sulle librerie vere il conteggio è più alto di «artista e album»), senza copertina (`has_cover = 0`), senza testo (`lyrics_plain` e `lyrics_synced` nulli), non trovati (`missing = 1`), duplicati, illeggibili (file presente con durata o dimensione ≤ 0), bassa qualità (solo formati con perdita sotto 128 kbps; i lossless sono esclusi), non più disponibili online. Tutte le sezioni contano solo le righe `kind` 0 non nascoste (`ignored = 0`). Le query girano sull'isolate del DB (`driftDatabase`); i doppioni con `duplicate_finder.dart` (già in `Isolate.run`, quello della pulizia della fase 21), con **una sola tolleranza di 3 s** per tutta l'app (la costante sta nel finder). «Duplicati» rispetta `notDuplicates`, la cui chiave resta nelle preferenze fino alla fase 190. I brani nascosti da «Rimuovi cartella» (fase 188, D-882, predicato unico `hidden_by_folder = 1`) non contano come non trovati e non compaiono nelle viste: la rimozione (una transazione, `FolderRepository.remove`) dà ogni riga musicale (`kind` 0; le righe `kind` 1 e 2 non si toccano) della cartella alla cartella registrata più lunga che ancora la contiene (cartelle annidate: togliere la figlia la lascia al padre, togliere il padre lascia alla figlia le sue righe) e nasconde solo le altre (`hidden_by_folder = 1`, `missing = 1`, `folder_id = NULL`; nessuna riga cancellata). Aggiungere di nuovo la cartella (`FolderRepository.add`) le riporta subito (`folder_id`, `hidden_by_folder = 0`) con `missing = 1` finché la scansione non trova il file: un file cancellato nel frattempo finisce in «non trovati», dove si può dimenticare o ricollegare. Stessa logica del passo dati v29 (`adoptOrHideOrphanTracks`), che in più toglie il segno alle righe che una 1.9.0 ha rimesso in una cartella registrata. Ingressi: Libreria > ⋮ > «Controllo libreria»; Memoria e Impostazioni > Libreria aprono la sezione giusta. Sul desktop da 840 px la lista delle sezioni sta a sinistra e la sezione scelta a destra. La sua azione «tieni questo» è `DuplicateRepository.merge` di oggi, che sposta playlist, ascolti, tag, preferito e testi e nasconde gli altri senza toccare file (R-352 è già codice). «Non più disponibili online»: `services/library/stream_availability.dart` chiede la sorgente di ogni `kind` 2 salvato con un risolutore iniettabile, in serie, 1 s fra due, stop su 429 (come R93); l'esito vive in memoria per la sessione («non controllata» finché non si preme «Controlla»); solo gli esiti certi contano, gli errori di rete restano «non controllato»; un controllo annullato scarta i risultati parziali. Le azioni in blocco riusano: `EnrichmentService` (rispetta `userEdited` e i campi fatti a mano, D-117/D-121), ricerca copertina di oggi, «nascondi» = `ignored = 1`, «togli dalla libreria» (non trovati; non disponibili `kind` 2 → `setSaved(false)` con il suo tombstone di oggi), «scrivi i tag» = `TrackEditor.writeToFiles` solo con `writeTagsToFiles && tagsAlsoInFile`. Dopo un'azione (anche sostituzione e ripristino) si ricalcola (`ref.invalidate`). UI ed etichette TalkBack: vedi `ui-e-design.md`.

**Versione migliore (I-13, flavor full) — costruito, fase 177.** `services/library/better_version.dart`: ricerca della versione online (matcher della ricerca intelligente su titolo e artista), download con `YoutubeService.download` e `DownloadFormat.original` alla qualità più alta in `<appSupportDir>/better/` (mai in una cartella della musica). Foglio di confronto (`better_version_sheet.dart`) con `preview_player.dart` per i due ascolti e i valori letti da `TagReader`. «Bassa qualità» per durata si sa solo dopo la ricerca: la categoria di I-12 conta i kbps; **scelta risolta**: «troncato» = oltre 10 s più corto della versione online, segnato solo nel confronto dopo «Cerca una versione migliore» (R-353). `services/library/app_trash.dart`: cartella `<appSupportDir>/trash/<trackId>-<ms>[-N]/` (`-N` se esiste già) con il vecchio file e `meta.json` (percorso originale e colonne vecchie: `format`, `bitrate_kbps`, `size_bytes`, `mtime_ms`, `duration_ms`, `sha256`, campionamento).

**Flusso «Sostituisci» (costruito).** (1) Copia del vecchio file nel cestino, controllata per dimensione, e `meta.json` scritto per ultimo. (2) Nuovo file accanto al vecchio, stesso nome e nuova estensione (stessa estensione: si sovrascrive solo dopo il punto 1). Su Android un file non creato dall'app si toglie solo col dialogo di sistema (`MediaDeleteBridge`, `createDeleteRequest`, R72) e il nuovo si scrive via MediaStore nello stesso `RELATIVE_PATH`: **da verificare sul telefono**. (3) In una transazione la **stessa riga** prende `path`, `format`, `bitrate_kbps`, `size_bytes`, `mtime_ms`, `duration_ms`, `sha256 = null`: id, playlist, ascolti, preferito, testi e copertina restano (R-356). (4) Cancellazione del vecchio originale. (5) Tag dal DB via `SafeTagWriter` solo con la scrittura accesa (R-358). «Ripristina» passa dal file nuovo (cancellato per primo con lo stesso percorso della sostituzione: un rifiuto lascia tutto com'era), poi rimette il vecchio file e i suoi valori dal `meta.json`, infine toglie la voce. Pulizia dopo 30 giorni all'avvio (`startupSettledProvider`), con orologio iniettabile e la data più recente fra `meta.json` e cartella; cancella solo dentro `trash/` e `better/`. Windows: la sostituzione con stessa estensione senza distinzione di maiuscole è scritta ma non provata su Windows.

**Regole «su questo dispositivo» e «su un altro» (I-14) — costruito, fase 178.** Nomi canonici `scaricato-qui`, `solo-streaming`, `in-offline`: con il trattino, perché un nome a parola singola o con spazio colliderebbe con testo libero e parole già in uso nelle regole salvate (R-362); una parola del genere fra virgolette resta testo anche al nuovo salvataggio (risolve anche `"preferiti"`). Il campo si scrive `su:<id>` (l'id del dispositivo, mostrato col nome); i testi `su:xyz` salvati prima, che erano testo libero, ora significano il campo (deviazione da R-362, provata con un fuzz differenziale di 20000 testi senza le parole nuove: nessuna differenza). `rule_ast.dart`: tre `RuleFlagKind` nuovi (`downloadedHere` = `kind = 0 AND missing = 0`; `streamOnly` = `kind = 2` senza riga in `offline_files`; `offline` = `kind = 2` con riga in `offline_files`) e un `RuleField.device` (etichetta canonica `su`). In `rule_sql.dart` il campo diventa `CASE WHEN EXISTS(SELECT 1 FROM device_inventories WHERE device_id = ?) THEN EXISTS(SELECT 1 FROM device_tracks d WHERE d.device_id = ? AND d.track_id = t.id) ELSE NULL END`: con un dispositivo mai sincronizzato vale NULL, quindi **né `su:X` né `-su:X` danno brani** (R-361) senza un caso speciale per la negazione. L'editor (`smart_playlist_editor.dart`) propone i dispositivi `mine` di `TrustedDevices` e mostra «aggiornato il <data>» da `device_inventories.updated_at`. `watchByRules` osserva anche le due tabelle nuove (`readsFrom`), così la playlist cambia quando arriva un inventario.

**Inventario — costruito, fase 178.** Migrazione 28 fatta, con l'indice `device_tracks_track` su `device_tracks(track_id)` (`CREATE INDEX IF NOT EXISTS`) per la cascata alla cancellazione di un brano. Salvato dopo ogni sync verso un `mine`, ricontrollato che sia ancora `mine` prima di scrivere; cancellato quando il dispositivo è revocato o non è più «mio»; un errore di lettura della risposta lascia la copia vecchia. Le due tabelle viaggiano nella copia completa del DB (`VACUUM INTO`) come `offline_files`: non c'è un gancio per escluderle (vedi la nota di deviazione della fase 178 e `prossimi-lavori.md`). Il confronto di 20000 `TrackRef` gira sul thread UI (240 ms la scrittura più 535 ms il resolver su desktop, soglia 5 s).  Rotta fidata `GET /sync/inventory` in `buildSyncRouter` (solo `isMine`, come impostazioni e ascolti): `{v: 1, at, tracks: [TrackRef]}` dei brani `kind` 0 presenti e non nascosti, al massimo `kMaxSyncItems` (20000). Chi riceve risolve ogni `TrackRef` con `TrackResolver` (lo stesso criterio di «Continua qui», D-779: relPath → titolo|artista con durata → sha256 → nome del file; pareggio = nessuno) e riscrive in una transazione le righe di quel dispositivo (i brani che qui non ci sono si scartano: una regola lavora solo su righe locali). Si chiede alla fine di ogni sync verso un `mine`; un nodo vecchio risponde 404 → `SyncClient.inventory()` dà null, sync riuscita, nessun inventario (R-362, D-07). Un dispositivo tolto dai fidati perde le sue righe. Dettagli di trasporto in [`sync-backup-jam.md`](sync-backup-jam.md).

**«Un anno fa oggi» (I-16) — costruito, fase 178.** Per ogni anno passato la finestra è `[giorno − 3, giorno + 4)`, compreso lo sconfinamento in gennaio per le date di fine anno; il gruppo serve ≥ 5 brani; la riga si aggiorna a mezzanotte (la chiave del provider è la data locale) e quando cambiano gli album (`albumsProvider` come segnale). `PlayHistoryRepository.yearAgo(DateTime now)`: per ogni anno passato dal primo ascolto, la finestra locale `[giorno − 3, giorno + 4)` calcolata in Dart (`DateTime` normalizza fine mese, fine anno e 29 febbraio), una query con gli intervalli in OR su `played_at` (indice `plays_at`), join a `tracks` con `kind = 0`, non sparite e non nascoste (D-83: niente streaming), raggruppate per anno e ordinate per ascolti nel periodo; gruppo solo con almeno 5 brani. Provider con la data locale come chiave (cambia a mezzanotte), riga in `home_bottom_rows.dart` dopo `_MonthBlock`, «suona» = `playFromList` nell'ordine mostrato. Gli ascolti **viaggiano già** fra i dispositivi `mine`: `GET /sync/collections` manda gli ultimi 20000 `plays` (`PlaylistSyncRepository.plays`, solo con `recordHistory`), uniti nella tabella locale: la riga mostra anche ciò che si è ascoltato sugli altri dispositivi `mine` (gli appunti del kickoff che dicevano il contrario sono superati), ma non gli ascolti più vecchi dei 20000 più recenti dell'altro.

**Invarianti.** Nessun file cancellato fuori da `trash/` e `better/`; un doppione «non tenuto» si nasconde, non si cancella; la scrittura dei tag solo via `SafeTagWriter`; regole salvate prima leggono uguale (i nomi nuovi non collidono con quelli di oggi); l'inventario non tocca `/sync/playlists` né `/sync/collections`.

**Punti di prova.** Repository del controllo con un DB in memoria (un brano per categoria, un nascosto); risolutore finto per «non disponibili»; downloader finto e `TagReader` finto per I-13 con cartella temporanea e **file sentinella**; `app_trash` con orologio finto (31 giorni; ripristino al giorno 5); parser e `rule_sql` (andata e ritorno del testo, NULL senza inventario); sync con due nodi in memoria e un nodo vecchio senza la rotta; `yearAgo` con `nowMsOverride` (28/11/2025, 1/12/2024, 4 brani).
