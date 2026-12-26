# Handoff
Aggiornato: 2026-12-26 · Stato: **refactor «giro-natale» in corso** (fasi 243–258, D-1081..D-1114; 243–257 chiuse e in `storico/fasi/`; [`refactor/giro-natale/analisi.md`](refactor/giro-natale/analisi.md)); **refactor «libreria-e-ricerca» pianificato** (fasi 259–271, dopo la 258, nessuna iniziata; richiesta, analisi e scelte in [`refactor/libreria-e-ricerca/`](refactor/libreria-e-ricerca/analisi.md), righe «D-?» in `decisioni.md`; porta lo schema DB a 32); il refactor «giro-dicembre» (fasi 230–239, D-1046..D-1061, D-1076..D-1078) è chiuso e archiviato in [`storico/refactor/giro-dicembre/`](storico/refactor/giro-dicembre/analisi.md) (analisi, misure finali, «Esito» di ogni F-1501..F-1523, mockup). La feature «Taglio inizio e fine» è finita (fasi 240 #377, 241 #380, 242 #379, schema 31; due correzioni dal tablet vero: foglio sopra la barra di navigazione, «Ascolta intero» che si riarma); nessuna fase aperta. Dopo: anello di «Riprendi» (#385), coda dell'host a fine Jam (#386, D-1079), Highlights come da mockup (#387) e «I più ascoltati» del mese. Ultimo rilascio: 1.9.2 (tag `v1.9.2`, note in `release-notes/1.9.2.md`). Schema DB 31 (vedi [`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)); Flutter 3.50.2 / Dart 3.14. Le fasi chiuse sono in [`storico/fasi/`](storico/fasi/), la tabella in [`storico/README.md`](storico/README.md).

## Cosa cambia per l'utente (rispetto alla 1.9.0)
- Controllo della libreria; «Collegamento manuale» e foglio Dispositivi unico (invio, «Continua qui», Jam con la cassa, Sincronizza, Trasloco); un solo «Offline» e un solo «Usa i dati mobili» con eccezioni per funzione (181–185).
- Impostazioni riordinate in quattro gruppi, tema «Sistema», backup automatico nella pagina Backup; podcast aggiornati in background, notifiche sul computer, Podcast/Daylist/Offline in Android Auto, «Apri con», «Svuota» la coda con «Annulla» (186–187).
- Schema v29 con «Rimuovi cartella» che nasconde senza perdere ascolti e playlist; su Android la scrittura dei tag non tronca più il file; backup, ripristino e trasloco senza residui; errori che dicono la verità (188–194).
- Passaggio fra dispositivi più robusto (timeout di «Continua qui», Jam, rete locale), PIN su HTTPS, download, cache e podcast affidabili, avvio con splash (205–206, 212–214).
- Android e computer: cleartext solo in rete locale, sospensione/ripresa, aggiornamenti Windows e AppImage **firmati** (Ed25519), CI con permessi minimi (215–217).
- Percorsi più corti (Libreria, Home, playlist, Dettagli del brano, Radio, Podcast), Now Playing rifatto, contrasti ≥ 4,5:1 e bersagli ≥ 48 dp, token e dialoghi comuni, meno memoria nelle liste (219–224).
- Tutti i testi nelle sei lingue (notifica, widget, tile), glossario unico («Rimuovi», «Elimina», «Svuota», «Cancella» solo per un campo), apostrofi e tono (225–226).
- Home: «Riprendi» a ruota con tessere rotonde, titolo grande e rotazione (anche da tastiera e lettore di schermo); «Highlights» con il mese in primo piano e classifica numerata; Daylist più varia, con «Salva come playlist» (231, 233, 234).
- Statistiche: si possono escludere brani (schema v30, backup e sincronizzazione); Memoria con «Apri» solo icona, un solo «Controllo libreria» ed elenco dei brani per formato; Artisti uniti con avatar; cronologia della ricerca in Libreria; anteprima delle playlist intelligenti (232, 235, 236).
- Equalizzatore con preset per genere (sul computer una nota dice che non c'è), playlist degli utenti YouTube Music nella ricerca online, nota nella playlist «Da Shazam» (237, 238).
- Taglio di inizio e fine dei brani: riproduzione con dissolvenza di 0,5 s e «Ascolta intero», campi in «Modifica brano», editor con anteprime, taglio in blocco, backup, sincronizzazione e Jam (240–242).
- Interno: nessun file di `lib/` sopra 600 righe, nessun `build` sopra 150, strati rispettati, protocollo Jam tipizzato, suite più veloce (196–211, 218, 227–228).

## Tocca a te
**Rilascio**
- [ ] Rileggere `README.md`, `CLAUDE.md` e `.claude/pilot.md` (istruzioni dei prossimi agenti).
- [ ] Protezione di `master` e segreti dalle impostazioni del repo se serve un cambio (`UPDATE_SIGNING_KEY` esiste, D-900). Patch Gradle 9 di `metadata_god`: proporla all'upstream, se vuoi.

**Test dal vivo**
- [ ] I test di YouTube non girano più di notte: lanciarli sul PC prima di un rilascio (comando in [`architettura/qualita-e-rilascio.md`](architettura/qualita-e-rilascio.md), «Test live»).
- [ ] Cancellare 9 download di prova finiti il 16/12 nella cartella vera `~/Music/FreeKmusic` (Lucio Corsi «Sigarette» (2)-(4), Bob Dylan «Blowin' in the Wind» (3)-(5), Michael Jackson «Rockin' Robin» (3)-(5)): `ls -l --time-style=+%F ~/Music/FreeKmusic | grep 2026-12-16`.

**Misure non chiuse** (`misure.md`, «Misure finali»)
- [ ] Dimensione dell'APK lite e RSS del desktop: **non misurati** (memoria insufficiente, `perf_test` fermo sulla HOME isolata); da rifare a macchina libera.
- [ ] Rimisurare i 10 test più lenti su una macchina senza altri job (le durate sono gonfiate dalla coda).
- [ ] Decidere su `flutter pub outdated`: 5 dipendenze dirette con versione più recente (drift, file_picker, material_ui, mobile_scanner, permission_handler).

**Testi e lingue**
- [ ] Un solo registro per le stringhe fr/pt più vecchie: francese «tu» o «vous», portoghese «tu» o «você» (le nuove usano vous/você).
- [ ] Divieti del glossario per lingua (de, es, fr, pt) e, in portoghese, «apagar» o «eliminar»; rileggere le stringhe tedesche, spagnole, francesi e portoghesi se hai chi le controlla.
- [ ] Provare su un desktop Linux o Windows vero che la tray cambi etichette dopo un cambio lingua.
- [ ] Android Auto aggiorna i nomi delle cartelle solo alla prossima navigazione (subito servirebbe `rxdart`, non approvato).

**Prove su telefono** (Redmi `8bbad1cd`, regole in `.claude/pilot.md`)
- [ ] Barre (fase 249): accendere «Barre» nelle Impostazioni e ascoltare musica vera, anche a schermo spento e con «Riduci animazioni».
- [ ] Player (fase 248) sul Redmi: bordo del testo e foglio dei pannelli, testo grande, orizzontale.
- [ ] Giro-dicembre: escludere e riammettere un brano e vedere Statistiche e Highlights cambiare (232); ruota di Riprendi con il dito, con TalkBack e col centro che gira (234); preset per genere dell'equalizzatore all'ascolto (237).
- [ ] Taglio: la dissolvenza di 0,5 s a orecchio; TalkBack sulle maniglie del taglio e sulla ruota di Riprendi; rotazione con il foglio del taglio aperto; suono dei preset per genere; taglio fra due dispositivi (sync, Jam, backup) su Redmi e tablet; prove sul Redmi di 232, 234 e 237. Mai provato con mpv reale.
- [ ] Ascolto di controllo: coda, radio, podcast, cambio uscita, Bluetooth, chiamata, Android Auto in auto vera (202–203, 215, 187); avvio dopo un riavvio (214); un giorno d'uso normale (224).
- [ ] Guardare Home, Libreria, Dettagli, Radio, Podcast (anche senza rete), Now Playing chiaro/scuro, editor dei temi e playlist intelligenti, Impostazioni (182, 186, 219–223).
- [ ] Dati veri: rimuovere e riaggiungere una cartella (188); tag su qualche brano dopo un backup completo (192); backup e ripristino (193); «Gestiti da soli» per un giorno (185); lingua del telefono cambiata, poi notifica, widget e tile (225).
- [ ] Due dispositivi tuoi: invio, «Continua qui», Jam a distanza con un amico, collegamento con PIN, import Exportify/CSV (184, 204–206, 212).

**Desktop**
- [ ] Windows: aggiornamento firmato, installer, avvio con il file delle impostazioni danneggiato a mano, runner (istanza unica, tray, finestra rimostrata) (187, 191, 216).
- [ ] Linux: AppImage, Flatpak (`flatpak install --user` del bundle, brano AAC, «Apri con»), GNOME con e senza AppIndicator, posizione della finestra su un desktop vero, sospensione/ripresa (197, 215).

## Limiti noti
- **Ritorno alla 1.9.0 sul PC**: si ritrovano le impostazioni del giorno dell'aggiornamento (le chiavi nuove non tornano indietro); i dati per brano si copiano anche nelle preferenze vecchie (doppia scrittura, 189), le 10 chiavi di sessione vecchie si tolgono solo nella versione dopo (191).
- **Taglio**: i tagli dei brani in streaming non si sincronizzano; nella Jam a distanza i tagli degli ospiti si scartano; la modifica del taglio del brano che sta per partire vale al prossimo cambio di coda.
- **Backup nuovi (v30 e v31) rifiutati dalla 1.9.0** (schema 29) con «non è un backup»; le versioni nuove leggono sempre i backup vecchi (193).
- Build di release locali: `key.properties` punta a una cartella che non c'è più (alla firma falliscono; la CI usa i secret). Cicli di import fra file: 3 (fase 211.4).

## Da sapere
- **libreria-e-ricerca (da fare dopo la 258)**: analisi [`refactor/libreria-e-ricerca/analisi.md`](refactor/libreria-e-ricerca/analisi.md), richiesta [`refactor/libreria-e-ricerca/richiesta.md`](refactor/libreria-e-ricerca/richiesta.md); mockup scelti in `docs/mockups/libreria-e-ricerca/`: [`libreria.html`](mockups/libreria-e-ricerca/libreria.html) (variante B), [`cerca.html`](mockups/libreria-e-ricerca/cerca.html) (A), [`podcast-radio.html`](mockups/libreria-e-ricerca/podcast-radio.html) (A), [`cronologia.html`](mockups/libreria-e-ricerca/cronologia.html) (B), [`registro.html`](mockups/libreria-e-ricerca/registro.html) (A). Le Etichette spariscono (schema 32: database e backup nuovi non si aprono con 1.10.0 e precedenti). Le fasi sono in [`fasi/README.md`](fasi/README.md).
- **Storico dei piani**: «giro-dicembre» (analisi, misure finali, «Esito», mockup in `mockup/`) in [`storico/refactor/giro-dicembre/`](storico/refactor/giro-dicembre/analisi.md); «audit-completo» in `storico/refactor/audit-completo/`. Debiti nuovi in [`prossimi-lavori.md`](prossimi-lavori.md) § «Dal giro-dicembre».
- Misure di velocità e memoria solo con la build `--profile`/release `CODECORE_PERF=1` (app `.perf`); telefono di test solo il Redmi, `~/.claude/scripts/device.sh`. Avvii di prova su Linux: Xvfb, HOME finto vuoto e nuovo, `FREEKMUSIC_NON_UNIQUE=1`.
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`; `scripts/guardie.sh` è l'hook `pre-push`. CI con emulatore: `gh workflow run integration-android.yml --ref <ramo>`.
- Debiti minori per area: [`prossimi-lavori.md`](prossimi-lavori.md); idee: [`ideas.md`](ideas.md) (I-17..I-23 ancora proposte).

## Prossima sessione
Chat nuova nella cartella del progetto, con:

```
/pilot phase 258
```

Fasi 243 (rete di test e misure «prima», base in `refactor/giro-natale/misure.md`), 244 (link condivisi), 245 (file .m3u8), 246 (metadati), 247 (anello di «Riprendi», #396), 248 (player: bordo del testo e pannelli, #397), 249 (barre di frequenza, #398), 250 (Jam: un solo player, #400), 251 (Jam: comandi del player, #401), 252 (Jam: richieste d'ingresso), 253 (sfondi a colori, #402), 254 (caselle di testo e Memoria, #399), 255 (statistiche e foto degli artisti, #404) e 256 (Impostazioni: pagine e «Schede»), 257 (Impostazioni: ricerca) chiuse. Avanti con le fasi in ordine, elenco in [`fasi/README.md`](fasi/README.md). Dopo la 258 (giro-natale chiuso): `/pilot phase 259` (test di sicurezza e misure «prima» di libreria-e-ricerca; nessun cambio al codice dell'app), poi 260-271 in ordine.

Da sapere per «giro-natale»:
- Reperti, scelte, obiettivo, rete e soglie: [`refactor/giro-natale/analisi.md`](refactor/giro-natale/analisi.md); voci e albero delle Impostazioni: [`refactor/giro-natale/impostazioni.md`](refactor/giro-natale/impostazioni.md); richiesta originale: [`refactor/giro-natale/richiesta.md`](refactor/giro-natale/richiesta.md).
- Mockup approvati in [`mockups/giro-natale/`](mockups/giro-natale/): `player-scelto.html`, `jam-condivisione.html` (richieste A), `sfondi.html` (tutte e otto le versioni), `statistiche.html` (A), `impostazioni.html` (B), `libreria-memoria.html` (solo parti b e c).
- **La Libreria non si tocca** nelle fasi 243-258 (solo l'icona Registro esce dalla testata, 256.8): il lavoro a parte è scritto in [`refactor/libreria-e-ricerca/richiesta.md`](refactor/libreria-e-ricerca/richiesta.md), da pianificare con `/refactor`; le sue fasi vanno dopo la 258.
- Dal 20/12 Impostazioni è la quarta scheda della barra al posto di Memoria; Memoria e Registro sono schede delle Impostazioni (task 256.8, mockup `impostazioni.html` aggiornato).

Altri obiettivi possibili, dopo: dipendenze e ultimi cicli di import; prove di «Tocca a te»; debito di [`prossimi-lavori.md`](prossimi-lavori.md); idee I-17 o I-18 di [`ideas.md`](ideas.md).
