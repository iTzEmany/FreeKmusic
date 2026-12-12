# Handoff
Aggiornato: 2026-12-04 · Stato: refactor «audit-completo» analizzato e pianificato (282 problemi, D-851..D-898, fasi 181–229); prima: fasi 171-180 **chiuse** (#270-#278, #280: «Continua qui», azioni complete, podcast, offline automatico, ripresa all'aggancio, controllo libreria, regole su dispositivo e «Un anno fa oggi», trasloco); correzione Windows #279; **rilascio 1.9.0** (#281, tag `v1.9.0` su `05c91a59`); CI completa verde anche su emulatore Android e Windows (#282, #283). Schema DB: vedi `architettura/libreria-e-dati.md`. Nessuna fase aperta oltre al piano in corso (refactor «audit-completo», fasi 181–229 in `fasi/`). **4/12: correzioni dalle prove su dispositivi veri** (#285 ricezione LAN su Android 11+ via MediaStore e mai bloccata; #286 suggerimenti per «Ricevi dalla rete locale»; #287 «Continua qui»: stesso brano via rete, «N brani saltati», niente arrivo bloccato, lease tenuti fino al passaggio; D-848..D-850).

## Prossima sessione
Refactor «audit-completo» pianificato: fasi **181–229** in `fasi/` (260 task, una PR per fase con un commit per task). Partire in una chat nuova nella cartella del progetto con:

```
/pilot phase 181
```

La 181 è la rete di sicurezza (36 test di caratterizzazione, test a cricchetto, misure di partenza in `refactor/audit-completo/misure.md` con build di release `CODECORE_PERF=1` sul Mi A3): nessun passo di refactor prima che sia chiusa. Gli obiettivi 2 e 3 della lista precedente sono dentro il piano (F-400 memoria della griglia in fase 224; CI in fase 217).

## Tocca a te
- [ ] Note di rilascio della prossima versione (`whatsNew`): citare il backup settimanale acceso di serie per le installazioni nuove e che la 1.9.0 rifiuta i backup nuovi («non è un backup») (fase 193).
- [ ] «Continua qui» telefono↔telefono (serve il Redmi). Linux↔Mi A3 verificato il 4/12 sul desktop vero: invio di brano e playlist, «Continua qui» nei due sensi (stesso brano via rete, «1 brano saltato», niente 403, brano successivo che suona).
- [ ] Doppio clic veloce sulla pillola «Continua qui» su Linux (un solo arrivo, pillola non bloccata); la pillola del telefono nella Home non è comparsa entro 25 s mentre Linux suonava (nel foglio Dispositivi sì).
- [ ] **Redmi** (regole in `.claude/obiettivo.md`): prove delle fasi 166, 168 e 169, rimaste da fare perché il telefono era bloccato (APK di debug della 166 già installato). Per farle fare a me: `! install -m 600 /dev/stdin ~/.config/pilot/pin/8bbad1cd` (incolla il PIN, poi Ctrl-D), oppure sbloccalo a mano. 168: coda dopo «Sing King - Adele - Hello (Karaoke Version)» fatta solo di karaoke dei simili; 169: il casuale di «Casuale su tutto» passa solo fra Casuale e Casuale+ (anche dalla notifica e dopo un riavvio); 166: «Invia a un dispositivo» di una playlist dal Redmi a Linux arriva come playlist con nome e ordine.
- [ ] La prova 161.2 (home con il Riprendi ad anello, player, collezioni, gesti D-721) va rifatta sul Redmi (il Mi A3 non c'è più).
- [ ] **Flatpak** (161.4): `flatpak install --user` del bundle della prossima release (runtime 25.08 con `codecs-extra`), avvio, brano AAC, istanza unica, «Apri con», avviso di primo avvio, comando di aggiornamento.
- [ ] **Windows**: compilare il runner (istanza unica, `WM_COPYDATA`, classe `FREEKMUSIC_RUNNER_WIN32_WINDOW`), tray e clic sull'icona, finestra nascosta rimostrata da un secondo avvio, «Chiudi nella barra di sistema» acceso di default.
- [ ] **GNOME** con e senza l'estensione AppIndicator: con l'estensione la tray compare, senza la X chiude l'app.
- [ ] Posizione della finestra ripristinata su un desktop vero (sotto Xvfb torna solo la dimensione).

- [ ] **Prove della 147 e della 148 mai eseguite** (le fasi sono nello storico, `storico/fasi/fase-147-verifica-finale.md` e `fase-148-*.md`; pensate per il tag v1.7.0, il rilascio è ora 1.9.0): a vista sul telefono dell'utente, da rifare solo se servono: permesso audio tolto e ridato (un solo avviso, brani e daylist che suonano), karaoke dopo il riavvio, «Sostituisci» da un backup (processo nuovo), aggiunte in streaming con i file locali intatti, condivisione su WhatsApp, video karaoke mostrato dagli ospiti di una Jam.

## Da sapere
- **Refactor «audit-completo»**: analisi in `refactor/audit-completo/analisi.md` (tutti i problemi con F-NNN e priorità, § Scelte), direzione in `refactor/audit-completo/direzione-struttura-dati-dipendenze.md` e `direzione-funzioni-percorsi-testi-documenti.md`, rete in `refactor/audit-completo/rete.md`; inventario delle funzioni `features.md` (FE-NN, commit f168bf2f); mockup approvati (specifica visiva) in `mockups/audit-completo/` (`now-playing.html`, `controllo-libreria.html`, `dispositivi.html`, `offline-e-rete.html`, foto di oggi in `prima/`).
- Decisioni aperte che `/pilot` deve chiedere: pacchetto per le notifiche su Windows (fase 187: D-874 lo permette solo senza pacchetti nuovi; l'utente ha detto su Telegram di volerle anche con un pacchetto nuovo ma la conferma va data in chat prima di aggiungerlo); chiave Ed25519 e segreto GitHub per gli aggiornamenti firmati (fase 216, li crea l'utente).
- Sul telefono di test può restare installata una build di **debug** (F-1400): le misure di velocità e memoria si prendono solo con la build di release `CODECORE_PERF=1` (app id `.perf`).
- «Continua qui» compare solo se l'altro dispositivo è abbinato **e** segnato «Mio dispositivo» su entrambi i lati; sotto Xvfb la pillola compare. Su desktop «Ricevi dalla rete locale» parte spento: dopo un riavvio il PC non si vede finché non si apre Condivisione (ora c'è l'interruttore lì).
- L'utente autorizza le prove sul desktop vero (schermo e audio reali, volume basso dall'app, HOME finto, `FREEKMUSIC_NON_UNIQUE=1`) quando servono audio o schermo veri (4/12).
- Test d'integrazione (`integration_test/support/app_driver.dart`): il banco apre la cache dello streaming come `main.dart`, segna la versione corrente come già vista (altrimenti «Novità» copre lo schermo con una libreria piena) e considera concesso il permesso audio (l'installazione di prova sull'emulatore non lo ha). Sull'emulatore le liste da 3000 brani arrivano lente: aspettare l'esito, mai pause fisse; in caso di errore `perf_test` stampa i testi sullo schermo.
- CI completa con emulatore: `gh workflow run integration-android.yml --ref <ramo>` (gira anche ogni lunedì e sulle PR che toccano `integration_test/`, `lib/main.dart`); il job Windows ha un limite di 45 minuti (la suite ne impiega ~28). Un 429 di Maven Central è passeggero: rilanciare solo il job.
- Refactor «karaoke-casuale» e «invia-playlist-completa»: analisi in `storico/refactor/karaoke-casuale/analisi.md` e `storico/refactor/invia-playlist-completa/analisi.md`; fasi e note di deviazione in `storico/fasi/fase-165-*.md` … `fase-169-*.md`; D-759..D-771.
- Formato dell'offerta LAN con playlist (fase 166): `playlist` con `key`, `name`, `part`/`parts`, `order` e le righe ombra solo in `playlist.shadow`; un ricevente vecchio rifiuta la parte con sole righe ombra e il mittente prosegue. Dettagli in `architettura/sync-backup-jam.md`.
- Refactor «playlist-aggiungi-e-casuale»: analisi, scelte, direzione e rete in `storico/refactor/playlist-aggiungi-e-casuale/analisi.md`; mockup approvato (variante A) in `storico/refactor/playlist-aggiungi-e-casuale/mockup/variante-a.html` (la variante B è scartata, resta per confronto); D-749..D-758.
- Fasi del refactor e note di deviazione: `storico/fasi/fase-150-*.md` … `fase-161-*.md`; decisioni D-714..D-748.
- Avvii di prova su Linux: sempre Xvfb, HOME finto **vuoto e nuovo**, `FREEKMUSIC_NON_UNIQUE=1` (istanza unica dalla 158); vedi `.claude/obiettivo.md`.
- Pacchetti desktop: window_manager 0.6, tray_manager 0.8.3 su `nativeapi` (FFI con hook di build: in CI servono `libgtk-3-dev libx11-dev libxi-dev`), desktop_drop 0.8 (D-747).
- Il Motorola edge 40 (ZY22HKD85K) è il telefono dell'utente, non di prova. Telefono di test: regole in `.claude/obiettivo.md`.
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`.
