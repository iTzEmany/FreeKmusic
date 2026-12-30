# Handoff
Aggiornato: 2026-12-29 · Stato: **1.10.0 e 1.11.0+20 pubblicate** (27/12). **Fasi 273 (generi), 274 (artisti separati, Daylist, intestazioni) e 275 («Riprendi», «Nuove uscite», importa ed esporta) fatte**, schema DB **33** ([`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)); non ancora rilasciata. Flutter 3.50.2 / Dart 3.14. **Fasi 276 (album, artista e raccolte), 277 (Daylist), 278 (importazione e pulizia), 279 (dispositivi e condivisione) e 280 (controllo finale) fatte.** **Aperta la feature «Daylist: filtri al posto degli umori»** ([requisiti](feature/feature-daylist-filtri.md)), fasi [281](storico/fasi/fase-281-misura-ritmo-intensita.md), [282](storico/fasi/fase-282-daylist-filtri.md) e [283](fasi/fase-283-correzioni-regole-copie.md), da iniziare con `/pilot fase 281`; la 1.12.0 esce dopo la 283, insieme ai generi. L'ultimo refactor è in [`storico/refactor/album-daylist-importa-dispositivi/`](storico/refactor/album-daylist-importa-dispositivi/analisi.md). Fasi chiuse in [`storico/fasi/`](storico/fasi/), tabella in [`storico/README.md`](storico/README.md).

## Cosa cambia per l'utente
**Con i generi (273)**: pochi generi grandi con dentro gli stili; si rinominano, uniscono, separano e correggono senza toccare i file; stili da MusicBrainz e, con una chiave personale, da Discogs ([guida](guida/generi.md)). Note pronte in `release-notes/1.12.0.md` (il numero è da confermare).

**1.11.0 (259–272)**: Cerca in tre sezioni, Libreria a pulsanti, Cronologia a calendario, podcast e radio salvati con player nuovi; le Etichette non ci sono più.

**Con le fasi 274 e 275**: un artista per voce anche nei duetti, Daylist con i generi nuovi, Cronologia leggibile sopra gli sfondi, «Riprendi» a carosello, «Nuove uscite» rifatta, importa ed esporta ridisegnati.

**Con la fase 276**: album, artista, playlist, Preferiti, smart e podcast hanno la stessa testata con la copertina grande; ogni brano ha la sua copertina con la spunta o il «+» sopra; la pagina artista è uguale in libreria e online, con «Segui» scritto, i dischi a griglia e «Tutti i brani» ordinabile.

**Con la fase 277**: la Daylist ha la testata e le righe delle altre raccolte, con la durata totale; dice perché è vuota e porta alle impostazioni; la scheda in Home mostra sempre l'ora del cambio.

**Con la fase 278**: importazione, «Da sistemare», abbinamenti e Spotify dicono a che punto sono e cosa fare; i brani nascosti si ripristinano dalla riga; «Elimina anche i file» non tocca più un doppione ripristinato.

**Con la fase 279**: ogni dispositivo ha una sola scheda con stato e azioni; «Sincronizza» dice in rosso quali brani e playlist toglie, in ogni pulsante; «Collega a mano» è diviso in due.

**Con la fase 280**: schermate controllate col testo al 200 % e nel tema chiaro; rispondere a un'associazione non chiude più l'app; un brano in due copie non risulta più mancante.

## Tocca a te
**Generi**
- [ ] **Prima di aggiornare fai un backup**: database e backup con schema 33 non si aprono con la 1.11.0 o precedenti.
- [ ] Crea la chiave gratuita su discogs.com e provala ([come](guida/generi.md)): con una chiave vera non è mai stata provata. Non mandarla a nessuno.
- [ ] Guardare i generi con la libreria vera (elenco, pagina, qualche correzione, un'unione).
- [ ] Decidere il numero di versione del rilascio con i generi (`pubspec.yaml`, `kAppVersion` e il nome del file delle note).

**Mai provato**
- [ ] Sui generi, sul telefono: riga «Sto cercando generi più precisi», precedenza ai brani nuovi, «Genere» su più brani, rinomina di uno stile, pagina «Senza genere», TalkBack, carattere di sistema al 200 %.
- [ ] Di prima ([`misure.md`](storico/refactor/libreria-e-ricerca/misure.md)): salto a un mese lontano in Cronologia; aggiornamento di una 1.9.2 con dati veri; due dispositivi col tablet (dopo «Svuota cronologia»); «Riprova» di un download; riordino delle radio col dito; S1 e S3 sulla 1.9.2; cuore dopo aver rimosso un brano in streaming; TalkBack e testo al 200 % dal vivo.

- [ ] Fasi 274 e 275 sul telefono: scorrimento del carosello, Cronologia con uno sfondo, artisti dei duetti con la libreria vera, «Nuove uscite» con uscite vere, importa un CSV.
- [ ] Fase 276 sul telefono: scorrimento di album e playlist lunghi, artista con foto vera, «Segui» dalla libreria, TalkBack su «Separa».
- [ ] Fase 277 sul telefono: Daylist con la libreria vera, passaggio a una fascia spenta, umori con TalkBack nelle impostazioni.
- [ ] Fase 278 sul telefono: importare un CSV con brani dubbi e non trovati, «Sincronizza da Spotify», unire un doppione e ripristinarlo.
- [ ] Fase 279 fra due dispositivi veri: Sincronizza (con un brano e una playlist tolti), Invia, «Continua qui», associazione col PIN (anche «Rifiuta»), un brano in due copie.

**Dopo il refactor dell'interfaccia, prima di pubblicare la 1.12.0** (deciso dall'utente il 28/12)
- [ ] Capire perché falliscono i test con l'emulatore Android (`integration-android.yml`): ultimo verde il 26/12 mattina (`d1059ab6`), poi rossi il 26 sera (`dbc146e1`), il 27 (`f6fac58d`) e il 28 (`0511bf0c`, fase 273). Causa non cercata; mai eseguiti sulle fasi 274 e 275. Per lanciarli: `gh workflow run integration-android.yml --ref master`.

**Rimasti da prima**
- [ ] Test di YouTube dal PC prima di un rilascio ([`architettura/qualita-e-rilascio.md`](architettura/qualita-e-rilascio.md), «Test live»).
- [ ] Cancellare i 9 download di prova del 16/12 in `~/Music/FreeKmusic`: `ls -l --time-style=+%F ~/Music/FreeKmusic | grep 2026-12-16`.
- [ ] Sul Redmi e sul tablet: barre e player (248, 249), taglio dei brani (240–242), ascolto di controllo (coda, Bluetooth, chiamata, Android Auto in auto).
- [ ] Desktop: Windows (aggiornamento firmato, installer, tray), Linux (AppImage, Flatpak, sospensione), cambio lingua nella tray.
- [ ] Un solo registro per le vecchie stringhe fr e pt, pt-PT o pt-BR; decidere sulle dipendenze di `flutter pub outdated`; APK lite e RSS del desktop mai misurati.

## Limiti noti
- **Schema 33**: vedi sopra. Dalla 1.11.0 (schema 32) le Etichette non si recuperano.
- Generi: scelte a mano, rinomine e unioni non passano con la sincronizzazione fra dispositivi; la ricerca online parte dopo il completamento e su librerie grandi dura ore; quando MusicBrainz riposa la pagina non lo dice; un file «Rock; Ambient» finisce in Elettronica.
- Apertura del lettore con sfondo animato e barre accesi: 2,3 % di fotogrammi lenti contro un limite di 2,0 % (D-1414).
- La copia su disco delle classifiche dei podcast dura 6 ore.
- Ritorno alla 1.9.0 sul PC: si ritrovano le impostazioni del giorno dell'aggiornamento.
- Taglio: i tagli dei brani in streaming non si sincronizzano; nella Jam a distanza quelli degli ospiti si scartano.
- Build di release locali: `key.properties` punta a una cartella che non c'è più (la CI usa i secret).
- Script di misura: non danno più il permesso audio (non riprovati sul telefono); l'evento «scan» può non arrivare ([`prossimi-lavori.md`](prossimi-lavori.md)).

## Da sapere
- Misure di velocità e memoria solo con la build `--profile` `CODECORE_PERF=1` (app `.perf`); telefoni di test secondo `.claude/pilot.md`, con `~/.claude/scripts/device.sh`. Avvii di prova su Linux: Xvfb, HOME finto, `FREEKMUSIC_NON_UNIQUE=1`.
- Stringhe nuove nelle 6 lingue con `scripts/arb_add.py`, poi `flutter gen-l10n`; `scripts/guardie.sh` è l'hook `pre-push`. CI con emulatore: `gh workflow run integration-android.yml --ref <ramo>`.
- Debiti: [`prossimi-lavori.md`](prossimi-lavori.md); idee: [`ideas.md`](ideas.md).

## Prossima sessione
In ordine:
0. **Fase 281**: `/pilot fase 281`, poi 282 e 283.
1. **Dopo la 283, preparare la 1.12.0**: test con l'emulatore Android (sopra), prove sul telefono, numero di versione. Per i test: «trova perché `integration-android.yml` è rosso».
2. **Impronte dell'associazione**: i due schermi mostrano impronte diverse e chiedono di confrontarle ([`prossimi-lavori.md`](prossimi-lavori.md)). `/kickoff feature impronte dell'associazione`.
3. Debiti piccoli di questo giro, stessa pagina.

Foto delle schermate: `scripts/shots.sh`; quelle di prima e dopo sono in `storico/refactor/album-daylist-importa-dispositivi/mockup/`.
