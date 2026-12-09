# Fase 207 — Provider: player, shuffle, Jam e stato

## Obiettivo
Chiudere il ciclo `player_providers ↔ shuffle_plus_providers` e portare sotto 600 righe i provider giganti (`player_providers`, `jam_providers`, `continue_providers`, `move_providers`, `shuffle_plus_providers`): modelli e porte separati dai controller, `PlayFromSearch` e `SimilarSession` estratti, repository costruiti nel grafo dei provider, unioni etichettate come `sealed` (`LibraryEntry`, `ActivityRef`), stati fase-più-nullable con costruttori per fase. Nessun cambio di comportamento.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.3 d) (taglio in 4 passi), §1.5 (F-1206, F-1207, F-1208, F-1212), §1.6, §1.7.5; `../refactor/audit-completo/rete.md` §2 D (33). Closes F-206 (F-209 unito), F-211, F-1206, F-1207, F-1208, F-1212, F-216, F-219, F-221.
Decisioni: D-859 «Refactor «audit-completo»: quanto osare».
Codice: `lib/providers/{player_providers,shuffle_plus_providers,jam_providers,continue_providers,move_providers}.dart`, `library_entries.dart`, `activity_*`, `DownloadItem`, `MoveState`, `JamUiState`, `SmartSearchState`; provider senza test (`ops`). Area: `../architettura/00-panoramica.md`, `../architettura/riproduzione-e-coda.md`.

## Task
- [x] 207.1 Taglio del ciclo player/shuffle (F-206)
  - File: nuovi `providers/player_streams.dart` (provider di aggancio, `PlayContext`/`playContextProvider`, ~20 `StreamProvider`), `providers/list_shuffle_providers.dart` (`ShuffleMode`, `ListShuffle`, `listShuffleProvider`, `listKeyOf`, `libraryListKey`, `libraryMatchIdProvider`); `listPlayingProvider` in `player_providers`.
  - Passi: 4 passi della direzione §1.3 d, un commit ciascuno con `export` temporaneo; test «`listPlayingProvider` segue `queueChanges`» (181.7).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/architecture/ratchet_test.dart` + `dart run tool/import_cycles.dart` + `flutter analyze`
  - Fatto quando: nessun ciclo fra i due file.
- [x] 207.2 `PlayerController` sotto 600 (F-206)
  - File: nuovi `player_controller.dart`, `play_from_search.dart` (`playFromSearch` 76 righe), `similar_session.dart` (`SimilarSession`/`similarFill`).
  - Passi: Extract Class uno per commit; `player_controller_flows_characterization_test` verde.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/player_controller_flows_characterization_test.dart test/providers/play_from_search_test.dart test/providers` + `flutter analyze`
  - Fatto quando: `player_providers.dart` ≤ 600.
- [x] 207.3 Provider Jam, Continua, Trasloco (F-211)
  - File: `jam_providers.dart` 1081, `continue_providers.dart` 877 (`sendTo` a passi), `move_providers.dart` 657: modelli e porte in `*_models.dart`, controller separati; `shuffle_plus_providers` 607 (dopo 207.1).
  - Passi: un file per commit; test `jam_*`, `continue_*`, `move_*`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/jam` + `flutter analyze`
  - Fatto quando: tutti ≤ 600; ratchet aggiornato.
- [x] 207.4 Unioni `sealed` e stati con costruttori per fase (F-1206, F-1207, F-1208, F-1212)
  - File: `sealed class LibraryEntry` (`PlaylistEntry`, `SmartEntry`, `AlbumEntry`, `ArtistEntry`), `sealed class ActivityRef` (`DownloadRef`, `ImportRef`, `TransferRef`, `PodcastDownloadRef`) + `enum ActivityStatus`, costruttori espliciti per stato di `DownloadItem`, costruttori per fase in `SmartSearchState` (`MoveState` e `JamUiState` tengono `copyWith`).
  - Passi: modelli solo in memoria; `switch` esaustivi, via i `!`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/ui/activity_test.dart test/ui/library_screen_test.dart` + `flutter analyze`
  - Fatto quando: nessun `ref as X` o `Object?` sul tipo di attività.
- [x] 207.5 Repository nel grafo e provider senza test (F-219, F-216, F-221)
  - File: repository costruiti ad hoc fuori dal grafo → provider; `test/providers/` per i provider/ops senza test (elenco in `analisi.md` F-216); i 10 notifier che copiano un valore di preferenza (`build() => ref.read(settingsStoreProvider).re…`) leggono da `settingsProvider.select`.
  - Passi: un gruppo per commit.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers` + `flutter analyze`
  - Fatto quando: nessun repository costruito fuori dal grafo; ogni provider/ops ha almeno un test.
- [x] 207.6 Documento d'area (F-206, F-211)
  - File: `../architettura/00-panoramica.md` (provider: mappa dei file).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; cicli = 0.

## Tocca a te
Niente.

## Note di deviazione
- `ActivityStatus` è un getter derivato dai flag booleani, che restano nei dati (nessun cambio al formato né ai test dell'attività).
- `SmartSearchState` ha solo il costruttore `failed` (cricchetto sulla dimensione dei file); le altre fasi restano con il costruttore base.
- `DownloadItem`: le transizioni per stato (`queued`, `downloading`, ...) azzerano errore e ritardo di nuovo tentativo quando l'elemento torna in coda o parte, l'errore quando finisce (`done`) e il ritardo quando fallisce (`failed`); il progresso resta quello di prima.
- 207.5, F-221: i sei notifier che copiano una preferenza (`jamBrokers`, `jamAutoAcceptFriends`, `jamNearbyScan`, `checkUpdatesOnStart`, `daylistConfig`, `moodTable`) leggono chiavi del `SettingsStore` che non fanno parte di `AppSettings`: `settingsProvider.select` non le vede. Restano come sono; `BackupOps` li invalida già dopo l'unione di un backup. Gli altri quattro dell'elenco (exportify, review, second_opinion, `SettingsNotifier`) non copiano più una preferenza o sono il provider delle impostazioni stesso.
- 207.5, F-219: i repository costruiti dentro `services/` e `data/` a partire da un `db` ricevuto (editor, correzioni, backup) restano: non sono raggiungibili dal grafo e non hanno stato.
- 207.5, F-216: `suggestion_log_provider` ha già test indiretti (`genre_mix_provider_test`, `smart_mix_provider_test`); `light_tracks` non esiste più.
