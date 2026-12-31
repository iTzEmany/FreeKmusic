# Handoff
Aggiornato: 2026-12-31 · Stato: **1.13.0+22** (completamento in background, generi, tema «Sfondo del PC», D-1551..D-1559), pubblicata dal tag `v1.13.0`; la 1.12.0 (fasi 273–283) è del 30/12. Schema DB **34** ([`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)). Flutter 3.50.2 / Dart 3.14. L'ultima feature è «Daylist: filtri al posto degli umori» ([requisiti](feature/feature-daylist-filtri.md)), fasi [281](storico/fasi/fase-281-misura-ritmo-intensita.md), [282](storico/fasi/fase-282-daylist-filtri.md) e [283](storico/fasi/fase-283-correzioni-regole-copie.md). Fasi chiuse in [`storico/fasi/`](storico/fasi/), tabella in [`storico/README.md`](storico/README.md). Nessuna fase aperta.

## Cosa cambia per l'utente
**1.13.0**: su Android il completamento continua in background e riparte in carica ([guida](guida/completamento.md)); i generi vengono prima delle curiosità, con «Ricontrolla i generi»; su Linux il tema «Sfondo del PC» e niente più chiusure per un'impronta audio non riuscita. Note in `release-notes/1.13.0.md`.

**Con i generi (273)**: pochi generi grandi con dentro gli stili; si rinominano, uniscono, separano e correggono senza toccare i file; stili da MusicBrainz e, con una chiave personale, da Discogs ([guida](guida/generi.md)). Note in `release-notes/1.12.0.md`.

**1.11.0 (259–272)**: Cerca in tre sezioni, Libreria a pulsanti, Cronologia a calendario, podcast e radio salvati con player nuovi; le Etichette non ci sono più.

**Con le fasi 274 e 275**: un artista per voce anche nei duetti, Daylist con i generi nuovi, Cronologia leggibile sopra gli sfondi, «Riprendi» a carosello, «Nuove uscite» rifatta, importa ed esporta ridisegnati.

**Con la fase 276**: album, artista, playlist, Preferiti, smart e podcast hanno la stessa testata con la copertina grande; ogni brano ha la sua copertina con la spunta o il «+» sopra; la pagina artista è uguale in libreria e online, con «Segui» scritto, i dischi a griglia e «Tutti i brani» ordinabile.

**Con la fase 277**: la Daylist ha la testata e le righe delle altre raccolte, con la durata totale; dice perché è vuota e porta alle impostazioni; la scheda in Home mostra sempre l'ora del cambio.

**Con la fase 278**: importazione, «Da sistemare», abbinamenti e Spotify dicono a che punto sono e cosa fare; i brani nascosti si ripristinano dalla riga; «Elimina anche i file» non tocca più un doppione ripristinato.

**Con la fase 279**: ogni dispositivo ha una sola scheda con stato e azioni; «Sincronizza» dice in rosso quali brani e playlist toglie, in ogni pulsante; «Collega a mano» è diviso in due.

**Con la fase 280**: schermate controllate col testo al 200 % e nel tema chiaro; rispondere a un'associazione non chiude più l'app; un brano in due copie non risulta più mancante.

**Con le fasi 281–283**: l'app misura da sola ritmo e intensità dei file mentre il telefono è in carica; la Daylist si regola con ritmo, intensità, epoca, voce e lingua al posto degli umori, mostra quanti brani sono adatti ed estrae a caso; i valori si correggono a mano, anche su più brani; nuove regole nelle playlist intelligenti; correzioni nel backup e fra i propri dispositivi.

## Tocca a te
**Daylist e correzioni**
- [ ] Lasciare il telefono in carica una notte con la libreria vera: tutti i brani devono risultare misurati (circa 1 s l'uno).
- [ ] Scegliere i filtri di una fascia e ascoltare la Daylist: ritmo e intensità corrispondono? Se un brano è letto al doppio o alla metà, correggerlo con ×2 o ÷2.
- [ ] Correggere due o tre brani sul telefono, sincronizzare col PC e guardare che arrivino.
- [ ] Sul telefono: Impostazioni, Backup, scegliere un file di backup e provare «Unisci» (unico passo non provato dal vivo: il selettore file non rispondeva ai tocchi automatici).

**Generi**
- [ ] **Prima di aggiornare fai un backup**: database e backup con schema 34 non si aprono con la 1.11.0 o precedenti.
- [ ] Crea la chiave gratuita su discogs.com e provala ([come](guida/generi.md)): con una chiave vera non è mai stata provata. Non mandarla a nessuno.
- [ ] Guardare i generi con la libreria vera (elenco, pagina, qualche correzione, un'unione).

**Mai provato**
- [ ] Completamento in background su Android 12 o successivo, con Android Auto, dopo un riavvio, e con una chiave Discogs vera (provato solo su Android 10 con brani finti).
- [ ] Sui generi, sul telefono: riga «Sto cercando generi più precisi», precedenza ai brani nuovi, «Genere» su più brani, rinomina di uno stile, pagina «Senza genere», TalkBack, carattere di sistema al 200 %.
- [ ] Di prima ([`misure.md`](storico/refactor/libreria-e-ricerca/misure.md)): salto a un mese lontano in Cronologia; aggiornamento di una 1.9.2 con dati veri; due dispositivi col tablet (dopo «Svuota cronologia»); «Riprova» di un download; riordino delle radio col dito; S1 e S3 sulla 1.9.2; cuore dopo aver rimosso un brano in streaming; TalkBack e testo al 200 % dal vivo.

- [ ] Fasi 274 e 275 sul telefono: scorrimento del carosello, Cronologia con uno sfondo, artisti dei duetti con la libreria vera, «Nuove uscite» con uscite vere, importa un CSV.
- [ ] Fase 276 sul telefono: scorrimento di album e playlist lunghi, artista con foto vera, «Segui» dalla libreria, TalkBack su «Separa».
- [ ] Fase 277 sul telefono: Daylist con la libreria vera, passaggio a una fascia spenta.
- [ ] Fase 278 sul telefono: importare un CSV con brani dubbi e non trovati, «Sincronizza da Spotify», unire un doppione e ripristinarlo.
- [ ] Fase 279 fra due dispositivi veri: Sincronizza (con un brano e una playlist tolti), Invia, «Continua qui», associazione col PIN (anche «Rifiuta»), un brano in due copie.

**Dopo il refactor dell'interfaccia, prima di pubblicare la 1.12.0** (deciso dall'utente il 28/12)
- [x] Test con l'emulatore Android (`integration-android.yml`) di nuovo verdi (30/12, PR #443, run 52739474986): `perf_test.dart` cercava ancora le schede della Libreria tolte nella fase 263; l'app non aveva difetti.

**Rimasti da prima**
- [ ] Test di YouTube dal PC prima di un rilascio ([`architettura/qualita-e-rilascio.md`](architettura/qualita-e-rilascio.md), «Test live»).
- [ ] Cancellare i 9 download di prova del 16/12 in `~/Music/FreeKmusic`: `ls -l --time-style=+%F ~/Music/FreeKmusic | grep 2026-12-16`.
- [ ] Sul Redmi e sul tablet: barre e player (248, 249), taglio dei brani (240–242), ascolto di controllo (coda, Bluetooth, chiamata, Android Auto in auto).
- [ ] Desktop: Windows (aggiornamento firmato, installer, tray), Linux (AppImage, Flatpak, sospensione), cambio lingua nella tray.
- [ ] Un solo registro per le vecchie stringhe fr e pt, pt-PT o pt-BR; decidere sulle dipendenze di `flutter pub outdated`; APK lite e RSS del desktop mai misurati.

## Limiti noti
- **Schema 34**: vedi sopra. Dalla 1.11.0 (schema 32) le Etichette non si recuperano.
- Ritmo: un brano molto lento può essere letto al doppio (e viceversa); i file Opus e WebM non si misurano; una Daylist fatta offline può cambiare al riavvio (D-474).
- Generi: scelte a mano, rinomine e unioni non passano con la sincronizzazione fra dispositivi; la ricerca online viene prima delle curiosità e su librerie grandi dura ore; quando MusicBrainz riposa la pagina non lo dice; un file «Rock; Ambient» finisce in Elettronica.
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
1. **Prove sul telefono della 1.12.0** (consigliato): le voci di «Tocca a te», non fatte prima del rilascio.
2. **Impronte dell'associazione**: i due schermi mostrano impronte diverse e chiedono di confrontarle ([`prossimi-lavori.md`](prossimi-lavori.md)). `/kickoff feature impronte dell'associazione`.
3. Debiti piccoli di questo giro, stessa pagina.

Foto delle schermate: `scripts/shots.sh`; quelle di prima e dopo sono in `storico/refactor/album-daylist-importa-dispositivi/mockup/`.
