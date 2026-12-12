# Direzione (giro 3) — funzioni, percorsi, testi, documenti

Refactor «audit-completo», tipi `features`, `flows`, `copy`, `docs`. Fonti: `analisi.md` § Scelte, righe D-851..D-898 di `decisioni.md`, `docs/features.md`, scansioni `features-verdicts`, `copy-docs`, `device-ui-flows`, `device-ui-2`. Il codice citato è stato riletto (`settings_store.dart`, `backup_service.dart`, `restore_service.dart`, ARB it/en).

Convenzioni usate sotto:
- **Chiave ritirata** = una chiave di impostazione che il codice smette di leggere. Un'unica lista `kRetiredSettingKeys` (da creare accanto a `kDeviceBoundKeys` in `backup_service.dart`) viene potata dalle preferenze a ogni avvio (anche dopo un ripristino). Un backup vecchio che la contiene resta leggibile: `applySettingsJson` scrive ogni chiave del file, quindi la chiave arriva, nessuno la legge, l'avvio dopo sparisce. Nessun errore, nessuna perdita.
- **Chiave tenuta** = resta com'è, stesso nome e stesso significato.
- **Chiave migrata** = una lettura una tantum al primo avvio nuovo (e dopo un ripristino da backup 1.9.0) che produce le chiavi nuove; la vecchia resta leggibile per quel passo, poi è ritirata.
- «Novità» = voce nell'elenco «Novità della versione» (`whatsNew`, 6 lingue).

---

## 1. Funzioni — mappa prima → dopo

| FE | Oggi | Dopo | Verdetto | Dati e impostazioni salvati | Dove trova il sostituto | Nota per l'utente |
|---|---|---|---|---|---|---|
| FE-195 Cassa, FE-196 Impostazioni cassa (F-1002) | «Jam sulla cassa»: fogli propri `speaker_sheets.dart`, riquadri in Impostazioni > Rete (`settings_pages.dart:742-748`), `speaker_jam.dart` | La cassa è un tipo di uscita nel foglio uscite della Jam (FE-192): «Usa come cassa» sull'uscita; la politica `SpeakerJam` resta, gli schermi propri spariscono | **merge into FE-192** | `speakerJam.enabled`, `speakerJam.permissionAsked`, `speakerJam.answers` (`speaker_monitor.dart:61-63`): **tenute**, stesso significato, lette dal foglio uscite. Aggiunte a `kDeviceBoundKeys` (F-602: oggi il backup le porta su un altro telefono): un backup vecchio che le contiene viene ignorato in ripristino, non è un errore. Niente rinomina | Jam > «Uscite» (FE-192); Impostazioni > Rete: una riga che apre lo stesso foglio | Sì: «La cassa Bluetooth ora si sceglie tra le uscite della Jam» |
| FE-082 Sincronizza Exportify, FE-083 Promemoria, pagina Spotify di FE-262 (F-1003) | Schermata + carta nella Home (`home_screen.dart:121`) + pagina onboarding (`onboarding_pages.dart:484`) + gruppo in Impostazioni (`:510-522`) | Resta **solo** il gruppo in Impostazioni e l'«Importa da Exportify» dell'import (FE-079, legge anche gli ZIP). Via carta in Home e pagina dell'onboarding (pagine: sei → cinque) | **remove** (carta e pagina), **keep** (schermata, gruppo, import) | `exportifyLastSyncAt`: **tenuta** (la schermata la usa). `exportifyRemindDays`, `exportifySnoozeUntil`, `exportifyOpenedAt`: **ritirate** se il promemoria cade con la carta (vedi Ambiguità A1). Playlist già importate e `importDownloadToo.*`: intatte | Impostazioni > Importa (gruppo Exportify); Libreria «+» > Importa da Exportify | Sì: «La carta Exportify non compare più in Home: la sincronizzazione sta in Impostazioni» |
| FE-264/265 + ricetta F-Droid (F-1005) | `packaging/fdroid/com.freekmusic.player.yml`, `scripts/fdroid_version.py`, passo in `ci.yml:79-80`, `kReleaseRepo` | Tolti ricetta, script e passo di CI. `kReleaseRepo` non deve più essere letto come interruttore «F-Droid» | **remove** (fuori inventario) | Nessuna chiave. `CODECORE_YOUTUBE` (flavor lite) resta: è la build lite, non F-Droid | — | No (nessun effetto per l'utente) |
| FE-015 Revisione, FE-016 «Salute della libreria», FE-017, FE-021 Brani mancanti, FE-023 Duplicati (F-1006, F-1010) | Quattro schermate, tre ingressi per mancanti/duplicati, regole diverse; il Controllo ignora «Non sono duplicati» | Una schermata «Controllo libreria» a sezioni: nessun dato trovato (ex Revisione), senza copertina, senza testo, tag mancanti, mancanti, duplicati, illeggibili, bassa qualità, non disponibili. Un solo cercatore per problema; Duplicati rispetta `notDuplicates` e le impronte. Un solo ingresso (menu ⋮ della Libreria); Memoria e Impostazioni aprono la sezione giusta | **merge into FE-016** (FE-015, FE-017, FE-021, FE-023 diventano sezioni) | `reviewDismissed`, `reviewChecked` (id brano) e `notDuplicates` (chiavi di gruppo): **migrate** nel DB con F-306 (schema v29), poi **ritirate**; fino alla migrazione il cercatore unico le legge dalle chiavi, così nulla di «scartato» ricompare. Un backup 1.9.0 che le porta viene rimappato (`kMergeSkippedKeys` le salta in unione, in ripristino totale restano come oggi) | Libreria > ⋮ > «Controllo libreria»; Memoria e Impostazioni > Libreria: righe che saltano alla sezione | Sì: «Revisione, Brani mancanti e Duplicati ora sono un'unica schermata: Controllo libreria» |
| FE-016 (nome) · FE-021 Brani mancanti (F-1006) | Dopo F-304 «Rimuovi cartella» mette `missing = 1` ai brani della cartella | I brani tolti con la cartella **non** compaiono come «mancanti» nel Controllo (stato distinto, vedi Ambiguità A2) | **rethink** | Nessuna chiave; colonna/valore DB in v29 | — | — |
| FE-125 Offline automatico, FE-126 Rendi disponibile offline, voce «Offline» del menu (F-1011, F-1012, F-1013) | Pulsante «Scarica»/«Tieni offline» (download veri, D-578) + voce «Offline, attivo» (area gestita, D-790); la seconda non fa nulla con `offlineAuto` spento | Una sola voce «Offline» per playlist/album con due scelte: «Per sempre» (download veri nella libreria) e «Gestiti da soli» (area gestita). Con `offlineAuto` spento «Gestiti da soli» chiede «Accendere Offline automatico?». Scelta «Per sempre» toglie l'eventuale segno gestito (niente doppia copia). Con Offline automatico acceso i preferiti non si tengono due volte (`keepLonger` non serve, o il runner sposta il file) | **merge FE-126 into FE-125** | `offlinePlaylists` (segni `p:<uuid>`, `s:<id>`) = «Gestiti da soli»: **tenuta**. `offlineAuto`, `offlineLists`, `offlineCapMb`, `offlineBatteryNoticeSeen`: **tenute**. «Per sempre» non ha chiave: sono i file già in libreria. Nessuna chiave nuova | Pagina playlist/album > «Offline»; Impostazioni > Libreria > Offline automatico | Sì: «Un solo Offline per le playlist: per sempre o gestito da solo» |
| FE-043 Shuffle+, FE-108, FE-125, rilascio uscite (F-1017) | Quattro consensi ai dati mobili in tre pagine, di verso opposto: `shufflePlusUnmeteredOnly` (default true = solo Wi‑Fi), `prefetchOnMobile` (true), `enrichOnMetered` (false), `releasesUnmeteredOnly` (false) | Un «Usa i dati mobili» in Impostazioni > Rete + eccezioni per funzione (pre-carica, arricchimento, suggeriti/Casuale+/Daylist, nuove uscite), tutte nello stesso verso «anche con i dati mobili». «Solo su Wi‑Fi» di Casuale+ sparisce dalla pagina Riproduzione | **merge** (4 → 1 + 4 eccezioni) | **Migrate** in chiavi nuove: `mobileData` (generale), `mobileData.prefetch`, `mobileData.enrich`, `mobileData.suggestions`, `mobileData.releases`. Mappa: `prefetch ← prefetchOnMobile`; `enrich ← enrichOnMetered`; `suggestions ← !shufflePlusUnmeteredOnly`; `releases ← !releasesUnmeteredOnly`; `mobileData` = vero se almeno una eccezione consente i dati (con i default è quasi sempre vero), così **non cambia cosa usa i dati oggi**. Generale spento = nessuna funzione usa i dati mobili, eccezioni ignorate. Le quattro chiavi vecchie: lette solo dalla migrazione, poi **ritirate**; già escluse dalla sync (`settings_sync.dart:60`), quindi la 1.9.0 sugli altri dispositivi non è toccata. Le domande per azione (`updateMeteredAsk`, `keepOfflineMeteredAsk`) restano | Impostazioni > Rete > «Usa i dati mobili» | Sì: «I dati mobili si decidono in un posto solo» |
| FE-172/173/174 Condivisione, FE-183 Foglio dei dispositivi, FE-180 Sync, FE-182, FE-187, FE-203, FE-057 (F-1007, F-1015, F-1016) | ShareScreen e foglio Dispositivi fanno lo stesso invio; Sync solo in Impostazioni > Rete; Trasloco solo in Backup; ripresa Bluetooth accanto alla cassa | Il foglio «Dispositivi» è l'unico posto per invio, «Continua qui», Jam, Sincronizza, scorciatoia al Trasloco. La schermata «Condivisione» resta solo per «Collegamento manuale (IP e PIN)» e «Ricevi da» (FE-172/174 → FE-183). FE-057 (ripresa Bluetooth) passa in Impostazioni > Riproduzione | **merge FE-172/173/174 into FE-183**; FE-057 **move** | Nessuna chiave nuova. `receiveFromLan`: **tenuta** (un solo nome in UI: «Ricevi dalla rete locale», con la nota della notifica fissa); aggiunta a `kDeviceBoundKeys` (F-602). `resumeDevices`: tenuta (già device-bound). Protocollo LAN invariato (1.9.0 compatibile) | Qualsiasi ingresso «Dispositivi» (mini player, player, menu ⋮, album, playlist, isola Libreria); Impostazioni > Rete > «Collegamento manuale» | Sì: «Tutto ciò che fai con un altro dispositivo parte dal foglio Dispositivi» |
| FE-201 Backup automatico (F-1018, F-303) | `AutoBackupTile` nella pagina Libreria (`settings_pages.dart:424`); `autoBackup` default `false` | Il riquadro sta nella pagina Backup. Per le installazioni **nuove** parte acceso | **move** + cambio di default | `autoBackup` (già in `kDeviceBoundKeys`: non viaggia nei backup): default `true` solo se la chiave non esiste **e** non è un aggiornamento. Migrazione: al primo avvio nuovo su un'installazione esistente senza la chiave si scrive `false` (chi non l'ha mai acceso resta spento, chi l'ha acceso resta acceso: la chiave c'è). `backupFolder`, `backupLastAt`: tenute. Backup di sistema Android: solo database + impostazioni (nessuna chiave) | Impostazioni > Backup | Sì: «Backup settimanale acceso per le nuove installazioni; cache e identità escluse dal backup di sistema» |
| FE-199 (backup di sistema, F-303) | Il backup di sistema Android copia anche cache streaming, copie tag, identità TLS, `deviceId`, dispositivi fidati | Solo database e impostazioni | **rethink** | `deviceId`, `trustedDevices`, identità TLS: restano fuori (già `kDeviceBoundKeys`). Chi ripristina un telefono nuovo deve riabbinare (accettato: evita due dispositivi con lo stesso id) | — | Sì (stessa voce di sopra) |
| FE-102 Brani da Shazam (F-1008) | L'interruttore «Scarica i brani da Shazam» non scarica nulla in streaming | Via l'opzione; il brano riconosciuto resta nella playlist «Da Shazam», aggiungere/scaricare lo decide l'utente da lì | **remove** (solo l'opzione) | `shazamAutoDownload`: **ritirata**, ignorata se presente in un backup vecchio. `shazamPlaylistUuid`: tenuta. `storageMode` non cambia (F-1000: resta) | Playlist «Da Shazam» > menu del brano | Sì: «Shazam non scarica più da solo: scegli tu nella playlist Da Shazam» |
| FE-106 «Dove tieni la musica» (F-1000) | Resta con 7 rami nell'interfaccia | Resta e si sistema (impostazione, onboarding, rami) | **keep** | `storageMode`, `storageModeD665` tenute; una riga in decisioni che dice cosa sopravvive di D-665 | — | No |
| FE-189/190 Jam a distanza, FE-067 + FE-244 + FE-259 Auto (F-1001, F-1004) | — | Restano | **keep** | Nessun cambio | — | No |
| (nuova) Svuota la coda (F-711) | «Svuota» svuota solo «Prossimi in coda» (95 → 93), senza annulla | «Svuota» svuota tutto dopo il brano attuale; snackbar «Coda svuotata» con «Annulla» (`showUndoSnackbar`) | **rethink** | Nessuna chiave (rispetta `showUndoSnackbar`, default true) | Foglio coda > «Svuota» | Sì: «Svuota la coda ora svuota tutto dopo il brano che suona, e si può annullare» |
| (nuova) Ricerca mentre scrivi (F-712) | Niente compare fino all'Invio | Risultati della libreria mentre si scrive (debounce, query SQL); online solo con Invio | **rethink** | `recentSearches` invariata. Nessuna richiesta di rete in più | Cerca | Sì: «La ricerca nella libreria risponde mentre scrivi» |
| FE-021/Cartelle (F-304) | «Rimuovi cartella» toglie solo la riga `folders`; i brani restano con `folder_id` pendente | Toglie davvero i suoi brani dalla libreria (i file restano); riaggiungere la cartella li riporta con lo storico (preferiti, playlist) | **rethink** (cambio) | Schema v29: nella stessa transazione `missing = 1`, `folder_id = NULL` sui brani kind 0 della cartella (A2). Nessuna chiave | Impostazioni > Libreria > Cartelle > «Rimuovi cartella» | Sì: «Rimuovi cartella toglie i suoi brani dalla libreria; i file restano sul disco» |
| FE-198 + `_DetailsDialog` + `_OnlineDetailsDialog` (F-1009, F-606) | Tre schermate di dettagli con campi diversi; «Percorso stream:…», «0.0 MB» sulle righe in streaming | Un solo foglio «Dettagli» che sceglie i campi per tipo di riga; la Jam lo riusa (`trackInfo` → «Dettagli»); «Modifica dati» per la modifica | **merge** | Nessuna chiave | Menu del brano > Dettagli | No (miglioria) |
| (spostata) Svuota cache, copertine, streaming (F-1019, FE-033, FE-108, FE-168) | Tre pulsanti in due schede | Memoria > «Dati dell'app e cache»: una riga per cache, ciascuna col suo «Svuota» | **merge FE-033 e lo svuota di FE-108 in FE-168** | `streamCacheMb`, `streamCacheVolume` tenute | Memoria | No |
| FE-043 (F-1014) | `shufflePlus` viaggia nella sync delle impostazioni | Esce dalle chiavi sincronizzate (resta `shufflePlusEvery`) | **remove** dalla sync | `shufflePlus`: tenuta in locale; il `settings_sync` della 1.9.0 che la invia viene ignorato dalla parte nuova | — | No |
| (nuova) F-609 Podcast in background | Aggiornamento solo da pulsante o all'apertura pagina | Controllo giornaliero come per le uscite; rispetta `mobileData`; notifica opzionale di nuovo episodio | **keep + add** | Nuova chiave `podcastsBackground` (default true, device-bound: è un lavoro del dispositivo, non viaggia nei backup né nella sync) | Impostazioni > Online (accanto a «Nuove uscite»); Podcast | Sì |
| (nuova) F-607 Testo e sfocatura sul PC | `fontScale` e `blurredChrome` sotto `if (!isDesktop)` | Le due voci anche su Linux/Windows | **add** | `fontScale`, `blurredChrome`: **tenute**, nessuna migrazione; un backup da telefono porta già queste chiavi sul PC (accettato, come il tema) | Impostazioni > Aspetto | Sì |
| (nuova) F-608 Notifiche sul PC | Solo Android (`releasesNotify`, notifica import) | Linux con `dbus`; Windows solo se non serve un pacchetto nuovo, altrimenti si chiede | **add** (con riserva A3) | `releasesNotify` tenuta; nessuna chiave nuova | Impostazioni > Online > Nuove uscite | Sì |
| (nuova) F-610 Android Auto | Sei cartelle (`media_browse_tree.dart:14-26`) | Più Podcast, Daylist, Offline (con `kBrowseLimit`) | **add** | Nessuna chiave | Android Auto | Sì |
| (nuova) F-601 «Apri con» | Filtri VIEW/SEND solo zip/csv/text | VIEW `audio/*` instradato su OpenFiles (D-736); associazioni dei file nell'installer Windows (`.iss`) | **add** | Nessuna chiave | Gestore file di Android; Esplora risorse | Sì |
| FE-084 / FE-235, FE-043, FE-016, FE-003 (F-1021) | Righe doppie o nome diverso dall'app | FE-235 tolta (= FE-084); FE-043 «Interruttore» → nota «Si attiva dal pulsante shuffle»; FE-016 «Controllo libreria»; FE-003 «Condivisione» → «Dispositivi» | **doc fix** | — | `docs/features.md` | No |

### Regole trasversali sui dati (valgono per tutte le righe)
1. Ogni passo di migrazione di impostazioni è idempotente, gira all'avvio e dopo un ripristino; mai in un solo punto che un backup può saltare.
2. Un test per chiave ritirata: «un backup 1.9.0 con la chiave ritirata si ripristina senza errore e la chiave viene potata».
3. Nessuna chiave condivisa con la 1.9.0 cambia formato (`settings_sync`, LAN, Jam, «Continua qui»): le chiavi nuove sono device-bound o non sincronizzate.

### Ambiguità da risolvere prima di scrivere codice
- **A1 Exportify, promemoria.** La scelta dice «solo in Impostazioni e nell'import». Il promemoria di FE-083 viveva nella carta in Home: proposta, via anche il promemoria (e le tre chiavi). Alternativa: promemoria come riga nella pagina Impostazioni. Raccomando la prima (meno codice, coerente con la scelta).
- **A2 «Rimuovi cartella» e «Brani mancanti».** Con `missing = 1` i brani appena tolti comparirebbero come problema nel Controllo. Serve uno stato distinto (es. `hidden`/`folder_removed`) o `missing` filtrato per `folder_id IS NULL AND kind = 0`; da decidere nella fase dello schema v29.
- **A3 Notifiche su Windows.** «Solo se non serve un pacchetto nuovo»: se serve, domanda all'utente (regola 3 di «Cosa non si tocca»).
- **A4 Backup settimanale acceso su Android.** FE-201 dice «su Android in una cartella scelta; mai all'onboarding»: un'installazione nuova con `autoBackup = true` non ha ancora una cartella. Proposta: finché la cartella non è scelta il lavoro non scrive e la pagina Backup mostra «Scegli dove salvarlo» (nessuna scrittura silenziosa); su desktop cartella predefinita dell'app.

---

## 2. Percorsi prima → dopo

Tocchi contati dalla Home (Mi A3 1.9.0, F-732 e scansioni dispositivo). Mockup in `docs/mockups/audit-completo/` (in preparazione): `controllo-libreria.html`, `dispositivi.html`, `now-playing.html`, `offline-e-rete.html`.

| # | Percorso | Oggi | Dopo | Vicoli ciechi e stati mancanti risolti | Mockup |
|---|---|---|---|---|---|
| 1 | Suonare dalla libreria | Libreria > Tutti i brani > brano = 3 tocchi + scorrimento (Home «Riproduci» = 1, ma suona tutto) | 3 tocchi, meno scorrimento: testata e filtri della Libreria si ritirano allo scorrimento (F-716: oggi 389 dp prima della prima riga); griglia senza colonna vuota (F-727); numeri dei brani coerenti con nota «esclusi N nascosti» (F-728, F-1405); righe non sotto la barra (F-729) | Stati vuoti con una frase e l'azione (F-1411: «Nessun brano nascosto» senza dire come si nasconde) | — (testata della Libreria da vedere nel mockup `now-playing` solo per la barra) |
| 2 | Cerca e suona | Cerca > campo > scrivi > Invio > tocca = 4 azioni (una ricerca recente = 2); niente compare mentre si scrive e nulla dice «Invio» | Cerca > campo > scrivi > tocca = **3** per un brano in libreria (risultati a ogni tasto, F-712); online resta con Invio (4), con riga fissa «Cerca online: <testo>» in fondo ai risultati (vedi Domanda sotto) | Campo di ricerca con nome per TalkBack (F-705); riga online meno affollata e senza chip duplicato (F-725) | — |
| 3 | Aggiungi a playlist | Libreria > Tutti i brani > ⋮ > «Aggiungi a playlist…» > scegli > «Aggiungi a 1 playlist» = **6** | Selezione singola: un tocco sulla playlist aggiunge subito = **5**; con l'ultima playlist usata come prima riga del menu (F-732) = **4** (Libreria > brano > ⋮ > «Aggiungi a <ultima>»). Selezione multipla invariata | Elenco playlist senza nomi vuoti (F-714: nome vuoto/solo spazi rifiutato, «Senza nome» di riserva) | — |
| 4 | Crea playlist | Libreria > «+» > nome > Crea = 3 tocchi + testo, ma il foglio mostra anche tutte le playlist e «Importa da Exportify» | Stessi 3 tocchi; il foglio di creazione contiene solo creazione (F-715: via l'elenco), «Nuova playlist intelligente» e «Importa da Exportify» (resta, scelta F-1003) | Nome vuoto rifiutato (F-714); editor intelligente: anteprima «Nessun filtro» al posto del trattino rosso e campo nome con etichetta (F-1404) | — |
| 5 | Gestire la coda | Player > Coda > Svuota = 3 tocchi; «Svuota» tocca solo 2 brani di 95, nessun annulla (F-711) | Stessi 3 tocchi, ma «Svuota» svuota tutto dopo il brano attuale + «Annulla» nella snackbar (4° tocco solo per annullare); riordino col manico invariato | Etichetta che dice quello che fa; barra di stato leggibile al ritorno (F-701/F-1401) | `now-playing.html` |
| 6 | Casuale su tutto | Home shuffle = 1 tocco («88 brani» vs 101 in Libreria) | 1 tocco; il numero spiega l'esclusione (F-728); lo stesso gruppo «Riproduci / Casuale» ovunque (F-718, un `PlayActions`) | Conteggi coerenti tra Home, Libreria, Impostazioni (F-1405) | — |
| 7a | Scaricare un brano online | Cerca > query > ⋮ risultato > «Scarica sul dispositivo» = 4 + testo | Invariato (4). Shazam: il brano resta in «Da Shazam», niente interruttore che non scarica (F-1008) | Etichetta «Scarica» sempre vera | — |
| 7b | Offline di una playlist | Due voci con regole opposte: «Scarica»/«Tieni offline» nell'intestazione e «Offline» nel menu; con automatico spento il tocco non fa nulla | Playlist > «Offline» > scelta «Per sempre» / «Gestiti da soli» = playlist aperta + **2** tocchi; con automatico spento la scelta lo dice e offre «Accendere?» (+1) | Nessun brano due volte su disco (preferiti, F-1013); il riquadro «Usa i dati mobili» spiega perché non parte | `offline-e-rete.html` |
| 8 | Inviare a un altro dispositivo | Menu del brano > «Invia a un dispositivo» (scorrere il foglio) = 4; oppure foglio Dispositivi = 1 tocco per aprirlo, poi «Condivisione» (due schermate con gli stessi vicini) | Un solo punto: foglio Dispositivi (1 tocco da mini player/player). Dal menu del brano «Invia a un dispositivo» apre il foglio con il brano già scelto = **3** (⋮ > Invia > dispositivo). «Collegamento manuale» solo se non si vede | Spinner solo durante la ricerca, dispositivi fidati spenti elencati «non raggiungibile» (F-721); «Invia» non parte su «Selezione (0 brani)»: apre su «Tutta la libreria» o sull'ultima scelta (F-1412); omonimi distinguibili, «Rimuovi i vecchi» (F-720); «Ricezione 0/1» bloccata risolta (F-1007) | `dispositivi.html` |
| 9 | Testi | Mini player > player > scorri > tocca la card = 3 (nascosti sotto la piega, F-710) | Pulsante «Testo» (icona + etichetta) nella riga bassa del player = **2**; lo scorrimento resta scorciatoia | Barra di stato bianca su tema chiaro dopo i testi (F-701/F-1401); slider con la sola barra nella semantica, copertina con etichetta propria (F-1407) | `now-playing.html` |
| 10 | Tema | Home > Impostazioni > Aspetto > tile = 3 | 3 tocchi; in più la tile «Sistema» (chiaro/notte viola dal sistema, F-709) che poi non richiede altri tocchi; Impostazioni senza righe sotto la barra (F-1420) | Colore «pericolo» distinto dall'accento rosso (F-708); bersagli ≥ 48 dp sui campioni di colore (F-704/F-1425) | — |

Percorsi toccati dalle scelte ma non fra i dieci (da non dimenticare nei test dei flussi): Controllo libreria (un ingresso: Libreria > ⋮ > «Controllo libreria», oggi due ingressi più due da Memoria/Impostazioni), Backup (backup settimanale ora visibile nella pagina), Podcast (errore con intestazione e messaggio vero, F-1403).

### Domande di flusso (dentro la lista del §3)
Vedi Q5 (riga «Cerca online» sotto i risultati).

---

## 3. Glossario

Regola: una parola per concetto; l'inglese per l'ARB `en`. Conteggi: «scan» = F-906/F-907 (per sottostringa); «ARB» = mio riconteggio per parola intera sugli ARB it/en del commit f168bf2f. Le esempi sono chiavi ARB.

| Concetto | Termine scelto (it) | Varianti da sostituire (conteggio, chiavi di esempio) | Inglese (en) | Esito |
|---|---|---|---|---|
| Togliere da una lista (il brano/elemento resta altrove) | **Rimuovi / Rimuovere** | «Togli/Togliere»: scan 16, ARB 9 (`bulkRemoveFromFavorites` «Togli dai preferiti», `removeManyFromLibraryTitle` «Togliere 1 brano dalla libreria?», `healthRemoveTitle`, `tagRemoveFromSelection`, `dislikesRemove`, `dislikesRemoveLabel`, `radioUnsave`, `jamBrokerRemove`). «Rimuovi» ha già 15-19 usi (`removeFromFavorites`, `removeFromPlaylistAction`, `removeFromQueueAction`, `removeFolder`) | Remove (già così: en non ha la variante) | **Ovvio** salvo Q1; «Togli» resta solo in lingua libera nei testi lunghi (`logHowFileReadOnly`: «Togli la sola lettura» è un'istruzione di sistema, si può lasciare) |
| Distruggere (file o dato, per sempre; chiede conferma) | **Elimina / Eliminare** | `podcastDeleteDownloads` «Cancella» (è un'eliminazione vera); `logClearBody` «Cancello tutte le voci» | Delete | **Ovvio**: Elimina già il più usato (scan 48, ARB 26: `delete`, `confirmDeletePlaylistTitle`, `duplicatesDeleteFinalTitle`) |
| Svuotare un contenitore (coda, cache, registro, completati) | **Svuota / Svuotare** | «Pulisci registro» (`logClearMenu`, `logClearTitle`) contro «Svuota registro» (`suggestionsClear`); `historyClear` «Cancella cronologia» | Clear / «Empty» solo in `emptyQueue` | **Ovvio** per cache e coda (17 usi di «Svuota», es. `queueClear`, `memoryClearCache`); registro e cronologia → Q1 |
| Cancellare testo digitato | **Cancella** (solo il campo di ricerca) | `clearSearch` «Cancella ricerca»; scan 21 usi di «cancell*» in totale, ARB 5 con parola intera | Clear | Regola: «Cancella» **solo** per svuotare un campo di testo. Tutto il resto passa a Elimina / Svuota / Rimuovi |
| Dettagli di un brano | **Dettagli** (sola lettura); **Modifica dati** (scrittura) | `editInfo` «Modifica info», `trackInfo` «Info sul brano» (Jam, F-606); `settingsAbout` «Info» e `settingsPageAdvanced` «Avanzate e info» restano (concetto diverso: informazioni sull'app, si chiamano «Informazioni») | Details · Edit details | **Ovvio** (F-606); `settingsAbout` → «Informazioni» |
| Passare la riproduzione a un altro dispositivo | **Continua qui** (e «Continua su <nome>») | «Riprendi qui»: `continueResume`, `continueListeningResume`, `continueResumeTrack` (3, +1 `continueFrom` «Continua qui da» già giusto); scan: 2 contro 4 | Continue here · Continue on {name} | **Ovvio**. «Riprendi» resta per riprendere **sullo stesso dispositivo** (`resumeAuto` «Riprendi da solo», ripresa all'aggancio Bluetooth, `playerResumeLastQueue`, podcast) |
| Centro di ciò che sta succedendo / storico degli eventi | **Attività** (in corso) · **Registro** (storico degli eventi) | «Centro Attività» (`csvImportStarted`, `exportifySyncDone`) → «Attività»; il pulsante `activityLog`/`memoryLog` «Registro» resta; `logTaskFailed` «Attività non riuscita» ok | Activity · Log | **Ovvio**: sono due concetti, non due nomi dello stesso. Si toglie solo «Centro»; il verbo di svuotamento è Svuota (Q1) |
| Ricevere dalla LAN | **Ricevi dalla rete locale** (+ «Mostra una notifica fissa su Android») | `devicesVisibleTitle` «Rendi visibile questo dispositivo» (stessa chiave `receiveFromLan`, F-1015); `receiveFromLanDesktopHint` «computer»; «Wi‑Fi», «LAN» nei testi (scan: rete locale 5, Wi‑Fi 2, LAN 2) | Receive from the local network | **Ovvio** (F-1015). Nel testo corrente: «rete locale» (mai «LAN» all'utente); «Wi‑Fi» solo dove la rete è davvero Wi‑Fi |
| Offline / scaricare | **Offline** (area gestita, nome della funzione e della voce di menu) · **Per sempre** / **Gestiti da soli** (le due scelte) · **Scarica** (un file in libreria, azione singola) | `keepOfflineAction` «Tieni offline» (diventa la scelta «Per sempre»), `keepOfflineAlready` «Già tutti offline», `smartFlagOffline` «Disponibile offline» (ok, descrive lo stato), `ytDownloadOnDevice` «Scarica sul dispositivo» (ok), `extDownloadAll` «Scarica tutto», `offlineDownloadNow` «Scarica ora» (ok) | Offline · Keep forever / Managed automatically · Download | Il verbo «Tieni» non si usa più per «offline»; resta per «Tieni questo» (duplicati) |
| Un brano | **brano / brani** | `healthDupHint` «canzone» (1); «traccia» solo come numero d'ordine (`fieldTrackNumber`) e nel senso di traccia audio (`reasonAgeRestricted`): ok, sono significati diversi. scan: brano 340, traccia 4, canzone 1 | **track / tracks** | Italiano ovvio. **en**: oggi «song» 91 contro «track» 194 (es. `addSongs`, `allSongsInPlaylist`, `csvImportPlanGo`): tutto «track», tranne dove «song» è un fatto (`shazam*` può restare «song» perché Shazam riconosce canzoni: Q3) |
| Dispositivi / Condivisione | **Dispositivi** = foglio (invio, Continua qui, Jam, Sincronizza, Trasloco); la schermata di collegamento manuale e ricezione si chiama **Collegamento manuale**; «Condivisione» sparisce dai menu | `shareTitle` «Condivisione» sulla voce del menu ⋮ che apre il foglio (`library_island.dart:380-384`) e sulla voce di Impostazioni > Rete (due schermate diverse, F-1015); `noDevicesHint` «Apri Condivisione sull'altro dispositivo»; `shareActive` | Devices · Manual connection | Metà ovvio (Dispositivi per il foglio); il nome della schermata manuale → Q2 |
| Uscita (audio) / cassa | **Uscite della Jam**; **cassa** = tipo di uscita Bluetooth ricordata | «Speaker Jam», «Jam sulla cassa» (`speakerJamSection`), «altoparlante» (`eqOutputSpeaker`: è l'altoparlante del telefono, ok); la parola nuda «uscite» non si usa mai per «nuove uscite» (artisti): lì sempre «Nuove uscite» | Jam outputs · speaker | **Ovvio** |
| Dati mobili | **dati mobili** | «rete a consumo» (`enrichOnMetered`, `updateMeteredAsk`, `shufflePlusBlockMetered`, `genreMixOffMetered`, `keepOfflineMeteredAsk`), «Solo su Wi‑Fi», «Controlla solo su Wi‑Fi» (`releasesUnmetered`) | mobile data | **Ovvio** dopo F-1017; «rete a consumo» solo come spiegazione tra parentesi dove il sistema la chiama così |
| Tu / registro | **tu**, imperativo (già coerente: 151 stringhe, nessun «Lei») | `ytFailed` «Non riuscito», `importStatusFailed` «Errore», `tokenError` «Errore», `offerFailed`: 59 errori senza cosa fare (F-909) | — | **Ovvio**: ogni errore ha motivo o azione («Riprova», «Apri il registro») |
| Apostrofo | ’ tipografico ovunque | it: 70 con `'` e 92 con `’`; en 25 contro 23; fr già pulito (F-908) | ’ | **Ovvio** (sed + check in `guardie.sh`) |
| PC / computer | **computer** (it) | `moveOfferBody` «PC», `receiveFromLanDesktopHint` «computer» (scan: pc 1, computer 2); «telefono» (9) vale per Android, «dispositivo» (94) per ciò che è generico | computer | **Ovvio** |

### Da chiudere con la parola dell'utente
1. **Q1 — Togliere / svuotare.** Regola: *Rimuovi* = fuori da una lista, resta altrove; *Elimina* = distrutto, con conferma; *Svuota* = vuotare un contenitore intero; *Cancella* = solo un campo di testo. Scelta di fondo:
   a) **Rimuovi** (come ora per libreria, playlist, coda, cartelle; più comune nelle app) e registro/cronologia → «Svuota» *(consigliata)*;
   b) **Togli** (più colloquiale; richiede di cambiare 15-19 stringhe già in «Rimuovi»);
   c) Altro: scrivi tu.
2. **Q2 — Nome della schermata manuale** (IP e PIN + ricezione):
   a) **Collegamento manuale** *(consigliata: dice cosa si fa; «Condivisione» sparisce dai menu)*;
   b) «Condivisione» (resta il nome, ma nei menu convivono ancora due cose con quel nome per chi ricorda la 1.9.0);
   c) «Ricevi e collega».
3. **Q3 — Inglese: «song» o «track».**
   a) **track ovunque** *(consigliata, 194 su 285)*;
   b) track ma «song» nelle stringhe Shazam e nei testi di marketing (README, `whatsNew`);
   c) song ovunque (cambia 194 stringhe).
4. **Q4 — Svuotare il registro e la cronologia.** Oggi «Pulisci registro», «Svuota registro», «Cancella cronologia», «Cancello tutte le voci»:
   a) **Svuota** per tutte e quattro *(consigliata)*;
   b) «Cancella» per registro e cronologia (è un dato dell'utente) e «Svuota» per cache e coda;
   c) lasciare com'è.
5. **Q5 — Indicazione di Invio nella ricerca** (F-712, online solo con Invio): riga fissa in fondo ai risultati della libreria:
   a) **«Cerca online: <testo> (Invio)»** *(consigliata: nessuna richiesta di rete in più, il comando è visibile)*;
   b) nessuna riga (si resta con il solo tasto di ricerca);
   c) Altro: scrivi tu.

Le ambiguità sulle funzioni (A1-A4) sono nel §1.

Tutte le altre righe del glossario sono «Ovvio». Ognuna è una voce di verifica di `guardie.sh` o del test sui testi: test nuovo `no_banned_terms_test` con l'elenco (es. `Cancell`, `Togli`, `Riprendi qui`, `Centro Attività`, `Rendi visibile`, `Speaker Jam`) sulle ARB it; per en un test di «song» solo se Q3 = a.

### Copertura delle scelte già prese (copy)
- F-900: 51 chiavi morte tolte da 6 ARB (+ test «nessuna chiave inutilizzata»), prima di rinominare altro (meno stringhe da tradurre).
- F-901/F-902/F-1402: nomi dei canali Android (`ImportService.kt:106`, `ShareNotifications.kt:25,29`) e le 7 stringhe di widget/tile mancanti in fr e pt, nelle 6 lingue (`values*/strings.xml` o nome passato da Dart).
- F-905: controllare a mano `homeShuffleAllSub` e `activityDownload` in en/de/es/fr/pt.
- F-909: ~10 errori senza azione (`ytFailed`, `offerFailed`, `importStatusFailed`, `tokenError`, `backupFailed`, `restoreFailed`, `syncFailed`, `translateFailed`, `memoryClearFailed`, `promoteFailed`, `recogActionFailed`).
- Nuove stringhe delle scelte (da aggiungere nelle 6 lingue con `scripts/arb_add.py`): «Usa i dati mobili» e le quattro eccezioni; «Per sempre» / «Gestiti da soli» / «Accendere Offline automatico?»; «Coda svuotata» + «Annulla»; «Controllo libreria» e le sezioni; «Testo»; «Sistema» (tema); «Usa come cassa»; «Collegamento manuale»; «Cerca online»; «Scegli dove salvarlo» (backup).

---

## 4. Documenti — azione per documento

Regola per tutti: ogni PR di fase che cambia comportamento aggiorna nello stesso passo `docs/features.md` (righe FE), il documento d'area, la pagina di `guida/` e, se serve, `decisioni.md`. `scripts/check_docs_links.py` deve restare verde.

### Radice di `docs/`
| Documento | Azione | Cosa correggere (finding: documento:riga) |
|---|---|---|
| `00-INDICE.md` | **edit** | F-923: aggiungere nelle tabelle `features.md` (inventario), `ideas.md`, `refactor/` (analisi corrente), `mockups/`, `patches/`, `site/`; F-918: «/obiettivo (profilo in `.claude/obiettivo.md`)» (riga 44) → `/pilot` (`.claude/pilot.md`); «una PR per fase, un commit per task» da rileggere con `/pilot`; «Da leggere per primo» punto 3 e `fasi/` (dopo F-912 la cartella è vuota: dire dove sta il piano corrente); riga «Modalità autonoma» |
| `01-regole-di-lavoro.md` | **edit** | F-914: via «`lib/ui/strings_it.dart`» e «dalla fase 4» (§4), «`04-specifiche-da-python.md`» e «Fase 21/fase 0» (§10, §4); F-915 §4; F-916 §9; F-918 §1 («Un task per volta»: ora il parallelismo lo regola `/pilot`, ≤ 3 task a file disgiunti); §3: «Solo quelli elencati nella fase» → «`pubspec.yaml` è l'elenco; un pacchetto nuovo richiede una riga D-NN e il via dell'utente» (F-913); §8: «debounce 250 ms» da confrontare con F-712 (la libreria risponde mentre si scrive, debounce breve); §10 «doppia conferma … unica via: pulizia duplicati» → ora Controllo libreria (F-1006) |
| `13-idee-future.md` | **move to storico** (`storico/13-idee-future.md`) | F-923: da `ideas.md` («Le idee più vecchie stanno in…»); riga 137 «modalità in auto utile se non si arriva ad Android Auto» è superata (F-1004: restano entrambe). Aggiornare i due link e `check_docs_links.py` |
| `99-rischi-e-fallback.md` | **edit** (da verificare) | Non letto dalle scansioni: controllare «server in ascolto», F-Droid/lite, aggiornamenti desktop (F-1304), Companion «non verificabile»; se non cambia nulla resta com'è |
| `decisioni.md` | **edit** | Righe del refactor già numerate (D-851..D-898). F-920: «Superata da» su D-582, D-587, D-584/D-603/D-617, D-616, D-625→D-622, D-630→D-628 (le righe 15 con «sostituisce/supera»), D-767 (in parte D-72/D-137/D-369), D-813 (in parte D-779/D-809). In più dal giro 3: **D-665** «in parte da D-790» (F-1020) e «Sul dispositivo resta» (F-1000); **D-612** «superata per le installazioni nuove da D-870 (backup acceso)»; **D-576** (Shazam) «l'opzione si toglie»; **D-720** (testo e sfocatura sul PC) «in parte da F-607»; la riga della Cassa (FE-195, `grep -n "Speaker" decisioni.md`) «unita alle uscite della Jam». Indice per area in cima: aggiungere le nuove righe |
| `features.md` | **edit** | F-1021: togliere FE-235 (= FE-084), correggere FE-043, FE-016, FE-003; applicare la tabella del §1 (FE-015/017/021/023 unite in FE-016; FE-126 in FE-125; FE-172/173/174 in FE-183; FE-195/196 in FE-192; FE-082/083 ridotte; FE-102 senza interruttore). Aggiungere le righe nuove (F-601, F-607, F-608, F-609, F-610) |
| `handoff.md` | **edit** (a ogni fine fase e a fine refactor) | F-912: «Nessuna fase aperta» deve nominare il piano corrente; spostare qui da `fase-147` le prove su telefono ancora vere; «Da sapere»: la riga sulle regole dei telefoni resta qui come unica fonte (F-922); versione schema 29 |
| `prossimi-lavori.md` | **edit** | F-921: «Solo ciò che è ancora aperto» è mezzo registro: via le 15 voci barrate (righe 25-41, fasi 135-146 e tre refactor), via «richieste dell'11/11» già fatte; citare simboli, non righe (`codecore_audio_handler.dart:525,531` → ora fallback `search()` 520-526, `daylist_providers.dart:374` → 373); riga 42 «fase 147 aperta» (F-912); voci chiuse dal refactor: tolte via via |
| `ideas.md` | **edit** | Link a `13-idee-future.md` → `storico/`; F-923 indicizzata |
| `refactor/audit-completo/` | **move to storico** a fine refactor (`storico/refactor/audit-completo/`, come `desktop-e-coerenza`, D-748), con i mockup in `…/mockup/` | Riga in `storico/README.md` |
| `mockups/{continua-qui,libreria-e-regole,trasloco}` | **move to storico** (`storico/feature/mockup-*` o `storico/refactor/…`) | Le feature sono chiuse in 1.9.0; la cartella nuova `mockups/audit-completo/` segue a fine refactor |
| `patches/`, `site/` | **keep** | Solo aggiungerli all'INDICE (F-923) |

### `architettura/`
| Documento | Azione | Cosa correggere |
|---|---|---|
| `00-panoramica.md` | **edit** | F-913: aggiungere la tabella dei pacchetti diretti con una riga di scopo (`window_manager`, `tray_manager`, `nativeapi`, `desktop_drop`, `google_mlkit_translation`, `mobile_scanner`, `shelf`+`shelf_router`, `qr_flutter`, `media_kit`+`_video`, `network_info_plus`, `smtc_windows`, `dbus`, `file_picker`, `permission_handler`, `archive`, `xml`, `sqlite3`, `crypto`) e togliere `basic_utils`, `cupertino_icons` (F-852/F-853); «come si aggiunge una funzione»: nuova riga in `features.md` |
| `libreria-e-dati.md` | **edit** | F-911: `kSchemaVersion` 25 → 29 (riga 38), tabella versioni righe 36-70: aggiungere 26, 27, 28 e 29 (indici FK `playlist_import_items(track_id)` e `podcast_episodes(track_id)`, dati per brano dalle impostazioni a `track_enrich` (F-306), cartelle collegate ai brani F-304); «Tabelle registrate»: `offline_files`, `device_inventories`, `device_tracks`; riga 212 «26/27 fatta, 28 prevista» allineata; Shazam senza `shazamAutoDownload`; `reviewDismissed`/`notDuplicates` migrate; tetto 2 GiB dei backup dei tag (riga 159, F-311) |
| `online.md` | **edit** | Shazam: via l'interruttore (F-1008); podcast: aggiornamento in background (F-609); dati mobili: un solo interruttore (F-1017) |
| `sync-backup-jam.md` | **edit** | Cassa unita alle uscite (righe 4, 51-62 «Jam locale e della cassa»: la cassa è un'uscita); Exportify (carta e promemoria); foglio Dispositivi unico; HTTPS (F-103); `autoBackup` default e backup di sistema (F-303); un solo elenco `kDeviceBoundKeys` per backup e sync (F-602) |
| `piattaforme.md` | **edit** | Riga 200 (Companion «non verificabile», F-807); Android Auto: Podcast/Daylist/Offline (F-610); «Apri con» e associazioni Windows (F-601); notifiche desktop (F-608); testo/sfocatura sul PC (F-607); F-Droid (via, F-1005) |
| `qualita-e-rilascio.md` | **edit** | F-1005: tolta la ricetta F-Droid; F-500/F-501: Windows in parallelo, su master solo build; regola ≤ 600 (F-915); comando di copertura; `/pilot` al posto di `/obiettivo`; aggiornamenti desktop firmati Ed25519 (F-1304) |
| `riproduzione-e-coda.md` | **edit** | «Svuota» (F-711, riga con «Svuota»); Casuale+ e dati mobili (F-1017) |
| `ui-e-design.md` | **edit** | Registro/Attività: nessun cambio d'architettura ma aggiungere il glossario (rimando a un solo posto, vedi sotto); carta Exportify via; testo/sfocatura desktop; colore «pericolo» (F-708), tile Sistema (F-709), pulsante «Testo» |

Il glossario del §3 vive in **un solo posto**: `docs/architettura/ui-e-design.md` § «Testi» (breve tabella concetto → termine → inglese); le altre pagine rimandano.

### `guida/` (una pagina per funzione, nello stesso PR della funzione)
`README.md` (riga Importazione: Exportify solo da Impostazioni/import; riga Condivisione e Jam: il foglio Dispositivi), `condivisione.md` (foglio Dispositivi come unico punto; Collegamento manuale), `download.md` (un solo «Offline», «Per sempre»/«Gestiti da soli»), `backup.md` (backup settimanale nella pagina; acceso di serie sulle nuove installazioni), `importazione.md` (Exportify), `memoria.md` (una riga «Svuota» per cache, riga 15 «Svuota cache»), `ricerca.md` (risultati della libreria mentre si scrive; online con Invio), `casuale-plus.md` («Solo su Wi‑Fi» → eccezione dei dati mobili), `player.md` (pulsante «Testo», «Svuota» la coda), `libreria.md` («Controllo libreria»), `impostazioni.md` («Usa i dati mobili», tema «Sistema»), `podcast.md` (aggiornamento in background), `nuove-uscite.md` (eccezione dati mobili, notifica sul PC), `colori-e-sfondo.md` (tema Sistema), `radio.md` (nessun cambio). **Azione: edit**, uno per PR di funzione; il controllo link resta nello `scripts/check_docs_links.py`.

### `feature/` (le sei feature della 1.9.0)
`feature-azioni-complete.md`, `feature-continua-qui.md`, `feature-libreria-e-regole.md`, `feature-offline-e-ripresa.md`, `feature-podcast.md`, `feature-trasloco.md`, `mockup-aggiornamento-novita.html`: **move to storico** (`storico/feature/`, dove stanno già le feature chiuse) quando l'ultima PR del refactor che le tocca è fusa (offline: F-1011/12; continua-qui: dispositivi; libreria-e-regole: Controllo libreria; podcast: F-609). Fino ad allora restano, con in testa la riga «Superata in parte da D-85x» dove serve. Le regole vive stanno già nei documenti d'area e in `decisioni.md`.

### `fasi/`
| Documento | Azione | Note |
|---|---|---|
| `fase-147-verifica-finale.md` | **move to storico** (`git mv` in `storico/fasi/`) | F-912: 18 caselle aperte tutte «dopo il tag v1.7.0 sul Motorola» (il rilascio è 1.9.0): elencare in testa «prove non eseguite» e portare in `handoff.md` «Tocca a te» solo quelle ancora vere. Riga nella tabella di `storico/README.md`; `prossimi-lavori.md:42` |
| `fase-148-video-karaoke-nella-jam.md` | **move to storico** | F-912: 1 casella aperta (prova a vista); codice consegnato (148.1-148.3, D-710 in 1.7.0) |
| `README.md` | **edit** | La cartella resta come modello; dire dove vive il piano corrente (le fasi di `/pilot` per il refactor) |

### File di istruzioni per gli agenti
| Documento | Azione | Cosa fare |
|---|---|---|
| `CLAUDE.md` | **edit** | Vedi bozza sotto (F-913, F-914, F-918, F-919) |
| `README.md` | **edit** | F-917: riga 4 «Italiano, English, Deutsch, Español» → sei lingue; riga 20 «Temi: Notte viola e Nero puro» → «Notte viola, Nero puro, Chiaro con 8 colori d'accento» (+ «Sistema» dopo F-709); F-812: riga 39 «AppImage, Flatpak e installer Windows aspettano l'approvazione» → stato vero (esistono `package-appimage.sh`, manifest Flatpak, `.iss`, `release.yml`); riga 28 «Importa da Exportify (CSV)»: resta; backup settimanale acceso; Offline; «anche in background» (riga con la richiesta) già vera: si lega al §9 |
| `.claude/obiettivo.md` | **move** → `.claude/pilot.md`, poi potare | F-918/F-919: `git mv`; tenere: documenti da leggere, verifica (tabella), pulizia, regole sui telefoni (unica fonte, F-922), aree a rischio, trucchi del repo (guardie, `watch.sh`). Togliere: «Nessun pacchetto nuovo (fasi 45–54); dalla fase 69 solo `sodium` e `mqtt_client`» (pubspec ha altri ~20), «Schema DB: v15 … v17» (ora 29), «Motorola … fasi 50–54 e 55–57», «disco 19 %», «Implementer insieme: 3» da riscrivere con il parallelismo di `/pilot`, il blocco «Risparmio di token (dalla fase 51)» e «Stime misurate» di fasi vecchie (→ `storico/`). Da 65 righe a ~30 |

### Testo nuovo per `01-regole-di-lavoro.md`

**§4 Stile del codice** (sostituisce le prime due puntate; il resto invariato)
```
- Dart idiomatico, `flutter_lints` attivo, nessun warning ignorato.
- File `.dart` ≤ 600 righe, metodo `build` ≤ 150. Il codice generato (`*.g.dart`, `lib/l10n/app_localizations*.dart`, file drift generati) è escluso dal conteggio. Un file che supera la soglia si spezza prima di crescere: estrai un sotto-widget o un file con nome.
- `scripts/guardie.sh` rifiuta un file nuovo oltre la soglia e un file esistente che cresce; l'elenco dei file ancora sopra soglia si accorcia a ogni PR del refactor e a fine refactor è vuoto.
- Classi immutabili dove possibile (`final`, `const`).
- Nomi in inglese; ogni testo visibile all'utente passa da ARB (6 lingue) e usa i termini del glossario in `architettura/ui-e-design.md`.
- Commenti: solo il "perché". Niente blocchi commentati.
- Log con `AppLog.d/i/w/e` (`lib/core/app_log.dart`); niente `print`.
```
(Nota: la riga su `guardie.sh` è una proposta; se il guard non si fa, tenere solo la soglia e togliere la riga.)

**§9 Sicurezza e privacy**
```
- Nessuna chiave API nel codice. Nessuna telemetria.
- Le richieste web partono da un'azione dell'utente o da un lavoro di fondo che ha un interruttore in Impostazioni (arricchimento, testi, nuove uscite, podcast, controllo aggiornamenti). Un lavoro di fondo nuovo nasce con la sua riga in `decisioni.md` che ne dice il default; usa la rete mobile solo se «Usa i dati mobili» lo consente.
- Server in ascolto ammessi (solo rete locale):
  1. Ricezione e «Continua qui»: solo con «Ricevi dalla rete locale» acceso; su Android in un servizio in primo piano con notifica fissa, su desktop di serie spento; HTTPS con l'identità TLS dell'app; HTTP solo per i dispositivi con la 1.9.0 (compatibilità); ogni richiesta richiede l'abbinamento o il PIN; i permessi di lettura («lease») scadono.
  2. La Jam locale, solo mentre la sessione è aperta.
  La Jam a distanza è un client MQTT (nessuna porta aperta). Ogni altra porta in ascolto è una decisione nuova.
```
Verificare nel codice l'elenco reale delle porte prima di fissarlo (`sync-backup-jam.md`); la riga «di serie spento» per il desktop è da `handoff.md`.
Nota: il vecchio §9 dice anche «default: spente» per l'arricchimento; il codice dà `autoEnrich`, `autoLyrics`, `deezerMeta`, `acoustId` = `true` (`settings_store.dart:645-651`): la regola nuova non lo ripete.

### Bozza di `CLAUDE.md` (secondo `writing-for-agents`: puntatori con condizione, una sola fonte, ricerche all'ambiente, frasi positive)

```
# FreeKmusic (Flutter)

App musicale standalone (nessun backend), uso personale: una codebase Flutter/Dart per Android, Windows, Linux.

## Leggi prima di toccare codice
1. `docs/01-regole-di-lavoro.md`: regole obbligatorie.
2. `docs/00-INDICE.md`, poi `docs/architettura/00-panoramica.md` e il documento d'area della parte che cambi (le «Trappole» sono lì).
3. Il piano in corso: `docs/handoff.md` dice qual è; spunta ogni task finito nel suo file.
`docs/storico/` è sola lettura.

## Stack
`pubspec.yaml` è l'elenco dei pacchetti; un pacchetto nuovo richiede una riga D-NN in `docs/decisioni.md` e il via dell'utente. Cambiare stack = chiedere.
Non ovvio dal codice: i tag si scrivono solo con `SafeTagWriter` (`third_party/metadata_god`); yt-dlp solo nel flavor `full`; la Jam a distanza usa `mqtt_client` + `sodium`; se l'API di un pacchetto non combacia, leggi il suo sorgente in `~/.pub-cache`.

## Comandi
Dopo modifiche alle tabelle drift: `dart run build_runner build --delete-conflicting-outputs`. Dopo modifiche agli ARB: `flutter gen-l10n`. Per chiudere un task: `flutter analyze` pulito e i test mirati verdi (la suite completa è della CI). Sviluppo desktop: `flutter run -d linux`.

## Lingua
Interfaccia e documentazione in italiano (ARB it/en/de/es/fr/pt in `lib/l10n/`); codice, nomi e commenti brevi in inglese. I termini dell'interfaccia seguono il glossario in `docs/architettura/ui-e-design.md`.

## Regole d'oro
- Ogni errore viene registrato con `AppLog` e, dove l'utente lo deve sapere, mostrato.
- I/O, DB lunghi e rete lavorano fuori dal thread UI.
- Git: ramo da `origin/master`, PR in auto-merge (squash); `master` è protetto e richiede il check «Analyze and test».
- Il lavoro tocca solo la radice del repo.

## Lavoro autonomo
`/pilot` (profilo `.claude/pilot.md`) esegue un piano; `/refactor` valuta e ristruttura; `/kickoff` apre una feature. Li lancia l'utente.
```
Cosa cambia e perché (ogni riga ha una fonte nel §4): «Stack» perde l'elenco copiato (F-913: ora è un puntatore, il pubspec è la fonte); «Mai modificare la vecchia app Python» e `../codecore/` spariscono (F-914: la cartella non esiste); «Un task alla volta» e «`/obiettivo` (skill globale…)» sostituiti da `/pilot` (F-918); «solo il file della fase corrente» diventa «il piano in corso» (F-912); «Comandi» tiene solo ciò che l'ambiente non dice (`build_runner` dopo drift, `gen-l10n` dopo ARB); le regole d'oro già scritte in `01-regole` non si ripetono tranne quelle senza le quali un agente sbaglia subito (`AppLog`, thread, git). Da ~49 a ~30 righe.

### Riassunto dei conteggi
- §1: 27 righe (a 24 FE/finding toccati più 3 di sola doc/keep); 4 ambiguità.
- §2: 10 percorsi, ~14 vicoli ciechi/stati mancanti nominati.
- §3: 15 concetti, 5 domande per l'utente.
- §4: radice 11, architettura 8, guida 15 pagine, feature 7, fasi 3, istruzioni agenti 3.
