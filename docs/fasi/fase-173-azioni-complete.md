# Fase 173 — Azioni complete

## Obiettivo
Le stesse azioni in ogni posto: i risultati online hanno preferito, album, dettagli e condividi; la selezione dei brani in streaming (e mista) ha preferiti,
condividi, playlist e coda; l'elenco delle playlist ha «Rinomina» ed «Elimina»; eliminare una playlist (anche intelligente) non chiede conferma e si
annulla per 10 s. Restano fuori: nuove azioni per i brani locali, «Annulla» per altre cancellazioni. Idee I-01, I-07, I-06, I-05.

## Riferimenti
Requisiti R-298…R-314 in `../feature/feature-azioni-complete.md`. Decisioni del kickoff del 30/11 in `../decisioni.md` (numerate al commit):
D-781 («Preferito» su un brano online non salvato), D-782 (Azioni nuove per brani online e in streaming), D-783 (Menu dell'elenco playlist),
D-784 (Eliminare una playlist), D-785 (Dettagli di I-07 e I-05), D-802 (Architettura dei pacchetti A-E). Architettura:
`../architettura/ui-e-design.md` § «Azioni complete (I-01, I-07, I-06, I-05) — progetto». Rischi R100…R105 in `../99-rischi-e-fallback.md`
(più R77 sugli id negativi). Nessuna migrazione del DB, nessuna chiave di impostazioni nuova, nessuna rotta nuova.
Codice: `onlineResultActions` / `onlineTrackActions` / `_shareAction` (`lib/ui/widgets/track_actions.dart`), `bulkActions` (`lib/ui/widgets/bulk_actions.dart`),
`selection_bar.dart`, `showUndoSnack` (`lib/ui/widgets/confirm.dart`), `showPlaylistMenu` (`lib/ui/screens/playlists/playlists_screen.dart`),
eliminazione in `playlist_detail_screen.dart` e `lib/ui/screens/smart/`, `PlaylistRepository.delete`, `SmartPlaylistRepository.delete`,
`SyncTombstoneRepository`, `TrackOps` (`lib/providers/track_ops.dart`), `LibraryAdd.saveStreamNow`, `hidden_playlists.dart`.

## Task
- [ ] 173.1 Eliminazione in attesa: provider in memoria e durata dell'avviso
  - File: `lib/ui/widgets/confirm.dart` (`showUndoSnack` con parametro `duration`, di serie 3 s come oggi), nuovo `lib/providers/playlist_delete_providers.dart`
    (`PlaylistRef(kind: normal|smart, id)`, `pendingPlaylistDeletesProvider`: `Notifier` non autoDispose, `request(ref)`, `undo(ref)`, `Timer` da 10 s con orologio
    iniettabile, alla scadenza `PlaylistRepository.delete` / `SmartPlaylistRepository.delete` e la pulizia delle impostazioni di `playlist_detail_screen.dart`),
    test nuovi `test/providers/playlist_delete_providers_test.dart` e, per la sync, `test/providers/share_hub_playlist_test.dart` (caso aggiunto).
  - Passi: 1) `request` non scrive nel DB (R101); 2) `undo` toglie la voce e ferma il timer; 3) allo scadere un solo `delete`, che scrive il tombstone come oggi;
    4) due richieste su playlist diverse indipendenti; 5) `showUndoSnack` con durata 10 s usato solo qui, gli altri chiamanti invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/playlist_delete_providers_test.dart test/providers/share_hub_playlist_test.dart` + `flutter analyze`
  - Fatto quando: test verdi con `fake_async`: richiesta + 10 s → riga cancellata e tombstone scritto; richiesta + «annulla» → nessun tombstone e riga identica (R-311, R-312);
    container eliminato prima dei 10 s → riga ancora nel DB (R-310, R105); i test esistenti di `showUndoSnack` passano senza modifiche.
- [ ] 173.2 Eliminare senza conferma dalla pagina e filtro nei provider
  - File: `playlist_detail_screen.dart` (elimina → `request` + `Navigator.pop`, avviso «Playlist eliminata · Annulla» sull'elenco), schermata della playlist intelligente
    in `lib/ui/screens/smart/`, `playlistsProvider` e `smartPlaylistsProvider` (o un provider sopra di loro usato da elenco, foglio «Aggiungi», ricerca e Home),
    test nuovo `test/ui/playlist_delete_undo_test.dart`, `test/ui/playlist_picker_test.dart`.
  - Passi: 1) nessun dialogo di conferma; 2) il filtro sta nei provider, non nelle pagine (R102); 3) l'avviso si annuncia con `SemanticsService.announce` (D-541);
    4) «Annulla» riporta la playlist con brani nell'ordine, cuore, ordinamento e casuale salvati, regole e interruttore dei brani simili, stesso `uuid` (confronto riga per riga).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/playlist_delete_undo_test.dart test/ui/playlist_picker_test.dart test/ui/playlist_shuffle_delete_test.dart test/ui/smart_playlists_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: elimina → playlist assente dall'elenco e dal foglio «Aggiungi», avviso visibile; 10 s → avviso sparito e riga cancellata; playlist di 20 brani
    con cuore, ordinamento e casuale → elimina e annulla → tutto identico; intelligente con regole → regole identiche (R-310, R-311); `playlist_shuffle_delete_test.dart` aggiornato solo dove testava il dialogo.
- [ ] 173.3 Menu dell'elenco playlist
  - File: `lib/ui/screens/playlists/playlists_screen.dart` (`showPlaylistMenu`: «Rinomina» ed «Elimina» per normali e intelligenti; pressione lunga e ⋮ sul telefono, tasto destro sul desktop),
    `playlist_dialogs.dart` (dialogo di rinomina condiviso con la pagina della playlist), test `test/ui/playlists_screen_test.dart` e `test/ui/context_menu_test.dart`.
  - Passi: 1) foglio, non `showMenu` (`architecture_test`); 2) «Rinomina» riusa dialogo e regole della pagina (nome vuoto non salvato); 3) «Elimina» in rosso (D-157) che chiama `request` di 173.1;
    4) le playlist nascoste di «Scarica album» non compaiono.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/playlists_screen_test.dart test/ui/context_menu_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: pressione lunga e tasto destro aprono il menu con le due voci per una normale e per un'intelligente (R-307); nome nuovo visibile nell'elenco, nome vuoto non salvato (R-308);
    voce in rosso e tocco con lo stesso esito di R-310 (R-309).
- [ ] 173.4 Menu dei risultati online
  - File: `lib/ui/widgets/track_actions.dart` (`onlineResultActions`: «Preferito», «Vai all'album» solo con `YtResult.albumId`, «Dettagli», «Condividi» = `_shareAction`),
    `lib/providers/track_ops.dart` (`TrackOps.favoriteOnline(YtResult)`: `LibraryAdd.saveStreamNow` poi `setFavorite`; se c'è già il file il cuore va alla riga del file), test `test/providers/track_ops_test.dart` e `test/ui/track_actions_test.dart`.
  - Passi: 1) `favoriteOnline` con controllo `downloadIndex.containsOnDisk` (R103); 2) secondo tocco toglie solo il cuore, la riga resta; 3) gli id negativi non arrivano mai a `toggleFavorite`/`setFavorite` (R104, R77);
    4) «Vai all'album» apre la pagina album online (D-70); 5) «Dettagli» apre il foglio dei brani in streaming.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/track_ops_test.dart test/ui/track_actions_test.dart test/ui/online_selection_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: brano online non salvato → riga `kind` 2 con cuore, secondo tocco → cuore tolto e riga ancora salvata, con file già scaricato → cuore alla riga del file senza seconda riga (R-298);
    voce album presente solo con album e tocco apre quell'album (R-299); dettagli con titolo, artista, durata (R-300); condividi = stessa chiamata di `onlineTrackActions` (R-301).
- [ ] 173.5 Selezione dei brani in streaming e mista
  - File: `lib/ui/widgets/bulk_actions.dart` (le voci preferiti, condividi, playlist, coda valgono per ogni selezione; «scarica» filtra i soli `kind` 2), `lib/ui/widgets/selection_bar.dart` (cuore nella barra),
    test `test/ui/selection_bar_test.dart`, `test/ui/selection_lists_test.dart`, `test/providers/selection_test.dart`.
  - Passi: 1) preferiti con `setFavoriteMany` e voce «Togli» se tutti hanno il cuore; 2) condividi con `shareTracks(SharedKind.playlist)`, ordine della lista; 3) `pickPlaylist` e coda come per i locali, ordine della lista;
    4) i rami dei brani locali non si toccano, le voci nuove si aggiungono al gruppo comune (R100).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/selection_bar_test.dart test/ui/selection_lists_test.dart test/ui/selection_characterization_test.dart test/ui/track_actions_test.dart test/providers/selection_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: 3 streaming senza cuore → tutti col cuore, tutti col cuore → voce «Togli» e cuori tolti, icona nella barra (R-302); selezione di 3 → una condivisione con i 3 nell'ordine (R-303);
    in fondo alla playlist scelta nell'ordine (R-304); in coda nell'ordine, nel blocco «in coda» (R-305); 2 locali + 2 streaming → le quattro voci applicate ai 4 e «scarica» solo ai 2 (R-306).
- [ ] 173.6 Testi, accessibilità e guardia sui brani locali
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt) per le voci nuove e l'avviso, etichette semantiche delle voci (menu playlist, risultati online, barra), test `test/ui/talkback_labels_test.dart`, `test/ui/accessibility_characterization_test.dart`.
  - Passi: 1) chiavi in sei lingue, `flutter gen-l10n` senza diff; 2) etichette per TalkBack sulle voci nuove e annuncio dell'avviso; 3) esecuzione dei test di oggi su `track_actions` e `bulk_actions` senza modificarne i casi dei brani locali.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/ui/accessibility_characterization_test.dart test/ui/track_actions_test.dart test/ui/selection_characterization_test.dart test/ui/no_separator_literals_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: chiavi presenti in tutte e sei le lingue e semantiche verificate (R-313); `git diff` dei test dei brani locali senza modifiche ai casi esistenti e tutti verdi (R-314, R100).
- [ ] 173.7 Documento d'area e spunte
  - File: `../architettura/ui-e-design.md` (la sezione «Azioni complete … — progetto» diventa «Azioni complete» con ciò che è stato costruito: nomi veri dei file, durata dell'avviso, provider), `../feature/feature-azioni-complete.md` (colonna «Fase» = 173), `../decisioni.md` solo se un punto è cambiato.
  - Passi: 1) togliere il «progetto» e riscrivere al passato; 2) scrivere il numero 173 in ogni riga R-298…R-314; 3) controllare i link (`check_docs_links`).
  - Comando mirato: `python3 scripts/check_docs_links.py` (o l'equivalente usato dalla CI) + `flutter analyze`
  - Fatto quando: il documento d'area descrive il codice vero (nessun «progetto» né «scelta aperta» residui per questa feature) e ogni R-298…R-314 ha la fase 173.

## Criteri di fine fase
- Tutti i test mirati sopra verdi e CI verde (suite completa).
- R-298…R-314 coperti da almeno un task; nessun tombstone scritto prima dei 10 s.

## Tocca a te
Provare a mano su telefono e desktop il gesto «elimina → Annulla» e il menu dell'elenco playlist; decidere se i 10 s ti vanno bene (R105: se la playlist che ricompare dopo la chiusura dell'app ti dà fastidio, serve una decisione nuova).

## Note di deviazione
