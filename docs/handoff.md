# Handoff
Aggiornato: 2026-12-27 · Stato: **refactor «libreria-e-ricerca» chiuso** (fasi 259–272, D-1118..D-1149 e D-1294..D-1414; richiesta, analisi con «Esito», misure e mockup in [`storico/refactor/libreria-e-ricerca/`](storico/refactor/libreria-e-ricerca/analisi.md)). **Versione 1.11.0+20 pronta**, schema DB **32** (note in `release-notes/1.11.0.md`, vedi [`architettura/libreria-e-dati.md`](architettura/libreria-e-dati.md)); Flutter 3.50.2 / Dart 3.14. Ultimo rilascio con tag: 1.9.2; anche la 1.10.0 è senza tag. Nessun refactor aperto; segue la fase 273. Fasi chiuse in [`storico/fasi/`](storico/fasi/), tabella in [`storico/README.md`](storico/README.md).

## Cosa cambia per l'utente
**1.11.0 (259–272)**
- Cerca in tre sezioni (Musica, Podcast, Radio): Top 100 di un paese, classifiche dei podcast del mondo, radio vicino a te e le più ascoltate.
- Libreria fatta di pulsanti, con Playlist, Album e Artisti in grande; la lente cerca in tutto il salvato; «Ordina per» uguale ovunque.
- Cronologia a calendario con ricerca e «Togli questo ascolto»; Registro che mette in cima ciò che è andato storto, con «Riprova».
- Podcast e radio salvati in Libreria; player nuovi per radio ed episodi.
- Gli stessi segni ovunque, anello e tacche nuove, generi con un disegno. **Le Etichette non ci sono più.**

**1.10.0 (243–258)**: link condivisi, file `.m3u8` con dati e testi, player a quattro pannelli con barre e sfondi a colori, Jam con lo stesso player, Statistiche «Il podio», Impostazioni nella barra in basso con ricerca.

## Tocca a te
**Rilascio**
- [ ] Tag della 1.10.0 (commit della PR #411, prima dello schema 32): `git tag v1.10.0 67bcd67d && git push origin v1.10.0`.
- [ ] Poi tag `v1.11.0` sul commit di unione della PR di chiusura (271).
- [ ] **Prima di tornare a una versione più vecchia serve un backup fatto prima di aggiornare**: database e backup della 1.11.0 non si aprono con la 1.10.0 o precedenti (i backup vecchi si aprono sempre).
- [ ] Usare l'app qualche giorno con i tuoi dati: Cerca con podcast e radio, Libreria, Cronologia, un download fallito e «Riprova»; dopo l'aggiornamento controllare che brani, playlist e ascolti ci siano tutti.

**Mai provato** (dettaglio in [`misure.md`](storico/refactor/libreria-e-ricerca/misure.md))
- [ ] Salto a un mese lontano in Cronologia; aggiornamento di una 1.9.2 con dati veri; due dispositivi col tablet (dopo «Svuota cronologia»); «Riprova» di un download; riordino delle radio col dito; S1 e S3 sulla 1.9.2; cuore dopo aver rimosso un brano in streaming, sul telefono; TalkBack e testo al 200 % dal vivo.

**Rimasti da prima**
- [ ] Test di YouTube dal PC prima di un rilascio ([`architettura/qualita-e-rilascio.md`](architettura/qualita-e-rilascio.md), «Test live»).
- [ ] Cancellare i 9 download di prova del 16/12 in `~/Music/FreeKmusic`: `ls -l --time-style=+%F ~/Music/FreeKmusic | grep 2026-12-16`.
- [ ] Sul Redmi e sul tablet: barre e player (248, 249), taglio dei brani (240–242), ascolto di controllo (coda, Bluetooth, chiamata, Android Auto in auto).
- [ ] Desktop: Windows (aggiornamento firmato, installer, tray), Linux (AppImage, Flatpak, sospensione), cambio lingua nella tray.
- [ ] Un solo registro per le vecchie stringhe fr e pt, pt-PT o pt-BR; decidere sulle dipendenze di `flutter pub outdated`; APK lite e RSS del desktop mai misurati.

## Limiti noti
- **Schema 32**: database e backup nuovi rifiutati dalle versioni precedenti; le Etichette non si recuperano dalle versioni nuove.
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
La fase 273 «Generi in due livelli» (chiesta dall'utente) è aperta sul ramo `feat/273-genres`. Il suo mockup `docs/mockups/generi-libreria/index.html` usa `../libreria-e-ricerca/base.css` e `base.js`, che ora stanno in `docs/storico/refactor/libreria-e-ricerca/mockup/`: vanno corretti i due percorsi su quel ramo. Chat nuova nella cartella del progetto:

```
/pilot phase 273
```
