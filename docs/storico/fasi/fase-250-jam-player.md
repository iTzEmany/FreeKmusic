# Fase 250 — Jam: un solo player

## Obiettivo
Il player della Jam diventa il player normale, alimentato da una sorgente diversa: un'interfaccia comune `NpSource` con due implementazioni (locale e Jam). In più, nella Jam: titolo «Jam di …» con persone e «Invita», chi ha aggiunto il brano, riga «da dove esce il suono» con il ritardo, testo sincronizzato e crediti come nel player normale, stati vuoti con azioni. Senza velocità, taglio, microfono del karaoke e «Riprendi da…». Fuori (fase 251): casuale, ripeti, cuore, equalizzatore, cronologia, traduzione, timer. Fuori (fase 252): pannello delle richieste. **Nessun cambio al protocollo né a `JamState`.**

## Riferimenti
Piano: `../refactor/giro-natale/analisi.md` (§ Jam, tabella degli elementi, «Percorso minimo a un player solo», «Rete» punto 6). Chiude F-1550, F-1558, F-1559, F-1564, F-1565, F-1566. F-1551 si chiude in 251 (qui i tasti restano nascosti: non si consegnano tasti che non fanno nulla). F-1560, F-1562, F-1563 in 252.
Decisioni: «Jam: player unico (giro-natale)», «Mockup approvati (giro-natale)», «Vincoli di giro-natale (giro-natale)», «Player: testo, pannelli (giro-natale)»; D-623 (campi `kar` ignorati), D-160 (precedente), D-873.
Specifica visiva: `docs/storico/refactor/giro-natale/mockup/jam-condivisione.html` § a «Il player della Jam» e «I pannelli nella Jam». **Dove il mockup e la Jam di oggi divergono vale la Jam di oggi**: in modo «Libero» (`JamMode.host`) chiunque può spostare e saltare qualsiasi brano (`jam_state.dart:141` `move` senza controllo del proprietario; maniglia per tutti, `jam_queue_sheet.dart:127`), e rimuovere: l'host qualsiasi brano, l'ospite solo i propri non in riproduzione (`jam_queue_sheet.dart:135`, `jam_state.dart:120-131`); in modo «Insieme» nessuno sposta (R-103) e solo l'host cambia modo. Il mockup dice «sposti solo i tuoi»: non si implementa. Il codice d'invito e il QR esistono già (`JamInviteSheet`, `jam_remote_sheets.dart:24`): si riusa, non si ridisegna.
Codice: `lib/ui/screens/jam/jam_player.dart` (382 righe, `JamPlayerView:30`), `jam_cards.dart` (89), `jam_header.dart` (260), `jam_queue_sheet.dart`, `jam_screen.dart:90`, `jam_track_info_screen.dart`, `jam_outputs_sheet.dart`, `lib/ui/screens/now_playing/now_playing_player.dart` (`_Player:5`), `now_playing_controls.dart` (496 righe: `NpControls:174`, `NpSeekRow:37`, `NpBottomRow:268`), `lib/ui/widgets/ring_progress.dart`, `smooth_position.dart`, `lib/providers/jam_providers.dart` (599 righe: non aggiungere righe, estrai), `jam_ui_models.dart:66` (`remoteJam`), `jam_media.dart` (`localMeta`, `fetchMeta`), `lib/services/jam/jam_models.dart` (`JamItem`, 576 righe), `docs/architettura/sync-backup-jam.md:230`. Le schede e il foglio vengono dalla fase 248 (`PanelShell`).
Rete: la fase 243 ha scritto `jam_player_controls_characterization_test.dart` e `jam_older_peer_characterization_test.dart`; il secondo **resta verde senza modifiche in tutta la fase**.
Regole di fase: un peer 1.9.0 nella stessa Jam non si accorge di nulla (nessun byte di protocollo cambia; fixture `test/fixtures/wire/1.9.0/jam` invariate); errori con `AppLog`; testi via `python3 scripts/arb_add.py` nelle 6 lingue; bersagli ≥ 48 dp, testo 200 %, «Riduci animazioni»; file ≤ 600 righe, `build` ≤ 150 (`jam_providers.dart` e `jam_models.dart` sono al limite: se servono righe, sposta in un file nuovo). **Revisione con modello forte** sul task 250.3 (tocca il percorso del suono della Jam).

## Task
- [x] 250.1 `NpSource` e sorgente locale
  - File: crea `lib/ui/screens/now_playing/np_source.dart`, `np_source_local.dart`, `test/ui/np_source_test.dart`; modifica `now_playing_player.dart`, `now_playing_controls.dart`.
  - Passi: 1. Interfaccia: titolo, artista, copertina, durata, posizione (`ValueListenable<Duration>`), `playing`, azioni prev/play/next/seek/jump, stato casuale e ripeti, chi ha aggiunto (nullo in locale), insieme di capacità `{speed, trim, heart, eq, shuffleRepeat, sleepTimer, resumeHere, karaokeMic, bars}`. 2. Sorgente locale sui provider di oggi. 3. `_Player`, `NpControls`, `NpSeekRow`, `NpBottomRow` leggono la sorgente e mostrano i tasti secondo le capacità (sostituisce i 7 parametri iniettati e il `live: true` usato come scorciatoia). 4. Nessun cambio visibile: il player locale è identico.
  - Comando mirato: `flutter test test/ui/np_source_test.dart test/ui/now_playing_test.dart test/ui/now_playing_stream_cards_test.dart test/ui/architecture_test.dart && flutter analyze`
  - Fatto quando: i test del player normale passano senza ritocchi e quello nuovo copre ogni capacità.
- [x] 250.2 Vista dei metadati in sola lettura per le schede
  - File: `now_playing_cards.dart`, `credits_card.dart`, `lyrics_view.dart` (corpo dei pannelli di 248); `lib/providers/jam_media.dart`.
  - Passi: 1. I pannelli Testo, Curiosità e Crediti prendono una vista costruita da `TrackMeta` (testo semplice o sincronizzato, curiosità, crediti) invece di `Track`. 2. Locale: stessa vista, stesse azioni (modifica, ricerca). 3. Jam: vista da `fetchMeta`/`localMeta`, senza modifica né ricerca (il brano è di un altro): stati «nessun testo» e «Cerca testo» non compaiono, F-1566.
  - Comando mirato: `flutter test test/ui/lyrics_card_test.dart test/ui/credits_card_test.dart test/ui/lyrics_view_test.dart test/jam/jam_remote_meta_test.dart`
  - Fatto quando: un brano della Jam con testo sincronizzato evidenzia la riga attuale e mostra i crediti ricevuti.
- [x] 250.3 `JamNpSource` e un solo widget — revisione con modello forte
  - File: crea `lib/ui/screens/jam/jam_np_source.dart`; riduci `jam_player.dart`; elimina `jam_cards.dart` quando non ha più usi; `jam_screen.dart`, `jam_header.dart`; test `jam_parts_test.dart`, `jam_screen_test.dart`.
  - Passi: 1. Sorgente Jam su `jamProvider` (posizione da `JamState.positionAtTime`, comandi con `sendJamCommand`). Capacità: nessuna di velocità, taglio, karaoke microfono, «Riprendi da…»; il video karaoke resta (`jam_karaoke_video.dart`). 2. Barra del player sulla barra normale (`accessible: true`), anello decorativo (F-1564); scorrimento della copertina ←/→ = precedente/successivo; trascinamento in giù chiude; titolo e artista come `ArtistLinks`. 3. Sotto il titolo «aggiunto da {nome}» (da `JamItem.ownerDeviceId`, come `owner()` in `jam_queue_sheet.dart:62`). 4. Riga uscite: «Esce da {nomi} · {ritardo} ms» che apre `JamOutputsSheet`. 5. Menu ⋮ ridotto: «Dettagli del brano» (`JamTrackInfoScreen`), «Vai all'artista», «Condividi il link» (solo brani YouTube), «Termina la Jam per tutti» (host, in rosso e a parte) o «Esci dalla Jam» (ospite). 6. Gli ospiti continuano a non potere cambiare il modo.
  - Comando mirato: `flutter test test/ui/jam_parts_test.dart test/ui/jam_screen_test.dart test/ui/jam_outputs_sheet_test.dart test/ui/jam_karaoke_video_test.dart test/jam/jam_output_test.dart test/jam/jam_older_peer_characterization_test.dart`
  - Fatto quando: `JamPlayerView` non duplica più i widget del player e i test passano; riga delle uscite e «aggiunto da» verificati per host e ospite.
- [x] 250.4 Invita, persone, stati vuoti (F-1564, F-1565)
  - File: `jam_header.dart` (diventa la testata del player), `jam_screen.dart`, `jam_remote_sheets.dart`; ARB.
  - Passi: 1. Testata: freccia giù, «Jam di {host}», pila di avatar con «N persone» (tocco = elenco con ruoli e «non raggiungibile» come oggi), «Invita» che apre `JamInviteSheet` (codice, QR, link già esistenti). 2. Host da solo: sotto il player una riga «Aspetti qualcuno?» con «Invita». 3. Coda vuota: stato con «Aggiungi brani» e «Invita» invece del solo testo (`jam_player.dart:133-143`). 4. «Nessuna Jam in corso» (`jam_screen.dart:90`): azioni «Entra con un codice» e «Invita» (stesse sheet di `devices_sheet.dart:283-300`). 5. Rifiuto, scadenza o rete persa chiudono come oggi con messaggio (`jam_screen.dart:54-66`).
  - Comando mirato: `flutter test test/ui/jam_screen_test.dart test/ui/jam_remote_ui_test.dart test/ui/jam_people_plural_test.dart test/ui/jam_nearby_test.dart`
  - Fatto quando: dal player si invita senza uscire dalla schermata; gli stati vuoti hanno azioni; i test passano.
- [x] 250.5 Coda e pannelli della Jam nel foglio
  - File: `jam_queue_sheet.dart` (foglio di 248, scheda Coda), `jam_track_info_screen.dart`; `test/ui/jam_queue_sheet_test.dart`.
  - Passi: 1. Scheda Coda nel `PanelShell` con le stesse sezioni del player; ogni riga dice chi l'ha aggiunta. 2. Regole di oggi (vedi Riferimenti): maniglia per tutti in «Libero», nessuna in «Insieme» dove si vede l'ordine dei turni e a chi tocca; rimozione come sopra; selettore del modo solo per l'host. 3. Curiosità e Crediti identici al player (stesso involucro).
  - Comando mirato: `flutter test test/ui/jam_queue_sheet_test.dart test/jam/jam_turns_test.dart test/jam/jam_state_test.dart`
  - Fatto quando: i test confermano le regole di oggi e la coda della Jam e quella locale usano lo stesso involucro.
- [x] 250.6 Codice morto e documenti
  - File: `lib/providers/jam_ui_models.dart:66` (togli `remoteJam`, mai usato), `docs/architettura/sync-backup-jam.md:230`, `ui-e-design.md`; analisi («Esito»).
  - Passi: 1. Togli il getter e la riga che lo cita. 2. Documenta che il microfono del karaoke non esiste nella Jam (D-623, nessun `RECORD_AUDIO`) e che il video resta (F-1558: niente da rimuovere). 3. Descrivi `NpSource` e le regole sopra nel documento d'area.
  - Comando mirato: `flutter analyze && python3 scripts/check_docs_links.py && flutter test test/l10n test/ui/no_hardcoded_strings_test.dart test/ui/a11y_guidelines_test.dart test/architecture/ratchet_test.dart && python3 scripts/arb_unused.py`
  - Fatto quando: tutto verde e `rg remoteJam lib` non trova più il getter.

## Criteri di fine fase
`flutter analyze` 0 problemi; comandi mirati verdi; `flutter test test/jam test/data/sync && node --test test/site` (compatibilità 1.9.0 invariata); nessun file nuovo o esistente oltre 600 righe; F-1550, F-1558, F-1559, F-1564, F-1565, F-1566 con «Esito».

## Tocca a te
Una Jam a due dispositivi (Redmi e tablet, o telefono e Linux) con un brano dell'host e uno dell'ospite: guardare la testata, «Invita», la riga delle uscite e il testo sincronizzato.

## Note di deviazione
- 250.4: «Invita» c'è solo per l'host (il mockup lo mostra anche all'ospite): `invite()` rifiuta gli ospiti, e un tasto che non fa nulla non si mostra.
- 250.3: la riga delle uscite porta i testi del mockup; il ritardo è lo scarto misurato e compare solo mentre le uscite sono sincronizzate e il suono esce anche da qui (altrove il dato non c'è).
- 250.3: il timer di spegnimento resta nella Jam e agisce ancora sul player locale fino alla fase 251 (F-1557).
- 250.3: i file del player della Jam sono `part` di `jam_player.dart`, per il limite sui cicli di import. `TrackMeta` è già la vista di sola lettura: nessun `TrackMetaView`. Equalizzatore e taglio stanno nel menu ⋮ che la Jam sostituisce: non sono capacità.
- 250.2: senza testo la Jam mostra la nota senza azioni; nei pannelli condivisi non c'è la traduzione fino alla 251.
- 250.5: la coda della Jam tiene anche i brani già suonati sopra «In riproduzione» (ci si può tornare con «Salta qui»); il player locale li nasconde. In «Insieme» l'ordine dei turni e a chi tocca sono due righe sotto il selettore del modo, senza il riquadro del mockup.
- Correzioni dopo la prova a due dispositivi: la posizione della Jam si aggiorna dopo il frame (i pannelli aperti non sono sotto il player); l'avatar di «te» usa il nome vero del dispositivo.
- Correzioni: le barre «Corona» ci sono anche nella Jam, ma solo per i brani con una riga in libreria su questo dispositivo; per gli altri il posto resta vuoto, senza analisi.
- Correzioni: la coda si apre sul brano in riproduzione, i già suonati stanno sopra sotto «Cronologia» (testo già esistente); «Invita» (host) e il modo sono anche nella testata della coda.
- Prova a due dispositivi fatta da Claude il 25/12 (Redmi e tablet, rete locale, volume 0). Non provati: ingresso con QR o link, video del karaoke, chiusura forzata dell'app dell'host. L'ingresso con codice non è riuscito nell'unico tentativo (host senza una Jam aperta): si riprova con la fase 252. L'aspetto dopo le correzioni è controllato sui golden; sui dispositivi si rivede con la fase 251.
- Separatori nei testi: virgole, non il punto mediano del mockup (D-1151, `no_separator_literals_test`).
