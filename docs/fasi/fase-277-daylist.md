# Fase 277 — Daylist come le altre raccolte

## Obiettivo
La Daylist usa la testata e le righe comuni, dice quanto dura e non sembra vuota mentre carica. Fuori: come si scelgono i brani.

## Riferimenti
Dopo la 276. [`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md), [`ascolto.html`](../mockups/album-daylist-importa-dispositivi/ascolto.html) (senza striscia delle fasce).

## Task
- [ ] 277.1 Rete: test «prima» della riga Daylist, verdi sul codice di oggi.
- [ ] 277.2 Pagina (F-1901, F-1910, F-1911, F-1914, F-1895): `CollectionHeader`, righe comuni su telefono e PC, durata totale, niente etichette dei generi, lista pigra.
- [ ] 277.3 Stati e scheda in Home (F-1888, F-1913, F-1916, F-1896): caricamento, errore e vuota distinti, con «Impostazioni Daylist»; ora del cambio mai tagliata.
- [ ] 277.4 Impostazioni (F-1878, F-1887): umori leggibili e modificabili con TalkBack, colonna dell'ora che regge il 200 %.
  - Verifica: una fascia spenta non deve comparire in «Si aggiorna alle… con…».
  - Comando mirato: `flutter test test/ui/daylist_ui_test.dart test/ui/text_scale_2x_test.dart test/ui/architecture_test.dart`
  - Fatto quando: comando verde e immagini di confronto Daylist aggiunte.
