> **Aggiornamento dopo le risposte dell'utente (2026-12-04):** «Rimuovi cartella» **nasconde** i brani (D-882): serve uno stato distinto da `missing` (per esempio `hidden_by_folder` o una tabella delle cartelle rimosse), con ascolti, statistiche e playlist intatti e ritorno automatico se la cartella si riaggiunge. Dove questo documento dice `missing=1` + `folder_id=NULL` per F-304, vale questa nota.

# Direzione (giro 3) — structure, data, deps

Refactor «audit-completo» · bozza del 2026-12-04 su commit f168bf2f · fonti: `docs/refactor/audit-completo/analisi.md` (§ Scelte), righe del 2026-12-04 di `docs/decisioni.md`, `docs/architettura/*`, `docs/01-regole-di-lavoro.md`, codice letto con `codegraph explore` e grep, `flutter pub outdated` del 2026-12-04, CHANGELOG in `~/.pub-cache` e su pub.dev.

Regole che valgono per tutto il documento:

- **Passi piccoli, sempre verdi.** Un passo = un commit = una trasformazione con nome (Move Function, Extract Class, Introduce Parameter Object, Replace Type Code…), `flutter analyze` pulito e test mirati verdi dopo ognuno. Mai struttura e comportamento nello stesso commit: le correzioni di bug dei rilievi (F-102, F-1300, F-1301…) entrano in commit separati, prima o dopo lo spostamento, mai dentro.
- **Prima la rete, poi il taglio.** Ogni grande cambio elenca i test di caratterizzazione da scrivere **prima** del passo 1. Se un test di caratterizzazione mostra un comportamento strano, si registra com'è (non si corregge nello stesso passo).
- **Strangler con `export`.** Un tipo o una funzione che cambia casa lascia per un passo un `export` nel file vecchio: gli importatori compilano; il passo dopo (meccanico) li aggiorna; l'ultimo toglie l'`export`.
- **Formati salvati e di filo invariati.** Nessun intero, stringa o chiave salvata cambia significato; ogni cambio di filo verso la 1.9.0 è vietato (LAN, Jam, «Continua qui», trasloco).

Punteggio attuale (diagnosi di refactoring-patterns): **4/10**. Passano «test verdi prima», «odore nominato», «commit per passo», «più leggibile dopo»; non passano metodi corti (15 build > 150 righe, `restore()` 288, `_loadCurrent` ~277), una ragione per classe (Large Class: `CodecoreAudioHandler`, `SettingsStore`, `TrackRepository`, `ShareHubNotifier`), duplicazione (Range ×5, `.part` ×9, `Dio(` ×17, IN-list ×17, sha256 ×6), polimorfismo (Primitive Obsession: id col segno, `kind` int, chiavi playlist stringa, `JamMessage` mappa, unioni scritte come nullable). Abbassato di 1 per la gravità della classe-Dio. Questa direzione porta a 9-10: Extract Class sulle quattro classi-Dio, Extract Function sui metodi lunghi, un aiuto condiviso per ogni copia, Replace Type Code con enum/extension type/classi sealed.

---

## 1. Struttura — architettura di arrivo

### 1.1 Strati e direzioni ammesse

| Strato | Contiene | Può importare | Non importa mai |
|---|---|---|---|
| `lib/core/` | utilità senza stato (come oggi) **più** i tipi di valore e le funzioni pure di dominio, in sottocartelle per area: `core/online/`, `core/library/`, `core/audio/`, `core/share/`, `core/text/`, `core/files/`, `core/theme/`, `core/daylist/`, `core/tags/` | solo `core/`, `dart:*`, `package:flutter/foundation.dart` e pacchetti puri (`path`, `crypto`, `collection`, `intl`) | `data/`, `services/`, `providers/`, `ui/`, drift, Riverpod, `flutter/material` |
| `lib/data/` | drift (`db/`), repository, `settings/` (store e chiavi), `rules/` (linguaggio delle regole), `backup/` (DTO del formato backup e risolutore di `TrackRef`), helper SQL (`db/chunked.dart`) | `core/`, drift, `shared_preferences` (solo dentro `data/settings/`) | `services/`, `providers/`, `ui/` |
| `lib/services/net/` (nuova) | infrastruttura di rete comune: fabbrica `Dio`, `WebClient`, `RetryPolicy`/`WindowLimiter`, risposta HTTP a intervalli (Range) | `core/`, `dio`, `shelf` | ogni altra cartella di `services/`, `data/` |
| `lib/services/<dominio>/` | logica senza UI per dominio (audio, online/*, share, jam, import, …) | `core/`, `data/`, `services/net/`, altre cartelle di servizi **senza cicli** | `providers/`, `ui/`, `package:flutter/material.dart` |
| `lib/providers/` | Riverpod: stato, controller, porte verso la UI | `core/`, `data/`, `services/` | `ui/` |
| `lib/ui/` | presentazione; anche `ui/theme/theme_providers.dart` (costruisce `ThemeData`) | `core/`, `providers/`, `l10n/` | `data/` (repository e `databaseProvider`, D-24), `services/` salvo tipi di valore in `core/` |

Regola semplice per sapere dove va un tipo: **un tipo di valore scende allo strato più basso che lo usa**. Se è puro Dart va in `core/<area>/`; se ha bisogno di una riga drift (`Track`) va in `data/<area>/`. Un servizio non ospita mai un tipo che `data/` legge.

Fra le cartelle di `services/` non serve un ordine di livelli scritto a mano: basta che il grafo delle cartelle sia aciclico.

**Come si fa rispettare** (passo W0, prima di ogni spostamento): `test/ui/architecture_test.dart` (46 righe oggi) diventa un test a cricchetto con una lista di eccezioni che può solo accorciarsi:

1. direzioni della tabella sopra, per import relativi e `package:codecore/`;
2. nessun ciclo fra cartelle di `services/` (componenti fortemente connesse sul grafo delle cartelle);
3. file non generati ≤ 600 righe e metodi `build` ≤ 150 righe (D-873, F-915), con le 33 + 15 eccezioni di oggi scritte nel test;
4. un'eccezione tolta dal codice ma rimasta nella lista fa fallire il test (la lista non marcisce).

Lo script di misura dei confini usato per questa bozza (cicli e import `data → services`) è in `/tmp/claude-1000/s/984213130332/scratchpad/edges.py`: si porta nel test come funzione Dart.

### 1.2 Dove vanno le cose

- Infrastruttura di rete (HTTP client, retry, rate limit, Range): `services/net/`.
- File su disco (scrittura atomica, `.part`, nomi unici, impronte sha256): `core/files/`.
- Chiavi delle preferenze, insiemi «legate al dispositivo» e «legate agli id»: `data/settings/pref_keys.dart`.
- Linguaggio delle smart playlist (`rule_ast`, `rule_parser`, `rule_sql`, `rule_rewrite`, `rule_country`): `data/rules/` (oggi in `services/library/rules/`, importato da 5 repository).
- Formati di filo e di backup (`TrackRef`, `UserData`, payload di sync, snapshot Continue): tipi in `core/share/` o `data/backup/`, mai in un servizio che `data/` legge.
- Un provider che costruisce widget o temi sta in `ui/`; un provider che ha bisogno di disegnare (scheda di condivisione) riceve il disegnatore come porta dalla UI.
- `online/` (89 file, F-109) dopo i cicli si divide in `online/catalog/` (Deezer, iTunes, MusicBrainz, Wikipedia, AcoustID, InnerTube, `ytm_*`), `online/ytdlp/` (servizi yt-dlp, `YoutubeService`, `DownloadQueue`, `DownloadIndex`), `online/enrich/` (`enrich_*`, crediti, `second_opinion`, `channel_detector`), `online/search/` (`smart_search`, `query_cleaner`, `query_match`, `merge_results`); `lrc_parser` e `lyrics_translator*` in `services/lyrics/`; `media_publisher` in `services/files/` (lo usano download, condivisione e tag). Solo spostamenti, dopo 1.3.

### 1.3 Spezzare i cicli

Misurato oggi (import per cartella, file generati esclusi):

**a) `data/` importa `services/` — 29 import da 13 cartelle** (il grafo «`services → data`» dell'architettura diventa un ciclo). Cosa si sposta:

| Importato da `data/` | Nuova casa | Note |
|---|---|---|
| `services/stream/stream_key.dart` (5) | `data/repositories/stream_key.dart` accanto a `track_kinds.dart` | usa `Track`; i servizi lo importano da lì |
| `services/backup/user_data.dart`, `track_resolver.dart`, `backup_db_reader.dart` (9) | `data/backup/` | DTO del formato e risolutore su righe; `TrackRef` esce in `core/share/track_ref.dart` (F-1210) |
| `services/online/youtube_service.dart` tipi (3, e 84 importatori in `services/`) | `core/online/yt_types.dart`: `MediaSource`, `YtResult`, `DownloadFormat`, `AudioQuality`, `DownloadOptions`, `DownloadProgress`, `YtErrorKind`, `YtException`, `PlaylistListing`, `downloadIndexKey`, miniature | l'interfaccia `YoutubeService` resta in `online/ytdlp/`; `uniquePath` va in `core/files/` (F-130) |
| `services/recognition/track_identity.dart` (3, anche `settings_store`) | `core/library/track_identity.dart` | puro |
| `services/online/enrich_parts.dart`, `enrich_engine.dart` (da `recog_pass_query`) | costanti in `core/online/enrich_parts.dart` | la query non deve vedere il motore |
| `services/library/rules/*` (6) | `data/rules/` | |
| `services/library/duplicate_finder.dart` (2) | `data/library/duplicate_finder.dart` | lavora su righe |
| `services/audio/{audio_backend,equalizer,play_queue}` (da `settings_store`) | solo gli enum e i valori salvati (`PlayRepeat`, tipo di backend, bande EQ) in `core/audio/audio_prefs.dart` | |
| `services/daylist/{daylist_slots,mood_table}` | `core/daylist/` | |
| `services/online/{ytm_artist,credits}`, `services/share/track_meta.dart` | `core/online/`, `core/share/` | se usano righe drift: `data/` |
| `services/share/{collection_sync,playlist_sync,tables_sync}` (da `playlist_sync_repository`) | i payload (`TombstoneData`, parse di playlist) in `core/share/sync_payloads.dart`; la logica di fusione resta in `services/share/` | |
| `services/{releases/release_diff,radio/radio_station,podcast/podcast_models,tags/tag_reader (TagInfo)}` | `core/<area>/` | modelli puri |

**b) Sei cicli fra cartelle di servizi** (F-108):

| Ciclo | Lato che resta | Lato che si rompe | Come |
|---|---|---|---|
| `audio ↔ online` | `audio → online` sparisce del tutto | `audio` usa tipi yt, `google_thumb`, `vanished_tracks`; `online/artist_link_resolver` usa `OnlineEntries` | tipi e `google_thumb` in `core/online/`; `vanished_tracks` passa al handler come callback (come `onStreamGone`); `artist_link_resolver` riceve `register(YtResult) → QueueId` come funzione |
| `import ↔ online` | `import → online` | `online/{vanished_tracks,merge_results,deezer_match,…}` → `import/track_matcher` | chiave «stessa canzone» e `MatchThresholds` in `core/text/song_key.dart` e `core/library/match_thresholds.dart` (F-122, F-1205) |
| `karaoke_video ↔ online` | `karaoke_video → online` | `online/{yt_dlp_process_service,android_yt_dlp_service}` → `karaoke_video_source` | `KaraokeVideoStream` in `online/ytdlp/` (come dice già la doc) |
| `online ↔ recognition` | `recognition → online` | `online/enrich_*` → `track_identity`, `channel_detector` | `track_identity` in `core/library/`; `channel_detector` in `online/enrich/` |
| `online ↔ share` | `share → online` | `online/shared_text` → `share/share_fragment` | `share_fragment` (codec puro del frammento) in `core/share/`; `lrc_parser` in `services/lyrics/` |
| `online ↔ stream` | `stream → online` | `online/vanished_tracks` → `stream/stream_key` | `stream_key` in `data/` (vedi a) |

**c) Servizi e provider che importano `ui/`** (F-110, F-207): `CustomTheme`/`Palette` (dati) in `core/theme/` (sblocca `app_icon.dart` e `restore_service.dart`; via le due eccezioni di `architecture_test`); `share_card_renderer.dart` in `ui/share/`; `theme_providers.dart` in `ui/theme/`; `format_utils.dart` e `import_labels.dart` in `core/text/`; `external_share_actions` riceve un `ShareCardPainter` (porta definita in `providers/`, implementata in `ui/`).

**d) `player_providers ↔ shuffle_plus_providers`** (F-206). Oggi `player_providers` prende `ShuffleMode`, `libraryListKey`, `libraryMatchIdProvider`, `listKeyOf`, `listShuffleProvider`, `karaoke*Provider`, `similarFillProvider`; `shuffle_plus_providers` prende `audioHandlerProvider`, `onlineEntriesProvider`, `playContextProvider`, `currentTrackProvider`, `shuffleProvider` e una volta `playerControllerProvider` (in `listPlayingProvider`). Taglio:

1. `providers/player_streams.dart` (in basso): i provider di aggancio (`audioHandlerProvider`, `onlineEntriesProvider`, `playbackPersistenceProvider`, `playerErrorsProvider`), `PlayContext`/`playContextProvider` e i ~20 `StreamProvider` (posizione, durata, coda, corrente, shuffle, ripetizione, velocità, volume, righe ombra).
2. `providers/list_shuffle_providers.dart` (in basso): `ShuffleMode`, `ListShuffle`, `listShuffleProvider`, `listKeyOf`, `libraryListKey`, `libraryMatchIdProvider`.
3. `listPlayingProvider` passa in `player_providers` (è una domanda al controller).
4. `shuffle_plus_providers` importa solo i due file in basso; `player_providers` importa entrambi più `shuffle_plus_providers`. Ciclo chiuso.

### 1.4 Aiuti condivisi, creati una volta

Ogni aiuto entra con i suoi test, poi sostituisce **una copia per commit** (le copie hanno piccole differenze: il test della copia resta verde o la differenza si registra).

| Aiuto | File | Sostituisce | Rilievi | Note di progetto |
|---|---|---|---|---|
| `newDio({connect, receive, userAgent, validateStatus})` con valori di default (8 s / 15 s, `apiUserAgent`) | `services/net/http_factory.dart` | 17 `Dio(` (innertube, deezer_gw, issue_sender, update_installer, http_client, acoustid, jam_guest, lan_client, episode_downloader, radio_browser, …) | F-120, F-105 | `DioWebClient` e `WebClient` si spostano in `services/net/`; il client TLS per peer (`lan_client._secureDio`) si chiude in `finally` o si riusa per peer |
| `RetryPolicy` unica (tabella ritardi + jitter) | `services/net/retry_policy.dart` | 5 implementazioni (offline_runner, similar_queue, jam_guest, playlist_import_service, http_client) | F-121 | |
| `rangedFileResponse(File, Request, {contentType})` con la guardia sui numeri grandi di `lan_server` | `services/net/ranged_file_response.dart` | lan_server, jam_host ×2, continue_routes, move_routes ×3, offers | F-111 | test: 200 senza Range, 206, 416, intervallo aperto, numero > 2^53, file cambiato durante la lettura. Byte di risposta identici a oggi (filo 1.9.0) |
| `writeAtomic(File, bytes)` (tmp nella stessa cartella + `flush(flushToDisk: true)` + `rename`) e `AtomicJsonFile` (cache in memoria, una scrittura alla volta, `.bak`) | `core/files/atomic_file.dart` | ~10 tmp+rename (daylist_store, dislike_store, download_index, move_journal, radio_catalog, cover_store, cedict, background_image, restore dislikes) e `FileJamSecretStore` | F-119, F-300, F-310 | base del file delle impostazioni desktop (§ 2.6) |
| `PartFile.reserve(dir, base, ext, {jobId})`: riserva atomica del nome finale (segnaposto con creazione esclusiva, come `move_copy._claim`), `.part` unico per lavoro, `commit()` = rename, `abort()`, `sweep(dir)` dei residui | `core/files/part_file.dart` | 9 sequenze `.part`+rename (lan_client, episode_downloader, jam_cache, separation_service ×3, karaoke_video_cache, stream_preparer, offline_runner, backup_service, better_version, move_copy ×2) e `uniquePath` | F-119, F-102, F-1307 | la correzione di F-102 (due scritture, un `.part`) arriva **gratis** con la riserva atomica, ma in un commit suo con il test che la riproduce |
| `sha256OfFile(File, {isolate})` a flusso | `core/files/file_hash.dart` | 6 copie (file_hasher, update_installer, yt_dlp_updater, separation_service, cedict_download, move_routes, move_copy) | F-118 | `move_routes`/`move_copy` passano in isolate |
| `chunked<T>(List<T>, [500])` e `inChunks(ids, (chunk) => query)` | `data/db/chunked.dart` | 17 `i += 500` e i 50 `isIn(` non divisi (prima `getByIds`) | F-212, F-213, F-201 | test con 33 000 id |
| `songKey(title, {edition})` | `core/text/song_key.dart` | `matchTitleKey` e `libraryTitleKey` | F-122 | **prima** un test di caratterizzazione con 30+ titoli che registra l'uscita di entrambe; il flag riproduce ciascuna. Verificare con grep che nessuna delle due chiavi sia salvata (se lo fosse: formato stabile come `artistKey`) |
| `TrackRef.tryParse(Object?)` (tipi, tetti di lunghezza; unico parser) | `core/share/track_ref.dart` | `TrackRef.fromJson` + `parseTrackRef` (playlist_sync), `RemoteTrack.fromJson` | F-1210 | usato da `/want` (sync_routes:139), Continue, playlist_sync: un corpo errato dà 400, non 500. JSON prodotto identico |
| `PrefKeys` (una `const` per chiave) + `kDeviceBoundKeys` + `kIdKeyedKeys` + `kSyncedKeys` | `data/settings/pref_keys.dart` | literal in settings_store (133 chiamate), restore_service, backup_service, settings_sync, import_options, move_apply, folder_actions… | F-203, F-204, F-205, F-602, F-307 | test che elenca **tutte** le chiavi e obbliga a classificarne ogni nuova (come quello di settings_sync) |
| `KeyValueStore` (il sottoinsieme di `SharedPreferences` usato + `flush()`) | `data/settings/key_value_store.dart` | `SharedPreferences.getInstance()` in 21 file | F-205, F-114, F-300 | implementazioni: Android = `SharedPreferences`; desktop = file nostro (§ 2.6); test = memoria |
| `PlaylistRef` (esistente) con `settingsKey`, `offlineMark`, `parse`, e `forgetPlaylist(settings, ref)` | dove sta oggi `PlaylistRef` | 4 mini-formati in 7 file | F-1202 | stringhe salvate identiche (`'<id>'`, `'smart:<id>'`, `'s:<id>'`, `'p:<uuid>'`) |

### 1.5 Tipi (F-1200..F-1212) senza cambiare i formati salvati

| Rilievo | Tipo | Perché il formato non cambia | Passi |
|---|---|---|---|
| F-1200 | `extension type QueueId(int value)` con `TrackId? get trackId` (null sotto 0) e `extension type TrackId(int value) implements int` | gli extension type non esistono a runtime: stessi `int` in coda, DB, prefs | (1) introdurre i tipi in `core/audio/queue_id.dart`; (2) `OnlineEntries` restituisce `QueueId`; (3) il handler e `PlayQueue` lavorano in `QueueId` (insieme alle estrazioni di 1.7.1); (4) le API di scrittura raggiungibili da un id di coda (preferito, playlist, ascolti, testi, tag) prendono `TrackId`; i 50 `isOnlineId(` spariscono uno per file. `MediaItem.id` (`'radio:'`, `'online:'`, `'<int>'`) resta: è un formato verso audio_service/Android Auto |
| F-1201 | `enum TrackKind { music, episode, stream }` con `intEnum<TrackKind>()` in drift | drift salva l'indice: 0, 1, 2 come oggi; colonna sempre INTEGER, nessuna migrazione | un test fissa `TrackKind.values.map((k) => k.index) == [0,1,2]`; le stringhe SQL interpolano `TrackKind.x.index`; i 28 literal spariscono a gruppi per cartella |
| F-1202 | `PlaylistRef` (vedi 1.4) | stesse stringhe | |
| F-1203 | enum per `offlineLists` (`favorites`, `daylist`, `recent`), `podcastEpisodeOrder` (`newest`, `oldest`), valori di `playlistShuffles` (`ShuffleMode`) letti con `values.asNameMap()` | i nomi degli enum sono esattamente le stringhe salvate oggi; un test fissa i nomi | un valore sconosciuto si scarta con `AppLog.w` (come oggi per gli shuffle) |
| F-1204 | `copyWith(clearLibraryGrid: true, …)` e `writeSettings` che rimuove `libraryGridChosen` | nessuna chiave nuova | |
| F-1205 | `AppSettings._normalized()` usato da lettura e `copyWith`; `MatchThresholds` dentro `AppSettings`, clampato nel costruttore | chiavi `importSureThreshold`/`importReviewThreshold` invariate | i 4 lettori e `settings_sync` usano lo stesso tipo |
| F-1206 | `sealed class LibraryEntry` (`PlaylistEntry`, `SmartEntry`, `AlbumEntry`, `ArtistEntry`) | modello solo in memoria | `switch` esaustivo, via i `!` |
| F-1207 | `sealed class ActivityRef` (`DownloadRef(int)`, `ImportRef(int)`, `TransferRef(OutgoingOffer)`, il `PodcastDownloadRef` esistente) + `enum ActivityStatus` | solo in memoria | |
| F-1208 | costruttori espliciti per stato di `DownloadItem` (in download azzera `progress/error/retryDelay`; `path` solo su done) | solo in memoria | |
| F-1209 | `sealed class JamMessage` con una sottoclasse per valore di `JamMsg`, costruita in `_schema` (parse, non validate, come `JamCommand`) | stessi byte sul filo: codifica invariata, provata dai fixture 1.9.0 (1.7.5) | vedi 1.7.5 |
| F-1210 | `TrackRef.tryParse` (vedi 1.4) | JSON identico | |
| F-1211 | `JamResult.ok(JamState state)` non nullable; `kLeaseHexLength`/`kSecretHexLength` condivise fra `continue_leases.dart` e `continue_snapshot.dart`; `assert(index < tracks.length)` | valori delle costanti uguali a oggi (16/48) | |
| F-1212 | flag `clearX` o costruttori per fase in `MoveState`, `JamUiState`, `SmartSearchState` | solo in memoria | quando la classe si tocca nello spezzamento del suo file |

### 1.6 Prima → dopo

| Prima (modulo/file) | Dopo (casa/forma) | Rilievi |
|---|---|---|
| `services/audio/codecore_audio_handler.dart` 2475 righe | facciata `CodecoreAudioHandler` ≤ 600 (interfaccia audio_service + coordinamento) + `radio_session.dart`, `karaoke_link.dart`, `playable_finder.dart` (offline/disponibile, condiviso con `stream_providers`), `listen_tracker.dart`, `episode_bookmarks.dart`, `resume_restorer.dart`, `media_session_publisher.dart` (+ browse), `track_loader.dart` (+ `load_failure_policy.dart`), `remote_link.dart` | F-100, F-1331, F-101, F-126, F-1200 |
| `services/import/playlist_import_service.dart` 1315 | facciata `PlaylistImportService` + `import_flags_store.dart` (su `KeyValueStore`), `import_matching.dart`, `import_downloads.dart`, `import_runner.dart` (`_process` spezzato); via il flag `streaming` | F-114, F-115, F-113 |
| `services/jam/remote/jam_protocol.dart` 1090 | `jam_channel.dart`, `jam_handshake.dart`, `jam_codes.dart` (QR, annunci, lobby), `jam_schema.dart`, `jam_message.dart` (sealed); `jam_protocol.dart` resta come barile di `export` | F-116, F-1209 |
| `providers/share_hub.dart` 1170 | `ShareHubNotifier` (stato) + `services/share/hub_server.dart` (`_ensureRunning`, rotte), `hub_offers.dart` (`accept` a passi), `hub_pairing.dart` (`_pinOf`), sweep dei lease accanto a `ContinueLeases` | F-208, F-206 (F-209) |
| `providers/player_providers.dart` 1107 | `player_streams.dart`, `list_shuffle_providers.dart`, `player_controller.dart`, `play_from_search.dart`, `similar_session.dart` | F-206 |
| `data/settings/settings_store.dart` 1232 | `pref_keys.dart`, `key_value_store.dart` (+ `json_file_store.dart` desktop), `app_settings.dart`, codec per dominio (`settings/codecs/{appearance,playback,library,enrich,online,offline,jam,window}_codec.dart`), `playback_session_store.dart`, `SettingsStore` facciata | F-203, F-202, F-204, F-205, F-300, F-1203..F-1205 |
| `data/repositories/track_repository.dart` 1552 | `TrackRepository` (letture e scansione) + `stream_row_repository.dart`, `lyrics_repository.dart`, `cover_rows_repository.dart`, `track_write_repository.dart`; `data/db/chunked.dart` | F-210, F-212, F-213 |
| `providers/jam_providers.dart` 1081, `continue_providers.dart` 877, `move_providers.dart` 657 | modelli e porte (`*_models.dart`) separati dai controller; `sendTo` di Continue a passi | F-211, F-1212 |
| `providers/shuffle_plus_providers.dart` 607 | perde `ListShuffle` e `listPlayingProvider` (1.3 d) | F-206 |
| `services/jam/jam_host.dart` 753, `services/share/offers.dart` 689 | router a un metodo gestore per rotta (`buildRouter` da 214-221 righe) + `rangedFileResponse` | F-112, F-111 |
| `services/jam/remote/jam_bridge_host.dart` 725 | lettori tipizzati di `JamMessage`; ospite/ponte separati per ruolo | F-1209 |
| `services/online/musicbrainz_client.dart` 746, `smart_search.dart` 694, `recognition/track_recognizer.dart` 675, `stream/stream_preparer.dart` 667, `shuffle_plus/shuffle_plus_controller.dart` 667, `karaoke/separation_service.dart` 640 | Extract Function sui metodi > 60 righe (`_run`, `_gather` 232, `_fill` 125…), un passo per fonte; parser di risposta separati dai client | F-132, F-113, F-123 |
| `data/repositories/podcast_repository.dart` 644, `playlist_sync_repository.dart` 610 | letture / scritture / potatura episodi (F-317) in file separati | F-317 |
| `data/db/tables.dart` 642 | `data/db/tables/{library,playlists,import,podcast,online,sync}.dart` + barile `tables.dart` | F-305 |
| `services/backup/user_data.dart` 618 | `data/backup/user_data.dart` + `core/share/track_ref.dart` | F-1210 |
| `services/online/` 89 file | `online/{catalog,ytdlp,enrich,search}/`, tipi in `core/online/` | F-108, F-109, F-130 |
| UI > 600: `track_actions` 997, `track_row` 878, `settings_pages` 792, `library_screen` 790, `now_playing_cards` 733, `now_playing_screen` 723, `podcast_detail_screen` 642, `queue_sheet` 632, `online_results` 620 | widget estratti in file fratelli nella cartella della schermata, ognuno con `ref.watch(select)` stretto | F-407, F-214 |
| 15 build > 150 (`daylist_settings` 245, `library_screen` 238, `playlist_detail_screen` 217, `smart_playlist_editor` 179, `resume_rows` 179, `playlist_sheet`, `artist_page_screen`, `app_shell`, `queue_sheet`, `online_song_row`, …) | build ≤ 150, rami in widget privati | F-407 |
| `main.dart` repository creati a mano | stessi oggetti messi negli override (`trackRepositoryProvider`…) | F-219 |
| family stream senza autoDispose | `.autoDispose` salvo quelli della barra in basso | F-200 |

### 1.7 Percorsi a piccoli passi

#### 1.7.1 `CodecoreAudioHandler` (F-100)

Rete prima del passo 1 (31 file in `test/services/audio/`, ottima base; mancano):

- `restore()` con coda mista libreria/online/radio, posizione su corrente online (F-1300), coda di sole voci online (F-1301): registrano il comportamento **attuale**; le correzioni arrivano dopo, in commit propri, quando `ResumeRestorer` esiste.
- `_availableIndex`/salto offline con coda da 10 000 voci e nulla riproducibile: numero di letture DB e tempo (F-101).
- karaoke: `karaokeChanged` con origine assente, cambio durante il caricamento.
- `next_window.dart` (F-127): token scaduto.
- un test d'insieme che registra la sequenza di `playbackState`/`mediaItem` pubblicati in 6 scenari (avvio, salto, errore URL, fine coda, radio che cade, Jam remota), così ogni estrazione prova che la pubblicazione non cambia.

Passi (ognuno: Extract Class + delega dal handler, test verdi, commit):

1. `ListenTracker` (`_tickPlayed`, `setPlayContext`, `_beginListen`, `_flushListen`, `_endListen`): il più isolato, prova il modello di porta (costruttore con le funzioni che servono: `now`, `repo`, `currentTrack`).
2. `EpisodeBookmarks` (`_saveResume`, `episodeHeardByHand`, `episodeUnheardByHand`, `_markResumed`, `_tell`, `_markHeard`, `_writeResume`, `_forgetBookmarkOfFinished`).
3. `RadioSession` (`playStations`, `_leaveRadioMode`, `_streamUri`, `_notifyRadioStart`, timer, `_scheduleRadioRetry`, `_reconnectRadio`, `_onRadioDrop`, `_onStreamTitle`, `_setOnAir`, `_radioWentStale`, `_stopRadioForJam`); in un commit separato il `_reconnectRadio` che cattura tutto e logga (F-1112).
4. `KaraokeLink` (`_setKaraoke`, `karaokeChanged` spezzato, callback karaoke).
5. `PlayableFinder` (`_skipOffline`, `_availableIndex`, `_jumpToAvailable`, `_offlineSkipTarget`, `_nextFile`, `_plainNextFile`, `_isRemoteEpisode`), poi in un commit suo **un solo predicato a lotti** usato anche da `stream_providers.dart:146-166` (F-101) e `PlayQueue.items` come `UnmodifiableListView` (F-126).
6. `MediaSessionPublisher` (`_toMediaItem`, `_publish`, `_park`, `getChildren`, `getMediaItem`, `search`, `playFromMediaId`).
7. `RemoteLink` (`attachRemote`, `_showRemote`).
8. `TrackLoader` (`_loadCurrent` ~277 righe spezzato in fasi: scegli sorgente, prepara, lega riga ombra, avvia; `_loadStart`, `_bindShadow`, `_onUrlError`, `_recoverFromUrl`, `_syncPreparer`, `retryShadow`) e `LoadFailurePolicy` (`_onLoadFailure`, `_goIdle`, `_cutShort`, `_failCut`, `_onLanCut`, `_onStreamCut`, contatori). È il passo più rischioso: ultimo, con i test d'insieme.
9. `ResumeRestorer` (`restore()` 288 righe + il protocollo oggi diviso con `playback_persistence.dart:57-91`, F-1331); poi, commit separati: F-1300, F-1301, F-1303.
10. `QueueId` (F-1200) sulle API del handler, ora piccole.

Arrivo: facciata ≤ 600 righe; ogni collaboratore ≤ 400; nessun nuovo `unawaited(` senza `catchError` che logga.

#### 1.7.2 `PlaylistImportService` (F-114)

Rete: `playlist_import_service_test.dart` esiste; aggiungere caratterizzazione di `recoverAfterRestart` (ripresa una sola volta, non quelli in pausa, D-564), `pause/resume/cancel/retry/skip`, `sync` con voci tolte dalla fonte (stato 9), fallimento di download con retry, avanzamento nel Registro (una riga, D-565).

Passi: (1) `ImportFlagsStore` su `KeyValueStore`, iniettato (via le 3 `SharedPreferences.getInstance()`); (2) togliere `streaming: () => true` e il ramo morto (F-115) — commit a parte, dopo aver coordinato con F-1000; (3) Extract Class `ImportMatching` (abbinamento, `track_matcher`); (4) `ImportDownloads` (accodamento a `DownloadQueue`, `_finishDownload`); (5) `ImportRunner` (`_process` 114 righe a passi); (6) la facciata conserva l'API pubblica elencata in `libreria-e-dati.md`.

#### 1.7.3 `jam_protocol.dart` + `JamMessage` (F-116, F-1209)

Rete **prima di toccare il filo** (vale anche per LAN e Continue): fixture `test/fixtures/wire/1.9.0/` registrati con il codice di oggi (commit f168bf2f): un messaggio per ogni valore di `JamMsg` (in chiaro, prima di AEAD, e cifrato con chiavi di test fisse), annunci/QR/codici lobby, `ContinueSnapshot` con e senza `lan`, `TrackRef`, risposte di `/sync/*`, offerte. Il test: il codice nuovo legge ogni fixture e, per i campi deterministici, riscrive gli stessi byte. `jam_protocol_test.dart` (ordine crittografico) resta com'è.

Passi: (1-4) Move Function in file nuovi, uno per gruppo (canale, handshake, codici, schema), `jam_protocol.dart` diventa barile `export`: importatori invariati; (5) `sealed class JamMessage` accanto al tipo attuale: `_schema` costruisce la sottoclasse e il vecchio `body`/`type` restano come getter; (6) `remote_jam_guest.dart:338-404` legge i campi tipizzati; (7) `jam_bridge_host.dart:386-419` idem; (8) via `body` dall'API pubblica (resta solo nel codec); `switch (msg)` esaustivo.

#### 1.7.4 `share_hub.dart` (F-208, F-206/F-209)

Rete: 5 file `share_hub_*_test.dart` esistono; aggiungere caratterizzazione di `accept` (riuscita, file che fallisce a metà con «done» al mittente — D-848 —, annullo, Android 11+ via MediaStore, doppio accept dello stesso nome), di `_ensureRunning` (porta occupata, TLS che non parte) e dello sweep dei lease.

Passi: (1) sweep lease/notifica in `services/share/` accanto a `ContinueLeases`; (2) `HubServer` (avvio, rotte); (3) `accept` in passi nominati (convalida → riserva nomi con `PartFile` → scarica → pubblica → chiudi), ognuno metodo di `HubOffers`; (4) `HubPairing` (`_pinOf` e abbinamento). Il notifier tiene solo stato e chiamate. HTTPS per la modalità PIN (F-103) arriva dopo, su `HubServer`, con HTTP lasciato per la 1.9.0.

#### 1.7.5 `player_providers.dart`

Rete: test di `PlayerController` sulle azioni dei percorsi più usati (suona dalla libreria, cerca e suona, casuale su tutto, gestire la coda) e un test che `listPlayingProvider` segue `queueChanges`. Passi: 1.3 d (1-4), poi Extract Class `PlayFromSearch` (`playFromSearch` 76 righe) e `SimilarSession`/`similarFill`; `PlayerController` sotto 600.

#### 1.7.6 `settings_store.dart` (F-203, F-202, F-204, F-205)

Rete: `settings_store_test.dart` esiste; aggiungere (a) un **giro completo** che scrive un `AppSettings` con ogni campo non di default, rilegge e confronta; (b) un fixture `test/fixtures/prefs/1.9.0.json` con le preferenze reali di oggi (tutte le chiavi, tipi veri) che il codice nuovo deve leggere in un `AppSettings` uguale a quello del codice vecchio; (c) il test di classificazione delle chiavi (1.4).

Passi: (1) `PrefKeys` e sostituzione dei literal, file per file (store, restore, backup, sync, import, move_apply); (2) `KeyValueStore` con implementazione `SharedPreferences`, lo store lo usa; poi i 21 file uno alla volta (resta fuori `jam_secret_store`, D-269); (3) `AppSettings` nel suo file; (4) codec per dominio, estratti uno alla volta da `readSettings` (103 righe) e `writeSettings` (96); (5) `writeSettings(old, new)` scrive solo le chiavi cambiate (F-202) — commit di comportamento, con test sul numero di scritture; (6) sessione di riproduzione in una chiave (§ 2.9); (7) file desktop (§ 2.6).

#### 1.7.7 `track_repository.dart` (F-210)

Rete: `track_repository_test.dart`, `stream_rows_hidden_test.dart`, `podcast_stream_rows_test.dart`, `performance_50k_test.dart` esistono; aggiungere caratterizzazione del ciclo di vita della riga ombra (crea → fondi → «Libera spazio» → ripristina → `rekeyStream`) e di `restoreLyrics`.

Passi: per ogni gruppo (righe stream, testi, copertine, scritture di scansione) (a) Extract Class con i metodi spostati e `TrackRepository` che delega (facciata: chiamanti invariati); (b) provider dedicato e chiamanti migrati (meccanico); (c) via la delega. `chunked` entra prima, perché tocca `getByIds`.

#### 1.7.8 UI > 600 righe e build > 150 (F-407)

Rete: goldens e test di schermata esistenti (`track_actions_test` 58 s, `app_shell_test` 47 s); per `settings_pages`, `daylist_settings`, `onboarding_pages`, `jam_player`, `playlist_sheet` (mai nominati nei test, F-127) un test di fumo per schermata prima di toccarle.

Passi per file: Extract Widget del ramo più grande in un file fratello (`library_screen/library_grid.dart`…), con `ref.watch(select)` al posto dell'intero `settingsProvider` (F-214); un widget per commit; goldens confrontati, non rigenerati, salvo cambi voluti dai mockup del giro 3. Ordine: `library_screen`, `playlist_detail_screen`, `daylist_settings` (i peggiori), poi gli altri.

### 1.8 Ordine complessivo

| Onda | Contenuto | Dipende da |
|---|---|---|
| W0 | test a cricchetto (strati, cicli, 600/150), fixture schema v28, fixture di filo 1.9.0, fixture prefs 1.9.0, classificazione chiavi | — |
| W1 | aiuti condivisi (1.4), una copia per commit; `TrackKind` (meccanico) | W0 |
| W2 | cicli (1.3 a-d), poi divisione di `online/` | W1 (song_key, yt_types) |
| W3 | dati: `KeyValueStore`, v29, file desktop, tag Android, regole di backup (§ 2) | W1 (`AtomicJsonFile`, `PrefKeys`) |
| W4 | grandi spezzamenti 1.7.1-1.7.7, con i tipi relativi (`QueueId`, `JamMessage`, `ActivityRef`…) | W2, W3 per `settings_store` |
| W5 | UI 1.7.8 | W4 per i provider che la UI guarda |
| W6 | dipendenze (§ 3) | indipendente salvo `basic_utils` dopo i fixture di filo |

---

## 2. Dati — migrazione v28 → v29

### 2.1 Cambi di schema v29 (un solo salto)

Tutti additivi; ogni istruzione ripetibile (`IF NOT EXISTS` o controllo `PRAGMA table_info`), perché il passo può rigirare (§ 2.4).

```sql
-- F-305: indici FK mancanti (4887 ms -> 19 ms misurati)
CREATE INDEX IF NOT EXISTS playlist_import_items_track ON playlist_import_items (track_id);
CREATE INDEX IF NOT EXISTS podcast_episodes_track ON podcast_episodes (track_id);

-- F-306: decisioni dell'utente legate al brano, oggi in prefs
CREATE TABLE IF NOT EXISTS track_user_marks (
  track_id INTEGER NOT NULL PRIMARY KEY REFERENCES tracks (id) ON DELETE CASCADE,
  romanization TEXT NULL,                                -- manualRomanization
  lyrics_hand_written INTEGER NOT NULL DEFAULT 0 CHECK (lyrics_hand_written IN (0, 1)),  -- handWrittenLyrics
  lyrics_unsynced INTEGER NOT NULL DEFAULT 0 CHECK (lyrics_unsynced IN (0, 1)),          -- unsyncedLyrics
  review_dismissed INTEGER NOT NULL DEFAULT 0 CHECK (review_dismissed IN (0, 1)),        -- reviewDismissed
  review_checked INTEGER NOT NULL DEFAULT 0 CHECK (review_checked IN (0, 1))             -- reviewChecked
);

-- F-306/F-1006: «Non sono duplicati» per coppia, così segue le righe
CREATE TABLE IF NOT EXISTS not_duplicate_pairs (
  track_a INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE,
  track_b INTEGER NOT NULL REFERENCES tracks (id) ON DELETE CASCADE,
  PRIMARY KEY (track_a, track_b),
  CHECK (track_a < track_b)
);
CREATE INDEX IF NOT EXISTS not_duplicate_pairs_b ON not_duplicate_pairs (track_b);

-- F-313: contesto playlist per uuid (nullable, nessun riempimento obbligatorio)
ALTER TABLE plays ADD COLUMN context_uuid TEXT NULL;   -- solo se la colonna manca
```

Più un passo di dati per F-304 (righe `kind = 0` con `folder_id` che non esiste più in `folders`): se una cartella registrata contiene il percorso (confronto a separatore, la più lunga vince) → `folder_id` di quella; altrimenti → `folder_id = NULL, missing = 1`. Nessuna riga si cancella.

Scelte e perché:

- **Tabella nuova invece di colonne di `track_enrich`** (la proposta di F-306 diceva `track_enrich`): `track_enrich` è stato dell'arricchimento e il codice lo riscrive/azzera; una romanizzazione scritta a mano non deve sparire con «rifai l'arricchimento». Stessa cascata, stessa semplicità.
- **`handWrittenLyrics` non si fonde in `track_enrich.lyrics_by_user`** in v29: le due bandiere oggi hanno scrittori diversi (`track_ops.dart:101,118,151` contro `track_repository.dart:1351,1377`). Unirle è un cambio di comportamento: prima un test che mostra dove divergono, poi eventualmente una decisione a parte.
- **Coppie per «Non sono duplicati»**: la chiave di oggi (`DuplicateGroup.key` = id ordinati uniti da `,`) cambia appena un membro sparisce e il gruppo scartato ricompare. Con le coppie: un gruppo è scartato se tutte le sue coppie lo sono; un membro nuovo crea coppie non scartate (il gruppo torna, come oggi); un membro cancellato toglie solo le sue coppie (il resto resta scartato, meglio di oggi). Un solo cercatore (F-1006) legge questa tabella.
- **F-304 senza FK**: aggiungere `REFERENCES folders` a `tracks.folder_id` richiede di ricostruire la tabella più grande: rischio sproporzionato. L'integrità sta nel repository: «Rimuovi cartella» fa nella stessa transazione `DELETE FROM folders` + `UPDATE tracks SET folder_id = NULL, missing = 1 WHERE kind = 0 AND folder_id = ?`. Riga **staccata** = `kind = 0 AND folder_id IS NULL AND missing = 1`: esclusa dalle viste di libreria e dalla categoria «spariti» del Controllo (che diventa `missing = 1 AND folder_id IS NOT NULL`); le playlist, gli ascolti e il preferito restano. Riaggiungere la cartella: la scansione deve aggiornare `folder_id` e `missing = 0` anche per i percorsi già presenti (`path` è `UNIQUE`; da garantire in `upsertBatch` con un test). Prima del passo: censire chi scrive righe `kind = 0` con `folder_id` nullo (es. `track_repository.dart:239`, download e ricezione in cartelle non registrate): restano visibili perché hanno `missing = 0`.
- **Segni Offline per playlist (F-1202)**: restano nelle preferenze (`offlinePlaylists`, `'s:<id>'`/`'p:<uuid>'`): sono una scelta di questo dispositivo sullo spazio, non un dato dell'utente che segue le righe. Si correggono con `PlaylistRef` + `forgetPlaylist` nella stessa azione di cancellazione e con una potatura all'avvio dei segni senza playlist. La nuova scelta «per sempre / gestiti da soli» (F-1011/F-1012) non reinterpreta il valore vecchio: se serve un dato in più è una chiave nuova.
- **Colonne solo scritte (F-312)**: nessuna si toglie (sarebbe una ricostruzione di tabella); si mostrano o si smette di scriverle.
- `tables.dart` riceve gli stessi indici e tabelle come `@TableIndex`/classi, così un DB nuovo e uno migrato sono uguali (§ 2.3).

### 2.2 Copia dalle preferenze al DB (F-306)

Chiavi interessate: `manualRomanization` (JSON `{trackId: testo}`), `handWrittenLyrics`, `unsyncedLyrics`, `reviewDismissed`, `reviewChecked` (liste di id), `notDuplicates` (chiavi di gruppo).

**Versione N (la prima con v29) — doppia scrittura:**

1. Dopo l'apertura del DB e di `SettingsStore` (in `main`, prima di `runApp`: poche centinaia di righe, una transazione), `LegacyIdPrefsImport.run()` gira se la chiave legata al dispositivo `idPrefsImported` è assente.
2. Legge le sei chiavi; scarta gli id che non esistono in `tracks` (loggati con il numero: puntano a nulla); in una transazione **sostituisce** il contenuto di `track_user_marks`/`not_duplicate_pairs` per le colonne interessate con quello delle prefs; ogni chiave di gruppo diventa tutte le coppie dei suoi id esistenti.
3. Verifica: conteggi per colonna nel DB = voci valide nelle prefs. Solo se uguali scrive `idPrefsImported = 29`. Se no, logga e riprova al prossimo avvio (le prefs sono intatte: nulla perso).
4. Da qui le letture vengono dal DB; ogni scrittura va **nel DB e nelle prefs** (il notifier scrive entrambi). Le prefs restano complete: servono a un ritorno alla 1.9.0.
5. Percorsi che riscrivono le prefs dall'esterno — restore «Sostituisci», trasloco, `applyPendingRestore` — tolgono `idPrefsImported`: al prossimo avvio la copia rigira dalle prefs appena arrivate (che sono coerenti con il DB arrivato). «Unisci» non cambia: salta già queste chiavi (`kMergeSkippedKeys`) e fonde `romanization`/`handWritten` da `user_data.json` nel DB. La sync delle impostazioni fra dispositivi le esclude già (id stranieri): un test lo fissa.
6. Il backup: `collectUserData` legge romanizzazioni e testi a mano dal DB (formato di `user_data.json` invariato: i campi `romanization` e `handWritten` esistono già).

**Versione N+1 — pulizia:** se `idPrefsImported = 29` e la verifica del punto 3 passa ancora, rimuove le sei chiavi dalle prefs e smette la doppia scrittura. La funzione di import **resta per sempre** come convertitore di ingresso: un backup vecchio (v ≤ 28) o un trasloco da una 1.9.0 portano le chiavi in `settings.json`; restore e trasloco le passano a `LegacyIdPrefsImport` prima di applicare le impostazioni.

**Salto di versioni:** chi passa da una 1.8/1.9 direttamente a N+1 esegue import, verifica e pulizia nello stesso avvio (la pulizia solo dopo la verifica riuscita).

**Rollback se l'aggiornamento è abbandonato:** in N la 1.9.0 trova prefs complete (doppia scrittura) e ignora le tabelle nuove. In N+1 la 1.9.0 non vede più romanizzazioni e segni (le righe restano nel DB e tornano tornando avanti; se la 1.9.0 nel frattempo ha riscritto la chiave, la copia la rilegge perché il passo 29 rigira e toglie `idPrefsImported`, § 2.4). Abbandonare il piano a codice: le tabelle restano vuote e innocue.

### 2.3 `onUpgrade` in transazione, guardia, uguaglianza di schema (F-309)

- Il corpo di `onUpgrade` gira dentro `transaction(() async { … })`: in SQLite il DDL è transazionale; un kill a metà lascia lo schema vecchio intatto. `user_version` drift lo scrive dopo `beforeOpen` riuscito (`drift-2.35.2/lib/src/runtime/executor/helpers/engines.dart:528-561`): fra il commit e la scrittura della versione resta una finestra, coperta dal fatto che **ogni passo è ripetibile** (regola già scritta per 18-28, ora obbligatoria e provata: un test esegue l'intero `onUpgrade` due volte).
- `PRAGMA foreign_keys` non si può cambiare in transazione: nessun passo ne ha bisogno (nessun `alterTable`).
- Guardia `from > to` (DB di un'app più nuova): `AppLog.w('db from a newer app: $from > $to')`, nessun passo, apertura normale (tutte le aggiunte sono nullable o con default, quindi un'app più vecchia lavora), avviso una volta (domanda aperta 6). Regola nuova scritta in `libreria-e-dati.md`: **nessuna colonna futura `NOT NULL` senza default**, altrimenti un'app più vecchia non può inserire righe.
- **Test di uguaglianza** in `test/data/migration_test.dart`: (a) il DB v14 di `test/fixtures/backup/v14_backup.zip` migrato a v29 contro un DB nuovo; (b) un fixture `test/fixtures/db/schema_v28.sql` (dump di `sqlite_master` di un DB nuovo **prima** di alzare la versione, passo W0) migrato a v29 contro un DB nuovo. Confronto per tabella: insieme di colonne con tipo, nullabilità, default, FK, indici (nome e colonne); l'ordine delle colonne si ignora (oggi differisce in `tracks` e `podcast_episodes`, noto). Più: dati del fixture conservati riga per riga.

### 2.4 Ritorno a un APK vecchio e salti di versione

- **1.9.0 su un DB v29** (codice già pubblicato, non si cambia): drift chiama `onUpgrade(29, 28)`; nessun `if (from < N)` scatta; `user_version` torna 28. Tabelle e colonne nuove restano, ignorate. Indici in più: innocui. Le righe staccate da «Rimuovi cartella» appaiono alla 1.9.0 come brani mancanti.
- **Ritorno avanti (28 → 29 di nuovo)**: il passo 29 rigira: indici e tabelle `IF NOT EXISTS`, colonna con controllo, passo F-304 idempotente; in più il passo toglie `idPrefsImported` se le tabelle esistevano già, così la copia rilegge ciò che la 1.9.0 ha scritto nelle prefs.
- **Salti** (es. v25 → v29): tutti i passi 26..29 in una transazione; poi la copia delle prefs; su desktop, nello stesso avvio, la migrazione del file delle impostazioni (§ 2.6) avviene **prima** della copia delle prefs (la copia legge dal file nostro).
- **Trasloco**: un nuovo dispositivo con la 1.9.0 che riceve da un vecchio v29 si ferma con `MoveFailure.updateThisDevice` (`move_client.dart:94-97`): messaggio chiaro già oggi. Il contrario (vecchio 1.9.0 → nuovo v29) funziona: DB migrato, prefs convertite (§ 2.2).

### 2.5 Formato dei backup

Oggi: `manifest.json` con `backupFormat` (= `kBackupFormat` = 1) e `schemaVersion`; `inspectBackup` rifiuta un formato sconosciuto o uno schema più nuovo, sia per «Sostituisci» sia per «Unisci» (`restore_service.dart:183-190`).

Regole:

1. **`kBackupFormat` resta 1** finché i cambi sono additivi: campi nuovi facoltativi in `user_data.json`, `settings.json`, `manifest.json`; chi legge tratta l'assenza come vuoto (regola già scritta).
2. **Si alza a 2 solo** quando un lettore vecchio leggerebbe male in silenzio (campo che cambia tipo o significato, file obbligatorio tolto). Nessun cambio di questo refactor lo richiede: v29 si vede da `schemaVersion`, F-315 smette solo di mettere `downloads.json` se si sceglie di non ripristinarlo (i lettori vecchi lo ignorano già).
3. **Backup vecchi su versioni nuove**: sempre leggibili. Il DB passa da `onUpgrade` nello staging (`_checkStagedDatabase`); le prefs legate agli id passano dal convertitore di § 2.2; i campi mancanti valgono vuoto. Test: `v14_backup.zip` e un backup 1.9.0 (v28, nuovo fixture) ripristinati con «Sostituisci» e «Unisci».
4. **Backup nuovi (v29) su 1.9.0**: rifiutati, perché `schemaVersion` 29 > 28. Il rifiuto però nella 1.9.0 mostra `l.restoreNotBackup` («non è un backup», `backup_section.dart:123-126`): non è chiaro e non si può correggere nel codice già pubblicato (domanda aperta 3). Da v29 in poi i messaggi si separano: «backup di una versione più nuova: aggiorna l'app» per `schemaVersion`/`backupFormat` troppo alti, «non è un backup» solo per zip estranei (`RestoreException` con un motivo tipizzato).
5. `device_inventories`/`device_tracks` si svuotano nello staging prima del marker `ready` (hook `beforeReady`, F-316); `codecore.sqlite.before-restore` si cancella dopo 3 avvii riusciti e si mostra in «Memoria» finché c'è (F-314); `applyPendingRestore` tiene lo staging finché ogni passo è riuscito e riprova i rimanenti al prossimo avvio con una riga d'avviso (F-308); «Sostituisci» toglie **tutto** `kIdKeyedKeys` prima di `applySettingsJson` (F-307); in trasloco `downloads.json` si rimappa con il `fileMap` (F-315); estrazione a flusso (`writeContent(OutputFileStream)`, F-133).

**Rollback:** nessun formato nuovo da annullare; i messaggi distinti sono solo codice.

### 2.6 File delle impostazioni desktop (F-300, D-870 «Impostazioni su desktop»)

Oggi su Linux/Windows `shared_preferences_{linux,windows}-2.4.1` riscrive tutto `<appSupport>/shared_preferences.json` con `writeAsStringSync` a ogni `set` (linux:393, windows:394); un file troncato fa fallire `getInstance` a ogni avvio.

**Forma.** `JsonFileStore implements KeyValueStore` (`data/settings/json_file_store.dart`, costruito su `AtomicJsonFile` di 1.4). File `<appSupport>/settings.json`:

```json
{"format": 1, "savedAt": 1764806400000, "migratedFrom": "shared_preferences.json",
 "values": {"theme": "night", "volume": 0.8, "deviceId": "…", "smartMixOff": ["3", "9"], "libraryGridChosen": true}}
```

Chiavi senza il prefisso `flutter.`; tipi come il plugin: stringa, bool, int, double (`jsonEncode(1.0)` = `1.0`, riletto come double), lista di stringhe. `migratedFrom` solo dopo la migrazione.

**Scrittura.** Letture sempre dalla mappa in memoria. Le scritture si raggruppano: un salvataggio 500 ms dopo l'ultima modifica, al massimo ogni 2 s durante la riproduzione, e subito su `AppLifecycleState.paused/hidden/detached`, chiusura della finestra (`onWindowClose`), riavvio e aggiornamento (`flush()`). Salvataggio = `settings.json.tmp` → `flush(flushToDisk: true)` → `rename` sopra `settings.json` (su Windows `File.rename` sostituisce il file esistente; provato dal job Windows). Mai sul thread UI in modo sincrono.

**Copia di riserva.** Dopo un avvio riuscito (`startupSettledProvider`), `settings.json` si copia in `settings.json.bak` (scrittura atomica).

**Lettura all'avvio, in ordine:** `settings.json` → se illeggibile: rinominato `settings.json.corrupt-<ms>`, si legge `settings.json.bak` → se manca o è illeggibile e c'è il file del plugin: si rimigra da quello (valori del giorno dell'aggiornamento) → altrimenti vuoto, con un avviso una volta («Le impostazioni erano danneggiate: ripristinate dalla copia del <data>» / «… ripartite da zero»). Un `settings.json.tmp` rimasto si cancella. Mai crash.

**Prima esecuzione (migrazione):** se `settings.json` manca e `shared_preferences.json` esiste: lo si legge come testo e `json.decode` in un try (non via `SharedPreferences.getInstance()`, che lancia su un file rotto); si prendono solo le chiavi con prefisso `flutter.` (quelle senza sono di `SharedPreferencesAsync`, D-269) togliendo il prefisso; si scrive `settings.json` in modo atomico; il file del plugin **non si tocca né si cancella**. File del plugin illeggibile: come «vuoto con avviso», il file resta per un recupero a mano.

**Android:** resta `SharedPreferences`; valgono le scritture solo delle chiavi cambiate (F-202) e la sessione in una chiave (§ 2.9).

**Backup:** `settings.json` del backup si genera da `KeyValueStore` come oggi da `SharedPreferences` (stesse chiavi, stessi tipi, senza prefisso): formato invariato.

**Test:** file troncato a metà, vuoto, con JSON valido di tipo sbagliato, `.tmp` rimasto, `.bak` rotto, migrazione con tutti i tipi e con chiavi senza prefisso, scritture concorrenti, giro completo `AppSettings`, rename su Windows.

**Rollback:** (a) ritorno alla 1.9.0: legge il vecchio `shared_preferences.json` fermo al giorno dell'aggiornamento (le impostazioni cambiate dopo si perdono su quella versione; `deviceId` è lo stesso; un abbinamento fatto dopo va rifatto) — domanda aperta 7; (b) se in futuro si torna a `shared_preferences`: una migrazione inversa riscrive `settings.json` nel formato del plugin (prefisso `flutter.`) una volta, in modo atomico, poi lo ignora.

### 2.7 Scrittura dei tag su Android su copia verificata (F-301, F-302, F-310)

Oggi `MediaPublishBridge.kt:101` apre l'URI con `"wt"` (tronca prima di copiare) e dopo un download gira con `backup: false` (`download_tagger.dart:183`).

Flusso nuovo (il lato Dart di `SafeTagWriter` copia, scrive, rilegge e confronta già):

1. Controllo spazio: libero ≥ 2 × dimensione del file + margine, altrimenti errore chiaro prima di toccare nulla.
2. Copia dell'originale **sempre**: con `backup: true` è il `.bak` di `TagBackupStore` (con il `.json` scritto in modo atomico, F-310); con `backup: false` è `tagwork/<uuid>.orig`.
3. Giornale `tagwork/<uuid>.json` (scrittura atomica): destinazione (URI o percorso), copia originale, file nuovo, sha256 e dimensione del nuovo.
4. `installTagged` (MediaStore `replace`). Kotlin: `openOutputStream` nullo → `result.error("no_output")` e cancellazione della riga pendente, niente `!!` (anche `SaveFileBridge.kt:87`).
5. Verifica: rilettura della destinazione (dimensione e sha256) = giornale.
6. Riuscita → cancella giornale e `.orig`. Fallimento (eccezione, verifica sbagliata) → reinstalla la copia originale con lo **stesso** `replace`, verifica il suo sha256, cancella il giornale, errore all'utente.
7. All'avvio: per ogni giornale rimasto, sha256 della destinazione = nuovo → pulizia; = originale → pulizia; altro (troncato) → reinstallazione dell'originale. Poi via i `tagwork/*` senza giornale e i `.bak` senza `.json`.
8. Il ripristino di un backup dei tag passa da `installTagged` sui file MediaStore (F-302), non da un rename.

Il commento della classe (`safe_tag_writer.dart:12-13`) torna vero. **Rollback:** solo codice; i giornali stanno in `tagwork/` (privato): una versione vecchia li ignora e lo spazio torna con la pulizia di una versione nuova. Prova sul telefono nella fase di rete (scrittura interrotta con `am force-stop` durante la copia).

### 2.8 Backup di sistema Android (F-303)

Scelta dell'utente: il backup di sistema copre solo database e impostazioni. Regole a **inclusione** (tutto il resto escluso da sé: `stream_cache`, `offline`, `tag_backups`, `tagwork`, `trash`, `better`, `backups`, `identity/`, copertine, DataStore dei segreti Jam):

```xml
<!-- res/xml/backup_rules.xml (Android ≤ 11) e, uguale in <cloud-backup> e <device-transfer>, data_extraction_rules.xml -->
<include domain="root" path="app_flutter/codecore.sqlite"/>
<include domain="root" path="app_flutter/codecore.sqlite-wal"/>  <!-- solo se il DB è in WAL: verificare PRAGMA journal_mode -->
<include domain="sharedpref" path="FlutterSharedPreferences.xml"/>
```

Il DB sta in `getApplicationDocumentsDirectory()` = `app_flutter/` (`core/paths.dart`). Il backup completo di Android ferma il processo dell'app prima di copiare: la copia del DB è coerente.

**`deviceId` e dispositivi fidati** stanno nello stesso XML delle impostazioni, che va nel backup: invece di spostarli, regola all'avvio: se `DeviceIdentity` è stata **appena creata** (la cartella `identity/` è esclusa, quindi su un telefono ripristinato o reinstallato manca) e le prefs hanno già un `deviceId` → nuovo `deviceId`, `trustedDevices` vuoto, abbinamenti e stato «mio» azzerati, log. È anche corretto: con un certificato TLS nuovo gli altri dispositivi dovrebbero comunque riabbinarsi. Le altre chiavi di `kDeviceBoundKeys` (cartella dei download, volume della cache) che arrivano da un altro telefono si ripuliscono con la stessa regola (un solo elenco, F-602).

**Backup settimanale dell'app acceso di default per le installazioni nuove** (sostituisce D-612 solo per loro): «installazione nuova» = nessun `deviceId` all'avvio (prima esecuzione) → si scrive `autoBackup = true`; un'installazione esistente con la chiave assente riceve `false` scritto esplicitamente (nessun cambio silenzioso).

Limite da sapere: il backup cloud di Android ha una quota di 25 MB; con una libreria grande il DB la supera e Android salta il backup cloud (il trasferimento telefono-telefono non ha quota). Il backup settimanale dell'app resta la vera rete (domanda aperta 4).

**Rollback:** regole XML e regola dell'identità sono codice; tornare indietro riporta il comportamento di oggi senza toccare dati.

### 2.9 Altri cambi di dati (stesso giro)

- **Sessione di riproduzione in una chiave** (F-300/F-1302, F-1300, F-1301, F-1303): `playbackSession` = JSON `{ids, index, positionMs, context…}` scritto con una sola `set`; lettura: chiave nuova, se manca le 10 vecchie. Una coda senza id di libreria non scrive (F-1301). Persistenza avviata subito e salvata in pausa/uscita (F-1303). Versione N+1: rimuove le 10 chiavi vecchie. Ritorno alla 1.9.0: trova l'ultima coda salvata prima dell'aggiornamento (innocuo).
- **Lettura tag fallita** (F-1104): `TagInfo.failed`; lo scanner non scrive la riga e non aggiorna size/mtime, la prossima scansione riprova.
- **Episodi podcast** (F-317): potatura a runtime (non in migrazione) degli episodi non ascoltati e non scaricati usciti dal feed da oltre N giorni; descrizione nuova limitata a ~4 KB; righe esistenti non toccate.
- **Backup dei tag** (F-311): tetto più basso su Android e «Elimina copie dei tag» in «Memoria».
- **F-313**: i nuovi ascolti di playlist scrivono `context_uuid`; «Riprendi» cerca prima per uuid, poi per nome; nessun riempimento retroattivo (un nome riusato darebbe uno storico sbagliato).

---

## 3. Dipendenze — ordine degli aggiornamenti

Stato al 2026-12-04 (`flutter pub outdated`, Flutter 3.47.9 / Dart 3.13; pubspec `sdk: ^3.13.1`).

### 3.1 Cosa blocca cosa

| Pacchetto | Ora → ultimo | Blocco | Cambi che toccano questo codice (fonte) |
|---|---|---|---|
| `window_manager` | 0.6.0 → 0.7.2 | **Flutter 3.50 / Dart 3.14** e `nativeapi` 0.6 | 0.7.0: «requires Flutter 3.50 / Dart 3.14, nativeapi 0.6.0»; i widget importano `package:material_ui` (riguarda solo `VirtualWindowFrame`); 0.7.1-0.7.2 richiedono nativeapi ≥ 0.6.2/0.6.3, nessuna rottura (pub.dev/packages/window_manager/changelog, 0.7.2 pubblicata ~2026-12-01) |
| `tray_manager` | 0.8.3 → 0.9.2 | idem | 0.9.0: solo il salto di SDK e nativeapi 0.6 (pub.dev/packages/tray_manager/changelog) |
| `nativeapi` | 0.5.10 → 0.6.3 | idem | 0.6.0: Flutter 3.50 / Dart 3.14, `runNativeApp()` spostato (non usato); 0.6.2-0.6.3: casi nuovi in `ApplicationEvent`/`ViewEvent`/`WindowEvent` (rompe gli `switch` esaustivi); nessun cambio a `DisplayManager`, l'unico simbolo usato (`window_host.dart:4`) (pub.dev/packages/nativeapi/changelog) |
| `sodium` | 4.1.2+1 → 4.1.5+1 | Dart 3.14 | 4.1.4 (2026-11-19): «Updated min sdk version to ^3.14.0»; nessun cambio di API fino a 4.1.5+1 (2026-11-24) (pub.dev/packages/sodium/changelog) |
| `xml` | 7.1.0 → 7.2.0 | Dart 3.14, petitparser 7.2 | rinomina `DtdExternalId` (alias tenuto), costruttore `XmlName` cambiato: `rss_parser.dart` va controllato per deprecazioni (pub.dev/packages/xml/changelog, ~2026-12-03) |
| `desktop_drop` | 0.8.0 → 0.9.2 | `cross_file` 0.4 non risolvibile con gli altri pacchetti (resolvable resta 0.8.0) | 0.9.0: `onDragDone(DropDoneDetails)` → `onDrop(DropDetails)`, `files` → `items`, `DropItem` non estende più `XFile`, `enable` → `enabled`, callback di hover rinominate: riscrivere `ui/shell/drop_overlay.dart` (pub.dev/packages/desktop_drop/changelog) |
| `google_mlkit_translation` | 0.15.1 → 1.0.3 | vincolo `^0.15.1` | 1.0.0: iOS da CocoaPods a Swift Package Manager (tocca solo il job di prova iOS in CI); 1.0.2: AGP 9.1.0 (= quello del progetto, `settings.gradle.kts:22`); nessun cambio all'API Android usata (pub.dev/packages/google_mlkit_translation/changelog) |
| `cupertino_icons` | 1.0.9 → 2.0.0 | — | **si toglie** (F-852: zero usi) |
| `basic_utils` | 5.8.2 | — | **si toglie** (F-853), vedi 3.3 |
| `qr` (transitivo) | 3.0.2 → 4.0.1 | `qr_flutter` 4.1.0 (ultimo) vuole `qr ^3` | niente da fare; F-854: controllare l'ultima pubblicazione di `qr_flutter` |
| `flutter_riverpod`/`riverpod` | 3.4.3 → 3.5.0 | — | `provider.future` dopo dispose completa con `ProviderDisposedException` invece di `StateError` (controllare i `catch` su `StateError` vicino a `.future`, es. `jam_bridge_host.dart:647`); `Ref.exist` deprecato; nuova dipendenza transitiva `material_ui` (`~/.pub-cache/hosted/pub.dev/flutter_riverpod-3.5.0/CHANGELOG.md`, 2026-11-06) |
| `drift` + `drift_dev` | 2.35.2 → 2.35.4, 2.35.1 → 2.35.3 | insieme | correzioni (`Batch.update` vuoto) e `QueryRow.data` ora in sola lettura: cercare scritture su quelle mappe; rigenerare e guardare il diff di `app_database.g.dart` (`drift-2.35.4/CHANGELOG.md`) |
| `archive` | 4.5.2 → 4.7.1 | — | 4.7.0: `extractFileToDisk` non chiama la callback per le voci non scritte; correzioni su zip troncati: verificare restore e import Exportify (`archive-4.7.1/CHANGELOG.md`) |
| `file_picker` | 13.1.0 → 13.4.1 | — | 13.4.0: `getDirectoryPath()` deprecato per `pickDirectory()` (che su Android dà un URI SAF, non un percorso): due usi (`folder_actions.dart:28`, `auto_backup_tile.dart:20`) restano con un `// ignore: deprecated_member_use` e un commento `shortcut:` fino alla 14.0 (`file_picker-13.4.1/CHANGELOG.md`) |
| `sqlite3` 3.7.1 → 3.9.2, `mobile_scanner` 7.4.2 → 7.5.0, `crypto`, `dbus`, `shelf`, `shelf_router`, `build_runner` 2.17.1 | — | — | minori/patch: leggere il CHANGELOG nel PR |

### 3.2 Ordine

1. **PR D1, senza cambio di SDK:** via `cupertino_icons`; `flutter pub upgrade` dentro i vincoli (drift+drift_dev+build_runner insieme e rigenerazione, sqlite3, archive, riverpod, file_picker, mobile_scanner, patch). Analyze pulito, test mirati dei punti sopra (restore, import zip, migrazione, provider con `.future`).
2. **PR D2: `google_mlkit_translation` ^1.0.3** (cambia il vincolo): build APK full e job iOS di prova.
3. **PR D3: via `basic_utils`** (3.3), dopo i fixture di filo di W0. Revisione Opus (crittografia).
4. **PR D4, solo se l'utente accetta Flutter 3.50 / Dart 3.14** (cambio dello stack: domanda aperta 1): SDK, poi in un solo PR `window_manager` ^0.7.2 + `tray_manager` ^0.9.2 + `nativeapi` ^0.6.3 (stessa base FFI: separati non si risolvono), poi `sodium` ^4.1.5 e `xml` ^7.2.0. Prima di D4: grep degli `switch` su eventi nativeapi.
5. **`desktop_drop` 0.9:** in attesa che `share_plus`/`file_picker` accettino `cross_file` 0.4; quando `pub outdated` lo mostra risolvibile, PR con la riscrittura di `drop_overlay.dart`.

La firma Ed25519 degli aggiornamenti desktop (F-1304) usa `sodium` già presente e non aspetta D4.

### 3.3 `basic_utils` sostituito

Usi: `device_identity.dart` (chiave EC P-256, CSR, certificato autofirmato X.509 a 20 anni) e `request_signing.dart` (firma/verifica ECDSA P-256 delle richieste fra dispositivi). Sono **sul filo con la 1.9.0**: la firma e il certificato devono restare verificabili dai peer vecchi.

`sodium` non ha P-256 (solo Ed25519/X25519) e `crypto` solo hash. L'aritmetica ECDSA non si scrive a mano. Proposta: `pointycastle` (già nel lockfile come dipendenza transitiva di `basic_utils`, quindi già in ogni build) diventa diretta, e il codice nostro fa solo DER/PEM (≈ 200 righe: SEQUENCE/INTEGER/OID/BIT STRING, PKCS#8 e SPKI, TBSCertificate). Serve il sì dell'utente (domanda aperta 2). Rete prima: fixture di firme e certificati prodotti dalla 1.9.0 verificati dal codice nuovo e viceversa; il certificato nuovo caricato da `SecurityContext` di `dart:io`; un'identità esistente (file PEM di oggi) letta senza rigenerarla.

### 3.4 Fork in `third_party/` — routine di confronto con l'upstream

Stato misurato: `audio_service` 0.18.19 = ultimo upstream su pub.dev; il diff contro `~/.pub-cache/hosted/pub.dev/audio_service-0.18.19` è solo `AudioService.java` + `MODIFICHE.md`. `metadata_god` 1.1.0 = ultimo upstream (pubblicato ~15 mesi fa, fermo); il diff non è solo la patch Gradle 9 e il pin di frb: ci sono API aggiunte (`rust/src/api/{fingerprint,ids}.rs`, `lib/src/rust/api/{fingerprint,ids}.dart`), `Cargo.lock`, `rust/tests`. È un fork esteso, non una toppa.

Routine (script `scripts/check_forks.sh`, eseguito dal workflow settimanale `deps.yml` che esiste già):

1. Per ogni fork: versione base letta da `MODIFICHE.md` (riga «Base:»; per `metadata_god` il file va creato, elencando patch e API aggiunte).
2. Ultima versione upstream da `flutter pub outdated --json` (o dall'API pub.dev); se è più nuova della base → il job apre un'issue «fork da riallineare».
3. `diff -rq ~/.pub-cache/hosted/pub.dev/<pkg>-<base> third_party/<pkg>` (dopo un `dart pub cache add <pkg> --version <base>`) confrontato con l'elenco atteso scritto in `MODIFICHE.md`: un file cambiato fuori elenco fa fallire il job (modifica non documentata).
4. A ogni riallineamento: procedura di `third_party/audio_service/MODIFICHE.md` (copiare la nuova versione, rifare la modifica, rifare il diff); se l'upstream ha risolto, via fork e override.
5. Proporre a monte la patch Gradle 9 di `metadata_god` (F-856).

Avvisi di licenza delle native incluse (F-857) e licenza del Flatpak (F-811): fuori da questa direzione (build/piattaforma), ma la lista dei pacchetti nativi da attribuire esce da questo stesso inventario.

---

## Domande aperte (visibili all'utente)

1. **Flutter 3.50 / Dart 3.14.** `window_manager` 0.7, `tray_manager` 0.9, `nativeapi` 0.6, `sodium` 4.1.4+ e `xml` 7.2 lo richiedono; lo stack dice Flutter 3.47 «non cambiarlo senza chiedere». (a) Aggiornare Flutter in un PR a sé, poi quei pacchetti (consigliato); (b) restare su 3.47 e rimandarli; altro.
2. **Sostituto di `basic_utils`.** (a) `pointycastle` diretto (già incluso oggi come transitivo) + DER/PEM nostro (consigliato); (b) tenere `basic_utils` (F-853 resta aperto); altro.
3. **Backup fatti con la versione nuova, su un dispositivo con la 1.9.0:** vengono rifiutati, ma la 1.9.0 dice «non è un backup» e non si può correggere. (a) Accettarlo e dirlo nelle note di versione (consigliato); altro.
4. **Backup di sistema Android solo DB + impostazioni:** le copertine scelte a mano non viaggiano e il backup cloud salta se il DB supera 25 MB (il trasferimento fra telefoni no). (a) Accettarlo, il backup settimanale dell'app copre il resto (consigliato); (b) includere anche le copertine (supera la quota più spesso); altro.
5. **«Rimuovi cartella» anche per il passato:** con la v29 i brani di cartelle tolte **prima** dell'aggiornamento spariscono dalla libreria (storico e playlist restano, tornano riaggiungendo la cartella). (a) Sì, la promessa vale anche per il passato (consigliato); (b) solo per le cartelle tolte da ora in poi.
6. **Database di una versione più nuova** (si reinstalla un'app più vecchia di quella usata): (a) aprirlo comunque con un avviso una volta (consigliato, possibile perché ogni cambio è additivo); (b) rifiutare con una schermata «aggiorna l'app».
7. **Ritorno alla 1.9.0 su PC dopo l'aggiornamento:** trova le impostazioni com'erano il giorno dell'aggiornamento (le modifiche successive non ci sono). (a) Accettarlo (consigliato); (b) riscrivere anche il vecchio file a ogni salvataggio per una versione (riporta il rischio di F-300).
