# Fase 249 — Barre di frequenza «Corona»

## Obiettivo
Attorno alla copertina del player compaiono barre che seguono la musica, lette da un'analisi fatta una volta sul file al primo ascolto e salvata in cache (24 bande × 10 quadri/s). Interruttore «Barre» in Impostazioni, spento di serie. Nessuna barra per streaming senza file, Opus e WebM. Fuori: il player della Jam (la fase 250 usa il widget di questa fase) e i pannelli (fase 248).

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` (§ 12 «Barre di frequenza», «Rete» punto 5, «Metriche e comandi»). Chiude F-1585, F-1586, F-1587, F-1588, F-1589, F-1659.
Decisioni: «Player: barre di frequenza (giro-natale)», «Limite di consumo (giro-natale)», «Vincoli di giro-natale (giro-natale)» (nessun pacchetto nuovo), «Mockup approvati (giro-natale)»; D-873.
Specifica visiva: `docs/storico/refactor/giro-natale/mockup/player-scelto.html` § 2 «Barre di frequenza» e § 4 Desktop: 60 raggi sul telefono (ognuno legge una delle 24 bande, uguali a destra e a sinistra, bassi in basso), 48 raggi sui quattro lati della copertina quadrata del desktop (nessun anello, avanza la barra lineare); raggio massimo 44 dp (30 dp a 360×640); pausa = raggi bassi; «Riduci animazioni» = fermi a mezza altezza; senza analisi pronta nessuno spostamento di layout.
Codice: `third_party/metadata_god/rust/src/api/fingerprint.rs` (decodifica symphonia, `MAX_SECS:12`), `api/mod.rs`, `api/api.rs`, `Cargo.toml`, `tests/fixtures/` (`tones.mp3`, `tones2.flac`, `sweep.m4a`, `sweep.wav`, `noise.ogg`), `third_party/metadata_god/MODIFICHE.md` (`scripts/check_forks.sh`), `lib/services/tags/fingerprinter.dart:11-23` (`supports`, ponte), `lib/services/audio/track_clip.dart` (`clipOf`), `lib/data/repositories/track_kinds.dart:16,24` (`listenKinds`, `isStreamTrack`), `lib/services/lyrics/romanization_cache.dart` (modello: scrittura atomica, potatura per id vivi), `lib/services/memory/app_data.dart:32` (`AppDataKind`, `clearableKinds`), `lib/ui/widgets/smooth_position.dart` (posizione in tempo-file), `lib/ui/widgets/motion.dart:274-327` (`spinCover`), `app_settings.dart:45,136`, `pref_keys.dart:147,254`, `codecs/appearance_codec.dart:13`, `data/sync/settings_sync.dart:98`, `settings_pages/appearance_page.dart:75`, `now_playing_player.dart` (`linearBar`, anello).
Area: `../../architettura/riproduzione-e-coda.md`, `ui-e-design.md`.
Regole di fase: nessun pacchetto Dart o crate nuovo (FFT scritta a mano, ≈40 righe); nessun cambio di schema (resta 31); la cache sta fuori da DB, backup, sincronizzazione ed esportazione; errori con `AppLog`; testi via `python3 scripts/arb_add.py` nelle 6 lingue; un file ≤ 600 righe, `build` ≤ 150; la chiave nuova ha valore predefinito `false` così i JSON `test/fixtures/prefs/1.9.0*.json` e i backup vecchi si leggono; nessun timer periodico nuovo se l'interruttore è spento. Codice Rust: **revisione con modello forte** (task 249.1).

## Task
- [x] 249.1 Funzione Rust `spectrum` — revisione con modello forte
  - File: crea `third_party/metadata_god/rust/src/api/spectrum.rs`; modifica `api/mod.rs`, `api.rs`; rigenera il ponte (`flutter_rust_bridge_codegen generate`, versione fissata 2.11.1); `MODIFICHE.md`; crea `rust/tests/spectrum.rs`.
  - Passi: 1. `pub fn spectrum(path: String, bands: u8, fps: u8) -> Result<Spectrum>` con `Spectrum { bands, fps, frames: Vec<u8> (quadri×bande), duration_ms }`; `fingerprint.rs` non si tocca (si copia il solo avvio di probe e decoder, ~30 righe). 2. Mono, finestra 2048 con Hann, un quadro ogni `rate/fps` campioni, `bands` bande a scala logaritmica 40 Hz–16 kHz, dB portati a 0–255 con il 95º percentile del brano come tetto. 3. FFT radix-2 a mano. 4. Rifiuta con errore: formato non decodificabile (Opus/WebM), file vuoto, più di 30 minuti, `bands` ∉ 1..64, `fps` ∉ 1..30. 5. Frame corrotti saltati come in `fingerprint.rs`. 6. Elenca i file nuovi in `MODIFICHE.md`.
  - Comando mirato: `cargo test --manifest-path third_party/metadata_god/rust/Cargo.toml spectrum` e `bash scripts/check_forks.sh`
  - Fatto quando: i test decodificano `tones.mp3`, `tones2.flac`, `sweep.m4a`, `sweep.wav`, `noise.ogg` (lunghezza = durata×fps, un'onda a 1 kHz accende la banda attesa), file vuoto e Opus danno errore, nessun panic su input troncato.
- [x] 249.2 Formato e cache `spectra/`
  - File: crea `lib/services/spectrum/spectrum_codec.dart`, `spectrum_cache.dart`; `lib/services/memory/app_data.dart`; `test/services/spectrum/`.
  - Passi: 1. Formato `.bin`: intestazione (magia `FKSP`, versione 1, bande, fps, quadri u32) + dati 8 bit: ≈ 58 kB per 4 min. Lettura ostile-sicura: versione ignota, lunghezza incoerente, file troncato = «da ricalcolare», mai eccezione. 2. Nome `<idBrano>-<dimensioneFile>-<mtimeMs>.bin` nella cartella cache dell'app, scrittura atomica (`atomic_file.dart`), una per volta. 3. Tetto 150 MB a rotazione (si toglie il meno recente), potatura dei file con id non più in libreria all'avvio come `RomanizationCache` (un insieme vuoto non si crede). 4. Nuovo `AppDataKind.spectra` in `clearableKinds` e in `AppDataPaths` (conta in «Memoria»; la fase 254 ne rifà il layout).
  - Comando mirato: `flutter test test/services/spectrum test/services/memory test/services/backup`
  - Fatto quando: un `.bin` da 4 min pesa ≤ 60 kB (assert), 1000 brani ≤ 60 MB, la cache non compare in backup e sync (test), versione ignota/troncato = ricalcolo.
- [x] 249.3 Servizio di analisi e interruttore
  - File: crea `lib/services/spectrum/spectrum_service.dart`, `lib/providers/spectrum_providers.dart`; modifica `app_settings.dart`, `pref_keys.dart`, `appearance_codec.dart`, `settings_sync.dart`, `appearance_page.dart`, `fingerprinter.dart` (solo `supports` riusato), ARB; `test/data/settings_*`.
  - Passi: 1. Impostazione `playerBars` (chiave `'playerBars'`, default `false`) copiata da `spinCover` in ogni punto; compare accanto a «Ruota la copertina» (la fase 256 la sposta col registro). 2. Servizio: a interruttore acceso, brano con file locale (`!isStreamTrack`, tipo in `listenKinds`, estensione che `Fingerprinter.supports` accetta, ≤ 30 min), nessun `.bin` valido → una analisi alla volta, solo con l'app in primo piano (`AppLifecycleState.resumed`); iniziata in background, resta in attesa dell'ultimo brano e parte al ritorno. 3. Il Rust gira nel thread del ponte, mai nell'isolate UI. 4. Ogni analisi scrive in `AppLog` durata, quadri e byte (serve alle misure). 5. Errore = `AppLog` e il brano non si riprova nella stessa sessione.
  - Comando mirato: `flutter test test/services/spectrum test/data/settings_keys_classification_test.dart test/data/settings_prefs_fixture_test.dart test/data/settings_roundtrip_test.dart test/data/sync`
  - Fatto quando: con `fake_async` le analisi sono una alla volta e mai con l'app in background; streaming/Opus/WebM non partono; con l'interruttore spento nessun file e nessun timer; il fixture 1.9.0 si legge con `playerBars=false`.
- [x] 249.4 Barre nel player (telefono e desktop)
  - File: crea `lib/ui/widgets/spectrum_bars_painter.dart`, `lib/ui/screens/now_playing/spectrum_bars.dart`; modifica `now_playing_player.dart`; ARB.
  - Passi: 1. `CustomPainter` in `RepaintBoundary`: 60 raggi (telefono) o 48 (desktop, 12 per lato della copertina quadrata) con le forme del mockup; anello e pallino restano davanti. 2. Indice quadro = `(clip.startMs + posizione)·fps/1000` (posizione relativa al taglio, `clipOf`); si rilegge a ogni tick, quindi seek e velocità (la posizione è già in tempo-file) non servono altro; interpolazione fra quadri a 30 fps con un solo `Ticker`. 3. Il `Ticker` gira solo con player visibile (`TickerMode`), in riproduzione, app `resumed`, interruttore acceso, analisi pronta; in pausa i raggi scendono e il ticker si ferma; con `MediaQuery.disableAnimationsOf` raggi fermi a mezza altezza. 4. Senza barre (streaming, Opus, WebM, analisi mancante) layout identico, nessun avviso. 5. Descrizione per lo screen reader: nessuna (decorativo, `ExcludeSemantics`).
  - Comando mirato: `flutter test test/ui/spectrum_bars_test.dart test/ui/now_playing_test.dart test/ui/now_playing_reduce_motion_test.dart test/ui/smooth_position_test.dart`
  - Fatto quando: i test mostrano indice con taglio, rilettura dopo seek, nessuna barra per streaming/Opus/WebM, raggi fermi con `disableAnimations`, nessun frame dopo `TickerMode` spento o app `paused`.
- [ ] 249.5 Misure sul Redmi e confronto con le soglie
  - File: `docs/storico/refactor/giro-natale/misure.md` (sezione «Barre»).
  - Passi: 1. Con il Redmi (regole in `.claude/pilot.md` § Telefoni, volume 0) installa l'APK `.perf`, interruttore acceso. 2. Tempo d'analisi: 5 brani da ≈ 4 min dai file di prova, valore preso dalle righe `AppLog` di 249.3; soglia ≤ 12 s, UI senza frame persi. 3. Cache: byte reali dei `.bin` (≤ 60 kB l'uno). 4. Frame: `python3 scripts/perf_device.py 8bbad1cd --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label dopo` con barre accese, anche durante l'analisi; confronto con la base `prima` (243, `afb3a046`): p95 build/raster ≤ 16 ms (≤ 24 ms se la base lo supera), jank ≤ base +2 punti, CPU in S3 ≤ base +15 %, 0 fotogrammi a schermo spento. 5. Con l'interruttore spento: `python3 scripts/perf_background.py 8bbad1cd --label dopo` non peggiora S1/S2. 6. Se una soglia fallisce: correggi (meno raggi, 20 fps, analisi più bassa) e rimisura; non alzare le soglie.
  - Comando mirato: i comandi dei passi 4-5; riga per riga in `misure.md` con data, commit e valori.
  - Fatto quando: ogni riga di «Metriche e comandi» per barre, analisi e dimensione è sotto soglia, scritta con il valore.
- [x] 249.6 Documenti e chiusura
  - File: `../../architettura/riproduzione-e-coda.md`, `ui-e-design.md` (barre, cache, interruttore), analisi («Esito»).
  - Passi: aggiorna i documenti d'area e le «Trappole» (cache fuori da backup, analisi solo in primo piano); ARB inutilizzate.
  - Comando mirato: `flutter analyze && flutter test test/l10n test/architecture/ratchet_test.dart test/ui/a11y_guidelines_test.dart && python3 scripts/arb_unused.py && bash scripts/guardie.sh`
  - Fatto quando: tutto verde.

## Criteri di fine fase
`flutter analyze` 0 problemi; `cargo test` del plugin e `check_forks.sh` verdi; i test mirati sopra verdi; `flutter test test/data/migration_chain_test.dart` (schema 31); `misure.md` con le soglie rispettate.

## Tocca a te
Guardare le barre sul Redmi con musica vera (volume 0 per le prove di Claude, poi a orecchio), anche a schermo spento e con «Riduci animazioni».

## Note di deviazione
- `inactive` conta come primo piano per il ticker e per l'analisi (249.3 e 249.4 dicevano solo `resumed`): finestra desktop senza focus e schermo diviso continuano a muovere le barre.
- Il posto per i raggi si riserva sempre con l'interruttore acceso, anche per i brani senza barre (249.4 diceva layout identico): la copertina è la stessa per tutti i brani e nulla salta.
- Ogni quadro è il massimo su tutto il suo intervallo, non una sola finestra di 2048 campioni, con una scala di 60 dB sotto il 95º percentile.
- Sulla copertina quadrata lo specchio segue il mockup approvato: bassi nell'angolo in basso a destra, acuti in alto a sinistra (la diagonale, non l'asse verticale).
- 249.5 resta non spuntata per una sola riga: durante l'analisi 7 fotogrammi su 618 (1,1 %) hanno superato 16,7 ms, contro «nessuno perso»; misurato prima dell'ultima correzione, senza un confronto ad analisi spenta. Tutte le altre soglie sono rispettate ([`misure.md`](../refactor/giro-natale/misure.md), «Barre»).
- Le barre chiedono 30 fotogrammi al secondo con un `Timer` e non con un `Ticker` (D-1183): in vista il player ne disegna 36–38, prima 60.
- La prova sul Redmi è stata fatta da Claude (foto e video confrontati col mockup, volume 0); resta l'ascolto con musica vera.
