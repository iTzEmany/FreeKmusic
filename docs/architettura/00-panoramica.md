# Panoramica dell'architettura

## Scopo

FreeKmusic (ex Codecore) è un lettore musicale **standalone**: nessun backend, tutto sul dispositivo, salvo i servizi esterni di D-669: il Worker delle segnalazioni (`tools/report-worker/`) e, dalla 145, Pages (dettagli in `online.md`).
Una sola codebase Flutter/Dart per Android, Windows, Linux (macOS ha un job di release con zip non firmato, D-543; iOS è solo una build di prova in CI, `ci.yml`).

Questo documento dà la visione d'insieme. Le aree hanno un documento ciascuna:

| Area | Documento |
|---|---|
| Database, scansione, playlist, impostazioni, backup, cache | `libreria-e-dati.md` |
| Audio, coda, shuffle, notifica, timer, riprese | `riproduzione-e-coda.md` |
| YouTube Music, link, Shazam, arricchimento, testi, uscite, radio | `online.md` |
| Piattaforme e build | `piattaforme.md` |
| Sync, backup tra dispositivi, Jam | `sync-backup-jam.md` |
| Temi, schermate, widget, accessibilità | `ui-e-design.md` |
| Test, guardie, CI, prove su dispositivo, rilascio | `qualita-e-rilascio.md` |

Il codice vince sempre sui documenti. Le regole di lavoro sono in `../01-regole-di-lavoro.md`, le decisioni in `../decisioni.md`.

## Mappa del codice

Strati, dal più basso al più alto: `core` → `data` → `services` → `providers` → `ui`. Ogni strato importa solo da se stesso e da quelli più in basso; mai al contrario (lo controlla il cricchetto `test/architecture/ratchet_test.dart`, regola `layer`, con zero eccezioni; `test/ui/architecture_test.dart` vieta `ui/` in `services/` e `providers/`).

| Strato | Può importare | Contiene |
|---|---|---|
| `core/` | solo `core/` (e `l10n/`) | Tipi di valore e funzioni pure, senza DB né I/O di app |
| `data/` | `core/` | DB drift, repository, impostazioni, e quello che dipende da `data/db` (vedi sotto) |
| `services/` | `core/`, `data/` | Logica senza UI |
| `providers/` | `core/`, `data/`, `services/` | Riverpod; porte verso la UI (es. `ShareCardPainter`) |
| `ui/` | tutto | Presentazione |

**Dove va un tipo.** Il tipo va nello strato più basso che lo usa: se lo leggono `data/` e `services/` sta in `core/<area>/`; se serve il DB sta in `data/`; se disegna widget sta in `ui/`. Un servizio o un provider che ha bisogno di qualcosa della UI riceve una **porta** (un `typedef` o una classe astratta definita in `providers/`) che la UI implementa, collegata dove l'app compone i provider (`main.dart`, `shareCardPainterProvider`). Niente `export` di compatibilità nel vecchio posto.

Esempi: `core/online/yt_types.dart` (tipi di youtube_service: `YtResult`, `DownloadOptions`, ...), `core/theme/` (`CcColors`, `Palette`, `CustomTheme`: valori puri dei temi; i widget e i token di layout restano in `ui/theme/`), `core/text/` (`format_utils`: `formatBytes`, `formatDuration`, `etaLabel`). `data/` ospita `enrich_parts`, `track_identity` e i payload di sync perché richiedono `data/db`. Le etichette dell'import (`import_labels`) stanno in `providers/` perché leggono tipi di `services/`.

| Cartella | Cosa contiene |
|---|---|
| `tools/` | Fuori dall'app: `report-worker/` (Cloudflare Worker delle segnalazioni anonime, test con `node --test`) |
| `docs/site/` | Pagina di condivisione su GitHub Pages (fase 145): decodifica il frammento del link nel browser, nessun dato in rete; test con `node --test test/site/fragment.test.mjs` |
| `lib/core/` | Utilità senza stato di app, `theme/`, `text/`, `online/yt_types.dart`: `app_log`, `clock` (`nowMs()`, `nowMsOverride`), `constants` (`kEnableYoutube`), `paths`, `platform` (`isAndroid`, `isDesktop`), `storage_volumes` (volumi SD, `effectiveLocation`), `artist_key`, `text_utils` (`songKey`), `share/track_ref` (`TrackRef.tryParse`), `memory_budget`, `network_kind`, `system_volume`, `uuid`, `playlist_order` |
| `lib/data/db/` | drift: `tables.dart` (barrel) e `tables/<area>.dart`, `app_database.dart` (`kSchemaVersion`, migrazioni) |
| `lib/data/repositories/` | Query e scritture sul DB (`TrackRepository`, `PlaylistRepository`, ...). Espongono `Stream` drift |
| `lib/data/settings/` | `SettingsStore` (SharedPreferences), `AppSettings`, segreti Jam |
| `lib/services/` | Logica senza UI: `audio`, `spectrum`, `covers`, `scanner`, `tags`, `import`, `backup`, `online` (`catalog/`, `ytdlp/`, `enrich/`, `search/`, `net/`), `stream`, `recognition`, `shuffle_plus`, `jam`, `share`, `radio`, `podcast`, `releases`, `lyrics`, `daylist`, `memory`, `android`, `karaoke_video` |
| `lib/providers/` | Riverpod: collegano servizi e repository alla UI (`player_providers`, `library_providers`, `settings_providers`, ...) |
| `lib/ui/` | `screens`, `shell`, `theme`, `widgets`. Solo presentazione |
| `lib/l10n/` | ARB in 6 lingue (it, en, de, es, fr, pt) |
| `third_party/` | Una copia modificata al minimo: `audio_service` (tasto 127, D-608), con `MODIFICHE.md`, collegata da `dependency_overrides`, da riallineare a mano a ogni aggiornamento; le copie di `just_audio` e `just_audio_media_kit` sono state tolte con il filtro della voce (D-624) e `metadata_god` (Gradle 9, impronte e ID dei brani), entrambe con `MODIFICHE.md`; `scripts/check_forks.sh` ne controlla le differenze dalla base (vedi `qualita-e-rilascio.md`) |
| `lib/main.dart`, `lib/app.dart` | Avvio e radice dell'app (`CodecoreApp`) |
| `android/app/src/main/kotlin/com/codecore/player/` | Ponti nativi Android (widget, tile, share, volume, storage, ...) |
| `test/` | `core, data, fixtures, goldens, jam, l10n, live, providers, services, support, theme, ui` |
| `integration_test/`, `scripts/` | Test su dispositivo; script di supporto (`guardie.sh`, `arb_add.py`, `check_docs_links.py`, ...) |

La shell della UI (`lib/ui/shell/`): `app_shell`, `bottom_bar`, `desktop_player_bar`, `desktop_sidebar`, `side_panel`, `shell_nav`, `shell_keys`, `shazam_share`.

```mermaid
flowchart LR
  UI[ui: screens, widgets] --> P[providers Riverpod]
  P --> R[data: repository drift]
  P --> S[services: audio, online, scanner...]
  S --> R
  R --> DB[(SQLite)]
  S --> Core[core]
  R --> Core
```

## Come funziona

### Flusso dello stato

1. Le tabelle drift sono la fonte di verità (il DB vince su tag e file, salvo la scrittura opt-in dei tag).
2. Un repository espone `Stream` drift (`watchAll`, `watchTracks`, `watchByRules`, ...).
3. Un `StreamProvider` li incapsula; la UI li osserva con `ref.watch`.
4. Le azioni passano da provider/controller (`PlayerController`, `ScanNotifier`, ...), che chiamano servizi e repository.
5. I provider sono scritti a mano (`flutter_riverpod ^3.4.3`), niente codegen.

La coda di riproduzione è separata dalla lista mostrata: la UI passa uno **snapshot** (`playFromList`), poi la coda vive da sola in `PlayQueue`.

### Mappa dei file dei provider (dopo la fase 207)

Nessun file di `lib/providers/` supera 600 righe (D-873) e i cicli di import non salgono (cricchetto). I file grandi sono divisi così (D-983); chi importava il file di partenza non cambia.

| Area | File | Contenuto |
|---|---|---|
| Player | `player_streams.dart` | stream e provider di sola lettura del player: `audioHandlerProvider`, `playbackPersistenceProvider`, `playerErrorsProvider`, `PlayContext`, voci online della coda |
| | `player_controller.dart` (+ `part` `play_from_search.dart`, `player_shuffle.dart`) | `PlayerController`: la ricerca e lo shuffle sono mixin in file `part`, sostituibili nei test |
| | `player_providers.dart` | provider della coda e del «Continua»; riprende `PlayerController` e `MixItem` |
| | `similar_session.dart` | `SimilarSession`: la radio dei brani simili dopo una scelta in Ricerca (una per volta) |
| | `list_shuffle_providers.dart` | «Casuale» delle liste (chiave, modo salvato nelle impostazioni) |
| | `shuffle_plus_providers.dart` | configurazione e rete di Shuffle+; `plusAllowedNow` |
| Jam | `jam_providers.dart` | `JamController` (orchestra) e `jamProvider` |
| | `jam_ui_models.dart` | `JamUiState` con costruttori per fase |
| | `jam_adds.dart`, `jam_speaker.dart`, `jam_requests.dart`, `jam_hold.dart`, `jam_media.dart`, `jam_part.dart`, `jam_local_queue.dart`, `jam_save.dart` | collaboratori: classi semplici che ricevono funzioni (stile `JamMedia`), senza importare `share_hub`, `share_providers`, `stream_providers` |
| Continua | `continue_providers.dart` | controller e provider (`sendTo` a passi) |
| | `continue_models.dart`, `continue_player.dart` | modelli e porte; `HandlerContinuePlayer` sopra handler, libreria e registro online |
| Trasloco | `move_providers.dart`, `move_models.dart` | controller; `MoveState` con costruttori per fase e modelli |

`DownloadItem` non ha `copyWith` libero: solo transizioni per stato (`queued`, `downloading`, `done`, ...); `MoveState`, `JamUiState` e `SmartSearchState` tengono il loro `copyWith`; `LibraryEntry` e `ActivityRef` sono `sealed`. I repository stanno nel grafo (`database_providers.dart` e i file `*_providers.dart` d'area): `main` sovrascrive `trackRepositoryProvider`, `playlistRepositoryProvider`, `libraryQueriesProvider`, `playHistoryRepositoryProvider`, `podcastRepositoryProvider`, `offlineRepositoryProvider`, `radioRepositoryProvider` con le istanze che l'audio handler già usa.

### Impostazioni

`settingsProvider` espone `AppSettings` immutabile (`copyWith`) e scrive su `SettingsStore` con un debounce di 400 ms (salvo `karaokeOn`, scritto subito: D-664). Dettagli in `libreria-e-dati.md`.

### Thread

- Nessun lavoro pesante sul thread UI: I/O lungo, CPU, DB lunghi e rete vanno fuori.
- CPU e I/O pesante in `Isolate.run`: lettura tag a gruppi, zip dei backup, miniature delle copertine.
- Dopo ogni `await` in uno `State` controllare `mounted`.
- Il lavoro non essenziale aspetta `startupSettledProvider` (primo frame rasterizzato + 2 s, `providers/startup_providers.dart`).
- L'arricchimento aspetta anche l'inattività dell'utente (`providers/user_activity_provider.dart`).

### Sequenza di avvio (`lib/main.dart`)

1. `WidgetsFlutterBinding.ensureInitialized()`, `AppLog.i('avvio')`, blocco verticale su Android, licenze dei font.
2. Linux/Windows: `JustAudioMediaKit.ensureInitialized()`.
3. `applyPendingRestore(...)`: un ripristino in attesa si applica **prima** di aprire il DB.
4. `AppDatabase.production()`, `TrackRepository`, `CoverStore`, budget della image cache su Android.
5. Un solo `createYtDlpService()`, `OnlineEntries`, `RadioBrowserClient`, `RadioRepository`.
6. `CodecoreAudioHandler(CrossfadeEngine(...), PlayQueue(), ...)`. Su Android passa da `AudioService.init` (canale `com.freekmusic.player.audio`).
7. Controlli di sistema: `MprisControls` (Linux), `SmtcControls` (Windows).
8. `SettingsStore.open()`, `PlaybackPersistence`, `MediaBrowseTree` (Android Auto), `WidgetSync` (Android).
9. `StreamCache.inAppSupport()`, `ProviderContainer` con gli override, `runApp(UncontrolledProviderScope(child: CodecoreApp()))`.
10. Dopo `runApp`: `streamCache.open()`, collegamento di `handler.preparer`, `persistence.restore(...)` poi `persistence.start()`, miniature mancanti (`covers.fillMissingThumbnails()`, +5 s dal primo raster).

Override del container: `databaseProvider`, `settingsStoreProvider`, `audioHandlerProvider`, `radioClientProvider`, `ytDlpServiceProvider`, `playbackPersistenceProvider`, `playerErrorsProvider`, `coversDirProvider`, `streamCacheProvider`, i provider dei repository condivisi con l'handler, `systemDeviceNameProvider`, `systemDeviceModelProvider`.

`CodecoreApp` (`lib/app.dart`) tiene vivi dalla radice i provider di servizio: `shareAutoStartProvider`, `activityLogProvider`, `equalizerApplierProvider`, `streamEnrichTriggerProvider`, `outputRouteSyncProvider`, `volumeZeroPauseProvider`, `importNotificationProvider`, `releaseCheckControllerProvider`, `dislikeStoreProvider`, `enrichCompleterStartProvider`, `mp3LengthFixStartProvider`, `podcastOrphansStartProvider`, `genreRereadStartProvider`, `artistCountryStartProvider`, `updateOnStartProvider`, `whatsNewOnStartProvider`, `promoteErrorsProvider`, `jamOnlineFailuresProvider`, `audioPermissionProvider` (D-678). Un nuovo servizio in background si aggancia qui.

### Log

`AppLog` (`lib/core/app_log.dart`): file `codecore.log`, 2 file da 1 MB (`.1`), console in debug. Mai `catch (_) {}` muto: si logga.

### Aiuti condivisi: dove vive cosa (fase 198)

- `lib/services/net/`: `http_factory.dart` (`newDio`, `cloneDio`: l'unico posto che crea un `Dio`), `retry_policy.dart` (`RetryPolicy`), `web_client.dart` (`WebClient`/`DioWebClient`, `RateLimiter`, `decodeJsonBody`), `request_budget.dart` (spostato qui), `ranged_file_response.dart` (`parseRange`, `rangedFileResponse`: risposte shelf con `Range`).
- `lib/core/files/`: `part_file.dart` (`PartFile`: scrive su `<nome>.job<id>.part`; commit = fsync + rename; i nomi si riservano in memoria con `claimFreePath`, mai con un segnaposto su disco; pulizia dei `.part` orfani), `file_hash.dart` (`sha256OfFile`, `sha256OfFileInIsolate`), `unique_path.dart` (`uniquePath`), `atomic_file.dart` (`writeAtomic`).
- Regola: il codice nuovo che scarica o scrive file o fa richieste HTTP usa questi aiuti, non un proprio `Dio` o una propria logica di file temporanei.

### Pacchetti diretti

Aggiungerne uno è una scelta da documentare (regola: nessun pacchetto nuovo senza chiedere).

| Pacchetto | Scopo |
|---|---|
| `flutter_riverpod` | Stato e iniezione delle dipendenze (provider). |
| `material_ui` | Widget Material: con Flutter 3.50 `package:flutter/material.dart` è deprecato, gli import passano da `package:material_ui/material_ui.dart` (197). |
| `drift`, `drift_flutter`, `sqlite3` | Database SQLite tipizzato; `sqlite3` apre il file direttamente (backup, import). |
| `path_provider`, `path` | Cartelle dell'app e composizione dei percorsi. |
| `just_audio`, `just_audio_media_kit`, `media_kit`, `media_kit_video` | Riproduzione; su desktop il backend è libmpv tramite media_kit (`media_kit_video` solo per le sue dipendenze native). |
| `media_kit_libs_linux`, `media_kit_libs_android_video`, `media_kit_libs_windows_video`, `media_kit_libs_macos_video` | Librerie native libmpv per piattaforma. |
| `audio_service` | Notifica e tasti multimediali su Android (fork in `third_party/`). |
| `audio_metadata_reader` | Lettura dei tag dai file. |
| `metadata_god` | Scrittura dei tag, impronte/ID dei brani e analisi delle barre di frequenza (fork in `third_party/`; la scrittura passa solo da `SafeTagWriter`). |
| `file_picker`, `desktop_drop` | Scelta di file e cartelle; trascinamento di file su desktop. |
| `permission_handler` | Permessi Android (audio, notifiche). |
| `shared_preferences` | Impostazioni semplici. |
| `dio` | HTTP (download, catalogo online, aggiornamenti). |
| `crypto`, `sodium` | Hash e firme di richieste; cifratura del Jam a distanza. |
| `collection`, `intl`, `flutter_localizations` | Utilità di collezioni; formati e traduzioni (6 lingue). |
| `shelf`, `shelf_router`, `network_info_plus` | Server HTTP locale per condivisione e Jam sulla rete locale; indirizzo di rete. |
| `mqtt_client` | Trasporto del Jam a distanza (MQTT). |
| `qr_flutter`, `mobile_scanner` | Generare e leggere i codici QR (condivisione, Jam). |
| `archive` | Zip del backup e dei pacchetti importati. |
| `xml` | Lettura di XML (feed dei podcast, importazioni). |
| `dbus`, `smtc_windows` | MPRIS su Linux; controlli multimediali di sistema su Windows. |
| `windows_notification` | Notifiche toast su Windows (D-919). |
| `window_manager`, `tray_manager`, `nativeapi` | Finestra, icona nella barra di sistema e schermi su desktop. |
| `share_plus` | Foglio di condivisione di sistema (D-670). |
| `google_mlkit_translation` | Traduzione dei testi sul dispositivo (Android). |
| `pointycastle` | Chiave EC P-256, certificato X.509 autofirmato e firma ECDSA dell'identità del dispositivo (`lib/core/crypto`, D-891). |

### Pacchetti poco aggiornati (verificato su pub.dev il 2026-12-07, fase 195)

Soglia: ultima pubblicazione oltre 18 mesi fa. Tenuti perché funzionano, non hanno advisory e la sostituzione costerebbe più del rischio; si ricontrolla a ogni giro di dipendenze.

| Pacchetto | Ultima pubblicazione | Perché si tiene |
|---|---|---|
| `qr_flutter` 4.1.0 | 2023-05-14 | Fa solo il disegno del QR; nessun codice nativo; nessuna alternativa già nello stack. |
| `media_kit_libs_macos_video` 1.1.4 | 2023-09-27 | Solo binari libmpv per macOS, aggiornati insieme a `media_kit`. |
| `windows_notification` 1.3.0 | 2024-08-20 | Unica scelta per i toast su Windows senza dipendenze native (D-919). |
| `path` 1.9.1, `collection` 1.19.1 | 2024-10 | Pacchetti dart-lang stabili: nessuna novità da pubblicare. |
| `media_kit_libs_linux` 1.2.1, `media_kit_libs_windows_video` 1.0.11 | 2025-03-24 | Solo binari libmpv, accoppiati a `media_kit` 1.2.6 (2025-12). |
| `just_audio_media_kit` 2.1.0 | 2025-04-13 | Ponte `just_audio` verso media_kit; stabile, nessuna alternativa. |

## Invarianti da non rompere

- `ui` non usa `databaseProvider`, `*RepositoryProvider`, `*QueriesProvider` (D-24). Niente `PopupMenuButton` / `showMenu(`: i menu sono sheet. `lib/services` non importa `lib/ui` (eccezioni: i tipi di tema di `app_icon.dart` e `restore_service.dart`). Lo impone `test/ui/architecture_test.dart`.
- La UI non parla né con SQLite né col pacchetto audio.
- Il DB è la fonte di verità. I tag si scrivono nei file solo con `writeTagsToFiles && tagsAlsoInFile`, via `SafeTagWriter`.
- Mai cancellare righe dell'utente in automatico: un file sparito diventa `missing = true`.
- Nessuna telemetria. Richieste web solo da azioni dell'utente o da arricchimento opt-in. Ogni richiesta ha timeout e User-Agent proprio.
- Ogni testo visibile passa da ARB.
- Commenti solo sul "perché". formattatore solo sui file toccati, mai su cartelle intere (il codice non è a 80 colonne).
- Le migrazioni del DB non sono distruttive. Le chiavi salvate (`artistKey`, `PlayContextKind`) hanno un formato stabile.
- Il lavoro entra in `master` solo con PR in auto-merge (squash), check «Analyze and test».

## Come si estende

Aggiungere una funzione, dall'alto al basso:

1. **Decisione**: leggere `../decisioni.md` prima di toccare un comportamento che sembra un bug. Annotare la nuova decisione `D-xxx`.
2. **Dati**: se serve una colonna/tabella, `lib/data/db/tables/<area>.dart` + salto di `kSchemaVersion` + passo `if (from < N)` in `onUpgrade` + `dart run build_runner build --delete-conflicting-outputs`.
3. **Repository** in `lib/data/repositories/` con metodi `Future` e `Stream`.
4. **Servizio** in `lib/services/<area>/` per la logica; niente import di `ui`.
5. **Provider** in `lib/providers/`; se è un servizio in background, avviarlo da `CodecoreApp`.
6. **UI** in `lib/ui/screens` o `widgets`, che osserva solo provider.
7. **Stringhe**: `python3 scripts/arb_add.py` (6 lingue), poi `flutter gen-l10n`. `test/l10n/arb_test.dart` esige ogni chiave in tutte le lingue; glossario, apostrofi e francese: vedi `ui-e-design.md` § Testi; le stringhe uguali all'italiano vanno in `_sameAsItalian`.
8. **Impostazione**: campo in `AppSettings` + chiave in `SettingsStore`. Se è legata al dispositivo, aggiungerla a `kDeviceBoundKeys` del backup.
9. **Test mirati**: un test per comportamento, vicino al codice (`test/<stessa area>`). La suite completa la esegue la CI.
10. **Guardie**: `scripts/guardie.sh` (pre-push) lancia `arb_test`, `typography_test`, `glossary_test`, `error_shape_test`, `no_unused_keys_test`, `no_hardcoded_strings_test`, `no_separator_literals_test`, `architecture_test`, `no_stray_colors_test`, `no_stray_dims_test`, lo script `check_perf_labels.py` (+ goldens se cambia `lib/ui`).
11. **Documentazione**: aggiornare il documento d'area, il file della fase in `../fasi/` e, se serve, le «Trappole» del documento.

Comandi: `flutter pub get`, `flutter analyze` (pulito), `flutter test <file>`, `flutter run -d linux`.

## Trappole

Dalle vecchie trappole (ora archiviate in `../storico/gotchas.md`):

- `flutter test -d linux` rigenera i file l10n: controllare `git status`.
- ARB in 6 lingue, fr/pt con `’`.
- `dart format` solo sui file toccati.
- Test su Windows: `deleteSync` di un file aperto fallisce.
- Goldens: cambiano con la UI, vanno rigenerati e riguardati.
- Build Linux con `HOME` finto: `rustup is not installed` (`metadata_god`).
- Gradle vuole `JAVA_HOME` su jbr-17.
- Prima di "correggere" un bug, cercarlo in `decisioni.md` (es. D-155).

## Termini del codice

Il glossario dei testi dell'interfaccia sta in `ui-e-design.md` § Testi.

| Termine | Significato |
|---|---|
| Blocco (blocco utente) | Brani aggiunti a mano in coda («Aggiungi in coda»): restano subito dopo il corrente, nell'ordine di aggiunta. Vedi `riproduzione-e-coda.md` |
| Riga ombra (shadow row, `kind = 2`) | Riga in `tracks` per un brano ascoltato in streaming, `path = 'stream:<key>'`. Serve a storico, statistiche, playlist, e sta in libreria se `saved` (D-607) |
| `kind` | 0 musica, 1 episodio podcast, 2 stream (ombra) |
| Brano online | Voce di coda con id negativo (`OnlineEntries`), non ancora in libreria |
| Jam | Ascolto condiviso tra dispositivi (LAN o MQTT a distanza). Vedi `sync-backup-jam.md` |
| Daylist | Playlist generata per fascia oraria (`services/daylist/`, file `daylist.json`) |
| Shuffle+ | Shuffle che inserisce brani simili/consigliati (`services/shuffle_plus/`) |
| Smart playlist | Playlist a regole, calcolata al volo (`watchByRules`) |
| «Da Shazam» | Playlist (`kShazamPlaylistName`) che raccoglie i brani condivisi da Shazam |
| Registro | Ciò che ha fatto l’app negli ultimi 30 giorni (`activity_log`), comprese le modifiche automatiche ai brani |
| `albumKey` / `coverKey` | Identità di un album / chiave della copertina (SHA-1 di `albumKey`) |
| `artistKey` | Chiave normalizzata dell'artista, formato salvato (`lib/core/artist_key.dart`) |
| Flavor `full` / `lite` | Android con o senza yt-dlp (`CODECORE_LITE=1`, `CODECORE_YOUTUBE=false`) |

## Decisioni chiave

- D-24: la UI parla solo con i provider.
- D-539: rinomina in FreeKmusic (i nomi interni `codecore` restano: file `codecore.sqlite`, `codecore.log`, canali `codecore/*`).
- D-541: snackbar con anello di conto alla rovescia.
- D-603: copie modificate in `third_party/` per il filtro della voce.
- D-542: questa documentazione per macroaree.
- D-543: Mac nella Release e iOS 15.5 per la prova.
