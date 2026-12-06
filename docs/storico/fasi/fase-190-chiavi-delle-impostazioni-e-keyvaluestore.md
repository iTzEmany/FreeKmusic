# Fase 190 — Chiavi delle impostazioni e `KeyValueStore`

## Obiettivo
Una sola fonte per i nomi delle chiavi (`PrefKeys`) e per le loro classi (`kDeviceBoundKeys`, `kIdKeyedKeys`, `kSyncedKeys`, `kRetiredSettingKeys`); un'interfaccia `KeyValueStore` al posto delle `SharedPreferences.getInstance()` sparse in 21 file; `writeSettings` che scrive solo le chiavi cambiate; chiavi delle playlist con un solo tipo `PlaylistRef`; modi salvati come enum; `AppSettings` con invarianti nel tipo. Nessun formato salvato cambia. Il file desktop è della fase 191.

## Riferimenti
**Revisione**: reviewer su opus (dati persistiti).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.4 (`PrefKeys`, `KeyValueStore`, `PlaylistRef`), §1.5 (F-1202…F-1205), §1.7.6 (passi 1-5); `../refactor/audit-completo/rete.md` §3. Closes F-204, F-205, F-602, F-202, F-1202, F-1203, F-1204, F-1205, F-221 (parte).
Decisioni: D-876 «Refactor «audit-completo»: scelte senza alternative vere» (pulizie e unificazioni), D-874 «Funzioni mancanti…»; tenere D-269 (`jam_secret_store` resta fuori).
Codice: `lib/data/settings/settings_store.dart` (133 chiamate con literal), `services/backup/{backup_service,restore_service}.dart`, `services/share/settings_sync.dart:54-63`, `import/import_options.dart:6`, `move_apply.dart:181`, `folder_actions.dart`, `PlaylistRef`. Area: `../architettura/libreria-e-dati.md`.

## Task
- [x] 190.1 `PrefKeys` e un solo elenco di classi (F-204, F-602)
  - File: nuovo `lib/data/settings/pref_keys.dart`, sostituzione dei literal in store, restore, backup, sync, import, move_apply, folder_actions (un file per commit); `kDeviceBoundKeys` unico per backup e sync (aggiunte: `downloadLocation`, `receiveFromLan`, `speakerJam.*`, `widget.*`, `scan_needs_permission`, `radioRefreshedAt`); `test/data/settings_keys_classification_test.dart` (flip: le nuove chiavi legate al dispositivo).
  - Passi: 1) una `const` per chiave; 2) il test elenca tutte le chiavi e obbliga a classificarne ogni nuova; 3) un backup del telefono ripristinato su un altro non porta più le chiavi legate al dispositivo; 4) `move_apply.dart:181` non toglie più `downloadLocation` a mano.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/settings_keys_classification_test.dart test/data/settings_store_test.dart test/services/backup test/services/share/settings_sync_test.dart test/services/share/move_apply_test.dart` + `flutter analyze`
  - Fatto quando: `grep` dei literal delle chiavi fuori da `pref_keys.dart` vuoto; stesso backup di oggi tranne le chiavi aggiunte all'elenco del dispositivo.
- [x] 190.2 `KeyValueStore` e via `SharedPreferences.getInstance()` fuori dallo store (F-205)
  - File: nuovo `lib/data/settings/key_value_store.dart` (sottoinsieme usato + `flush()`; implementazioni `SharedPreferences` e memoria per i test), i 21 file che oggi chiamano `getInstance()` (uno per commit; `jam_secret_store` resta fuori, D-269), `test/ui/architecture_test.dart` / cricchetto (eccezioni accorciate).
  - Passi: 1) interfaccia e implementazioni; 2) lo store la usa; 3) i 21 file migrano uno alla volta, nessuno cambia comportamento; 4) il cricchetto 181.10 lista solo i file ancora da migrare e finisce vuoto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data test/architecture/ratchet_test.dart test/providers` + `flutter analyze`
  - Fatto quando: `grep -rn "SharedPreferences.getInstance" lib` trova solo `data/settings/` (e `jam_secret_store`).
- [x] 190.3 `writeSettings(old, new)` scrive solo le chiavi cambiate (F-202)
  - File: `settings_store.dart` (`writeSettings` ~96 righe, 78 `set` per salvataggio), `test/data/settings_write_count_test.dart` (ribaltato).
  - Passi: 1) confronto campo per campo; 2) i campi invariati non toccano il disco; 3) il giro completo (181.4) resta verde.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/settings_write_count_test.dart test/data/settings_roundtrip_test.dart test/data/settings_store_test.dart` + `flutter analyze`
  - Fatto quando: modificare una voce = un solo `set`; flip del CHAR-DEFECT F-202.
- [x] 190.4 `PlaylistRef` e pulizia alla cancellazione (F-1202)
  - File: `PlaylistRef` (`settingsKey`, `offlineMark`, `parse`, `forgetPlaylist(settings, ref)`), i 7 file con mini-formati (`playlist_detail_screen`, `playlist_delete_providers`, `shuffle_plus_providers`, `selection_providers`, `library_entries`, `smart_playlist_screen`, `offline_providers`, `restore_service`), potatura all'avvio dei segni senza playlist, `test/data/offline_marks_orphans_test.dart` (ribaltato).
  - Passi: 1) stringhe salvate identiche (`'<id>'`, `'smart:<id>'`, `'s:<id>'`, `'p:<uuid>'`); 2) cancellare una playlist ripulisce ordinamenti, casuale, segni Offline; 3) potatura all'avvio.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/offline_marks_orphans_test.dart test/providers/playlist_delete_test.dart test/providers/offline_providers_test.dart` + `flutter analyze`
  - Fatto quando: nessun segno orfano dopo la cancellazione (flip del test).
- [x] 190.5 Modi come enum e invarianti di `AppSettings` (F-1203, F-1204, F-1205, F-221)
  - File: enum per `offlineLists`, `podcastEpisodeOrder`, valori di `playlistShuffles` letti con `values.asNameMap()` (valore sconosciuto scartato con `AppLog.w`); `AppSettings.copyWith(clearX: true)` e `writeSettings` che rimuove `libraryGridChosen`; `AppSettings._normalized()` usato da lettura e `copyWith`; `MatchThresholds` dentro `AppSettings` e clampato; i 10 notifier che copiano un valore (F-221).
  - Passi: 1) i nomi degli enum sono le stringhe salvate oggi (test che li fissa); 2) i quattro lettori e `settings_sync` usano lo stesso tipo; 3) fixture preferenze 1.9.0 letto in un `AppSettings` uguale.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/settings_prefs_fixture_test.dart test/data/settings_roundtrip_test.dart test/data/settings_store_test.dart test/providers/settings_providers_test.dart` + `flutter analyze`
  - Fatto quando: fixture 1.9.0 invariato; nessun copyWith che non può riportare a null i tri-stati.
- [x] 190.6 Documento d'area (F-204, F-205, F-602)
  - File: `../architettura/libreria-e-dati.md` (§ impostazioni: PrefKeys, KeyValueStore, classi di chiavi).
  - Passi: allineare; `check_docs_links`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documento allineato.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; fixture `1.9.0.json` e backup `v28` verdi senza modifiche.

## Tocca a te
Niente.

## Note di deviazione
- 190.2: `KeyValueStore` sta solo dietro `SettingsStore`. Gli altri servizi (backup, ripristino, trasloco, widget, ecc.) ricevono ancora `SharedPreferences`, aperte solo da `openSharedPreferences` in `data/settings` (D-943): passarli all'interfaccia avrebbe cambiato i fixture v28.
- 190.3: il salvataggio scrive una chiave quando cambia, manca o ha il tipo sbagliato. Il primo salvataggio le scrive tutte, come nella 1.9.0, così il backup resta lo stesso; poi solo i cambi. Una chiave di tipo sbagliato vale il predefinito e il salvataggio dopo la ripara.
- 190.5: soglie di somiglianza ricevute dalla sincronizzazione: si applicano solo se già valide, altrimenti si scarta la coppia intera. Valori di enum sconosciuti (da una versione più nuova) restano al salvataggio. `fontScale` e `jamLatencyMs` non hanno un intervallo nell'interfaccia, quindi non sono limitati.
- F-221: nessuna modifica. `BackupOps.merge` invalida già i notifier che copiano una preferenza; il ripristino completo riavvia l'app.
- Restano letterali di chiavi fuori da `PrefKeys` in `mobile_data_migration`, `speaker_monitor`, `widget_bridge`, `radio_prefs`, `deezer_gw_client`, `settings_providers`, e i mini-formati `a:`/`s:` in `album_detail_screen` e `restore_service`: da spostare quando si toccano quei file (fasi 191, 193, 208).
