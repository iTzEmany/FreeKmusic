# Qualità e rilascio

## Scopo

Questo documento dice come si verifica una modifica e come esce una versione. Copre i test, i golden, i workflow di CI, il versionamento, gli script di prestazioni e le regole per provare sui telefoni. Il lavoro autonomo per fasi ha un profilo suo: `.claude/pilot.md` (skill globale `/pilot`). Qui ci sono solo i punti di contatto.

## Mappa del codice

### Test

| Percorso | Cosa contiene |
|---|---|
| `test/core`, `test/data`, `test/services`, `test/providers` | Test di logica: utilità, DB drift, servizi, provider. |
| `test/jam` | Jam locale, della cassa e a distanza (cifratura inclusa). |
| `test/ui`, `test/theme` | Test di widget e di convenzione (`architecture_test.dart`, `no_stray_colors_test.dart`, `no_stray_dims_test.dart`, `no_separator_literals_test.dart`). |
| `test/architecture` | Guardie sul sorgente: `ratchet_test.dart` (vedi «Ratchet architetturale»), `input_borders_test.dart` (caselle di testo), `row_cover_test.dart` (copertina di riga 48 nelle schermate) e `page_width_test.dart` (nessun 960/1136 scritto a mano: `PageFrame`); le ultime due hanno le eccezioni nel file, con il motivo. |
| `test/l10n` | `arb_test.dart`: le sei lingue hanno le stesse chiavi. |
| `test/goldens` | `*_golden_test.dart`, PNG di riferimento, `tolerant_comparator.dart`. |
| `test/live` | Prove contro la rete vera, attive solo con `CODECORE_LIVE=1`. |
| `test/fixtures`, `test/support` | Dati di prova e finti: `app_harness.dart` (`Harness`), `fake_backend.dart`, `fake_ytm.dart` e altri. |
| `integration_test/` | `app_flow`, `import`, `jam_crypto_bench`, `perf`, `playback`, `playlist` (`_test.dart`), con `support/app_driver.dart`. |

### Script (`scripts/`)

| Script | Uso |
|---|---|
| `guardie.sh` | Test di convenzione veloci (arb, separatori, architettura, colori, misure) più i golden se il ramo tocca `lib/ui`. Gira come hook pre-push. |
| `integration.sh` | Lancia `app_flow`, `playback`, `playlist`, `import`, `perf` (usato dalla CI su emulatore). |
| `perf_device.py` | Costruisce un'app `.perf` e misura i frame sul telefono. Opzioni: `--label`, `--real`, `--only`, `--playback`, `--no-build`, `--apk`, `--no-push`, `--runs`. |
| `perf_library.py` | Rigenera `build/perf_library` (libreria di prova per `perf_device.py`). |
| `telefono.py` | Comandi adb per i telefoni di prova. |
| `shots.sh` | Schermate dal dispositivo. |
| `check_perf_labels.py` | Controlla le etichette delle misure di prestazioni (gira in CI e in `guardie.sh`). |
| `check_docs_links.py` | Controlla i link di `docs/guida`, `docs/architettura`, `docs/fasi`, `docs/00-INDICE.md` e `docs/storico/README.md`. |
| `live_summary.py` | Riassunto dei test live notturni. |
| `stream_times.py`, `gap_probe.py` | Analisi dei tempi di avvio dello stream e dei vuoti fra brani dal log. |
| `arb_add.py` | Aggiunge una chiave a tutti gli ARB. |
| `package-linux.sh`, `package-appimage.sh` | Pacchetti Linux. |
| `deps_report.sh`, `deps_report.py` | Rapporto sulle dipendenze (usato da `deps.yml`). |
| `check_forks.sh` | Confronta ogni fork di `third_party/` con la base su pub.dev (vedi «Fork in `third_party/`»). Usato da `deps.yml`. |
| `pulizia-auto.sh`, `build_len.py` | Pulizia, lunghezza della build. I comandi pesanti passano da `~/.claude/scripts/watch.sh --heavy`. |

### CI (`.github/workflows/`)

| File | Quando | Che cosa fa |
|---|---|---|
| `ci.yml` | Push su `master`, tag `v*`, PR, avvio a mano | Job `check`, `test-windows`, `build-*`, `integration-linux`, `build-apple`. `integration-linux` (non bloccante, D-733): `integration_test/desktop_flow_test.dart` sull'app Linux vera sotto Xvfb (barra laterale, scansione, play, tasto destro, selezione, scorciatoie, ridimensionamento); saltato sulle PR di sola documentazione; resta fuori dai check obbligatori di `master` finché non ha due settimane verdi. |
| `release.yml` | Tag `v*` o avvio a mano | Pacchetti per ogni piattaforma e pubblicazione. |
| `deps.yml` | Settimanale | Rapporto sulle dipendenze (job `report`) e controllo dei fork (job `forks`, apre l'issue «fork da riallineare»). |
| notturno (test live) | Pianificato | `flutter test` sui test di `test/live/` che non chiamano YouTube. |

### Fork in `third_party/` (fase 195)

Ogni fork ha un `MODIFICHE.md` con la riga `Base: \`<pacchetto>\` <versione>`, l'elenco dei file cambiati, aggiunti o tolti (tra apici inversi, una riga per file con il motivo; una voce con `/` finale copre una cartella) e i passi per riallinearlo.
- `bash scripts/check_forks.sh` fa `diff -rq` contro la base in `~/.pub-cache` (la scarica con `dart pub cache add` se manca; ignora `build/`, `.dart_tool/`, `target/`) e fallisce se un file diverso non è in elenco. Stampa anche l'ultima versione upstream (`AHEAD` se è avanti).
- `deps.yml`, job `forks`, lo lancia ogni settimana: se upstream è avanti apre o aggiorna l'issue «fork da riallineare», quando torna allineato la chiude.
- Modificare un fork: cambiare il file, aggiungerlo a `MODIFICHE.md`, rilanciare lo script (verde in locale prima della PR).
- Ricette `packaging/flatpak`: non elencano pacchetti Dart (usano il bundle di `flutter build linux`); la riga `<release>` del metainfo la riscrive `release.yml` dalla versione di `pubspec.yaml`. Restano da tenere a mano mpv/libplacebo/libass/yt-dlp (fissati per hash).

### Versione

| Dove | Cosa |
|---|---|
| `pubspec.yaml` | `version: <nome>+<build>` (da alzare a ogni rilascio, nella PR che lo prepara). |
| `lib/core/app_info.dart` | `kAppVersion` (da tenere uguale alla `version` di `pubspec.yaml`: `scripts/check_version.py`, chiamato da `ci.yml` e `guardie.sh`, e `app_version_test` falliscono se divergono), `kReleaseRepo = 'iTzEmany/FreeKmusic'`. |
| `android/app/build.gradle.kts`, flatpak, installer Windows | Leggono `pubspec.yaml` (`flutter.versionName`/`versionCode`, `sed` in `release.yml`): niente da tenere a mano. |
| `.fvmrc` | Versione di Flutter (`{"flutter": "x.y.z"}`), l'unica: ogni job usa `flutter-version-file: .fvmrc` (flutter-action la legge con `jq`, senza `yq`). Cambiarla = una riga; `check_version.py` rifiuta una versione scritta a mano in un workflow. |

## Come funziona

### Strategia di test

- Un test per comportamento. Niente test di codice senza logica.
- In locale si lanciano solo i test toccati dalla modifica. La suite completa la esegue la CI.
- Prima di ogni PR: `flutter analyze` pulito e i test mirati verdi. Se la modifica tocca `lib/ui`, anche `scripts/guardie.sh`.
- I test usano `Harness` (`test/support/app_harness.dart`) con i finti di `test/support`: niente rete e niente audio vero.
- Database su file nei test: si apre con `fileDb` (`test/support/file_db.dart`, `PRAGMA synchronous = OFF`); con l'fsync a ogni commit la sola creazione dello schema può durare decine di secondi su un disco occupato (`docs/flaky.md`).
- Tempo nei test: mai `Future.delayed` reale per far passare tempo. Un servizio a timer prende l'orologio per parametro (`now:`, `confirmTimeout`, ...) e il test gira in `fakeAsync` con `async.getClock(inizio).now` (esempi: `resume_on_connect_test`, `move_routes_test`); l'attesa di una condizione usa `waitUntil`/`pumpUntil`; un'attesa fissa lunga ≥ 40 ms è ammessa solo con l'etichetta `// negative wait` o `// fixed wait: perché` (ratchet `test-fixed-wait`).
- Test instabile: si corregge alla radice e si annota in `docs/flaky.md`. Se non si può subito, `@Tags(['flaky'])` sul file/test con il motivo nel commento (il tag è dichiarato in `dart_test.yaml`; `retry: 2` ripete solo quelli). Mai tollerato senza tag e motivo.
- Copertura: `bash scripts/coverage.sh [file…]` scrive `build/coverage/lcov.info`, ne stampa il percorso e il rapporto per cartella (righe coperte/trovate sotto `lib/`). `scripts/real_io_tests.sh` elenca i test che toccano disco, orologio o rete veri (peggiori in cima).
- I test di prestazioni (`test/data/performance_*`, `performance_backup_test.dart`) hanno un budget. `CODECORE_PERF_MARGIN` lo allarga; la CI lo imposta a 4.

### Golden

- I golden girano solo su Linux (`if (!Platform.isLinux) return;`): i caratteri e il rendering cambiano da un sistema all'altro.
- Il comparatore (`tolerant_comparator.dart`) accetta fino allo 0,5% di pixel diversi.
- Taglie (`ShotSize` in `test_shots/support/shot_harness.dart`): `phone` 360×800 e `desktop` 1280×800 sono quelle di `ShotSize.values`, su cui girano i golden storici; `desktop1000/1440/1920` (altezza 900) servono solo a `desktop_widths_golden_test.dart` (rete del refactor desktop, fase 150: 9 schermate × 3 larghezze più 6 `phone360_*`).
- Si rigenerano con `--update-goldens` solo per un cambio visivo voluto (D-20) e solo per il file che fallisce. Poi si annullano con `git checkout` i PNG cambiati senza motivo.
- Gli errori finiscono in `test/goldens/failures`: la CI li carica come artefatto (uno per shard, `golden-failures-N`). In locale va ripulita con `pulizia.sh`.
- Su Linux senza schermo: `HOME=<scratch>/home env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a -s "-screen 0 1280x800x24" <comando>`.

### Test live

I test in `test/live/*` parlano con servizi veri e partono solo con `CODECORE_LIVE=1`. Il workflow notturno esegue solo quelli che non chiamano YouTube (elenco in `nightly.yml`: Deezer, iTunes e LRCLIB, Radio Browser, broker della Jam, rilasci di yt-dlp) e scrive il riassunto con `scripts/live_summary.py`. Quelli di YouTube girano solo sul PC di casa, a mano, perché YouTube blocca gli IP dei runner (D-1075): `CODECORE_LIVE=1 YTDLP=$(command -v yt-dlp) flutter test --concurrency=1 $(ls test/live/*_test.dart | grep -v -e curiosity_survey -e gapless)`; vanno lanciati prima di un rilascio e quando la ricerca o i download online si comportano male. Lo step dei test ha `continue-on-error` solo per produrre sempre riassunto e log; un passo finale fa fallire l'esecuzione se i test live sono rossi (F-511, D-876). Un rosso notturno non blocca nessuna PR.

### `ci.yml`

- `scope` decide cosa gira: `docs` (solo documenti, `.claude`, `.githooks`: `scripts/*` NON è documentazione, F-520) e `suite` (falso per solo-documenti e per i push su `master`, F-501). `static`, `test` e `test-windows` partono insieme dopo `scope` (pochi secondi).
- `check` ("Analyze and test") è il check obbligatorio di `master` (nome invariato): non esegue niente, somma `scope`, `static` e `test`. Gira con `if: always()` ed è rosso se una parte fallisce, è annullata o è saltata senza motivo (`test` può esserlo solo con `suite` falso).
- `static` ("Analyze and guards"), una volta sola: `build_runner` e `gen-l10n` senza differenze, `check_docs_links.py`, `check_version.py`, `check_perf_labels.py`, i test node, `flutter analyze` e le prove JVM Android. Se la PR cambia solo documenti salta la toolchain; sul push a `master` fa solo i controlli leggeri, perché suite e prove JVM sono già girate nella PR.
- `test` ("Test (Linux, shard N)"): la suite `flutter test` divisa su 3 runner. `scripts/test_shard.sh` prende i `test/**/*_test.dart` in ordine e li assegna a rotazione (così `test/ui` si spalma sui tre); `--check 3` in `static` prova che ogni file sta in uno e un solo shard. Non si usa `--total-shards` di Flutter: taglia dentro ogni file, quindi ogni runner li compilerebbe tutti. Tutti ripristinano le stesse cache, salva solo il primo. Ogni shard carica i suoi `golden-failures-N` se i golden falliscono.
- `test-windows` ("Test (Windows, shard N)", 3 runner con lo stesso `scripts/test_shard.sh`, non obbligatorio) gira in parallelo agli shard Linux (F-500: in serie la PR durava ~60 min). Git Bash passa da `flutter.bat`, cioè da `cmd.exe` (riga di comando di 8191 caratteri al massimo): `xargs -s 7000` lancia i file di uno shard in più lotti e fallisce se uno fallisce; `.gitattributes` tiene gli `.sh` con fine riga LF. Gira su PR, tag e avvio a mano, non sul push a `master`; la compilazione Windows su `master` la fa `nightly.yml` (e apre l'issue se è rossa). `integration-linux` aspetta `check` e gira sulle stesse condizioni.
- Durata: obiettivo PR verde ≤ 45 min (ogni shard ≤ 15). Misura dopo la fase in `docs/storico/refactor/audit-completo/misure.md`.
- `build-android`, `build-linux`, `build-windows` girano solo su tag o avvio a mano.
- `integration-android.yml` (workflow a parte, non obbligatorio): ogni lunedì, sulle PR che toccano `integration_test/**`, `lib/main.dart` o il workflow, e a mano; emulatore API 34 e `scripts/integration.sh`.
- `build-apple` ("macOS / iOS (trial)") gira solo a mano, con `continue-on-error`: `flutter build macos --debug` e `flutter build ios --debug --no-codesign`. Serve a tenere compilabili i due runner, non produce una release.

### Permessi e azioni di terzi (fase 217, D-876)

- Ogni workflow dichiara `permissions: contents: read` a livello di workflow; `write` solo dove serve: `publish` di `release.yml` (`contents: write`), `issues: write` nei job di `nightly.yml` e `deps.yml` che aprono issue, `pages.yml` per Pages.
- Le azioni di terzi (`subosito/flutter-action`, `reactivecircus/android-emulator-runner`, `softprops/action-gh-release`) sono fissate a uno SHA completo con il commento della versione (`# v2.23.0`); le `actions/*` restano per tag maggiore. `.github/dependabot.yml` (github-actions, settimanale) propone gli aggiornamenti con il nuovo SHA. Lo SHA di un tag annotato è quello del commit (`gh api repos/<o>/<r>/git/ref/tags/<tag>`, poi `git/tags/<sha>` se `type` è `tag`).

### `release.yml`

`release.yml` mette in cache Gradle (Android) e Cargo (`metadata_god`, `smtc_windows`) con `actions/cache` (F-514), chiavi `release-<job>-…` su `Cargo.lock` e file Gradle.

| Job | Risultato |
|---|---|
| `linux` | zip, `.deb`, AppImage (artefatto `linux`). |
| `flatpak` | bundle Flatpak (artefatto `flatpak`). |
| `android` | Quattro APK: full e lite per ABI. Chiave dai segreti, senza segreti chiave di debug. Artefatto `android`. |
| `windows` | Installer Inno Setup `FreeKmusic-Setup-*.exe`, con yt-dlp e ffmpeg LGPL (artefatto `windows`). |
| `macos` | `.app` non firmato in `FreeKmusic-<versione>-macos.zip` (D-543). Senza yt-dlp né ffmpeg. |
| `publish` | Solo su tag `v*`. Scarica gli artefatti e li pubblica con `softprops/action-gh-release` e note generate. Dipende da tutti i job sopra. |

### Aggiornamento dall'app e Release
- L'aggiornamento dall'app funziona solo con APK firmati con la chiave della Release (D-569): una build di debug o locale dà «Firma diversa» e non si installa.
- Funziona solo con asset che hanno il `digest` (SHA-256) nella Release di GitHub; senza, l'app apre il browser.
- **Firma degli aggiornamenti desktop (fase 216, D-869/D-900)**: Windows (`FreeKmusic-Setup-*.exe`) e AppImage si installano da soli solo con un asset gemello `<nome>.sig` (64 byte, Ed25519 puro). Il job `publish` di `release.yml` lo produce con `openssl pkeyutl -sign -rawin` dal segreto `UPDATE_SIGNING_KEY` (PEM PKCS#8, scritto in un file temporaneo con `umask 077` e cancellato); senza il segreto salta la firma con un `::warning::` e l'app rifiuta l'installazione automatica («Firma non valida»). La chiave pubblica grezza è `kUpdatePublicKey` in `lib/core/app_info.dart`; la verifica è `verifyUpdateSignature` (`update_signature.dart`, libsodium `crypto_sign_verify_detached`, in un isolate). Ordine in `UpdateInstaller.download`: scarica in `<nome>.part` (tetto 600 MB) → SHA-256 → firma → rinomina; il `.part` non si esegue mai. La cartella degli aggiornamenti su Linux è nella cache dell'utente (non `/tmp`), con modo 700. AppImage (`DesktopUpdate`): nuovo file accanto al vecchio, prova `--appimage-version`, poi scambio con copia `.old` che torna al suo posto se l'avvio fallisce. I `.sig` non sono mai l'asset dell'aggiornamento (`pickUpdateAsset`).
- I nomi degli asset in `release.yml` sono un contratto con `pickUpdateAsset` (`lib/services/update/update_target.dart`): `freekmusic-{full,lite}-<abi>-release.apk`, `FreeKmusic-Setup-*.exe`, `freekmusic-*-x86_64.AppImage`, `freekmusic_*_amd64.deb`, `freekmusic-<versione>.flatpak` (il vecchio `freekmusic.flatpak` resta accettato), `freekmusic-linux-x64.zip`, `FreeKmusic-*-macos.zip`. Cambiarli rompe l'aggiornamento: aggiorna anche `test/services/update/update_target_test.dart`.

### Linux: la glibc del runner è il minimo (fase 134)
- L'AppImage include le librerie di libmpv prese dal sistema che la costruisce: la glibc del runner diventa la più vecchia su cui parte. Per questo i job Linux di `release.yml` e `ci.yml` sono fissati su `ubuntu-24.04` (glibc 2.39), non `ubuntu-latest`: la 1.6.3, costruita su glibc 2.43, non partiva su Ubuntu 24.04. Non scendere sotto 24.04: lì `libmpv.so.2` non c'è.
- `scripts/package-appimage.sh` non include le librerie che ogni desktop ha (glibc, X11, GL, GTK, glib, pango, cairo…): la lista confronta il nome seguito da `.` o `-` (`libglib-2.0.so.0`). Zip e .deb non includono librerie di sistema.
- Controllo rapido prima di pubblicare: `for f in <AppDir>/usr/lib/*; do objdump -T "$f" | grep -o 'GLIBC_2\.[0-9]*'; done | sort -t. -k2 -n -u | tail -1` deve dare al massimo `GLIBC_2.39`.

### Versionamento e tag

1. Alza `version` in `pubspec.yaml` e `kAppVersion` in `lib/core/app_info.dart` (devono coincidere). Nessuna ricetta F-Droid da aggiornare: è stata tolta (D-858); gli aggiornamenti passano dalle Release GitHub.
2. Entra con una PR.
3. Il file `release-notes/<versione>.md` (formato in `release-notes/README.md`, D-711) si scrive nella stessa PR del bump: `master` è protetto e l'app lo legge dagli asset (D-741), quindi non si può aggiungere dopo. Lo esige `test/core/app_version_test.dart` (dalla 1.7.0 esclusa).
   Senza il file il job `notes` fa fallire la release prima delle build; `publish` lo mette in cima alla Release. L'app mostra solo quel blocco.
4. Un tag `v*` su `master` fa partire `release.yml`.

Se un job della release fallisce, il tag esiste ma la release no. È successo con v1.4.0 (D-538): si corregge e si pubblica una versione nuova (v1.4.1), non si riscrive il tag.

### Prestazioni sul telefono

`perf_device.py` costruisce una variante `.perf` (`applicationId` con suffisso `.perf`, `CODECORE_PERF=1`), la installa e misura i frame. Serve `JAVA_HOME` (`~/.jdks/jbr-17.0.14`). Le prove su 60–140 frame sono rumorose e "Pallino schede" è bimodale: per un confronto si usano due APK (A/B) e più `--runs`.

### Perf: avvio a fasi (fase 214)
L'avvio ha tre fasi (`lib/core/startup.dart`): critica, primo frame, differita. Prima di `runApp` restano solo restore pendente → impostazioni/prefs → DB → handler audio → segno `markReady` del widget (serve anche all'avvio headless di audio_service da tasto multimediale, widget o riquadro, che non disegna frame). I passi indipendenti vanno in parallelo con `(a, b).wait`: handler ‖ impostazioni, nomi del dispositivo ‖ cache dello streaming ‖ finestra+tray (desktop). Dopo `runApp`, senza aspettare un frame, girano i passi differiti (`countStartForBeforeRestore`), con errori solo registrati. L'ordine è provato da `test/core/startup_test.dart`, che legge anche `lib/main.dart`. Su Android lo splash nativo usa il token `bg` (chiaro `#FAF8FD`, notte `#07050C`; Android 12+ con `windowSplashScreenBackground`) e segue il tema scuro di sistema.

### Perf: regole dell'interfaccia (fase 224)

- Il tetto della cache immagini sta in un solo posto: `lib/services/memory/image_cache_cap.dart`.
- Le immagini di dimensione fissa si decodificano a quella dimensione (`cacheWidth`/`cacheHeight`), mai a piena risoluzione.
- Nessun `setState` dell'intero widget su un timer periodico: si usa un `ValueNotifier` (o `select`) e si ricostruisce solo la parte che cambia.
- Le animazioni a riposo sono limitate o ferme (es. `MarqueeText` fa cicli finiti, non gira per sempre).
- I provider `family` basati su uno stream (drift `watch`) sono `autoDispose`; restano vivi solo se una lettura `.future` fuori dai widget lo richiede (commento nel codice). Con `Ref.cacheFor(kFamilyCache)` (`lib/providers/cache_for.dart`) restano vivi 30 s dopo l'ultimo ascoltatore, così il ritorno a una schermata non mostra il caricamento. Trappola: il timer parte solo in `onCancel`, cioè dopo che un ascoltatore è stato aggiunto e poi tolto; un provider letto solo con `ref.read(...future)` non lo avvia mai e resta vivo per sempre.
- Le impostazioni si leggono con `ref.watch(settingsProvider.select(...))`; il `watch(settingsProvider)` intero è ammesso solo nella lista di `test/ui/settings_select_test.dart` (radice dell'app, schermate delle impostazioni, onboarding).

### Regole sui dispositivi

- Telefono di test (Redmi, volume 0, solo l'app): regole in `.claude/pilot.md`. Il Motorola ha dati veri: non si usa per le prove.
- Dopo una prova si ripristina la rotazione dello schermo dell'utente.
- `uiautomator` vuole una UI ferma.
- Sul telefono di test si installa con `install -r -d`. Con lo schermo spento si blocca col PIN.
- Test d'integrazione su Linux: un file alla volta, e il driver chiama `JustAudioMediaKit.ensureInitialized()`.

### Lavoro autonomo

`/pilot` esegue il piano a fasi: una PR per fase, un commit per task, check "Analyze and test", poi `gh pr merge --auto --squash`. Il profilo (verifiche, aree a rischio per la review, regole dei telefoni) sta in `.claude/pilot.md`. Con `git config core.hooksPath .githooks` si attiva l'hook `pre-push` che lancia `guardie.sh`.

### Worker delle segnalazioni

Il Worker Cloudflare che trasforma una segnalazione anonima in una issue GitHub (etichetta `da-triage`) vive in `tools/report-worker/` ([D-701](../decisioni.md)). Accetta solo il media type `application/json` (parametri e maiuscole ammessi, 415), corpo massimo 32 KB con `content-length` decimale obbligatorio (413), `cf-connecting-ip` obbligatorio (400); valida titolo (normalizzato), corpo e versione, togliendo da titolo e corpo i caratteri di controllo e di formato (RTL override, zero-width; nel corpo restano a capo e tab). Limita a 5 invii l'ora per IP (IPv6 sul /64, `::ffff:a.b.c.d` come IPv4) e a 100 al giorno in totale (429): il tetto giornaliero conta solo le richieste che passano il limite per IP, così un solo IP non lo brucia per tutti; non inoltra l'IP a GitHub. Le `@` nel titolo e nel corpo diventano `@` + U+200B, così GitHub non notifica nessuno. La chiamata a GitHub scade in 8 s; errori e risposte senza `html_url` sono 502 generici, repo o token mancanti 500. L'etichetta `da-triage` esiste già (creata il 23/11). `shortcut:` i limiti stanno in memoria per isolate (deboli fra istanze e riavvii): un vero 5/ora richiede un Durable Object, da usare se si vede abuso. Si prova con `cd tools/report-worker && node --test` (GitHub finto, niente rete). La CI li esegue nel job «Analyze and test» (passo «Report Worker tests», node è già su ubuntu-latest) e `test/core/report_worker_contract_test.dart` verifica che i limiti di `index.js` (titolo, corpo, richiesta, regex della versione) e il repo di `wrangler.toml` coincidano con le costanti Dart (`issue_report.dart`, `kReleaseRepo`). Si pubblica con `cd tools/report-worker && npx wrangler deploy`, e lo fa l'utente. Il token GitHub è solo il segreto `GITHUB_TOKEN` del Worker (`wrangler secret put`): mai nel repo né nell'APK.

### Pagina di condivisione (fase 145)

`docs/site/` (`index.html` con CSS e JS inline, `fragment.js` che decodifica il frammento: base64url, gzip, limite 64 KB, controlli FK1) è pubblicata su GitHub Pages da `.github/workflows/pages.yml` a ogni push su `master` che tocca `docs/site/**` (o a mano). Nessuna richiesta di rete con i dati del frammento. La prova è `node --test test/site/fragment.test.mjs` (il test sta fuori da `docs/site`, che è pubblicata) (passo «Share page tests» di «Analyze and test»); in `ci.yml` `docs/site/*` non conta come sola documentazione.

### Metriche di arrivo della grande revisione (fase 147)

Le metriche di `rete.md` (storico, fasi 135-146) sono tutte rispettate: 258 test mirati verdi, più i `grep` sul codice (nessun `color: cc.bg` in Tutti i brani, una sola barra di download, un solo punto d'invio della segnalazione, le 8 pagine con una sola testata); l'unica deviazione è nota (139.4: altri 4 file osservano `downloadsProvider` solo per trovare l'`item` della riga). Accessibilità delle schermate nuove verificata con `uiautomator` sul Mi A3 e con i due test dedicati; esiti per fase in `fasi/fase-147-verifica-finale.md`. In CI «Analyze and test» lancia anche i test `node` del Worker (`tools/report-worker/test/`) e della pagina di condivisione (`test/site/`). Restano all'utente le prove su telefono dopo il tag v1.7.0 (stessa fase, «Tocca a te»).

## Rete di sicurezza del refactor (fase 181)

Prima dei refactor della fase 182 in poi, la fase 181 ha fissato il comportamento attuale con test di caratterizzazione. Fissa anche ciò che oggi è sbagliato, così un refactor che lo cambia per errore fallisce.

### Fixture

| Percorso | Cosa contiene |
|---|---|
| `test/fixtures/wire/1.9.0/{jam,lan,continue,sync,move,tls}` | Messaggi di rete di v1.9.0. |
| `test/fixtures/db/schema_v{19,20,24,25,28}.json`, `schema_v28.sql`, `db_fixture.dart` | Schemi e righe dei DB; `db_fixture.dart` li carica. |
| `test/fixtures/prefs/1.9.0*.json` | Preferenze di v1.9.0 (generiche e Android). |
| `test/fixtures/backup/v28_backup.zip` | Backup v28, accanto a `v14_backup.zip`. |

Le fixture si rigenerano solo dal tag, in un worktree staccato temporaneo, mai a mano:

```
git worktree add --detach .claude/worktrees/<n> v1.9.0
cp tool/fixture_generators/gen_181_*.dart .claude/worktrees/<n>/tool/
cd .claude/worktrees/<n> && GEN_OUT=<dir> flutter test tool/gen_181_<area>.dart
```

I generatori stanno in `tool/fixture_generators/` (esclusi da `flutter analyze`: compilano contro il codice del tag, non contro quello attuale). Il generatore dei DB gira su un worktree per ogni versione dello schema (v19 `09ae16e0`, v20 `9005c973`, v24 `23c7b8da`, v25 `cfd72125`, v28 = `v1.9.0`).

Si usa `flutter test` e non `dart`: il codice importa `dart:ui` e `sodium` richiede i binding Flutter. Unica eccezione scritta a mano: `test/fixtures/wire/1.9.0/continue/state_lan_servable.json` (formato D-849), perché 1.9.0 non aveva `lan.servable`. Le sequenze golden in `test/goldens/sequences/*.txt` si rigenerano con `UPDATE_GOLDENS=1 flutter test <file>`.

### Difetti noti: CHAR-DEFECT

Un test che fissa un comportamento sbagliato porta il marcatore:

```
// CHAR-DEFECT F-xxx: flips on purpose in phase NNN
```

Il test è verde oggi e non ha `skip:`. La fase che corregge il difetto inverte l'asserzione nello stesso commit. `grep -rn CHAR-DEFECT test` elenca i casi.

### Ratchet architetturale

`test/architecture/ratchet_test.dart` confronta i risultati con `test/architecture/ratchet_exceptions.txt` (una riga per eccezione: `<regola> <percorso> <valore>`). Regole: `layer` (import verso uno strato superiore, core < data < services < providers < ui), `cycles-files`, `cycles-folders` (cicli fra cartelle di `lib/services`), `size` (file oltre 600 righe), `build` (metodo `build` oltre 150 righe), `mute-catch` (`catch (_) {}`), `unawaited` (senza `catchError`), `prefs` (`SharedPreferences.getInstance()` fuori da `lib/data/settings/`), più due regole su `test/`: `test-fixed-wait` (`Future.delayed` letterale da 40 ms in su, escluso `test/live/` e le righe marcate `// negative wait` o `// fixed wait: motivo`: usare `waitUntil`/`pumpUntil` di `test/support/wait_until.dart`) e `test-raw-delete` (`delete(Sync)(recursive: true)` fuori da `test/support/`: usare `tempDir()`/`tempDirAll()` o `deleteDirRetrying`).

`tool/import_cycles.dart` trova i cicli: `dart tool/import_cycles.dart`, con `--all` elenca tutti i risultati. Si usa `dart` e non `dart run`, che lancia gli hook di build ed è lento. `scripts/ratchet.sh` esegue entrambi e lo chiama `scripts/guardie.sh`.

La lista può solo restringersi. Un valore cresciuto o un'eccezione nuova fanno fallire il test. Un'eccezione corretta va rimossa (o abbassata) nello stesso commit che sistema il codice: se resta elencata, il test fallisce.

### Misure di partenza

Le misure di base e i comandi per rifarle sono in [`misure.md`](../storico/refactor/audit-completo/misure.md).

## Windows: politica e controllo notturno (D-977)

- Una PR con **solo** i «Test (Windows, shard N)» rossi si unisce comunque; diventa un passo di correzione da chiudere prima di ogni tag.
- `nightly.yml` compila Windows ogni notte su `master` (`flutter build windows`, niente installer). Se fallisce apre un'issue «Nightly: build Windows rossa» (o la commenta, se è già aperta) con il link all'esecuzione. «Test (Windows)» non gira più sul push a `master` (fase 217): la suite Windows è quella della PR e quella del notturno su `master`, con issue «Nightly: test Windows rossi su master» se rossa. Nulla si chiude da solo.

## Invarianti da non rompere

- Su `master` si entra solo con PR in auto-merge (squash). Il check obbligatorio è "Analyze and test".
- `kAppVersion` e `version` di `pubspec.yaml` coincidono.
- I golden si aggiornano solo per un cambio visivo voluto, e solo quelli che falliscono.
- I test non usano rete, orologio o audio veri, tranne `test/live` (con `CODECORE_LIVE=1`).
- Nessun `catch (_) {}` muto: si logga con `AppLog`.
- Ogni errore passa da `AppLog` (finisce in `codecore.log`, quindi in «Esporta log» e «Segnala un problema»). `installGlobalErrorHandler` (`lib/core/global_error_handler.dart`, chiamato in `main` prima di `runApp`) registra con stack ogni errore non catturato (`FlutterError.onError`, `PlatformDispatcher.onError`), con limite di frequenza: lo stesso errore al massimo 5 volte ogni 30 s, poi una riga di riepilogo. `unawaited` e `.then` si usano solo con un gestore che logga (F-1100).
- La suite completa non si lancia in locale: lo fa la CI.
- Telefono di test: regole in `.claude/pilot.md`.

## Come si estende

- **Nuovo test di convenzione**: aggiungilo in `test/ui` o `test/l10n` e mettilo nella lista `tests` di `scripts/guardie.sh`.
- **Nuovo golden**: un `*_golden_test.dart` in `test/goldens`, con il comparatore tollerante. Genera solo il PNG nuovo.
- **Nuovo test d'integrazione**: un file in `integration_test/` e il nome in `scripts/integration.sh`.
- **Nuovo pacchetto di release**: un job in `release.yml` con un artefatto, poi aggiungilo a `needs` di `publish`.
- **Nuova misura di prestazioni**: un'etichetta controllata da `check_perf_labels.py`.

## Trappole

- **Conflitti degli ARB fra rami paralleli**: quando due rami aggiungono chiavi in coda agli ARB, il merge dà conflitti intrecciati (anche dentro i placeholder). Si risolve ricostruendo ogni ARB come i blocchi di una parte più i blocchi delle chiavi presenti solo nell'altra, copiati com'erano, poi `flutter gen-l10n` per i generati (mai a mano); `app_fr.arb` ha chiavi doppie preesistenti (JSON tiene l'ultima). Una catena di comandi con `;` dopo un passo fallito può committare i marcatori: usare `&&` e controllare `grep -rlE '^(<<<<<<<|>>>>>>>)'` prima di `git add` (fasi 153-160).
- **HOME finto sporco**: un file musicale rimasto nel HOME finto di una prova entra nella scansione predefinita di `~/Music` e fa fallire `desktop_flow_test`, che conta le righe esatte. Ogni prova con un HOME finto nuovo (158).
- **Pacchetti su `nativeapi`**: window_manager 0.7 e tray_manager 0.9 (nativeapi 0.6, da 197) compilano `cnativeapi` con un hook di build anche dentro `flutter test`: il job `check` e la notturna installano `libgtk-3-dev libx11-dev libxi-dev pkg-config clang`; la libreria finisce anche negli APK (~2,4 MB per arm64) (159).
- **APK a 4 ABI in locale**: `flutter build apk --debug` con tutte le ABI può andare in OOM in `packageDebug` (Gradle `-Xmx8G` su 14 GB) e lasciare un `.hprof` da 2 GB in `android/`: in locale `--target-platform android-arm64` (161).
- **`flutter pub add`** risolve le versioni compatibili con l'SDK in uso, che possono essere più vecchie di quelle lette sul sito (159: window_manager 0.6.0 invece di 0.7.1, desktop_drop 0.8.0 invece di 0.9.2).
- `perf_device.py --only`: «Album» e «Apri album» vogliono anche «Tutti i brani» nell'elenco (è lo scenario che apre la scheda), altrimenti esce con `nothing on screen matches '^Album$'`.
- `perf_test.dart` al secondo giro: `Bad state: No element` su «Tutti i brani» se la libreria da 3000 brani è ancora in caricamento; serve un `waitFor` prima del tap.
- `latestIs(x)` in `watch_with_countries_test.dart` ritorna subito se l'ultimo valore è già `x`: dopo una scrittura che deve dare lo stesso risultato, aspetta davvero la riesecuzione (contatore dello `_Spy` o attesa oltre i 300 ms).
- Test instabili noti: `download_tagger_test`, `shuffle_plus_test`, `online_playback_test`, `smart_playlists_test`, `daylist_provider_test`, `seek_characterization`, `now_playing_loading`, `performance_backup`. Prima di dare la colpa al cambiamento, rilancia.
- Su Windows sono instabili `stream_preparer_test` e i test di seek. `jam_gate_test` è rosso su Windows.
- Lo script di attesa delle PR (`~/.claude/scripts/pr-wait.sh`) legge le esecuzioni duplicate annullate come rosse: controlla "Analyze and test" con `gh pr checks`. Accetta i minuti come `15m` o `15`; `~/.claude/scripts/watch.sh` vuole l'unità (`5m`).
- `gradlew --stop` ferma anche le build degli altri.
- Mai `dart format` su una cartella intera: riformatta file non toccati. Formatta i file che hai cambiato.
- Un `FutureProvider` che fallisce può non riprovare come ti aspetti: vedi `../storico/gotchas.md`.
- `perf_device.py` e `perf_background.py` non danno il permesso audio (lo revocano): i brani di prova stanno nella cartella dell'app, e col permesso l'app aggiunge anche la cartella Music del telefono, che non va letta.
- La classe dell'activity sta nel namespace `com.codecore.player`, mentre l'applicationId è `com.freekmusic.player*`: `perf_device.py` avvia `{PKG}/com.codecore.player.MainActivity`.
- Scrivere uno scenario di `perf_device.py`: dipende dalla semantica del mini player (`mini()`, `setup_mini()`: se cambia il mini player vanno aggiornati); le liste non tornano in cima fra uno scenario e l'altro (`dev.top()` prima di un tap su una riga in alto); la lente di ricerca della Libreria resta aperta con la query, quindi ogni scenario parte da `to_library_top`.
- Chiusura dei lavori in background: ferma le shell e i monitor che non servono più; per aspettare usa comandi che escono da soli.
- Scritture in background: le scritture differite degli store (e i `flush` alla dispose dei provider) passano da `PendingWrites.track` (`lib/core/pending_writes.dart`); chi chiude (test, uscita) può attenderle con `await PendingWrites.drain()`. Su Windows una scrittura ancora aperta blocca la cancellazione della cartella temporanea.

## Decisioni chiave

| Decisione | In breve |
|---|---|
| [D-20](../decisioni.md) | Golden rigenerati solo per un cambio visivo voluto. |
| [D-502](../decisioni.md) | Redmi di prova: solo l'app. |
| [D-535](../decisioni.md) | Volume del telefono a zero durante le prove. |
| [D-538](../decisioni.md) | v1.4.0 senza release: si pubblica v1.4.1. |
| [D-543](../decisioni.md) | Mac nella release: `.app` non firmato in zip. |

Vedi anche `.claude/pilot.md` (il vecchio elenco: `../storico/gotchas.md`).
