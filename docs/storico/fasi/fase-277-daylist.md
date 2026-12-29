# Fase 277 — Daylist come le altre raccolte

## Obiettivo
La Daylist usa la testata e le righe comuni, dice quanto dura e non sembra vuota mentre carica. Fuori: come si scelgono i brani.

## Riferimenti
Dopo la 276. [`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md), [`ascolto.html`](../refactor/album-daylist-importa-dispositivi/mockup/ascolto.html) (senza striscia delle fasce).

## Task
- [x] 277.1 Rete: test «prima» della riga Daylist, verdi sul codice di oggi.
- [x] 277.2 Pagina (F-1901, F-1910, F-1911, F-1914, F-1895): `CollectionHeader`, righe comuni su telefono e PC, durata totale, niente etichette dei generi, lista pigra.
- [x] 277.3 Stati e scheda in Home (F-1888, F-1913, F-1916, F-1896): caricamento, errore e vuota distinti, con «Impostazioni Daylist»; ora del cambio mai tagliata.
- [x] 277.4 Impostazioni (F-1878, F-1887): umori leggibili e modificabili con TalkBack, colonna dell'ora che regge il 200 %.
  - Verifica: una fascia spenta non deve comparire in «Si aggiorna alle… con…».
  - Comando mirato: `flutter test test/ui/daylist_ui_test.dart test/ui/text_scale_2x_test.dart test/ui/architecture_test.dart`
  - Fatto quando: comando verde e immagini di confronto Daylist aggiunte.

## Note di deviazione
- 277.2: «Si aggiorna alle…» e la scheda in Home indicano la prossima fascia accesa, con la sua ora di inizio; la Daylist di adesso finisce comunque all'ora della fascia successiva, anche se è spenta.
- 277.2: il «⋮» di un brano suggerito offre solo «Non mi piace» (brano o artista), come prima; «Playlist», citata nell'analisi, non c'era.
- 277.2: la durata è su ogni riga anche sul telefono, solo nella Daylist; le playlist restano senza.
- 277.3: quattro stati distinti (caricamento, errore, fascia spenta, pochi brani) invece di tre.
