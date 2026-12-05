# Fase 182 — Funzioni tolte e chiavi ritirate

## Obiettivo
Togliere ciò che le scelte hanno deciso di non tenere, prima di lavorare sul codice che sparirà: opzione «Scarica i brani da Shazam», carta Exportify in Home con pagina dell'onboarding e promemoria, ricetta F-Droid, `shufflePlus` dalla sincronizzazione; sistemare «Sul dispositivo». Nasce l'elenco `kRetiredSettingKeys` potato a ogni avvio (anche dopo un ripristino): un backup 1.9.0 con una chiave ritirata resta leggibile. Restano fuori: Cassa (fase 184) e schermate nuove.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (mappa prima → dopo, chiavi tenute/ritirate, ambiguità A1), `../refactor/audit-completo/rete.md` §5 (flip voluti) e §6 (test da cancellare con la funzione). Closes F-1000, F-1001, F-1003, F-1004, F-1005, F-1008, F-1014.
Decisioni: D-853 «Sul dispositivo» (F-1000), D-854 «Jam a distanza MQTT (F-1001)», D-857 «Auto (F-1004)», D-856 «Exportify/Spotify (F-1003)», D-884 «Promemoria di Exportify (F-1003)», D-858 «F-Droid (F-1005)», D-867 «Scarica i brani da Shazam» (F-1008).
Area: `../architettura/online.md`, `../architettura/sync-backup-jam.md`, `../architettura/qualita-e-rilascio.md`. Il codice di un test cancellato esce con il commit che toglie la funzione, mai prima.

## Task
- [x] 182.1 `kRetiredSettingKeys` e potatura all'avvio (F-1008, F-1003)
  - File: `lib/services/backup/backup_service.dart` (accanto a `kDeviceBoundKeys`), `lib/data/settings/settings_store.dart`, `lib/main.dart`, test nuovo `test/data/retired_keys_test.dart`.
  - Passi: 1) elenco `kRetiredSettingKeys` (parte vuota o con `shazamAutoDownload`); 2) potatura a ogni avvio e dopo un ripristino/trasloco, loggata con `AppLog`; 3) il test classificazione (181.4) conosce la classe «ritirata»; 4) un test per chiave: «un backup 1.9.0 con la chiave si ripristina senza errore e la chiave viene potata».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/retired_keys_test.dart test/data/settings_keys_classification_test.dart test/services/backup` + `flutter analyze`
  - Fatto quando: backup 1.9.0 con chiave ritirata → ripristino senza errori e chiave assente dopo il riavvio.
- [x] 182.2 Via «Scarica i brani da Shazam» (F-1008)
  - File: impostazioni Shazam (pagina Online), `lib/services/recognition/` e provider che leggono `shazamAutoDownload`, ARB (6 lingue), `test/ui/shazam_auto_download_characterization_test.dart` (ribaltato) e i test ui/providers sull'opzione (cancellati).
  - Passi: 1) togliere interruttore e ramo morto; 2) `shazamAutoDownload` in `kRetiredSettingKeys`; 3) i brani restano nella playlist «Da Shazam» (`shazamPlaylistUuid` tenuta); 4) voce in `whatsNew` (6 lingue): «Shazam non scarica più da solo».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/shazam_auto_download_characterization_test.dart test/data/retired_keys_test.dart test/l10n/arb_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: l'interruttore non esiste; il CHAR-DEFECT F-1008 è ribaltato nello stesso commit; ARB uguali nelle 6 lingue.
- [x] 182.3 Exportify solo in Impostazioni e nell'import (F-1003)
  - File: `lib/ui/screens/home/exportify_card.dart` e `home_screen.dart:121`, `lib/ui/screens/onboarding/onboarding_pages.dart` (SpotifyPage: 6 → 5 pagine), promemoria (`exportifyRemindDays`, `exportifySnoozeUntil`, `exportifyOpenedAt` in `kRetiredSettingKeys`), ARB, test `ui/exportify_sync_test` (solo la parte promemoria) e `ui/onboarding_test`.
  - Passi: 1) via carta in Home e pagina dell'onboarding; 2) via il promemoria e le tre chiavi; 3) restano `exportifyLastSyncAt`, la schermata di sincronizzazione, il gruppo in Impostazioni e «Importa da Exportify» (FE-079, legge anche gli ZIP); 4) `whatsNew`: «La carta Exportify non compare più in Home».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/exportify_sync_test.dart test/ui/onboarding_test.dart test/ui/home_screen_test.dart test/data/retired_keys_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: onboarding a 5 pagine e Home senza carta; sincronizzazione e import Exportify funzionano ancora (test esistenti verdi).
- [x] 182.4 Via la ricetta F-Droid (F-1005)
  - File: `packaging/fdroid/`, `scripts/fdroid_version.py`, passo in `.github/workflows/ci.yml:79-80` (si modifica nel worktree principale con Edit), `lib/core/app_info.dart` (`kReleaseRepo` non è più un interruttore F-Droid), `lib/providers/update_providers.dart:26-29`.
  - Passi: 1) `git rm` di ricetta e script; 2) togliere il passo CI; 3) `CODECORE_YOUTUBE` (flavor lite) resta; 4) nota in `qualita-e-rilascio.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py` + `~/.claude/scripts/isolate.sh flutter test test/providers/update_providers_test.dart` + `flutter analyze`
  - Fatto quando: `grep -rn fdroid` fuori da `docs/storico` e `decisioni.md` non trova nulla; CI avviabile.
- [x] 182.5 `shufflePlus` fuori dalla sincronizzazione (F-1014)
  - File: `lib/services/share/settings_sync.dart`, `test/services/share/settings_sync_test.dart`, `test/services/share/wire_settings_sync_test.dart`.
  - Passi: 1) togliere `shufflePlus` dalle chiavi sincronizzate (resta `shufflePlusEvery`); 2) la parte nuova ignora il valore in arrivo da una 1.9.0; 3) `shufflePlus` resta in locale.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/settings_sync_test.dart test/services/share/wire_settings_sync_test.dart` + `flutter analyze`
  - Fatto quando: il fixture 1.9.0 con `shufflePlus` si legge senza cambiare il pulsante casuale locale (flip voluto del test classificazione).
- [x] 182.6 «Sul dispositivo» sistemata (F-1000) e chiusura note (F-1001, F-1004)
  - File: `lib/ui/screens/settings/settings_pages.dart:392-417`, `lib/ui/screens/onboarding/onboarding_pages.dart:300-345`, `lib/providers/library_add_providers.dart:31,74`, `lib/ui/widgets/track_actions.dart:298,900`, `lib/ui/screens/youtube/online_results.dart:360-361`, `lib/ui/screens/library/album_detail_screen.dart:229,273-274`, `lib/ui/screens/online/online_song_row.dart:50`; nuovo `test/providers/storage_mode_test.dart`.
  - Passi: 1) un solo punto che decide cosa fa «aggiungi» secondo `storageMode`/`storageModeD665`; i 7 rami lo chiamano; 2) testo chiaro della scelta nelle Impostazioni e nell'onboarding; 3) nessun cambio di chiavi; 4) F-1001 (Jam a distanza) e F-1004 (Android Auto e modalità in auto): **resta**, nessun codice: riga di chiusura in `analisi.md` alla fase 229.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/storage_mode_test.dart test/providers/library_add_providers_test.dart test/ui/onboarding_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: i sette rami non leggono più `storageMode` direttamente (`grep` vuoto fuori dal punto unico); comportamento identico a oggi.
- [x] 182.7 Documenti d'area (F-1003, F-1005, F-1008, F-1014)
  - File: `../architettura/online.md`, `../architettura/sync-backup-jam.md`, `../architettura/qualita-e-rilascio.md`, `../features.md` (FE-082/083 ridotte, FE-102 senza interruttore).
  - Passi: aggiornare ciò che questa fase ha tolto; guida utente `../guida/importazione.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun documento d'area cita le funzioni tolte come attive.

## Criteri di fine fase
- Test mirati verdi, `flutter analyze` pulito, CI verde; backup 1.9.0 (`v28_backup.zip`) ripristinabile.
- `grep -rn "shazamAutoDownload\|exportifyRemindDays\|fdroid" lib scripts .github` vuoto (salvo `kRetiredSettingKeys`).

## Tocca a te
Guardare la Home e l'onboarding sul telefono vero (carta e pagina spariti, tutto il resto al suo posto).

## Note di deviazione
- 182.1: l'elenco nasce vuoto e si riempie in 182.2/182.3 (`shazamAutoDownload`, `exportifyRemindDays`, `exportifySnoozeUntil`, `exportifyOpenedAt`); la potatura sta in `main.dart` e in `applySettingsJson` (copre anche «Unisci» e trasloco), non in `settings_store.dart` (ciclo di import). Nel test di classificazione le chiavi tolte formano la classe «removed».
- 182.2: nessun ramo morto in `lib/services/recognition/`; l'opzione viveva in `shazam_providers.dart` e `download_settings_tiles.dart`. Il test di caratterizzazione è ribaltato e rinominato `test/ui/shazam_no_auto_download_test.dart`.
- 182.2/182.3: «Novità» non è un meccanismo ARB ma `release-notes/<versione>.md` (solo italiano, D-711/D-741): le due righe stanno in `release-notes/1.9.1.md` (rilascio di D-901).
- 182.3: tolto anche il gruppo «Ricordami di sincronizzare» in Impostazioni (terzo posto del promemoria) e `exportify_hints.dart` (solo per la carta). `exportifyLastSyncAt` resta come da specifica, anche se oggi nessuno la legge.
- 182.4: `app_info.dart` e `update_providers.dart` non citavano F-Droid: nessun cambio.
- 182.6: il punto unico è il getter esistente `LibraryAdder.streaming`; `settings_pages.dart` cresce di 5 righe (sottotitolo) prima di scendere a 782 con 182.3; testi dei suggerimenti dell'onboarding riscritti nelle 6 lingue (non rivisti da madrelingua).
- Review (Sonnet high) e scheggia di passo (high): un rilievo alto (etichetta di `shufflePlus` rimasta, test rosso) e due mutanti sopravvissuti (catch della potatura, chiamata in `main.dart`), corretti.
