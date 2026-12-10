# Fase 216 — Aggiornamenti desktop firmati Ed25519

## Obiettivo
Gli aggiornamenti Windows e AppImage si firmano con una chiave Ed25519: la privata nei segreti GitHub (la crea l'utente), la pubblica nell'app, la verifica con `sodium` (già presente); un file senza firma valida non si installa. Il download usa `.part` con tetto di dimensione, il file verificato si usa subito da una cartella non scrivibile da altri, un nuovo AppImage che non parte non lascia l'utente senza app (il vecchio resta finché il nuovo non è confermato).

## Riferimenti
**Revisione**: reviewer su opus (firma e aggiornamento: crittografia).
Piano: `../refactor/audit-completo/rete.md` §3 (`update_signature_test`) e §7 (installazione vera su Windows e AppImage); `../refactor/audit-completo/analisi.md` (F-1304..F-1307). Closes F-1304, F-1305, F-1306, F-1307.
Decisioni: D-869 «Integrità degli aggiornamenti desktop (F-1304)», D-876 «Refactor «audit-completo»: scelte senza alternative vere» (workflow con permessi minimi, azioni per SHA: la firma si fa nel job `publish`).
Codice: `lib/services/update/update_installer.dart`, `update_providers.dart`, `pickUpdateAsset` (nomi degli asset = contratto), `.github/workflows/release.yml` (si modifica nel worktree principale con Edit), `scripts/`. Area: `../architettura/qualita-e-rilascio.md`, `../architettura/piattaforme.md`.

## Task
- [x] 216.1 Verifica della firma nell'app
  - File: nuovo `lib/services/update/update_signature.dart` (Ed25519 con `sodium`, chiave pubblica in `app_info.dart`), `update_installer.dart`, test nuovo `test/services/update/update_signature_test.dart` con chiave di prova.
  - Passi: 1) asset `<nome>.sig` scaricato accanto; 2) file senza firma o con firma errata → rifiutato con messaggio e riga di log; 3) ordine: scarica in `.part` → verifica firma e SHA-256 → rinomina in cartella privata → installa (F-1305, F-1307); 4) tetto di dimensione.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/update` + `flutter analyze`
  - Fatto quando: firma valida installa, errata no; test `update_installer_test.dart` verdi.
- [x] 216.2 AppImage: il vecchio resta finché il nuovo non parte (F-1306)
  - File: `update_installer.dart` (sostituzione in due tempi: nuovo accanto al vecchio, prova di avvio, poi scambio; ripiego sul vecchio), test con installer finto.
  - Passi: 1) test: nuovo che esce con errore → vecchio intatto; 2) messaggio all'utente.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/update` + `flutter analyze`
  - Fatto quando: nessun caso in cui il vecchio sparisce prima della verifica.
- [x] 216.3 Firma nel workflow di rilascio (F-1304)
  - File: `.github/workflows/release.yml` (job `publish` firma gli asset desktop con la chiave segreta; `permissions` minimi), `scripts/sign_update.py` (o equivalente), test dei nomi degli asset (`pickUpdateAsset`).
  - Passi: 1) l'utente crea la chiave e il segreto (vedi «Tocca a te»); 2) il job produce `.sig` per ogni asset; 3) i nomi degli asset non cambiano.
  - Comando mirato: `python3 scripts/check_docs_links.py` + `~/.claude/scripts/isolate.sh flutter test test/services/update/update_target_test.dart`
  - Fatto quando: un rilascio di prova (tag `-rc`) produce asset e firme valide; **senza il segreto il workflow salta la firma con un avviso e l'app rifiuta l'installazione automatica** (comportamento sicuro).
- [ ] 216.4 Prova e documenti (F-1304)
  - File: `../architettura/qualita-e-rilascio.md`, `../architettura/piattaforme.md`, `../99-rischi-e-fallback.md` (aggiornamenti desktop).
  - Passi: 1) AppImage su Linux sotto Xvfb con rilascio di prova; 2) Windows: nota di prova a mano.
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: prova Linux riportata.

## Criteri di fine fase
- Test mirati verdi, analyze pulito, CI verde.

## Tocca a te
Generare la coppia di chiavi Ed25519, mettere la privata nei segreti GitHub e la pubblica in `app_info.dart` (l'agente prepara il comando); provare l'aggiornamento su un PC Windows.

## Note di deviazione
- **Chiave creata dall'utente il 5/12 (D-900)**: segreto GitHub `UPDATE_SIGNING_KEY` = chiave privata Ed25519 in PEM PKCS#8 (`openssl genpkey -algorithm ed25519`); chiave pubblica grezza (32 byte, base64) da mettere in `app_info.dart`: `/s006F7904IDi9qnOmexpiitxPezP7sIlBfgUE5MdQ4=`. Firma nel job `publish`: `openssl pkeyutl -sign -inkey <pem> -rawin -in <asset> -out <asset>.sig` (64 byte, Ed25519 puro). Prova del formato (5/12, OpenSSL 3.0.13, `cryptography` 41.0.7): firma di `openssl pkeyutl -rawin` verificata con `Ed25519PublicKey.from_public_bytes(<32 byte>)`.
- **216.4 a metà (10/12)**: documenti aggiornati; la prova vera (rilascio `-rc` con il segreto, AppImage sotto Xvfb, installer Windows) richiede un tag: resta nei «Tocca a te». `--appimage-version` è verificato sul sorgente del runtime type2 (`runtime.c` riga 1526, letto il 10/12), non su un'AppImage eseguita; `scripts/package-appimage.sh` scarica appimagetool `continuous`, quindi il runtime non è fissato.
