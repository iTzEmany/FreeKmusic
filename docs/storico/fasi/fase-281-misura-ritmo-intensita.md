# Fase 281 — Misura di ritmo e intensità, voce e lingua

## Obiettivo
L'app misura BPM e intensità dai file, ricava voce e lingua dai testi e li mostra nei dettagli del brano. Fuori: filtri della Daylist (282), correzioni a mano, regole, backup e sincronizzazione (283). La 1.12.0 con questa feature si pubblica solo a 283 chiusa.

## Riferimenti
Requisiti R-425…R-433, R-440, R-445 in [`../feature/feature-daylist-filtri.md`](../../feature/feature-daylist-filtri.md) (anche «Prova tecnica»). Architettura: ultima sezione di [`../architettura/libreria-e-dati.md`](../../architettura/libreria-e-dati.md). Rischi R148, R150, R151, R152. Decisioni: D-1496…D-1515.
Aspetto: [`../mockups/daylist-filtri/comune.html`](../../mockups/daylist-filtri/comune.html), riquadro 4. Prototipo: [`../feature/daylist-filtri-prototipo.rs`](../../feature/daylist-filtri-prototipo.rs).
**Revisione**: 281.2 (migrazione) con `reviewer` su Opus; il resto Sonnet, effort high per 281.1 e 281.4.

## Task
- [x] 281.1 Calcolo in Rust
  - File: `third_party/metadata_god/rust/src/api/{spectrum,traits}.rs`, `Cargo.toml` (`whatlang` 0.18.0), codice generato dal ponte, `third_party/metadata_god/lib/`, test Rust accanto.
  - Passi: 1) decodifica comune con `spectrum.rs`, con salto ai 120 s centrali, comportamento di `spectrum` invariato; 2) `measure(path)`: ritmo dal prototipo (centro 125 BPM, larghezza 0,6), intensità dalla formula del documento, FFT già presente; 3) `languages(text)`: elenco chiuso en, it, es, fr, de, pt, ja, ko, zh, ru, ar, hi; lingua principale su tutto il testo, sconosciuta sotto confidenza 0,5; seconda lingua con finestre di 4 e di 8 righe, confidenza ≥ 0,5, almeno il 30 % dei caratteri.
  - Comando mirato: `cargo test` in `third_party/metadata_god/rust`
  - Fatto quando: file sintetici a 100, 125 e 150 BPM entro il 4 %; stesso brano a volume dimezzato → stessa intensità ±2; brano di 40 s e brano muto → risultato o errore, mai un blocco; Opus → errore chiaro; i tre casi di lingua di R-431; test esistenti di `spectrum` verdi; memoria sotto 100 MB per brano.
- [x] 281.2 Tabella `track_traits` e migrazione
  - File: `lib/data/db/tables/traits.dart`, `app_database.dart` (34 o primo numero libero), trigger accanto a `genre_triggers.dart`, `lib/data/repositories/track_traits_repository.dart`, fixture dello schema 33, `test/data/migration_traits_test.dart`, `migration_chain_test.dart`, `migration_schema_equality_test.dart`, `migration_idempotent_test.dart`, `test/data/track_traits_repository_test.dart`.
  - Passi: 1) tabella con i tre gruppi di colonne (quelle a mano già qui, scritte dalla 283); 2) query «da misurare» e scrittura del risultato o dell'errore; 3) valori effettivi con precedenza R-433, voce R-430, livelli a terzi; 4) la scrittura dei tag aggiorna dimensione e mtime misurati.
  - Comando mirato: `flutter test test/data/migration_traits_test.dart test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_idempotent_test.dart test/data/track_traits_repository_test.dart`
  - Fatto quando: migrazione dalla 33 con dati lascia intatte tutte le tabelle (conteggi e contenuto a confronto); R-428, R-430, R-433 verdi.
- [x] 281.3 Lingue dai testi
  - File: `lib/services/traits/language_refresh.dart`, provider di avvio accanto a `genrePickStartProvider`, `test/services/traits/language_refresh_test.dart`.
  - Passi: 1) ricalcolo a blocchi dei brani con `text_version` vecchia, fuori dal thread dell'interfaccia; 2) tempi `[mm:ss]` e intestazioni LRC tolti prima.
  - Comando mirato: `flutter test test/services/traits/language_refresh_test.dart`
  - Fatto quando: testo cambiato → lingua ricalcolata; testo tolto → lingua sconosciuta; nessuna richiesta di rete.
- [x] 281.4 Misura in background
  - File: `lib/services/traits/traits_runner.dart`, `lib/providers/traits_providers.dart`, `activity_kind.dart`, canale della carica in `android/app/src/main/kotlin/com/codecore/player/`, `ImportService.kt` generalizzato (testo e azione della notifica), manifest, `test/services/traits/traits_runner_test.dart`.
  - Passi: 1) un brano per volta, scrittura dopo ogni brano, priorità bassa del thread; 2) regole di avvio e arresto R-426 e R-445 con carica, attività e orologio finti; 3) servizio in primo piano solo mentre lavora, avviato con l'app aperta; importazione e misura insieme non si tolgono il servizio a vicenda.
  - Comando mirato: `flutter test test/services/traits/traits_runner_test.dart` e i test esistenti dell'importazione in `test/services/import/`
  - Fatto quando: R-426 e R-445 verdi; chiusura forzata a metà → riparte dal brano dopo; 20 a batteria sì, 21 no.
- [x] 281.5 Scheda della misura e dettagli del brano
  - File: `lib/ui/screens/settings/daylist_settings.dart` e nuovo widget in `daylist_settings/`, `lib/ui/widgets/track_details_sheet.dart`, ARB in 6 lingue con `scripts/arb_add.py`, `test/ui/traits_card_test.dart`, test dei dettagli.
  - Passi: 1) scheda «Misura di ritmo e intensità» come nel mockup, con motivi dei non misurabili; 2) quattro righe nei dettagli, con la fonte.
  - Comando mirato: `flutter test test/ui/traits_card_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart test/l10n/no_unused_keys_test.dart`
  - Fatto quando: R-427 e R-432 verdi, anche al 200 %.
- [x] 281.6 Prova sul Redmi
  - Passi: 1) build `--profile` `CODECORE_PERF=1`, 200 brani di prova copiati; 2) misura in carica con ascolto attivo a volume 0 e schermo spento; 3) `scripts/perf_device.py` con e senza misura.
  - Fatto quando: nessuna interruzione dell'audio nei log, fotogrammi lenti non peggiori di oggi (R-429), secondi per brano e temperatura scritti nelle note; sopra 3 s per brano fermarsi e scriverlo qui.

## Criteri di fine fase
Comandi mirati verdi, `flutter analyze` pulito, CI verde (anche Windows, che compila il codice Rust), documento d'area aggiornato.

## Tocca a te
Aprire l'app in carica con la libreria vera e guardare il ritmo di una decina di brani che conosci bene, soprattutto lenti.

## Note di deviazione
- 281.6 (2026-12-30, Redmi Note 9 Pro, build `--profile`, app `.perf`, 200 brani generati da 3–4 min in mp3, m4a e flac, in 3 copie; ascolto acceso, volume 0). Fotogrammi oltre 16,7 ms, 3 giri alternati, misura spenta e accesa: «Tutti i brani» 5,3 / 3,4 / 11,7 % e 1,1 / 1,8 / 1,3 %; «Album» 2,4 / 0,2 / 1,8 % e 0,2 / 0,4 / 0,2 %. R-429 rispettato.
- Circa 1,1 s per brano (141 brani in 154 s a schermo spento); batteria da 27,8 a 28,4 °C negli ultimi 230 brani. Nessun «underrun» in logcat. «Pausa» dalla notifica, carica staccata e ricollegata, dettagli e scheda al 200 %: a posto.
- Trovato e corretto: un file che la scansione non riesce a leggere restava da misurare per sempre.
- Un brano sintetico a 70 BPM risulta 140 (R150): da guardare sui lenti veri.
- «96 BPM · misurato» è diventato «96 BPM, misurato» (regola di casa sui separatori).
