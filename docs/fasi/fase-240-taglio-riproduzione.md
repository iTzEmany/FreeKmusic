# Fase 240 — Taglio: dati e riproduzione

## Obiettivo
Un brano locale o in streaming si può tagliare dai campi Inizio/Fine di «Modifica brano» e si sente tagliato ovunque (coda, gapless, dissolvenza incrociata, ripeti, ripresa), con la durata tagliata in liste, barra e notifica. Fuori: editor a maniglie e azioni in blocco (241), backup, sync e Jam (242).

## Riferimenti
Requisiti: `../feature/feature-taglio.md` R-383…R-393, R-395, R-399. Decisioni: D-1062…D-1073 in `../decisioni.md`.
Area: `../architettura/riproduzione-e-coda.md` § «Taglio inizio e fine» (dati, `Clip`, ripresa assoluta, seek, rampa, `TrimPolicy`). Rischi R140, R142, R143, R144, R146, R147 in `../99-rischi-e-fallback.md`.
Codice: `lib/data/db/tables/library.dart` (`Tracks`), `app_database.dart:14`, `lib/data/rules/rule_sql.dart:222`, `lib/services/audio/{audio_backend,just_audio_backend,track_loader,stream_loader,crossfade_engine,playback_events,load_state}.dart`, `lib/services/library/better_version.dart:195,251,284`, `lib/services/scanner/library_scanner.dart:191`, `lib/ui/screens/track_edit_dialog.dart`, `lib/ui/widgets/track_row/`, `lib/ui/widgets/track_actions/menu.dart:157`.
Specifica visiva: `../mockups/taglio/a-foglio.html` (campi «Modifica brano», forbici nella lista).
**Revisione**: tocca dati salvati (migrazione) e la riproduzione: `reviewer` su Opus per 240.1, Sonnet effort high per il resto.

## Task
- [x] 240.1 Colonne e migrazione
  - File: `library.dart` (`trimStartMs`, `trimEndMs`, `trimUpdatedAt` nullable), `app_database.dart` (numero libero successivo, atteso 31 dopo la fase 232), build_runner; fixture dello schema precedente come per la 232; nuovo `test/data/migration_trim_test.dart`; aggiornare `migration_chain_test.dart`, `migration_schema_equality_test.dart`, `migration_idempotent_test.dart`.
  - Passi: 1) colonne nullable senza valore predefinito; 2) repository: `setTrim(id, start, end)` e `clearTrim(ids)` che controllano i limiti (R-384: ≥ 0, ≤ durata del file, parte suonata ≥ 5 s) e scrivono `trimUpdatedAt`; rifiutano episodi (`kind = 1`); 3) helper unico `playedDurationMs(track)`.
  - Comando mirato: `flutter test test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart test/data/migration_idempotent_test.dart test/data/migration_trim_test.dart test/data/track_trim_repository_test.dart` + `flutter analyze`
  - Fatto quando: migrazione dal numero precedente lascia tutto intatto con punti null; `setTrim` rifiuta 3:58 su file 4:00 e fine 4:10, accetta 0:10–0:15.
- [x] 240.2 `Clip` nel backend (R140 per primo)
  - File: `audio_backend.dart` (`load`, `loadUri`, `setNext` con `Clip?`), `just_audio_backend.dart:110-180` (`ClippingAudioSource` solo con clip; `bufferedPosition` corretto su desktop), i backend finti nei test; `test/services/audio/just_audio_backend_test.dart`, `gapless_handler_test.dart`, `crossfade_engine_test.dart`.
  - Passi: 1) prima scrivere i test di regressione: brani interi → stessa sorgente e stessa finestra gapless di oggi; 2) clip → `ClippingAudioSource(start, end)`, anche per il successivo in `_enqueue`; 3) `CrossfadeEngine._prepareOther` passa il clip.
  - Comando mirato: `flutter test test/services/audio/just_audio_backend_test.dart test/services/audio/gapless_handler_test.dart test/services/audio/crossfade_engine_test.dart` + `flutter analyze`
  - Fatto quando: i test sui brani interi passano invariati; un brano 0:35–3:50 (anche come successivo) carica una `ClippingAudioSource` con quei limiti.
- [x] 240.3 Loader, stream, ripresa, seek, «Ascolta intero»
  - File: `track_loader.dart:203-318`, `stream_loader.dart`, `load_state.dart`, il controller dei seek, l'elemento della coda (flag transitorio `playFull`); test `playback_persistence_test.dart`, `seek_characterization_test.dart`, `online_playback_test.dart`, `lan_playback_test.dart`, nuovo `test/services/audio/trim_playback_test.dart`.
  - Passi: 1) il clip del brano arriva a `load`/`streams.load*`; 2) `resumePositionMs` salvato assoluto e convertito al caricamento (fuori dalla parte suonata → 0); 3) seek limitato a `[0, durata)`, seek alla fine → brano dopo; 4) ripeti uno → 0 della parte suonata; 5) `playFull` → clip nullo per quel caricamento, non salvato.
  - Comando mirato: `flutter test test/services/audio/trim_playback_test.dart test/services/audio/playback_persistence_test.dart test/services/audio/seek_characterization_test.dart test/services/audio/online_playback_test.dart test/services/audio/lan_playback_test.dart` + `flutter analyze`
  - Fatto quando: i criteri di R-386, R-389, R-390, R-391 sono asserzioni verdi con lettore finto, anche per uno stream.
- [x] 240.4 Dissolvenza del taglio (0,5 s)
  - File: `crossfade_engine.dart` (riuso `RampTicker`, `Side.factor/apply`) o un piccolo `trim_fade.dart` accanto; test `crossfade_engine_test.dart` o nuovo `test/services/audio/trim_fade_test.dart` con ticker finto.
  - Passi: 1) rampa in entrata se c'è l'inizio, in uscita a durata − 0,5 s se c'è la fine; 2) nessuna rampa del taglio con dissolvenza incrociata attiva; 3) fattore a 1 a cambio brano, pausa, seek, stop.
  - Comando mirato: `flutter test test/services/audio/trim_fade_test.dart test/services/audio/crossfade_engine_test.dart` + `flutter analyze`
  - Fatto quando: il criterio di R-387 è verde e un seek a metà rampa riporta il volume a 1.
- [x] 240.5 Durata tagliata, regole, ascolti
  - File: righe dei brani in `lib/ui/widgets/track_row/`, ogni UI che mostra `durationMs` (grep), `rule_sql.dart:222` (espressione unica), test `test/data/rule_sql_test.dart` (o quello esistente delle regole), `test/services/audio/listen_tracker_test.dart`, `play_history_handler_test.dart`.
  - Passi: 1) liste via `playedDurationMs`; 2) `RuleField.duration` su `COALESCE(trim_end_ms, duration_ms) - COALESCE(trim_start_ms, 0)`; 3) test che `MediaItem.duration` e la soglia d'ascolto (`playback_events.dart`) usano la durata tagliata riportata dal lettore.
  - Comando mirato: `flutter test test/services/audio/listen_tracker_test.dart test/services/audio/play_history_handler_test.dart test/data/<test delle regole>` + `flutter analyze`
  - Fatto quando: i criteri di R-388 e R-392 sono verdi; nessuna UI di riga mostra `durationMs` grezzo (grep nel task).
- [x] 240.6 «Modifica brano», forbici, menu, file sostituito
  - File: `track_edit_dialog.dart` (campi Inizio/Fine, parser m:ss/mm:ss/h:mm:ss con decimi, «Ripristina intero»; il tasto «Apri editor» arriva nella 241), riga del brano (icona forbici con semantica «tagliato»), `track_actions/menu.dart` («Ascolta intero» solo sui tagliati), `TrimPolicy.onDurationChanged` chiamato da `better_version.dart:251,294` e dall'aggiornamento della scansione; ARB in 6 lingue via `scripts/arb_add.py`; test `test/ui/track_edit_trim_test.dart`, `test/ui/track_actions_test.dart`, `test/services/library/trim_policy_test.dart`, `test/l10n/no_unused_keys_test.dart`, `test/ui/no_hardcoded_strings_test.dart`.
  - Passi: 1) campi del mockup A; errori sul campo (R-383, R-384); 2) forbici e semantica (R-393); 3) regola dei 2 s con avviso (R-395); 4) nessuna scrittura su file o tag (R-399: test con `SafeTagWriter` finto).
  - Comando mirato: `flutter test test/ui/track_edit_trim_test.dart test/ui/track_actions_test.dart test/services/library/trim_policy_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: i criteri di R-383, R-384, R-385, R-393, R-395, R-399 sono verdi.

## Criteri di fine fase
Tutti i comandi mirati verdi, `flutter analyze` pulito, CI verde; reviewer senza difetti aperti.

## Tocca a te
Sul Redmi (solo l'app, volume 0) e su Linux: tagliare un brano scaricato da YouTube, ascoltarne l'inizio e la fine, passare al brano dopo con e senza dissolvenza incrociata, chiudere e riaprire l'app (ripresa).

## Note di deviazione
- 240.2, R140 verificato (sorgenti in `~/.pub-cache`, versioni da `pubspec.lock`): desktop = `just_audio_media_kit 2.1.0`, `lib/mediakit_player.dart:417-419` mappa `ClippingAudioSourceMessage` su `Media(uri, start:, end:)` (e 112-123 aspetta il buffer oltre `start`); `CHANGELOG.md:9` «Add ClippingAudioSource support»; README:129 «clip audio ✅». Android = `just_audio 0.10.6` (`ClippingAudioSource`, `just_audio.dart:3219`; ExoPlayer lo supporta da sempre). Non provato su telefono né con mpv reale.
- 240.2: `bufferedPosition` non è esposto da `AudioBackend` e nessuno lo legge: nessuna correzione. Su desktop mpv lo riporta assoluto (non sottratto di `start`); da riguardare se mai verrà usato.
- 240.6: `TrimPolicy` sta in `lib/data/repositories/trim_policy.dart` (livello dati, perché lo chiama anche `upsertBatch`); `onDurationChanged(old, newMs, nowMs)` restituisce la modifica di riga o null. Chiamato da `BetterVersionService.replace` (e `_undo` rimette i punti vecchi), da `AppTrash.restore` e da `upsertBatch` (scansione). Avviso a schermo solo per la sostituzione (`ReplaceResult.trimDropped`, stringa `trimDroppedNotice` accodata a «File sostituito»); la scansione non ha UI: lascia solo `AppLog.i`.
- 240.6: «Ripristina intero» nel dialogo scrive subito (`clearTrim`), senza aspettare «Salva»; compare solo se un campo non è vuoto. Campi nascosti per episodi e brani online non salvati (id < 0). Gli errori di `TrimError` finiscono sul campo che li causa (fine oltre il file → Fine; Inizio oltre il file → Inizio; troppo corto → Fine, o Inizio se la fine manca).
- 240.6: forbici dentro la colonna della durata (la colonna resta larga 56, `FittedBox` solo sui tagliati, righe intere invariate: i golden non cambiano); sulle righe strette la forbice precede il ⋮ per ogni variante. Il tasto «Apri editor» arriva con la 241.
- 240.6: «Ascolta intero» su un brano non in coda lo avvia con `playFromList` e poi ricarica intero con `skipToQueueItemFull` (due caricamenti, il primo breve); in coda salta subito all'elemento. R-399 coperto da un test sul file vero (byte e mtime invariati), non da un `SafeTagWriter` finto: il taglio non passa mai da quel percorso.
