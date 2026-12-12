# Fase 212 — Robustezza di «Continua qui», Jam e collegamento MQTT

## Obiettivo
Correggere i difetti piccoli ma reali dei servizi di passaggio fra dispositivi, ora che i file sono spezzati: il timeout di 20 s di «Continua qui» deve fermare davvero il passaggio, un `/release` perso non lascia vivo il lease, la tabella dei lease e `revoke*` si comportano, `JamBridge` raggiunge `unreachable` dopo una perdita di connessione, `MqttClientLink` non lancia NPE né uccide il socket con due `connect()` e chiude i suoi controller con un tetto sul payload. Compatibilità con la 1.9.0 invariata.

## Riferimenti
Piano: `../refactor/audit-completo/analisi.md` (area continue e jam/mqtt); `../refactor/audit-completo/rete.md` §2 A (4) e §7 (prove con due telefoni). Closes F-1308, F-1309, F-1310, F-1311, F-1312, F-1313, F-1314, F-117 (F-1315 unito).
Decisioni: D-860 «Refactor «audit-completo»: cosa non si tocca» (Jam e Continua compatibili con la 1.9.0), D-854 «Jam a distanza MQTT (F-1001)».
Codice: `lib/services/share/continue_leases.dart`, `continue_routes.dart`, `lib/providers/continue_*`, `lib/services/jam/remote/{jam_bridge,mqtt_link}.dart`, `remote_jam_guest.dart`. Area: `../architettura/sync-backup-jam.md`. Revisione di fase: reviewer ad alto sforzo (protocollo Jam).

## Task
- [x] 212.1 «Continua qui»: timeout, rilascio, lease (F-1308, F-1309, F-1310, F-1311)
  - File: `continue_routes.dart`/controller (timeout 20 s che ferma il corpo del passaggio, non solo il flag `busy`), `/release` con ritentativo e scadenza breve del lease (oggi fino a 12 h), `ContinueLeases` (tabella senza `peerId` riusata o sostituita; `revoke*` chiamano `onRevoked` solo se hanno tolto qualcosa), test `test/services/share/continue_leases_test.dart`, `continue_routes_test.dart`.
  - Passi: un test che riproduce ciascun difetto (rosso) e la correzione, un commit per difetto.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/providers/continue_controller_test.dart test/services/share/wire_continue_snapshot_test.dart` + `flutter analyze`
  - Fatto quando: passaggio interrotto dal timeout non continua in background; fixture Continua invariati.
- [x] 212.2 `MqttClientLink` e `JamBridge` (F-1312, F-1313, F-1314, F-117)
  - File: `mqtt_link.dart` (`publish`/`subscribe` senza `_c!`: stato «non connesso» tipizzato; due `connect()` concorrenti serializzati; controller chiusi; tetto sul payload prima della decodifica), `jam_bridge.dart` (stato `unreachable` dopo la perdita), UI «non raggiungibile», test `test/jam/remote/mqtt_link_test.dart`, `jam_bridge_test.dart`.
  - Passi: test per ogni difetto; correzione; l'ospite non resta su «connesso».
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam/remote` + `flutter analyze`
  - Fatto quando: perdita di rete simulata → l'ospite vede «non raggiungibile» entro il timeout; nessun NPE.
- [x] 212.3 Prova a due telefoni e documento d'area (F-1308, F-1312)
  - File: `../architettura/sync-backup-jam.md`.
  - Passi: Mi A3 + Redmi (solo l'app, volume 0): Continua qui con rete spenta a metà; Jam a distanza con perdita di rete; ripulire.
  - Comando mirato: prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: prova riportata.

## Criteri di fine fase
- Test mirati e fixture verdi, analyze pulito, CI verde.

## Tocca a te
Una Jam a distanza con un amico vero.

## Note di deviazione
- Bug preesistenti di `accept` (`hub_offers.dart`) trovati nel passo 206, rimasti com'erano nel refactor: due `accept` in contemporanea scaricano due volte; annullare sull'ultimo elemento dà comunque «done»; `decline` non controlla lo stato dell'offerta; una `LanException` a metà file non invia «done» al mittente.
- Ricezione manuale con PIN (prova a due telefoni del passo 206): dopo un collegamento fallito (PIN errato o blocco) la pagina mostra l'errore ma tiene la lista «Connesso a …» e il tasto di download del collegamento precedente; nessuna riga di log quando l'accesso HTTPS col PIN riesce (aggiungerla aiuta le prove).
- Prova a due telefoni (212.3): l'apply del ricevente misurato 0,2-3,2 s per tracce LAN/locali. Una traccia online non in cache falliva a 6,0 s (`kContinueApplyTimeout`) perché `HandlerContinuePlayer.write` aspettava la risoluzione dello stream (NewPipe ~2 s + yt-dlp 17-21 s): ora la scrittura si chiude con la coda impostata e l'elemento online parte da solo (errori in `AppLog`); catena dei timeout invariata.
- Aperto (preesistente): rimbalzo LAN, la coda 94 passa a 17 perché le voci senza `TrackRef` vengono scartate in `continue_snapshot.dart`.
