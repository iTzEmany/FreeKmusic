# Regole di lavoro (obbligatorie)

Scritte per un agente che lavora a task piccoli e precisi. Seguile alla lettera. Le regole di codice in una riga stanno in `CODING_STANDARDS.md`.

## 1. Metodo
1. Lavora **un task per volta**, nell'ordine del documento di fase. Il parallelismo lo regola `/pilot`: al massimo 3 task, a file disgiunti.
2. Prima di scrivere codice, leggi i file che stai per modificare (se esistono).
3. Fai solo ciò che il task chiede. Niente refactoring "già che ci sono", niente funzioni extra.
4. A fine task esegui, in questo ordine:
   `dart run build_runner build --delete-conflicting-outputs` (solo se toccate tabelle drift) →
   `flutter analyze` → i test mirati del cambiamento (`flutter test <file…>`). Devono essere puliti.
   La suite completa (`flutter test`) la esegue la CI.
5. Spunta il task nel file della fase (`docs/fasi/fase-N-*.md`) e scrivi **una riga** di nota se hai deviato dal piano.
6. Se un criterio di verifica non è raggiungibile, **fermati e riportalo**: non aggirarlo.

## 2. Quando fermarti e chiedere all'utente
- Serve `sudo`, installare software di sistema, accettare licenze Android.
- Un telefono fisico: solo il Redmi di test, dopo aver avvisato le altre chat; le regole sono in `.claude/pilot.md` § Telefoni.
- Un pacchetto non esiste / ha API diversa da quella descritta e non trovi un'alternativa ovvia.
- Una scelta cambierebbe lo stack o lo schema DB già definito.
- Un test o `flutter analyze` continua a fallire dopo 2 tentativi diversi.

## 3. Pacchetti e API
- L'elenco dei pacchetti è `pubspec.yaml`. Un pacchetto nuovo richiede una riga D-NN in `decisioni.md` e il via dell'utente; si aggiunge con `flutter pub add <nome>` (versione compatibile).
- Non ricordare le API a memoria: se un nome di metodo/campo del pacchetto non compila, apri il
  sorgente in `~/.pub-cache/hosted/pub.dev/<pacchetto>-<versione>/lib` e usa quello vero.
- Ogni pacchetto "fragile" sta dietro un'interfaccia nostra (es. `TagReader`, `AudioBackend`),
  così si sostituisce senza toccare il resto.

## 4. Stile del codice
- Dart idiomatico, `flutter_lints` attivo, nessun warning ignorato.
- File ≤ 600 righe e metodo `build` ≤ 150 righe, file generati esclusi (D-873). Lo impongono `scripts/guardie.sh` e `test/architecture/ratchet_test.dart` (nessuna eccezione: un file nuovo oltre soglia o uno esistente che cresce è rosso). Estrai sotto-widget con nome.
- Classi immutabili dove possibile (`final`, `const`).
- Nomi in inglese; testi visibili all'utente **sempre** da ARB (`lib/l10n/`).
- Commenti: solo il "perché", mai il "cosa". Niente blocchi commentati.
- Niente `print`. Usa `AppLog.d/i/w/e` (definito in `lib/core/app_log.dart`).

## 5. Errori e asincronia
- Mai `catch (_) {}` vuoto. Cattura l'eccezione, `AppLog.e(...)`, e restituisci/mostra un errore utile.
- Operazioni di I/O o CPU lunghe (scansione, lettura tag di molti file, hash) in un
  `Isolate.run` / `compute`. Il thread UI fa solo UI.
- In un `State`: dopo ogni `await` controlla `if (!mounted) return;` prima di usare `context`.
- Cancella `StreamSubscription`, `Timer`, `TextEditingController`, `ScrollController` in `dispose`.
- Nessuna rete senza timeout e senza `User-Agent` proprio: il client si crea con `newDio` (`lib/services/net/http_factory.dart`), che imposta i timeout.

## 6. Stato e dati
- Stato con Riverpod, provider scritti a mano (niente code-generation Riverpod).
- La **coda di riproduzione è separata dalla lista visualizzata**: la UI passa uno *snapshot*
  della lista al player; cambiare filtro/ordinamento non tocca la coda.
- La UI non parla mai direttamente con SQLite né con il pacchetto audio: solo via repository / `PlayerController`.
- Il DB è la fonte di verità per le modifiche dell'utente (titolo, preferiti, testi). I tag nei file si
  scrivono **solo** con l'opzione `writeTagsToFiles` (spenta di default), attraverso `SafeTagWriter`
  (copia, verifica, backup, `rename` atomico), mai direttamente dal `TagWriter`.
- Non si cancellano mai righe utente (preferiti/playlist/testi) automaticamente: file assenti → `missing = true`.

## 7. Test (obbligatori per la logica pura)
Scrivi test unitari per: pulizia query, scoring iTunes, parser LRC, sanitize filename, `PlayQueue`,
chiave album, logica della scansione (con `TagReader` finto e cartella temporanea), repository (DB in memoria).
I test per singola schermata non sono obbligatori (bastano `flutter analyze` e l'avvio), ma le guardie di convenzione in `test/ui/` (testi, colori, misure, separatori, architettura) lo sono: girano in `scripts/guardie.sh` e in CI.

## 8. Prestazioni (non negoziabili)
- Liste lunghe: `ListView.builder` / `SliverList` con `itemExtent` fisso. Mai `Column` con N figli.
- Copertine: `Image.file(..., cacheWidth: <px logici × devicePixelRatio>)`; mai decodificare a piena risoluzione.
- Ricerca: debounce 250 ms (`kInputDebounce`, `lib/core/constants.dart`), query SQL (non filtrare 5000 elementi in memoria a ogni tasto).
- Nessun `setState` globale per aggiornare la posizione di riproduzione: usa uno stream/provider dedicato
  e ricostruisci solo il widget slider.
- Target: 10.000 brani, scroll fluido, avvio < 2 s con DB già popolato.

## 9. Sicurezza e privacy
- Nessuna chiave API nel codice (le API usate sono pubbliche senza chiave).
- Nessuna telemetria. Le richieste web partono **solo** da un'azione dell'utente o da un lavoro di fondo con interruttore (default: spento).
- Server in ascolto (elenco verificato nel codice; tutti su `0.0.0.0`, porta scelta dal sistema, solo rete locale):
  - **Hub** (`OfferNode`, `lib/services/share/offer_node.dart`): HTTPS per ricezione, sincronizzazione e «Continua qui»; HTTP semplice per le versioni 1.9.0 (offerte, file, `/hello`), che monta anche `/jam`, `/continue` e `/move`; senza identità (certificato non creato) gira solo il server HTTP. Parte con la schermata di condivisione aperta, con «ricevi dalla LAN» attivo o con un lavoro in corso; si ferma quando nessuno lo vuole più.
  - **Jam locale**: rotte `/jam` sul server HTTP dell'hub, tenuto acceso solo a sessione aperta.
  - **Collegamento manuale** (`LanServer`, `lan_server.dart`): HTTPS con PIN e HTTP per la 1.9.0; solo finché la condivisione è attiva, si ferma dopo 10 minuti di inattività.
  - **Jam a distanza**: client MQTT (`mqtt_link.dart`) verso un broker, ma tiene acceso l'hub (`holdJam(remote: true)`, `jam_remote_providers.dart`): vale quanto detto per l'hub.

## 10. Cosa NON fare
- Non riscrivere i tag in-place; non cancellare file musicali dell'utente senza doppia conferma
  esplicita (unica via: pulizia duplicati, in «Controllo libreria»).
- Non usare `dart:html`, WebView, o plugin non supportati su Linux/Windows/Android.
- Non copiare codice Python riga per riga: porta la **logica**, non il testo.
- Non creare documentazione extra non richiesta.
