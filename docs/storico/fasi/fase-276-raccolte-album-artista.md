# Fase 276 — Album, artista e raccolte: copertine in primo piano

## Obiettivo
Una sola testata, con copertina grande sul telefono, per album, artista, playlist, Preferiti, smart e podcast; ogni brano con la sua copertina e il segno sopra; tutti i brani di un artista raggiungibili. Fuori: Daylist (277), dati salvati.

## Riferimenti
Analisi e scelte: [`analisi.md`](../refactor/album-daylist-importa-dispositivi/analisi.md). Aspetto: [`ascolto.html`](../refactor/album-daylist-importa-dispositivi/mockup/ascolto.html). Area: `../../architettura/ui-e-design.md`.

## Task
- [x] 276.1 Rete: test «prima» della riga Raccolte, verdi sul codice di oggi.
  - Comando mirato: `flutter test test/ui/collection_pages_test.dart test/ui/artist_screen_test.dart test/ui/artist_page_test.dart`
- [x] 276.2 Testata (F-1905, F-1906, F-1907, F-1915, F-1917): `widgets/collection_header.dart` con copertina 200 sopra e titolo sotto sul telefono; su PC di fianco; un formato dei dati, generi anche sul telefono, titolo in alto solo scorrendo anche online.
  - Attenzione: `collection_header.dart` è a 520 righe su 600 (`test/architecture/ratchet`).
  - Fatto quando: a 360 e testo 200 % niente tagli in album, artista, playlist, Preferiti, smart, podcast.
- [x] 276.3 Righe (F-1902, F-1903, F-1885): copertina piccola in ogni elenco, spunta e «+» in basso a destra sulla copertina; in un album riga A del mockup (numero, poi copertina da 40 con area di tocco da 48), altrove copertina da 48; su PC niente colonne album e artista ripetute nell'album (artista, playlist e Daylist tengono la tabella con le colonne di oggi, anche se il mockup non le mostra); link all'artista da 48.
- [x] 276.4 Artista (F-1904, F-1908, F-1909): stessa testata in locale e online, «Segui» / «Segui già» al posto della campanella, album come sottotitolo, discografia a griglia con `AlbumCard`.
- [x] 276.5 «Tutti i brani» dell'artista (F-1900): pagina con tutti i brani in libreria, ordinabile, aperta da «Tutti» nelle due pagine.
- [x] 276.6 Profili uniti (F-1879, F-1912, e la parte artista di F-1883 e F-1890): «Separa» attivabile con TalkBack, mai «UC…», titoli come intestazioni.
  - Comando mirato (276.2–276.6): `flutter test test/ui/collection_pages_test.dart test/ui/collection_header_test.dart test/ui/album_screen_test.dart test/ui/online_album_header_test.dart test/ui/artist_screen_test.dart test/ui/artist_page_test.dart test/ui/track_table_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart`
  - Fatto quando: comando verde, `flutter analyze` pulito, aspetto uguale al mockup nelle foto di `scripts/shots.sh`.

## Note di deviazione
- 276.4: griglia anche con pochi album (supera D-33); artista senza ascolti: «Più ascoltati» diventa «Tutti i brani».
