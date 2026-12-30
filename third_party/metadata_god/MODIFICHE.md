# Modifiche a metadata_god

Base: `metadata_god` 1.1.0 (pub.dev). Collegata in `pubspec.yaml` con `path: third_party/metadata_god`.
Il controllo `scripts/check_forks.sh` fallisce se un file diverso dalla base non compare qui in un elenco puntato (`- `percorso`: perché`) tra apici inversi
(una voce che finisce con `/` copre la cartella). Artefatti (`target/`, `build/`, `.dart_tool/`) ignorati.

## Patch alla base (Gradle 9 e versioni fissate)
- `cargokit/gradle/plugin.gradle`: `project.exec` sostituito da `ExecOperations` iniettato (rimosso in Gradle 9). Patch in `docs/patches/metadata_god-gradle9.patch`.
- `cargokit/gradle/plugin.gradle`: `compileSdkVersion` letto solo nella parte intera (AGP 9.1.1, richiesto da Flutter 3.50.2, lo dà come `android-37.0`; fase 197).
- `pubspec.yaml`: `flutter_rust_bridge` fissato a `2.11.1` (era `^2.11.1`), vedi `docs/patches/metadata_god-frb-pin.patch`.
- `android/build.gradle`: `compileSdkVersion` 33 -> 37 (parte della patch Gradle 9).
- `Cargo.lock`: lock aggiornato alle dipendenze Rust sotto.
- `.gitignore`: ignora `target/`.

## Funzioni aggiunte (fase 69: riconoscimento del brano)
- `rust/Cargo.toml`: crate-type con `lib` (per i test Rust); aggiunte `rusty-chromaprint` e `symphonia` (solo mp3, aac, isomp4, flac, vorbis, ogg, wav, pcm).
- `rust/src/api/fingerprint.rs`, `rust/src/api/ids.rs`: impronta chromaprint e lettura degli ID (MusicBrainz ecc.) dai tag.
- `rust/src/api/api.rs`, `rust/src/api/mod.rs`: esposizione delle nuove funzioni all'API.
- `rust/src/frb_generated.rs`, `lib/src/rust/frb_generated.dart`, `lib/src/rust/frb_generated.io.dart`, `lib/src/rust/frb_generated.web.dart`: rigenerati da flutter_rust_bridge.
- `lib/src/rust/api/api.dart`, `lib/src/rust/api/fingerprint.dart`, `lib/src/rust/api/ids.dart`: binding Dart delle stesse funzioni.
- `lib/metadata_god.dart`: ri-esporta/usa le API aggiunte.
- `rust/tests/`: test Rust con fixture audio per impronta, ID e spettro.

## Funzioni aggiunte (fase 249: barre di frequenza)
- `rust/src/api/spectrum.rs`, `lib/src/rust/api/spectrum.dart`: livelli per banda nel tempo (FFT scritta a mano) e binding Dart.

## Funzioni aggiunte (fase 281: misura di ritmo, intensità e lingua)
- `rust/src/api/traits.rs`, `lib/src/rust/api/traits.dart`: `measure` (BPM e intensità, decodifica comune con `spectrum.rs`) e `languages` (dipendenza `whatlang`).

## Tolto rispetto alla base
- `example/`, `test/`, `test_driver/`: non servono nella copia.

## Come riallineare a un aggiornamento
1. Copiare la nuova versione da `~/.pub-cache/hosted/pub.dev/metadata_god-<versione>` sopra questa cartella, tenendo `rust/src/api/{fingerprint,ids,spectrum,traits}.rs`, `rust/tests/` e questo file.
2. Rifare le patch sopra (le due in `docs/patches/`, le dipendenze Rust, i moduli in `mod.rs`/`api.rs`), rigenerare con flutter_rust_bridge.
3. Aggiornare la riga `Base:` e lanciare `bash scripts/check_forks.sh`. Se upstream ha già la patch Gradle 9, toglierla da qui.
