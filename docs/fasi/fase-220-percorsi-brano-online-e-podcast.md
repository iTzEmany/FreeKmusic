# Fase 220 — Percorsi: dettagli del brano, risultati online e podcast

## Obiettivo
Un solo foglio «Dettagli» del brano (sceglie i campi per tipo di riga; la Jam lo riusa), foglio azioni da 16 voci riordinato, righe dei risultati online meno affollate, pagina Podcast con errore vero e contesto, artisti seguiti «Da confermare» spiegati, Registro «Da confermare» leggibile oltre al barrato, Radio con le radio salvate in vista, foglio d'import Exportify meno denso.

## Riferimenti
Piano: `../refactor/audit-completo/direzione-funzioni-percorsi-testi-documenti.md` §1 (FE-198, F-1009, F-606), §2 (percorso 7a); `../refactor/audit-completo/analisi.md` (F-724, F-725, F-1403, F-1417, F-1423, F-1408, F-1410). Closes F-1009, F-606, F-724, F-725, F-1403, F-1417, F-1423, F-1408, F-1410.
Decisioni: D-852 «Refactor «audit-completo»: percorsi più usati (flows)», D-878 «Glossario: togliere e svuotare» (Dettagli / Modifica dati).
Codice: `lib/ui/widgets/track_actions.dart` (`_DetailsDialog`, `_OnlineDetailsDialog`, dopo la 209 in file fratelli), `online_song_row.dart`, `podcast` (errore «server non raggiungibile»), `lib/ui/screens/releases/` (artisti seguiti), Registro, Radio, foglio Exportify. Specifica visiva: foto di oggi in `../mockups/audit-completo/prima/` e stile attuale. Area: `../architettura/ui-e-design.md`.

## Task
- [x] 220.1 Foglio «Dettagli» unico (F-1009, F-606)
  - File: nuovo `track_details_sheet.dart` (campi per tipo di riga; niente «Percorso stream:» e «0.0 MB» sulle righe in streaming), `trackInfo` della Jam → «Dettagli», «Modifica dati» per la modifica; cancellare i due dialoghi e i loro test (`track_sheet_61_test` parte).
  - Passi: 1) un foglio; 2) tre ingressi → uno; 3) test per riga libreria, stream, episodio, online.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/track_details_sheet_test.dart test/ui/track_actions_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: `grep -rn "_DetailsDialog\|_OnlineDetailsDialog" lib` vuoto.
- [x] 220.2 Foglio azioni e righe online (F-724, F-725)
  - File: menu azioni del brano (16 voci raggruppate con intestazioni, le più usate in alto), `online_song_row.dart` (forma delle miniature uniforme, un solo chip).
  - Passi: 1) raggruppamento; 2) test dei gruppi; 3) il flusso 7a (4 tocchi) invariato.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/track_actions_test.dart test/ui/online_results_test.dart test/ui/architecture_test.dart test/ui/no_separator_literals_test.dart` + `flutter analyze`
  - Fatto quando: widget test sui gruppi; goldens confrontati.
- [x] 220.3 Podcast: errore vero e contesto (F-1403)
  - File: pagina Scopri/dettaglio podcast (distingue rete assente, server/feed non raggiungibile, feed non valido; la pagina d'errore conserva il titolo e l'azione), test `test/ui/podcast_error_test.dart`.
  - Passi: riprodurre con client finto «La Zanzara»; messaggio con causa e «Riprova»/«Apri il registro».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui/podcast_error_test.dart test/services/podcast` + `flutter analyze`
  - Fatto quando: l'errore non perde il contesto.
- [x] 220.4 Artisti seguiti, Registro, Radio, foglio Exportify (F-1417, F-1423, F-1408, F-1410)
  - File: «Artisti seguiti» (i «Da confermare» non producono avvisi finché non confermati; rumore come «Telefono» escluso), Registro «Da confermare» con «da → a» in testo (non solo il barrato) e avviso se il nuovo è un mix diverso, Radio (le radio salvate sopra le 24 tile; tile con contrasto ≥ 3:1), foglio Exportify (4 passi → 2, URL una volta, «Scegli file CSV» ≥ 48 dp).
  - Passi: un test per ciascuno.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/ui test/providers/releases_test.dart` (file toccati) + `flutter analyze`
  - Fatto quando: widget test verdi.
- [x] 220.5 Documenti (F-1009)
  - File: `../architettura/ui-e-design.md`, `../guida/libreria.md`, `../guida/podcast.md`, `../guida/radio.md`.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineati.

## Criteri di fine fase
- Test mirati verdi, goldens confrontati, CI verde.

## Tocca a te
Guardare le schermate sul telefono (Dettagli, Radio, Podcast con la rete spenta).

## Note di deviazione
(vuoto)
