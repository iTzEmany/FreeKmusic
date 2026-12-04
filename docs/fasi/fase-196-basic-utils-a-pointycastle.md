# Fase 196 — `basic_utils` sostituito da `pointycastle`

## Obiettivo
Via `basic_utils`: `pointycastle` (già transitivo, già in ogni build) diventa dipendenza diretta e il codice nostro fa solo DER/PEM per la chiave EC P-256, la CSR, il certificato autofirmato X.509 e la firma/verifica ECDSA delle richieste fra dispositivi. Firma e certificato restano verificabili dai peer con la 1.9.0 e le identità esistenti si leggono senza rigenerarle.

## Riferimenti
**Revisione**: reviewer su opus (crittografia).
Piano: `../refactor/audit-completo/direzione-struttura-dati-dipendenze.md` §3.3; `../refactor/audit-completo/rete.md` §2 A (7: fixture TLS/ECDSA). Closes F-853.
Decisioni: D-891 «`basic_utils` → `pointycastle` (F-853)», D-860 «Refactor «audit-completo»: cosa non si tocca» (compatibilità con la 1.9.0).
Codice: `lib/services/share/device_identity.dart`, `request_signing.dart`, `pubspec.yaml`. Dipende dai fixture 181.2. Area: `../architettura/sync-backup-jam.md`.

## Task
- [ ] 196.1 Codec DER/PEM e certificato (senza cambiare i byte verificabili) (F-853)
  - File: nuovi `lib/core/crypto/der.dart`, `lib/core/crypto/x509_self_signed.dart` (SEQUENCE/INTEGER/OID/BIT STRING, PKCS#8 e SPKI, TBSCertificate; ~200 righe), test nuovo `test/core/crypto/der_test.dart`.
  - Passi: 1) test prima con i fixture 1.9.0 (certificato e chiavi generati da `basic_utils`); 2) il codice nuovo li legge e riscrive gli stessi byte dove deterministico; 3) il certificato nuovo si carica in `SecurityContext` di `dart:io`; 4) `pointycastle` dichiarato in `pubspec.yaml` (una riga D-NN).
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/core/crypto test/services/share/wire_tls_pairing_test.dart` + `flutter analyze`
  - Fatto quando: certificato e firme nuovi verificati dal codice vecchio e viceversa (fixture).
- [ ] 196.2 `device_identity.dart` e `request_signing.dart` passano al codice nuovo (F-853)
  - File: i due file, `test/services/share/{pairing,request_signing,lan}_test.dart`.
  - Passi: 1) identità esistente (file PEM di oggi) letta senza rigenerarla; 2) firma ECDSA P-256 interoperabile; 3) un commit per file.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share` + `flutter analyze`
  - Fatto quando: tutti i test di `test/services/share` verdi senza modifiche.
- [ ] 196.3 Via `basic_utils` e prova fra dispositivi (F-853)
  - File: `pubspec.yaml`, `pubspec.lock`, `../architettura/00-panoramica.md`.
  - Passi: 1) togliere il pacchetto; 2) Mi A3 (nuovo) + Redmi con l'APK `v1.9.0` (solo l'app): abbinamento, invio LAN e Continua in entrambi i versi; 3) ripulire.
  - Comando mirato: `~/.claude/scripts/isolate.sh flutter test test/services/share test/core/crypto` + `JAVA_HOME=~/.jdks/jbr-17.0.14 PATH=$JAVA_HOME/bin:$PATH flutter build apk --debug`
  - Fatto quando: abbinamento riuscito fra nuovo e 1.9.0 (o nota se il Redmi non è libero).

## Criteri di fine fase
- Test mirati verdi, analyze pulito, APK compilato, CI verde.

## Tocca a te
Un abbinamento vero fra il telefono aggiornato e uno con la 1.9.0.

## Note di deviazione
(vuoto)
