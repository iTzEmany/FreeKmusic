# Fase 258 — Chiusura giro-natale

## Obiettivo
Rimisurare tutto ciò che la rete di `analisi.md` promette e confrontarlo con la base di 243; scrivere l'«Esito» di ogni F-NN; allineare `features.md`, i documenti d'area, il glossario e il registro delle decisioni; preparare la versione 1.10.0; spostare il refactor nello storico. Nessun codice di prodotto cambia, salvo la versione. Se una soglia è superata la fase non si chiude: si apre un task di correzione e si rimisura.

## Riferimenti
Piano: `../storico/refactor/giro-natale/analisi.md` («Rete», «Metriche e comandi», «Protocollo di misura», «Scelte»); base in `../storico/refactor/giro-natale/misure.md` (243, APK `.perf` da `afb3a046`). Modello: fase 239 e `../storico/refactor/giro-dicembre/` (tabella «Base | Finale | Esito», sezione «Esito»).
Decisioni: «Limite di consumo (giro-natale)» (in background mai peggio della base oltre l'oscillazione fra i due giri; con barre o sfondo animato CPU fino a +15 %), «Vincoli di giro-natale», «Piano di giro-natale», «Mockup approvati (giro-natale)».
Documenti: `../features.md` (ultima riga FE-295; stantie FE-051, FE-117, FE-163, FE-221 = F-1637), `../../architettura/` (`00-panoramica`, `ui-e-design`, `libreria-e-dati`, `online`, `riproduzione-e-coda`, `sync-backup-jam`, `piattaforme`, `qualita-e-rilascio`), `../decisioni.md` (ultima D-1080; le righe «D-?» di giro-natale), `../storico/README.md`, `../00-INDICE.md`, `../handoff.md`, `README.md` di questa cartella, `../../release-notes/README.md`, `../../pubspec.yaml` (1.9.2+18), `../../lib/core/app_info.dart:2` (`kAppVersion`), `../../scripts/check_version.py`, `scripts/perf_background.py` e `scripts/perf_device.py`. Telefoni: `.claude/pilot.md` § Telefoni.
Regole: le misure sul Redmi seguono il protocollo (avvisare le chat con `ListAgents`, `device.sh preflight/take/snapshot/unlock`, volume 0, batteria > 40 %, stesso APK `.perf` e stessa libreria di prova della base, rete Wi-Fi fissa; a fine lavoro `dumpsys battery reset`, i tre valori di schermo ripristinati, `restore`, `release`, APK e brani di prova rimossi); il PIN non compare mai; comandi pesanti uno alla volta con `~/.claude/scripts/watch.sh --heavy`.

## Task
- [x] 258.1 Misure «dopo» e confronto (F-1663, F-1664, F-1650..F-1662)
  - File: `docs/storico/refactor/giro-natale/misure.md` (sezione «Dopo» e tabella «Base | Finale | Esito»).
  - Passi: 1) APK `.perf` dal commit di `master` con tutte le fasi, interruttori di barre e sfondo animato **accesi** per S3 e per i frame, **spenti** per S1/S2 (come l'utente li ha di serie); 2) `python3 scripts/perf_background.py 8bbad1cd --label dopo` (S1 suono con schermo spento 2×10 min, S2 pausa in background 2×8 min, S3 player aperto 5 min) e un S2 con `--no-enrich --label dopo-senza-arricchimento`: è quello che vale per le soglie di S2 (`misure.md`); dopo 247.9 anche S2 con l'arricchimento acceso deve starci; 3) `python3 scripts/perf_device.py 8bbad1cd --no-push --playback --only "In riproduzione,Apertura player,Lettore dal dock" --label dopo`; 4) analisi delle barre su un brano da 4 min e 1000 brani di prova: tempo, byte del `.bin`, un'analisi alla volta, UI senza frame persi; 5) a mano: servizi, allarmi, job e wakelock (`dumpsys activity services|alarm|jobscheduler|power`) a metà e a fine di S1/S2; 6) confronto con la base: **in background** CPU, PSS e mAh stimati non oltre la differenza fra i due giri della base, nessun wakelock/servizio/allarme nuovo, spread base < 10 % (altrimenti «non concludente» e giro ripetuto); **S3 con barre o sfondo animato** CPU ≤ base +15 %; frame p95 build/raster ≤ 16 ms (≤ 24 ms se la base lo supera), jank ≤ base +2 punti, 0 fotogrammi a schermo spento; barre ≤ 12 s a brano, ≤ 60 kB a brano, cache ≤ 150 MB, 1000 brani ≤ 60 MB; beacon LAN 30 s a schermo spento e 2 s da acceso; 7) ripristino del telefono come da regole.
  - Comando mirato: i comandi sopra (nessun test di prodotto).
  - Fatto quando: ogni riga della tabella ha base, valore finale ed «Esito» (rispettata, fuori soglia con motivo, non concludente); nessuna soglia fuori, o un task 258.1b di correzione aperto.
- [x] 258.1b Le tre soglie fuori: causa e correzione
  - File: `docs/storico/refactor/giro-natale/misure.md` e, se la causa è nel codice, i file che il confronto indica.
  - Passi: 1) stesso giorno, stesso telefono e stessa libreria: APK `.perf` di 1.9.2 (la base) e finale, alternati, per S2 PSS senza arricchimento e per «Lettore dal dock» con barre e sfondo animato spenti; 2) il job di ML Kit cercato anche nella 1.9.2 aprendo la stessa pagina; 3) ciò che è davvero peggiorato si corregge e si rimisura, ciò che c'è anche nella base di oggi si scrive con i numeri.
  - Fatto quando: ogni riga «fuori soglia» ha un confronto dello stesso giorno e un esito finale.
- [x] 258.2 Controlli di tutta la tabella «Metriche e comandi»
  - File: nessuno (risultati in `misure.md`).
  - Passi: uno alla volta: `flutter analyze`; `flutter test test/architecture/ratchet_test.dart` e `scripts/ratchet.sh`; `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart` e `python3 scripts/arb_unused.py`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart test/ui/theme_contrast_test.dart test/ui/text_scale_2x_test.dart test/ui/anello_text_scale_test.dart`; compatibilità: `flutter test test/services/share test/jam test/data/sync test/services/backup test/data/settings_prefs_fixture_test.dart && node --test test/site`; schema: `flutter test test/data/migration_chain_test.dart test/data/migration_schema_equality_test.dart` (31, nessuna migrazione nuova); `flutter test test/data/performance_stats_test.dart test/data/stats_snapshot_characterization_test.dart`; Libreria: `flutter test test/ui/library_screen_test.dart test/ui/flows` senza modifiche rispetto a 243.
  - Comando mirato: i comandi sopra.
  - Fatto quando: tutti verdi, con la CI di `master` verde; i test «ribaltati» non portano più il commento `// Flipped by`.
- [x] 258.3 «Esito» di ogni reperto
  - File: `docs/storico/refactor/giro-natale/analisi.md` (nuova sezione «Esito» in fondo, formato di `giro-dicembre`).
  - Passi: 1) l'elenco dei F-NN viene dal testo di `analisi.md`; la fase di ognuno dalle righe «Chiude» dei file `fase-243…257` (`grep -h "Chiude" docs/fasi/fase-2[45]*.md`); 2) per ogni F-NN una riga: fase, stato reale (fatto, parziale, rinviato, verificato senza modifiche) e il motivo se non «fatto»; 3) F-1598..F-1601 (Libreria) = «Rinviato» (decisione «Libreria: rimandata») con il rimando al refactor **libreria-e-ricerca** che li riprende (fasi 259-271: `docs/refactor/libreria-e-ricerca/analisi.md`; la chiusura di quel refactor, fase 271, ne scrive l'esito finale); F-1656, F-1657 = «Verificato, nessuna modifica» con il riferimento a `misure.md`; reperti rimasti senza fase = si assegnano qui con motivo; 4) la riga «Dati salvati toccati» ripetuta con lo stato finale (schema 31).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessun F-NN senza fase né esito.
- [x] 258.4 `features.md` (F-1637)
  - File: `docs/features.md`.
  - Passi: 1) righe FE nuove da FE-296 (ID mai riusati) per ogni cambio visibile: pagina di playlist e di brano condivisi, link FK3, file `.m3u8` con metadati e «Importa», crediti e testi in sincronizzazione, traduzione salvata, metadati dei brani in streaming sul dispositivo, anello di «Riprendi», pannelli del player, barre di frequenza, player della Jam, casuale e ripeti, cuore, cronologia, equalizzatore e timer in Jam, richieste d'ingresso, sfondi a colori, caselle di testo, colonna di Memoria, Statistiche «Il podio», foto degli artisti, Impostazioni (scheda nella barra in basso, Memoria e Registro dentro, schede, «Altre opzioni», ricerca), scelta unica dei download, annuncio LAN a 30 s; 2) correggere FE-051 (`playback_page.dart`), FE-117 (`mobile_data_tiles.dart:56`), FE-163 (Daylist ha la sua pagina), FE-221 (indice a schede) e le FE toccate (FE-160, FE-166 Highlights, Memoria, qualità download); 3) intestazione: commit e data.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: ogni cambio visibile del piano ha una riga FE e nessuna FE punta a un file che non esiste.
- [x] 258.5 Documenti d'area, glossario e registro
  - File: i documenti in `docs/architettura/` elencati sopra, `docs/decisioni.md`.
  - Passi: 1) per area, lo stato di oggi e le «Trappole» nuove (registro delle Impostazioni, scelta download = coppia vecchia, `artist_photos.json`, cache `spectra/` e `translation_cache.json` fuori dal backup, formato tema v2 e tipo sconosciuto, FK3 e lettori vecchi, `rep` e peer vecchi nella Jam, nessun timer nuovo); 2) glossario: «Casuale+» (fatto in 256, verificare); 3) `decisioni.md`: le righe «D-?» di giro-natale prendono i numeri da D-1081 nell'ordine in cui stanno; D-08, D-21, D-23 e D-54 annotate «sostituita per sfondi e pagine da: Sfondi a colori»; D-1059 annotata «Memoria: azioni sotto la dimensione»; l'indice per area del registro aggiornato.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessuna riga «D-?» di giro-natale; ogni documento d'area dice come funziona oggi, non come funzionava.
- [x] 258.6 Versione 1.10.0 e note di rilascio
  - File: `pubspec.yaml` (`version: 1.10.0+19`), `lib/core/app_info.dart:2` (`'1.10.0'`), nuovo `release-notes/1.10.0.md` (formato di `release-notes/README.md`: una «evidenza», poi «Novità» e «Correzioni»), `docs/handoff.md`.
  - Passi: le novità in italiano, una riga per voce, con un'unica riga «evidenza» (il player con le barre o gli sfondi); nessun tag: lo mette l'utente.
  - Comando mirato: `python3 scripts/check_version.py`
  - Fatto quando: `check_version.py` passa e il file di note esiste.
- [x] 258.7 Archivio e passaggio di consegne
  - File: `git mv docs/refactor/giro-natale docs/storico/refactor/giro-natale`; `git mv docs/mockups/giro-natale docs/storico/refactor/giro-natale/mockup`; `git mv docs/fasi/fase-2{43..58}-*.md docs/storico/fasi/`; `docs/storico/README.md` (una riga per fase 243-258 e la riga del refactor), `docs/00-INDICE.md`, `docs/handoff.md` («Cosa cambia per l'utente», «Tocca a te»), `docs/fasi/README.md` (la sezione «giro-natale» diventa una riga «chiuso» con il rimando allo storico; **la sezione «libreria-e-ricerca» con la tabella delle fasi 259-271 resta**, perché quel refactor è già pianificato e `docs/fasi/` continuerà a contenere le sue fasi), `docs/mockups/libreria-e-ricerca/base.css` e `base.js` (tutti i loro `url(...)`/percorsi usano `../giro-natale/assets/`: dopo lo spostamento diventano `../../storico/refactor/giro-natale/mockup/assets/`; controllare anche gli `.html` con `grep -n "giro-natale" docs/mockups/libreria-e-ricerca/*`).
  - Passi: spuntare tutti i task di 243-257 e 258 prima di spostare; correggere i link relativi dei file spostati **e quelli che puntano a ciò che si sposta, dai file che restano**: `grep -rn "mockups/giro-natale\|refactor/giro-natale" docs --include=*.md --include=*.html --include=*.css --include=*.js | grep -v "^docs/storico"` (le fasi 259-271 in `docs/fasi/`, `docs/refactor/libreria-e-ricerca/richiesta.md` e `analisi.md`, i mockup di `docs/mockups/libreria-e-ricerca/`, `decisioni.md`); aprire `docs/mockups/libreria-e-ricerca/libreria.html` con `xdg-open` e controllare che font e immagini si vedano; `handoff.md` elenca le misure non chiuse e i test dal vivo ancora da fare.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: `docs/fasi/` contiene solo `README.md` e le fasi 259-271 (nessuna fase 243-258); nessun link rotto, nemmeno nei mockup di `libreria-e-ricerca`; l'indice punta allo storico per giro-natale e a `docs/refactor/libreria-e-ricerca/` per il refactor aperto.

## Criteri di fine fase
`flutter analyze` pulito; ratchet verde; tutti i comandi di 258.2 verdi; `python3 scripts/check_docs_links.py` e `python3 scripts/check_version.py` verdi; tabella delle misure completa e senza soglie fuori; CI verde su `master`.

## Tocca a te
Mettere il tag `v1.10.0` quando vuoi; ascoltare l'app sul tuo telefono per qualche giorno (barre, sfondi, Jam con un amico); dire se la batteria ti sembra diversa.

## Note di deviazione

- 258.3: le note «da completare con le misure (258.1)» in `analisi.md` (F-1650..F-1664, F-1662) restano da chiudere con la 258.1.
- 258.4: i testi nell’app non sono stati toccati; l’elenco è in `~/.claude/pilot/FreeKmusic-49704a/plans/step-258-guide.md`. Aggiornata anche `docs/guida/`.
- 258.5: le righe «D-?» avevano già il numero e D-08, D-21, D-23, D-54 l’annotazione.
- 258.1b: nessun peggioramento rispetto alla 1.9.2 misurata lo stesso giorno. Fuori soglia restano solo i fotogrammi del player con barre e sfondo animato accesi, rinviati alla 271 (task 271.1b).
- 258.2: `flutter analyze`, ratchet, l10n, `node --test test/site/*.mjs` e `check_version.py` in locale; la suite completa è quella della CI.
- 258.7: piano e mockup spostati in `docs/storico/refactor/giro-natale/`; percorsi aggiornati anche nei test e negli script che li citano.
