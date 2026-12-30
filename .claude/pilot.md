# Profilo pilot — FreeKmusic (Flutter)

> Letto da `/pilot` all'avvio. Una riga per fatto; i dettagli stanno nei documenti citati.

## Documenti da leggere all'avvio
- `CLAUDE.md` (rimanda al resto), `docs/decisioni.md` (indice per area in cima), `docs/prossimi-lavori.md`; del file della fase corrente solo quella. A fase chiusa: `git mv` in `docs/storico/fasi/` e riga in `docs/storico/README.md`.

## Modalità
- **PR**: ramo `<tipo>/<descrizione>` da `origin/master`, una PR per fase, un commit per task (`feat(45): …`), `gh pr merge --auto --squash`. Check obbligatorio «Analyze and test» (build_runner e gen-l10n senza diff, check_docs_links, analyze, suite completa).

## Verifica
| Livello | Comando | Stima |
|---|---|---|
| guardie (ogni commit; direttamente, mai dentro `watch.sh`: usa già il turno pesante) | `bash scripts/guardie.sh` (anche `.githooks/pre-push`; clone nuovo: `git config core.hooksPath .githooks`) | 10s |
| (nota) i test Flutter vogliono `/usr/lib64/ccache` fuori dal PATH; test Rust del fork: `CARGO_PROFILE_DEV_OPT_LEVEL=2 cargo test` | — | — |
| mirata (toccando `lib/ui` aggiungi `test/ui/architecture_test.dart` e `test/ui/no_separator_literals_test.dart`) | `flutter test <file…>` | 2m |
| coverage (per `risk-map.sh`) | `bash scripts/coverage.sh <file…>` → `build/coverage/lcov.info` | 3m |
| statica | `flutter analyze` | 2m |
| generato | `dart run build_runner build --delete-conflicting-outputs` (drift) · `flutter gen-l10n` (ARB) | 4m · 1m |
| suite completa (solo la CI) | `flutter test` | 32m |
| build | `JAVA_HOME=/usr/lib/jvm/temurin-17-jdk PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug` · `flutter build linux` | 8m · 10m |
| perf sul Redmi | `JAVA_HOME=/usr/lib/jvm/temurin-17-jdk PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 8bbad1cd --label <l> --playback` (dopo i test mirati, mai con implementer al lavoro) | 40m |
| attesa CI (`pr-wait.sh`; suite in 3 parti parallele: controllo obbligatorio ~15m, Windows ~20m) | — | 20m |

## Parallelismo
- Comandi pesanti con `watch.sh --heavy`; larghezze degli screenshot: 360, 1440; passi in parallelo (un worktree ciascuno) solo con disco libero ≥ 20 %.

## Pulizia (solo con `cleanup.sh via`)
| Quando | Cosa |
|---|---|
| dopo ogni passo fuso | `scripts/pulizia-auto.sh`, poi `build/coverage`, `build/app/outputs/apk`, `build/perf/*` già in misure.md, log in scratchpad |
| a fine fase | `build/linux` se la fase dopo non lo usa |
| disco ≥ 90 % | `build/app/intermediates`, `build/test_cache`, `build/bench`, `build/perf_library`, `.dart_tool/flutter_build` |
| mai | `build/metadata_god` (Rust, lungo da rifare), `~/.pub-cache`, file musicali del telefono |

## Regole del progetto
- **Linux: app desktop sempre in uno schermo virtuale**, mai sullo schermo dell'utente: `HOME=<scratch>/home env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a -s "-screen 0 1280x800x24" <comando>`; `xdotool` e screenshot solo dentro quell'`xvfb-run`; mai `wpctl`/volume del PC. App a istanza unica (D-Bus): ogni avvio di prova (`flutter run`, `flutter test -d linux`) con `FREEKMUSIC_NON_UNIQUE=1`. Con HOME finto servono `CARGO_HOME`, `RUSTUP_HOME`, `PUB_CACHE` reali.
- **Linux: app desktop senza audio.** Lo schermo virtuale non isola il suono (il 2026-12-20 l'app di prova ha suonato nelle cuffie dell'utente): ogni avvio con `XDG_RUNTIME_DIR` vuoto nella cartella di prova (niente socket di PipeWire, Pulse e D-Bus) e in più `PULSE_SINK`/`PIPEWIRE_NODE` sugli altoparlanti del portatile, già muti; mai creare uscite audio né toccare volume, muto o uscita predefinita dell'utente; controllare con `wpctl status` che nessun flusso dell'app compaia. `XDG_RUNTIME_DIR` vuoto non isola D-Bus (visto il 2026-12-28: l'app si è registrata come lettore nella sessione dell'utente): aggiungere sempre `DBUS_SESSION_BUS_ADDRESS=unix:path=<scratch>/nessun-bus`.
- Aree a rischio (`/code-review high`; Opus per protocollo e crittografia): audio handler (`codecore_audio_handler.dart`), query su `tracks`, migrazioni DB, backup e ripristino, `EnrichmentService` e `EnrichEngine`, scritture di copertine e tag (`SafeTagWriter`, `third_party/metadata_god`), protocollo Jam e coda (`lib/services/jam/`, `jam_state.dart`, `jam_turns.dart`), Jam a distanza (`lib/services/jam/remote/`, `JamGate`, `JamSecretStore`, `JamBeaconBridge.kt`), riconoscimento (`lib/services/recognition/`), misura dei brani e correzioni (`lib/services/traits/`, tabella `track_traits`), lato nativo Bluetooth e permessi del manifest.
- Chiamate dal vivo a Deezer, MusicBrainz, NetEase, lyrics.ovh solo per salvare fixture, mai nella suite.
- Le guardie bloccano i comandi con la parola dei privilegi di amministratore nel testo (anche in un heredoc) e le scritture in `.github/workflows/` da un worktree secondario (si modificano nel worktree principale); il riavvio di un telefono via adb è bloccato.

## Telefoni (unica fonte delle regole)
- Dispositivi di prova: Redmi Note 9 Pro (`8bbad1cd`) e tablet Redmi Pad SE (`e1ee5232`, stesso PIN, dal 18/12/2026); solo l'app (D-502): installarla, cancellarne i dati, copiare brani di prova; mai toccare, leggere o cancellare i file già presenti; a fine prova togliere ciò che si è messo. Volume 0 (D-535). Prima di prenderli e dopo averli liberati avvisare la chat «/pilot autonomous agent workflow» (`ListAgents`, `SendMessage`). Playlist di prova: `~/Downloads/Liked_Songs.csv` (D-503).
- Il Motorola edge 40 (`ZY22HKD85K`) ha i dati veri dell'utente: mai usato per le prove. Prove a due dispositivi solo Redmi + tablet (o telefono + istanza Linux); Jam solo con dispositivi di test e istanze Linux avviate dall'agente (D-91).
- Prove con `scripts/telefono.py <serial> prepara|sblocca|avvia|testi|tocca|aspetta|foto|audio` (output corto, mai dump uiautomator interi); tetto di circa 60 chiamate per flusso, poi fermati e scrivi cosa manca; se dopo 3 tentativi una scritta non compare, controlla se un test widget copre già il caso.
- Il PIN sta solo in `~/.config/pilot/pin/8bbad1cd` (via `device.sh`): mai in file, comandi o messaggi.
