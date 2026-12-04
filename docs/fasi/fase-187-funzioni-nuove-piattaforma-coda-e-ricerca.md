# Fase 187 — Funzioni nuove: piattaforma, coda e ricerca

## Obiettivo
Podcast aggiornati in background come le uscite; notifiche sul computer; Podcast, Daylist e Offline nell'albero di Android Auto; «Apri con» per i file audio su Android e associazioni dei file nell'installer Windows; «Svuota» della coda che svuota tutto dopo il brano attuale con «Annulla»; risultati della libreria mentre si scrive con riga «Cerca online».

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (F-609, F-608, F-610, F-601, F-711, F-712, ambiguità A3), §2 percorsi 2 e 5, §3 Q5; `../refactor/audit-completo/rete.md` §3 (`search_typing`, `queue_clear`) e §7 (prove solo da dispositivo). Closes F-609, F-608, F-610, F-601 (F-809 unito), F-711, F-712, F-1424.
Decisioni: D-874 «Funzioni mancanti su una piattaforma (F-609, F-607, F-608, F-610, F-601)», D-865 «Svuota» della coda (F-711), D-866 «Ricerca mentre si scrive (F-712)», D-881 «Riga «Cerca online» (F-712)», D-863 «Dati mobili (F-1017)».
**Specifica visiva** (coda e Svuota): `../mockups/audit-completo/now-playing.html` (sezione 1, foglio della coda); foto `../mockups/audit-completo/prima/now-playing-2.png`.
Codice: `lib/services/podcast/`, `lib/services/releases/`, `media_browse_tree.dart:14-26`, `AndroidManifest.xml`, `OpenFiles` (D-736), `installer/*.iss`, `queue_sheet.dart`, `search_screen`. Area: `../architettura/piattaforme.md`, `../architettura/online.md`.
**Pacchetti**: notifiche su Linux con `dbus` (già presente); su Windows **solo se non serve un pacchetto nuovo**: se serve, `/pilot` si ferma e chiede all'utente prima di aggiungerlo (D-860; per un pacchetto nuovo `/pilot` chiede e aggiunge una riga).

## Task
- [ ] 187.1 Podcast in background (F-609)
  - File: `lib/services/podcast/`, lavoro giornaliero accanto alle uscite (`releases`), chiave `podcastsBackground` (default true, legata al dispositivo, non sincronizzata), pagina Online, test `test/services/podcast/podcast_background_test.dart`.
  - Passi: 1) controllo giornaliero che rispetta `mobileData.*`; 2) notifica opzionale di nuovo episodio; 3) `refreshAll` non si ferma al primo errore (anticipa F-1321).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/podcast test/services/releases test/data/settings_keys_classification_test.dart` + `flutter analyze`
  - Fatto quando: test con orologio finto (`fakeAsync`); chiave classificata come legata al dispositivo.
- [ ] 187.2 Notifiche sul computer (F-608)
  - File: servizio di notifiche desktop (Linux via `dbus`), Impostazioni > Online > Nuove uscite, test con `dbus` finto.
  - Passi: 1) Linux: notifica di nuove uscite, import, condivisione; 2) Windows: valutare un'implementazione senza pacchetto nuovo (toast via `smtc_windows`/FFI esistente); **se serve un pacchetto → chiedere all'utente e fermarsi su questo punto**; 3) `releasesNotify` tenuta.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/notifications test/providers/import_notification_test.dart` + `flutter analyze`
  - Fatto quando: notifica Linux provata sotto `dbus-run-session`; esito Windows scritto nelle note.
- [ ] 187.3 Android Auto: Podcast, Daylist, Offline (F-610)
  - File: `lib/services/audio/media_browse_tree.dart` (sei cartelle → nove, `kBrowseLimit`), test `test/services/audio/media_browse_tree_test.dart`.
  - Passi: 1) tre cartelle nuove; 2) niente cambio ai media id; 3) prova adb dell'albero.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/audio/media_browse_tree_test.dart test/services/audio/publish_sequence_characterization_test.dart` + `flutter analyze`
  - Fatto quando: albero con le nove cartelle; sequenza pubblicata invariata.
- [ ] 187.4 «Apri con» (F-601)
  - File: `AndroidManifest.xml` (VIEW `audio/*` instradato su OpenFiles), `installer/*.iss` (associazioni dei file audio), `test/services/open_files_test.dart`, `external_share_test.dart`.
  - Passi: 1) intent VIEW audio su Android; 2) associazioni Windows nell'installer; 3) intent esistenti (SEND, zip/csv/testo) invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/open_files_test.dart test/services/external_share_test.dart` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: APK compilato; da adb `am start -a android.intent.action.VIEW -t audio/mpeg` (file di prova copiato dall'agente) apre l'app (volume 0).
- [ ] 187.5 «Svuota» della coda (F-711, F-1424)
  - File: `lib/ui/screens/now_playing/queue_sheet.dart`, `lib/providers/` (azione di svuotamento con annulla), ARB (6 lingue), `test/ui/queue_clear_characterization_test.dart` (ribaltato).
  - Passi: 1) svuota tutto dopo il brano attuale; 2) snackbar «Coda svuotata» con «Annulla» (`showUndoSnackbar`); 3) conteggi della coda coerenti (brano in riproduzione non contato due volte, duplicati adiacenti spiegati).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/queue_clear_characterization_test.dart test/providers/queue_provider_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: flip del test F-711 nello stesso commit; annulla ripristina la coda.
- [ ] 187.6 Ricerca mentre si scrive (F-712)
  - File: `lib/ui/screens/search/`, `lib/providers/` (debounce breve, query SQL), riga «Cerca online: <testo>», ARB, `test/ui/search_typing_characterization_test.dart` (ribaltato).
  - Passi: 1) risultati della libreria a ogni tasto; 2) la richiesta online parte con Invio o con un tocco sulla riga; nessuna richiesta di rete in più mentre si scrive; 3) campo con nome per TalkBack (F-705 per questo campo).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/search_typing_characterization_test.dart test/ui/search_screen_test.dart test/providers/play_from_search_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: flip del test F-712; zero chiamate di rete mentre si scrive (test con client finto).
- [ ] 187.7 Prove e documenti
  - File: `../architettura/piattaforme.md`, `online.md`, `riproduzione-e-coda.md`, `../features.md` (righe nuove F-601/607/608/609/610), guide `podcast.md`, `ricerca.md`, `player.md`, `nuove-uscite.md`.
  - Passi: 1) Mi A3 (volume 0): albero Android Auto con il controller di prova se disponibile, «Apri con», widget invariati; 2) documenti.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: prove riportate (cosa non provato in «Note di deviazione»).

## Criteri di fine fase
- Test mirati verdi, analyze pulito, APK debug compilato, CI verde.

## Tocca a te
Android Auto in auto vera; installer Windows su un PC Windows; l'eventuale pacchetto per le notifiche Windows.

## Note di deviazione
(vuoto)
