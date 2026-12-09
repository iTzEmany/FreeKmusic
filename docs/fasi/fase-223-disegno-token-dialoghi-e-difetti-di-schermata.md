# Fase 223 — Disegno: token, dialoghi e difetti di schermata

## Obiettivo
Spaziature e raggi dai token (`CcDims`, 388 literal), durate da `CcMotion`/`CcTiming`, dialoghi e caricamenti dai mattoni condivisi; difetti di schermata singoli: equalizzatore sotto il dock, liste spoglie («Brani non trovati», «Da revisionare»), ricerche recenti, editor della playlist intelligente, stati vuoti, form «Modifica info», editor dei temi, anello Memoria, widget Android ridimensionabili, pagine informative. Stile attuale invariato.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (F-402, F-403, F-405, F-713, F-726, F-730, F-733, F-1404, F-1411, F-1418, F-1419, F-1421, F-1422, F-1426); `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §2 (percorso 4: F-1404). Closes F-402, F-403, F-405, F-713, F-726, F-730, F-733, F-1404, F-1411, F-1418, F-1419, F-1421, F-1422, F-1426.
Decisioni: D-877 «Refactor «audit-completo»: direzione estetica» (resta lo stile attuale, si correggono solo i difetti), D-876 «Refactor «audit-completo»: scelte senza alternative vere» (difetti di interfaccia).
Codice: `lib/ui/theme/` (`CcDims`, `CcMotion`, `CcTiming`), `dialogs/` e caricamenti, equalizzatore, `settings/`, editor playlist intelligenti, editor temi, scheda Memoria, `android/app/src/main/res/xml/widget_now_playing_*_info.xml`. Specifica visiva: foto di oggi in `../mockups/audit-completo/prima/`; stile attuale. Area: `../architettura/ui-e-design.md`.

## Task
- [ ] 223.1 Spaziature e durate dai token (F-402, F-403)
  - File: i 388 literal di spaziatura/raggio (+48 `spacing:`/`runSpacing:`, 9 `BorderRadius`), le durate fuori da `CcMotion`/`CcTiming`; test di guardia in `scripts/guardie.sh`/`test/ui/no_stray_dims_test.dart` (elenco di eccezioni che si accorcia).
  - Passi: 1) cartella per cartella, un commit ciascuna; 2) valori equivalenti ai token più vicini solo dove la differenza è ≤ 1 dp, altrimenti token nuovo documentato; 3) goldens confrontati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/no_stray_dims_test.dart test/ui/architecture_test.dart test/ui/no_stray_colors_test.dart` + `bash scripts/guardie.sh`
  - Fatto quando: literal residui = lista di eccezioni motivate.
- [ ] 223.2 Dialoghi e caricamenti dai mattoni condivisi (F-405, F-730, F-1411)
  - File: dialoghi e indicatori di caricamento reinventati, «Brani non trovati» e «Da revisionare» con lo stile di lista delle altre, stati vuoti con una frase e l'azione («Brani nascosti», Podcast 0, Etichette 0).
  - Passi: un test per stato vuoto; ARB nelle 6 lingue.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui test/l10n/arb_test.dart` (file toccati) + `flutter analyze`
  - Fatto quando: nessun dialogo costruito a mano dove esiste il mattone.
- [ ] 223.3 Equalizzatore, ricerche recenti, chip, form info (F-726, F-733, F-713, F-1418)
  - File: equalizzatore (controlli sopra il dock), lista ricerche recenti compatta, chip delle fonti con testo coerente, «Modifica info» (campi più larghi, etichette non sovrapposte, riga che dice se il file viene scritto in base a «Scrivi le modifiche nei file»).
  - Passi: un widget test per schermata (nessun elemento sotto il dock con inset).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/equalizer_test.dart test/ui/search_screen_test.dart test/ui/tag_editor_test.dart` + `flutter analyze`
  - Fatto quando: nessun controllo sotto il dock a riposo.
- [ ] 223.4 Editor playlist intelligente, editor temi, anello Memoria (F-1404, F-1419, F-1421)
  - File: editor smart (area di lavoro più alta, anteprima vuota «Nessun filtro», campo nome con etichetta), editor temi (comandi sopra la piega: «Parti da» e «Semplice/Avanzata» visibili, sezione di leggibilità in evidenza), anello Memoria (titolo coerente con l'anello: la parte «Musica» leggibile, «Altro» non domina; legenda).
  - Passi: test visivi (goldens nuovi per i soli cambi voluti).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/smart_playlist_editor_test.dart test/ui/theme_editor_test.dart test/ui/memory_screen_test.dart` + `flutter analyze`
  - Fatto quando: controlli sopra la piega a 706 dp; goldens aggiornati con motivazione.
- [ ] 223.5 Pagine informative e widget Android (F-1422, F-1426)
  - File: «Novità» (pulsante di chiusura con etichetta vera, non «Inizia»), pagina Backup (paragrafo «il backup contiene» completo: tutte le righe), widget Android (`resizeMode` orizzontale/verticale per il 4x1 e 2x2 con layout adatto, etichetta del tile tradotta), test JVM/layout.
  - Passi: 1) widget ridimensionabili; 2) prova adb con `dumpsys appwidget`.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/whats_new_test.dart test/ui/backup_section_test.dart` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: widget ridimensionabili dal telefono (prova adb); testi coerenti.
- [ ] 223.6 Documento d'area (F-402)
  - File: `../architettura/ui-e-design.md` (token, regola «niente literal»).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- Test mirati verdi, goldens confrontati (rigenerati solo con motivazione), CI verde.

## Tocca a te
Guardare l'editor dei temi e quello delle playlist intelligenti sul telefono.

## Note di deviazione
- Ricezione manuale (Redmi, scorrimento iniziale): «Scarica selezionati» resta sotto il mini-player, il tocco apre il player (visto nel passo 206).
