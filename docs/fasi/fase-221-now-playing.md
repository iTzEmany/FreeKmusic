# Fase 221 — Now Playing

## Obiettivo
Il player come nel mockup approvato: barra di stato leggibile sul tema chiaro dopo la visita al player, copertina più piccola così la scheda «Testo» si intravede in fondo al primo schermo (tocco o scorrimento la apre), un solo indicatore di avanzamento con contrasto sufficiente e un nodo semantico che non copre la copertina, pulsante Ripeti che annuncia lo stato. Variante desktop (~1000 px). Restano fuori: la schermata dei testi (invariata salvo barra di stato e contrasto delle righe).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §2 (percorsi 5 e 9: **vale la decisione**: nessun pulsante «Testo» nella riga in basso, solo copertina più piccola); `../refactor/audit-completo/analisi.md` (F-701/F-1401, F-710, F-1407, F-1415, F-1416, F-706). Closes F-701, F-1401, F-710, F-1407, F-1415, F-1416, F-706.
Decisioni: D-886 «Testi dal primo schermo del player (F-710)», D-887 «Colore delle azioni pericolose (F-708)», D-877 «Refactor «audit-completo»: direzione estetica» (stile attuale).
**Specifica visiva**: `../mockups/audit-completo/now-playing.html` (1. Primo schermo del player; 2. Schermata Testo, tema chiaro; 3. Variante desktop ~1000 px); foto di oggi `../mockups/audit-completo/prima/now-playing.png`, `now-playing-2.png`.
Codice: `lib/ui/screens/now_playing/` (dopo la 210), shell (`AnnotatedRegion`), `SeekBar`, anello di avanzamento, token in `lib/ui/theme/`, `test/ui/talkback_labels_test.dart`. Area: `../architettura/ui-e-design.md`.
**Telefoni**: Mi A3 `0d7ae9df206e`, volume 0, solo `device.sh` (`telefono.py`, output corto).

## Task
- [ ] 221.1 Barra di stato (F-701, F-1401)
  - File: shell dell'app e schermata Testo (`AnnotatedRegion<SystemUiOverlayStyle>` dal tema attivo, nessun override rimasto dopo l'uscita dal player/karaoke a schermo intero), test nuovo `test/ui/status_bar_style_test.dart`.
  - Passi: 1) icone scure sui temi chiari, chiare sugli scuri, in ogni schermata; 2) il karaoke a schermo intero ripristina all'uscita; 3) pixel check sul telefono prima/dopo il player.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/status_bar_style_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: dopo la visita al player (tema chiaro) la barra resta con icone scure (pixel check min ≈ 75-100, non 250).
- [ ] 221.2 Primo schermo: copertina più piccola e scheda «Testo» che si intravede (F-710)
  - File: `now_playing_screen/*`, `now_playing_cards`, layout adattivo per altezza (copertina in proporzione), desktop ~1000 px come nel mockup.
  - Passi: 1) l'altezza della copertina lascia vedere l'intestazione della scheda «Testo»; 2) tocco o scorrimento aprono la scheda; 3) nessun overflow a scala testo 1,3 e 2,0.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/now_playing_test.dart test/ui/now_playing_layout_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test: la scheda Testo è visibile nel viewport del Mi A3 (360×~706 dp) e dal desktop.
- [ ] 221.3 Un solo indicatore di avanzamento, contrasto e semantica (F-1415, F-1416, F-1407, F-706)
  - File: `SeekBar`/anello (si tiene la barra lineare con gli orari, via l'anello o ridotto a decorazione senza semantica; traccia non riprodotta ≥ 3:1 sullo sfondo del player nei temi chiaro e scuro; testo secondario ≥ 4,5:1), nodo semantico della barra limitato alla barra (la copertina ha la sua etichetta), pulsante Ripeti con stato annunciato (`SemanticsService`/`Semantics(value)`).
  - Passi: 1) test di contrasto sui token reali; 2) test semantica (bounds della barra, etichetta copertina).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/now_playing_contrast_test.dart test/ui/talkback_labels_test.dart test/ui/accessibility_characterization_test.dart` + `flutter analyze`
  - Fatto quando: contrasti ≥ soglie; la barra non copre più la copertina.
- [ ] 221.4 Prova sul telefono e goldens (F-701, F-710)
  - File: goldens `*_now_playing` (confrontati con il mockup, rigenerati solo per i cambi voluti), `../architettura/ui-e-design.md`, `../guida/player.md`.
  - Passi: Mi A3 (volume 0): screenshot confrontato col mockup (tema chiaro, scuro, Testo), `uiautomator` per la semantica; screenshot già usati cancellati subito.
  - Comando mirato: `bash scripts/guardie.sh` (include i golden se il ramo tocca `lib/ui`) + prova adb
  - Fatto quando: schermata aderente al mockup; nessun elemento tagliato.

## Criteri di fine fase
- Test mirati verdi, goldens aggiornati solo dove previsto, CI verde.

## Tocca a te
Guardare il player in tema chiaro e scuro, sul telefono e sul computer.

## Note di deviazione
(vuoto)
