# Fase 184 — Dispositivi, Cassa e collegamento manuale

## Obiettivo
Il foglio «Dispositivi» è l'unico punto per ciò che si fa con un altro dispositivo (invio, «Continua qui», Jam, Sincronizza, scorciatoia al Trasloco); la schermata «Condivisione» diventa «Collegamento manuale» (IP, PIN, ricezione); la Cassa diventa un tipo di uscita della Jam; `receiveFromLan` ha un solo nome. I dispositivi omonimi si distinguono con «Rimuovi i vecchi». Protocollo LAN e Jam invariato (1.9.0 compatibile).

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-172/173/174/183, FE-195/196, FE-057) e §2 percorso 8; `../refactor/audit-completo/rete.md` §3 (`devices_sheet_actions_test`) e §6 (`speaker_*_test` da cancellare). Closes F-1002, F-1007, F-1015, F-1016, F-720, F-721, F-1412, F-1413, F-1414, F-722.
Decisioni: D-864 «Dispositivi e condivisione (F-1007, F-1015, F-1016)», D-855 «Cassa» e uscite della Jam (F-1002), D-879 «Nome della schermata di collegamento manuale», D-878 «Glossario: togliere e svuotare».
**Specifica visiva**: `../mockups/audit-completo/dispositivi.html` (foglio Dispositivi, Collegamento manuale, Impostazioni > Rete, desktop ~1000 px); foto di oggi in `../mockups/audit-completo/prima/` (`dispositivi.png`, `condivisione.png`, `jam-uscite.png`).
Codice: `lib/ui/screens/share/share_screen.dart`, foglio Dispositivi, `lib/services/jam/speaker_jam.dart`, `lib/ui/screens/jam/speaker_sheets.dart`, `jam_outputs_sheet.dart`, `speaker_jam_tiles.dart`, `settings_pages.dart:742-748`, `library_island.dart:380-384`. Area: `../architettura/sync-backup-jam.md`, `../architettura/ui-e-design.md`.

## Task
- [x] 184.1 Foglio Dispositivi come unico punto (F-1007, F-1016)
  - File: foglio Dispositivi (invio, «Continua qui», Jam, Sincronizza, Trasloco), menu del brano «Invia a un dispositivo» (apre il foglio con il brano già scelto), nuovo `test/ui/devices_sheet_actions_test.dart`.
  - Passi: 1) le azioni di ShareScreen e Sync entrano nel foglio; 2) «Invia» apre su «Tutta la libreria» o sull'ultima scelta, mai su «Selezione (0 brani)» (F-1412); 3) spinner solo durante la ricerca e fidati spenti «non raggiungibile» (F-721); 4) «Jam» nominata dove si inizia e campo codice con nome (F-1413, F-705); 5) FE-057 (ripresa Bluetooth) passa in Impostazioni > Riproduzione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/devices_sheet_actions_test.dart test/ui/devices_sheet_send_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test verdi; invio dal menu del brano in 3 tocchi.
- [x] 184.2 «Collegamento manuale» e `receiveFromLan`
  - File: `share_screen.dart` (solo collegamento manuale IP/PIN e «Ricevi dalla rete locale»), `library_island.dart` (voce del menu), `settings_pages.dart`, ARB (`shareTitle`, `devicesVisibleTitle`, `noDevicesHint`), `test/ui/share_screen_test.dart`, `receive_tab_test.dart`.
  - Passi: 1) schermata ridotta; 2) un solo nome «Ricevi dalla rete locale» con la nota della notifica fissa su Android (F-1015); 3) «Ricezione 0/1» bloccata risolta (F-1007); 4) `receiveFromLan` resta tenuta, nessuna rinomina di chiave.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/share_screen_test.dart test/ui/receive_tab_test.dart test/l10n/arb_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: «Condivisione» non compare più nei menu; protocollo LAN identico (fixture 181.2 verdi).
- [x] 184.3 Cassa unita alle uscite della Jam (F-1002)
  - File: `jam_outputs_sheet.dart` («Usa come cassa» sull'uscita), `lib/services/jam/speaker_jam.dart` e `speaker_monitor.dart` (restano), Impostazioni > Rete (una riga che apre lo stesso foglio); cancellare `speaker_sheets.dart`, `speaker_jam_tiles.dart`, `speaker_banner` se non servono più e i loro test.
  - Passi: 1) la cassa è un tipo di uscita; 2) chiavi `speakerJam.*` tenute (l'aggiunta a `kDeviceBoundKeys` è della fase 190); 3) `whatsNew`: «La cassa Bluetooth ora si sceglie tra le uscite della Jam».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/jam_outputs_sheet_test.dart test/services/jam test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: nessuna schermata propria della cassa; politica `SpeakerJam` verde.
- [x] 184.4 Dispositivi omonimi (F-720, F-1414) e Trasloco coerente (F-722)
  - File: impostazioni dei dispositivi fidati, Amici della Jam, `lib/ui/screens/move/` (stile come le altre schermate, mockup), test `ui/trusted_devices_settings_test.dart`.
  - Passi: 1) omonimi distinguibili (modello, ultima volta visto, impronta breve); 2) «Rimuovi i vecchi» con conferma; 3) «Togli» su un broker con conferma; 4) il Trasloco usa gli stessi mattoni di Impostazioni.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/trusted_devices_settings_test.dart test/ui/move_ui_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: sei dispositivi con lo stesso nome si distinguono; «Rimuovi i vecchi» lascia l'ultimo.
- [ ] 184.5 Prova a due telefoni e documenti (F-1007, F-1016)
  - File: `../architettura/sync-backup-jam.md`, `../features.md` (FE-172/173/174 in FE-183, FE-195/196 in FE-192), `../guida/condivisione.md`.
  - Passi: 1) Mi A3 + Redmi (solo l'app) via `device.sh`, volume 0: invio, «Continua qui», Jam, uscita cassa; 2) con un APK `v1.9.0` sul secondo telefono: invio LAN e Continua compatibili; 3) a fine prova togliere tutto dal Redmi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/ui/devices_sheet_actions_test.dart` + prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: prova passata (o riportata in «Note di deviazione» se il Redmi non è libero).

## Criteri di fine fase
- Test mirati e fixture di filo verdi; analyze pulito; CI verde; goldens confrontati.

## Tocca a te
La prova a due telefoni di 184.5 (invio LAN, «Continua qui», Jam, un telefono con la 1.9.0).
Un invio vero fra i tuoi dispositivi e una Jam con la cassa.

## Note di deviazione
- 184.1: «Invia» senza brani scelti chiede «Tutta la libreria / Scegli brani» invece di ricordare l'ultima scelta (D-909); lo stesso vale per «Avvia condivisione» nel Collegamento manuale. Nel foglio mancano rispetto al mockup la riga «Avvia una Jam» (la Jam parte da un dispositivo, da un invito o da un codice), le pillole di stato e la riga «Sincronizza libreria e preferiti» (Sincronizza è un pulsante per ogni dispositivo abbinato).
- 184.2: causa di «Ricezione 0/1» bloccata (F-1007): la riga contava solo i file finiti; ora segue l'avanzamento del file (a passi di almeno 2 %). Il pulsante dice ancora «Connetti».
- 184.3: restano gli avvisi della politica della cassa (`speaker_sheets.dart`): non sono una schermata della cassa (D-911). Nessuna chiave ARB tolta.
- 184.4: gli omonimi si distinguono con impronta breve e data di abbinamento (modello e ultimo contatto non sono salvati); «Rimuovi i vecchi» tiene il più recente e non toglie mai un dispositivo proprio (D-910).
- `SettingsGroup` e `languageName` spostati in `settings_group.dart`: cicli di import 398 → 390.
- 184.5: **prova a due telefoni non fatta**: il Redmi era occupato da un'altra sessione (`app.haven.test` in esecuzione). Prova a un telefono sul Mi A3 (2026-12-05): foglio Dispositivi da ⋮ e dal menu del brano, Impostazioni > Rete (Dispositivi, Collegamento manuale, Jam sulla cassa), «Avvia condivisione» chiede la scelta, ripresa Bluetooth in Riproduzione, 6 dispositivi omonimi distinti: tutto passato, nessun crash. La prova di invio, «Continua qui», Jam e compatibilità 1.9.0 resta in «Tocca a te».

