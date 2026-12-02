# Fase 177 — Controllo della libreria e versione migliore

## Obiettivo
Una pagina «Controllo della libreria» (dal menu ⋮ della Libreria) conta i problemi (copertine, testi e tag mancanti, file spariti o rotti, bassa qualità, doppioni, brani non più disponibili online) e li corregge in blocco;
un brano di bassa qualità si sostituisce con una versione migliore tenendo playlist, ascolti, preferito e testi, con il vecchio file nel cestino dell'app per 30 giorni. Restano fuori: notifiche dei problemi, doppioni per impronta audio,
invio dei brani «non presenti su <dispositivo>». Idee I-12, I-13.

## Riferimenti
Requisiti R-346…R-358 in `../feature/feature-libreria-e-regole.md`; R-365 (testi di pagina, categorie e foglio di confronto) e R-366 (regressione su spariti, nascosti, arricchimento, doppioni) per le parti di questa fase, il resto chiude nella 178.
Decisioni del kickoff del 30/11: D-793 (Controllo della libreria (I-12)), D-794 (Versione migliore (I-13)), D-795 (Doppioni nel controllo della libreria (I-12)), D-800 (Aspetto di controllo della libreria e versione migliore (I-12, I-13)), D-802 (Architettura dei pacchetti A-E).
Architettura: `../architettura/libreria-e-dati.md` § «Libreria e regole (I-12, I-13, I-14, I-16) — progetto» (parti «Controllo della libreria» e «Versione migliore»). Rischi R122…R125, R127, R129 in `../99-rischi-e-fallback.md`. Nessuna migrazione (il cestino sta su file, non nel DB).
**Specifica visiva**: mockup B «Salute della libreria» approvato, `../mockups/libreria-e-regole/b-salute/index.html` (in testa «N di M in ordine» con barra al vero rapporto, conteggi come cifre grandi da toccare, elenco con «Arricchisci» come azione principale e le altre come chip, doppioni affiancati; desktop come da mockup).
Nel foglio di confronto «Sostituisci» è il pulsante **chiaro**, non viola; «Scarta» secondario. Token e icone del set dell'app, nessun token nuovo.
Codice: colonne di `tracks` (`bitrateKbps`, `hasCover`, `lyricsPlain`/`lyricsSynced`, `missing`, `ignored`, `kind`, `durationMs`), `missing_tracks_screen.dart`, `hidden_tracks_screen.dart`, `lib/services/library/duplicate_finder.dart`, `duplicate_cleanup.dart` (fase 21),
`DuplicateRepository.merge`, `EnrichmentService`/`enrich_parts.dart` (D-117, D-121), `SafeTagWriter`, `TrackEditor.writeToFiles`, `YoutubeService.download`, `DownloadFormat.original`, `preview_player.dart`, `TagReader`, `MediaDeleteBridge` (R72), `startupSettledProvider`, `track_actions.dart`.

## Task
- [x] 177.1 Una sola tolleranza dei doppioni (3 s)
  - File: costante unica in `lib/services/library/duplicate_finder.dart` (3 s), usata anche da `duplicate_cleanup.dart` (oggi 2 s) e dai suoi test, test `test/services/library/duplicate_finder_test.dart` e `test/data/duplicate_merge_test.dart`.
  - Passi: 1) sostituire i due valori con la costante; 2) `duplicate_finder` e `DuplicateRepository.merge` riusati senza altre modifiche (R122); 3) aggiornare solo i casi dei test della fase 21 che dipendevano dai 2 s, annotando la riga nelle note di deviazione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library test/data/duplicate_merge_test.dart test/ui/album_cleanup_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: «Perché» / «perche» stesso artista, 200 s e 202 s → un gruppo; 200 s e 205 s → nessuno (R-351); gruppo di 2, B in una playlist con 5 ascolti → tieni A: A nella playlist al posto di B, 5 ascolti su A, B nascosto, file di B presente (R-352, codice di oggi).
- [x] 177.2 Repository del controllo e disponibilità online
  - File: nuovo `lib/data/repositories/library_health_repository.dart` (un conteggio SQL per categoria su righe `kind` 0 non nascoste: senza copertina, senza testo, tag mancanti, spariti, rotti, bassa qualità `bitrate_kbps < 128`, doppioni via `duplicate_finder` in `Isolate.run`),
    nuovo `lib/services/library/stream_availability.dart` (risolutore iniettabile, in serie, 1 s fra due, stop su 429; esito in memoria, «non controllata» finché non si preme «Controlla»), provider in `lib/providers/`,
    test nuovi `test/data/library_health_repository_test.dart`, `test/services/library/stream_availability_test.dart`.
  - Passi: 1) un brano per categoria nel DB di prova, uno nascosto non si conta; 2) elenco dei brani per categoria; 3) solo gli esiti certi («video non disponibile/rimosso») contano come non disponibili, gli errori di rete restano «non controllato» (R127); 4) misura dei tempi su un DB da 10.000 brani (R129).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/data/library_health_repository_test.dart test/services/library/stream_availability_test.dart test/data/performance_lists_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: ogni categoria conta 1 e il suo elenco mostra quel brano, il nascosto non si conta (R-346, R-347); 96 kbps → bassa, 192 → no (R-353, parte kbps); risolutore finto con 3 sorgenti e 1 sparita → categoria con 1, senza «Controlla» → «non controllata» (R-348);
    conteggi su 10.000 brani sotto la soglia scelta (< 2 s, R129).
- [x] 177.3 Pagina «Controllo della libreria» e azioni in blocco
  - File: nuovo `lib/ui/screens/library/library_health_screen.dart` (e sotto-widget `health_*.dart`, ≤ ~300 righe ciascuno) come il mockup B, voce nel menu ⋮ della Libreria con il numero totale dei problemi, elenchi per categoria, doppioni affiancati con «Tieni questo» (→ `DuplicateRepository.merge`),
    barra delle azioni (arricchisci, cerca copertina, nascondi = `ignored = 1`, togli dalla libreria solo spariti e non disponibili, scrivi i tag nei file solo con `writeTagsToFiles` acceso via `TrackEditor.writeToFiles`), conteggi che si aggiornano dopo un'azione,
    test nuovo `test/ui/library_health_screen_test.dart`.
  - Passi: 1) conteggi calcolati all'apertura fuori dal thread UI, doppioni mostrati per ultimi con il loro spinner; 2) «Controlla» con avanzamento per i non disponibili; 3) «Togli» con conferma e numero (R127), per i `kind` 2 `setSaved(false)` col suo tombstone di oggi;
    4) «arricchisci» non tocca ciò che è messo a mano (D-117, D-121); 5) confronto a occhio con il mockup B a 360 e 1440.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/library_health_screen_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: voce con il numero (R-346); arricchisci su 3 brani con uno con copertina messa a mano → quella resta; «scrivi i tag» con la scrittura spenta → nessuna scrittura; «togli» assente per i brani con file (R-349);
    nascondi 2 brani → la categoria scende di 2 (R-350); screenshot a 360 e 1440 senza differenze di struttura dal mockup B.
- [x] 177.4 Ricerca e download della versione migliore (flavor full)
  - File: nuovo `lib/services/library/better_version.dart` (ricerca con il matcher della ricerca intelligente su titolo e artista, download con `YoutubeService.download` e `DownloadFormat.original` alla qualità più alta in `<appSupportDir>/better/`, mai in una cartella della musica;
    confronto: kbps, durata, formato letti da `TagReader`; «troncato» = più corto di oltre 10 s della versione online, solo dopo la ricerca), test nuovo `test/services/library/better_version_test.dart` con downloader e `TagReader` finti.
  - Passi: 1) voce «Cerca una versione migliore» solo nel flavor full (menu del brano con file e dall'elenco «Bassa qualità»); 2) libreria non toccata durante il download; 3) «Scarta» cancella solo il file temporaneo dentro `better/` (guardia come R115).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library/better_version_test.dart test/ui/track_actions_test.dart` + `flutter analyze`
  - Fatto quando: test verdi: voce presente nel flavor full e assente nel lite, file scaricato in `better/`, libreria invariata (R-354); versione online più lunga di 15 s → risultato segnato «troncato» (R-353, parte durata); file sentinella fuori da `better/` mai toccato.
- [x] 177.5 Cestino dell'app e «Sostituisci»
  - File: nuovo `lib/services/library/app_trash.dart` (cartella `<appSupportDir>/trash/<trackId>-<ms>/` con il vecchio file e `meta.json` scritto per ultimo: percorso originale e colonne vecchie `format`, `bitrate_kbps`, `size_bytes`, `mtime_ms`, `duration_ms`, `sha256`, campionamento),
    flusso di sostituzione in `better_version.dart`, «Ripristina» e pulizia dopo 30 giorni all'avvio (`startupSettledProvider`, orologio iniettabile), scrittura dei tag via `SafeTagWriter` solo con la scrittura accesa, Android via `MediaDeleteBridge` e MediaStore, test nuovo `test/services/library/app_trash_test.dart` e `better_version_replace_test.dart`.
  - Passi: 1) ordine fisso: copia nel cestino verificata per dimensione → nuovo file accanto al vecchio (stesso nome, nuova estensione) → stessa riga aggiornata in una transazione (`path`, `format`, `bitrate_kbps`, `size_bytes`, `mtime_ms`, `duration_ms`, `sha256 = null`) → cancellazione del vecchio → tag;
    2) errore o rifiuto a un passo → si torna indietro (nuovo file cancellato, riga invariata) e se il vecchio non si cancella la sostituzione si annulla e lo dice (R123, R124); 3) la pulizia cancella solo dentro `trash/` e `better/`;
    4) prova sul telefono del dialogo di sistema di Android e del `RELATIVE_PATH` (da verificare, R123).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/library/app_trash_test.dart test/services/library/better_version_replace_test.dart test/services/library test/services/tags` + `flutter analyze`
  - Fatto quando: test verdi: brano in 2 playlist con 10 ascolti → dopo la sostituzione stesso id, 2 playlist, 10 ascolti, bitrate nuovo, vecchio file nel cestino (R-356); orologio finto: dopo 31 giorni file cancellato, «Ripristina» al giorno 5 → vecchio file al suo posto con bitrate vecchio (R-357);
    scrittura tag spenta → nessuna chiamata a `SafeTagWriter`, accesa → una chiamata con i valori del brano (R-358); cancellazione che fallisce → riga invariata e nessun doppione; file sentinella intatto.
- [x] 177.6 Foglio di confronto e voci nei menu
  - File: nuovo `lib/ui/screens/library/better_version_sheet.dart` come il mockup B (vecchio e nuovo affiancati, ascolto di entrambi con `preview_player.dart`, kbps, durata, formato, segno «troncato»; **«Sostituisci» pulsante chiaro**, «Scarta» secondario),
    voce nel menu del brano con file (flavor full) e nell'elenco «Bassa qualità», voce «Cestino» con «Ripristina» (nella pagina del controllo o nelle impostazioni, come da mockup), test nuovo `test/ui/better_version_sheet_test.dart`.
  - Passi: 1) anteprima obbligatoria prima di «Sostituisci»; 2) «Scarta» → file temporaneo cancellato, brano invariato; 3) errori mostrati con la causa (rete, cancellazione rifiutata); 4) confronto a occhio col mockup a 360 e 1440.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/better_version_sheet_test.dart test/ui/track_actions_test.dart test/ui/architecture_test.dart` + `flutter analyze`
  - Fatto quando: test widget verdi: foglio con i valori vecchio e nuovo, «Sostituisci» attivo solo dopo la comparsa del confronto, «Scarta» → file temporaneo cancellato e brano invariato (R-355).
- [x] 177.7 Testi, regressioni e documento d'area
  - File: ARB in `lib/l10n/` (it/en/de/es/fr/pt) e semantiche di pagina, categorie, foglio di confronto, test `test/ui/talkback_labels_test.dart`, `../architettura/libreria-e-dati.md` (parti «Controllo» e «Versione migliore» da «progetto» a costruito; la scelta aperta sul confronto di durata risolta),
    `../feature/feature-libreria-e-regole.md` (colonna «Fase» per R-346…R-358, R-365/R-366 per la parte 177).
  - Passi: 1) chiavi in sei lingue, `flutter gen-l10n` senza diff; 2) etichette TalkBack; 3) test di oggi su spariti, nascosti, arricchimento, pulizia doppioni senza modifiche ai casi esistenti (salvo la costante di 177.1); 4) spunte.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/talkback_labels_test.dart test/ui/library_health_screen_test.dart test/ui/better_version_sheet_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: chiavi in sei lingue e semantiche verificate (R-365, parte della 177); test di oggi verdi (R-366, parte della 177); R-346…R-358 con la fase 177.

## Criteri di fine fase
- Test mirati verdi e CI verde (suite completa).
- Prova sul telefono di prova (Mi A3): sostituire un brano di prova di bassa qualità con volume 0, controllare il dialogo di sistema, il cestino e il ripristino; nessun altro file toccato.

## Tocca a te
Ascoltare vecchio e nuovo nel foglio di confronto su un brano che conosci (R125) e decidere se la soglia di 128 kbps per «bassa qualità» ti va bene.

## Note di deviazione
- 177.1: `duplicate_cleanup.dart` non aveva una tolleranza di 2 s propria: è cambiata solo la costante del finder; dei test è cambiato solo un titolo (2 s → 3 s).
- «Tag mancanti» comprende anche anno e genere (R-347): sulle librerie vere i conteggi sono più alti.
- «Bassa qualità» esclude i formati lossless.
- Differenze dal mockup B: «Cerca copertina» solo con un brano selezionato; doppioni un gruppo alla volta con gli altri elencati sotto (niente tabella desktop, niente conteggio playlist); riga del cestino sotto le celle a entrambe le larghezze; «Bassa qualità» è un elenco con «Versione migliore» per riga e senza barra in blocco; il titolo del foglio mostra solo il titolo (niente copertina né artista); righe del cestino senza barra della durata.
- «Sostituisci» richiede che il nuovo file sia stato ascoltato; il controllo di disponibilità annullato scarta i risultati parziali.
- Sostituzione con stessa estensione senza distinzione di maiuscole su Windows: scritta, non provata su Windows.
- Confronto a occhio con il mockup: a 360 sul Mi A3 la pagina ha la stessa struttura del mockup B (cifra grande «N di M», barra, frase, griglia a due colonne nello stesso ordine, «Controlla», riga del cestino, voce nel menu con il numero); l'app era in tema chiaro, il mockup è scuro. Il mockup ha solo cornici da telefono: a 1440 non c'è nulla da confrontare.
- Breaker di fase sul Mi A3: «Sostituisci» falliva per i brani nelle vere cartelle della musica (scrittura con dart:io senza permesso, Android 11); ora nuovo file e ripristino passano da MediaStore (`MediaPublishBridge.publishAt`) nella cartella del file originale. Provato su un mp3 di prova a 64 kbps in `Music/zz-freekmusic-test/`: dialogo di sistema con il solo file di prova, opus a 187 kbps al suo posto, playlist intatta, «Ripristina» → mp3 originale (stessi byte). Con la stessa estensione il vecchio file si cancella prima e il nuovo si pubblica dopo (MediaStore altrimenti lo rinominerebbe «(1)»); se la pubblicazione fallisce il vecchio torna dal cestino: provato solo con test finti. Scheda SD non provata.
- «Ripristina» di un brano non più nella libreria viene rifiutato e non scrive nulla.
