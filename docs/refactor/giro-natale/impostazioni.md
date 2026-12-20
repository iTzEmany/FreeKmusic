# Impostazioni: inventario e albero proposto (punti 19-20)

Letto dal codice il 19/12 (`lib/ui/screens/settings/**`, `settings_pages/*.dart`). Sigle: **AV1…AV9** = schermate avanzate nuove. Condizioni: «Android», «PC» (desktop), «full» (flavor con YouTube, `kEnableYoutube`). Le chiavi sono i campi di `AppSettings`; dove la chiave non l'ho letta scrivo «ipotesi». Una riga = una voce che l'utente vede; azioni con più pulsanti sullo stesso oggetto (Modifica/Duplica/Esporta/Elimina) stanno in una riga. «Da unire» e «da togliere» sono tutte `[chiedere]` (vedi scan-e.md).

Stato oggi: indice a 4 gruppi, 7 pagine (+ «Scorciatoie» solo PC); la pagina Daylist esiste ma è fuori indice (le sue righe stanno in «Online e download»). **La ricerca nelle impostazioni non esiste.**

## 1. Inventario (105 righe)

Legenda livello: E = essenziale · A = avanzata · U = da unire · T = da togliere (nessuna proposta di togliere: solo unire).

| ID | Pagina attuale | Voce attuale | Chiave / azione | Tipo | Liv. | Pagina proposta | Nome proposto | Sinonimi (ricerca) |
|---|---|---|---|---|---|---|---|---|
| A1 | Aspetto e lingua | Tema | `theme` | scelta | E | Aspetto | — | scuro, chiaro, notte, nero, modalità scura |
| A2 | Aspetto e lingua | Nuovo tema | azione | azione | A | AV1 | Crea un tema tuo | colori, personalizza, creare, tema mio |
| A3 | Aspetto e lingua | Modifica · Duplica · Esporta · Elimina (tema personalizzato) | azioni | azione | A | AV1 | — | copia, salva file, cancella tema, cambia colori |
| A4 | Aspetto e lingua | Importa tema | azione | azione | A | AV1 | — | carica tema, apri file tema |
| A5 | Aspetto e lingua | Colore d'accento | `accent` | scelta | E | Aspetto | — | colore, tinta, evidenziare |
| A6 | Aspetto e lingua | Dock e intestazioni sfocati | `blurredChrome` | interruttore | A | AV1 | Barre sfocate | trasparenza, vetro, sfocatura, effetto |
| A7 | Aspetto e lingua | Icona a tema (Android, se il launcher lo permette) | `iconFollow` | interruttore | A | AV1 | L'icona dell'app cambia colore | icona, launcher, schermata home |
| A8 | Aspetto e lingua | Dimensione testo | `fontScale` | scelta | E | Aspetto | — | testo grande, caratteri, ingrandire, leggere meglio |
| A9 | Aspetto e lingua | Modalità compatta (senza sottotitolo) | `compactMode` | interruttore | A | AV1 | Elenchi più stretti | righe, spazi, più brani insieme, densità |
| A10 | Aspetto e lingua | Animazioni ridotte | `reducedMotion` | interruttore | E | Aspetto | — | movimento, effetti, fermare animazioni |
| A11 | Aspetto e lingua | Copertina che ruota | `spinCover` | interruttore | A | AV1 | — | disco, giradischi, rotazione |
| A12 | Aspetto e lingua | Lingua | `language` | scelta | E | Aspetto | — | italiano, inglese, idioma |
| R1 | Riproduzione | Equalizzatore (se c'è il motore audio) | pagina | pagina | E | Riproduzione | — | bassi, alti, suono, preset |
| R2 | Riproduzione | Passaggio tra i brani (Normale / Senza pause / Dissolvenza) | `transition` | scelta | E | Riproduzione | Tra un brano e l'altro | sfumare, crossfade, pause, gapless |
| R3 | Riproduzione | Durata della dissolvenza (solo con Dissolvenza) | `crossfadeSeconds` | scelta (cursore) | E | Riproduzione | — | secondi, sfumatura |
| R4 | Riproduzione | Non sfumare nello stesso album | `crossfadePlainInAlbum` | interruttore | A | AV2 | — | album, senza sovrapporre |
| R5 | Riproduzione | Casuale+: nota «Si attiva dal pulsante shuffle…» | testo | testo | U | AV2 (nel sottotitolo di R6) | — | — |
| R6 | Riproduzione | Casuale+: «Un suggerito ogni N brani» | `shufflePlusEvery` | scelta (cursore) | A | AV2 | Casuale+: ogni quanti brani | suggeriti, consigli, mix, shuffle |
| R7 | Riproduzione | Casuale+: riga «Dati mobili» (solo testo, non si tocca) | testo | testo | U | AV2 (in R6) | — | — |
| R8 | Riproduzione | Casuale+: stato e consumo stimato | testo | testo | U | AV2 (in R6) | — | — |
| R9 | Riproduzione | Non mi piace | pagina | pagina | A | AV2 | Brani e artisti esclusi | blocca, escludi, non voglio più |
| R10 | Riproduzione | Mostra il karaoke (Android, se c'è il motore) | `showKaraoke` | interruttore | E | Riproduzione | — | microfono, cantare, voce |
| R11 | Riproduzione | Registra la cronologia di ascolto | `recordHistory` | interruttore | A | AV2 | Ricorda cosa ascolto | storia, ascolti, privacy, statistiche |
| R12 | Riproduzione | Messaggio con «Annulla» (titolo = etichetta della sync) | `showUndoSnackbar` | interruttore | A | AV2 | Dopo un'azione mostra «Annulla» | undo, avviso, rimettere a posto |
| R13 | Riproduzione | Normalizza volume | `normalizeVolume` | interruttore | E | Riproduzione | Stesso volume per tutti i brani | livellare, brani troppo forti, replaygain |
| R14 | Riproduzione | Metti in pausa quando il volume è a zero | `pauseOnZeroVolume` | interruttore | A | AV2 | — | muto, silenzio, volume zero |
| R15 | Riproduzione | Riprendi quando si collega: un interruttore per dispositivo Bluetooth (Android) | `resumeDevices` | interruttore (per dispositivo) | E | Riproduzione | Riparti quando collego le cuffie | cuffie, auto, bluetooth, riprendere |
| R16 | Riproduzione | Riprendi da solo (Android) | resumeAuto (ipotesi sulla chiave) | interruttore | E | Riproduzione | — | automatico, bluetooth, conferma |
| R17 | Riproduzione | Ferma la musica quando chiudo l'app (Android, nuova) | `stopOnTaskRemoved` | interruttore | E | Riproduzione | — | recenti, chiudere, sottofondo, spegnere |
| L1 | Libreria | Avviso «Senza il permesso di leggere l'audio…» + Concedi (se manca) | permesso audio | azione | E | Libreria | — | permessi, accesso, non vedo la musica |
| L2 | Libreria | Cartelle scansionate, ognuna con Rimuovi | `folders` (DB) | azione | E | Libreria | — | cartella musica, percorso, togliere cartella |
| L3 | Libreria | Aggiungi cartella | azione | azione | E | Libreria | — | nuova cartella, scheda sd |
| L4 | Libreria | Riscansiona ora | azione | azione | E | Libreria | Cerca nuovi brani | aggiorna, scansione, brani mancanti |
| L5 | Libreria › Memoria e streaming | Dove tieni la musica (full) | `storageMode` | scelta | E | Libreria | — | streaming, scaricare, occupare spazio |
| L6 | Libreria › Memoria e streaming | Spazio per lo streaming | `streamCacheMb` | scelta (cursore) | E | Libreria | — | cache, memoria, liberare |
| L7 | Libreria › Memoria e streaming | Offline automatico | offline* (ipotesi sulla chiave) | interruttore | A | AV4 | Scarica da solo i brani delle liste | senza rete, in aereo, viaggio |
| L8 | Libreria › Memoria e streaming | Liste da tenere offline: Preferiti · Daylist · Ultimi 50 | `offlineLists` | 3 caselle | A | AV4 | — | preferiti, liste |
| L9 | Libreria › Memoria e streaming | Spazio per l'Offline | `offlineCapMb` | scelta (cursore) | A | AV4 | — | memoria, limite |
| L10 | Libreria › Memoria e streaming | Scarica ora | azione | azione | A | AV4 | — | scarica subito |
| L11 | Libreria › Memoria e streaming | «Offline: N MB» + Svuota | azione | azione | A | AV4 | — | cancella offline, libera spazio |
| L12 | Libreria › Memoria e streaming | Qualità streaming | `streamQuality` | scelta | E | Libreria | — | audio, qualità, risparmiare dati |
| L13 | Libreria › Memoria e streaming | Libera spazio | pagina | pagina | E | Libreria | — | memoria piena, pulizia, cancellare |
| L14 | Libreria › Pulizia libreria | Controllo libreria | pagina | pagina | E | Libreria | — | duplicati, errori, brani senza copertina |
| L15 | Libreria › Pulizia libreria | Brani nascosti | pagina | pagina | A | AV3 | — | nascosti, rimossi, ripristina brano |
| L16 | Libreria › Pulizia libreria | Scrivi le modifiche nei file | `writeTagsToFiles` | interruttore | A | AV3 | Salva le modifiche dentro i file musicali | tag, titolo, artista, id3 |
| L17 | Libreria › Pulizia libreria | Scrivi i tag nei file scaricati | `writeTagsAfterDownload` | interruttore | A | AV3 | — | tag, download, metadati |
| L18 | Libreria › Pulizia libreria | Backup dei tag | pagina | pagina | A | AV3 | Copie dei file prima della modifica | ripristina originale, annulla modifica tag |
| O1 | Online e download | Arricchisci tutta la libreria (con «circa N minuti», Interrompi) | azione | azione | E | Online e download | Completa i dati di tutti i brani | copertine, testi, metadati, scarica info |
| O2 | Online e download | Paese delle classifiche | `chartCountry` | scelta | E | Online e download | — | top, hit, nazione, regione |
| O3 | Online e download | Arricchimento automatico | `autoEnrich` | interruttore | E | Online e download | Completa da solo i brani nuovi | copertine, info, automatico |
| O4 | Online e download | Testi automatici | `autoLyrics` | interruttore | E | Online e download | — | parole, lyrics, canzone |
| O5 | Online e download | Curiosità automatiche | `autoCuriosities` | interruttore | A | AV6 | — | wikipedia, storie, sapere |
| O6 | Online e download | Metadati da Deezer | `deezerMeta` | interruttore | A | AV6 | Copertine e numeri di traccia da Deezer | deezer, copertine, album |
| O7 | Online e download | Riconosci dal suono (AcoustID) | `acoustId` | interruttore | A | AV6 | Riconosci i brani dal suono | shazam, brano sconosciuto, impronta |
| O8 | Online e download | Crediti e dettagli | `creditsDetails` | interruttore | A | AV6 | Autori e produttori dei brani | crediti, compositore, produttore |
| O9 | Online e download › Nuove uscite (full) | Segui in automatico i più ascoltati | `releasesTopArtists` | interruttore | A | AV7 | — | artisti, seguire, novità |
| O10 | Online e download › Nuove uscite (full) | Notifiche delle nuove uscite (Android e PC) | `releasesNotify` | interruttore | A | AV7 | — | avvisi, album nuovi, notifica |
| O11 | Online e download › Nuove uscite (full) | Artisti uniti | pagina | pagina | A | AV6 | — | doppioni artisti, separa profili |
| O12 | Online e download | Aggiorna i podcast in background | `podcastsBackground` | interruttore | A | AV7 | — | episodi nuovi, puntate |
| O13 | Online e download › Download | Cartella dei download (PC) / Memoria dei download (Android) | `downloadLocation` | scelta | E | Online e download | Dove salvare i download | cartella, scheda sd, memoria interna |
| O14 | Online e download › Download | Qualità download | `downloadQuality` | scelta | U | Online e download | — | qualità, kbps, dimensione file |
| O15 | Online e download › Download (full) | yt-dlp (versione; Aggiorna solo PC) | stato | azione | A | AV8 | Programma di download | yt-dlp, aggiornare, non scarica |
| O16 | Online e download › Download (full) | Download contemporanei | `downloadParallel` | scelta | A | AV8 | — | insieme, velocità, quanti per volta |
| O17 | Online e download › Download (full) | Formato dei download | `downloadFormat` | scelta | U | AV8 | — | mp3, m4a, formato file |
| O18 | Online e download › Download (full) | Limite di velocità | `downloadRateLimitKBps` | scelta | A | AV8 | — | banda, rallentare, kb/s |
| O19 | Online e download › Download (full) | Svuota cache ricerche | azione | azione | A | AV8 | — | cancella ricerche, risultati salvati |
| O20 | Online e download › Daylist | Fasce del giorno (8, ognuna accesa/spenta e con editor) | `daylistSlots` | interruttore + pagina | E | Daylist (pagina propria) | — | playlist del giorno, mattina, sera |
| O21 | Online e download › Daylist | Genere e umore | pagina | pagina | A | Daylist | — | umore, generi, tabella |
| O22 | Online e download › Daylist | Ripristina i valori di serie | azione | azione | A | Daylist | — | reimposta daylist |
| O23 | Online e download | Modelli e dizionari | pagina | pagina | A | AV6 | Traduzioni e dizionari scaricati | traduzione, cinese, karaoke, scaricati |
| N1 | Rete e dispositivi › Dati mobili (Android) | Usa i dati mobili | `mobileData` | interruttore | E | Rete e dispositivi | — | 4g, 5g, wifi, risparmio dati, giga |
| N2 | Rete e dispositivi › Dati mobili (Android) | Eccezione: Pre-carica | `mobileDataPrefetch` | interruttore | A | AV5 | — | anticipare brani |
| N3 | Rete e dispositivi › Dati mobili (Android) | Eccezione: Arricchisci i dati | `mobileDataEnrich` | interruttore | A | AV5 | Completa i dati anche con i dati mobili | copertine, testi |
| N4 | Rete e dispositivi › Dati mobili (Android) | Eccezione: Suggeriti, Casuale+, Daylist | `mobileDataSuggestions` | interruttore | A | AV5 | — | consigli, mix |
| N5 | Rete e dispositivi › Dati mobili (Android) | Eccezione: Nuove uscite | `mobileDataReleases` | interruttore | A | AV5 | — | novità artisti |
| N6 | Rete e dispositivi › Rete locale | Dispositivi (Invia, Continua qui, Jam, Sincronizza) | foglio | pagina | E | Rete e dispositivi | — | altro telefono, inviare brani, sincronizzare |
| N7 | Rete e dispositivi › Rete locale | Collegamento manuale (IP, PIN, ricezione) | schermata | pagina | A | AV9 | Collega a mano con indirizzo e PIN | ip, pin, codice, ricevere |
| N8 | Rete e dispositivi › Rete locale | Suggerisci di continuare qui | `suggestContinueHere` | interruttore | E | Rete e dispositivi | — | continua sull'altro telefono, riprendi |
| N9 | Rete e dispositivi › Rete locale | Jam a distanza (elenco server, Prova connessione, TLS) | pagina | pagina | A | AV9 | Jam via internet | jam, amici lontani, server, broker |
| N10 | Rete e dispositivi › dentro Jam a distanza | Cerca Jam vicine (Bluetooth) | `jamNearbyScan` | interruttore | A | AV9 | — | jam vicine, bluetooth |
| N11 | Rete e dispositivi › dentro Jam a distanza | Accetta gli amici senza chiedere | `jamAutoAcceptFriends` | interruttore | A | AV9 | — | amici jam, ingresso |
| N12 | Rete e dispositivi › Rete locale | Impronta di questo dispositivo | info | testo | A | AV9 | Codice di controllo di questo dispositivo | impronta, abbinamento, verifica |
| N13 | Rete e dispositivi › Rete locale | Nome dispositivo | `deviceName` | azione | E | Rete e dispositivi | — | nome telefono, come mi vedono |
| N14 | Rete e dispositivi › Dispositivi fidati (se ce ne sono) | Elenco: Accetta automaticamente · Mio dispositivo · Sincronizza · Revoca · Rimuovi i vecchi | `trustedDevices` | interruttori + azioni | A | AV9 | Dispositivi abbinati | fidati, revoca, abbinati |
| N15 | Rete e dispositivi › Bloccati / Sospesi (se ce ne sono) | Dispositivi bloccati e sospesi dalla Jam, con Sblocca | jamGate | azione | A | AV9 | — | bloccati, sblocca |
| N16 | Rete e dispositivi › Jam sulla cassa (Android) | Jam sulla cassa | foglio | pagina | A | AV9 | — | cassa bluetooth, altoparlante |
| B1 | Backup | Backup automatico + Cartella del backup | `autoBackup`, `backupFolder` | interruttore + scelta | E | Backup | — | copia di sicurezza, salvataggio, cartella |
| B2 | Backup | Crea backup | azione | azione | E | Backup | — | salva libreria, esporta tutto |
| B3 | Backup | Ripristina da backup | azione | azione | E | Backup | — | recupera, nuovo telefono, importa |
| B4 | Backup | Esporta playlist | azione | azione | E | Backup | — | file playlist, m3u |
| B5 | Backup | Importa playlist (CSV) | azione | azione | E | Backup | — | spotify, csv, carica playlist |
| B6 | Backup | Trasloco | pagina | pagina | E | Backup | Sposta tutto su un altro dispositivo | cambio telefono, trasferire |
| I1 | Avanzate e info | Chiudi nella barra di sistema (PC) | `closeToTray` | interruttore | E | Riproduzione | Chiudendo la finestra la musica continua | tray, sottofondo, chiudere |
| I2 | Avanzate e info | Abbinamento sicuro da (n%) | `importThresholds.sure` | scelta (cursore) | A | AV3 | Importazione: quando fidarsi senza chiedere | import, soglia, abbinare brani |
| I3 | Avanzate e info | Da verificare da (n%) | `importThresholds.review` | scelta (cursore) | A | AV3 | Importazione: quando chiedere conferma | import, da verificare |
| I4 | Avanzate e info | Ripristina i valori predefiniti (soglie import) | azione | azione | U | AV3 (unire con I5) | — | reimposta |
| I5 | Avanzate e info | Ripristina i valori ricordati (velocità, ritardo Jam, livello karaoke) | azione | azione | U | AV2 | Rimetti velocità, ritardo e karaoke come all'inizio | reset, velocità, ritardo |
| I6 | Avanzate e info › Informazioni | Versione | info | testo | E | Informazioni e aiuto | — | numero versione |
| I7 | Avanzate e info › Informazioni | Licenze | pagina | pagina | E | Informazioni e aiuto | — | licenza, open source, gpl |
| I8 | Avanzate e info › Informazioni | CC-CEDICT (testo fisso, nome proprio) | info | testo | E | Informazioni e aiuto | — | dizionario cinese |
| I9 | Avanzate e info › Informazioni | Controlla aggiornamenti (solo se c'è il repository) | azione | azione | E | Informazioni e aiuto | — | nuova versione, aggiorna app |
| I10 | Avanzate e info › Informazioni | Novità della versione | azione | azione | E | Informazioni e aiuto | — | cosa cambia, changelog |
| I11 | Avanzate e info › Informazioni | Controlla all'avvio | `checkUpdatesOnStart` | interruttore | E | Informazioni e aiuto | — | aggiornamenti automatici |
| I12 | Avanzate e info › Informazioni | Esporta log | azione | azione | E | Informazioni e aiuto | Salva il registro degli errori | log, errori, diagnostica |
| I13 | Avanzate e info › Informazioni | Segnala un problema | azione | azione | E | Informazioni e aiuto | — | bug, errore, contattare |
| S1 | Scorciatoie (PC) | Elenco delle scorciatoie da tastiera (sola lettura) | — | testo | E | Scorciatoie (PC) | — | tasti, comandi, tastiera |

## 2. Albero proposto

Ogni pagina mostra **solo le voci essenziali**; in fondo una riga «Altre opzioni» apre la sua schermata avanzata. In cima all'indice: barra «Cerca nelle impostazioni» (risultati con pagina e gruppo; il tocco apre, scorre e illumina la voce). Ogni voce compare una volta sola.

**Indice** (gruppi: Aspetto e suono · Musica · Dispositivi · Dati e informazioni)
1. **Aspetto**: A1 Tema, A5 Colore d'accento, A8 Dimensione testo, A10 Animazioni ridotte, A12 Lingua → «Altre opzioni» = AV1.
2. **Riproduzione**: R1 Equalizzatore, R2 Tra un brano e l'altro, R3 Durata dissolvenza, R13 Stesso volume, R10 Karaoke (Android), R15 e R16 Riparti con le cuffie (Android), R17 Ferma la musica quando chiudo l'app (Android), I1 Chiudendo la finestra (PC) → AV2.
3. **Libreria** (ex «Libreria e memoria»: dal 20/12 Memoria ha la sua scheda): L1 permesso, L2 Cartelle, L3 Aggiungi, L4 Cerca nuovi brani, L5 Dove tieni la musica (full), L6 Spazio streaming, L12 Qualità streaming, L13 Libera spazio, L14 Controllo libreria → AV3 (Gestione file) e AV4 (Offline).
4. **Online e download**: O1, O3, O4, O2, O13, O14 (Qualità download, da unire con O17) → AV6, AV7, AV8 (full).
5. **Daylist** (pagina propria, già prevista in `SettingsPage.daylist`): O20; O21 e O22 dentro «Altre opzioni».
6. **Rete e dispositivi**: N1 Usa i dati mobili (Android), N6 Dispositivi, N8 Continua qui, N13 Nome dispositivo → AV5 (solo Android), AV9.
7. **Backup**: B1…B6.
8. **Informazioni e aiuto** (ex «Avanzate e info»): I6…I13.
9. **Scorciatoie** (PC): S1.

In più, dal 20/12, due schede senza voci proprie che aprono schermate esistenti: **Memoria** (dopo Libreria; non è più nella barra in basso) e **Registro** (dopo Informazioni e aiuto; non è più nelle testate di Home e Libreria). L'indice ha quindi 11 schede, 10 su telefono; i conti delle 105 righe non cambiano. Impostazioni è la quarta scheda della barra.

**Schermate avanzate** (voci per schermata)
- **AV1 Aspetto: altre opzioni** (7): A6, A7 (Android), A9, A11, A2, A3, A4.
- **AV2 Riproduzione: altre opzioni** (7): R4, R6 (con R5, R7, R8 fuse), R9, R11, R12, R14, I5.
- **AV3 Gestione file e importazione** (7): L15, L16, L17, L18, I2, I3, I4.
- **AV4 Offline** (5): L7, L8, L9, L10, L11.
- **AV5 Dati mobili: eccezioni** (4, Android; nascosta con N1 acceso): N2, N3, N4, N5.
- **AV6 Dati dei brani online** (6): O5, O6, O7, O8, O11 (full), O23.
- **AV7 Nuove uscite e podcast** (3): O9 (full), O10 (full), O12.
- **AV8 Download da YouTube** (5, full): O15, O16, O17, O18, O19.
- **AV9 Collegamenti avanzati** (8): N7, N9, N10, N11, N12, N14, N15, N16 (Android).

Totali (contati dalla tabella): 105 righe = 47 essenziali, 51 avanzate, 7 da unire (R5, R7, R8 = tre note che si fondono in R6; O14+O17 qualità/formato; I4+I5 i due «ripristina»). Nelle 9 schermate AV ci sono 52 voci vere (55 righe meno le 3 note fuse); 2 avanzate stanno nella pagina Daylist (O21, O22). Con le fusioni le voci distinte scendono a 100. Righe condizionate (conteggio a mano): Android 11, PC 2 (I1, S1), full 9.
