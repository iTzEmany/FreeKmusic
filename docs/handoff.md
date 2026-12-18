# Handoff
Aggiornato: 2026-12-18 · Stato: **nessun refactor aperto**; il refactor «giro-dicembre» (fasi 230–239, D-1046..D-1061, D-1076..D-1078) è chiuso e archiviato in [`storico/refactor/giro-dicembre/`](storico/refactor/giro-dicembre/analisi.md) (analisi, misure finali, «Esito» di ogni F-1501..F-1523, mockup). La feature «Taglio inizio e fine» è finita (fasi 240 #377, 241 #380, 242 #379, schema 31; due correzioni dal tablet vero: foglio sopra la barra di navigazione, «Ascolta intero» che si riarma); nessuna fase aperta. Ultimo rilascio pubblicato 1.9.0 (tag `v1.9.0`); la versione nuova non è ancora rilasciata. Schema DB 31 (vedi [`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)); Flutter 3.50.2 / Dart 3.14. Le fasi chiuse sono in [`storico/fasi/`](storico/fasi/), la tabella in [`storico/README.md`](storico/README.md).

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
- [ ] Decidere il rilascio e le note di versione (`whatsNew`): backup settimanale acceso di serie per le installazioni nuove, i limiti qui sotto, aggiornamenti firmati. Prima rileggere «Misure finali» ed «Esito» di [`storico/refactor/giro-dicembre/analisi.md`](storico/refactor/giro-dicembre/analisi.md).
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
- **Storico dei piani**: «giro-dicembre» (analisi, misure finali, «Esito», mockup in `mockup/`) in [`storico/refactor/giro-dicembre/`](storico/refactor/giro-dicembre/analisi.md); «audit-completo» in `storico/refactor/audit-completo/`. Debiti nuovi in [`prossimi-lavori.md`](prossimi-lavori.md) § «Dal giro-dicembre».
- Misure di velocità e memoria solo con la build `--profile`/release `CODECORE_PERF=1` (app `.perf`); telefono di test solo il Redmi, `~/.claude/scripts/device.sh`. Avvii di prova su Linux: Xvfb, HOME finto vuoto e nuovo, `FREEKMUSIC_NON_UNIQUE=1`.
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`; `scripts/guardie.sh` è l'hook `pre-push`. CI con emulatore: `gh workflow run integration-android.yml --ref <ramo>`.
- Debiti minori per area: [`prossimi-lavori.md`](prossimi-lavori.md); idee: [`ideas.md`](ideas.md) (I-17..I-23 ancora proposte).

## Prossima sessione
Nessuna fase aperta. Partire da [`prossimi-lavori.md`](prossimi-lavori.md) (voci della revisione d'architettura e «Dal giro-dicembre»), oppure dal rilascio 1.10.

Obiettivi possibili (consigliato il primo):
1. **Dipendenze e ultimi cicli** (consigliato): le 5 dipendenze dirette indietro e i 3 cicli di import fra file rimasti; piccolo, misurabile con `misure.md`, nessun cambio visibile.
2. **Rilascio 1.10**: chiudere le prove sopra, note di versione, tag; i limiti di compatibilità vanno detti.
3. **Debito di `prossimi-lavori.md`**: backup senza `device_inventories`/`offline_files`, raster della Libreria con la 3.50, test instabili.
4. **Idea nuova da `ideas.md`**: voto a stelle (I-17) o cartelle escluse dalla scansione (I-18), entrambe costo S; poi `/kickoff feature I-xx`.
