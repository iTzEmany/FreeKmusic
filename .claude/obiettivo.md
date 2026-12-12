# Profilo obiettivo — FreeKmusic (Flutter)

> Letto da `/obiettivo` all'avvio. Ricavato il 2026-10-25 da CLAUDE.md, ci.yml, memorie e git log.

## Documenti da leggere all'avvio
- `CLAUDE.md`, `docs/01-regole-di-lavoro.md`, `docs/00-INDICE.md`, `docs/architettura/00-panoramica.md` e il documento d'area toccato (le «Trappole» sono lì), `docs/decisioni.md` (indice per area in cima), `docs/prossimi-lavori.md`
- Solo il file della fase corrente in `docs/fasi/fase-N-*.md`; l'avanzamento si spunta nel file stesso (niente PROGRESS globale) e a fase chiusa si sposta con `git mv` in `docs/storico/fasi/` aggiungendo la riga a `docs/storico/README.md`. Le specifiche di feature (`docs/storico/feature/feature-*.md`) solo se la fase le cita

## Modalità
- **PR**: ramo da `origin/master` → PR → `gh pr merge --auto --squash`. **Una PR per fase, un commit per task** (memoria).
- Ramo base: `master` · rami `<tipo>/<descrizione>` · commit Conventional Commits, descrizione in italiano o inglese breve (`feat(45): …`)
- Check obbligatorio: «Analyze and test» (build_runner + gen-l10n senza diff, check_docs_links, analyze, suite completa)

## Verifica
| Livello | Comando | Stima |
|---|---|---|
| mirata | `flutter test <file…>` | 2m |
| copertura (coverage: test mirati che scrivono lcov, per `~/.claude/scripts/risk-map.sh`) | `bash scripts/coverage.sh <file…>` (= `flutter test --coverage --coverage-path build/coverage/lcov.info`; stampa il percorso e il rapporto per cartella) → `build/coverage/lcov.info` | 3m |
| statica veloce | `flutter analyze` | 2m |
| codice generato | `dart run build_runner build --delete-conflicting-outputs` (solo tabelle drift) · `flutter gen-l10n` (ARB) | 4m · 1m |
| suite completa (CI; in locale solo se chiesta) | `flutter test` | 6m |
| build | `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug` (senza JAVA_HOME Gradle esce subito) · `flutter build linux` | 8m · 10m |
| perf sul Redmi | `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH python3 scripts/perf_device.py 8bbad1cd --label <l> --playback` (avvisare prima la chat Haven) | 40m |

## Parallelismo
- Implementer insieme: 3 · comandi pesanti con `watch.sh --heavy` · passi in parallelo solo con disco libero ≥ 20 % (oggi 19 %: in sequenza)

## Pulizia (solo con `cleanup.sh via`)
| Quando | Cosa |
|---|---|
| dopo ogni passo fuso | `scripts/pulizia-auto.sh` (cache di build sopra l'85 % di disco), poi: `build/coverage`, `build/app/outputs/apk`, `build/perf/*` già riportati in misure.md, log in scratchpad |
| a fine fase | `build/linux` se la fase dopo non lo usa |
| disco ≥ 90 % | `build/app/intermediates`, `build/test_cache`, `build/bench`, `build/perf_library` (la rifà `perf_device.py`), `.dart_tool/flutter_build` (6 GB, cache dei test e delle build, si rifà da sola) |
| mai | `build/metadata_god` (Rust, lungo da rifare), `~/.pub-cache`, file musicali del telefono |

## Regole extra del progetto
- **App desktop su Linux (prove, misure, scheggia): sempre su uno schermo virtuale, mai sullo schermo dell'utente** (lavora sull'unico monitor, 27/10). Comando: `HOME=<scratch>/home env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a -s "-screen 0 1280x800x24" <comando>`; `xdotool` e screenshot solo dentro quel `xvfb-run` (il suo `DISPLAY`). Mai `wpctl`/volume generale del PC; l'audio esce dalle casse vere: volume basso dall'app. Integration test su Linux: stesso `xvfb-run`. **Dalla fase 158 l'app è a istanza unica (D-Bus)**: ogni avvio di prova (app, `flutter run`, `flutter test -d linux`) con `FREEKMUSIC_NON_UNIQUE=1` (o dentro `dbus-run-session`), altrimenti i file vanno all'app vera dell'utente e l'istanza di prova esce. Con HOME finto servono anche `CARGO_HOME`, `RUSTUP_HOME`, `PUB_CACHE` reali.
- Aree a rischio (`/code-review high`): audio handler (`codecore_audio_handler.dart`), query su `tracks` (righe ombra K-02), protocollo Jam; dalla fase 50: migrazione v15, backup e ripristino, `EnrichmentService` (arricchimento di oggi), query delle liste e della ricerca, chi scrive le copertine; dalla fase 65: ordine della coda della Jam (`jam_state.dart`, `jam_turns.dart`, `jam_part_feeder.dart`), lato nativo Bluetooth e permessi del manifest (fase 67); dalla fase 69: protocollo e crittografia della Jam a distanza (`lib/services/jam/remote/`, review Opus del protocollo), `admitRequest`/`JamGate`, `JamSecretStore` e regole di backup, `JamBeaconBridge.kt`, servizio in primo piano; dalla fase 69c: riconoscimento del brano (`EnrichEngine._gather` col riconoscimento, `lib/services/recognition/`, unico punto di scrittura di `track_enrich.details`, `TrackCorrections`/`TrackEditor.save(markEdited)`), Rust/FFI di `third_party/metadata_god` (impronta, `read_ids`, cargokit Android), lettore di tag
- Nessun pacchetto nuovo (fasi 45–54); dalla fase 69 solo `sodium` e `mqtt_client` (D-251, D-252). Schema DB: v15 nella fase 50; v16 nella fase 93 (tabelle `track_genres` e `artist_countries`, D-390); v17 nella fase 95 (tabelle `artist_aliases` e `artist_not_same`, D-402, D-414); v18 nella fase 96 (fonte dei podcast YouTube Music, D-404); ogni volta in un solo passo; poi invariato
- Chiamate dal vivo a Deezer, MusicBrainz, NetEase, lyrics.ovh solo per salvare le risposte di test (fixture), mai nella suite
- **Prove sul telefono**: con `scripts/telefono.py <serial> prepara|sblocca|avvia|testi|tocca|aspetta|foto|audio` (output corto), mai dump uiautomator interi nel contesto; tetto di circa 60 chiamate per flusso, poi fermati e scrivi cosa manca. Se dopo 3 tentativi una scritta non compare, controlla se un test widget copre già il caso.
- **Misure sul telefono** (`perf_device.py`, 15–40 min col turno dei comandi pesanti): si lanciano dopo i test mirati dell'ondata, mai mentre lavorano gli implementer, che resterebbero in coda dietro di loro.
- Dal 10/12/2026 il Mi A3 non c'è più: l'unico telefono di test è il Redmi (`8bbad1cd`), solo l'app, a volume 0 (D-535) e mai i file già presenti (D-502), avvisando prima la chat Haven; le misure prese sul Mi A3 non sono confrontabili (misurare master e ramo sul Redmi); niente più prove a due telefoni (telefono + Linux). Storico: telefono Mi A3 (`0d7ae9df206e`): **di test**, ci si fa quello che si vuole (installare sopra, creare, cambiare e cancellare dati e brani); Jam e prove fra dispositivi solo con altri dispositivi di test e istanze Linux avviate dall'agente (D-91)
- Telefono Redmi Note 9 Pro (`8bbad1cd`): **di test solo per l'app** (D-502): installarla, cancellarne i dati, copiare brani di prova; **mai** toccare, leggere o cancellare i file già presenti (foto, documenti in `/sdcard/Download`); a fine prova togliere ciò che si è messo. Playlist di prova: `~/Downloads/Liked_Songs.csv` (Exportify, 2253 brani, D-503)
- Motorola edge 40 (`ZY22HKD85K`, libreria vera) nelle fasi 50–54 e 55–57 (D-125, D-126, D-146): APK debug e prove con i brani presenti; prima chiedi all'utente un backup completo dall'app; firma diversa → fermati, backup confermato, poi `uninstall -k` e ripristino; mai cancellare file musicali

## Risparmio di token (dalla fase 51: 27,7M, metà nella chat principale)
- **Chat principale**: fuori dalle aree a rischio leggi solo `git diff --stat` e l'esito del reviewer, mai il diff intero. Niente log lunghi in chat: la CI rossa va subito a `github-ci` con il numero della PR. Raggruppa i controlli in una sola chiamata Bash. A fine fase aggiorna il documento d'area in `docs/architettura/` (non c'è più `handoff.md`) e chiudi l'obiettivo, invece di proseguire fino alla compattazione.
- **Task**: sotto la mezz'ora di lavoro (una sezione di schermata, un gruppo di ricerca, testi ARB) si accorpa al task vicino della stessa ondata. Al massimo 3–4 task per fase.
- **Scheggia**: in modalità passo con effort `medium`, `high` solo nelle aree a rischio qui sopra. In modalità fase solo se la fase tocca aree a rischio. Per una fase di sola UI la saltiamo: la prova a vista è già nel passo «tuo» (es. 51.9).
- **Review**: `/code-review high` solo sulle aree a rischio. La review di architettura di fine fase la fa Sonnet con effort high se la fase non tocca schema, backup o protocollo Jam; Opus negli altri casi.
- **Prima del push** l'hook `.githooks/pre-push` lancia `scripts/guardie.sh` (arb, separatori, architettura, colori; i golden se il ramo tocca `lib/ui`), ~10 s. In un clone nuovo: `git config core.hooksPath .githooks`.
- **Test mirati di ogni task UI**: aggiungi sempre `test/ui/no_separator_literals_test.dart` e `test/ui/architecture_test.dart`, perché girano in pochi secondi (la CI era rossa in #30 per un `' · '`).
- **Prompt degli implementer**: dai i simboli esatti da codegraph (file, nome, riga) e i test da scrivere, così l'agente non esplora da solo.

## Stime misurate
- `watch.sh` vuole l'unità (`6m`) e rifiuta un numero nudo; `pr-wait.sh` accetta `15m` o `15` (minuti) (2026-11-09)
- 54.8 (36 file di test mirati, 773 test) ~ 2m20 (2026-10-26)
- `flutter test test/services/audio/ test/providers/` ~ 1m30 (2026-10-25)
- Toccando `lib/ui`: lancia sempre anche `test/ui/architecture_test.dart` (la UI non usa repository né `databaseProvider`; CI rossa in #19)
- `scripts/guardie.sh` si lancia direttamente, mai dentro `watch.sh`: usa già il turno dei comandi pesanti e resterebbe in attesa di se stesso (fase 149, 2026-11-25)
- Fase 149 (4 task di codice + prova sul Mi A3, una PR): ~4h; scheggia fase sul telefono ~13 min (2026-11-25)
- Refactor 150-161 (una notte, 25/11): fasi UI in worktree impilati (153, 154, 155 e 157a insieme dopo la 152; poi 156 e 157b) e pista piattaforma a parte; un integratore rimette in fila la pila, e dopo ogni squash `git rebase --onto origin/master <punta vecchia della fase precedente> <ramo>`; golden e PR solo dopo il merge a monte. CI «Analyze and test» ~30-35 min (suite ~18-21 min più i test JVM Android), timeout del job 45. Misura del 5/12 (fase 181): mediana delle CI di PR 56 min, suite locale 31m37s: per `pr-wait.sh` stimare 60m. Scheggia fase su Mi A3 + Xvfb per 6 fasi UI: ~50 min.
- Le guardie bloccano i comandi con la parola dei privilegi di amministratore nel testo (anche in un heredoc) e le scritture in `.github/workflows/` da un worktree secondario: i workflow si modificano nel worktree principale con Edit. Il riavvio di un telefono via adb è bloccato: un telefono di test bloccato va in «Tocca a te».
- Il monkey sul Mi A3 (3000 eventi) ha bloccato il sistema Android in un ciclo di crash del servizio fotocamera: in modalità fase restare sotto 1500 eventi o escludere la Jam (scanner QR).
