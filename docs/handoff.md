# Handoff
Aggiornato: 2026-12-17 · Stato: **piano aperto**, refactor «giro-dicembre» (fasi 230–239; 230 e 231 chiuse, le altre in `fasi/`), prossimo passo `/pilot phase 232`; il refactor «audit-completo» (fasi 181–229, D-851..D-900) è concluso; ultimo rilascio pubblicato 1.9.0 (tag `v1.9.0`), la versione nuova non è ancora rilasciata. Schema DB 29 (vedi [`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)); Flutter 3.50.2 / Dart 3.14. Analisi, misure finali ed «Esito» (ogni F-ID con la sua fase) in [`storico/refactor/audit-completo/`](storico/refactor/audit-completo/analisi.md); le fasi in [`storico/fasi/`](storico/fasi/), la tabella in [`storico/README.md`](storico/README.md).

## Cosa cambia per l'utente (rispetto alla 1.9.0)
- Controllo della libreria; «Collegamento manuale» e foglio Dispositivi unico (invio, «Continua qui», Jam con la cassa, Sincronizza, Trasloco); un solo «Offline» e un solo «Usa i dati mobili» con eccezioni per funzione (181–185).
- Impostazioni riordinate in quattro gruppi, tema «Sistema», backup automatico nella pagina Backup; podcast aggiornati in background, notifiche sul computer, Podcast/Daylist/Offline in Android Auto, «Apri con», «Svuota» la coda con «Annulla» (186–187).
- Schema v29 con «Rimuovi cartella» che nasconde senza perdere ascolti e playlist; su Android la scrittura dei tag non tronca più il file; backup, ripristino e trasloco senza residui; errori che dicono la verità (188–194).
- Passaggio fra dispositivi più robusto (timeout di «Continua qui», Jam, rete locale), PIN su HTTPS, download, cache e podcast affidabili, avvio con splash (205–206, 212–214).
- Android e computer: cleartext solo in rete locale, sospensione/ripresa, aggiornamenti Windows e AppImage **firmati** (Ed25519), CI con permessi minimi (215–217).
- Percorsi più corti (Libreria, Home, playlist, Dettagli del brano, Radio, Podcast), Now Playing rifatto, contrasti ≥ 4,5:1 e bersagli ≥ 48 dp, token e dialoghi comuni, meno memoria nelle liste (219–224).
- Tutti i testi nelle sei lingue (notifica, widget, tile), glossario unico («Rimuovi», «Elimina», «Svuota», «Cancella» solo per un campo), apostrofi e tono (225–226).
- Interno: nessun file di `lib/` sopra 600 righe, nessun `build` sopra 150, strati rispettati, protocollo Jam tipizzato, suite più veloce (196–211, 218, 227–228).

## Tocca a te
**Rilascio**
- [ ] Decidere il rilascio e le note di versione (`whatsNew`): backup settimanale acceso di serie per le installazioni nuove, i limiti qui sotto, aggiornamenti firmati. Prima rileggere `misure.md` («Misure finali») ed «Esito» di `analisi.md`.
- [ ] Rileggere `README.md`, `CLAUDE.md` e `.claude/pilot.md` (istruzioni dei prossimi agenti).
- [ ] Protezione di `master` e segreti dalle impostazioni del repo se serve un cambio (`UPDATE_SIGNING_KEY` esiste, D-900). Patch Gradle 9 di `metadata_god`: proporla all'upstream, se vuoi.

**Job notturno «Live sources»** (rosso dall'11/12; PR #364 ha corretto artista degli album YouTube Music e harness dell'import)
- [ ] Resta rosso solo per cause esterne: YouTube blocca come bot gli IP dei runner GitHub (download_formats, import_e2e, innertube ISRC), radio_browser offline dal runner. Scegliere: test YouTube solo sul PC di casa (escluderli dal notturno) oppure cookie di yt-dlp come secret del repo.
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
- [ ] Ascolto di controllo: coda, radio, podcast, cambio uscita, Bluetooth, chiamata, Android Auto in auto vera (202–203, 215, 187); avvio dopo un riavvio (214); un giorno d'uso normale (224).
- [ ] Guardare Home, Libreria, Dettagli, Radio, Podcast (anche senza rete), Now Playing chiaro/scuro, editor dei temi e playlist intelligenti, Impostazioni (182, 186, 219–223).
- [ ] Dati veri: rimuovere e riaggiungere una cartella (188); tag su qualche brano dopo un backup completo (192); backup e ripristino (193); «Gestiti da soli» per un giorno (185); lingua del telefono cambiata, poi notifica, widget e tile (225).
- [ ] Due dispositivi tuoi: invio, «Continua qui», Jam a distanza con un amico, collegamento con PIN, import Exportify/CSV (184, 204–206, 212).

**Desktop**
- [ ] Windows: aggiornamento firmato, installer, avvio con il file delle impostazioni danneggiato a mano, runner (istanza unica, tray, finestra rimostrata) (187, 191, 216).
- [ ] Linux: AppImage, Flatpak (`flatpak install --user` del bundle, brano AAC, «Apri con»), GNOME con e senza AppIndicator, posizione della finestra su un desktop vero, sospensione/ripresa (197, 215).

## Limiti noti
- **Ritorno alla 1.9.0 sul PC**: si ritrovano le impostazioni del giorno dell'aggiornamento (le chiavi nuove non tornano indietro); i dati per brano si copiano anche nelle preferenze vecchie (doppia scrittura, 189), le 10 chiavi di sessione vecchie si tolgono solo nella versione dopo (191).
- **Backup nuovi (v29) rifiutati dalla 1.9.0** con «non è un backup»; le versioni nuove leggono sempre i backup vecchi (193).
- Build di release locali: `key.properties` punta a una cartella che non c'è più (alla firma falliscono; la CI usa i secret). Cicli di import fra file: 3 (fase 211.4).

## Da sapere
- **Piano «giro-dicembre»**: analisi con reperti F-1501..F-1523, scelte, rete e metriche in [`refactor/giro-dicembre/analisi.md`](refactor/giro-dicembre/analisi.md); mockup approvati in `docs/mockups/giro-dicembre/` (`riprendi.html`, `highlights.html`, `memoria.html`, `liste.html`); fasi in [`fasi/`](fasi/README.md).
- Misure di velocità e memoria solo con la build `--profile`/release `CODECORE_PERF=1` (app `.perf`); telefono di test solo il Redmi, `~/.claude/scripts/device.sh`. Avvii di prova su Linux: Xvfb, HOME finto vuoto e nuovo, `FREEKMUSIC_NON_UNIQUE=1`.
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`; `scripts/guardie.sh` è l'hook `pre-push`. CI con emulatore: `gh workflow run integration-android.yml --ref <ramo>`.
- Debiti minori per area: [`prossimi-lavori.md`](prossimi-lavori.md); idee: [`ideas.md`](ideas.md) (I-17..I-23 ancora proposte).

## Prossima sessione
Piano «giro-dicembre» aperto (230 e 231 chiuse; fasi 232–239 in `fasi/`). Partire in una chat nuova nella cartella del progetto. Prompt:

```
/pilot phase 232
```

Dopo la 239: **feature «Taglio inizio e fine»** (kickoff del 15/12), fasi 240 (dati e riproduzione), 241 (editor e azioni in blocco), 242 (backup, sync e Jam) in `fasi/`; requisiti R-381…R-402 in [`feature/feature-taglio.md`](feature/feature-taglio.md), mockup approvato `mockups/taglio/a-foglio.html`, architettura in `architettura/riproduzione-e-coda.md` § «Taglio inizio e fine», rischi R140–R147. Prompt: `/pilot phase 240`. Lo schema atteso è 31 (la 30 è della fase 232).

Gli obiettivi qui sotto restano validi dopo la chiusura del piano (fase 239) e della feature (fase 242).

Obiettivi possibili (consigliato il primo):
1. **Dipendenze e ultimi cicli** (consigliato): le 5 dipendenze dirette indietro e i 3 cicli di import fra file rimasti; piccolo, misurabile con `misure.md`, nessun cambio visibile.
2. **Rilascio 1.10**: chiudere le prove sopra, note di versione, tag; i limiti di compatibilità vanno detti.
3. **Debito di `prossimi-lavori.md`**: backup senza `device_inventories`/`offline_files`, raster della Libreria con la 3.50, test instabili.
4. **Idea nuova da `ideas.md`**: voto a stelle (I-17) o cartelle escluse dalla scansione (I-18), entrambe costo S; poi `/kickoff feature I-xx`.
