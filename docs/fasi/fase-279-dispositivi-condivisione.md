# Fase 279 — Dispositivi, condivisione e fogli della Jam

## Obiettivo
Una scheda per dispositivo con stato e azioni; la sincronizzazione dice cosa toglie; il collegamento a mano è diviso in due compiti chiari. Fuori: protocollo fra dispositivi, crittografia, player della Jam, dati salvati.

## Riferimenti
[`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md), [`lavori.html`](../mockups/album-daylist-importa-dispositivi/lavori.html) (Dispositivi V1), `../architettura/sync-backup-jam.md`. Indipendente da 276–278.

## Task
- [ ] 279.1 Rete: test «prima» della riga Dispositivi, verdi sul codice di oggi.
- [ ] 279.2 Dispositivi (F-1931, F-1944, F-1945, F-1886, F-1890, F-1891): schede con stato e azioni che nominano il dispositivo, spenti in fondo, un solo blocco Jam; la riga della Jam attiva, non disegnata, ha i pulsanti sotto il nome.
- [ ] 279.3 Sincronizza playlist (F-1932, F-1933): foglio con il nome del dispositivo, brani tolti in rosso e contati in «Applica e rimuovi N».
- [ ] 279.4 Collega a mano (F-1942, F-1943, F-1884, F-1894, F-1881, F-1883, F-1948): due blocchi, «Indirizzo», segno di attività, conteggio giusto, su PC due colonne.
- [ ] 279.5 Fogli della Jam (F-1892, F-1951, F-1890): «Volume», «Ritardo audio» con una riga d'aiuto, titoli come intestazioni.
  - Comando mirato: `flutter test test/ui/devices_sheet_actions_test.dart test/ui/devices_sheet_send_test.dart test/ui/continue_ui_test.dart test/ui/sync_preview_dialog_test.dart test/ui/share_screen_test.dart test/ui/receive_tab_test.dart test/ui/jam_remote_ui_test.dart test/l10n`
  - Fatto quando: comando verde, `git diff --stat origin/master -- lib/services` vuoto, immagini «Dispositivi» e «Sincronizza» aggiunte.

## Tocca a te
Provare Sincronizza e Invia fra due dispositivi veri.
