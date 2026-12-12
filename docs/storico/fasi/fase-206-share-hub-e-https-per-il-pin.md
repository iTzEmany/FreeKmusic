# Fase 206 — `share_hub` a collaboratori e HTTPS per la modalità PIN

## Obiettivo
`ShareHubNotifier` (1170 righe) tiene solo stato: `HubServer`, `HubOffers` (`accept` a passi nominati), `HubPairing`, sweep dei lease accanto a `ContinueLeases`. Poi la modalità PIN passa su HTTPS con l'identità TLS dell'app, HTTP resta per i dispositivi con la 1.9.0; le mappe di `LanGuard` si potano. Router da 214-221 righe a un metodo per rotta.

## Riferimenti
**Revisione**: reviewer su opus (PIN, TLS, rete: area a rischio e crittografia).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §1.7.4; `../refactor/audit-completo/rete.md` §2 A (3, 7) e D (32). Closes F-208 (F-209 unito), F-103, F-112 (router share), F-104.
Decisioni: D-868 «PIN della condivisione LAN in chiaro (F-103)» (HTTPS con l'identità esistente, HTTP per la 1.9.0), D-860 «Refactor «audit-completo»: cosa non si tocca».
Codice: `lib/providers/share_hub.dart`, `lib/services/share/lan_server.dart:162,256-275` (header `x-pin`, `InternetAddress.anyIPv4`), `offers.dart`, `LanGuard`, `ContinueLeases`. Area: `../architettura/sync-backup-jam.md`.

## Task
- [x] 206.1 Sweep dei lease e `HubServer` (F-208)
  - File: sweep lease/notifica in `lib/services/share/` accanto a `ContinueLeases`; nuovo `hub_server.dart` (avvio, rotte, `_ensureRunning`), test `share_lease_sweep_characterization_test`, `share_hub_ensure_running_characterization_test`.
  - Passi: un'estrazione per commit; porta occupata e TLS che non parte invariati.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/services/share` + `flutter analyze`
  - Fatto quando: caratterizzazioni verdi.
- [x] 206.2 `accept` a passi (`HubOffers`) (F-208)
  - File: nuovo `hub_offers.dart`: convalida → riserva nomi con `PartFile` → scarica → pubblica → chiudi.
  - Passi: file che fallisce a metà con «done» al mittente (D-848), annullo, Android 11+ MediaStore, doppio accept: test 181.7 verdi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers/share_hub_accept_characterization_test.dart test/providers/share_hub_receive_test.dart` + `flutter analyze`
  - Fatto quando: comportamento identico.
- [x] 206.3 `HubPairing` e router (F-208, F-112)
  - File: nuovo `hub_pairing.dart` (`_pinOf`, abbinamento); `offers.dart` e `buildRouter` a un metodo per rotta.
  - Passi: come sopra.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/providers test/services/share` + `flutter analyze`
  - Fatto quando: `share_hub.dart` ≤ 600; ratchet aggiornato.
- [x] 206.4 HTTPS per la modalità PIN (F-103)
  - File: `lan_server.dart` e `HubServer` (modalità PIN sul server TLS esistente; l'HMAC di un nonce del server invece del PIN in chiaro se la 1.9.0 non può essere ignorata), client in `lan_client`, test `test/services/share/lan_pin_https_test.dart`.
  - Passi: 1) un client nuovo parla HTTPS con pin per impronta; 2) un client 1.9.0 (fixture) continua a funzionare in HTTP; 3) il PIN non viaggia più in chiaro fra dispositivi nuovi; 4) forza bruta limitata come oggi.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/services/share/wire_lan_offer_test.dart` + `flutter analyze`
  - Fatto quando: flip del test sul PIN; fixture 1.9.0 verdi.
- [x] 206.5 `LanGuard` potato (F-104)
  - File: `LanGuard` (mappe per IP con scadenza), test.
  - Passi: potatura dopo la finestra di blocco.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share/lan_test.dart` + `flutter analyze`
  - Fatto quando: la mappa non cresce oltre il tetto in un test con 10 000 IP.
- [x] 206.6 Prova a due telefoni e documento d'area (F-103)
  - File: `../architettura/sync-backup-jam.md` (HTTPS, hub), `../99-rischi-e-fallback.md` se cambia un rischio.
  - Passi: Mi A3 + Redmi (solo l'app, volume 0) con un APK `v1.9.0`: collegamento manuale con PIN in entrambi i versi; ripulire.
  - Comando mirato: prova adb + `python3 scripts/check_docs_links.py`
  - Fatto quando: prova riportata.

## Criteri di fine fase
- Test mirati e fixture verdi, CI verde.

## Tocca a te
Un collegamento manuale con PIN fra due dispositivi tuoi.

## Note di deviazione
- 206.6 (8/12): prova su Mi A3 + Redmi riuscita in quattro versi: nuovo↔1.9.0 in HTTP con `X-Pin`, nuovo↔nuovo in HTTPS (solo la porta TLS usata), PIN errato rifiutato, blocco dopo 5 errori per circa 60 s. Due difetti minori preesistenti annotati nelle fasi 212 e 223. Limite noto: un intermediario attivo può indovinare offline il PIN (D-981).
