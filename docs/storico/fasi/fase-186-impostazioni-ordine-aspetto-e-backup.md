# Fase 186 — Impostazioni: ordine, Aspetto sul computer, Backup

## Obiettivo
Impostazioni raggruppate per tema (download in un posto, Daylist con Radio/Podcast/Uscite in «Online», chiavi solo-operative visibili), Statistiche nella scheda Memoria, una riga «Svuota» per ogni cache; testo e sfocatura anche sul computer; tema «Sistema» e tile dei temi distinguibili; riquadro del backup automatico nella pagina Backup; righe radice non sotto il dock. Resta fuori il default «acceso» del backup (fase 193).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-201, FE-033/108/168, F-607) e §2 percorso 10; `../refactor/audit-completo/analisi.md` (F-719, F-603, F-611, F-612, F-600, F-607, F-709, F-731, F-1018, F-1019, F-1420, F-729). Closes F-719, F-603, F-611, F-612, F-600, F-607, F-709, F-731, F-1018, F-1019, F-1420, F-729.
Decisioni: D-889 «Posto delle Statistiche (F-719)», D-874 «Funzioni mancanti su una piattaforma (F-609, F-607, F-608, F-610, F-601)», D-871 «Backup su Android (F-303)», D-878 «Glossario: togliere e svuotare».
**Specifica visiva**: `../mockups/audit-completo/offline-e-rete.html` (B: raggruppamento delle Impostazioni); foto `../mockups/audit-completo/prima/impostazioni*.png`. Il resto segue lo stile attuale.
Codice: `lib/ui/screens/settings/settings_pages.dart`, `auto_backup_tile.dart`, `memory_screen.dart`, `daylist_settings`, tema (`theme_providers.dart`). Area: `../architettura/ui-e-design.md`.

## Task
- [x] 186.1 Raggruppamento e righe radice (F-719)
  - File: `settings_pages.dart` e indice delle impostazioni, `daylist_settings` (dentro «Online»), pagina download unica, `test/ui/settings_index_test.dart`.
  - Passi: 1) download in una pagina (F-603); 2) Daylist con Radio/Podcast/Uscite (F-611); 3) le chiavi che vivono solo in un foglio operativo hanno una riga in Impostazioni (F-612); 4) «Annulla» dopo un'azione ha l'interruttore (`showUndoSnackbar`, F-600); 5) padding finale così le ultime righe non stanno sotto il dock e nessuna riga è alta 22 dp (F-729, F-1420).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/settings_index_test.dart test/ui/settings_and_playlists_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test verdi; a riposo ogni riga radice è toccabile (test con dock presente).
- [x] 186.2 Memoria: Statistiche e «Svuota» per cache (F-719)
  - File: `memory_screen.dart` e schermata Statistiche (da Impostazioni a Memoria con ascolti e ricordi), una riga per cache con il suo «Svuota».
  - Passi: 1) spostamento senza perdita di funzioni; 2) cache generale, copertine e streaming nello stesso elenco (F-1019); 3) conferma nominando la conseguenza.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/memory_screen_test.dart test/ui/stats_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: Statistiche solo in Memoria; guida `../guida/memoria.md` aggiornata.
- [x] 186.3 Aspetto: testo e sfocatura sul computer, tema «Sistema», tile distinguibili (F-607, F-709, F-731)
  - File: pagina Aspetto (`fontScale`, `blurredChrome` fuori da `if (!isDesktop)`), `theme_providers.dart` (nuova tile «Sistema»: chiaro o Notte viola dal sistema), tile «Notte viola» e «Nero puro», test `test/ui/appearance_test.dart`.
  - Passi: 1) le due voci su Linux/Windows; 2) «Sistema» segue `platformBrightness`; 3) le due tile dei temi si distinguono (bordo o campione); 4) `whatsNew`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/appearance_test.dart test/ui/theme_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart test/ui/no_stray_colors_test.dart` + `flutter analyze`
  - Fatto quando: scelta «Sistema» persistente; nessun colore fuori dal tema.
- [x] 186.4 Backup automatico nella pagina Backup (F-1018)
  - File: `auto_backup_tile.dart` (da Libreria a Backup), pagina Backup (titolo e prima sezione non entrambi «Backup»; «Trasloco» non ripetuto, F-1422 parte), `../guida/backup.md`.
  - Passi: 1) il riquadro si sposta; 2) invariati chiavi e default (cambia in 193); 3) con la cartella non scelta il lavoro non scrive e la pagina dice «Scegli dove salvarlo».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/backup_section_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: il riquadro non è più nella pagina Libreria.
- [x] 186.5 Documenti d'area (F-719, F-1018)
  - File: `../architettura/ui-e-design.md`, `../features.md`, `../guida/impostazioni.md`, `../guida/colori-e-sfondo.md`.
  - Passi: allineare; `python3 scripts/check_docs_links.py`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: documenti allineati.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde; goldens confrontati.

## Tocca a te
Guardare le Impostazioni sul telefono e sul computer.

## Note di deviazione
- 186.1: la Daylist è un gruppo dentro «Online», non una voce propria dell'indice (la sua schermata apre ancora la pagina); F-612 si chiude con una riga sola, «Ripristina i valori ricordati» in Avanzate (velocità, latenza della Jam, livello del karaoke); nessuna ricerca nelle impostazioni (D-916). Il margine sotto il dock è provato con un riquadro di 120 dp, non sul telefono.
- 186.2: cache generale in una riga sola; «Svuota» delle copertine non riscansiona: tornano alla scansione successiva (D-918).
- 186.3: «Sistema» è il valore `system` della chiave `theme` e si sincronizza; l'icona dell'app lo tratta come scuro (D-917). Tre test che fissavano «testo e sfocatura ignorati sul computer» ora fissano il contrario.
- 186.4: il lavoro senza cartella già non scriveva nulla: cambia solo la pagina («Scegli dove salvarlo»). Il paragrafo `backupContents` resta dov'era (F-1422 in parte).
- Nessuna prova sul telefono: golden delle Impostazioni rigenerati e guardati (gruppi con titolo, niente Statistiche).

