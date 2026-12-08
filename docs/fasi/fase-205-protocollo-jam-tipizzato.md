# Fase 205 — Protocollo Jam a file piccoli e `JamMessage` tipizzato

## Obiettivo
`jam_protocol.dart` (1090 righe) si divide in canale, handshake, codici, schema e messaggio (resta come barile di `export`); `JamMessage` diventa una `sealed class` con una sottoclasse per `JamMsg`, costruita nello schema (parse, non validate) con byte sul filo identici (fixture 1.9.0). Guest e ponte leggono campi tipizzati. Router con un metodo gestore per rotta.

## Riferimenti
**Revisione**: reviewer su opus (protocollo e crittografia della Jam a distanza, area a rischio).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.3 (passi 1-8), §1.5 (F-1209); `../refactor/audit-completo/rete.md` §2 A (1, 2). Closes F-116, F-1209, F-112 (router Jam).
Decisioni: D-860 «Refactor «audit-completo»: cosa non si tocca» (Jam compatibile con la 1.9.0).
Codice: `lib/services/jam/remote/jam_protocol.dart`, `remote_jam_guest.dart:338-404`, `jam_bridge_host.dart:386-419`, `jam_host.dart` (`buildRouter` 214-221 righe). Fixture di 181.1. Area: `../architettura/sync-backup-jam.md`.

## Task
- [x] 205.1 Spezzare `jam_protocol.dart` (passi 1-4) (F-116)
  - File: nuovi `jam_channel.dart`, `jam_handshake.dart`, `jam_codes.dart` (QR, annunci, lobby), `jam_schema.dart`; `jam_protocol.dart` diventa barile `export`.
  - Passi: un gruppo per commit, importatori invariati; `wire_jam_*` e `jam_protocol_test` verdi sempre.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam` + `flutter analyze`
  - Fatto quando: fixture 1.9.0 verdi; file ≤ 600.
- [x] 205.2 `sealed class JamMessage` (passi 5-8) (F-1209)
  - File: nuovo `jam_message.dart` accanto al tipo attuale; `_schema` costruisce la sottoclasse e `body`/`type` restano come getter; `remote_jam_guest.dart:338-404` e `jam_bridge_host.dart:386-419` leggono campi tipizzati; poi via `body` dall'API pubblica (resta nel codec); `switch (msg)` esaustivo.
  - Passi: un passo per commit; il test di riscrittura byte per byte verde.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam` + `flutter analyze`
  - Fatto quando: ogni `JamMsg` ha la sua sottoclasse; fixture invariati.
- [x] 205.3 Router a gestore per rotta (F-112 per Jam)
  - File: `jam_host.dart` (`buildRouter` 214 righe → un metodo per rotta), `jam_bridge_host.dart` (ospite/ponte separati per ruolo se ≤ 600 lo richiede).
  - Passi: 1) un metodo per rotta; 2) `rangedFileResponse` già usato (198).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/jam test/services/jam` + `flutter analyze`
  - Fatto quando: `jam_host.dart` ≤ 600; risposte identiche.
- [x] 205.4 Documento d'area (F-116)
  - File: `../architettura/sync-backup-jam.md` (mappa dei file del protocollo).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- `test/jam` e `test/jam/remote` verdi, fixture di filo senza modifiche, CI verde.

## Tocca a te
Una Jam a distanza vera fra due dispositivi dopo la fusione.

## Note di deviazione
- Le parti sono `part of 'jam_wire.dart'` con estensioni su `JamProtocol`/`JamHost` (spostamento di codice, nessuna chiamata cambiata); la radice è `jam_wire.dart`, `jam_protocol.dart` è il barile.
- `JamMessage.body` resta `@visibleForTesting` (i fixture `wire_jam_*` lo confrontano): fuori dall'uso di produzione, non dall'API per i test.
- `jam_bridge_host.dart` non spezzato (725, eccezione esistente invariata): non serviva per `jam_host.dart` ≤ 600.
