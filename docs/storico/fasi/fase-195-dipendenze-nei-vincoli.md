# Fase 195 — Dipendenze entro i vincoli attuali

## Obiettivo
Aggiornare ciò che si può senza cambiare lo stack: via `cupertino_icons`, `flutter pub upgrade` dentro i vincoli (drift+drift_dev+build_runner insieme, sqlite3, archive, riverpod, file_picker, mobile_scanner, patch), `google_mlkit_translation ^1.0.3`, ricette flatpak sincronizzate con `pubspec`, avvisi di licenza delle native incluse, routine di confronto dei fork in `third_party/`. Restano fuori: `basic_utils` (196) e Flutter 3.50 (197).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §3.1-3.2 (D1, D2), §3.4 (fork, `scripts/check_forks.sh`). Closes F-852, F-850 (parte), F-854, F-858, F-857, F-856.
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (via `cupertino_icons`, avvisi di licenza), D-860 «Refactor «audit-completo»: cosa non si tocca» (nessun pacchetto nuovo).
Codice: `pubspec.yaml`, `third_party/{audio_service,metadata_god}/`, `.github/workflows/deps.yml` (si modifica nel worktree principale), `packaging/flatpak*`, schermata Licenze. Area: `../architettura/00-panoramica.md`, `../architettura/qualita-e-rilascio.md`.

## Task
- [x] 195.1 D1: via `cupertino_icons` e `pub upgrade` nei vincoli (F-852, F-850)
  - File: `pubspec.yaml`, `pubspec.lock`, `app_database.g.dart` (rigenerato), CHANGELOG letti nel PR.
  - Passi: 1) togliere `cupertino_icons`; 2) `flutter pub upgrade` dentro i vincoli; 3) `dart run build_runner build --delete-conflicting-outputs` e guardare il diff di `app_database.g.dart` (`QueryRow.data` ora in sola lettura: cercare scritture); 4) controllare i `catch` su `StateError` vicino a `.future` (Riverpod 3.5: `ProviderDisposedException`, es. `jam_bridge_host.dart:647`); 5) `archive` 4.7: restore e import Exportify; 6) `file_picker` 13.4: `getDirectoryPath` deprecato, due usi con `// ignore: deprecated_member_use` e commento `shortcut:`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/services/backup test/services/import test/providers` + `flutter analyze`
  - Fatto quando: analyze pulito, test mirati verdi, `pub outdated` senza advisory.
- [x] 195.2 D2: `google_mlkit_translation ^1.0.3` (F-850)
  - File: `pubspec.yaml`, servizio di traduzione.
  - Passi: 1) cambio di vincolo; 2) APK `full` compilato; 3) job iOS di prova in CI.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/lyrics` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: APK compilato; traduzione dei testi invariata nei test.
- [x] 195.3 Pacchetti «forse stantii» e ricette (F-854, F-858)
  - File: `pubspec.yaml`, `packaging/flatpak/*`, ricette per `pubspec`.
  - Passi: 1) verificare su pub.dev data di `qr_flutter` e simili, annotare in `00-panoramica.md`; 2) le ricette flatpak/AppImage coerenti con `pubspec` (la ricetta F-Droid è già fuori, fase 182).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun pacchetto stantio senza nota; ricette allineate.
- [x] 195.4 Avvisi di licenza (F-857)
  - File: schermata Licenze (`LicenseRegistry`), `assets/licenses/` per le native incluse (mpv/libmpv, onnxruntime, yt-dlp, NewPipeExtractor, youtubedl-android, Sodium, ecc.), test `test/ui/licenses_test.dart`.
  - Passi: 1) elenco delle native da attribuire (dall'inventario di dipendenze); 2) registrare i testi; 3) il test fallisce se manca una voce.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/licenses_test.dart` + `flutter analyze`
  - Fatto quando: tutte le native incluse compaiono nelle Licenze.
- [x] 195.5 Routine di confronto dei fork (F-856)
  - File: nuovo `scripts/check_forks.sh`, `third_party/metadata_god/MODIFICHE.md` (da creare: riga «Base:», patch e API aggiunte), `third_party/audio_service/MODIFICHE.md`, `.github/workflows/deps.yml`.
  - Passi: 1) per ogni fork: versione base, ultima upstream (`flutter pub outdated --json`), `diff -rq` contro `~/.pub-cache` della base con l'elenco atteso; 2) un file cambiato fuori elenco fa fallire il job; 3) job in avanti: issue «fork da riallineare»; 4) proporre a monte la patch Gradle 9 di `metadata_god` (in «Tocca a te»).
  - Comando mirato: `bash scripts/check_forks.sh`
  - Fatto quando: lo script è verde oggi (diff = elenco atteso).
- [x] 195.6 Documento d'area (F-852, F-857, F-856)
  - File: `../architettura/00-panoramica.md` (tabella dei pacchetti diretti con una riga di scopo; senza `basic_utils` dopo 196), `../architettura/qualita-e-rilascio.md` (routine dei fork).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: tabella completa.

## Criteri di fine fase
- Analyze pulito, test mirati verdi, APK compilato, CI verde.

## Tocca a te
Proporre la patch Gradle 9 di `metadata_god` all'upstream (se vuoi).

## Note di deviazione
- 195.2: il job iOS di prova non è stato lanciato apposta; l'API di `google_mlkit_translation` 1.0.3 usata dal servizio è identica alla 0.15.1 (diff vuoto di `lib/`), APK debug compilato.
- 195.3: ricette flatpak e AppImage già coerenti con `pubspec` (versione letta da `pubspec.yaml`, id `com.freekmusic.player`): nessuna modifica.
- 195.4: fuori dagli avvisi i crate Rust indiretti, `smtc_windows` (solo Windows), Python e QuickJS dentro yt-dlp; libmpv attribuita LGPL-2.1 con nota (dipende dalla build). D-965.
- 195.1: `getDirectoryPath` (file_picker 13.5) e `ProviderContainer.exists` (Riverpod 3.5, solo test) restano con `ignore` e `shortcut:`. D-966.
