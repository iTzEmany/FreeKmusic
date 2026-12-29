# Fase 278 — Importazione e pulizia: sempre chiaro cosa fare

## Obiettivo
Ogni schermata si apre con lo stato e un'azione principale visibile. Fuori: pagina «Importa una playlist», foglio «Esporta», come si cercano gli abbinamenti.

## Riferimenti
[`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md), [`lavori.html`](../refactor/album-daylist-importa-dispositivi/mockup/lavori.html) (Da sistemare V1). Indipendente da 276, 277 e 279.

## Task
- [x] 278.1 Rete: test «prima» della riga Importazione e pulizia, verdi sul codice di oggi.
- [x] 278.2 Difetti (F-1882, F-1893, F-1899): doppio tocco, rotella infinita, anteprima ferma; ogni errore in `AppLog`.
- [x] 278.3 Importazione in corso (F-1936, F-1939, F-1940, F-1889, F-1883): frase di stato, «Sistema N», filtri su una riga, plurali nelle 6 lingue, righe che osservano solo il proprio stato.
- [x] 278.4 Da sistemare e Abbinamenti (F-1934, F-1935, F-1937, F-1938, F-1896, F-1948): una scheda per brano cercato, solo le differenze utili, dubbi in cima senza cambiare l'ordine della playlist.
- [x] 278.5 Sincronizza da Spotify (F-1930, F-1941, F-1948): «Seleziona tutte», pulsante fisso («Scegli le playlist» a zero).
- [x] 278.6 Pulizia (F-1880, F-1881, F-1897, F-1898, F-1947, F-1949, F-1950): «Ripristina» con «Annulla», titolo corto delle copie, doppioni affiancati, finestre che scorrono, rosso solo sopra zero.
  - Comando mirato: `flutter test test/ui/import_plan_test.dart test/ui/import_review_test.dart test/ui/import_detail_test.dart test/ui/exportify_sync_test.dart test/ui/hidden_tracks_test.dart test/ui/library_check_sections_test.dart test/ui/album_cleanup_test.dart test/l10n`
  - Fatto quando: comando verde e immagine di confronto «Da sistemare» aggiunta.

## Note di deviazione
- 278.6: corretto anche un difetto più vecchio della fase: «Elimina anche i file» cancellava il file di un doppione ripristinato da «Brani nascosti» dopo l'unione.
- 278.4: corretto anche il ritorno in vita di un'importazione annullata, con «Riprova tutti» o scaricando uno solo dei suoi brani (`PlaylistImportService.download`).
- 278.4: «Da sistemare» mostra i brani di tutti i blocchi dell'importazione, così il numero di «Sistema N» coincide.
- 278.6: la pagina dei brani nascosti dice «brani», non «doppioni» come nel mockup: ci finiscono anche brani nascosti dal controllo della libreria.
