# Fase 227 — Documenti: aree, inventario, registro e indice

## Obiettivo
Documenti allineati al codice finale: `libreria-e-dati.md` a schema v29, `features.md` con le righe unite/nuove, `decisioni.md` con i «Superata da» e l'indice per area, `prossimi-lavori.md` senza registro, fasi 147/148 nello storico, README senza affermazioni stantie, `00-INDICE.md` con le cartelle oggi non indicizzate, una sola fonte per ogni fatto. Il glossario sta solo in `ui-e-design.md`.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §4 (radice di `docs/`, `architettura/`, `guida/`, `feature/`, `fasi/`). Closes F-911, F-1021, F-920 (F-1020 unito), F-921, F-922, F-923, F-917, F-812, F-912.
Decisioni: D-885 «Documenti del refactor» (`13-idee-future.md`, `docs/feature/`, fasi 147/148 e vecchi mockup nello storico). Le righe del refactor sono già numerate (D-851..D-898) e citate per numero; le righe nuove che `/pilot` aggiunge durante le fasi prendono il numero al commit con `commit-task.sh`.
Codice: `scripts/check_docs_links.py` (deve restare verde). Area: tutte le `docs/architettura/*.md`.

## Task
- [ ] 227.1 `libreria-e-dati.md` e documenti d'area (F-911)
  - File: `../architettura/libreria-e-dati.md` (v29: tabelle versioni 26-29, «Tabelle registrate» con `offline_files`, `device_inventories`, `device_tracks`, `track_user_marks`, `not_duplicate_pairs`; Shazam senza `shazamAutoDownload`; tetto dei backup dei tag; regola «nessuna colonna futura NOT NULL senza default»), `online.md`, `sync-backup-jam.md`, `piattaforme.md`, `qualita-e-rilascio.md`, `riproduzione-e-coda.md`, `ui-e-design.md`, `00-panoramica.md` (tabella pacchetti diretti): ultima verifica di ciò che le fasi 181-226 hanno aggiornato.
  - Passi: 1) per ogni documento, controllo affermazione per affermazione contro il codice (nomi di classi, percorsi) con `codegraph explore`; 2) correggere.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessuna affermazione smentita nel campione verificato (elenco nelle note).
- [ ] 227.2 `features.md` (F-1021)
  - File: `../features.md`: FE-235 tolta (= FE-084), FE-043 («Si attiva dal pulsante shuffle»), FE-016 «Controllo libreria», FE-003 «Dispositivi»; FE-015/017/021/023 unite in FE-016; FE-126 in FE-125; FE-172/173/174 in FE-183; FE-195/196 in FE-192; FE-082/083 ridotte; FE-102 senza interruttore; righe nuove per F-601, F-607, F-608, F-609, F-610.
  - Passi: un conteggio finale (righe attese).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: l'inventario riflette il codice.
- [ ] 227.3 `decisioni.md` (F-920)
  - File: `../decisioni.md`: «Superata da» su D-582, D-587, D-584/D-603/D-617, D-616, D-625→D-622, D-630→D-628, D-767 (in parte D-72/D-137/D-369), D-813 (in parte D-779/D-809); D-665 «in parte da D-790» e «Sul dispositivo resta»; D-612 «superata per le installazioni nuove» (backup acceso); D-576 (Shazam) «l'opzione si toglie»; D-720 «in parte da F-607»; la riga della Cassa «unita alle uscite della Jam»; indice per area in cima.
  - Passi: controllare che nessun riferimento `D-?` sia rimasto nei documenti vivi.
  - Comando mirato: `python3 scripts/check_docs_links.py`; `grep -rn "D-? «" docs ':!docs/storico'` vuoto
  - Fatto quando: nessun `D-?` residuo e ogni decisione superata marcata.
- [ ] 227.4 Radice di `docs/`: prossimi lavori, README, indice, storico (F-921, F-922, F-923, F-917, F-812, F-912)
  - File: `../prossimi-lavori.md` (via le 15 voci barrate e le «richieste dell'11/11» già fatte; simboli invece di righe), `../../README.md` (sei lingue; temi «Notte viola, Nero puro, Chiaro con 8 colori d'accento» e «Sistema»; stato vero di AppImage/Flatpak/installer Windows; backup settimanale acceso; Offline), `../00-INDICE.md` (aggiungere `features.md`, `ideas.md`, `refactor/`, `mockups/`, `patches/`, `site/`), `../13-idee-future.md` → `../storico/13-idee-future.md` (link in `ideas.md`), `fase-147-verifica-finale.md` e `fase-148-video-karaoke-nella-jam.md` → `../storico/fasi/` (con le «prove non eseguite» portate in `../handoff.md` «Tocca a te» solo se ancora vere) e righe in `../storico/README.md`, `../fasi/README.md` (dice dove vive il piano corrente), `../feature/*.md` e mockup chiusi → `../storico/feature/` (alla fusione dell'ultima PR che li tocca: dispositivi, offline, Controllo libreria, podcast).
  - Passi: `git mv` per gli spostamenti; `check_docs_links.py` dopo ciascuno.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: `docs/fasi/` contiene solo il README e le fasi del piano in corso; link verdi.
- [ ] 227.5 Una sola fonte per ogni fatto (F-922)
  - File: regole sui telefoni di prova (unica fonte in `.claude/pilot.md`), glossario (solo `ui-e-design.md`), schema v29 (solo `libreria-e-dati.md`), `../handoff.md` (versione schema 29, «Nessuna fase aperta» che nomina il piano corrente).
  - Passi: 1) cercare i fatti duplicati nei documenti; 2) lasciare un rimando.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: ogni fatto citato in più documenti ha una sola fonte e rimandi.

## Criteri di fine fase
- `python3 scripts/check_docs_links.py` verde, CI verde, nessun `D-?` residuo.

## Tocca a te
Rileggere `README.md` e le note di versione.

## Note di deviazione
Campione verificato (227.1, schema reale v29: `kSchemaVersion = 29`; i link rotti a `feature/` ora puntano a `storico/feature/`):
- `libreria-e-dati.md`: 31 tabelle registrate = classe drift (`OfflineFiles`, `DeviceInventories/Tracks`, `TrackUserMarks`, `NotDuplicatePairs` ok), tabella versioni 26-29 ok, tetti backup tag (50/512 MiB Android, 200/2 GiB) ok, regola NOT NULL ok; corretti `shazamAutoDownload` (ritirata, `kRetiredSettingKeys`), `lastPerArea` (ora `recentResumeItems`), percorsi `backup/`, `artist_key_test`.
- `00-panoramica.md`: tabella pacchetti = `pubspec.yaml` (nessuno mancante); corretta la riga su `dart format` (il codice non è a 80 colonne). Percorsi di test e cartelle ok.
- `piattaforme.md`: tolti il filtro della voce (D-624, nel codice non c'è più) e `defaultMusicDir` (è `resolveDefaultFolders`); Kotlin `YtDlpChannel.ensureInit`, `platform.dart` ok.
- `online.md`: `share_card_renderer.dart` è in `lib/ui/share/` (corretto); `ShareCard`, canale yt-dlp ok.
- `sync-backup-jam.md`: `user_data`, `track_resolver`, `backup_db_reader` sono in `lib/data/backup/` (corretto); `collection_sync` ok.
- `riproduzione-e-coda.md`: `rule_online.dart` è in `data/rules/` (corretto); `shuffle_plus_providers`, nota D-624 ok.
- `qualita-e-rilascio.md`: `pr-attendi.sh` non è nel repo (testo reso generico); `sorveglia.sh`, `pulizia-auto.sh`, `build_len.py` ok.
- `ui-e-design.md`: solo il link a `storico/feature/` corretto; i nomi in codice (`ResumeList`, `recentResumeItems`, `NewReleasesBlock`) ok.
Metodo: script che cerca ogni percorso o identificativo tra apici nel repo; i nomi non trovati sono stati controllati a mano.
