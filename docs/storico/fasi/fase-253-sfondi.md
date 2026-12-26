# Fase 253 — Sfondi a colori

## Obiettivo
Quattro tipi di sfondo nuovi (3-4 colori, macchie sfumate, onde, dalla copertina), ognuno in due versioni A/B (otto in tutto), scelti nell'editor del tema. Animazione leggera facoltativa, spenta di serie. Il testo resta leggibile (≥ 4,5:1) su ogni punto dello sfondo. Nel player lo sfondo del tema si vede quando la «tinta copertina» è spenta. Restano fuori: Libreria, barre di frequenza, anello.

## Riferimenti
Chiude F-1590, F-1591, F-1592, F-1593, F-1594, F-1595, F-1596, F-1597. Piano: `../refactor/giro-natale/analisi.md` (§13 Sfondi, «Rete» n. 7, «Metriche e comandi»).
Decisioni: «Sfondi a colori (giro-natale)» (il vincolo «superfici piatte» non vale qui), «Mockup approvati (giro-natale)» (tutte e otto le versioni, animazione leggera con immagine precalcolata), «Vincoli di giro-natale» (nessun pacchetto nuovo, backup vecchi leggibili, 6 lingue), «Limite di consumo (giro-natale)». Da annotare: D-08, D-21, D-23 (l'anello resta l'unico segno di stato), D-54.
Mockup: `docs/storico/refactor/giro-natale/mockup/sfondi.html` — §1 tipi (A/B, 6 «suggerimenti»: Tramonto, Laguna, Bosco, Lampone, Carta, Brace), §2 animazione (a «immagine pronta che scorre», ciclo 18 s), §3 leggibilità (obiettivo 4,6:1), §4 editor, §5 player.
Codice: `lib/core/theme/custom_theme.dart` (enum `:25`, `ThemeBackground :30`, `isCustom :62`, `fromJson :98-112`, `'v': 1 :288`, `forExport :202`, `CustomThemes.encode :367`, `hasLowContrastText :419`), `lib/ui/theme/theme_background.dart` (`AppBackground :31`, `_layer :94`), `lib/ui/theme/cover_tint.dart` (`tintFromPixels :13`, `heroTint :44`, `coverTintProvider :67`), `lib/services/theme/background_image.dart` (`blurredBackground :78`), `lib/ui/widgets/cover_backdrop.dart :20`, `lib/ui/screens/now_playing/now_playing_screen.dart:262-265`, `lib/app.dart:222` (`disableAnimations`) e `:231`, `lib/ui/screens/settings/theme_background_editor.dart` (230 righe), `theme_editor_screen.dart` (573 righe: non deve crescere, `:300` avviso contrasto, `:444` anteprima), `theme_swatch.dart`, `lib/services/backup/restore_service.dart:142-167`, `lib/data/sync/settings_sync.dart:204`. Area: `../../architettura/ui-e-design.md`.
Regole: file ≤ 600 righe e `build` ≤ 150 (ratchet); errori con `AppLog`; testi nelle 6 lingue con `scripts/arb_add.py`; contrasto del testo ≥ 4,5:1 su ogni sfondo e tema; testo al 200 % senza overflow; nessuna chiave di preferenza rinominata.

## Task
- [x] 253.1 Modello v2 e formato salvato (F-1590, F-1591) — **revisione con modello forte** (dati salvati)
  - File: `custom_theme.dart` (se supera 450 righe sposta `ThemeBackground` in `lib/core/theme/theme_background_model.dart`), `test/ui/custom_theme_test.dart`, `test/ui/custom_theme_json_compat_test.dart`, `test/services/backup/restore_service_test.dart`.
  - Passi: 1) l'enum diventa `{solid, gradient, image, mesh, blobs, waves, cover}` (i tre nomi vecchi restano, i nuovi in coda); 2) campi nuovi: `colors` (2-4 colori opachi; elementi non interi scartati, oltre 4 si tengono i primi 4, meno di 2 per `mesh/blobs/waves` = tinta unita), `variant` (0 = A, 1 = B, fuori range = 0), `animated` (falso), `intensity` (0,3-1, base 0,9); 3) `isCustom` per `mesh/blobs/waves` con ≥ 2 colori e per `cover` sempre; 4) JSON: stesse chiavi di oggi più `colors`, `variant`, `animated`, `intensity`, scritte **solo se non di base**; `'v'` vale 2 solo se il tema usa un tipo nuovo, altrimenti 1: un tema v1 si ricodifica identico byte per byte; 5) un `kind` sconosciuto (un tipo futuro) si dipinge come tinta unita ma il nome originale si tiene (`rawKind`) e si riscrive uguale finché l'utente non cambia tipo; 6) `forExport()` e `CustomThemes.encode` restano gli unici percorsi (nessuna sync dei temi); 7) il ripristino di un backup con temi v1 o v2 non perde campi (`restore_service.dart` riaggancia solo l'immagine).
  - Comando mirato: `flutter test test/ui/custom_theme_test.dart test/ui/custom_theme_json_compat_test.dart test/services/backup/restore_service_test.dart test/data/settings_prefs_fixture_test.dart` + `flutter analyze`
  - Fatto quando: i 3 JSON v1 della fixture si ricodificano identici; `colors` con 0, 1, 9 elementi o non interi ripulito; un decode con enum «ridotto» di un v2 (simulato) tiene `colors`; kind «hologram» → tinta unita e riscritto «hologram»; restore di `v14_backup.zip` e `v28_backup.zip` ancora riuscito.
- [x] 253.2 Leggibilità garantita (F-1592)
  - File: nuovo `lib/core/theme/background_contrast.dart` (puro Dart), `custom_theme.dart` (`hasLowContrastText :419`), `cover_tint.dart`, `test/ui/theme_contrast_test.dart`, nuovo `test/ui/background_contrast_test.dart`.
  - Passi: 1) `mutedStrong = lerp(textMuted, text, 0.5)` (≈ #CFC7DC su Notte, #463C5A su Chiaro, come il mockup); 2) limite di luminanza: tema scuro `Ymax = (L(mutedStrong)+0,05)/4,6 − 0,05`, tema chiaro `Ymin = 4,6·(L(mutedStrong)+0,05) − 0,05`; ogni colore sopra il limite si porta sul limite conservando tinta e vivacità (bisezione su OKLCH, 22 passi); 3) `intensity` mescola il colore **verso `bg`**, mai oltre il limite; 4) sui tipi a colori (`mesh/blobs/waves/cover`) `textMuted` = `mutedStrong` e `textFaint` = `textMuted`; solid, gradient e image restano come oggi; 5) `hasLowContrastText` usa il colore peggiore fra tutti i colori dello sfondo già limitati; per `image` misura il punto più chiaro della copia sfocata dopo `dim` e, sotto 4,5, l'editor mostra l'avviso (nessuna modifica automatica: i temi esistenti non cambiano); 6) per `cover` B e per le immagini nuove la copia sfocata (fatta una volta, fuori dal thread UI con `compute`) ha ogni canale limitato al tetto equivalente.
  - Comando mirato: `flutter test test/ui/background_contrast_test.dart test/ui/theme_contrast_test.dart test/ui/cover_tint_test.dart` + `flutter analyze`
  - Fatto quando: per ogni tipo × A/B × tema scuro/chiaro × 6 copertine di prova (giallo vivo, quasi nera, grigia, chiara, scura, saturata) `textMuted` e `textFaint` hanno ≥ 4,5:1 sul colore peggiore; `intensity` 0,3 e 1 non rompono il limite; i temi v1 danno gli stessi colori di prima.
- [x] 253.3 Palette dalla copertina (F-1593)
  - File: `lib/ui/theme/cover_tint.dart`, `test/ui/cover_tint_test.dart`.
  - Passi: 1) `coverPaletteProvider(coverKey)` accanto a `coverTintProvider`, stessi 24×24 px e stessa cache `keepAlive`: 4 secchi per tonalità, i più popolosi, ordinati per peso, grigi = un solo secchio; 2) mai una lettura di file in più; 3) senza copertina o su errore (`AppLog`) restituisce lista vuota.
  - Comando mirato: `flutter test test/ui/cover_tint_test.dart` + `flutter analyze`
  - Fatto quando: copertina tinta unita → 1 colore; copertina a 4 zone → 4 colori; il tono di `coverTintProvider` non cambia.
- [x] 253.4 Pittori e animazione leggera (F-1590, F-1594)
  - File: nuovo `lib/ui/theme/background_painters.dart` (mesh A «Morbido», B «A fasce»; blobs A «Nuvole», B «Gocce»; waves A «Strati», B «Linee di livello»; cover A «Colori sfumati», B «Copertina sfocata»), `theme_background.dart` (`_layer` diventa uno `switch` sul tipo), `test/ui/theme_background_test.dart`.
  - Passi: 1) ogni sfondo si disegna **una volta** su due immagini piccole (≈ 180×400 px, `ui.Image` in memoria, mai su disco) ingrandite con `FilterQuality.medium`; chiave di cache = tipo, versione, colori, intensità, luminosità del tema; 2) tutto dentro un `RepaintBoundary`; 3) con `animated` un solo `AnimationController` (18 s, avanti e indietro) sposta e dissolve le due immagini: nessun ridisegno in Dart ad ogni fotogramma; 4) il controller non esiste con `animated` falso; si ferma con `MediaQuery.disableAnimationsOf` (già include «Animazioni ridotte», `app.dart:222`), con l'app non in primo piano (`AppLifecycleListener`) e si ferma anche dietro lo schermo spento; il risparmio energetico di Android non viene letto (nessun canale nuovo); 5) anche Onde B (linee sottili) si anima, come approvato nel mockup: le sue due immagini si disegnano alla larghezza dello schermo (le linee ingrandite sfocherebbero), 10-20 MB stimati da misurare sul Redmi; se supera la soglia di RAM si dimezza la risoluzione, non si toglie l'animazione; 6) `cover` segue il brano in corso (`track?.coverKey` come in `now_playing_screen.dart`), dissolvenza 320 ms come `cover_backdrop.dart:30`; senza brano = tinta unita.
  - Comando mirato: `flutter test test/ui/theme_background_test.dart test/ui/custom_theme_test.dart` + `flutter analyze`
  - Fatto quando: con `animated` falso `tester.binding.transientCallbackCount == 0`; con `disableAnimations` o lifecycle `paused` il controller è fermo; animazione spenta di serie in ogni tema nuovo e nei v1.
- [x] 253.5 Player con lo sfondo del tema (F-1595)
  - File: `now_playing_screen.dart:262-265`, `test/ui/now_playing_test.dart`.
  - Passi: con `coverBackdrop` acceso nulla cambia (colore pieno `resolvedHeroTint`); con `coverBackdrop` spento e `isCustom`, `Scaffold(backgroundColor: Colors.transparent)`; con `isCustom` falso resta `cc.bg`. Il golden `desktop_*_now_playing*` si rigenera solo se cambia (D-20).
  - Comando mirato: `flutter test test/ui/now_playing_test.dart test/ui/now_playing_contrast_test.dart` + `flutter analyze`
  - Fatto quando: tre casi (tinta accesa, tinta spenta con tema custom, tinta spenta con tema semplice) provati; contrasto del player ≥ 4,5:1 su ogni tipo.
- [x] 253.6 Editor del tema (F-1597)
  - File: `theme_background_editor.dart` (≤ 300 righe), nuovi `background_kind_grid.dart` e `background_colors_editor.dart` (stessa cartella), `theme_editor_screen.dart` (solo le righe che passano il nuovo stato; **non** deve crescere), ARB, `test/ui/theme_editor_test.dart`.
  - Passi: 1) griglia 3 colonne di 7 miniature (anteprima a 96×60, riuso di `AppBackground`), un elemento selezionato con `Semantics(selected)`, bersagli ≥ 48 dp; 2) per i tipi a colori: 3-4 campioni da 48 dp (si apre `CcColorPicker`), i 6 suggerimenti del mockup, scelta A/B con due pulsanti; `cover` senza campioni; 3) `Intensità` (cursore 30-100 %); 4) interruttore «Sfondo animato» (nessuna scelta Leggera/Ricca); 5) l'avviso `:300` diventa un segno sull'anteprima, che dice anche «Colore scurito per la leggibilità» quando un colore è stato limitato; 6) interruttore «tinta copertina nel player» invariato; 7) testi in 6 lingue con `scripts/arb_add.py` + `flutter gen-l10n`.
  - Comando mirato: `flutter test test/ui/theme_editor_test.dart test/ui/theme_tiles_test.dart test/ui/no_hardcoded_strings_test.dart test/ui/text_scale_2x_test.dart test/l10n` + `flutter analyze`
  - Fatto quando: scegli ogni tipo e versione e l'anteprima cambia; a scala 2,0 nessun overflow; `flutter test test/architecture/ratchet_test.dart` verde.
- [x] 253.7 Regole «superfici piatte» riscritte (F-1596)
  - File: `docs/architettura/ui-e-design.md` (`:136` e `:221`, più la nuova sezione «Sfondi»), `docs/decisioni.md` (annotare D-08, D-21, D-23, D-54 «sostituita per sfondi e pagine da: Sfondi a colori (giro-natale)»; l'anello unico segno di stato resta).
  - Passi: descrivere i 7 tipi, il formato v2, il limite di leggibilità, l'animazione e le trappole (nessun ticker se `animated` falso; `TickerMode` non ferma le schede nascoste).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: nessuna frase che vieta i gradienti per sfondi e pagine.

## Criteri di fine fase
`flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/theme_contrast_test.dart test/ui/text_scale_2x_test.dart`; `flutter test test/data/migration_chain_test.dart` (schema 31); `python3 scripts/check_docs_links.py`; CI verde. Test di Libreria, `flow_01` e `flow_03` senza modifiche.

## Tocca a te
Guardare gli otto sfondi sul Redmi, con e senza animazione (volume 0); scegliere un'eventuale correzione di colore dei «suggerimenti».

## Note di deviazione

- 253.1: `ensureContrast` spostata in `palette.dart` (rompeva il ratchet dei cicli), modello in `theme_background_model.dart`.
- 253.2: la misura del punto più chiaro dell'immagine è `worstPixel` (pura); decodifica e avviso nell'editor vanno in 253.6, il ritaglio dei canali (`clampChannels`) in 253.4.
- 253.4: `colored_background.dart` accanto ai pittori; niente grana su mesh B (nessuna fusione additiva); «Copertina sfocata» comprime i canali sotto il tetto (come il mockup), le immagini nuove (`clamped`) li tagliano con il velo scuro già dentro.
- Revisione W1: accento, accento chiaro ed errore dei temi a colori si schiariscono o scuriscono in `resolve()`; il testo principale entra nel limite.
- 253.6: sfondo subito sotto l'anteprima (mockup); avviso e «scurito/schiarito» in `theme_preview.dart` (`ThemePreview` spostata lì); immagine dei temi vecchi misurata su una copia di 96 px; nell'importazione non c'è immagine né serve la copertina. Niente «Anteprima nel tema» scuro/chiaro del mockup (c'è «Parti da»); sottotitolo dell'animazione senza il risparmio energetico (non letto).
- 253.6: `coverTintProvider` e `coverPaletteProvider` di nuovo `keepAlive`; `blurredBackground` unisce le richieste contemporanee; `CoversBackground` anche su modalità auto, video karaoke e trasferimento.
- Revisione W2-3: l'accento dei temi a colori si adatta solo a 3:1 (testo con il nuovo `accentText` a 4,6:1); l'immagine vecchia si cancella solo al salvataggio; tinta e colori di copertina tengono le ultime 64; nell'editor i colori adattati accanto a quelli scelti (non per «Dalla copertina») e la riga sull'intensità.
- Prova sul telefono: il player con la tinta spenta dipinge lo sfondo dell’app durante la transizione (`ThemeBackdrop`); `paletteFromPixels` pesa la saturazione e tiene i grigi solo per le copertine grigie; badge con il rapporto di contrasto; «Sfondo animato» prima di «Intensità».
- Animazione: spostata da un timer 12 volte al secondo invece che da un `AnimationController` in moto (vedi misure sotto).
- Chiavi di ridisegno confrontate per valore: nelle app compilate `Color` e `Size` perdono `toString`, quindi un cambio di colore non ridisegnava (visto solo sul telefono); lo vieta `no_stray_colors_test`.
- «Dalla copertina»: i colori calcolati sono un po' meno accesi di quelli scelti a mano nel mockup.

## Misure sul Redmi (25/12, APK profile, Home, nessuna musica)
| Sfondo | CPU (di un core) | Memoria (PSS / grafica) |
|---|---|---|
| Fermo | 0,3 % | tinta unita: 238,5 / 58,4 MB |
| «Onde B» animate, 60 al secondo (prima) | 41,6–43,3 % | 257,1 / 79,1 MB |
| «Onde B» animate, 12 al secondo (dopo) | 10,7–10,9 % | non rimisurata |

Dopo 30 cambi di tema la memoria si ferma a circa 282 MB. Non provati: tablet e computer, cursore «Oscura» sul telefono, testo al 200 % esatto.
