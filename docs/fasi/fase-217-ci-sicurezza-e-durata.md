# Fase 217 — CI: permessi minimi, azioni fissate, durata

## Obiettivo
Workflow con permessi minimi (`permissions: contents: read`; `write` solo nel job `publish`), azioni di terzi pinnate per SHA con Dependabot, notturno che può diventare rosso, versione dell'app e di Flutter in un solo posto, `scripts/*` non più contati come «solo documenti», cache Gradle/Cargo nel rilascio, Windows in parallelo a Linux, su master solo build (la suite è già passata nella PR), integrazione Linux promossa a controllo richiesto dopo la finestra di verde, `__pycache__` fuori dall'albero. Obiettivo: PR verde ≤ 45 min (check ≤ 30).

## Riferimenti
Piano: `../refactor/audit-completo/rete.md` §4 (durata CI: `check` ≤ 30 min, PR totale ≤ 45 min); `../refactor/audit-completo/analisi.md` (area build). Closes F-500, F-501, F-511, F-512, F-513, F-514, F-515 (F-516 unito), F-517, F-519, F-520, F-522.
Decisioni: D-872 «Durata della CI (F-500, F-501)», D-876 «Refactor «audit-completo»: scelte senza alternative vere» (workflow con permessi minimi, azioni per SHA, notturno che può fallire, versione in un posto).
Codice: `.github/workflows/{ci,nightly,deps,release,pages}.yml`, `.github/dependabot.yml` (nuovo), `scripts/guardie.sh`, `.gitignore`, `pubspec.yaml` (`version`), `lib/core/app_info.dart`, `android/app/build.gradle.kts`. Le guardie bloccano scritture in `.github/workflows/` da un worktree secondario: **si modificano nel worktree principale con Edit**. Area: `../architettura/qualita-e-rilascio.md`.
Misure: baseline di durata in `docs/refactor/audit-completo/misure.md` (181.11).

## Task
- [x] 217.1 Permessi, SHA e Dependabot (F-512, F-513)
  - File: `ci.yml`, `nightly.yml`, `deps.yml` (`permissions: contents: read`), `release.yml` (write solo sul job `publish`), azioni `subosito/flutter-action`, `reactivecircus/android-emulator-runner`, `softprops/action-gh-release` pinnate a SHA con commento di versione, nuovo `.github/dependabot.yml` (github-actions).
  - Passi: 1) `gh api` per gli SHA; 2) un workflow per commit.
  - Comando mirato: `python3 -c "import yaml,glob;[yaml.safe_load(open(f)) for f in glob.glob('.github/workflows/*.yml')]"` + un giro di CI su una PR di prova
  - Fatto quando: nessun job con write non necessario; azioni di terzi per SHA.
- [x] 217.2 Notturno, versione, `scripts/*`, `__pycache__` (F-511, F-519, F-520, F-522)
  - File: `nightly.yml` (il job live può fallire e diventare rosso), versione in un posto (`pubspec.yaml` letta da `app_info`, gradle e workflow), versione di Flutter in un posto (`.flutter-version` letto da tutti i job), filtro «solo docs» di `ci.yml` che non include `scripts/*`, `.gitignore` per `scripts/__pycache__`.
  - Passi: 1) un test/script `scripts/check_version.py` che confronta i posti; 2) rosso se divergono.
  - Comando mirato: `python3 scripts/check_version.py` + `python3 scripts/check_docs_links.py`
  - Fatto quando: cambiare versione = una riga; una PR che tocca `scripts/*` esegue analyze e test.
- [x] 217.3 Windows in parallelo e master solo build (F-500, F-501)
  - File: `ci.yml` (`test-windows` senza `needs: check`; su `push` a master solo build e analisi leggera).
  - Passi: 1) job in parallelo; 2) `if: github.event_name == 'pull_request'` per la suite completa; 3) il check richiesto «Analyze and test» resta il nome.
  - Comando mirato: `gh run list --workflow=ci.yml --event pull_request --limit 20 --json createdAt,updatedAt,conclusion`
  - Fatto quando: mediana PR verde ≤ 45 min su 5 PR consecutive (annotata in `misure.md`).
- [x] 217.4 Integrazione Linux richiesta, cache e dimensione (F-515, F-514, F-517)
  - File: `ci.yml` (`integration-linux` conta come controllo dopo due settimane di verde: `gh run list` della serie), emulatore Android resta manuale, `release.yml` (cache Gradle/Cargo), analisi della dimensione dell'APK `full` (97 MB arm64): `flutter build apk --analyze-size`, riga in `misure.md` con cosa pesa; nessuna riduzione obbligatoria, eventuali azioni a costo basso (strip, ABI) in nota.
  - Passi: 1) serie di verdi; 2) cache; 3) rapporto di dimensione.
  - Comando mirato: `gh run list --workflow=ci.yml --limit 30 --json name,conclusion` + `flutter build apk --release --analyze-size --target-platform android-arm64`
  - Fatto quando: serie verde documentata; il rilascio usa le cache; rapporto in `misure.md`.
- [x] 217.5 Documento d'area (F-500, F-512)
  - File: `../architettura/qualita-e-rilascio.md` (permessi, SHA, versione in un posto, durata CI).
  - Comando mirato: `python3 scripts/check_docs_links.py`
  - Fatto quando: allineato.

## Criteri di fine fase
- CI verde con le modifiche stesse; durata annotata; nessun workflow con permessi più larghi del necessario.

## Tocca a te
Impostare i segreti e la protezione del ramo (check richiesti) dalle impostazioni del repo se serve un cambio (l'agente non tocca le protezioni).

## Note di deviazione
- 217.4: `integration-linux` NON promosso a check richiesto (finestra di due settimane non raggiunta, vedi la PR); comando per l'utente nella nota di consegna. Versione di Flutter in `.fvmrc` (flutter-action non legge un `.flutter-version` semplice: `flutter-version-file` accetta `pubspec.yaml`, `.fvmrc`, `fvm_config.json`).
- 217.3: `scope` è un job a parte (docs/suite) così `test-windows` parte con `check`; `alert-test-windows` del notturno tolto (il job non gira più su `master`).
