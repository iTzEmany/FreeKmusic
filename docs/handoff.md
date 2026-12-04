# Handoff
Aggiornato: 2026-12-04 · Stato: fasi 171-180 **chiuse** (#270-#278, #280: «Continua qui», azioni complete, podcast, offline automatico, ripresa all'aggancio, controllo libreria, regole su dispositivo e «Un anno fa oggi», trasloco); correzione Windows #279; **rilascio 1.9.0** (#281, tag `v1.9.0` su `05c91a59`); CI completa verde anche su emulatore Android e Windows (#282, #283). Schema DB v28. Nessuna fase aperta. **4/12: correzioni dalle prove su dispositivi veri** (#285 ricezione LAN su Android 11+ via MediaStore e mai bloccata; #286 suggerimenti per «Ricevi dalla rete locale»; #287 «Continua qui»: stesso brano via rete, «N brani saltati», niente arrivo bloccato, lease tenuti fino al passaggio; D-848..D-850).

## Prossima sessione
Nessuna fase scritta. Obiettivi possibili (consigliato il primo):
1. **Analisi totale con `/refactor`** (richiesta dell'utente), che include i seguiti della revisione di architettura delle fasi 162-169** in [`prossimi-lavori.md`](prossimi-lavori.md).
2. **Memoria della griglia** (RSS 778 MB contro 680 dopo il giro della libreria): limitare `imageCache` sul desktop o `cacheWidth` delle copertine, poi rimisurare.
3. Rendere obbligatori `integration-linux` (D-733, dal 9/12) e, se resta verde, il test Windows.
Nuove idee: `/ideas`.

## Tocca a te
- [ ] «Continua qui» telefono↔telefono (serve il Redmi). Linux↔Mi A3 verificato il 4/12 sul desktop vero: invio di brano e playlist, «Continua qui» nei due sensi (stesso brano via rete, «1 brano saltato», niente 403, brano successivo che suona).
- [ ] Doppio clic veloce sulla pillola «Continua qui» su Linux (un solo arrivo, pillola non bloccata); la pillola del telefono nella Home non è comparsa entro 25 s mentre Linux suonava (nel foglio Dispositivi sì).
- [ ] **Redmi** (8bbad1cd, volume 0): prove delle fasi 166, 168 e 169, rimaste da fare perché il telefono era bloccato (APK di debug della 166 già installato). Per farle fare a me: `! install -m 600 /dev/stdin ~/.config/pilot/pin/8bbad1cd` (incolla il PIN, poi Ctrl-D), oppure sbloccalo a mano. 168: coda dopo «Sing King - Adele - Hello (Karaoke Version)» fatta solo di karaoke dei simili; 169: il casuale di «Casuale su tutto» passa solo fra Casuale e Casuale+ (anche dalla notifica e dopo un riavvio); 166: «Invia a un dispositivo» di una playlist dal Redmi a Linux arriva come playlist con nome e ordine.
- [ ] **Mi A3**: riavviarlo a mano (è bloccato in un ciclo di crash del servizio fotocamera di Android dopo la prova monkey; nessun crash dell'app). Poi la prova 161.2 (home con il Riprendi ad anello, player, collezioni, gesti D-721), volume 0.
- [ ] **Flatpak** (161.4): `flatpak install --user` del bundle della prossima release (runtime 25.08 con `codecs-extra`), avvio, brano AAC, istanza unica, «Apri con», avviso di primo avvio, comando di aggiornamento.
- [ ] **Windows**: compilare il runner (istanza unica, `WM_COPYDATA`, classe `FREEKMUSIC_RUNNER_WIN32_WINDOW`), tray e clic sull'icona, finestra nascosta rimostrata da un secondo avvio, «Chiudi nella barra di sistema» acceso di default.
- [ ] **GNOME** con e senza l'estensione AppIndicator: con l'estensione la tray compare, senza la X chiude l'app.
- [ ] Posizione della finestra ripristinata su un desktop vero (sotto Xvfb torna solo la dimensione).

## Da sapere
- «Continua qui» compare solo se l'altro dispositivo è abbinato **e** segnato «Mio dispositivo» su entrambi i lati; sotto Xvfb la pillola compare. Su desktop «Ricevi dalla rete locale» parte spento: dopo un riavvio il PC non si vede finché non si apre Condivisione (ora c'è l'interruttore lì).
- L'utente autorizza le prove sul desktop vero (schermo e audio reali, volume basso dall'app, HOME finto, `FREEKMUSIC_NON_UNIQUE=1`) quando servono audio o schermo veri (4/12).
- Test d'integrazione (`integration_test/support/app_driver.dart`): il banco apre la cache dello streaming come `main.dart`, segna la versione corrente come già vista (altrimenti «Novità» copre lo schermo con una libreria piena) e considera concesso il permesso audio (l'installazione di prova sull'emulatore non lo ha). Sull'emulatore le liste da 3000 brani arrivano lente: aspettare l'esito, mai pause fisse; in caso di errore `perf_test` stampa i testi sullo schermo.
- CI completa con emulatore: `gh workflow run ci.yml --ref <ramo> -f integration=true`; il job Windows ha un limite di 45 minuti (la suite ne impiega ~28). Un 429 di Maven Central è passeggero: rilanciare solo il job.
- Refactor «karaoke-casuale» e «invia-playlist-completa»: analisi in `storico/refactor/karaoke-casuale/analisi.md` e `storico/refactor/invia-playlist-completa/analisi.md`; fasi e note di deviazione in `storico/fasi/fase-165-*.md` … `fase-169-*.md`; D-759..D-771.
- Formato dell'offerta LAN con playlist (fase 166): `playlist` con `key`, `name`, `part`/`parts`, `order` e le righe ombra solo in `playlist.shadow`; un ricevente vecchio rifiuta la parte con sole righe ombra e il mittente prosegue. Dettagli in `architettura/sync-backup-jam.md`.
- Refactor «playlist-aggiungi-e-casuale»: analisi, scelte, direzione e rete in `storico/refactor/playlist-aggiungi-e-casuale/analisi.md`; mockup approvato (variante A) in `storico/refactor/playlist-aggiungi-e-casuale/mockup/variante-a.html` (la variante B è scartata, resta per confronto); D-749..D-758.
- Fasi del refactor e note di deviazione: `storico/fasi/fase-150-*.md` … `fase-161-*.md`; decisioni D-714..D-748.
- Avvii di prova su Linux: sempre Xvfb, HOME finto **vuoto e nuovo**, `FREEKMUSIC_NON_UNIQUE=1` (istanza unica dalla 158); vedi `.claude/obiettivo.md`.
- Pacchetti desktop: window_manager 0.6, tray_manager 0.8.3 su `nativeapi` (FFI con hook di build: in CI servono `libgtk-3-dev libx11-dev libxi-dev`), desktop_drop 0.8 (D-747).
- Il Motorola edge 40 (ZY22HKD85K) è il telefono dell'utente, non di prova. Mi A3 e Redmi sono i telefoni di test (volume 0, ripulire a fine prova).
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`.
