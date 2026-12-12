# FreeKmusic (Flutter)

App musicale standalone (nessun backend), uso personale: una codebase Flutter/Dart per Android, Windows, Linux.

## Leggi prima di toccare codice
1. `docs/01-regole-di-lavoro.md`: regole obbligatorie; `docs/CODING_STANDARDS.md`: standard di codice.
2. `docs/00-INDICE.md`, poi `docs/architettura/00-panoramica.md` e il documento d'area della parte che cambi (le «Trappole» sono lì).
3. Il piano in corso: `docs/handoff.md` dice qual è; spunta ogni task finito nel suo file in `docs/fasi/`.
`docs/storico/` è sola lettura.
4. Prima di usare un telefono o avviare l'app con interfaccia grafica: `.claude/pilot.md` § Telefoni e § Regole del progetto.

## Stack
Flutter 3.50 / Dart 3.14. `pubspec.yaml` è l'elenco dei pacchetti: un pacchetto nuovo richiede una riga D-NN in `docs/decisioni.md` e il via dell'utente; cambiare stack = chiedere.
Non ovvio dal codice: i tag si scrivono solo con `SafeTagWriter` (`third_party/metadata_god`); yt-dlp solo nel flavor `full`; la Jam a distanza usa `mqtt_client` + `sodium`; se l'API di un pacchetto non combacia con i documenti, leggi il suo sorgente in `~/.pub-cache`.

## Comandi
Dopo modifiche alle tabelle drift: `dart run build_runner build --delete-conflicting-outputs`. Dopo modifiche agli ARB: `flutter gen-l10n`. Per chiudere un task: `flutter analyze` pulito e test mirati verdi (la suite completa è della CI). Sviluppo desktop: `flutter run -d linux`. Build Windows solo da una macchina Windows.

## Lingua
Interfaccia e documentazione in italiano (ARB it/en/de/es/fr/pt in `lib/l10n/`); codice, nomi e commenti brevi in inglese.

## Regole d'oro
- Ogni errore si registra con `AppLog` (mai `catch (_) {}` muto).
- I/O, DB lunghi e rete lavorano fuori dal thread UI.
- Git: ramo da `origin/master`, PR in auto-merge (squash), mai commit diretti; `master` è protetto e richiede il check «Analyze and test».
- Il lavoro tocca solo la radice del repo.

## Lavoro autonomo
`/pilot` (profilo `.claude/pilot.md`) esegue un piano; `/refactor` valuta e ristruttura; `/kickoff` apre una feature. Li lancia l'utente.
