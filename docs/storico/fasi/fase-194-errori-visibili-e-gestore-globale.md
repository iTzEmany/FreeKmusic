# Fase 194 — Errori visibili e gestore globale

## Obiettivo
Ogni errore non catturato arriva a `codecore.log` (gestore globale) e le azioni che oggi annunciano un successo falso o tacciono dopo un fallimento loggato dicono la verità: «Scarica» in streaming, import bloccato «in corso», comandi dell'ospite Jam, playlist ricevuta, «Annulla» di Continua, Android Auto, riproduzione di un risultato online. Nessun `catch (_) {}` nuovo; i `unawaited(` pericolosi ottengono `catchError` che logga.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (area errori-silenziosi), `../refactor/audit-completo/rete.md` §3 (ratchet: nessun `unawaited(` senza `catchError`). Closes F-1100, F-1101, F-1102, F-1103, F-1106, F-1107, F-1108, F-1109, F-1110, F-1111, F-1112, F-1113, F-1114, F-217, F-218.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (gestore globale degli errori; errori silenziosi resi visibili).
Codice: `lib/main.dart:72-…`, `lib/core/app_log.dart`, `codecore_audio_handler.dart:1029`, `playlist_import_service.dart`, `jam_host`/`remote_jam_guest`, `offers`, `continue_providers`, `media_browse_tree`/`playFromMediaId`, `settings_store` (persistenza). Area: `../architettura/qualita-e-rilascio.md`.

## Task
- [x] 194.1 Gestore globale (F-1100)
  - File: `lib/main.dart` (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `runZonedGuarded`), `lib/core/app_log.dart`, nuovo `test/core/global_error_handler_test.dart`.
  - Passi: 1) ogni errore non catturato va in `AppLog.e` con stack; 2) un solo gestore, installato prima di `runApp`; 3) il registro mostra l'errore in «Esporta log»/«Segnala un problema»; 4) nessun crash loop su errori ripetuti (limite di frequenza).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/global_error_handler_test.dart test/core/app_log_test.dart` + `flutter analyze`
  - Fatto quando: un `throw` async fuori da un `try` finisce nel log (test).
- [x] 194.2 `unawaited` e `.then` senza gestore (F-1112, F-217, F-218, F-1114)
  - File: `codecore_audio_handler.dart:1029` (`_reconnectRadio` cattura tutto e logga), i `.then` fire-and-forget dei provider, `state` scritto dopo un `await` senza guardia `mounted` su notifier autoDispose, il `catch (e)` largo del ripristino «artista diverso» (con stack), regola del cricchetto per `unawaited`.
  - Passi: 1) un helper `fireAndLog(future, label)` oppure `catchError` esplicito; 2) `try { unawaited(f()) } catch` sostituito; 3) guardia `ref.mounted`; 4) il cricchetto accetta solo `unawaited` con gestore.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/architecture/ratchet_test.dart test/services/audio test/providers` + `flutter analyze`
  - Fatto quando: eccezioni del cricchetto per `unawaited` ridotte a zero nei file toccati.
- [x] 194.3 «Scarica» e import onesti (F-1101, F-1102, F-1103)
  - File: azione «Scarica» di massa e di riga (`add()` che restituisce l'esito), `playlist_import_service.dart` (crash del ciclo d'import: l'import non resta «in corso» per sempre), snackbar con l'esito reale, ARB (6 lingue), test `test/ui/download_feedback_test.dart`, `test/services/import/import_loop_crash_test.dart`.
  - Passi: 1) «N brani aggiunti» solo dopo il salvataggio; 2) salvataggio fallito → messaggio con azione; 3) il ciclo d'import ripartito o l'import marcato fallito con «Riprova».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/download_feedback_test.dart test/services/import/import_loop_crash_test.dart test/services/import/playlist_import_service_test.dart` + `flutter analyze`
  - Fatto quando: nessun «aggiunti» prima del salvataggio; import mai fermo senza stato.
- [x] 194.4 Jam, offerte, Continua, Android Auto, riproduzione online (F-1106, F-1107, F-1108, F-1110, F-1111, F-1113)
  - File: comandi dell'ospite Jam in rete (errore di rete ≠ «non trovato», con messaggio visibile), offerta di playlist ricevuta che non si riesce a scrivere (non «fatta»), «Annulla» di continue-here e rimetti-a-posto del timeout, tocco su un risultato online senza riga di registro (messaggio), `playFromMediaId` (stato d'errore per l'auto), pausa locale all'avvio di una Jam (livello `w`), test mirati per ognuno.
  - Passi: 1) un test che riproduce ciascun fallimento; 2) esito tipizzato; 3) testo ARB con l'azione («Riprova», «Apri il registro»).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam test/services/share test/providers/continue_providers_test.dart test/providers/online_playback_test.dart` + `flutter analyze`
  - Fatto quando: ciascun fallimento è visibile all'utente o nel log con la causa.
- [x] 194.5 Persistenza delle impostazioni e dei dispositivi fidati (F-1109)
  - File: `settings_store.dart`, `trusted_devices` store, `JsonFileStore` (se la scrittura fallisce: avviso una volta nell'interfaccia e ritentativo al prossimo cambio).
  - Passi: 1) test con `KeyValueStore` che lancia in scrittura; 2) avviso con azione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/settings_store_test.dart test/services/share/trusted_devices_test.dart` + `flutter analyze`
  - Fatto quando: scrittura fallita → l'interfaccia non mostra un valore che non è salvato.
- [x] 194.6 Documento d'area (F-1100)
  - File: `../architettura/qualita-e-rilascio.md` (regola: ogni errore con `AppLog`, gestore globale, `unawaited` con gestore).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documento allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; `catch` muti = 0 (comando di `misure.md`).

## Tocca a te
Niente.

## Note di deviazione
- 194.2: l'errore per l'auto di `playFromMediaId` si mostra solo se non suona niente e fuori da una Jam; `_publish` lo riporta a idle.
- 194.3: i pulsanti «Scarica» di riga mostrano l'errore senza «Riprova» (solo quello di massa lo ha); `startOnlineDownloads` sta in `lib/ui/widgets/download_bar.dart` per il limite di dimensione.
- 194.4: `JamError.unreachable` vale solo per l'ospite in rete locale; l'ospite a distanza risponde ancora `notFound` ai propri errori di collegamento.
- 194.5: il valore a schermo non torna indietro: l'avviso dice che non è salvato.
