# Piattaforme

## Scopo
Dove vive il codice nativo (Kotlin, C++/GTK, Swift), come si costruiscono e si pacchettizzano le cinque uscite (Android full/lite, Windows, Linux, macOS) e che cosa il Dart distingue per piattaforma. Serve a sapere dove mettere le mani quando una funzione dipende dal sistema.

## Mappa del codice

### Dart: il confine con la piattaforma
| File | Simbolo | Ruolo |
|---|---|---|
| `lib/core/platform.dart` | `isAndroid`, `isDesktop`, `resolveDefaultFolders`, `debugIsAndroidOverride`, `debugIsDesktopOverride` | Unico punto per «dove sono». I due `debug…Override` sono `@visibleForTesting`: i test li impostano per provare il percorso Android o il layout telefono su un host Linux. |
| `lib/core/constants.dart` | `kEnableYoutube` | `--dart-define=CODECORE_YOUTUBE=false` per la variante lite. |
| `lib/services/perf/perf_probe.dart` | `kPerfBuild`, `kPerfReal`, `kPerfProbe` | `CODECORE_PERF` e `CODECORE_PERF_REAL`: build di misura (vedi `qualita-e-rilascio.md`). |
| `lib/core/paths.dart` | `appSupportDir`, `databaseFile`, `restoreStagingDir` | Cartelle dati (da `path_provider`). |
| `lib/main.dart` | `main` | Gate per piattaforma: orientamento (Android), `JustAudioMediaKit.ensureInitialized()` (Linux e Windows), `AudioService.init` (Android), `MprisControls` (Linux), `SmtcControls` (Windows), widget e nome dispositivo (Android). |
| `lib/services/audio/system_media_controls.dart` | `SystemMediaControls`, `NoSystemMediaControls` | Interfaccia dei controlli di sistema; `mpris_controls.dart`, `mpris_mapping.dart` (Linux), `smtc_controls.dart` (Windows). |
| `lib/services/audio/media_browse_tree.dart` | `MediaBrowseTree`, `DbBrowseSource` | Albero di Android Auto, sui repository esistenti. |
| `lib/services/android/` | `incoming_files.dart`, `media_deleter.dart`, `release_notifier.dart`, `screen_flag.dart`, `widget_bridge.dart`, `widget_sync.dart` | Lato Dart dei ponti Kotlin. |

Fuori da `lib/services/android/`, i canali Kotlin hanno il loro lato Dart in: `lib/core/system_volume.dart` (volume), `lib/core/network_kind.dart` (rete a consumo), `lib/services/app_icon/app_icon.dart` (icona), `lib/services/memory/disk_space.dart` (spazio), `lib/services/export/save_file.dart` (salva), `lib/services/issue/link_opener.dart` (link), `lib/services/audio/output_route.dart` e `bluetooth_outputs.dart` (uscita), `lib/services/share/share_notifier.dart` (servizio di ricezione), `lib/providers/import_notification_providers.dart` (import), `lib/services/online/ytdlp/android_yt_dlp_service.dart` (yt-dlp), `lib/services/jam/remote/jam_beacon.dart`.

### Android (`android/`)
Il video karaoke usa `media_kit_video` con `media_kit_libs_android_video` (libmpv, circa +5,5 MB per ABI nella full). La lite le esclude in `build.gradle.kts` (`packaging.jniLibs.excludes` di `libmpv.so` e `libmediakitandroidhelper.so` con `CODECORE_LITE=1`, D-654). Su macOS: `media_kit_libs_macos_video`. Le librerie sono solo l'estensione della libmpv per il video: l'audio resta ExoPlayer. La lite (`CODECORE_LITE=1`, `kEnableYoutube` falso) non ha YouTube né video: `videoUrl` non esiste nel canale e `karaokeVideoProvider` non viene letto in `main.dart`.

Codice Kotlin in `android/app/src/main/kotlin/com/codecore/player/` (il pacchetto resta `com.codecore.player`).

| File | Canale / ruolo |
|---|---|
| `MainActivity.kt` | Registra i ponti. Canali propri: `codecore/audio` (`outputRoute`, `bluetoothOutputs`, `netPrefix`, `bluetoothOutputActive`, permessi Bluetooth), `codecore/screen` (`keepOn`), `codecore/share` (`startService`, `stopService`, `showOffer`). |
| `CodecoreApp.kt` | `Application`: vive quanto il processo, ridisegna widget e tile quando Dart scrive un nuovo stato. |
| `IncomingBridge.kt` | `codecore/incoming`: ZIP/CSV aperto con FreeKmusic («Apri con», «Condividi»). Copia nella cache (massimo 20 MB), `takeIncoming`, `takeIncomingText`. Gli App Link `https://itzemany.github.io/FreeKmusic/…` (intent-filter `autoVerify` in `MainActivity`, D-702) arrivano come testo con il `#frammento` (`Uri.toString` lo conserva), all'avvio e con `onNewIntent`. |
| `VolumeBridge.kt` | `codecore/volume`: `get` (0..1), `start`/`stop` di un `ContentObserver` che manda `changed`. Alla base della pausa a volume zero. |
| `IconBridge.kt` | `codecore/icon`: l'icona è uno di 16 `activity-alias` di `MainActivity` (`.IconViolaDark`…). `setIcon` ricorda la scelta, `apply` cambia in background. |
| `NetworkBridge.kt` | `codecore/net`: `isMetered`, evento `changed`. Shuffle+ evita i dati mobili. |
| `StorageBridge.kt` | `codecore/storage`: `diskSpace`, `openFolder`. |
| `SaveFileBridge.kt` | `codecore/save`: copia a flusso verso un file scelto dall'utente. |
| `MediaDeleteBridge.kt` | `codecore/media`: elimina dal dispositivo. |
| `MediaPublishBridge.kt` | `codecore/publish`: `sdk`, `publish` (copia in `Music/FreeKmusic` con `MediaStore.Audio`, `IS_PENDING`, MIME audio, sottocartelle), `replace` (riscrive un file pubblicato, per i tag). Errori tipizzati verso Dart (fase 192, niente `!!`): `publish`/`publishAt` → `no_output` (nessun flusso; la riga pendente si cancella); `replace` → `no_output` (nessun flusso), `io` (copia fallita: la destinazione può essere danneggiata, Dart reinstalla l'originale dal giornale `tagwork/`), `replace` (altro errore); una `SecurityException` torna `false` e Dart ripiega sul rename; `SaveFileBridge` → `no_output`, `failed`. Accetta `volume` (nome MediaStore del volume SD): `publish` fallisce sulla SD se manca `DATA`. Solo da Android 11 (D-567). Dart: `lib/services/files/media_publisher.dart`. |
| `RestartChannel.kt`, `RestartActivity.kt` | `codecore/restart`: `restart` avvia `RestartActivity` nel processo `:restart` con il pid di quello principale; l'activity uccide il processo principale, riapre l'app in un task nuovo ed esce (schema di ProcessPhoenix, senza dipendenze). Un `startActivity` seguito dal kill nello stesso processo lascia l'app chiusa sui telefoni veloci. Dart: `lib/services/restart/app_restart.dart` (fase 137). |
| `UpdateChannel.kt` | `codecore/update`: `abi` (`SUPPORTED_ABIS[0]`), `canInstall`, `openInstallSettings`, `sameSigner(path)`, `install(path)` (`FileProvider` + `ACTION_VIEW`). Dart: `lib/services/update/android_update.dart`. |
| `NotifyBridge.kt` | `codecore/notify`: notifica «Nuove uscite», `takeLaunchTarget`. |
| `LinkBridge.kt` | `codecore/link`: `openUrl`, `deviceInfo`. |
| `JamBeaconBridge.kt` | `codecore/jam_beacon`: annuncio e scansione BLE della Jam a distanza. |
| `ImportService.kt` | Servizio in primo piano per import e download (`ImportBridge`, `codecore/import`, `ImportActionReceiver`). |
| `EnrichService.kt`, `EnrichJobService.kt`, `BackgroundWorkBridge.kt` | Completamento della libreria in background (D-1554, D-1555): canale `codecore/background`, vedi «Completamento in background». |
| `PowerBridge.kt` | `codecore/power` (in carica sì/no) e `codecore/battery` (`{level, charging}`). |
| `ReceiveService.kt`, `ShareNotifications.kt`, `ShareActionReceiver.kt` | Servizio in primo piano «ricevi dalla rete locale» e notifiche delle offerte. |
| `NowPlayingWidget.kt` | `NowPlayingWidget4x1`, `NowPlayingWidget2x2`. |
| `PlayTileService.kt` | Tile delle impostazioni rapide. |
| `WidgetStore.kt`, `WidgetActionReceiver.kt`, `MediaKeys.kt` | Stato di widget e tile (preferenze condivise) e tasti media «a freddo». |
| `src/full/kotlin/.../YtDlpChannel.kt`, `NewPipeUrl.kt` | Solo variante full: canale `codecore/ytdlp`, `youtubedl-android`. |
| `src/lite/kotlin/.../YtDlpChannel.kt` | Variante lite: stesso nome, senza yt-dlp. |
| `android/app/build.gradle.kts` | `namespace`, `applicationId`, varianti, firma, minify. |
| `android/app/src/main/AndroidManifest.xml` | Permessi, servizi, widget, tile, `AudioService`, metadati Android Auto. |

L'`assetlinks.json` dell'App Link sta nel repo `iTzEmany.github.io` (radice del dominio, `/.well-known/`), non in `docs/site`. L'import da link chiede conferma prima di ogni rete, uno alla volta; un brano singolo apre Cerca.

### Windows, Linux, macOS
| Percorso | Ruolo |
|---|---|
| `windows/runner/main.cpp` | Crea la finestra «FreeKmusic». |
| `windows/CMakeLists.txt` | Include `-D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS`. |
| `packaging/windows/freekmusic.iss` | Inno Setup: installa in `{localappdata}\Programs\FreeKmusic`, porta `yt-dlp.exe` e `ffmpeg.exe` e le licenze. |
| `linux/CMakeLists.txt` | `BINARY_NAME "freekmusic"`, `APPLICATION_ID "com.freekmusic.player"`. |
| `linux/runner/my_application.cc` | Finestra GTK «FreeKmusic». |
| `linux/runner/CMakeLists.txt` | `libgcc_s` va collegata prima di Flutter, altrimenti un errore Rust chiude l'app (D-1559). |
| `scripts/package-linux.sh`, `scripts/package-appimage.sh` | Zip, `.deb` (`/opt/freekmusic`, `/usr/bin/freekmusic`), AppImage con libmpv. |
| `packaging/linux/freekmusic.desktop`, `packaging/linux/deb/control.in` | Voce di menu e metadati del `.deb`. |
| `packaging/flatpak/com.freekmusic.player.yml` (+ `.desktop`, `.metainfo.xml`, `icon-512.png`) | Manifest Flatpak. |
| `macos/Runner/` | `AppDelegate.swift`, `MainFlutterWindow.swift`, `Configs/AppInfo.xcconfig` (`PRODUCT_NAME = freekmusic`, `com.freekmusic.player`), entitlements. |

## Come funziona

### Identità dell'app Android
`namespace = "com.codecore.player"` è solo il pacchetto del codice e della classe `R`. L'`applicationId` è quello che vede il sistema: `com.freekmusic.player` (D-539), oppure `com.freekmusic.player.perf` con `CODECORE_PERF=1`, con dati propri. Un'app con id nuovo è un'app nuova: i dati si portano col backup. Il canale di notifica di `audio_service` è `com.freekmusic.player.audio` (in `main.dart`).

### «Flavor» full / lite / perf
Non sono `productFlavors` di Gradle: sono variabili d'ambiente lette da `build.gradle.kts`.
| Variante | Come | Effetto |
|---|---|---|
| full | predefinita | Sorgenti `src/full/kotlin`; `youtubedl-android` (yt-dlp, Python, QuickJS, ffmpeg) e NewPipeExtractor. |
| lite | `CODECORE_LITE=1` e `--dart-define=CODECORE_YOUTUBE=false` | Sorgenti `src/lite/kotlin`, niente yt-dlp, niente download da YouTube (`kEnableYoutube` falso). Le due metà vanno sempre insieme. |
| perf | `CODECORE_PERF=1` (e `--dart-define=CODECORE_PERF=true`) | `applicationId` `.perf`, etichetta «FreeKmusic Perf». Solo per `scripts/perf_device.py`. |
Le release producono un APK per ABI (`arm64-v8a`, `armeabi-v7a`), `minify` e `shrinkResources` attivi (`proguard-rules.pro`). Senza `android/key.properties` si firma con la chiave di debug.

### La sessione media è l'unico punto di comando
Widget, tile, Android Auto e orologio mandano tasti alla sessione di `audio_service`; non toccano DB o file. Dart scrive titolo, artista, copertina e stato in `FlutterSharedPreferences` (`flutter.widget.*`, tramite `widget_bridge.dart`); `CodecoreApp` ascolta `flutter.widget.stamp` e ridisegna. Non c'è un canale perché il motore avviato da `audio_service` senza attività non ha quelli di `MainActivity`. A freddo `MediaKeys.pressSurely` preme il tasto due volte (R63). L'albero di Android Auto (`MediaBrowseTree`) include i brani in streaming delle playlist: si riproducono se c'è rete (D-674).

### Aggiornamento dall'app per piattaforma (fase 132)
Dettagli in `online.md`; qui solo cosa tocca la piattaforma.
- **Android**: permesso `REQUEST_INSTALL_PACKAGES` e `provider` `androidx.core.content.FileProvider` con autorità `${applicationId}.updates`, che espone solo `cache/updates` (`res/xml/update_paths.xml`). Anche la lite ha l'aggiornamento.
- **Windows**: il setup parte silenzioso con `/CLOSEAPPLICATIONS`; la riga `[Run]` di `freekmusic.iss` con `Check: WizardSilent` riapre l'app. Da provare su Windows: se i figli `yt-dlp.exe`/`ffmpeg.exe` in corso tengono bloccati i file (prova nella 133.3).
- **Linux**: AppImage (`$APPIMAGE` con eseguibile sotto `APPDIR` o `/tmp/.mount_`) si sostituisce da sola (solo se la firma Ed25519 è valida; il vecchio file resta finché il nuovo non ha superato la prova di avvio, vedi `qualita-e-rilascio.md`); `.deb` si riconosce solo da `/usr/bin/freekmusic`, `/usr/lib/freekmusic/`, `/opt/freekmusic/`; Flatpak da `$FLATPAK_ID`; il resto è lo zip. `.deb`, Flatpak e zip aprono il browser.
- **macOS**: solo browser sullo zip.

### Windows
Backend audio libmpv (`just_audio_media_kit`, librerie `media_kit_libs_windows_video` al posto di `_audio` per il video karaoke, D-637), controlli di sistema SMTC (`smtc_windows`, un crate Rust compilato da cargokit). Il rilascio è un installer Inno Setup con `yt-dlp.exe` e `ffmpeg.exe` (build LGPL) accanto all'app. Nota MSVC: `permission_handler_windows` include `<experimental/coroutine>`, che con MSVC 14.51 dei runner GitHub dà l'errore STL1011; la definizione in `windows/CMakeLists.txt` lo silenzia (PR #163).

### Linux

Backend libmpv, MPRIS (`MprisControls`, percorso `/org/codecore/track/<id>` in `mpris_mapping.dart`). Tre pacchetti: zip e `.deb` da `package-linux.sh`, AppImage da `package-appimage.sh` (copia libmpv e le sue dipendenze, tranne quelle di ogni desktop). Il Flatpak (`org.freedesktop.Platform` 25.08) costruisce da sorgente `libplacebo` 6.338.2 e `libass` 0.17.3 perché mpv 0.38 li richiede e nemmeno il 25.08 li ha (verificato: nessun `libplacebo.pc` nell'SDK), poi `libmpv` contro l'ffmpeg 7.1 del runtime; `yt-dlp` è un file fissato per hash. L'estensione `ffmpeg-full` non esiste più dal 25.08: i codec extra li dà `codecs-extra` (`25.08-extra`), che il runtime monta da solo, quindi il manifest non dichiara più `add-extensions`; l'AAC si decodifica già con l'ffmpeg del runtime (provato con libmpv nel sandbox). Permessi: rete, audio (PulseAudio), Wayland/X11, `xdg-music`, `xdg-download`, nome MPRIS `org.mpris.MediaPlayer2.freekmusic`.

### Impostazioni su Linux e Windows (fase 191, F-300)

Le impostazioni stanno in `<appSupport>/settings.json` (`JsonFileStore`), non nel `shared_preferences.json` del plugin: scrittura atomica (tmp + `rename`), copia `.bak`, scritture raggruppate. `flushDesktopSettings()` scrive subito su pausa/`hidden`/`detached`, chiusura finestra, riavvio e aggiornamento. `rename` su Windows si prova nel job Windows della CI (`atomic_file_test`, `json_file_store_test`); il riavvio col file danneggiato a mano su una macchina Windows vera resta da fare. Android non cambia. Dettagli in `libreria-e-dati.md`.

### macOS
Il runner Flutter esiste in `macos/` (id `com.freekmusic.player`). `just_audio_media_kit` si inizializza solo su Linux e Windows, quindi su macOS suona il backend nativo di `just_audio`. La CI lo compila con `flutter build macos --debug` nel job `build-apple` (solo a mano). La release (D-543) ha il job `macos`: `flutter build macos --release` e `.app` in zip non firmato (`FreeKmusic-<versione>-macos.zip`), senza yt-dlp né ffmpeg dentro. Niente firma né notarizzazione. Il video karaoke usa media_kit direttamente (`MediaKit.ensureInitialized` alla prima creazione del player video, non in `main.dart`).

### Istanza unica, «Apri con» e titolo della finestra (fase 158, D-727, D-736)
- **Linux** (`my_application.cc`): `GApplication` con `G_APPLICATION_HANDLES_OPEN`. Una seconda istanza vede `is_remote`, inoltra i file con `g_application_open` (via D-Bus) ed esce; la prima li tiene in una lista, fa `gtk_window_present` e avvisa Dart con `opened`. `FREEKMUSIC_NON_UNIQUE=1` toglie l'unicità (prove e `flutter run` accanto all'app installata).
- **Windows** (`main.cpp`, `flutter_window.cpp`): mutex `Local\FreeKmusic.SingleInstance`; se esiste, la seconda istanza trova la finestra per classe, `SetForegroundWindow` e spedisce gli argomenti con `WM_COPYDATA` (UTF-8, uno per riga), poi esce. Da provare su una macchina Windows. Se la prima istanza non ha ancora la finestra, può partire una seconda istanza (raro). La classe della finestra è `FREEKMUSIC_RUNNER_WIN32_WINDOW`, per non colpire altre app Flutter.
- **Canale `freekmusic/window`**: `takeFiles` (i percorsi in attesa), `opened` (nativo verso Dart), `setTitle`. Lato Dart `lib/services/platform/open_files.dart`: i percorsi (argomenti di `main` e canale, anche `file://`) suonano dopo il ripristino della coda, più file in ordine; un file fuori dalle cartelle della libreria non suona e mostra l'avviso «Aggiungi alla libreria» (aggiunge la sua cartella e lo suona).
- **Titolo** (`window_title.dart`): «Artista — Titolo · FreeKmusic» mentre suona, «FreeKmusic» in pausa o senza brano; il separatore è scritto con escape perché le guardie vietano « · » nelle stringhe.
- **Limite Flatpak**: un file aperto dal portale dei documenti (`/run/user/<uid>/doc/...`) fuori dalle cartelle leggibili non suona e non scrive righe in `tracks`: uno snackbar chiede di aggiungere la sua cartella dalla Libreria.
- `.desktop` (Flatpak e deb/AppImage): `MimeType` audio ed `Exec=… %U`.

### «Apri con» su Android e Windows (fase 187.4, D-921, F-601)
- **Android**: un intent VIEW `audio/*` (`AndroidManifest.xml`) arriva a `incoming_files.dart` e passa da `OpenFiles`. Prima si usa il percorso reale del file; se non è leggibile, il file si copia nella cache (fino a 300 MB, pulita dopo 24 ore) e suona fuori dalla libreria. Gli intent già presenti (SEND, zip/csv/testo) restano invariati.
- **Windows**: l'installer (`packaging/windows/freekmusic.iss`) aggiunge FreeKmusic a «Apri con» per mp3, m4a, flac, ogg, opus e wav, senza impostarlo come predefinito. Da provare su una macchina Windows.

### Notifiche sul computer (fase 187.2, D-919, F-608)
- **Linux**: `DbusNotifier` (`lib/services/notifications/desktop_notifier.dart`) parla con `org.freedesktop.Notifications` via `dbus`. **Windows**: `WindowsToastNotifier` usa il pacchetto `windows_notification`. Il provider è `desktopNotifierProvider` (`desktop_notifier_providers.dart`).
- Coprono: nuove uscite, import finito, condivisione in arrivo, nuovi episodi dei podcast. Il testo è scritto con escape e il timeout è di 5 s.

### Android Auto: nove cartelle (fase 187.3, F-610)
La radice di `MediaBrowseTree` (`media_browse_tree.dart`) ha nove cartelle: le sei di prima più Podcast, Daylist e Offline; la cartella Radio compare solo se ci sono radio. Gli id esistenti non cambiano, ogni cartella è limitata a `kBrowseLimit`, e i brani mancanti o ignorati non compaiono.

### Finestra, tray e trascinamento sul desktop (fase 159, D-718, D-727, D-729, D-739)
- **Pacchetti**: `window_manager ^0.7.2` e `tray_manager ^0.9.2` sono scritti sopra `nativeapi` (FFI con hook di build, `cnativeapi` compila C++ con `pkg-config gtk+-3.0 x11 xi` su Linux); `nativeapi ^0.6.3` (197: la 0.5 non compila con Dart 3.14) è dichiarato nel `pubspec.yaml` solo per `DisplayManager` (già nel lock come base dei due). `flutter test` esegue gli hook di build: la CI ha bisogno di `libgtk-3-dev libx11-dev libxi-dev pkg-config clang`. La base è compilata anche negli APK Android: `libcnativeapi.so` pesa circa 2,4 MB (2.389.920 byte secondo `unzip -l`, arm64-v8a) in un APK debug arm64; a 4 ABI la build debug va in OOM.
- **Finestra** (`lib/services/window/window_host.dart`, `window_state.dart`): `PlatformWindowHost` usa l'API nuova (`WindowManager.instance.getCurrent()`: `bounds`, `show`, `hide`, `focus`, `isVisible`, eventi `WindowMovedEvent`, `WindowResizedEvent`, `WindowCloseRequestedEvent`); il veto è `request.cancel()` solo se `request.isCancelable` (la distruzione dopo «Esci» non lo è). Posizione e dimensione si salvano 500 ms dopo l'ultima modifica (`windowBounds`, sul dispositivo, D-739). Al ripristino un rettangolo più grande di tutti gli schermi insieme o con meno di 120x60 px su uno schermo è scartato. Su Wayland si legge e si imposta solo la dimensione (il client non può posizionare la finestra).
- **Tray** (`tray_service.dart`): la X della finestra è sempre intercettata: nasconde (opzione «Chiudi nella barra di sistema» accesa **e** tray disponibile) oppure esce dalla funzione unica `quitAppProvider` (Ctrl+Q, X, «Esci»), che chiude l'icona, salva coda e posizione e poi chiama `exitApplication`. Dopo l'avvio dell'uscita gli eventi di chiusura sono ignorati (`_quitting`). Mostra/Nascondi chiede sempre `isVisible()` alla finestra. Windows: il clic sull'icona fa Mostra/Nascondi. Linux: la tray c'è solo se sul bus di sessione esiste `org.kde.StatusNotifierWatcher` **e** `IsStatusNotifierHostRegistered` è vero, valutato una volta all'avvio (GNOME senza l'estensione AppIndicator: nessuna tray, la X chiude). In un Flatpak (`/.flatpak-info` o `FLATPAK_ID`) la tray resta spenta finché non è provata in un Flatpak vero, così la X non nasconde mai la finestra senza icona (il `--talk-name` resta nel manifest).
- **Seconda istanza con la finestra nascosta**: Linux, `shown_once` in `first_frame_cb`; `activate` e `open` mostrano e presentano la finestra solo dopo il primo frame (prima: finestra nera). Windows, la proprietà `FreeKmusicShown` sulla finestra (messa al primo frame) dice a `ForwardToRunningInstance` di fare `ShowWindow(SW_SHOW)` se è nascosta; da provare su Windows.
- **Trascinamento** (`desktop_drop`, `drop_overlay.dart`): i file audio passano da «Apri con» (stesso ordine, avviso fuori libreria, portale Flatpak); cartelle e non audio sono rifiutati con un messaggio. Resta a `desktop_drop` 0.8: la 0.9 vuole `cross_file` 0.4 e `share_plus` 13 è ancora a 0.3 (197).

### Scorciatoie da tastiera desktop (fase 158, D-732, D-738, D-740)
- **Una tabella** (`ShortcutAction` in `lib/ui/shell/shell_keys.dart`): azione, gruppo, tasti (`ShortcutKey`, con `textOnly` per i tasti che con un campo di testo in primo piano sono testo). Alimenta le associazioni dello shell (`AppShell._shortcuts` dà un solo gestore per azione: `shortcutBindings`), la finestra aperta con «?» (`shortcuts_overlay.dart`) e Impostazioni > Scorciatoie. Una azione nuova = una voce nella tabella + il testo in `ShortcutAction.text` + il gestore nello shell.
- Tasti: Spazio, Ctrl+←/→ (brano), Ctrl+↑/↓ (volume), Alt+← o Backspace (indietro), Alt+→ (avanti, `ForwardStack.forward`), F5 (ricarica), Ctrl+, (Impostazioni, nella scheda Home), Ctrl+F o `/` (cerca), Ctrl+L («Cerca e incolla un link»: Cerca col testo degli appunti, via `searchPrefillProvider`), `?` (elenco), Ctrl+Q (esci con `ServicesBinding.exitApplication`, come la chiusura della finestra; `quitAppProvider`). `/` e `?` usano `CharacterActivator`: contano il carattere, qualunque tastiera richieda Shift. Backspace, Spazio, `/`, `?` e Ctrl+↑/↓ non scattano in un campo di testo. I tasti multimediali e l'Esc dell'anteprima restano fuori tabella.
- **F5** = `reloadRequestProvider` (contatore) e `listenReload` (`ui_providers.dart`): reagisce solo la pagina in primo piano (route corrente e scheda visibile). Cerca rifà la stessa ricerca, Nuove uscite lancia «Controlla ora», le pagine online (`OnlinePageFrame`: artista, album, playlist e classifica, discografia, brani) rifanno il `onRefresh` del tirare-per-aggiornare. Le altre pagine non fanno niente.
- Prova di sistema: `integration_test/desktop_flow_test.dart` (Alt+→, Backspace, F5, `/`, Ctrl+L, Ctrl+, e `?`; Ctrl+Q no, chiuderebbe il test).

### Completamento in background (Android, D-1554, D-1555)
Lato Dart: il ponte `lib/services/android/background_work_bridge.dart` e il controllore `lib/providers/background_completion_providers.dart` (servizio, job, batteria). Guida: [completamento](../guida/completamento.md).
- **Regole** (`EnrichCompleterNotifier._backgroundIdle`): lontano dallo schermo e senza musica si lavora solo se il servizio o il job tengono viva l'app e c'è corrente (job, in carica, o batteria almeno al 50 %; livello ignoto = no). Il servizio parte su `hidden`/`paused` se c'è un giro in corso o un ritentativo dei generi in coda, e si ferma appena non serve. L'interruttore «Continua in background» (`backgroundEnrich`, solo di questo telefono: nel backup sì, nella sincronizzazione no) ferma servizio e job quando è spento. Senza servizio, il job mostra la sua notifica (`notice`, ID 4204, tolta da fine, stop o annullamento). L'ultimo giro in background (`enrichBgLast`) sta sotto l'interruttore; il Registro segna quei giri con `detail.background`. «Pausa» resta salvata (`enrichPaused`), annulla il job e vale anche per i processi senza finestra; la tolgono «Riprendi» o una finestra che si apre da zero. `jobDone` va una volta sola per job, quando il completer non ha più niente in corso. Finché un giro è in corso il WakeLock si rinnova ogni 10 minuti; senza rete il servizio resta fino a 10 minuti senza WakeLock (da lontano non si potrebbe riavviarlo); a batteria, con il solo ritentativo dei generi in coda, si ferma.
- **App lasciata**: `EnrichService` (primo piano, tipo `specialUse`, notifica silenziosa con «Pausa») va avviato finché l'app è visibile o appena lasciata; da Android 12 un avvio più tardi è rifiutato e `start` risponde `false`. WakeLock di 30 minuti e lock Wi-Fi rinnovati a ogni `update`. `START_NOT_STICKY`; lega `AudioService` (`AudioEngineHold`), così il motore Flutter resta vivo anche se l'app esce dai recenti.
- **App chiusa**: `EnrichJobService` (`JobScheduler`, periodico 15 minuti, solo in carica e con rete, resta dopo il riavvio) crea il motore condiviso senza finestra, gli aggiunge `EngineBridges` e avvisa Dart (`jobStarted`, oppure `jobPending` a freddo); `jobDone(more: false)` allunga il periodo a 6 ore. Android ferma una corsa dopo circa 10 minuti (`jobStopped`). Il motore resta in cache anche dopo il job (Android Auto può esservisi collegato). Il periodo ha un flex (5 o 30 minuti): senza, un job periodico appena registrato partirebbe subito. Il periodo corto torna quando si apre l'app, la si lascia con del lavoro o finisce una scansione (mai mentre un job gira).
- **Senza finestra** (avvio dal job) `main` non chiama `runApp` finché non compare una finestra (`onFirstWindow`, `services/android/first_window.dart`): niente di ciò che la radice osserva parte (hub in LAN, notifiche, controlli, backup, download). Se parte la riproduzione (widget, cuffie, auto) `runApp` viene chiamato subito, perché la radice applica al player le impostazioni (cronologia, volume, velocità, dissolvenza, equalizzatore). `main` ascolta solo `backgroundCompletionProvider`; la coda salvata viene ripristinata, in pausa, per i tasti media.
- **Arresto forzato** dalle impostazioni (su alcuni produttori anche lo scorrimento dai recenti): Android cancella il job; torna alla prossima apertura dell'app.

### Differenze per piattaforma
| Aspetto | Android | Windows / Linux | macOS |
|---|---|---|---|
| Audio | ExoPlayer | libmpv | nativo di `just_audio` |
| Controlli di sistema | `audio_service` (notifica, schermata di blocco, cuffie) | SMTC / MPRIS | non cablati in `main.dart` |
| Equalizzatore | `AndroidEqualizer` (la voce compare solo se `equalizerProvider` non è nullo) | assente (il filtro `af` di mpv è di `scaletempo`) | non verificato |
| Permessi file | `READ_MEDIA_AUDIO` (`READ_EXTERNAL_STORAGE` fino ad API 32) | nessuno | sandbox |
| Cartelle predefinite (`resolveDefaultFolders`, `lib/core/platform.dart`) | libreria `/storage/emulated/0/Music`, download `Music/FreeKmusic` (MediaStore da Android 11; sotto, cartella dell'app) | Linux: `XDG_MUSIC_DIR` / `xdg-user-dir MUSIC`, ripiego `~/Music`; Windows `%USERPROFILE%\Music`; download in `<Musica>/FreeKmusic` | `~/Music`; iOS: cartella documenti |
| Memoria dei download (D-579) | `effectiveLocation` (`lib/core/storage_volumes.dart`): scheda tolta = interna. Android 11+: `<SD>/Music/FreeKmusic` con MediaStore; Android 10: cartella dell'app sul volume | cartella scelta dall'utente, aggiunta alla libreria | non verificato |
| Backup automatico | Android: `Documents/FreeKmusic` con `dart:io` (MediaStore rifiuta i file non multimediali in `Music/`, provato sul Mi A3 il 6 dic 2026) | cartella scelta, altrimenti `Documenti/FreeKmusic/Backup` dell'app | non verificato sul telefono |
| Modelli e dizionari (D-673) | traduzione (ML Kit, 20 lingue) e modello karaoke Spleeter: sezioni presenti (`lyricsTranslatorProvider` e `separationServiceProvider` non nulli); dizionario CC-CEDICT presente | solo il dizionario: le sezioni Traduzione e Karaoke non compaiono | come desktop |
| Orientamento | bloccato in verticale, salvo lo schermo intero del video karaoke (orizzontale e immersivo, poi ripristinato) | libero | libero |
| Video karaoke (D-632, D-637) | libmpv da `media_kit_libs_android_video`, nella full (circa +5,6 MB per ABI), assente nella lite | Windows: `media_kit_libs_windows_video`; Linux: libmpv di sistema | `media_kit_libs_macos_video` (compilato solo in CI); iOS: nessuna libreria, non supportato |
| Scoperta in LAN (`discovery.dart`) | senza `reusePort` | `reusePort` solo su Linux | `reusePort` |

## Invarianti da non rompere
- **Android 10: `requestLegacyExternalStorage` (D-630).** Senza il flag la scansione di `Music` fallisce con errno 13 (scoped storage); da Android 11 il flag è ignorato. Le funzioni su file, download e SD si provano anche su Android 10.
- **Rete in chiaro (F-804, `res/xml/network_security_config.xml`).** Android confronta i nomi degli host, non gli intervalli RFC1918: «chiaro solo in LAN» non si può scrivere. La Jam in LAN (ExoPlayer, host come IP) e le radio http usano `http://`, quindi la base resta in chiaro e ogni host Internet che l'app chiama è `cleartextTrafficPermitted="false"` (`domain-config` con sottodomini). `dart:io` (Dio) ignora il file: gli URL Internet in `lib/` sono https per costruzione e `test/platform/cleartext_urls_test.dart` vieta nuovi `http://` fissi. Un nuovo host Internet va aggiunto alla lista.
- **Permessi e manifest (F-806..F-808).** Ogni `uses-permission` ha sopra un commento con il motivo; `ManifestPolicyTest` (JVM) lo verifica. `REQUEST_INSTALL_PACKAGES` e il FileProvider `.updates` restano nel manifest comune: full e lite escono entrambe su GitHub e si aggiornano da sole (non ci sono flavor Gradle, solo `CODECORE_LITE`); andrebbero spostati solo con una build F-Droid vera (F-1005). `requestLegacyExternalStorage` resta: su Android 10 vale qualunque `targetSdk` (la nota F-808 era sbagliata). I permessi Bluetooth/Companion sono tutti usati (JamBeaconBridge, CompanionResume).
- **Canali Android (F-800..F-802, F-1328).** Ogni chiamata passa da `invokeAndroid`, che trasforma `PlatformException` in `AndroidChannelException(method, code)`; i gestori Kotlin rispondono a un argomento mancante con `result.error("bad_args")`, mai `!!` (`ChannelArgsTest`). I lock Wi-Fi del trasloco e dell'import sono `TimedWifiLock`: si rilasciano da soli dopo 6 h come il WakeLock dell'import, e allo stop. I canali `codecore/audio` usano ancora `invokeMethod` diretto.
- **Audio focus (F-1329).** L'app usa i default di just_audio (`handleInterruptions: true`, `androidApplyAudioAttributes: true`): la perdita del focus mette in pausa, quella temporanea riprende alla fine, le cuffie staccate (becoming-noisy) mettono in pausa; l'abbassamento (duck) lo fa il sistema, perché l'uso è musica. `test/services/audio/audio_focus_test.dart` vieta di spegnerli. Sul telefono è provato solo che l'app prende il focus; perdita del focus da un'altra app e cuffie staccate non sono provate.
- **Desktop (F-810, F-1330, F-811).** Su Linux `ResumeWatcher` (segnale logind `PrepareForSleep`) dopo la sospensione riapre il brano al suo punto e riprende se suonava (in pausa resta in pausa; un brano online aspetta la rete, con attesa limitata; non per l'ospite di un Jam; in Flatpak serve `--system-talk-name=org.freedesktop.login1`); su Windows non c'è ancora una sorgente d'evento. Il cambio di dispositivo audio non si segue (just_audio_media_kit tiene privato il `Player` di media_kit). La disponibilità del tray si ricontrolla a ogni chiusura (un tentativo in più, massimo 1 s ciascuno, il risultato non si memorizza): senza icona la X chiude l'app invece di nascondere la finestra. Licenza del metainfo Flatpak `GPL-3.0-only` (il LICENSE non concede «or later»).
- **Nessun `Platform.isX` sparso per nuove funzioni**: usa `isAndroid` e `isDesktop` di `core/platform.dart`, così i test possono forzarli. (Oggi 24 file usano ancora `Platform.is…` direttamente, per lo più in `main.dart` e nei servizi di piattaforma; il nuovo codice non li aumenta.)
- **Nomi dei canali invariati** (`codecore/…`): Dart e Kotlin devono restare allineati; sono parte del filo (vedi `sync-backup-jam.md`).
- **`namespace` resta `com.codecore.player`** finché le classi Kotlin stanno in quel pacchetto: cambiarlo senza spostare i file rompe la `R` e il manifest (`.MainActivity` è relativo al namespace).
- **`applicationId` e `appLabel` dipendono da `perf`**: la build di misura non deve mai poter sovrascrivere l'app vera.
- **La variante lite ha tre parti da tenere insieme**: `CODECORE_LITE=1` (sorgenti `src/lite`, niente yt-dlp, esclusione di `libmpv.so` e `libmediakitandroidhelper.so`), `--dart-define=CODECORE_YOUTUBE=false`, e ogni funzione di YouTube dietro `kEnableYoutube`. Il video karaoke non deve mai poter partire dove la libmpv non c'è.
- **Il cambio dell'icona avviene in background** (`IconBridge.apply`): cambiare l'alias attivo mentre l'utente guarda può far chiudere l'app al launcher.
- **Un nuovo canale usato anche dal servizio senza attività** non può passare da `MainActivity`: va su `FlutterSharedPreferences` come i widget.
- **Nessun lavoro pesante nel thread UI**; sui ponti, risultati rapidi o asincroni.
- **I pacchetti del Flatpak sono fissati** (commit, hash): aggiornarli è una scelta, non un effetto collaterale.

## Come si estende
- **Nuovo ponte Android**: `object XxxBridge` con `register(messenger, context)` in un file nuovo di `main/kotlin/...`, chiamato da `MainActivity.configureFlutterEngine`; lato Dart una classe con `MethodChannel` iniettabile (come `SystemVolume` o `NetworkKind`) e un fake nei test. Nome del canale `codecore/<nome>`.
- **Nuova funzione solo Android**: il Dart passa da `isAndroid`; il test imposta `debugIsAndroidOverride = true`.
- **Nuova funzione solo desktop**: `isDesktop`; il test imposta `debugIsDesktopOverride = false` per vedere il layout telefono.
- **Nuova funzione legata a YouTube**: dietro `kEnableYoutube`, e una versione vuota in `src/lite/kotlin` se tocca `YtDlpChannel`.
- **Permesso audio (fase 135, D-678)**: `lib/core/permissions.dart` chiede `Permission.audio` (Android 13+, `READ_MEDIA_AUDIO`) e `Permission.storage` (prima); `hasAudioPermission` vale se uno dei due è concesso (permission_handler dà negato quello che non esiste in quella versione). Il permesso può sparire senza che l'utente lo tocchi (successo sul Motorola il 21/11): l'handler lo ricontrolla quando un file locale non si apre, e `audioPermissionProvider` a ogni ritorno nell'app. File caricati via adb appartengono alla shell: senza il permesso non si leggono, e i tag non si scrivono comunque (scoped storage).
- **Nuovo permesso Android**: in `AndroidManifest.xml` e nella richiesta runtime lato `MainActivity`; se il servizio è in primo piano, aggiungi il tipo corretto.
- **Nuovo widget o tile**: un `AppWidgetProvider` o `TileService` che legge solo `WidgetStore`; i dati li scrive `widget_sync.dart`.
- **Nuovo pacchetto Linux/Windows**: nuovo script in `scripts/` o `packaging/`, poi un job in `release.yml` (vedi `qualita-e-rilascio.md`).
- **Nuovo identificativo di app**: mai a caso; è una decisione (D-539), perché cambia la cartella dei dati.
- **Database desktop nella cartella dati dell'app**: su Windows, Linux (anche Flatpak, dove Documenti non è raggiungibile) e macOS `databaseFile()` è `<appSupport>/codecore.sqlite`; `databaseDir()` (`lib/core/paths.dart`) è l'unica fonte del percorso, usata anche da `driftDatabase`. Al primo avvio `resolveDatabaseDir` COPIA il vecchio `<Documenti>/codecore.sqlite` (e `-wal`/`-shm`/`-journal`) se il nuovo non esiste, senza toccare l'originale; se la copia fallisce, quell'avvio usa ancora Documenti e riprova al successivo. Su Android e iOS resta la cartella documenti (già privata dell'app).

## Trappole
- **`share_plus` (D-670) solo dietro `ExternalShare`** (`lib/services/share/external_share.dart`, provider `externalShareProvider`): foglio di sistema di Android/Linux/Windows; `origin` ancora il foglio su desktop. Se `share_plus` lancia, la UI ripiega su «Copia testo». Su Linux `shareText` aprirebbe un `mailto:` e risponderebbe «unavailable» senza errore: `SharePlusExternalShare` lancia prima di chiamarlo (e `ExternalShareActions` non scrive il file m3u8), quindi si copia sempre. Windows ha il foglio e accetta i file da 10 RS5 (prima `UnimplementedError` → copia). Il `ShareResult` non si legge (Android e Windows dicono «unavailable» anche a condivisione riuscita). I test usano un finto, mai il canale nativo.
- **`file_picker` passa dal SAF** e non c'è `MANAGE_EXTERNAL_STORAGE`: una cartella scelta a mano non è scrivibile con `dart:io` su Android; per questo i backup settimanali vanno sempre in `Documenti/FreeKmusic` (la pagina Backup la mostra, senza scelta) e i download sulla SD nella cartella dell'app. `MediaStore.Files` con `RELATIVE_PATH` `Music/FreeKmusic/Backup` fallisce sul Mi A3 (Android 11, 6 dic 2026): `IllegalArgumentException: Primary directory Music not allowed for content://media/external_primary/file; allowed directories are [Download, Documents]`.
- **`flutter build apk` vuole il JDK 17 di JetBrains**: `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=~/.jdks/jbr-17.0.14/bin:$PATH flutter build apk --debug`. Con il Java di sistema Gradle fallisce.
- **`gradlew --stop` di un agente ferma la build di un altro**: due build Gradle in parallelo non si fidano; una alla volta. Dopo un processo interrotto, «Gradle build daemon disappeared unexpectedly»: `cd android && ./gradlew --stop` e si rilancia.
- **Mi A3, APK di debug**: `install -r -d` (col solo `-r` va in VERSION_DOWNGRADE).
- **yt-dlp su Android si aggiorna solo se viene chiamato**: l'aggiornamento parte in `ensureInit()` di `YtDlpChannel.kt` (full). La versione in uso: `run-as <pacchetto> cat shared_prefs/youtubedl-android.xml` (`dlpVersion`).
- **File grandi su un MethodChannel**: mai come `Uint8List` (copia nell'heap Java, `OutOfMemoryError`). Per salvare usa `saveFileAt` (`codecore/save`).
- **Selettore di file (DocumentsUI) sul Mi A3 via adb**: i tocchi non arrivano; `input keyevent TAB TAB ENTER` con il file copiato per primo. Un `am start -a SEND` con `file://` o `content://` dà `SecurityException` in `IncomingBridge`: non è un bug.
- **Ricevitore di broadcast di sistema: `RECEIVER_EXPORTED`** da Android 13 (caso `BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED`); sul Mi A3 (Android 11) il difetto non si vede.
- **Il prefisso di rete si legge con `java.net.NetworkInterface`**, non con i `LinkProperties` (D-227).
- **App Linux in uno schermo virtuale**: dentro `xvfb-run` serve `env -u WAYLAND_DISPLAY GDK_BACKEND=x11`, altrimenti la finestra si apre sullo schermo dell'utente. Comando completo in `.claude/pilot.md`.
- **Build Linux con `HOME` finto: «rustup is not installed»**: `metadata_god` compila Rust e cerca rustup nella home. Sotto `xvfb-run` tieni `HOME` vero e sposta solo `XDG_DATA_HOME` e `XDG_CONFIG_HOME`.
- **Integration test su Linux un file per volta**; il driver deve chiamare `JustAudioMediaKit.ensureInitialized()`, come `main`.
- **Movimento ridotto su Android via adb**: Flutter legge `transition_animation_scale`; servono tutti e tre `animator_duration_scale`, `transition_animation_scale`, `window_animation_scale` a 0, e a fine prova di nuovo a 1.
- **Rotazione dei telefoni**: l'utente la tiene spenta; una prova che forza l'orizzontale legge e poi ripristina `accelerometer_rotation` e `user_rotation`.
- **Pausa a volume zero in secondo piano**: il tasto volume su riprende solo entro circa 2 s (limite di Android).
- **`IndexedStack` e `TickerMode`**: vedi `ui-e-design.md`.
- **Un filtro che mpv non sa costruire ferma la riproduzione**: il filtro della voce in tempo reale è stato tolto (D-624, fase 130); la libmpv di Windows ha `--disable-filters`, quindi un filtro `af` nuovo va provato lì prima di aggiungerlo.
- **Un APK full senza libmpv cade al primo `Player()`** (`UnsatisfiedLinkError`): l'esclusione in `build.gradle.kts` vale solo con `CODECORE_LITE=1`. Dopo una build lite, `unzip -l app-*-release.apk | grep libmpv` non deve trovare nulla.
- **iOS non ha le librerie video**; macOS e i pacchetti Linux (AppImage, `.deb`, Flatpak) con `media_kit_video` non sono ancora provati fuori dalla CI.
- **Entitlements macOS**: `macos/Runner/Release.entitlements` ha `app-sandbox`, `network.client`, `network.server` e `files.user-selected.read-write`. Un entitlement in meno e l'app sandboxed perde rete o accesso ai file.

## Decisioni chiave
| ID | Significato |
|---|---|
| [D-227](../decisioni.md) | Prefisso di rete su Android con `NetworkInterface`. |
| [D-269](../decisioni.md) | Segreti della Jam: file su desktop, DataStore su Android. |
| [D-502](../decisioni.md) | Redmi Note 9 Pro come telefono di prova: solo l'app, mai i file presenti. |
| [D-535](../decisioni.md) | Volume dei dispositivi di prova a zero. |
| [D-538](../decisioni.md) | v1.4.0 senza release (build Windows MSVC 14.51, Flatpak); si pubblica v1.4.1. |
| [D-539](../decisioni.md) | Nome FreeKmusic, `applicationId` `com.freekmusic.player`, pacchetto Dart e `namespace` invariati. |
| [D-540](../decisioni.md) | Verifica di compatibilità con `ci.yml` lanciato a mano su tutte le piattaforme. |
| [D-637](../decisioni.md), [D-654](../decisioni.md) | Librerie video di media_kit per piattaforma; esclusione dalla lite. |

## Rimandi dal kickoff del 30/11 (Android)
- **Ripresa all'aggancio (I-11), fatta nella fase 176**: `ResumeReceiver` nel manifest per `ACTION_ACL_CONNECTED` (esente dai limiti dei broadcast impliciti), componente abilitato solo con almeno un dispositivo scelto; permessi `BLUETOOTH_CONNECT` (D-201, chiesto dall'impostazione) e `REQUEST_COMPANION_START_FOREGROUND_SERVICES_FROM_BACKGROUND` (più `REQUEST_OBSERVE_COMPANION_DEVICE_PRESENCE`), `uses-feature android.software.companion_device_setup` non obbligatoria; `CompanionDeviceManager` e `CompanionDeviceService` solo da API 31, sotto o su rifiuto resta la notifica «Riprendi». Esito: ricevitore e notifica provati sul Mi A3 (Android 11) con le JBL; Companion **non verificabile** su Android 11 (la voce «Riprendi da solo» non compare), mai provato su un telefono; Redmi non provato. Dettagli in [`riproduzione-e-coda.md`](riproduzione-e-coda.md).
- **Trasloco (I-15)**: `ReceiveService` (servizio `specialUse`) con un testo nuovo tiene vivi entrambi i dispositivi; in più un `WifiManager.WifiLock` (`WIFI_MODE_FULL_HIGH_PERF`, permesso `WAKE_LOCK` già presente) per non far dormire il Wi-Fi a schermo spento; i file ricevuti passano da MediaStore come i download (`publishesToMediaStore`). **Costruito (180)**: il servizio «Trasloco in corso» (notifica id 4101) e il `WifiLock` `FreeKmusic:move` sono presi a inizio trasloco su entrambi i lati e rilasciati in ogni uscita (fine, errore, «Annulla», attesa della scelta Sostituisci/Unisci). **Prova sul telefono (Mi A3 con istanze Linux)**: schermo spento 5,5 min e deep idle forzato → la copia è continuata, processo, notifica e lock vivi; rete spenta a 30 file su 40 → errore in ~12 s, «Riprendi» ha ricontrollato i 30 e copiato solo i 10 mancanti, `sha256` uguali, vecchio invariato. Progetto in [`sync-backup-jam.md`](sync-backup-jam.md). **Costruito (179)**: su Android con `publishesToMediaStore` ogni file copiato passa da `MediaPublisher.publishAs` (scritto prima in una cartella di lavoro, poi pubblicato) e il percorso nel DB è quello restituito; la rimappa dei percorsi gestisce Windows → Android e viceversa (separatori e lettera di unità senza distinzione di maiuscole, UNC), con `fileMap` per i file rinominati.
