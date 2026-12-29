# Fase 279 — Dispositivi, condivisione e fogli della Jam

## Obiettivo
Una scheda per dispositivo con stato e azioni; la sincronizzazione dice cosa toglie; il collegamento a mano è diviso in due compiti chiari. Fuori: protocollo fra dispositivi, crittografia, player della Jam, dati salvati.

## Riferimenti
[`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md), [`lavori.html`](../refactor/album-daylist-importa-dispositivi/mockup/lavori.html) (Dispositivi V1), `../../architettura/sync-backup-jam.md`. Indipendente da 276–278.

## Task
- [x] 279.1 Rete: test «prima» della riga Dispositivi, verdi sul codice di oggi.
- [x] 279.2 Dispositivi (F-1931, F-1944, F-1945, F-1886, F-1890, F-1891): schede con stato e azioni che nominano il dispositivo, spenti in fondo, un solo blocco Jam; la riga della Jam attiva, non disegnata, ha i pulsanti sotto il nome.
- [x] 279.3 Sincronizza playlist (F-1932, F-1933): foglio con il nome del dispositivo, brani tolti in rosso e contati in «Applica e rimuovi N».
- [x] 279.4 Collega a mano (F-1942, F-1943, F-1884, F-1894, F-1881, F-1883, F-1948): due blocchi, «Indirizzo», segno di attività, conteggio giusto, su PC due colonne.
- [x] 279.5 Fogli della Jam (F-1892, F-1951, F-1890): «Volume», «Ritardo audio» con una riga d'aiuto, titoli come intestazioni.
  - Comando mirato: `flutter test test/ui/devices_sheet_actions_test.dart test/ui/devices_sheet_send_test.dart test/ui/continue_ui_test.dart test/ui/sync_preview_dialog_test.dart test/ui/share_screen_test.dart test/ui/receive_tab_test.dart test/ui/jam_remote_ui_test.dart test/l10n`
  - Fatto quando: comando verde, `git diff --stat origin/master -- lib/services` vuoto, immagini «Dispositivi» e «Sincronizza» aggiunte.

## Tocca a te
Provare Sincronizza e Invia fra due dispositivi veri.

## Note di deviazione
- 279.2: i dispositivi vicini non associati tengono «Invia» e «Jam» (il mockup mostra solo «Associa»); «Continua qui» resta anche quando l'altro è in pausa. Così non si perde nulla di quello che c'era.
- 279.2: con una Jam attiva «Invita» sta nel suo blocco, e le altre voci Jam non compaiono.
- 279.3: «Chiedi i brani mancanti» applicava già le rimozioni senza dirlo: ora anche quel pulsante le conta ed è in rosso; le playlist eliminate compaiono per nome.
- 279.3: una sincronizzazione alla volta; se il dispositivo viene riassociato o tolto a foglio aperto non si applica nulla.
- 279.4: una parola sola, «associare», al posto di «abbinare».
- Su PC il foglio resta una finestra centrata, non un pannello a destra come nel mockup.
